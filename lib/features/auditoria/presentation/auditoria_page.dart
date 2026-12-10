import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/auditoria/auditoria_api_service.dart';

// Bitácora de cambios del sistema, solo para Gerencia y Desarrollador.
class AuditoriaPage extends StatefulWidget {
  const AuditoriaPage({super.key, required this.accessToken, this.service});
  final String accessToken;
  final AuditoriaApiService? service;

  @override
  State<AuditoriaPage> createState() => _AuditoriaPageState();
}

class _AuditoriaPageState extends State<AuditoriaPage> {
  late final AuditoriaApiService _service;
  final _busqueda = TextEditingController();
  PaginaAuditoria? _pagina;
  List<String> _entidades = [];
  String? _entidad;
  String? _accion;
  DateTimeRange? _rango;
  int _numero = 1;
  bool _loading = true;
  String? _error;

  static const _acciones = ['Crear', 'Modificar', 'Eliminar'];
  static const _rojo = Color(0xFFD64545);
  static const _verde = Color(0xFF1E9E6A);

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? AuditoriaApiService();
    _service
        .entidades(widget.accessToken)
        .then((e) {
          if (mounted) setState(() => _entidades = e);
        })
        .catchError((_) {});
    _cargar();
  }

  @override
  void dispose() {
    _busqueda.dispose();
    if (widget.service == null) _service.close();
    super.dispose();
  }

  Future<void> _cargar({int pagina = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
      _numero = pagina;
    });
    try {
      final fin = _rango?.end;
      final resultado = await _service.listar(
        token: widget.accessToken,
        desde: _rango?.start,
        hasta: fin == null
            ? null
            : DateTime(fin.year, fin.month, fin.day, 23, 59, 59),
        entidad: _entidad,
        accion: _accion,
        busqueda: _busqueda.text,
        pagina: pagina,
      );
      if (mounted) setState(() => _pagina = resultado);
    } on AuditoriaApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo cargar la auditoría.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _elegirRango() async {
    final ahora = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(ahora.year - 3),
      lastDate: ahora,
      initialDateRange: _rango,
    );
    if (r != null) {
      _rango = r;
      _cargar();
    }
  }

  String _fecha(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  String _fechaHora(DateTime d) =>
      '${_fecha(d)} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Color _color(String accion) => switch (accion) {
    'Crear' => _verde,
    'Eliminar' => _rojo,
    _ => AppColors.blue,
  };

  String _nombreEntidad(String e) =>
      e.replaceAllMapped(RegExp(r'(?<=[a-z])(?=[A-Z])'), (_) => ' ');

  @override
  Widget build(BuildContext context) {
    final pagina = _pagina;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Auditoría',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: TC.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Quién creó, modificó o eliminó información del sistema.',
            style: TextStyle(color: TC.muted),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 280,
                child: TextField(
                  controller: _busqueda,
                  onSubmitted: (_) => _cargar(),
                  decoration: InputDecoration(
                    hintText: 'Buscar por código, nombre o id',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      tooltip: 'Buscar',
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: _cargar,
                    ),
                    isDense: true,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              DropdownButton<String?>(
                value: _entidad,
                hint: const Text('Entidad'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Todas')),
                  for (final e in _entidades)
                    DropdownMenuItem(value: e, child: Text(_nombreEntidad(e))),
                ],
                onChanged: (v) {
                  _entidad = v;
                  _cargar();
                },
              ),
              DropdownButton<String?>(
                value: _accion,
                hint: const Text('Acción'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Todas')),
                  for (final a in _acciones)
                    DropdownMenuItem(value: a, child: Text(a)),
                ],
                onChanged: (v) {
                  _accion = v;
                  _cargar();
                },
              ),
              OutlinedButton.icon(
                onPressed: _elegirRango,
                icon: const Icon(Icons.date_range),
                label: Text(
                  _rango == null
                      ? 'Fechas'
                      : '${_fecha(_rango!.start)} - ${_fecha(_rango!.end)}',
                ),
              ),
              if (_rango != null)
                TextButton(
                  onPressed: () {
                    _rango = null;
                    _cargar();
                  },
                  child: const Text('Quitar fechas'),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(child: _contenido(pagina)),
          if (pagina != null && pagina.totalPaginas > 1)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Anterior',
                  onPressed: _numero > 1 && !_loading
                      ? () => _cargar(pagina: _numero - 1)
                      : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  'Página $_numero de ${pagina.totalPaginas} · '
                  '${pagina.totalElementos} registros',
                ),
                IconButton(
                  tooltip: 'Siguiente',
                  onPressed: _numero < pagina.totalPaginas && !_loading
                      ? () => _cargar(pagina: _numero + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _contenido(PaginaAuditoria? pagina) {
    if (_loading && pagina == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            TextButton(onPressed: _cargar, child: const Text('Reintentar')),
          ],
        ),
      );
    }
    if (pagina == null || pagina.items.isEmpty) {
      return Center(
        child: Text(
          'No hay registros con esos filtros.',
          style: TextStyle(color: TC.muted),
        ),
      );
    }
    return Stack(
      children: [
        ListView.separated(
          itemCount: pagina.items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, i) => _fila(pagina.items[i]),
        ),
        if (_loading) const LinearProgressIndicator(),
      ],
    );
  }

  Widget _fila(RegistroAuditoria r) {
    final color = _color(r.accion);
    return Material(
      color: TC.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: TC.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            r.accion,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
        title: Text(
          _nombreEntidad(r.entidad) +
              (r.resumen.isEmpty ? '' : ' · ${r.resumen}'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text('${r.usuario} · ${_fechaHora(r.fechaUtc)}'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (r.ip != null) Text('IP: ${r.ip}'),
          if (r.entidadId != null) Text('Id: ${r.entidadId}'),
          const SizedBox(height: 8),
          if (r.cambios.isEmpty)
            Text(
              'Sin detalle de campos.',
              style: TextStyle(color: TC.muted),
            )
          else
            for (final e in r.cambios.entries) _cambio(r.accion, e),
        ],
      ),
    );
  }

  Widget _cambio(
    String accion,
    MapEntry<String, ({String? antes, String? despues})> e,
  ) {
    final eliminar = accion == 'Eliminar';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '${e.key}: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (accion == 'Modificar') ...[
              TextSpan(
                text: e.value.antes ?? '—',
                style: const TextStyle(
                  color: _rojo,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
              const TextSpan(text: '  →  '),
            ],
            TextSpan(
              text: (eliminar ? e.value.antes : e.value.despues) ?? '—',
              style: TextStyle(color: eliminar ? _rojo : _verde),
            ),
          ],
        ),
      ),
    );
  }
}

