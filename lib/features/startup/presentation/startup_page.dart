import 'package:material_ui/material_ui.dart';

import '../../../data/auth/auth_service.dart';
import '../../auth/presentation/login_page.dart';
import '../../dashboard/presentation/dashboard_page.dart';
import 'startup_animation.dart';

class StartupPage extends StatefulWidget {
  const StartupPage({super.key, this.restoreSession});

  final Future<AuthTokens?> Function()? restoreSession;

  @override
  State<StartupPage> createState() => _StartupPageState();
}

class _StartupPageState extends State<StartupPage> {
  @override
  void initState() {
    super.initState();
    _openApp();
  }

  Future<void> _openApp() async {
    final animationFinished = Future<void>.delayed(
      const Duration(milliseconds: 3200),
    );
    AuthSession? session;
    String? errorMessage;
    try {
      final saved =
          await (widget.restoreSession ?? AuthService().restoreSession)();
      if (saved != null) {
        session = AuthSession.fromAccessToken(
          accessToken: saved.accessToken,
          refreshToken: saved.refreshToken,
          sessionId: saved.sessionId,
          debeCambiarContrasena: saved.debeCambiarContrasena,
          accessTokenExpiresAtUtc: null,
          refreshTokenExpiresAtUtc: null,
        );
      }
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'toruka_erp',
          context: ErrorDescription('al restaurar la sesión'),
        ),
      );
      errorMessage = 'No se pudo restaurar la sesión. Inicia sesión de nuevo.';
    }

    await animationFinished;
    if (!mounted) return;

    final Widget destination;
    if (session == null) {
      destination = LoginPage(initialError: errorMessage);
    } else {
      destination = DashboardPage(session: session);
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => destination,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => const StartupAnimation();
}
