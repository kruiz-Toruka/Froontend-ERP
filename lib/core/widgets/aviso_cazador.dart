import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/notificaciones/notificaciones_api_service.dart';

const _azulTitulo = Color(0xFF8EC5FF);

/// Aviso emergente con el aspecto de las notificaciones de Monster Hunter Wilds:
/// panel oscuro translúcido, icono circular, título azul, tecla a la derecha y
/// línea luminosa inferior.
class AvisoCazador extends StatefulWidget {
  const AvisoCazador({
    super.key,
    required this.notificacion,
    required this.onCerrar,
    this.onAbrir,
    this.tecla = '1',
    this.duracion = const Duration(seconds: 7),
  });

  final Notificacion notificacion;
  final VoidCallback onCerrar;
  final VoidCallback? onAbrir;
  final String tecla;
  final Duration duracion;

  @override
  State<AvisoCazador> createState() => _AvisoCazadorState();
}

class _AvisoCazadorState extends State<AvisoCazador>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrada = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  )..forward();
  Timer? _cierre;
  bool _cerrando = false;

  @override
  void initState() {
    super.initState();
    _cierre = Timer(widget.duracion, _cerrar);
  }

  @override
  void dispose() {
    _cierre?.cancel();
    _entrada.dispose();
    super.dispose();
  }

  Future<void> _cerrar() async {
    if (_cerrando || !mounted) return;
    _cerrando = true;
    await _entrada.reverse();
    if (mounted) widget.onCerrar();
  }

  @override
  Widget build(BuildContext context) {
    final curva = CurvedAnimation(parent: _entrada, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curva,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(-0.15, 0),
          end: Offset.zero,
        ).animate(curva),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => _cierre?.cancel(),
          onExit: (_) {
            if (!_cerrando) _cierre = Timer(widget.duracion, _cerrar);
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              widget.onAbrir?.call();
              _cerrar();
            },
            onSecondaryTap: _cerrar,
            child: _Panel(
              notificacion: widget.notificacion,
              tecla: widget.tecla,
            ),
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.notificacion, required this.tecla});

  final Notificacion notificacion;
  final String tecla;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 360,
      decoration: BoxDecoration(
        color: const Color(0xCC15161A),
        borderRadius: BorderRadius.circular(3),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 14)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  margin: const EdgeInsets.only(top: 1),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2A2C33),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE9EDF5)),
                  ),
                  child: Text(
                    _simbolo(notificacion.tipo),
                    style: const TextStyle(
                      color: Color(0xFFE9EDF5),
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 1,
                              ),
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0x553973DD),
                                    Color(0x003973DD),
                                  ],
                                ),
                              ),
                              child: Text(
                                notificacion.titulo,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _azulTitulo,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 18,
                            height: 18,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFF111216),
                              borderRadius: BorderRadius.circular(2),
                              border: Border.all(
                                color: const Color(0xFFE9EDF5),
                              ),
                            ),
                            child: Text(
                              tecla,
                              style: const TextStyle(
                                color: Color(0xFFE9EDF5),
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Text(
                          notificacion.mensaje,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFE9EDF5),
                            fontSize: 11.5,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            height: 1.5,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0x00FFFFFF),
                  Color(0xFFE9EDF5),
                  Color(0x00FFFFFF),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _simbolo(String tipo) => switch (tipo) {
    'alerta' => '!',
    'error' => '×',
    _ => '?',
  };
}

/// Pila de avisos anclada abajo a la izquierda, sobre cualquier pantalla.
class AvisosHost extends StatelessWidget {
  const AvisosHost({
    super.key,
    required this.avisos,
    required this.onCerrar,
    required this.onAbrir,
    this.margenInferior = 24,
  });

  final List<Notificacion> avisos;
  final void Function(Notificacion) onCerrar;
  final void Function(Notificacion) onAbrir;
  final double margenInferior;

  @override
  Widget build(BuildContext context) {
    if (avisos.isEmpty) return const SizedBox.shrink();
    return Positioned(
      left: 20,
      bottom: margenInferior,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final a in avisos)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: AvisoCazador(
                  key: ValueKey(a.id),
                  notificacion: a,
                  tecla: '${avisos.indexOf(a) + 1}',
                  onCerrar: () => onCerrar(a),
                  onAbrir: () => onAbrir(a),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
