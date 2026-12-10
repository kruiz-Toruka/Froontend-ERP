import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toruka_erp/data/auth/auth_service.dart';
import 'package:toruka_erp/features/dashboard/presentation/dashboard_page.dart';
import 'package:toruka_erp/features/startup/presentation/startup_animation.dart';
import 'package:toruka_erp/main.dart';

void main() {
  testWidgets('espera la animación y la restauración antes de mostrar acceso', (
    tester,
  ) async {
    setDesktopSize(tester);
    final restoration = Completer<AuthTokens?>();
    await tester.pumpWidget(
      MaterialApp(home: StartupPage(restoreSession: () => restoration.future)),
    );

    expect(find.byType(StartupAnimation), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.byType(StartupAnimation), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);

    restoration.complete(null);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('una sesión restaurada abre el dashboard tras la animación', (
    tester,
  ) async {
    setDesktopSize(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: StartupPage(
          restoreSession: () async => const AuthTokens(
            accessToken: '',
            refreshToken: '',
            sessionId: '',
            debeCambiarContrasena: false,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(StartupAnimation), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2200));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(DashboardPage), findsOneWidget);
  });

  testWidgets('informa si falla la restauración', (tester) async {
    setDesktopSize(tester);
    final previous = FlutterError.onError;
    final errors = <FlutterErrorDetails>[];
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previous);

    await tester.pumpWidget(
      MaterialApp(
        home: StartupPage(
          restoreSession: () async => throw StateError('storage failure'),
        ),
      ),
    );
    FlutterError.onError = previous;
    expect(errors, hasLength(1));
    await tester.pump(const Duration(milliseconds: 3200));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.text('No se pudo restaurar la sesión. Inicia sesión de nuevo.'),
      findsOneWidget,
    );
  });
}

void setDesktopSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1600, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
