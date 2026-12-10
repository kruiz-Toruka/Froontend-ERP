import 'package:material_ui/material_ui.dart';
import '../../../core/widgets/imagen_red.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/expedientes/expediente_api_service.dart';
import '../../../domain/enums.dart';
import '../../../domain/expedientes/expediente_lista.dart';
import '../../../domain/expedientes/expediente_tarjeta.dart';

class ExpedientesPage extends StatefulWidget {
  const ExpedientesPage({
    super.key,
    required this.accessToken,
    this.onNew,
    this.onOpen,
    this.soloParaFirma = false,
  });

  final String accessToken;
  final VoidCallback? onNew;
  final void Function(String expedienteId)? onOpen;
  final bool soloParaFirma;

  @override
  State<ExpedientesPage> createState() => _ExpedientesPageState();
}

class _Metric {
  const _Metric({
    required this.title,
    required this.value,
    required this.detail,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final String detail;
  final IconData icon;
  final Color color;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard(this.metric);

  final _Metric metric;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 126),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  metric.title,
                  style: TextStyle(color: TC.muted, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  metric.value,
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  metric.detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: TC.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: metric.color.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(metric.icon, size: 18, color: metric.color),
          ),
        ],
      ),
    );
  }
}

class _ExpedienteCard extends StatefulWidget {
  const _ExpedienteCard({required this.item, required this.onOpen});

  final ExpedienteTarjeta item;
  final VoidCallback onOpen;

  @override
  State<_ExpedienteCard> createState() => _ExpedienteCardState();
}

class _ExpedienteCardState extends State<_ExpedienteCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final status = _EstadoExpediente.fromValue(widget.item.estado.value);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _hovered ? -6 : 0, 0),
        decoration: BoxDecoration(
          color: TC.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _hovered
                ? (TC.dark ? const Color(0xFF4B6FA8) : const Color(0xFFC3D6EF))
                : TC.border,
          ),
          boxShadow: [
            BoxShadow(
              color: _hovered
                  ? Color(TC.dark ? 0x66000000 : 0x1A1B2C42)
                  : Color(TC.dark ? 0x33000000 : 0x081B2C42),
              blurRadius: _hovered ? 18 : 6,
              offset: Offset(0, _hovered ? 8 : 2),
            ),
          ],
        ),
        child: InkWell(
          onTap: widget.onOpen,
          borderRadius: BorderRadius.circular(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 150,
                padding: const EdgeInsets.all(10),
                alignment: Alignment.topLeft,
                decoration: BoxDecoration(
                  color: TC.dark
                      ? const Color(0xFF2B3A55)
                      : const Color(0xFFBBD1EA),
                  image: widget.item.fotoPortadaUrl == null
                      ? null
                      : DecorationImage(
                          image: proveedorImagen(widget.item.fotoPortadaUrl!),
                          fit: BoxFit.cover,
                        ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: TC.surface,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    widget.item.codigo,
                    style: TextStyle(
                      color: TC.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.item.codigo,
                              style: TextStyle(
                                color: TC.blue,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: status.color.withValues(alpha: .10),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              status.label,
                              style: TextStyle(
                                color: status.color,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.item.titulo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: TC.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${widget.item.sector}'
                        '${widget.item.ciudad.isEmpty ? '' : ' · ${widget.item.ciudad}'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: TC.soft, fontSize: 11),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _MiniChip(
                            Icons.home_work_outlined,
                            widget.item.tipoInmueble.label,
                          ),
                          _MiniChip(
                            Icons.assignment_outlined,
                            widget.item.tipoServicio.label,
                          ),
                          if (widget.item.areaConstruida != null)
                            _MiniChip(
                              Icons.square_foot,
                              '${_numero(widget.item.areaConstruida!)} m² const.',
                            ),
                          if (widget.item.areaTerreno != null)
                            _MiniChip(
                              Icons.landscape_outlined,
                              '${_numero(widget.item.areaTerreno!)} m² terreno',
                            ),
                          if (widget.item.anioConstruccion != null)
                            _MiniChip(
                              Icons.calendar_month_outlined,
                              '${widget.item.anioConstruccion}',
                            ),
                          if (widget.item.totalFotos > 0)
                            _MiniChip(
                              Icons.photo_library_outlined,
                              '${widget.item.totalFotos} fotos',
                            ),
                        ],
                      ),
                      const Spacer(),
                      _ProgresoEtapa(widget.item.etapa),
                      const SizedBox(height: 8),
                      _InfoLinea(
                        Icons.business_center_outlined,
                        widget.item.nombreCliente,
                      ),
                      _InfoLinea(
                        Icons.engineering_outlined,
                        'Tasador: ${widget.item.nombreTasador ?? 'Sin asignar'}'
                        '${widget.item.nombreRevisor == null ? '' : ' · Revisor: ${widget.item.nombreRevisor}'}',
                      ),
                      _InfoLinea(
                        Icons.event_outlined,
                        'Visita: ${_dateLabel(widget.item.fechaInspeccionUtc)}',
                      ),
                      _InfoLinea(
                        Icons.flag_outlined,
                        'Entrega: ${widget.item.fechaEntregaEstimadaUtc == null ? 'Sin fecha' : _dateLabel(widget.item.fechaEntregaEstimadaUtc)}',
                      ),
                      if (widget.item.valorTasacionDop != null)
                        _InfoLinea(
                          Icons.payments_outlined,
                          'Valor: RD\$ ${_numero(widget.item.valorTasacionDop!)}',
                          fuerte: true,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _numero(double value) {
  final entero = value.round() == value;
  final texto = entero ? value.round().toString() : value.toStringAsFixed(2);
  final partes = texto.split('.');
  final miles = partes.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return partes.length > 1 ? '$miles.${partes[1]}' : miles;
}

class _MiniChip extends StatelessWidget {
  const _MiniChip(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: TC.surfaceAlt,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: TC.muted),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: TC.muted, fontSize: 10)),
        ],
      ),
    );
  }
}

class _InfoLinea extends StatelessWidget {
  const _InfoLinea(this.icon, this.text, {this.fuerte = false});
  final IconData icon;
  final String text;
  final bool fuerte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        children: [
          Icon(icon, size: 12, color: TC.soft),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fuerte ? TC.text : TC.muted,
                fontSize: 11,
                fontWeight: fuerte ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgresoEtapa extends StatelessWidget {
  const _ProgresoEtapa(this.etapa);
  final EtapaExpediente etapa;

  @override
  Widget build(BuildContext context) {
    final total = EtapaExpediente.values.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Etapa ${etapa.value} de $total · ${etapa.label}',
          style: TextStyle(
            color: TC.muted,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: etapa.value / total,
            minHeight: 4,
            backgroundColor: TC.border,
            color: TC.blue,
          ),
        ),
      ],
    );
  }
}

class _EstadoExpediente {
  const _EstadoExpediente(this.label, this.color);

  final String label;
  final Color color;

  factory _EstadoExpediente.fromValue(int value) {
    switch (value) {
      case 1:
        return const _EstadoExpediente('Nuevo', Color(0xFF3973DD));
      case 2:
        return const _EstadoExpediente(
          'Pendiente de documentación',
          Color(0xFFA76510),
        );
      case 3:
        return const _EstadoExpediente('Asignado', Color(0xFF3973DD));
      case 4:
        return const _EstadoExpediente('En inspección', Color(0xFF3973DD));
      case 5:
        return const _EstadoExpediente('Pendiente de pago', Color(0xFFA76510));
      case 6:
        return const _EstadoExpediente('En revisión', Color(0xFF7354B5));
      case 7:
        return const _EstadoExpediente('Listo para firma', Color(0xFF23845C));
      case 8:
        return const _EstadoExpediente('Informe preparado', Color(0xFF3973DD));
      case 9:
        return const _EstadoExpediente('Entregado', Color(0xFF667488));
      case 10:
        return const _EstadoExpediente('Cancelado', Color(0xFFBD4D50));
      default:
        return const _EstadoExpediente('Sin estado', Color(0xFF667488));
    }
  }
}

String _dateLabel(String? value) {
  if (value == null) return 'Sin fecha programada';
  final date = DateTime.tryParse(value);
  if (date == null) return 'Fecha por confirmar';
  final local = date.toLocal();
  const months = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day} ${months[local.month - 1]} · $hour:$minute';
}

class _MessagePanel extends StatelessWidget {
  const _MessagePanel({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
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
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(message, style: TextStyle(color: TC.muted, fontSize: 11)),
          if (actionLabel != null) ...[
            const SizedBox(height: 10),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class _PaginationButton extends StatelessWidget {
  const _PaginationButton({
    required this.label,
    this.selected = false,
    this.enabled = true,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF2870D5)
              : enabled
              ? TC.surface
              : TC.surfaceAlt,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? const Color(0xFF2870D5) : TC.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? Colors.white
                : enabled
                ? TC.muted
                : TC.soft.withValues(alpha: .5),
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ExpedientesPageState extends State<ExpedientesPage> {
  final _service = ExpedienteApiService();
  final _searchController = TextEditingController();
  ExpedienteLista? _lista;
  bool _loading = false;
  String? _error;
  int _pagina = 1;
  int _tamanoPagina = 12;
  EstadoExpediente? _estado;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ExpedientesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.accessToken != widget.accessToken) _load();
  }

  @override
  void dispose() {
    _service.close();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({int? pagina}) async {
    setState(() {
      _loading = true;
      _error = null;
      if (pagina != null) _pagina = pagina;
    });
    try {
      final result = await _service.listar(
        accessToken: widget.accessToken,
        busqueda: _searchController.text,
        estado: _estado,
        etapa: widget.soloParaFirma ? EtapaExpediente.firma : null,
        pagina: _pagina,
        tamanoPagina: _tamanoPagina,
      );
      if (!mounted) return;
      setState(() {
        _lista = result;
        _pagina = result.pagina;
        _tamanoPagina = result.tamanoPagina;
      });
    } on ExpedienteApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.statusCode == 401
            ? 'Tu sesión venció o no tiene permiso para consultar expedientes.'
            : 'No se pudieron cargar los expedientes (${error.statusCode}).';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo conectar con el servidor de expedientes.';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          _buildContent(constraints.maxWidth < 760),
    );
  }

  Widget _buildContent(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.soloParaFirma)
          _MessagePanel(
            title: 'Pendientes de firma',
            message: 'Estos informes están en etapa de firma. La firma digital y la descarga de PDF aún no están disponibles.',
            actionLabel: 'Actualizar',
            onAction: () => _load(pagina: 1),
          )
        else ...[
          _buildMetrics(),
          const SizedBox(height: 12),
          _buildFilters(isMobile),
        ],
        const SizedBox(height: 14),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 60),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          _MessagePanel(
            title: 'Expedientes',
            message: _error!,
            actionLabel: 'Reintentar',
            onAction: () => _load(pagina: _pagina),
          )
        else if (_lista?.items.isEmpty ?? true)
          _MessagePanel(
            title: 'Sin resultados',
            message: widget.soloParaFirma
                ? 'No hay informes pendientes de firma disponibles para tu usuario.'
                : 'No se encontraron expedientes con los filtros actuales.',
          )
        else
          _buildCards(isMobile),
        if (!_loading && _error == null && (_lista?.totalPaginas ?? 0) > 0)
          _buildPagination(),
      ],
    );
  }

  Widget _buildMetrics() {
    final items = _lista?.items ?? const <ExpedienteTarjeta>[];
    final cards = [
      _Metric(
        title: 'Total activo',
        value: (_lista?.totalElementos ?? 0).toString(),
        detail: '${items.length} en esta página',
        icon: Icons.folder_outlined,
        color: const Color(0xFF3973DD),
      ),
      _Metric(
        title: 'Requiere atención',
        value: items
            .where((item) => item.estado == EstadoExpediente.pendientePago)
            .length
            .toString(),
        detail: 'Pago pendiente',
        icon: Icons.priority_high_outlined,
        color: const Color(0xFFEF8B49),
      ),
      _Metric(
        title: 'En revisión',
        value: items
            .where((item) => item.estado == EstadoExpediente.enRevision)
            .length
            .toString(),
        detail: 'Control de calidad',
        icon: Icons.assignment_outlined,
        color: const Color(0xFF7354B5),
      ),
      _Metric(
        title: 'Entregados',
        value: items
            .where((item) => item.estado == EstadoExpediente.entregado)
            .length
            .toString(),
        detail: 'En esta consulta',
        icon: Icons.verified_outlined,
        color: const Color(0xFF23845C),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1180
            ? 4
            : constraints.maxWidth >= 760
            ? 3
            : constraints.maxWidth >= 520
            ? 2
            : 1;
        const spacing = 12.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map(
                (metric) => SizedBox(width: width, child: _MetricCard(metric)),
              )
              .toList(),
        );
      },
    );
  }

  Widget _buildFilters(bool isMobile) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 10 : 14),
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          SizedBox(
            width: isMobile ? double.infinity : 260,
            height: 38,
            child: TextField(
              controller: _searchController,
              onSubmitted: (_) => _load(pagina: 1),
              decoration: _searchDecoration(
                'Buscar por código, cliente o inmueble',
              ),
            ),
          ),
          Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: TC.surfaceAlt,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: TC.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<EstadoExpediente?>(
                value: _estado,
                dropdownColor: TC.surface,
                hint: const Text('Todos los estados'),
                style: TextStyle(fontSize: 11, color: TC.text),
                items: const [
                  DropdownMenuItem(
                    value: null,
                    child: Text('Todos los estados'),
                  ),
                  DropdownMenuItem(
                    value: EstadoExpediente.pendienteDocumentacion,
                    child: Text('Pendiente de documentación'),
                  ),
                  DropdownMenuItem(
                    value: EstadoExpediente.enInspeccion,
                    child: Text('En inspección'),
                  ),
                  DropdownMenuItem(
                    value: EstadoExpediente.pendientePago,
                    child: Text('Pendiente de pago'),
                  ),
                  DropdownMenuItem(
                    value: EstadoExpediente.enRevision,
                    child: Text('En revisión'),
                  ),
                  DropdownMenuItem(
                    value: EstadoExpediente.listoParaFirma,
                    child: Text('Listo para firma'),
                  ),
                  DropdownMenuItem(
                    value: EstadoExpediente.entregado,
                    child: Text('Entregado'),
                  ),
                ],
                onChanged: (value) {
                  setState(() => _estado = value);
                  _load(pagina: 1);
                },
              ),
            ),
          ),
          SizedBox(
            height: 38,
            child: FilledButton(
              onPressed: _loading ? null : () => _load(pagina: 1),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2870D5),
              ),
              child: const Text('Buscar'),
            ),
          ),
          if (widget.onNew != null)
            SizedBox(
              height: 38,
              child: FilledButton(
                onPressed: widget.onNew,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2870D5),
                ),
                child: const Text('+ Nuevo expediente'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCards(bool isMobile) {
    final items = _lista!.items;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = isMobile
            ? 1
            : constraints.maxWidth >= 1180
            ? 3
            : 2;
        const spacing = 14.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: items
              .map(
                (item) => SizedBox(
                  width: width,
                  height: isMobile ? 560 : 520,
                  child: _ExpedienteCard(
                    item: item,
                    onOpen: () => widget.onOpen?.call(item.id),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _buildPagination() {
    final current = _lista!.pagina;
    final pages = _lista!.totalPaginas;
    final visible = <int>{};
    for (var page = 1; page <= pages; page++) {
      if (page == 1 ||
          page == pages ||
          (page >= current - 1 && page <= current + 1)) {
        visible.add(page);
      }
    }
    final sorted = visible.toList()..sort();
    final buttons = <Widget>[];
    var previous = 0;
    for (final page in sorted) {
      if (previous > 0 && page - previous > 1) {
        buttons.add(Text('...', style: TextStyle(color: TC.soft)));
      }
      buttons.add(
        _PaginationButton(
          label: page.toString(),
          selected: page == current,
          onTap: () => _load(pagina: page),
        ),
      );
      previous = page;
    }

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final summary = Text(
            'Página $current de $pages · ${_lista!.totalElementos} expedientes',
            style: TextStyle(color: TC.soft, fontSize: 12),
          );
          final controls = Wrap(
            spacing: 5,
            runSpacing: 5,
            children: [
              _PaginationButton(
                label: '‹',
                enabled: current > 1,
                onTap: () => _load(pagina: current - 1),
              ),
              ...buttons,
              _PaginationButton(
                label: '›',
                enabled: current < pages,
                onTap: () => _load(pagina: current + 1),
              ),
            ],
          );
          if (constraints.maxWidth < 620) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [summary, const SizedBox(height: 10), controls],
            );
          }
          return Row(children: [summary, const Spacer(), controls]);
        },
      ),
    );
  }

  InputDecoration _searchDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 11, color: TC.soft),
      isDense: true,
      filled: true,
      fillColor: TC.surfaceAlt,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: TC.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF83AEE7)),
      ),
    );
  }
}
