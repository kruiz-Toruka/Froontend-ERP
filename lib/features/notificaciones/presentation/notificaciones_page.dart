import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/notificaciones/notificaciones_api_service.dart';
import '../../../data/notificaciones/notificaciones_controller.dart';
import '../../revision/presentation/paginador.dart';

String tiempoRelativo(DateTime utc, [DateTime? ahora]) {
  final diff = (ahora ?? DateTime.now()).difference(utc.toLocal());
  if (diff.inMinutes < 1) return 'Ahora';
  if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
  if (diff.inDays < 7) return 'Hace ${diff.inDays} d';
  final f = utc.toLocal();
  return '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}';
}

class NotificacionesPage extends StatefulWidget {
  const NotificacionesPage({
    super.key,
    required this.accessToken,
    required this.controller,
    this.onAbrir,
    this.service,
  });

  final String accessToken;
  final NotificacionesController controller;
  final void Function(Notificacion notificacion)? onAbrir;
  final NotificacionesApiService? service;

  @override
  State<NotificacionesPage> createState() => _NotificacionesPageState();
}

class _NotificacionesPageState extends State<NotificacionesPage> {
  late final _service = widget.service ?? NotificacionesApiService();
  PaginaNotificaciones? _data;
  bool _loading = true;
  bool _soloNoLeidas = false;
  String? _error;
  int _pagina = 1;
  int _versionVista = -1;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_alCambiar);
    _cargar();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_alCambiar);
    if (widget.service == null) _service.close();
    super.dispose();
  }

  // Llega una notificación nueva mientras la bandeja está abierta.
  void _alCambiar() {
    if (widget.controller.version != _versionVista && mounted) _cargar();
  }

  Future<void> _cargar() async {
    _versionVista = widget.controller.version;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.listar(
        widget.accessToken,
        pagina: _pagina,
        soloNoLeidas: _soloNoLeidas,
      );
      if (!mounted) return;
      setState(() => _data = data);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudieron cargar las notificaciones.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _abrir(Notificacion n) async {
    await widget.controller.marcarLeida(n);
    if (!mounted) return;
    setState(() {
      final data = _data;
      if (data == null) return;
      _data = PaginaNotificaciones(
        items: [
          for (final i in data.items) i.id == n.id ? i.conLeida(true) : i,
        ],
        pagina: data.pagina,
        totalPaginas: data.totalPaginas,
        totalElementos: data.totalElementos,
        noLeidas: widget.controller.noLeidas,
      );
    });
    widget.onAbrir?.call(n);
  }

  Future<void> _marcarTodas() async {
    try {
      await widget.controller.marcarTodasLeidas();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudieron marcar como leídas.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Notificaciones',
              style: TextStyle(
                color: TC.text,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Avisos de asignaciones y actividad que te corresponden.',
              style: TextStyle(color: TC.muted, fontSize: 12),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text('Todas'),
                  selected: !_soloNoLeidas,
                  onSelected: (_) {
                    _soloNoLeidas = false;
                    _pagina = 1;
                    _cargar();
                  },
                ),
                ChoiceChip(
                  label: Text('No leídas (${widget.controller.noLeidas})'),
                  selected: _soloNoLeidas,
                  onSelected: (_) {
                    _soloNoLeidas = true;
                    _pagina = 1;
                    _cargar();
                  },
                ),
                TextButton.icon(
                  onPressed: widget.controller.noLeidas == 0
                      ? null
                      : _marcarTodas,
                  icon: const Icon(Icons.done_all, size: 16),
                  label: const Text('Marcar todas como leídas'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_error != null)
              Text(
                _error!,
                style: const TextStyle(color: Color(0xFFB42318), fontSize: 12),
              ),
            if (_loading && data == null)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (data != null && data.items.isEmpty && !_loading)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Center(
                  child: Text(
                    'No hay notificaciones.',
                    style: TextStyle(color: TC.muted),
                  ),
                ),
              ),
            if (data != null)
              for (final n in data.items) _Fila(n: n, onTap: () => _abrir(n)),
            if (data != null)
              Paginador(
                pagina: data.pagina,
                totalPaginas: data.totalPaginas,
                totalElementos: data.totalElementos,
                onCambiar: (p) {
                  _pagina = p;
                  _cargar();
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({required this.n, required this.onTap});
  final Notificacion n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: TC.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: n.leida ? TC.border : const Color(0xFF3973DD),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
      onTap: onTap,
      leading: Icon(
        n.leida ? Icons.notifications_none : Icons.notifications_active,
        color: n.leida ? TC.muted : const Color(0xFF3973DD),
      ),
      title: Text(
        n.titulo,
        style: TextStyle(
          color: TC.text,
          fontWeight: n.leida ? FontWeight.w600 : FontWeight.w800,
        ),
      ),
      subtitle: Text(n.mensaje),
      trailing: Text(
        tiempoRelativo(n.creadaEnUtc),
        style: TextStyle(color: TC.muted, fontSize: 11),
      ),
      ),
    ),
  );
}
