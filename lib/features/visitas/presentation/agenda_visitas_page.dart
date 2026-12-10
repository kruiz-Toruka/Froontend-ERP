import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/usuario/usuario_api_service.dart';
import '../../../data/visitas/visitas_api_service.dart';
import '../../../domain/usuario/usuario_lista.dart';
import '../../../domain/visitas/visita.dart';
import 'detalle_visita_dialog.dart';

String fechaVisita(DateTime fecha, {bool hora = true}) {
  const meses = [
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
  final local = fecha.toLocal();
  final fechaTexto = '${local.day} ${meses[local.month - 1]} ${local.year}';
  return hora
      ? '$fechaTexto · ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}'
      : fechaTexto;
}

Color colorEstado(EstadoVisita estado) => switch (estado) {
  EstadoVisita.programada => const Color(0xFF3973DD),
  EstadoVisita.enCurso => const Color(0xFFA76510),
  EstadoVisita.realizada => const Color(0xFF23845C),
  EstadoVisita.reprogramada => const Color(0xFF7354B5),
  EstadoVisita.cancelada => const Color(0xFFBD4D50),
  EstadoVisita.noCompletada => const Color(0xFF667488),
};

class AgendaVisitasPage extends StatefulWidget {
  const AgendaVisitasPage({
    super.key,
    required this.accessToken,
    required this.puedeVerTodas,
    this.service,
    this.usuarioService,
  });
  final String accessToken;
  final bool puedeVerTodas;
  final VisitasApiService? service;
  final UsuarioApiService? usuarioService;

  @override
  State<AgendaVisitasPage> createState() => _AgendaVisitasPageState();
}

class _AgendaVisitasPageState extends State<AgendaVisitasPage> {
  late final VisitasApiService _service;
  late final UsuarioApiService _usuarios;
  AgendaVisitas? _agenda;
  List<UsuarioLista> _tasadores = [];
  DateTime? _desde;
  DateTime? _hasta;
  EstadoVisita? _estado;
  String? _tasadorId;
  int _pagina = 1;
  int _request = 0;
  bool _loading = true;
  bool _cargandoTasadores = false;
  String? _error;
  String? _errorTasadores;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? VisitasApiService();
    _usuarios = widget.usuarioService ?? UsuarioApiService();
    _cargar();
    if (widget.puedeVerTodas) _cargarTasadores();
  }

  @override
  void dispose() {
    if (widget.service == null) _service.close();
    if (widget.usuarioService == null) _usuarios.close();
    super.dispose();
  }

  Future<void> _cargarTasadores() async {
    setState(() {
      _cargandoTasadores = true;
      _errorTasadores = null;
    });
    try {
      final usuarios = await _usuarios.listar(accessToken: widget.accessToken);
      if (!mounted) return;
      setState(() {
        _tasadores =
            usuarios
                .where((u) => u.roles.any((r) => r.toLowerCase() == 'tasador'))
                .toList()
              ..sort((a, b) => a.nombreCompleto.compareTo(b.nombreCompleto));
      });
    } on UsuarioApiException catch (error) {
      if (mounted) setState(() => _errorTasadores = error.toString());
    } catch (error) {
      debugPrint('Error al cargar tasadores: $error');
      if (mounted) {
        setState(
          () => _errorTasadores = 'No se pudieron cargar los tasadores.',
        );
      }
    } finally {
      if (mounted) setState(() => _cargandoTasadores = false);
    }
  }

  Future<void> _cargar() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hasta = _hasta;
      final result = await _service.listar(
        token: widget.accessToken,
        desde: _desde,
        hasta: hasta == null
            ? null
            : DateTime(
                hasta.year,
                hasta.month,
                hasta.day + 1,
              ).subtract(const Duration(microseconds: 1)),
        estado: _estado,
        tasadorId: _tasadorId,
        pagina: _pagina,
      );
      if (!mounted || request != _request) return;
      if (result.totalPaginas > 0 && _pagina > result.totalPaginas) {
        _pagina = result.totalPaginas;
        await _cargar();
        return;
      }
      setState(() {
        _agenda = result;
        _loading = false;
      });
    } on VisitasApiException catch (error) {
      if (mounted && request == _request) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    } catch (error) {
      debugPrint('Error al cargar la agenda: $error');
      if (mounted && request == _request) {
        setState(() {
          _error =
              'No se pudo cargar la agenda. Verifica la conexión o reintenta.';
          _loading = false;
        });
      }
    }
  }

  void _filtrar() {
    _pagina = 1;
    _cargar();
  }

  Future<void> _elegirFecha(bool desde) async {
    final now = DateTime.now();
    final fecha = await showDatePicker(
      context: context,
      initialDate: (desde ? _desde : _hasta) ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (fecha == null || !mounted) return;
    setState(() {
      if (desde) {
        _desde = fecha;
        if (_hasta != null && _hasta!.isBefore(fecha)) _hasta = fecha;
      } else {
        _hasta = fecha;
        if (_desde != null && _desde!.isAfter(fecha)) _desde = fecha;
      }
    });
    _filtrar();
  }

  Future<void> _abrir(Visita visita) async {
    await showDialog<void>(
      context: context,
      builder: (_) => DetalleVisitaDialog(
        visitaId: visita.id,
        token: widget.accessToken,
        service: _service,
      ),
    );
    if (mounted) _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final agenda = _agenda;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: TC.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: TC.border),
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () => _elegirFecha(true),
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: Text(
                  _desde == null
                      ? 'Desde'
                      : 'Desde: ${fechaVisita(_desde!, hora: false)}',
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _elegirFecha(false),
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: Text(
                  _hasta == null
                      ? 'Hasta'
                      : 'Hasta: ${fechaVisita(_hasta!, hora: false)}',
                ),
              ),
              SizedBox(
                width: 185,
                child: DropdownButtonFormField<EstadoVisita?>(
                  key: ValueKey(_estado),
                  initialValue: _estado,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Estado',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Todos')),
                    for (final estado in EstadoVisita.values)
                      DropdownMenuItem(
                        value: estado,
                        child: Text(estado.label),
                      ),
                  ],
                  onChanged: (value) {
                    setState(() => _estado = value);
                    _filtrar();
                  },
                ),
              ),
              if (widget.puedeVerTodas)
                SizedBox(
                  width: 210,
                  child: DropdownButtonFormField<String?>(
                    key: ValueKey(_tasadorId),
                    initialValue: _tasadorId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: _cargandoTasadores
                          ? 'Cargando tasadores…'
                          : 'Tasador',
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Todos')),
                      for (final usuario in _tasadores)
                        DropdownMenuItem(
                          value: usuario.id,
                          child: Text(
                            usuario.nombreCompleto,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: _cargandoTasadores || _errorTasadores != null
                        ? null
                        : (value) {
                            setState(() => _tasadorId = value);
                            _filtrar();
                          },
                  ),
                ),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _desde = null;
                    _hasta = null;
                    _estado = null;
                    _tasadorId = null;
                  });
                  _filtrar();
                },
                icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                label: const Text('Limpiar'),
              ),
            ],
          ),
        ),
        if (_errorTasadores != null)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                _errorTasadores!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              TextButton(
                onPressed: _cargarTasadores,
                child: const Text('Reintentar tasadores'),
              ),
            ],
          ),
        const SizedBox(height: 14),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          _mensaje(_error!, retry: true)
        else if (agenda == null || agenda.items.isEmpty)
          _mensaje('No hay visitas para los filtros seleccionados.')
        else ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: TC.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: TC.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Visitas agendadas',
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Horario local · selecciona una visita para ver sus detalles',
                  style: TextStyle(color: TC.muted, fontSize: 11),
                ),
                const SizedBox(height: 12),
                for (final visita in agenda.items)
                  _VisitaRow(visita: visita, onTap: () => _abrir(visita)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Página ${agenda.pagina} de ${agenda.totalPaginas} · ${agenda.totalElementos} visitas',
                  style: TextStyle(color: TC.muted, fontSize: 11),
                ),
              ),
              IconButton(
                tooltip: 'Página anterior',
                onPressed: _pagina > 1
                    ? () {
                        _pagina--;
                        _cargar();
                      }
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Página siguiente',
                onPressed: _pagina < agenda.totalPaginas
                    ? () {
                        _pagina++;
                        _cargar();
                      }
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _mensaje(String text, {bool retry = false}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: TC.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: TC.border),
    ),
    child: Column(
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(color: TC.muted),
        ),
        if (retry)
          TextButton(onPressed: _cargar, child: const Text('Reintentar')),
      ],
    ),
  );
}

class _VisitaRow extends StatelessWidget {
  const _VisitaRow({required this.visita, required this.onTap});
  final Visita visita;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = colorEstado(visita.estado);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: TC.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: TC.border),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  fechaVisita(visita.fechaProgramada),
                  style: TextStyle(
                    color: TC.blue,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${visita.expedienteCodigo} · ${visita.inmuebleTitulo}',
                      style: TextStyle(
                        color: TC.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${visita.nombreTasador} · ${visita.tipo.label}',
                      style: TextStyle(color: TC.muted, fontSize: 11),
                    ),
                    if (visita.inmuebleDireccion?.isNotEmpty == true)
                      Text(
                        visita.inmuebleDireccion!,
                        style: TextStyle(color: TC.soft, fontSize: 11),
                      ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    visita.estado.label,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
