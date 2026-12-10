import 'package:material_ui/material_ui.dart';

class AppColors {
  static const navy = Color(0xFF10243D);
  static const blue = Color(0xFF2870D5);
  static const canvas = Color(0xFFF5F7FA);
  static const ink = Color(0xFF15263E);
  static const muted = Color(0xFF8290A3);
  static const line = Color(0xFFE8EDF3);
}

/// Colores semánticos que cambian según el tema activo.
class TC {
  static bool dark = false;

  static Color get surface => dark ? const Color(0xFF1B212C) : Colors.white;
  static Color get surfaceAlt =>
      dark ? const Color(0xFF232A37) : const Color(0xFFFAFBFD);
  static Color get border =>
      dark ? const Color(0xFF2E3646) : const Color(0xFFE8EDF3);
  static Color get text =>
      dark ? const Color(0xFFE8ECF3) : const Color(0xFF1E293B);
  static Color get muted =>
      dark ? const Color(0xFF9AA7BA) : const Color(0xFF64748B);
  static Color get soft =>
      dark ? const Color(0xFF8795AA) : const Color(0xFF8290A3);
  static Color get blue =>
      dark ? const Color(0xFF6AA3F5) : const Color(0xFF2870D5);
}

/// Fuerza la reconstrucción del árbol para que los colores de [TC] se refresquen.
void _rebuildAll() {
  void visit(Element element) {
    element.markNeedsBuild();
    element.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
}

enum TorukaThemeMode { light, dark, red }

class TorukaThemeController extends ChangeNotifier {
  TorukaThemeController({TorukaThemeMode initialMode = TorukaThemeMode.light})
    : _mode = initialMode {
    TC.dark = initialMode == TorukaThemeMode.dark;
  }

  TorukaThemeMode _mode;
  TorukaThemeMode get mode => _mode;

  void setMode(TorukaThemeMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    TC.dark = mode == TorukaThemeMode.dark;
    notifyListeners();
    WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildAll());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void toggle() {
    setMode(
      _mode == TorukaThemeMode.dark
          ? TorukaThemeMode.light
          : TorukaThemeMode.dark,
    );
  }
}

class ThemeScope extends InheritedNotifier<TorukaThemeController> {
  const ThemeScope({
    super.key,
    required TorukaThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static TorukaThemeController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ThemeScope>()?.notifier;

  static TorukaThemeController of(BuildContext context) =>
      maybeOf(context) ?? TorukaThemeController();
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.canvas,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.blue,
      surface: Colors.white,
    ),
  );
}

ThemeData buildLightTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: const Color(0xFFF5F7FA),
    colorScheme: const ColorScheme.light(
      primary: Color(0xFFC94A50),
      onPrimary: Colors.white,
      secondary: Color(0xFF3973DD),
      onSecondary: Colors.white,
      surface: Colors.white,
      onSurface: Color(0xFF15263E),
      error: Color(0xFFB42318),
    ),
  );
}

ThemeData buildDarkTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF111827),
    canvasColor: const Color(0xFF111827),
    cardColor: const Color(0xFF1F2937),
    dividerColor: const Color(0xFF2E3646),
    dialogTheme: const DialogThemeData(backgroundColor: Color(0xFF1B212C)),
    popupMenuTheme: const PopupMenuThemeData(color: Color(0xFF1B212C)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF232A37),
      labelStyle: const TextStyle(color: Color(0xFF9AA7BA)),
      hintStyle: const TextStyle(color: Color(0xFF8795AA)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF2E3646)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF2E3646)),
      ),
    ),
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFFE15A60),
      onPrimary: Colors.white,
      secondary: Color(0xFF76A7F3),
      onSecondary: Color(0xFF111827),
      surface: Color(0xFF1B212C),
      onSurface: Color(0xFFE8ECF3),
      error: Color(0xFFFF8A8A),
    ),
  );
}
