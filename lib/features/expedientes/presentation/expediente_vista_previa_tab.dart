import 'package:material_ui/material_ui.dart';
import '../../../core/widgets/imagen_red.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/expedientes/documentos_api_service.dart';
import '../../../data/expedientes/expediente_api_service.dart';
import '../../../data/inmuebles/inmueble_api_service.dart';
import '../../../domain/expedientes/documento_expediente.dart';
import '../../../domain/expedientes/expediente_detalle.dart';
import '../../../domain/inmuebles/inmueble.dart';
import 'informe_tasacion_vista_previa.dart';

class ExpedienteVistaPreviaTab extends StatefulWidget {
  const ExpedienteVistaPreviaTab({
    super.key,
    required this.detail,
    required this.token,
    required this.onChanged,
    required this.onAsignarComparables,
  });

  final ExpedienteDetalle detail;
  final String token;
  final Future<void> Function() onChanged;
  final Future<void> Function() onAsignarComparables;

  @override
  State<ExpedienteVistaPreviaTab> createState() =>
      _ExpedienteVistaPreviaTabState();
}

class _ExpedienteVistaPreviaTabState extends State<ExpedienteVistaPreviaTab> {
  final _inmuebles = InmuebleApiService();
  final _documentosApi = DocumentosApiService();
  final _expedientes = ExpedienteApiService();
  InmuebleDetalle? _inmueble;
  List<DocumentoExpediente> _documentos = const [];
  final Map<String, Uri> _urlsDocumentos = {};
  final Map<String, String> _erroresDocumento = {};
  bool _loading = true;
  bool _busy = false;
  String? _error;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ExpedienteVistaPreviaTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.detail.id != widget.detail.id ||
        oldWidget.token != widget.token) {
      _load();
    }
  }

  @override
  void dispose() {
    _inmuebles.close();
    _documentosApi.close();
    _expedientes.close();
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    setState(() {
      _loading = true;
      _error = null;
      _urlsDocumentos.clear();
      _erroresDocumento.clear();
    });
    try {
      final values = await Future.wait<Object>([
        _inmuebles.obtener(widget.token, widget.detail.inmueble.id),
        _documentosApi.listar(widget.token, widget.detail.id),
      ]);
      final inmueble = values[0] as InmuebleDetalle;
      final documentos = values[1] as List<DocumentoExpediente>;
      await Future.wait(
        documentos.map((documento) async {
          try {
            _urlsDocumentos[documento.id] = await _documentosApi.obtenerUrl(
              widget.token,
              widget.detail.id,
              documento.id,
            );
          } catch (error) {
            _erroresDocumento[documento.id] = error.toString();
          }
        }),
      );
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _inmueble = inmueble;
        _documentos = documentos;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _runAction(
    Future<void> Function() action,
    String successMessage,
  ) async {
    setState(() => _busy = true);
    try {
      await action();
      await widget.onChanged();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage)),
      );
    } on ExpedienteApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message ?? 'No se pudo actualizar el expediente.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo completar la acción: $error')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _aprobarRevision() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Aprobar revisión'),
        content: const Text(
          'El expediente pasará a Firma y quedará disponible para el firmante asignado.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Aprobar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    await _runAction(
      () => _expedientes.aprobarRevision(
        accessToken: widget.token,
        expedienteId: widget.detail.id,
      ),
      'Revisión aprobada. El expediente pasó a Firma.',
    );
  }

  Future<void> _devolverRevision() async {
    final controller = TextEditingController();
    final comentario = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Devolver para correcciones'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          maxLength: 2000,
          decoration: const InputDecoration(
            labelText: 'Observaciones requeridas',
            hintText: 'Describe qué debe corregirse o completarse.',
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
              final value = controller.text.trim();
              if (value.isNotEmpty) Navigator.pop(context, value);
            },
            child: const Text('Devolver'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (comentario == null || !mounted) return;
    await _runAction(
      () => _expedientes.devolverRevision(
        accessToken: widget.token,
        expedienteId: widget.detail.id,
        comentario: comentario,
      ),
      'Expediente devuelto al responsable con tus observaciones.',
    );
  }

  Future<void> _completarComparables() => _runAction(
    () => _expedientes.completarComparables(
      accessToken: widget.token,
      expedienteId: widget.detail.id,
    ),
    'Comparables completados. El expediente volvió al revisor.',
  );

  Future<void> _abrirDocumento(DocumentoExpediente documento) async {
    try {
      final url = await _documentosApi.obtenerUrl(
        widget.token,
        widget.detail.id,
        documento.id,
      );
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw StateError('No se pudo abrir el documento.');
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo abrir el documento: $error')),
      );
    }
  }

  bool get _reviewVisible =>
      widget.detail.permisos.puedeCompletarComparables ||
      widget.detail.permisos.puedeAprobarRevision ||
      widget.detail.permisos.puedeDevolverRevision;

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 70),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return _Section(
        title: 'Vista previa del expediente',
        children: [
          Text(_error!, style: const TextStyle(color: Color(0xFFB42318))),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ),
        ],
      );
    }

    final inmueble = _inmueble!;
    final detail = widget.detail;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 720;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _hero(inmueble),
            const SizedBox(height: 14),
            PanelRevisionExpediente(
              permisos: widget.detail.permisos,
              busy: _busy,
              onCompletarComparables: _completarComparables,
              onAprobar: _aprobarRevision,
              onDevolver: _devolverRevision,
              onAsignarComparables: widget.onAsignarComparables,
            ),
            if (_reviewVisible) const SizedBox(height: 14),
            InformeTasacionVistaPrevia(expediente: detail, inmueble: inmueble),
            const SizedBox(height: 22),
            Text(
              'Información y anexos del expediente',
              style: TextStyle(
                color: TC.text,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: compact
                      ? constraints.maxWidth
                      : (constraints.maxWidth - 12) / 2,
                  child: _clientPanel(),
                ),
                SizedBox(
                  width: compact
                      ? constraints.maxWidth
                      : (constraints.maxWidth - 12) / 2,
                  child: _valuationPanel(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _propertyPanel(inmueble, compact),
            if (inmueble.datos.isNotEmpty) ...[
              const SizedBox(height: 14),
              _dynamicDataPanel(inmueble, compact),
            ],
            const SizedBox(height: 14),
            _photosPanel(inmueble, compact),
            const SizedBox(height: 14),
            _documentsPanel(compact),
            if (detail.movimientos.isNotEmpty) ...[
              const SizedBox(height: 14),
              _historyPanel(detail),
            ],
            if (detail.observaciones?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 14),
              _Section(
                title: 'Observaciones del expediente',
                children: [Text(detail.observaciones!)],
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _hero(InmuebleDetalle inmueble) {
    final cover = inmueble.portada?.urlTemporal;
    return Container(
      height: 245,
      decoration: BoxDecoration(
        color: const Color(0xFF17324F),
        borderRadius: BorderRadius.circular(14),
        image: cover == null
            ? null
            : DecorationImage(
                image: proveedorImagen(cover),
                fit: BoxFit.cover,
                onError: (_, _) {},
              ),
      ),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: .08),
              Colors.black.withValues(alpha: .78),
            ],
          ),
        ),
        alignment: Alignment.bottomLeft,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Badge(widget.detail.codigo),
                _Badge(widget.detail.estado.label),
                _Badge(widget.detail.etapa.label),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              inmueble.titulo.isEmpty ? inmueble.tipo.label : inmueble.titulo,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              [
                inmueble.direccion,
                inmueble.sector,
                inmueble.ciudad,
                inmueble.provincia,
              ].whereType<String>().where((value) => value.trim().isNotEmpty).join(', '),
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _clientPanel() {
    final client = widget.detail.cliente;
    final clientName =
        client.razonSocial?.trim().isNotEmpty == true
        ? client.razonSocial!
        : client.nombreCompleto;
    return _Section(
      title: 'Cliente',
      children: [
        _field('Nombre / razón social', clientName),
        _field('Documento', '${client.tipoDocumento.label} · ${client.numeroDocumento}'),
        if (client.correoElectronico?.isNotEmpty == true)
          _field('Correo', client.correoElectronico!),
        if (client.telefono?.isNotEmpty == true)
          _field('Teléfono', client.telefono!),
        if (client.direccion?.isNotEmpty == true)
          _field(
            'Dirección',
            [
              client.direccion,
              client.sector,
              client.ciudad,
              client.provincia,
            ].whereType<String>().where((value) => value.isNotEmpty).join(', '),
          ),
      ],
    );
  }

  Widget _valuationPanel() {
    final detail = widget.detail;
    return _Section(
      title: 'Tasación y responsables',
      children: [
        _field(
          'Valor de tasación',
          detail.valorTasacionDop == null
              ? 'Pendiente'
              : 'DOP ${detail.valorTasacionDop!.toStringAsFixed(2)}',
          highlight: true,
        ),
        _field('Fecha de recepción', _date(detail.fechaRecepcionUtc)),
        if (detail.fechaTasacion != null)
          _field('Fecha de tasación', _date(detail.fechaTasacion!)),
        if (detail.tasador != null)
          _field('Tasador', detail.tasador!.nombreCompleto),
        if (detail.revisor != null)
          _field('Revisor asignado', detail.revisor!.nombreCompleto),
        if (detail.firmante != null)
          _field('Firmante', detail.firmante!.nombreCompleto),
      ],
    );
  }

  Widget _propertyPanel(InmuebleDetalle inmueble, bool compact) {
    final fields = <(String, String)>[
      ('Tipo de inmueble', inmueble.tipo.label),
      ('Uso actual', inmueble.usoActual),
      if (inmueble.areaTerreno != null)
        ('Área de terreno', '${inmueble.areaTerreno} m²'),
      if (inmueble.areaConstruida != null)
        ('Área construida', '${inmueble.areaConstruida} m²'),
      if (inmueble.anioConstruccion != null)
        ('Año de construcción', '${inmueble.anioConstruccion}'),
      if (inmueble.direccionGoogle?.isNotEmpty == true)
        ('Dirección verificada', inmueble.direccionGoogle!),
      if (inmueble.coordenadas != null)
        ('Coordenadas', inmueble.coordenadas!),
      ...inmueble.campos.entries.map((entry) => (entry.key, entry.value)),
    ];
    return _Section(
      title: 'Datos del inmueble',
      subtitle: 'Identificación, ubicación y datos registrales',
      children: [
        _responsiveFields(fields, compact),
      ],
    );
  }

  Widget _dynamicDataPanel(InmuebleDetalle inmueble, bool compact) {
    final grouped = <String, List<InmuebleDato>>{};
    for (final dato in inmueble.datos) {
      final group = dato.grupo?.trim().isNotEmpty == true
          ? dato.grupo!.trim()
          : 'Datos adicionales';
      grouped.putIfAbsent(group, () => []).add(dato);
    }
    return _Section(
      title: 'Características y levantamiento',
      subtitle:
          'Se muestran todas las instancias registradas, incluso cuando se repite el nombre.',
      children: [
        for (final entry in grouped.entries) ...[
          Text(
            entry.key,
            style: TextStyle(
              color: TC.blue,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          _responsiveFields(_fieldsFor(entry.value), compact),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  List<(String, String)> _fieldsFor(List<InmuebleDato> datos) {
    final totals = <String, int>{};
    for (final dato in datos) {
      totals.update(dato.nombre, (count) => count + 1, ifAbsent: () => 1);
    }
    final seen = <String, int>{};
    final fields = <(String, String)>[];
    for (final dato in datos) {
      final instance = seen.update(
        dato.nombre,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
      final repeated = totals[dato.nombre]! > 1 ? ' · $instance' : '';
      final validation = dato.validado ? '' : ' · Pendiente de validar';
      fields.add(('${dato.nombre}$repeated$validation', dato.valor));
    }
    return fields;
  }

  Widget _photosPanel(InmuebleDetalle inmueble, bool compact) {
    final photos = inmueble.fotos;
    return _Section(
      title: 'Fotografías del inmueble',
      subtitle: '${photos.length} fotografía${photos.length == 1 ? '' : 's'}',
      children: [
        if (photos.isEmpty)
          const Text('No hay fotografías registradas.')
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: photos.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: compact ? 2 : 4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.25,
            ),
            itemBuilder: (context, index) {
              final photo = photos[index];
              return ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (photo.urlTemporal != null)
                      imagenRed(
                        photo.urlTemporal!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _imagePlaceholder(),
                      )
                    else
                      _imagePlaceholder(),
                    if (photo.esPortada)
                      const Positioned(
                        top: 8,
                        left: 8,
                        child: _Badge('Portada'),
                      ),
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom: 8,
                      child: Text(
                        photo.descripcion?.trim().isNotEmpty == true
                            ? photo.descripcion!
                            : photo.nombreArchivo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          shadows: [Shadow(blurRadius: 4)],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _documentsPanel(bool compact) {
    return _Section(
      title: 'Documentos del expediente',
      subtitle: 'Imágenes visibles en la vista previa; otros formatos se abren aparte.',
      children: [
        if (_documentos.isEmpty)
          const Text('No hay documentos registrados.')
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _documentos.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: compact ? 1 : 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              mainAxisExtent: 118,
            ),
            itemBuilder: (context, index) {
              final documento = _documentos[index];
              final url = _urlsDocumentos[documento.id];
              final isImage =
                  documento.tipoContenido?.toLowerCase().startsWith('image/') ??
                  _isImageName(documento.nombre);
              return InkWell(
                onTap: url == null ? null : () => _abrirDocumento(documento),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: TC.surfaceAlt,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: TC.border),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 105,
                        height: double.infinity,
                        child: url != null && isImage
                            ? imagenRed(
                                url.toString(),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _documentIcon(),
                              )
                            : _documentIcon(),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                documento.nombre,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: TC.text,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                [
                                  documento.tipo.label,
                                  if (documento.lado != null)
                                    documento.lado!.label,
                                  documento.estado.label,
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: TC.muted, fontSize: 9),
                              ),
                              if (_erroresDocumento.containsKey(documento.id))
                                Text(
                                  'Vista no disponible: ${_erroresDocumento[documento.id]}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFFB42318),
                                    fontSize: 8,
                                  ),
                                )
                              else
                                Text(
                                  url == null
                                      ? 'Cargando enlace...'
                                      : 'Toca para abrir',
                                  style: TextStyle(
                                    color: TC.blue,
                                    fontSize: 9,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _historyPanel(ExpedienteDetalle detail) => _Section(
    title: 'Historial de gestión',
    subtitle: 'Registro de asignaciones, cambios de etapa y observaciones.',
    children: [
      for (var index = 0; index < detail.movimientos.length; index++) ...[
        if (index > 0) Divider(height: 18, color: TC.border),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Icon(
                Icons.circle,
                size: 8,
                color: index == 0 ? TC.blue : TC.soft,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    detail.movimientos[index].tipoMovimiento.label,
                    style: TextStyle(
                      color: TC.text,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${detail.movimientos[index].usuario.nombreCompleto} · '
                    '${_dateTime(detail.movimientos[index].creadoEnUtc)}',
                    style: TextStyle(color: TC.muted, fontSize: 9),
                  ),
                  if (detail.movimientos[index].comentario?.isNotEmpty == true)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        detail.movimientos[index].comentario!,
                        style: TextStyle(color: TC.text, fontSize: 10),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    ],
  );

  Widget _responsiveFields(List<(String, String)> fields, bool compact) {
    return Wrap(
      spacing: 14,
      runSpacing: 14,
      children: [
        for (final field in fields)
          SizedBox(
            width: compact ? double.infinity : 230,
            child: _field(field.$1, field.$2),
          ),
      ],
    );
  }

  Widget _field(String label, String? value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              color: TC.soft,
              fontSize: 8,
              fontWeight: FontWeight.w800,
              letterSpacing: .5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value?.trim().isNotEmpty == true ? value! : 'No registrado',
            style: TextStyle(
              color: highlight ? TC.blue : TC.text,
              fontSize: highlight ? 17 : 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() => Container(
    color: TC.surfaceAlt,
    alignment: Alignment.center,
    child: Icon(Icons.image_outlined, color: TC.soft, size: 30),
  );

  Widget _documentIcon() => Container(
    color: TC.surfaceAlt,
    alignment: Alignment.center,
    child: Icon(Icons.description_outlined, color: TC.blue, size: 30),
  );

  String _date(DateTime date) {
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
  }

  String _dateTime(DateTime date) {
    final local = date.toLocal();
    return '${_date(local)} ${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  bool _isImageName(String name) {
    final lower = name.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp');
  }
}

class PanelRevisionExpediente extends StatelessWidget {
  const PanelRevisionExpediente({
    super.key,
    required this.permisos,
    required this.busy,
    required this.onCompletarComparables,
    required this.onAprobar,
    required this.onDevolver,
    required this.onAsignarComparables,
  });

  final ExpedientePermisosDetalle permisos;
  final bool busy;
  final VoidCallback onCompletarComparables;
  final VoidCallback onAprobar;
  final VoidCallback onDevolver;
  final VoidCallback onAsignarComparables;

  @override
  Widget build(BuildContext context) {
    if (!permisos.puedeCompletarComparables &&
        !permisos.puedeAprobarRevision &&
        !permisos.puedeDevolverRevision) {
      return const SizedBox.shrink();
    }
    final comparables = permisos.puedeCompletarComparables;
    return _Section(
      title: comparables ? 'Tarea de Comparables' : 'Revisión del expediente',
      subtitle: comparables
          ? 'Al completar, la responsabilidad regresará al revisor asignado.'
          : 'Esta sección solo está disponible para el responsable revisor asignado.',
      children: [
        if (comparables)
          const Text(
            'Verifica los comparables y los datos del inmueble antes de confirmar que esta tarea está lista.',
          )
        else
          const Text(
            'Revisa la valoración, los datos levantados, las fotografías y los documentos adjuntos.',
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (comparables)
              FilledButton.icon(
                onPressed: busy ? null : onCompletarComparables,
                icon: busy
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.task_alt),
                label: const Text('Completar Comparables'),
              ),
            if (permisos.puedeAprobarRevision ||
                permisos.puedeDevolverRevision)
              FilledButton.icon(
                onPressed: busy || !permisos.puedeAprobarRevision
                    ? null
                    : onAprobar,
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Aprobar y enviar a Firma'),
              ),
            if (!comparables &&
                !permisos.puedeAprobarRevision &&
                permisos.puedeAsignarResponsableComparables)
              OutlinedButton.icon(
                onPressed: busy ? null : onAsignarComparables,
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Asignar responsable de Comparables'),
              ),
            if (permisos.puedeDevolverRevision)
              OutlinedButton.icon(
                onPressed: busy ? null : onDevolver,
                icon: const Icon(Icons.assignment_return_outlined),
                label: const Text('Devolver con observaciones'),
              ),
          ],
        ),
        if (permisos.puedeDevolverRevision &&
            !permisos.puedeAprobarRevision) ...[
          const SizedBox(height: 8),
          Text(
            comparables
                ? 'Completa tu tarea de Comparables para habilitar la aprobación.'
                : 'Asigna un responsable de Comparables. Cuando complete su tarea y devuelva el expediente, podrás aprobar la revisión.',
            style: TextStyle(color: TC.muted, fontSize: 10),
          ),
        ],
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.children,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: TC.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: TC.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: TC.text,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 3),
          Text(subtitle!, style: TextStyle(color: TC.muted, fontSize: 10)),
        ],
        const SizedBox(height: 13),
        ...children,
      ],
    ),
  );
}

class _Badge extends StatelessWidget {
  const _Badge(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .16),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withValues(alpha: .25)),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 9,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}
