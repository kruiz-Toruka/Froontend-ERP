import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/toruka_logo.dart';
import '../../../data/auth/auth_service.dart';
import '../../dashboard/presentation/dashboard_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.initialError});

  final String? initialError;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _authService = AuthService();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _rememberSession = true;
  bool _obscurePassword = true;
  bool _loading = false;
  String? _error;

  static const _blue = Color(0xFF3973DD);
  static const _leftTop = Color(0xFF18345F);
  static const _leftBottom = Color(0xFF173B79);

  @override
  void initState() {
    super.initState();
    _error = widget.initialError;
  }

  Future<void> _showPasswordRecovery() async {
    final emailController = TextEditingController(text: _emailController.text);
    final tokenController = TextEditingController();
    final passwordController = TextEditingController();
    final stage = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Recupera tu acceso'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'Correo de trabajo',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Primero solicita las instrucciones. Si recibiste un token, continúa con la contraseña.',
                style: TextStyle(fontSize: 11),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                await _authService.forgotPassword(emailController.text);
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext, 1);
              } catch (error) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext)
                    .showSnackBar(SnackBar(content: Text(error.toString())));
              }
            },
            child: const Text('Enviar instrucciones'),
          ),
        ],
      ),
    );

    if (stage != 1 || !mounted) {
      emailController.dispose();
      tokenController.dispose();
      passwordController.dispose();
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restablecer contraseña'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: tokenController,
                decoration: const InputDecoration(
                  labelText: 'Token recibido',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Nueva contraseña',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Debe tener al menos 12 caracteres.',
                style: TextStyle(fontSize: 10, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              if (passwordController.text.length < 12) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'La nueva contraseña debe tener al menos 12 caracteres.',
                    ),
                  ),
                );
                return;
              }
              try {
                final message = await _authService.resetPassword(
                  email: emailController.text,
                  token: tokenController.text,
                  newPassword: passwordController.text,
                );
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(dialogContext)
                    .showSnackBar(SnackBar(content: Text(message)));
              } catch (error) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext)
                    .showSnackBar(SnackBar(content: Text(error.toString())));
              }
            },
            child: const Text('Restablecer'),
          ),
        ],
      ),
    );

    emailController.dispose();
    tokenController.dispose();
    passwordController.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final tokens = await _authService.login(
        email: _emailController.text,
        password: _passwordController.text,
        rememberSession: _rememberSession,
      );
      if (!mounted) return;
      final session = AuthSession.fromAccessToken(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
        sessionId: tokens.sessionId,
        debeCambiarContrasena: tokens.debeCambiarContrasena,
        accessTokenExpiresAtUtc: tokens.accessTokenExpiresAtUtc,
        refreshTokenExpiresAtUtc: tokens.refreshTokenExpiresAtUtc,
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => DashboardPage(session: session),
        ),
      );
    } on AuthHttpException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo conectar con el servidor.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 760;
    final isNarrow = MediaQuery.sizeOf(context).width < 420;
    return Scaffold(
      body: Row(
        children: [
          if (isDesktop) Expanded(flex: 56, child: _buildBrandPanel()),
          Expanded(
            flex: isDesktop ? 44 : 100,
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 64 : (isNarrow ? 20 : 32),
                    vertical: 32,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isDesktop ? 440 : 520,
                    ),
                    child: _buildLoginCard(isDesktop: isDesktop),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrandPanel() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_leftTop, _leftBottom],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -260,
            bottom: -20,
            child: Transform.rotate(
              angle: -.56,
              child: Container(
                width: 420,
                height: 340,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(90),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0x2822519A), Color(0x1F0F2C5A)],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 38,
            left: 44,
            child: Row(
              children: [
                const TorukaLogo(size: 48),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TORUKA',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        letterSpacing: 1.1,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'ERP DE TASACIONES',
                      style: TextStyle(
                        color: Color(0xFFB3C2DA),
                        fontSize: 8,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Positioned(
            left: 44,
            top: 0,
            bottom: 0,
            child: Align(
              alignment: Alignment(-1, .28),
              child: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OPERACIONES · TASACIONES · CONTROL',
                      style: TextStyle(
                        color: Color(0xFFB5C8E6),
                        fontWeight: FontWeight.w700,
                        fontSize: 9,
                        letterSpacing: 1.1,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Todo el proceso.\nEn un solo lugar.',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 30,
                        height: 1.12,
                        letterSpacing: -.5,
                      ),
                    ),
                    SizedBox(height: 14),
                    Text(
                      'Gestiona expedientes, coordina visitas y entrega informes con\nclaridad y trazabilidad.',
                      style: TextStyle(
                        color: Color(0xFFD7E1F1),
                        fontSize: 10,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Positioned(
            left: 44,
            bottom: 38,
            child: Text(
              'Plataforma privada para el equipo y los clientes de TORUKA, SRL.',
              style: TextStyle(color: Color(0xFFA9BCD7), fontSize: 8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginCard({required bool isDesktop}) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isDesktop) ...[
            const Center(child: TorukaLogo(size: 88)),
            const SizedBox(height: 24),
          ],
          const Text(
            'BIENVENIDO DE NUEVO',
            style: TextStyle(
              color: _blue,
              fontWeight: FontWeight.w800,
              fontSize: 10,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Inicia sesión',
            style: TextStyle(
              color: Color(0xFF1A2A44),
              fontWeight: FontWeight.w800,
              fontSize: 24,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Accede con tu cuenta de trabajo asignada por tu organización.',
            style: TextStyle(
              color: Color(0xFF7C8796),
              fontSize: 11,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Correo de trabajo',
            style: TextStyle(
              color: Color(0xFF26364F),
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 12, color: Color(0xFF26364F)),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Ingresa tu correo';
              }
              if (!value.contains('@')) return 'Correo no válido';
              return null;
            },
            decoration: _fieldDecoration(),
          ),
          const SizedBox(height: 16),
          const Text(
            'Contraseña',
            style: TextStyle(
              color: Color(0xFF26364F),
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _login(),
            style: const TextStyle(fontSize: 12, color: Color(0xFF26364F)),
            validator: (value) =>
                value == null || value.isEmpty ? 'Ingresa tu contraseña' : null,
            decoration: _fieldDecoration().copyWith(
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                tooltip: _obscurePassword
                    ? 'Mostrar contraseña'
                    : 'Ocultar contraseña',
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 18,
                  color: const Color(0xFF98A3B3),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final rememberOption = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: Checkbox(
                      value: _rememberSession,
                      activeColor: _blue,
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onChanged: (value) =>
                          setState(() => _rememberSession = value ?? false),
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Text(
                    'Mantener sesión iniciada',
                    style: TextStyle(color: Color(0xFF69768A), fontSize: 7),
                  ),
                ],
              );
              final recoveryOption = TextButton(
                onPressed: _showPasswordRecovery,
                style: TextButton.styleFrom(
                  foregroundColor: _blue,
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: EdgeInsets.zero,
                ),
                child: const Text('¿Olvidaste tu contraseña?'),
              );

              return Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 4,
                spacing: 8,
                children: [rememberOption, recoveryOption],
              );
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: const TextStyle(color: Color(0xFFB42318), fontSize: 8),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _loading ? null : _login,
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                disabledBackgroundColor: _blue.withValues(alpha: .65),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(7),
                ),
                elevation: 0,
              ),
              child: _loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Iniciar sesión',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward, size: 14),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Privado y seguro · Acceso de demostración\nSin conexión a usuarios ni datos reales',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF8A96A6),
              fontSize: 9,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      isDense: true,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(7),
        borderSide: const BorderSide(color: Color(0xFFE2E7EE)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(7),
        borderSide: const BorderSide(color: _blue),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(7),
        borderSide: const BorderSide(color: Color(0xFFB42318)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(7),
        borderSide: const BorderSide(color: Color(0xFFB42318)),
      ),
    );
  }
}
