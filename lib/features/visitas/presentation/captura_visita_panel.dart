import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/widgets/imagen_red.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/visitas/grabadora_nota_voz.dart';
import '../../../data/visitas/visita_capturas_api_service.dart';

const maxSegundosNota = 300;

String? tipoContenidoPorExtension(String nombre) {
  final dot = nombre.lastIndexOf('.');
  final ext = dot < 0 ? '' : nombre.substring(dot + 1).toLowerCase();
  return switch (ext) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    'wav' => 'audio/wav',
    'mp3' => 'audio/mpeg',
    'm4a' || 'mp4' => 'audio/mp4',
    'aac' => 'audio/aac',
    'ogg' => 'audio/ogg',
    'webm' => 'audio/webm',
    _ => null,
  };
}

class CapturaVisitaPanel extends StatefulWidget {
  const CapturaVisitaPanel({
    super.key,
    required this.visitaId,
    required this.token,
    this.service,
    this.grabadora,
  });
  final String visitaId, token;
  final VisitaCapturasApiService? service;
  final GrabadoraNotaVoz? grabadora;

  @override
  State<CapturaVisitaPanel> createState() => _CapturaVisitaPanelState();
}

class _CapturaVisitaPanelState extends State<CapturaVisitaPanel> {
  late final _service = widget.service ?? VisitaCapturasApiService();
  GrabadoraNotaVoz? _grabadora;
  List<FotoVisita> _fotos = [];
  List<CapturaVoz> _capturas = [];
  List<DatoInmuebleVisita> _datosInmueble = [];
  bool _loading = true, _busy = false, _grabando = false;
  int _segundos = 0;
  Timer? _timer;
  String? _error;

  GrabadoraNotaVoz get _rec =>
      _grabadora ??= widget.grabadora ?? GrabadoraRecord();

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_grabando) unawaited(_grabadora?.cancelar());
    _grabadora?.dispose();
    if (widget.service == null) _service.close();
    super.dispose();
  }

  Future<void> _cargar() async {
    try {
      final fotos = await _service.listarFotos(widget.token, widget.visitaId);
      final capturas = await _service.listarVoz(widget.token, widget.visitaId);
      final datos = await _service.listarDatosInmueble(
        widget.token,
        widget.visitaId,
      );
      if (mounted) {
        setState(() {
          _fotos = fotos;
          _capturas = capturas;
          _datosInmueble = datos;
          _error = null;
        });
      }
    } on CapturasException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo conectar con el servidor.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _ejecutar(Future<void> Function() accion) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await accion();
    } on CapturasException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo conectar con el servidor.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _agregarFotos() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
      withData: true,
    );
    if (result == null || !mounted) return;
    await _ejecutar(() async {
      for (final file in result.files) {
        final tipo = tipoContenidoPorExtension(file.name);
        if (file.bytes == null || tipo == null || !tipo.startsWith('image/')) {
          throw const CapturasException(
            'Solo se permiten fotos JPG, PNG o WebP.',
          );
        }
        await _service.subirFoto(
          token: widget.token,
          visitaId: widget.visitaId,
          bytes: file.bytes!,
          nombre: file.name,
          tipoContenido: tipo,
        );
      }
      await _cargar();
    });
  }

  Future<void> _subirAudioArchivo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      withData: true,
    );
    final file = result?.files.single;
    if (file == null || !mounted) return;
    final tipo = tipoContenidoPorExtension(file.name);
    if (file.bytes == null || tipo == null || !tipo.startsWith('audio/')) {
      setState(() => _error = 'Formato de audio no válido.');
      return;
    }
    await _enviarNota(NotaGrabada(file.bytes!, file.name, tipo));
  }

  Future<void> _enviarNota(NotaGrabada nota) => _ejecutar(() async {
    await _service.subirVoz(
      token: widget.token,
      visitaId: widget.visitaId,
      bytes: nota.bytes,
      nombre: nota.nombre,
      tipoContenido: nota.tipoContenido,
    );
    await _cargar();
  });

  Future<void> _alternarGrabacion() async {
    if (_grabando) return _detenerGrabacion();
    final ok = await _rec.iniciar();
    if (!mounted) return;
    if (!ok) {
      setState(() => _error = 'Permite el acceso al micrófono para grabar.');
      return;
    }
    setState(() {
      _grabando = true;
      _segundos = 0;
      _error = null;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _segundos++);
      if (_segundos >= maxSegundosNota) unawaited(_detenerGrabacion());
    });
  }

  Future<void> _detenerGrabacion() async {
    _timer?.cancel();
    if (!_grabando) return;
    setState(() => _grabando = false);
    final nota = await _rec.detener();
    if (nota != null && mounted) await _enviarNota(nota);
  }

  Future<void> _revisar(DatoVoz dato, AccionRevision accion) async {
    String? valor;
    if (accion == AccionRevision.corregir) {
      valor = await showDialog<String>(
        context: context,
        builder: (_) => _CorregirDialog(dato: dato),
      );
      if (valor == null) return;
    }
    await _ejecutar(() async {
      await _service.revisarDato(
        token: widget.token,
        visitaId: widget.visitaId,
        datoId: dato.id,
        accion: accion,
        valor: valor,
      );
      await _cargar();
    });
  }

  Future<void> _agregarDatoManual() async {
    final entrada = await showDialog<_DatoManualEntrada>(
      context: context,
      builder: (_) => const _DatoManualDialog(),
    );
    if (entrada == null || !mounted) return;
    await _ejecutar(() async {
      await _service.agregarDatoManual(
        token: widget.token,
        visitaId: widget.visitaId,
        nombre: entrada.nombre,
        valor: entrada.valor,
        unidad: entrada.unidad,
        cantidad: entrada.cantidad,
      );
      await _cargar();
    });
  }

  String _tiempo() =>
      '${(_segundos ~/ 60).toString().padLeft(2, '0')}:${(_segundos % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        Text('Fotos', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        if (_fotos.isEmpty)
          Text(
            'Aún no hay fotos de esta visita.',
            style: TextStyle(color: TC.muted, fontSize: 12),
          )
        else
          SizedBox(
            height: 84,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _fotos.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: _fotos[i].urlTemporal == null
                    ? const SizedBox(
                        width: 84,
                        child: Icon(Icons.image_outlined),
                      )
                    : imagenRed(
                        _fotos[i].urlTemporal!,
                        width: 84,
                        height: 84,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox(
                          width: 84,
                          child: Icon(Icons.broken_image_outlined),
                        ),
                      ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _busy || _grabando ? null : _agregarFotos,
            icon: const Icon(Icons.add_a_photo_outlined, size: 16),
            label: const Text('Agregar fotos'),
          ),
        ),
        const SizedBox(height: 12),
        Text('Notas de voz', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: _busy ? null : _alternarGrabacion,
              icon: Icon(_grabando ? Icons.stop : Icons.mic, size: 16),
              label: Text(
                _grabando ? 'Detener y enviar ${_tiempo()}' : 'Grabar nota',
              ),
            ),
            OutlinedButton.icon(
              onPressed: _busy || _grabando ? null : _subirAudioArchivo,
              icon: const Icon(Icons.upload_file, size: 16),
              label: const Text('Subir audio'),
            ),
            if (_busy)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                'Datos del inmueble (${_datosInmueble.length})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            OutlinedButton.icon(
              onPressed: _busy || _grabando ? null : _agregarDatoManual,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Agregar manualmente'),
            ),
          ],
        ),
        if (_datosInmueble.isEmpty)
          Text(
            'Los datos validados y los que agregues manualmente aparecerán aquí.',
            style: TextStyle(color: TC.muted, fontSize: 12),
          ),
        for (final dato in _datosInmueble)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              '${dato.nombre}: ${dato.valor}'
              '${dato.unidad == null || dato.unidad!.isEmpty ? '' : ' ${dato.unidad}'}',
              style: TextStyle(color: TC.text, fontSize: 12),
            ),
          ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        for (final captura in _capturas)
          _CapturaTile(captura: captura, enabled: !_busy, onRevisar: _revisar),
      ],
    );
  }
}

class _DatoManualEntrada {
  const _DatoManualEntrada({
    required this.nombre,
    required this.valor,
    required this.unidad,
    required this.cantidad,
  });

  final String nombre;
  final String valor;
  final String? unidad;
  final int cantidad;
}

class _DatoManualDialog extends StatefulWidget {
  const _DatoManualDialog();

  @override
  State<_DatoManualDialog> createState() => _DatoManualDialogState();
}

class _DatoManualDialogState extends State<_DatoManualDialog> {
  final _nombre = TextEditingController();
  final _valor = TextEditingController();
  final _unidad = TextEditingController();
  final _cantidad = TextEditingController(text: '1');
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _valor.dispose();
    _unidad.dispose();
    _cantidad.dispose();
    super.dispose();
  }

  void _guardar() {
    final cantidad = int.tryParse(_cantidad.text.trim());
    if (_nombre.text.trim().isEmpty || _valor.text.trim().isEmpty) {
      setState(() => _error = 'El nombre y el valor son obligatorios.');
      return;
    }
    if (cantidad == null || cantidad < 1 || cantidad > 100) {
      setState(() => _error = 'La cantidad debe estar entre 1 y 100.');
      return;
    }
    Navigator.pop(
      context,
      _DatoManualEntrada(
        nombre: _nombre.text.trim(),
        valor: _valor.text.trim(),
        unidad: _unidad.text.trim().isEmpty ? null : _unidad.text.trim(),
        cantidad: cantidad,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Agregar dato del inmueble'),
    content: SizedBox(
      width: 360,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nombre,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nombre (ej. baño, piscina, colmado)',
            ),
          ),
          TextField(
            controller: _valor,
            decoration: const InputDecoration(labelText: 'Valor o descripción'),
          ),
          TextField(
            controller: _unidad,
            decoration: const InputDecoration(
              labelText: 'Unidad (opcional, ej. m²)',
            ),
          ),
          TextField(
            controller: _cantidad,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Cantidad de instancias',
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _guardar, child: const Text('Guardar')),
    ],
  );
}

class _CapturaTile extends StatelessWidget {
  const _CapturaTile({
    required this.captura,
    required this.enabled,
    required this.onRevisar,
  });
  final CapturaVoz captura;
  final bool enabled;
  final Future<void> Function(DatoVoz, AccionRevision) onRevisar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('“${captura.texto}”', style: const TextStyle(fontSize: 12)),
            if (captura.datos.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'No se detectaron datos del inmueble en esta nota.',
                  style: TextStyle(color: TC.muted, fontSize: 11),
                ),
              ),
            for (final dato in captura.datos)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${dato.nombre}: ${dato.valor}${dato.unidad == null ? '' : ' ${dato.unidad}'}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (!dato.pendiente)
                      Text(
                        dato.estado,
                        style: TextStyle(color: TC.muted, fontSize: 11),
                      )
                    else ...[
                      TextButton(
                        onPressed: enabled
                            ? () => onRevisar(dato, AccionRevision.validar)
                            : null,
                        child: const Text('Validar'),
                      ),
                      TextButton(
                        onPressed: enabled
                            ? () => onRevisar(dato, AccionRevision.corregir)
                            : null,
                        child: const Text('Corregir'),
                      ),
                      TextButton(
                        onPressed: enabled
                            ? () => onRevisar(dato, AccionRevision.rechazar)
                            : null,
                        child: const Text('Rechazar'),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _CorregirDialog extends StatefulWidget {
  const _CorregirDialog({required this.dato});
  final DatoVoz dato;
  @override
  State<_CorregirDialog> createState() => _CorregirDialogState();
}

class _CorregirDialogState extends State<_CorregirDialog> {
  late final _valor = TextEditingController(text: widget.dato.valor);

  @override
  void dispose() {
    _valor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Corregir ${widget.dato.nombre}'),
    content: TextField(
      controller: _valor,
      autofocus: true,
      decoration: const InputDecoration(
        labelText: 'Valor correcto',
        border: OutlineInputBorder(),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          final valor = _valor.text.trim();
          if (valor.isNotEmpty) Navigator.pop(context, valor);
        },
        child: const Text('Guardar'),
      ),
    ],
  );
}
