import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class StartupAnimation extends StatefulWidget {
  const StartupAnimation({super.key});

  @override
  State<StartupAnimation> createState() => _StartupAnimationState();
}

class _StartupAnimationState extends State<StartupAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFF17191E),
      body: Center(
        child: Semantics(
          label: 'Toruka, cargando',
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final progress = reduceMotion ? 1.0 : _controller.value;
              final reveal = Curves.easeOut.transform(
                ((progress - .55) / .25).clamp(0.0, 1.0),
              );
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Opacity(
                          opacity: 1 - reveal,
                          child: CustomPaint(
                            painter: _LogoTracePainter(progress),
                          ),
                        ),
                        Opacity(
                          opacity: reveal,
                          child: Image.asset('assets/images/toruka_logo.png'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Opacity(
                    opacity: reveal,
                    child: const Text(
                      'ERP DE TASACIONES',
                      style: TextStyle(
                        color: Color(0xFFB8BBC2),
                        fontSize: 11,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Opacity(
                    opacity: reveal,
                    child: const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFFE45143),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LogoTracePainter extends CustomPainter {
  const _LogoTracePainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 768, size.height / 768);
    final guide = Paint()
      ..color = const Color(0xFF35383F)
      ..strokeWidth = 1;
    for (final position in [192.0, 384.0, 576.0]) {
      canvas.drawLine(Offset(position, 0), Offset(position, 768), guide);
      canvas.drawLine(Offset(0, position), Offset(768, position), guide);
    }

    final outline = Path()
      ..addArc(
        Rect.fromCircle(center: const Offset(384, 384), radius: 330),
        -math.pi / 2,
        math.pi * 2,
      )
      ..moveTo(308, 219)
      ..lineTo(347, 219)
      ..lineTo(347, 403)
      ..lineTo(421, 403)
      ..lineTo(421, 439)
      ..lineTo(235, 439)
      ..lineTo(235, 403)
      ..lineTo(308, 403)
      ..close()
      ..moveTo(358, 219)
      ..lineTo(543, 219)
      ..lineTo(543, 255)
      ..lineTo(471, 255)
      ..lineTo(471, 439)
      ..lineTo(431, 439)
      ..lineTo(431, 255)
      ..lineTo(358, 255)
      ..close();
    final paint = Paint()
      ..color = const Color(0xFFE6A5A0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final amount = (progress / .6).clamp(0.0, 1.0);
    for (final metric in outline.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * amount), paint);
      final tangent = metric.getTangentForOffset(metric.length * amount);
      if (tangent != null && amount < 1) {
        canvas.drawCircle(tangent.position, 6, Paint()..color = Colors.white);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LogoTracePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
