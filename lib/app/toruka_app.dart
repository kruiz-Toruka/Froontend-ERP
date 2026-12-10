import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/startup/presentation/startup_page.dart';

class TorukaApp extends StatefulWidget {
  const TorukaApp({super.key});

  @override
  State<TorukaApp> createState() => _TorukaAppState();
}

class _TorukaAppState extends State<TorukaApp> {
  final _themeController = TorukaThemeController(
    initialMode: TorukaThemeMode.light,
  );

  final _secureStorage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _restoreTheme();
  }

  Future<void> _restoreTheme() async {
    final mode = await _secureStorage.read(key: 'toruka_theme_mode');
    if (!mounted) return;
    _themeController.setMode(
      mode == 'dark' ? TorukaThemeMode.dark : TorukaThemeMode.light,
    );
    _themeController.addListener(_persistTheme);
  }

  Future<void> _persistTheme() async {
    await _secureStorage.write(
      key: 'toruka_theme_mode',
      value: _themeController.mode == TorukaThemeMode.dark ? 'dark' : 'light',
    );
  }

  @override
  void dispose() {
    _themeController.removeListener(_persistTheme);
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _themeController,
      builder: (context, _) {
        return MaterialApp(
          title: 'TORUKA ERP',
          debugShowCheckedModeBanner: false,
          theme: buildLightTheme(),
          darkTheme: buildDarkTheme(),
          themeMode: _themeController.mode == TorukaThemeMode.dark
              ? ThemeMode.dark
              : ThemeMode.light,
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            return MediaQuery(
              data: mediaQuery.copyWith(textScaler: TextScaler.linear(1.12)),
              child: ThemeScope(
                controller: _themeController,
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
          home: const StartupPage(),
          routes: {'/login': (_) => const LoginPage()},
        );
      },
    );
  }
}
