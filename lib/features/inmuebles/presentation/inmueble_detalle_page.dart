import 'package:material_ui/material_ui.dart';
import '../../../core/widgets/imagen_red.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/inmuebles/inmueble_api_service.dart';
import '../../../domain/inmuebles/inmueble.dart';
import '../../shared/presentation/expediente_location_map.dart';
import 'inmueble_form_dialog.dart';
import 'inmueble_utils.dart';

class InmuebleDetallePage extends StatefulWidget {
  const InmuebleDetallePage({
    super.key,
    required this.accessToken,
    required this.inmuebleId,
    required this.puedeGestionar,
    required this.onBack,
    required this.onOpenExpediente,
    this.service,
  });

  final String accessToken;
  final String inmuebleId;
  final bool puedeGestionar;
  final VoidCallback onBack;
  final ValueChanged<String> onOpenExpediente;
  final InmuebleApiService? service;

  @override
  State<InmuebleDetallePage> createState() => _InmuebleDetallePageState();
}

class _InmuebleDetallePageState extends State<InmuebleDetallePage> {
  late final InmuebleApiService _service;
  late final bool _ownsService;
  InmuebleDetalle? _inmueble;
  bool _loading = true;
  bool _ocupado = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.service == null;
    _service = widget.service ?? InmuebleApiService();
    _cargar();
  }

  @override
  void dispose() {
    if (_ownsService) _service.close();
    super.dispose();
  }

  String _mensaje(Object error) => error is InmuebleApiException
      ? error.message
      : 'No se pudo conectar con el servidor.';

  Future<void> _cargar() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final inmueble = await _service.obtener(
        widget.accessToken,
        widget.inmuebleId,
      );
      if (!mounted) return;
      setState(() {
        _inmueble = inmueble;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _mensaje(error);
      });
    }
  }

  void _aviso(String texto) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(texto)));

  Future<void> _editar() async {
    final guardado = await mostrarFormularioInmueble(
      context,
      accessToken: widget.accessToken,
      service: _service,
      existente: _inmueble,
    );
    if (guardado != null && mounted) {
      setState(() => _inmueble = guardado);
      _aviso('Inmueble actualizado.');
    }
  }

  Future<void> _cambiarEstado() async {
    final inmueble = _inmueble!;
    final archivar = inmueble.activo;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: TC.surface,
        title: Text(
          archivar ? 'Archivar inmueble' : 'Restaurar inmueble',
          style: TextStyle(color: TC.text, fontSize: 16),
        ),
        content: Text(
          archivar
              ? 'El inmueble dejará de aparecer en el listado de activos. '
                    'No se elimina y se puede restaurar después.'
              : 'El inmueble volverá a aparecer entre los activos.',
          style: TextStyle(color: TC.muted, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(archivar ? 'Archivar' : 'Restaurar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    setState(() => _ocupado = true);
    try {
      final actualizado = await _service.cambiarEstado(
        widget.accessToken,
        inmueble.id,
        activo: !archivar,
      );
      if (!mounted) return;
      setState(() => _inmueble = actualizado);
      _aviso(archivar ? 'Inmueble archivado.' : 'Inmueble restaurado.');
    } catch (error) {
      if (mounted) _aviso(_mensaje(error));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _marcarPortada(InmuebleFoto foto) async {
    setState(() => _ocupado = true);
    try {
      await _service.marcarPortada(
        widget.accessToken,
        widget.inmuebleId,
        foto.id,
      );
      final inmueble = await _service.obtener(
        widget.accessToken,
        widget.inmuebleId,
      );
      if (!mounted) return;
      setState(() => _inmueble = inmueble);
      _aviso('Portada actualizada.');
    } catch (error) {
      if (mounted) _aviso(_mensaje(error));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _verFoto(List<InmuebleFoto> fotos, int inicial) async {
    final elegida = await showDialog<InmuebleFoto>(
      context: context,
      builder: (_) => _VisorFotos(
        fotos: fotos,
        inicial: inicial,
        puedeMarcarPortada: widget.puedeGestionar && _inmueble!.activo,
      ),
    );
    if (elegida != null) await _marcarPortada(elegida);
  }

  Widget _card(String titulo, IconData icon, Widget child, {Widget? accion}) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: TC.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: TC.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: TC.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    titulo,
                    style: TextStyle(
                      color: TC.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                ?accion,
              ],
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      );

  Widget _par(String etiqueta, String? valor) {
    if (valor == null || valor.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              etiqueta,
              style: TextStyle(color: TC.soft, fontSize: 11),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: TextStyle(
                color: TC.text,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _banner(InmuebleDetalle i) {
    final url = i.portada?.urlTemporal;
    final ubicacion = [
      if (i.sector != null && i.sector!.isNotEmpty) i.sector!,
      i.ciudad,
      i.provincia,
    ].join(', ');
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: AspectRatio(
        aspectRatio: MediaQuery.sizeOf(context).width < 760 ? 16 / 10 : 21 / 7,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (url == null)
              Container(
                color: TC.surfaceAlt,
                child: Icon(Icons.apartment_outlined, size: 56, color: TC.soft),
              )
            else
              GestureDetector(
                onTap: () => _verFoto(i.fotos, i.fotos.indexOf(i.portada!)),
                child: imagenRed(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(color: TC.surfaceAlt),
                ),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black87],
                  stops: [0.45, 1],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: IgnorePointer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      i.titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${i.tipo.label} · $ubicacion',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!i.activo)
              Positioned(
                right: 12,
                top: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF667488),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Archivado',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _barra(InmuebleDetalle i) => Wrap(
    spacing: 8,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      TextButton.icon(
        onPressed: widget.onBack,
        icon: const Icon(Icons.arrow_back, size: 16),
        label: const Text('Inmuebles'),
      ),
      if (widget.puedeGestionar) ...[
        FilledButton.icon(
          onPressed: _ocupado ? null : _editar,
          icon: const Icon(Icons.edit_outlined, size: 16),
          label: const Text('Editar'),
        ),
        OutlinedButton.icon(
          onPressed: _ocupado ? null : _cambiarEstado,
          icon: Icon(
            i.activo ? Icons.inventory_2_outlined : Icons.unarchive_outlined,
            size: 16,
          ),
          label: Text(i.activo ? 'Archivar' : 'Restaurar'),
        ),
      ],
    ],
  );

  Widget _mapa(InmuebleDetalle i) {
    final direccion = [
      i.direccion,
      if (i.sector != null) i.sector!,
      i.ciudad,
      i.provincia,
    ].join(', ');
    if (i.coordenadas == null) {
      return _card(
        'Ubicación en Google Maps',
        Icons.map_outlined,
        Text(
          widget.puedeGestionar
              ? 'Este inmueble aún no tiene ubicación. Usa «Editar» y coloca el pin en el mapa.'
              : 'Este inmueble aún no tiene ubicación registrada.',
          style: TextStyle(color: TC.muted, fontSize: 12),
        ),
      );
    }
    return _card(
      'Ubicación en Google Maps',
      Icons.map_outlined,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Shift + rueda del mouse para acercar o alejar el mapa.',
            style: TextStyle(color: TC.soft, fontSize: 11),
          ),
          const SizedBox(height: 8),
          ExpedienteLocationMap(
            key: ValueKey('${i.id}-${i.coordenadas}'),
            coordenadas: i.coordenadas,
            address: direccion,
            height: 340,
            selectable: false,
          ),
          const SizedBox(height: 8),
          _par('Coordenadas', i.coordenadas),
          _par('Dirección en Google', i.direccionGoogle),
          _par('Sector', i.sector),
          _par(
            'Altitud',
            i.altitudMetros == null
                ? null
                : '${i.altitudMetros!.toStringAsFixed(0)} m sobre el nivel del mar',
          ),
          if (i.precisionUbicacionMetros != null)
            _par(
              'Precisión',
              '± ${i.precisionUbicacionMetros!.toStringAsFixed(0)} m',
            ),
          _par('Fuente', i.fuenteUbicacion),
        ],
      ),
    );
  }

  Widget _datosGenerales(InmuebleDetalle i) => _card(
    'Datos generales',
    Icons.home_work_outlined,
    Column(
      children: [
        _par('Cliente', i.nombreCliente),
        if (i.esComparable) ...[
          _par('Tipo de registro', 'Comparable'),
          _par('Valor de referencia', formatoDop(i.valorReferenciaDop)),
          _par('Fecha de referencia', i.fechaReferencia),
          _par('Fuente', i.fuenteReferencia),
        ],
        _par('Tipo', i.tipo.label),
        _par('Uso actual', i.usoActual),
        _par('Dirección', i.direccion),
        _par('Sector', i.sector),
        _par('Ciudad', i.ciudad),
        _par('Provincia', i.provincia),
        _par('Área de terreno', formatoArea(i.areaTerreno)),
        _par('Área construida', formatoArea(i.areaConstruida)),
        _par('Año de construcción', i.anioConstruccion?.toString()),
        _par('Registrado', formatoFecha(i.creadoEnUtc)),
        if (i.actualizadoEnUtc != null)
          _par('Actualizado', formatoFecha(i.actualizadoEnUtc!)),
      ],
    ),
  );

  Widget _registro(InmuebleDetalle i) => _card(
    'Registro y catastro',
    Icons.account_balance_outlined,
    i.campos.isEmpty
        ? Text(
            'Sin datos de registro.',
            style: TextStyle(color: TC.muted, fontSize: 12),
          )
        : Column(
            children: [
              for (final entry in InmuebleDetalle.camposTexto.entries)
                _par(entry.value, i.campos[entry.key]),
            ],
          ),
  );

  Widget _galeria(InmuebleDetalle i) => _card(
    'Galería de fotos (${i.fotos.length})',
    Icons.photo_library_outlined,
    i.fotos.isEmpty
        ? Text(
            'Aún no hay fotos. Las fotos las sube el tasador durante la visita.',
            style: TextStyle(color: TC.muted, fontSize: 12),
          )
        : LayoutBuilder(
            builder: (context, c) {
              final columnas = c.maxWidth < 520
                  ? 2
                  : (c.maxWidth < 900 ? 3 : 5);
              const gap = 8.0;
              final lado = (c.maxWidth - gap * (columnas - 1)) / columnas;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var n = 0; n < i.fotos.length; n++)
                    GestureDetector(
                      onTap: () => _verFoto(i.fotos, n),
                      child: SizedBox(
                        width: lado,
                        height: lado,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (i.fotos[n].urlTemporal != null)
                                imagenRed(
                                  i.fotos[n].urlTemporal!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      Container(color: TC.surfaceAlt),
                                )
                              else
                                Container(color: TC.surfaceAlt),
                              if (i.fotos[n].esPortada)
                                Positioned(
                                  left: 6,
                                  top: 6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: TC.blue,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Text(
                                      'Portada',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
  );

  Widget _expedientes(InmuebleDetalle i) => _card(
    'Historial de expedientes (${i.expedientes.length})',
    Icons.folder_open_outlined,
    i.expedientes.isEmpty
        ? Text(
            'Este inmueble aún no tiene expedientes.',
            style: TextStyle(color: TC.muted, fontSize: 12),
          )
        : Column(
            children: [
              for (final e in i.expedientes)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => widget.onOpenExpediente(e.id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e.codigo,
                                style: TextStyle(
                                  color: TC.text,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${e.tipoServicio.label} · ${e.estado.label} · '
                                'Recibido ${formatoFecha(e.fechaRecepcionUtc)}',
                                style: TextStyle(color: TC.muted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        if (e.valorTasacionDop != null)
                          Text(
                            formatoDop(e.valorTasacionDop),
                            style: TextStyle(
                              color: TC.text,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        Icon(Icons.chevron_right, size: 18, color: TC.soft),
                      ],
                    ),
                  ),
                ),
            ],
          ),
  );

  Widget _datosValidados(InmuebleDetalle i) {
    final grupos = <String, List<InmuebleDato>>{};
    for (final d in i.datos) {
      grupos.putIfAbsent(d.grupo ?? 'General', () => []).add(d);
    }
    return _card(
      'Datos del levantamiento (${i.datos.length})',
      Icons.fact_check_outlined,
      i.datos.isEmpty
          ? Text(
              'Aún no hay datos capturados para este inmueble.',
              style: TextStyle(color: TC.muted, fontSize: 12),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final entry in grupos.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 6),
                    child: Text(
                      entry.key,
                      style: TextStyle(
                        color: TC.blue,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  for (final d in entry.value)
                    _par(
                      d.validado
                          ? d.nombre
                          : '${d.nombre} · Pendiente de validar',
                      d.valor,
                    ),
                ],
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _inmueble == null) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final i = _inmueble;
    if (i == null) {
      return Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: widget.onBack,
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('Inmuebles'),
            ),
          ),
          Text(
            _error ?? 'No se pudo cargar el inmueble.',
            style: TextStyle(color: TC.muted, fontSize: 13),
          ),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: _cargar, child: const Text('Reintentar')),
        ],
      );
    }
    final ancho = MediaQuery.sizeOf(context).width >= 1100;
    final izquierda = [_datosGenerales(i), _registro(i), _datosValidados(i)];
    final derecha = [_mapa(i), _galeria(i), _expedientes(i)];
    Widget columna(List<Widget> hijos) => Column(
      children: [
        for (final h in hijos)
          Padding(padding: const EdgeInsets.only(bottom: 14), child: h),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _barra(i),
        const SizedBox(height: 10),
        _banner(i),
        const SizedBox(height: 14),
        if (ancho)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 4, child: columna(izquierda)),
              const SizedBox(width: 14),
              Expanded(flex: 6, child: columna(derecha)),
            ],
          )
        else
          columna([derecha[0], ...izquierda, derecha[1], derecha[2]]),
      ],
    );
  }
}

class _VisorFotos extends StatefulWidget {
  const _VisorFotos({
    required this.fotos,
    required this.inicial,
    required this.puedeMarcarPortada,
  });

  final List<InmuebleFoto> fotos;
  final int inicial;
  final bool puedeMarcarPortada;

  @override
  State<_VisorFotos> createState() => _VisorFotosState();
}

class _VisorFotosState extends State<_VisorFotos> {
  late int _indice = widget.inicial < 0 ? 0 : widget.inicial;

  @override
  Widget build(BuildContext context) {
    final foto = widget.fotos[_indice];
    return Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Expanded(
            child: foto.urlTemporal == null
                ? const Center(child: Icon(Icons.broken_image, size: 40))
                : InteractiveViewer(
                    child: Center(
                      child: imagenRed(
                        foto.urlTemporal!,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                IconButton(
                  onPressed: _indice > 0
                      ? () => setState(() => _indice--)
                      : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  '${_indice + 1} / ${widget.fotos.length}'
                  '${foto.descripcion == null ? '' : ' · ${foto.descripcion}'}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                IconButton(
                  onPressed: _indice < widget.fotos.length - 1
                      ? () => setState(() => _indice++)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
                const Spacer(),
                if (widget.puedeMarcarPortada && !foto.esPortada)
                  TextButton.icon(
                    onPressed: () => Navigator.pop(context, foto),
                    icon: const Icon(Icons.star_outline, size: 16),
                    label: const Text('Usar como portada'),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cerrar'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
