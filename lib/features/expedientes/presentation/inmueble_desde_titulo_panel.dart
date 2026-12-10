import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/expedientes/documentos_api_service.dart';
import '../../../domain/enums.dart';
import '../../../domain/expedientes/documento_expediente.dart';
import 'cliente_desde_cedula_panel.dart';
import 'documentos/subir_documento_dialog.dart';

class InmuebleDesdeTituloPanel extends StatefulWidget {
  const InmuebleDesdeTituloPanel({
    super.key,
    required this.accessToken,
    required this.clienteId,
    required this.clienteNombre,
    required this.inmuebles,
    required this.inmuebleSeleccionadoId,
    required this.onInmuebles,
    required this.onSeleccionar,
    this.service,
    this.seleccionarArchivo = seleccionarArchivoCedula,
  });

  final String accessToken;
  final String? clienteId;
  final String? clienteNombre;
  final List<InmuebleExtraido> inmuebles;
  final String? inmuebleSeleccionadoId;
  final ValueChanged<List<InmuebleExtraido>> onInmuebles;
  final ValueChanged<InmuebleExtraido> onSeleccionar;
  final DocumentosApiService? service;
  final Future<ArchivoCedula?> Function() seleccionarArchivo;

  @override
  State<InmuebleDesdeTituloPanel> createState() =>
      _InmuebleDesdeTituloPanelState();
}

class _InmuebleDesdeTituloPanelState extends State<InmuebleDesdeTituloPanel> {
  late final DocumentosApiService _service;
  late final bool _ownsService;
  ArchivoCedula? _archivo;
  String? _contenido;
  String? _documentoId;
  DatosExtraidos? _datos;
  List<TextEditingController> _valores = [];
  bool _revisado = false;
  bool _propietarioConfirmado = false;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.service == null;
    _service = widget.service ?? DocumentosApiService();
  }

  @override
  void dispose() {
    for (final controller in _valores) {
      controller.dispose();
    }
    if (_ownsService) _service.close();
    super.dispose();
  }

  Future<void> _seleccionarArchivo() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final archivo = await widget.seleccionarArchivo();
      if (archivo == null || !mounted) return;
      final contenido = validarArchivoDocumento(archivo.nombre, archivo.bytes);
      setState(() {
        _archivo = archivo;
        _contenido = contenido;
        _documentoId = null;
        _datos = null;
        _revisado = false;
        _propietarioConfirmado = false;
      });
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      debugPrint('Error al seleccionar el título: $error');
      if (mounted) setState(() => _error = 'No se pudo leer el archivo.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _procesar() async {
    final archivo = _archivo;
    final contenido = _contenido;
    if (archivo == null || contenido == null) return;
    setState(() {
      _loading = true;
      _error = null;
      _datos = null;
      _revisado = false;
      _propietarioConfirmado = false;
    });
    try {
      final id =
          _documentoId ??
          await _service.subirTemporal(
            token: widget.accessToken,
            tipo: TipoDocumento.titulo,
            nombre: archivo.nombre,
            tipoContenido: contenido,
            bytes: archivo.bytes,
          );
      if (!mounted) return;
      _documentoId = id;
      final datos = await _service.procesarTemporal(widget.accessToken, id);
      if (!mounted) return;
      for (final controller in _valores) {
        controller.dispose();
      }
      setState(() {
        _datos = datos;
        _valores = [
          for (final dato in datos.sugerencias)
            TextEditingController(text: dato.valor ?? ''),
        ];
        _revisado = false;
        _propietarioConfirmado = false;
        if (datos.estado != 'Transcrito' || datos.sugerencias.isEmpty) {
          _error =
              'No hay datos listos para revisión (estado: ${datos.estado}). '
              'Intenta procesar de nuevo o selecciona otro archivo.';
        }
      });
    } on DocumentoApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      debugPrint('Error al procesar el título: $error');
      if (mounted) setState(() => _error = 'No se pudo procesar el título.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirmar() async {
    final datos = _datos;
    final id = _documentoId;
    final clienteId = widget.clienteId;
    if (datos == null || id == null || clienteId == null) return;
    if (!_revisado || !_propietarioConfirmado) {
      setState(
        () => _error =
            'Revisa los datos y confirma al propietario antes de continuar.',
      );
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final resultado = await _service.confirmarTituloTemporal(
        token: widget.accessToken,
        documentoId: id,
        clienteId: clienteId,
        datos: [
          for (var i = 0; i < datos.sugerencias.length; i++)
            {
              'clave': datos.sugerencias[i].clave,
              'nombreVisible': datos.sugerencias[i].nombre,
              'valor': _valores[i].text.trim(),
              'tipoDato': datos.sugerencias[i].tipoDato,
              'confianza': datos.sugerencias[i].confianza,
              'validado': true,
            },
        ],
      );
      if (!mounted) return;
      if (resultado.requiereSeleccionCliente ||
          resultado.clienteId != clienteId ||
          resultado.inmuebles.isEmpty) {
        setState(() {
          _datos = null;
          _documentoId = null;
          _error =
              'La respuesta no contiene inmuebles para el cliente '
              'seleccionado. Comprueba en el directorio si el inmueble se '
              'creó antes de volver a intentarlo.';
        });
        return;
      }
      widget.onInmuebles(resultado.inmuebles);
      setState(() {
        _archivo = null;
        _contenido = null;
        _documentoId = null;
        _datos = null;
        _revisado = false;
        _propietarioConfirmado = false;
      });
    } on DocumentoApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      debugPrint('Error al confirmar el título: $error');
      if (mounted) {
        setState(
          () => _error =
              'No se pudo confirmar el título. Comprueba '
              'si el inmueble se creó antes de reintentar.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _ayuda(DatoExtraido dato) {
    final partes = <String>[
      if (dato.confianza != null)
        'Confianza ${(dato.confianza! * 100).toStringAsFixed(0)}%',
      if (dato.clave.startsWith('area_')) 'm²',
      if (dato.clave.startsWith('porcentaje_')) '%',
    ];
    return partes.isEmpty ? null : partes.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final datos = _datos;
    final listo =
        datos != null &&
        datos.estado == 'Transcrito' &&
        datos.sugerencias.isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TC.blue.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.blue.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Crear o buscar inmueble desde un título',
            style: TextStyle(
              color: TC.text,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Sube títulos uno por uno, revisa los datos y selecciona el inmueble '
            'que usarás en este expediente. PDF, JPG, PNG o TIFF, máximo 20 MB.',
            style: TextStyle(color: TC.muted, fontSize: 12, height: 1.4),
          ),
          if (widget.clienteId == null) ...[
            const SizedBox(height: 10),
            Text(
              'Para usar un título, vuelve al paso anterior y selecciona un '
              'cliente existente o créalo desde su cédula. La creación manual '
              'del inmueble sigue disponible abajo.',
              style: TextStyle(color: TC.muted, fontSize: 12),
            ),
          ] else ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _loading ? null : _seleccionarArchivo,
                  icon: const Icon(Icons.upload_file, size: 16),
                  label: Text(
                    _archivo == null ? 'Seleccionar título' : 'Cambiar archivo',
                  ),
                ),
                if (_archivo != null)
                  Text(
                    _archivo!.nombre,
                    style: TextStyle(color: TC.muted, fontSize: 12),
                  ),
                if (_archivo != null)
                  FilledButton(
                    onPressed: _loading ? null : _procesar,
                    child: Text(
                      datos == null ? 'Leer título' : 'Volver a leer',
                    ),
                  ),
                if (_loading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            if (listo) ...[
              const SizedBox(height: 14),
              Text(
                'DATOS DETECTADOS · revisa y corrige',
                style: TextStyle(
                  color: TC.soft,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
              for (var i = 0; i < datos.sugerencias.length; i++)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: TextField(
                    controller: _valores[i],
                    enabled: !_loading,
                    onChanged: (_) => setState(() {
                      _revisado = false;
                      _propietarioConfirmado = false;
                    }),
                    decoration: InputDecoration(
                      labelText: datos.sugerencias[i].nombre,
                      helperText: _ayuda(datos.sugerencias[i]),
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              Material(
                color: Colors.transparent,
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _revisado,
                  title: const Text(
                    'Revisé los datos con el título original',
                    style: TextStyle(fontSize: 12),
                  ),
                  onChanged: _loading
                      ? null
                      : (value) => setState(() => _revisado = value == true),
                ),
              ),
              Material(
                color: Colors.transparent,
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _propietarioConfirmado,
                  title: Text(
                    'Confirmo que ${widget.clienteNombre ?? 'el cliente seleccionado'} es el propietario',
                    style: const TextStyle(fontSize: 12),
                  ),
                  onChanged: _loading
                      ? null
                      : (value) => setState(
                          () => _propietarioConfirmado = value == true,
                        ),
                ),
              ),
              FilledButton.icon(
                onPressed: _loading ? null : _confirmar,
                icon: const Icon(Icons.check, size: 16),
                label: const Text('Confirmar título'),
              ),
            ],
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(color: Color(0xFFBD4D50), fontSize: 12),
            ),
          ],
          if (widget.inmuebles.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'INMUEBLES DEL TÍTULO',
              style: TextStyle(
                color: TC.text,
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
            for (final inmueble in widget.inmuebles)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: OutlinedButton(
                  onPressed: _loading
                      ? null
                      : () => widget.onSeleccionar(inmueble),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      [
                        '${inmueble.titulo} · ${inmueble.creado ? 'Creado' : 'Existente'}',
                        if (inmueble.matricula != null)
                          'Matrícula ${inmueble.matricula}',
                        if (inmueble.unidad != null)
                          'Unidad ${inmueble.unidad}',
                        if (inmueble.condominio != null) inmueble.condominio!,
                        if (inmueble.area != null) '${inmueble.area} m²',
                        if (widget.inmuebleSeleccionadoId == inmueble.id)
                          'Seleccionado',
                      ].join(' · '),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
