import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/clientes/cliente_api_service.dart';
import '../../../domain/clientes/cliente.dart';

const _meses = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic', //
];

String _fecha(String? raw) {
  if (raw == null) return '—';
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return '—';
  final hasZone = raw.endsWith('Z') || RegExp(r'[+-]\d\d:\d\d$').hasMatch(raw);
  final d =
      (hasZone
              ? parsed
              : DateTime.utc(
                  parsed.year,
                  parsed.month,
                  parsed.day,
                  parsed.hour,
                  parsed.minute,
                ))
          .toLocal();
  return '${d.day} ${_meses[d.month - 1]} ${d.year}';
}

String _tamano(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

class ClienteDetallePage extends StatefulWidget {
  const ClienteDetallePage({
    super.key,
    required this.accessToken,
    required this.clienteId,
    required this.onBack,
    required this.onOpenExpediente,
    this.service,
  });

  final String accessToken;
  final String clienteId;
  final VoidCallback onBack;
  final ValueChanged<String> onOpenExpediente;
  final ClienteApiService? service;

  @override
  State<ClienteDetallePage> createState() => _ClienteDetallePageState();
}

class _ClienteDetallePageState extends State<ClienteDetallePage> {
  late final ClienteApiService _service;
  late final bool _ownsService;
  ClienteDetalle? _cliente;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.service == null;
    _service = widget.service ?? ClienteApiService();
    _cargar();
  }

  @override
  void dispose() {
    if (_ownsService) _service.close();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final cliente = await _service.obtenerPorId(
        accessToken: widget.accessToken,
        id: widget.clienteId,
      );
      if (!mounted) return;
      setState(() {
        _cliente = cliente;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error is ClienteApiException && error.statusCode == 404
            ? 'El cliente no existe.'
            : 'No se pudo cargar el cliente.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cliente = _cliente;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: widget.onBack,
            icon: const Icon(Icons.arrow_back, size: 16),
            label: const Text('Volver a clientes'),
          ),
        ),
        const SizedBox(height: 6),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null || cliente == null)
          _Panel(
            child: Column(
              children: [
                Text(
                  _error ?? 'No se pudo cargar el cliente.',
                  style: TextStyle(color: TC.muted, fontSize: 13),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: _cargar,
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          )
        else
          ..._content(cliente),
      ],
    );
  }

  List<Widget> _content(ClienteDetalle c) {
    final activoColor = c.activo
        ? const Color(0xFF23845C)
        : const Color(0xFF667488);
    return [
      Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            c.nombreCompleto,
            style: TextStyle(
              color: TC.text,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          _Chip(c.activo ? 'Activo' : 'Inactivo', activoColor),
          _Chip(c.tipoCliente.label, const Color(0xFF3973DD)),
          if (c.estadoAdministrativo != null)
            _Chip(c.estadoAdministrativo!, const Color(0xFFA76510)),
        ],
      ),
      const SizedBox(height: 14),
      _Panel(
        title: 'INFORMACIÓN GENERAL',
        child: _infoGrid([
          _Field(
            'Documento',
            '${c.tipoDocumento.label} ${c.numeroDocumento}',
          ),
          if (c.razonSocial != null) _Field('Razón social', c.razonSocial),
          if (c.nombre != null) _Field('Nombre', c.nombre),
          if (c.apellido != null) _Field('Apellido', c.apellido),
          _Field('Correo', c.correoElectronico),
          _Field('Teléfono', c.telefono),
          _Field('Teléfono alterno', c.telefonoAlternativo),
          _Field('Dirección', c.direccion),
          _Field('Sector', c.sector),
          _Field('Ciudad', c.ciudad),
          _Field('Provincia', c.provincia),
          _Field('Creado', _fecha(c.creadoEnUtc)),
          _Field('Actualizado', _fecha(c.actualizadoEnUtc)),
        ]),
      ),
      const SizedBox(height: 12),
      _Collapsible(
        icon: Icons.home_work_outlined,
        title: 'Inmuebles',
        count: c.inmuebles.length,
        emptyText: 'Este cliente no tiene inmuebles.',
        children: [for (final i in c.inmuebles) _inmueble(i)],
      ),
      const SizedBox(height: 12),
      _Collapsible(
        icon: Icons.description_outlined,
        title: 'Documentos',
        count: c.documentos.length,
        emptyText: 'Este cliente no tiene documentos.',
        children: [for (final d in c.documentos) _documento(d)],
      ),
      const SizedBox(height: 12),
      _Collapsible(
        icon: Icons.folder_open_outlined,
        title: 'Expedientes',
        count: c.expedientes.length,
        emptyText: 'Este cliente no tiene expedientes.',
        children: [for (final e in c.expedientes) _expediente(e)],
      ),
    ];
  }

  Widget _infoGrid(List<Widget> fields) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1000
            ? 4
            : width >= 700
            ? 3
            : width >= 440
            ? 2
            : 1;
        const spacing = 20.0;
        final fieldWidth = (width - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: 16,
          children: [
            for (final field in fields)
              SizedBox(width: fieldWidth, child: field),
          ],
        );
      },
    );
  }

  Widget _inmueble(ClienteInmuebleResumen i) {
    final ubic = [
      i.sector,
      i.ciudad,
      i.provincia,
    ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
    final areas = [
      if (i.areaTerreno != null)
        'Terreno ${i.areaTerreno!.toStringAsFixed(2)} m²',
      if (i.areaConstruida != null)
        'Construido ${i.areaConstruida!.toStringAsFixed(2)} m²',
    ].join(' · ');
    return _Row(
      title: i.titulo,
      subtitle: [i.direccion, ubic].where((s) => s.isNotEmpty).join(' — '),
      meta: areas,
      chips: [
        _Chip(i.tipoInmueble.label, const Color(0xFF3973DD)),
        if (!i.activo) _Chip('Inactivo', const Color(0xFF667488)),
      ],
    );
  }

  Widget _documento(ClienteDocumentoResumen d) {
    final estadoColor = switch (d.estado.value) {
      3 => const Color(0xFF23845C),
      4 => const Color(0xFFBD4D50),
      2 => const Color(0xFF3973DD),
      _ => const Color(0xFFA76510),
    };
    return _Row(
      title: d.nombreArchivo,
      subtitle: [
        d.tipoDocumento.label,
        if (d.ladoDocumento != null) d.ladoDocumento!.label,
      ].join(' · '),
      meta:
          '${_tamano(d.tamanoBytes)} · ${_fecha(d.fechaCreacionUtc)}'
          '${d.descripcion != null ? ' · ${d.descripcion}' : ''}',
      chips: [
        _Chip(d.estado.label, estadoColor),
        if (d.requiereRevision)
          _Chip('Requiere revisión', const Color(0xFF7354B5)),
      ],
    );
  }

  Widget _expediente(ClienteExpedienteResumen e) {
    return _Row(
      title: e.codigo,
      subtitle: '${e.tipoServicio.label} · ${e.etapa.label}',
      meta:
          'Recepción ${_fecha(e.fechaRecepcionUtc)} · '
          'Entrega est. ${_fecha(e.fechaEntregaEstimadaUtc)}',
      chips: [
        _Chip(e.estado.label, const Color(0xFF3973DD)),
        if (!e.activo) _Chip('Inactivo', const Color(0xFF667488)),
      ],
      onTap: () => widget.onOpenExpediente(e.id),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({this.title, required this.child});

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: TextStyle(
                color: TC.text,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
          ],
          child,
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value);

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: TC.muted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value == null || value!.isEmpty ? '—' : value!,
          style: TextStyle(color: TC.text, fontSize: 13),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.chips,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String meta;
  final List<Widget> chips;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final body = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TC.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: TC.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subtitle.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      subtitle,
                      style: TextStyle(color: TC.muted, fontSize: 11),
                    ),
                  ),
                if (meta.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      meta,
                      style: TextStyle(color: TC.soft, fontSize: 10),
                    ),
                  ),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 4, children: chips),
              ],
            ),
          ),
          if (onTap != null)
            Icon(Icons.chevron_right, size: 18, color: TC.soft),
        ],
      ),
    );
    if (onTap == null) return body;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: onTap, child: body),
    );
  }
}

class _Collapsible extends StatefulWidget {
  const _Collapsible({
    required this.icon,
    required this.title,
    required this.count,
    required this.emptyText,
    required this.children,
  });

  final IconData icon;
  final String title;
  final int count;
  final String emptyText;
  final List<Widget> children;

  @override
  State<_Collapsible> createState() => _CollapsibleState();
}

class _CollapsibleState extends State<_Collapsible> {
  static const _pageSize = 5;
  bool _open = false;
  int _visible = _pageSize;

  @override
  Widget build(BuildContext context) {
    final items = widget.children;
    final shown = items.take(_visible).toList();
    return Container(
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(widget.icon, size: 18, color: TC.blue),
                  const SizedBox(width: 10),
                  Text(
                    widget.title.toUpperCase(),
                    style: TextStyle(
                      color: TC.text,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _Chip('${widget.count}', const Color(0xFF3973DD)),
                  const Spacer(),
                  Icon(
                    _open ? Icons.expand_less : Icons.expand_more,
                    color: TC.muted,
                  ),
                ],
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: items.isEmpty
                  ? Text(
                      widget.emptyText,
                      style: TextStyle(color: TC.muted, fontSize: 12),
                    )
                  : Column(
                      children: [
                        for (final w in shown)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: w,
                          ),
                        if (items.length > _visible)
                          TextButton(
                            onPressed: () =>
                                setState(() => _visible += _pageSize),
                            child: Text(
                              'Mostrar más (${items.length - _visible})',
                            ),
                          ),
                      ],
                    ),
            ),
        ],
      ),
    );
  }
}
