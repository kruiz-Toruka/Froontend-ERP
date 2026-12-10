import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/aviso_cazador.dart';
import '../../../core/widgets/toruka_logo.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../data/auth/auth_service.dart';
import '../../../core/utils/formato.dart';
import '../../../data/dashboard/dashboard_api_service.dart';
import '../../../domain/enums.dart';
import '../../pagos/presentation/finanzas_page.dart';
import '../../pagos/presentation/pagos_page.dart';
import '../../contabilidad/presentation/contabilidad_page.dart';
import '../../../data/notificaciones/notificaciones_api_service.dart';
import '../../../data/notificaciones/notificaciones_controller.dart';
import '../../../data/usuario/usuario_api_service.dart';
import '../../../domain/usuario/perfil_usuario.dart';
import '../../perfil/presentation/perfil_page.dart';
import '../../clientes/presentation/cliente_detalle_page.dart';
import '../../clientes/presentation/clientes_page.dart';
import '../../comparables/presentation/comparables_pages.dart';
import '../../inmuebles/presentation/inmueble_detalle_page.dart';
import '../../inmuebles/presentation/inmuebles_page.dart';
import '../../notificaciones/presentation/notificaciones_page.dart';
import '../../expedientes/presentation/crear_expediente_page.dart';
import '../../expedientes/presentation/expediente_detalle_page.dart';
import '../../expedientes/presentation/expedientes_page.dart';
import '../../usuarios/presentation/usuarios_page.dart';
import '../../revision/presentation/bandeja_revision_page.dart';
import '../../revision/presentation/documentos_ia_page.dart';
import '../../auditoria/presentation/auditoria_page.dart';
import '../../roles/presentation/roles_page.dart';
import 'destinos_dashboard.dart';
import '../../configuracion/presentation/configuracion_page.dart';
import '../../visitas/presentation/agenda_visitas_page.dart';
import '../../visitas/presentation/evidencias_visita_page.dart';
import '../../usuarios/presentation/widgets/subir_foto.dart';

export '../../../domain/auth/auth_session.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, required this.session, this.notificaciones});

  final AuthSession session;
  final NotificacionesController? notificaciones;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _selectedIndex = 0;
  bool _profileOpen = false;
  PerfilUsuario? _perfil;
  bool _perfilLoading = false;
  bool _subiendoFoto = false;
  String? _perfilError;
  final _usuarioService = UsuarioApiService();
  String? _detalleExpedienteId;
  String _detalleOrigen = 'cases';
  String? _detalleClienteId;
  String? _detalleInmuebleId;

  bool get _puedeGestionarInmuebles => const [
    'Gerencia',
    'Recepcion',
    'Administracion',
    'Firmante',
    'Desarrollador',
  ].any(_session.hasRole);
  late AuthSession _session;
  Timer? _refreshTimer;
  bool _refreshInProgress = false;
  final _authService = AuthService();
  final _contentScrollController = ScrollController();
  late final NotificacionesController _notificaciones;
  static const _blue = Color(0xFF3973DD);
  static const _navy = Color(0xFF17335F);

  void _irA(String routeId) => setState(() {
    _profileOpen = false;
    _selectedIndex = _destinations.indexWhere((d) => d.routeId == routeId);
  });

  void _abrirNotificacion(Notificacion n) {
    _notificaciones.marcarLeida(n);
    if (n.ruta == 'expedientes' && n.referenciaId != null) {
      setState(() {
        _profileOpen = false;
        _detalleExpedienteId = n.referenciaId;
        _detalleOrigen = 'cases';
        _selectedIndex = _destinations.indexWhere((d) => d.routeId == 'detail');
      });
      return;
    }
    final destino = n.ruta;
    if (destino != null && _destinations.any((d) => d.routeId == destino)) {
      _irA(destino);
    }
  }

  @override
  void initState() {
    super.initState();
    _session = widget.session;
    _notificaciones =
        widget.notificaciones ??
        NotificacionesController(accessToken: _session.accessToken);
    _notificaciones.addListener(() => mounted ? setState(() {}) : null);
    if (_session.hasRole('Tasador')) {
      _selectedIndex = 1;
    } else if (_session.hasRole('Revisor')) {
      _selectedIndex = 1;
    } else if (_session.hasRole('Recepcion')) {
      _selectedIndex = 1;
    } else {
      _selectedIndex = 1;
    }
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _checkAutomaticRefresh(),
    );
    unawaited(_iniciarSesion());
    if (_session.debeCambiarContrasena) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showChangePasswordDialog(requiredChange: true);
      });
    }
  }

  Future<void> _iniciarSesion() async {
    await _checkAutomaticRefresh();
    if (!mounted) return;
    await _notificaciones.actualizarToken(_session.accessToken);
    if (!mounted) return;
    unawaited(_notificaciones.iniciar());
    await _loadPerfil();
  }

  @override
  void dispose() {
    _usuarioService.close();
    _notificaciones.dispose();
    _refreshTimer?.cancel();
    _contentScrollController.dispose();
    super.dispose();
  }

  Future<void> _loadPerfil() async {
    setState(() {
      _perfilLoading = true;
      _perfilError = null;
    });
    try {
      final perfil = await _usuarioService.obtenerPerfil(
        accessToken: _session.accessToken,
      );
      if (!mounted) return;
      setState(() => _perfil = perfil);
    } on UsuarioApiException catch (e) {
      if (!mounted) return;
      setState(() => _perfilError = e.error ?? 'Error HTTP ${e.statusCode}');
    } catch (_) {
      if (!mounted) return;
      setState(() => _perfilError = 'No se pudo conectar con el servidor.');
    } finally {
      if (mounted) setState(() => _perfilLoading = false);
    }
  }

  void _openProfile() {
    setState(() => _profileOpen = true);
    if (_perfil == null && !_perfilLoading) _loadPerfil();
  }

  Future<void> _subirMiFoto() async {
    if (_subiendoFoto) return;
    setState(() => _subiendoFoto = true);
    try {
      final resultado = await seleccionarYSubirFoto(
        context: context,
        service: _usuarioService,
        accessToken: _session.accessToken,
      );
      if (!mounted || resultado == null) return;
      setState(() {
        if (_perfil != null) _perfil = _perfil!.conFoto(resultado.urlTemporal);
      });
    } finally {
      if (mounted) setState(() => _subiendoFoto = false);
    }
  }

  Future<void> _refreshSession() async {
    if (_refreshInProgress) return;
    _refreshInProgress = true;
    try {
      final tokens = await _authService.refresh(_session.refreshToken);
      if (tokens == null) {
        if (!mounted) return;
        await _authService.clearSession();
        if (!mounted) return;
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/login', (route) => false);
        return;
      }
      if (!mounted) return;
      final refreshed = AuthSession.fromAccessToken(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
        sessionId: tokens.sessionId,
        debeCambiarContrasena: tokens.debeCambiarContrasena,
        accessTokenExpiresAtUtc: tokens.accessTokenExpiresAtUtc,
        refreshTokenExpiresAtUtc: tokens.refreshTokenExpiresAtUtc,
      );
      setState(() => _session = refreshed);
      await _notificaciones.actualizarToken(refreshed.accessToken);
      if (mounted && _perfil == null && _perfilError != null && !_perfilLoading) {
        await _loadPerfil();
      }
    } catch (error) {
      debugPrint('No se pudo renovar la sesión: $error');
    } finally {
      _refreshInProgress = false;
    }
  }

  Future<void> _checkAutomaticRefresh() async {
    final expiresAt = _session.accessTokenExpiresAtUtc;
    if (expiresAt == null) return;
    final refreshAt = expiresAt.subtract(const Duration(minutes: 2));
    if (DateTime.now().toUtc().isBefore(refreshAt)) return;
    await _refreshSession();
  }

  Future<void> _showChangePasswordDialog({required bool requiredChange}) async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    await showDialog<void>(
      context: context,
      barrierDismissible: !requiredChange,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          requiredChange ? 'Debes cambiar tu contraseña' : 'Cambiar contraseña',
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: currentController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Contraseña actual',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Nueva contraseña',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirmar nueva contraseña',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'La nueva contraseña debe tener al menos 12 caracteres.',
                style: TextStyle(fontSize: 10, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
        actions: [
          if (!requiredChange)
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
          FilledButton(
            onPressed: () async {
              if (newController.text.length < 12) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'La nueva contraseña debe tener al menos 12 caracteres.',
                    ),
                  ),
                );
                return;
              }
              if (newController.text != confirmController.text) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Las contraseñas nuevas no coinciden.'),
                  ),
                );
                return;
              }
              try {
                final message = await _authService.changePassword(
                  accessToken: _session.accessToken,
                  currentPassword: currentController.text,
                  newPassword: newController.text,
                );
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                setState(() {
                  _session = _session.copyWith(debeCambiarContrasena: false);
                });
                ScaffoldMessenger.of(dialogContext)
                    .showSnackBar(SnackBar(content: Text(message)));
              } catch (error) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext)
                    .showSnackBar(SnackBar(content: Text(error.toString())));
              }
            },
            child: const Text('Cambiar contraseña'),
          ),
        ],
      ),
    );
    currentController.dispose();
    newController.dispose();
    confirmController.dispose();
  }

  Future<void> _logout() async {
    await _authService.logout(_session.accessToken);
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  List<DashboardDestination> get _destinations =>
      destinosParaRoles(_session.hasRole);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 1024;
    final destination = _profileOpen
        ? const DashboardDestination(
            'Mi perfil',
            Icons.person_outline,
            'profile',
          )
        : _destinations[_selectedIndex.clamp(0, _destinations.length - 1)];

    return Stack(
      children: [
        Scaffold(
          body: Row(
            children: [
              if (isDesktop) _buildSidebar(destination),
              Expanded(
                child: Column(
                  children: [
                    _buildTopBar(isDesktop),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        layoutBuilder: (currentChild, previousChildren) =>
                            Align(
                              alignment: Alignment.topLeft,
                              child: currentChild,
                            ),
                        child: KeyedSubtree(
                          key: ValueKey(destination.label),
                          child: _buildContent(destination),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: isDesktop ? null : _buildBottomBar(destination),
        ),
        AvisosHost(
          avisos: _notificaciones.avisos,
          margenInferior: isDesktop ? 24 : 90,
          onCerrar: _notificaciones.cerrarAviso,
          onAbrir: _abrirNotificacion,
        ),
      ],
    );
  }

  void _irAlDestino(DashboardDestination item) {
    setState(() {
      _profileOpen = false;
      _detalleClienteId = null;
      _detalleInmuebleId = null;
      _selectedIndex = _destinations.indexWhere(
        (destination) => destination.routeId == item.routeId,
      );
      if (_contentScrollController.hasClients) {
        _contentScrollController.jumpTo(0);
      }
    });
  }

  Widget _buildBottomBar(DashboardDestination selected) {
    final principales = _destinations
        .where((item) => item.routeId != 'detail')
        .take(4)
        .toList();
    final enPrincipales = principales.any(
      (item) => item.routeId == selected.routeId,
    );
    final indice = _profileOpen || !enPrincipales
        ? principales.length
        : principales.indexWhere((item) => item.routeId == selected.routeId);
    return NavigationBar(
      selectedIndex: indice,
      onDestinationSelected: (index) {
        if (index == principales.length) {
          _abrirMenuCompleto(selected);
        } else {
          _irAlDestino(principales[index]);
        }
      },
      destinations: [
        for (final item in principales)
          NavigationDestination(icon: Icon(item.icon), label: item.label),
        const NavigationDestination(
          icon: Icon(Icons.menu),
          label: 'Más',
        ),
      ],
    );
  }

  void _abrirMenuCompleto(DashboardDestination selected) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (_, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            for (final seccion in seccionesMenu) ...[
              ..._destinations
                      .where(
                        (i) =>
                            i.routeId != 'detail' &&
                            seccionDeRuta(i.routeId) == seccion,
                      )
                      .isEmpty
                  ? const <Widget>[]
                  : [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                        child: Text(
                          seccion.toUpperCase(),
                          style: TextStyle(
                            color: TC.muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      for (final item in _destinations.where(
                        (i) =>
                            i.routeId != 'detail' &&
                            seccionDeRuta(i.routeId) == seccion,
                      ))
                        ListTile(
                          leading: Icon(item.icon),
                          title: Text(item.label),
                          selected: !_profileOpen &&
                              item.routeId == selected.routeId,
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            _irAlDestino(item);
                          },
                        ),
                    ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar(DashboardDestination selected) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final width = MediaQuery.sizeOf(context).width;
    final sidebarWidth = width >= 1400 ? 248.0 : 220.0;
    return Container(
      width: sidebarWidth,
      color: isDark ? const Color(0xFF171A21) : _navy,
      child: Column(
        children: [
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                const TorukaLogo(size: 44),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TORUKA',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        'GESTIÓN DE TASACIONES',
                        style: TextStyle(color: Color(0xFFB7C6DC), fontSize: 8),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final seccion in seccionesMenu)
                  ..._sidebarSeccion(seccion, selected),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _sidebarSeccion(String seccion, DashboardDestination selected) {
    final items = _destinations
        .where(
          (item) =>
              item.routeId != 'detail' && seccionDeRuta(item.routeId) == seccion,
        )
        .toList();
    if (items.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
        child: Text(
          seccion.toUpperCase(),
          style: const TextStyle(
            color: Color(0xFF8FA3C0),
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
      ),
      ...items.map((item) {
                    final active = item.routeId == selected.routeId;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: InkWell(
                        onTap: () => setState(() {
                          _profileOpen = false;
                          _detalleClienteId = null;
                          _detalleInmuebleId = null;
                          _selectedIndex = _destinations.indexOf(item);
                          if (_contentScrollController.hasClients) {
                            _contentScrollController.jumpTo(0);
                          }
                        }),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: active ? _blue : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                item.icon,
                                size: 18,
                                color: active
                                    ? Colors.white
                                    : const Color(0xFFC1CDE0),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: active
                                        ? Colors.white
                                        : const Color(0xFFC1CDE0),
                                    fontSize: 12.5,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
    ];
  }

  Widget _buildTopBar(bool isDesktop) {
    final initials = _session.name.trim().isEmpty
        ? 'T'
        : _session.name
              .trim()
              .split(' ')
              .take(2)
              .map((part) => part.isEmpty ? '' : part[0])
              .join()
              .toUpperCase();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      height: isDesktop ? 68 : 60,
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 28 : 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: isDark ? const Color(0xFF344054) : const Color(0xFFE7ECF3),
          ),
        ),
      ),
      child: Row(
        children: [
          if (!isDesktop)
            const Padding(
              padding: EdgeInsets.only(right: 10),
              child: TorukaLogo(size: 36),
            ),
          Text(
            'TORUKA',
            style: TextStyle(
              color: isDark ? Colors.white : _navy,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          if (isDesktop)
            Container(
              width: isDesktop ? 280 : 230,
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: TC.surfaceAlt,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: TC.border),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, size: 15, color: TC.soft),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Buscar expediente, cliente...',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: TC.soft),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(width: 12),
          IconButton(
            tooltip: 'Notificaciones',
            onPressed: () => _irA('notifications'),
            icon: Badge(
              isLabelVisible: _notificaciones.noLeidas > 0,
              label: Text('${_notificaciones.noLeidas}'),
              child: Icon(
                Icons.notifications_outlined,
                size: 18,
                color: TC.muted,
              ),
            ),
          ),
          if (!isDesktop)
            InkWell(
              onTap: _openProfile,
              borderRadius: BorderRadius.circular(8),
              child: UserAvatar(
                initials: initials,
                imageSource: _perfil?.foto,
                renovarFoto: () => _usuarioService.obtenerUrlFoto(
                  accessToken: _session.accessToken,
                ),
              ),
            ),
          if (isDesktop) ...[
            Builder(
              builder: (context) {
                final themeController = ThemeScope.of(context);
                final isDark = themeController.mode == TorukaThemeMode.dark;
                return IconButton(
                  tooltip: isDark ? 'Usar tema claro' : 'Usar tema oscuro',
                  onPressed: themeController.toggle,
                  icon: Icon(
                    isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    size: 19,
                    color: TC.muted,
                  ),
                );
              },
            ),
            const SizedBox(width: 4),
            InkWell(
              onTap: _openProfile,
              borderRadius: BorderRadius.circular(8),
              child: Row(
                children: [
                  UserAvatar(
                    initials: initials,
                    imageSource: _perfil?.foto,
                    renovarFoto: () => _usuarioService.obtenerUrlFoto(
                      accessToken: _session.accessToken,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _session.name,
                        style: TextStyle(
                          fontSize: 11,
                          color: TC.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        _session.primaryRole,
                        style: TextStyle(fontSize: 11, color: TC.muted),
                      ),
                    ],
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Cambiar contraseña',
              onPressed: () => _showChangePasswordDialog(requiredChange: false),
              icon: Icon(Icons.lock_outline, size: 17, color: TC.muted),
            ),
            IconButton(
              tooltip: 'Cerrar sesión',
              onPressed: _logout,
              icon: Icon(Icons.logout_outlined, size: 18, color: TC.muted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContent(DashboardDestination destination) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 760;
    final isLarge = width >= 1400;
    final theme = Theme.of(context);
    if (destination.routeId == 'accounting') {
      return Container(
        color: theme.scaffoldBackgroundColor,
        child: SizedBox.expand(
          child: ContabilidadPage(accessToken: _session.accessToken),
        ),
      );
    }
    // Estas pantallas traen su propio encabezado y manejan su desplazamiento.
    final paginaCompleta = switch (destination.routeId) {
      'audit' => AuditoriaPage(accessToken: _session.accessToken),
      'settings' => ConfiguracionPage(accessToken: _session.accessToken),
      'roles' => RolesPage(accessToken: _session.accessToken),
      _ => null,
    };
    if (paginaCompleta != null) {
      return Container(
        color: theme.scaffoldBackgroundColor,
        child: SizedBox.expand(child: paginaCompleta),
      );
    }
    return Container(
      color: theme.scaffoldBackgroundColor,
      alignment: Alignment.topLeft,
      child: SingleChildScrollView(
        controller: _contentScrollController,
        primary: false,
        clipBehavior: Clip.hardEdge,
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 16 : (isLarge ? 34 : 24),
          vertical: isMobile ? 18 : 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (rutaTieneSeccion(destination.routeId)) ...[
              Text(
                seccionDeRuta(destination.routeId).toUpperCase(),
                style: TextStyle(
                  color: TC.blue,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              destination.label,
              style: TextStyle(
                color: TC.text,
                fontSize: isMobile ? 24 : (isLarge ? 32 : 29),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              descripcionDeRuta(destination.routeId) ??
                  _subtitle(destination.label),
              style: TextStyle(color: TC.muted, fontSize: isMobile ? 12 : 14),
            ),
            const SizedBox(height: 16),
            switch (destination.routeId) {
              'dashboard' => _buildDashboardOverview(isMobile),
              'profile' => PerfilPage(
                perfil: _perfil,
                loading: _perfilLoading,
                error: _perfilError,
                onRetry: _loadPerfil,
                onChangePassword: () =>
                    _showChangePasswordDialog(requiredChange: false),
                onLogout: _logout,
                onSubirFoto: _subirMiFoto,
                subiendoFoto: _subiendoFoto,
                renovarFoto: () => _usuarioService.obtenerUrlFoto(
                  accessToken: _session.accessToken,
                ),
              ),
              'cases' => ExpedientesPage(
                accessToken: _session.accessToken,
                onOpen: (expedienteId) {
                  setState(() {
                    _detalleExpedienteId = expedienteId;
                    _detalleOrigen = 'cases';
                    _selectedIndex = _destinations.indexWhere(
                      (item) => item.routeId == 'detail',
                    );
                  });
                },
                onNew: () => setState(
                  () => _selectedIndex = _destinations.indexWhere(
                    (item) => item.routeId == 'new-case',
                  ),
                ),
              ),
              'detail' => ExpedienteDetallePage(
                accessToken: _session.accessToken,
                expedienteId: _detalleExpedienteId ?? '',
                abrirVistaPrevia: _detalleOrigen == 'reports',
                abrirDocumentos: _detalleOrigen == 'documents',
                onBack: () => setState(() {
                  _detalleExpedienteId = null;
                  _selectedIndex = _destinations.indexWhere(
                    (item) => item.routeId == _detalleOrigen,
                  );
                  _detalleOrigen = 'cases';
                }),
              ),
              'case' => _buildCaseDetailPage(isMobile),
              'calendar' => AgendaVisitasPage(
                accessToken: _session.accessToken,
                puedeVerTodas:
                    _session.hasRole('Gerencia') ||
                    _session.hasRole('Administracion') ||
                    _session.hasRole('Recepcion') ||
                    _session.hasRole('Desarrollador'),
              ),
              'field' => _buildFieldPage(isMobile),
              'documents' => DocumentosIaPage(
                accessToken: _session.accessToken,
                onOpen: (expedienteId) {
                  setState(() {
                    _detalleExpedienteId = expedienteId;
                    _detalleOrigen = 'cases';
                    _selectedIndex = _destinations.indexWhere(
                      (item) => item.routeId == 'detail',
                    );
                  });
                },
                onOpenDocumento: (expedienteId) {
                  setState(() {
                    _detalleExpedienteId = expedienteId;
                    _detalleOrigen = 'documents';
                    _selectedIndex = _destinations.indexWhere(
                      (item) => item.routeId == 'detail',
                    );
                  });
                },
              ),
              'doc-review' => _buildDocumentReviewPage(isMobile),
              'comparables' => ComparablesPage(
                accessToken: _session.accessToken,
              ),
              'valuation' => ValoracionPage(accessToken: _session.accessToken),
              'reviews' => BandejaRevisionPage(
                accessToken: _session.accessToken,
                onOpen: (expedienteId) {
                  setState(() {
                    _detalleExpedienteId = expedienteId;
                    _detalleOrigen = 'cases';
                    _selectedIndex = _destinations.indexWhere(
                      (item) => item.routeId == 'detail',
                    );
                  });
                },
              ),
              'payments' => PagosPage(
                accessToken: _session.accessToken,
                puedeAnular:
                    _session.hasRole('Gerencia') ||
                    _session.hasRole('Administracion') ||
                    _session.hasRole('Desarrollador'),
                onOpenExpediente: (id) => setState(() {
                  _detalleExpedienteId = id;
                  _detalleOrigen = 'cases';
                  _selectedIndex = _destinations.indexWhere(
                    (item) => item.routeId == 'detail',
                  );
                }),
              ),
              'accounting' => ContabilidadPage(
                accessToken: _session.accessToken,
              ),
              'reports' => ExpedientesPage(
                key: const ValueKey('informes-para-firma'),
                accessToken: _session.accessToken,
                soloParaFirma: true,
                onOpen: (id) => setState(() {
                  _detalleExpedienteId = id;
                  _detalleOrigen = 'reports';
                  _selectedIndex = _destinations.indexWhere(
                    (item) => item.routeId == 'detail',
                  );
                }),
              ),
              'report-preview' => _buildReportPreviewPage(isMobile),
              'report-generation' => _buildReportGenerationPage(isMobile),
              'signature' => _buildSignaturePage(isMobile),
              'delivery' => _buildDeliveryPage(isMobile),
              'clients' =>
                _detalleClienteId == null
                    ? ClientesPage(
                        accessToken: _session.accessToken,
                        onOpen: (id) => setState(() => _detalleClienteId = id),
                      )
                    : ClienteDetallePage(
                        key: ValueKey(_detalleClienteId),
                        accessToken: _session.accessToken,
                        clienteId: _detalleClienteId!,
                        onBack: () => setState(() => _detalleClienteId = null),
                        onOpenExpediente: (id) => setState(() {
                          _detalleClienteId = null;
                          _detalleExpedienteId = id;
                          _detalleOrigen = 'cases';
                          _selectedIndex = _destinations.indexWhere(
                            (item) => item.routeId == 'detail',
                          );
                        }),
                      ),
              'client-detail' => _buildClientDetailPage(isMobile),
              'properties' =>
                _detalleInmuebleId == null
                    ? InmueblesPage(
                        accessToken: _session.accessToken,
                        puedeGestionar: _puedeGestionarInmuebles,
                        onOpen: (id) => setState(() => _detalleInmuebleId = id),
                      )
                    : InmuebleDetallePage(
                        key: ValueKey(_detalleInmuebleId),
                        accessToken: _session.accessToken,
                        inmuebleId: _detalleInmuebleId!,
                        puedeGestionar: _puedeGestionarInmuebles,
                        onBack: () => setState(() => _detalleInmuebleId = null),
                        onOpenExpediente: (id) => setState(() {
                          _detalleInmuebleId = null;
                          _detalleExpedienteId = id;
                          _detalleOrigen = 'cases';
                          _selectedIndex = _destinations.indexWhere(
                            (item) => item.routeId == 'detail',
                          );
                        }),
                      ),
              'property-detail' => _buildPropertyDetailPage(isMobile),
              'users' => UsuariosPage(
                accessToken: _session.accessToken,
                puedeSubirFoto:
                    _session.hasRole('Gerencia') ||
                    _session.hasRole('Desarrollador'),
                onFotoActualizada: (id, urlTemporal) {
                  if (_perfil?.id == id) {
                    setState(() => _perfil = _perfil!.conFoto(urlTemporal));
                  }
                },
              ),
              'admin' => FinanzasPage(accessToken: _session.accessToken),
              'kommo' => _buildKommoPage(isMobile),
              'notifications' => NotificacionesPage(
                accessToken: _session.accessToken,
                controller: _notificaciones,
                onAbrir: _abrirNotificacion,
              ),
              'portal' => _buildPortalPage(destination, isMobile),
              'portal-login' => _buildPortalLoginPage(isMobile),
              'client-code' => _buildClientCodePage(isMobile),
              'client-report' => _buildClientReportPage(isMobile),
              'new-case' => CrearExpedientePage(
                accessToken: _session.accessToken,
                onCreated: () => setState(
                  () => _selectedIndex = _destinations.indexWhere(
                    (item) => item.routeId == 'cases',
                  ),
                ),
              ),
              'exception' => _buildExceptionPage(isMobile),
              'evidence' => EvidenciasVisitaPage(
                accessToken: _session.accessToken,
              ),
              'voice-note' => _buildVoiceNotePage(isMobile),
              'sync-queue' => _buildSyncQueuePage(isMobile),
              _ => _buildModulePage(destination, isMobile),
            },
          ],
        ),
      ),
    );
  }

  String _subtitle(String label) {
    if (label == 'Mi perfil') {
      return 'Información de tu cuenta, preferencias y seguridad.';
    }
    if (label == 'Mis visitas') {
      return 'Consulta y gestiona tus visitas asignadas.';
    }
    if (label == 'Agenda' || label == 'Agenda de visitas') {
      return 'Consulta y gestiona las visitas agendadas.';
    }
    if (label == 'Bandeja') {
      return 'Expedientes que requieren revisión profesional.';
    }
    if (label == 'Clientes') {
      return 'Consulta clientes, sus inmuebles, documentos y expedientes.';
    }
    if (label == 'Expedientes') {
      return 'Consulta y seguimiento de expedientes activos.';
    }
    return 'Vista inicial de $label para tu perfil operativo.';
  }

  Widget _buildDashboardOverview(bool isMobile) => _DashboardResumen(
    accessToken: _session.accessToken,
    nombre: _session.name,
    isMobile: isMobile,
    onAbrirExpediente: (id) => setState(() {
      _detalleExpedienteId = id;
      _detalleOrigen = 'cases';
      _selectedIndex = _destinations.indexWhere((d) => d.routeId == 'detail');
    }),
    onIrA: _irA,
  );

  Widget _buildCaseDetailPage(bool isMobile) =>
      _buildRouteDemo('Ficha del expediente', 'TOR-2026-084', isMobile);
  Widget _buildFieldPage(bool isMobile) =>
      _buildRouteDemo('App del tasador', 'Experiencia móvil Android', isMobile);
  Widget _buildDocumentReviewPage(bool isMobile) => _buildRouteDemo(
    'Revisión OCR',
    'Confirmación humana de datos detectados',
    isMobile,
  );
  Widget _buildReportPreviewPage(bool isMobile) => _buildRouteDemo(
    'Vista previa del informe',
    'Informe · TOR-2026-079',
    isMobile,
  );
  Widget _buildReportGenerationPage(bool isMobile) =>
      _buildRouteDemo('Generar informe', 'Preparación de versión', isMobile);
  Widget _buildSignaturePage(bool isMobile) => _buildRouteDemo(
    'Firma certificada',
    'Solicitud y evidencia de firma',
    isMobile,
  );
  Widget _buildDeliveryPage(bool isMobile) => _buildRouteDemo(
    'Entrega al cliente',
    'Código, firma y entrega',
    isMobile,
  );
  Widget _buildClientDetailPage(bool isMobile) =>
      _buildRouteDemo('Ficha del cliente', 'María Fernanda Rojas', isMobile);
  Widget _buildPropertyDetailPage(bool isMobile) => _buildRouteDemo(
    'Ficha del inmueble',
    'Apartamento · Torre del Parque',
    isMobile,
  );
  Widget _buildKommoPage(bool isMobile) => _buildRouteDemo(
    'Entrada Kommo',
    'Eventos, adjuntos y deduplicación',
    isMobile,
  );
  Widget _buildPortalPage(DashboardDestination destination, bool isMobile) =>
      _buildRouteDemo(
        destination.label,
        'Experiencia privada del cliente',
        isMobile,
      );
  Widget _buildPortalLoginPage(bool isMobile) => _buildRouteDemo(
    'Acceso al portal',
    'Verificación temporal por correo',
    isMobile,
  );
  Widget _buildClientCodePage(bool isMobile) => _buildRouteDemo(
    'Código de acceso',
    'Verificación temporal protegida',
    isMobile,
  );
  Widget _buildClientReportPage(bool isMobile) => _buildRouteDemo(
    'Informe del portal',
    'Documento final firmado',
    isMobile,
  );
  Widget _buildExceptionPage(bool isMobile) => _buildRouteDemo(
    'Excepciones',
    'Motivo, evidencia y aprobación',
    isMobile,
  );
  Widget _buildVoiceNotePage(bool isMobile) => _buildRouteDemo(
    'Nota de voz',
    'Audio y transcripción sugerida',
    isMobile,
  );
  Widget _buildSyncQueuePage(bool isMobile) => _buildRouteDemo(
    'Sincronización offline',
    'Cola cifrada local y conflictos',
    isMobile,
  );

  Widget _buildRouteDemo(String title, String subtitle, bool isMobile) {
    final rows = [
      ('TOR-2026-084', 'Apartamento · Torre del Parque', 'En curso'),
      ('TOR-2026-083', 'Casa · Los Álamos', 'Revisión profesional'),
      ('TOR-2026-079', 'Apto. · Residencial Mar Azul', 'Listo para firma'),
      ('TOR-2026-078', 'Terreno · Solar 12', 'Pendiente de pago'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PanelCard(
          title: title,
          subtitle: subtitle,
          trailing: FilledButton(
            onPressed: () {},
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2870D5),
              minimumSize: const Size(100, 34),
            ),
            child: const Text('Nueva acción'),
          ),
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: isMobile ? double.infinity : 220,
                  child: const _MetricCard(
                    title: 'Pendientes',
                    value: '4',
                    detail: 'Acciones requeridas',
                    icon: Icons.priority_high_outlined,
                    iconColor: Color(0xFFA76510),
                  ),
                ),
                SizedBox(
                  width: isMobile ? double.infinity : 220,
                  child: const _MetricCard(
                    title: 'Actualizados',
                    value: '26',
                    detail: 'Este mes',
                    icon: Icons.update_outlined,
                    iconColor: Color(0xFF23845C),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...rows.map(
              (row) => _ListItem(code: row.$1, title: row.$2, status: row.$3),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildModulePage(DashboardDestination destination, bool isMobile) {
    return _buildRouteDemo(
      destination.label,
      _subtitle(destination.label),
      isMobile,
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.detail,
    required this.icon,
    this.iconColor = const Color(0xFF3973DD),
  });

  final String title;
  final String value;
  final String detail;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 126),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title, style: TextStyle(color: TC.muted, fontSize: 13)),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: TC.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
        ],
      ),
    );
  }
}

class _AreaLineChart extends StatefulWidget {
  const _AreaLineChart({
    required this.ingresados,
    required this.entregados,
    required this.etiquetas,
  });

  final List<double> ingresados;
  final List<double> entregados;
  final List<String> etiquetas;

  @override
  State<_AreaLineChart> createState() => _AreaLineChartState();
}

class _AreaLineChartState extends State<_AreaLineChart> {
  static const _azul = Color(0xFF3973DD);
  static const _verde = Color(0xFF39A87A);
  int? _activo;

  int _indiceCercano(double dx, double ancho) {
    final n = widget.etiquetas.length;
    final area = ancho - _AreaLinePainter.izquierda - _AreaLinePainter.derecha;
    final i = ((dx - _AreaLinePainter.izquierda) / area * (n - 1)).round();
    return i.clamp(0, n - 1);
  }

  String _numero(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final n = widget.etiquetas.length;
    if (n < 2 ||
        widget.ingresados.length != n ||
        widget.entregados.length != n) {
      return const SizedBox.expand();
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final ancho = constraints.maxWidth;
        void mover(Offset p) =>
            setState(() => _activo = _indiceCercano(p.dx, ancho));
        final activo = _activo;
        final area = ancho -
            _AreaLinePainter.izquierda -
            _AreaLinePainter.derecha;
        final x = activo == null
            ? 0.0
            : _AreaLinePainter.izquierda + area * activo / (n - 1);
        const anchoTip = 150.0;
        final tipX = (x + 12 + anchoTip > ancho) ? x - 12 - anchoTip : x + 12;
        return MouseRegion(
          onHover: (e) => mover(e.localPosition),
          onExit: (_) => setState(() => _activo = null),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => mover(d.localPosition),
            onPanUpdate: (d) => mover(d.localPosition),
            onPanEnd: (_) => setState(() => _activo = null),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _AreaLinePainter(
                      widget.ingresados,
                      widget.entregados,
                      widget.etiquetas,
                      activo,
                    ),
                  ),
                ),
                if (activo != null)
                  Positioned(
                    left: tipX,
                    top: 4,
                    width: anchoTip,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: TC.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: TC.border),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x22000000),
                              blurRadius: 10,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.etiquetas[activo],
                              style: TextStyle(
                                color: TC.text,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _fila(_azul, 'Ingresados', widget.ingresados[activo]),
                            const SizedBox(height: 4),
                            _fila(_verde, 'Entregados', widget.entregados[activo]),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _fila(Color color, String texto, double valor) => Row(
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Text(texto, style: TextStyle(color: TC.muted, fontSize: 12)),
      ),
      Text(
        _numero(valor),
        style: TextStyle(
          color: TC.text,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    ],
  );
}

class _AreaLinePainter extends CustomPainter {
  _AreaLinePainter(
    this._ingresados,
    this._entregados,
    this._etiquetas,
    this._activo,
  );

  static const izquierda = 12.0;
  static const derecha = 8.0;

  final int? _activo;
  final List<double> _ingresados;
  final List<double> _entregados;
  final List<String> _etiquetas;

  @override
  void paint(Canvas canvas, Size size) {
    const left = izquierda;
    const right = derecha;
    const top = 18.0;
    const bottom = 24.0;
    final chartWidth = size.width - left - right;
    final chartHeight = size.height - top - bottom;

    final gridPaint = Paint()
      ..color = TC.border
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = top + chartHeight * i / 4;
      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - right, y),
        gridPaint,
      );
    }

    final maximo = [
      ..._ingresados,
      ..._entregados,
      1.0,
    ].reduce((a, b) => a > b ? a : b);

    Offset pointFor(List<double> values, int index) {
      final x = left + chartWidth * index / (values.length - 1);
      final y = top + chartHeight * (1 - values[index] / maximo);
      return Offset(x, y);
    }

    Path areaPath(List<double> values) {
      final path = Path();
      final first = pointFor(values, 0);
      path.moveTo(first.dx, first.dy);
      for (var i = 1; i < values.length; i++) {
        final previous = pointFor(values, i - 1);
        final current = pointFor(values, i);
        final controlX = (previous.dx + current.dx) / 2;
        path.cubicTo(
          controlX,
          previous.dy,
          controlX,
          current.dy,
          current.dx,
          current.dy,
        );
      }
      path.lineTo(pointFor(values, values.length - 1).dx, size.height - bottom);
      path.lineTo(first.dx, size.height - bottom);
      path.close();
      return path;
    }

    final areaPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x554B8EE8), Color(0x084B8EE8)],
      ).createShader(Rect.fromLTWH(left, top, chartWidth, chartHeight));
    canvas.drawPath(areaPath(_ingresados), areaPaint);

    final deliveredAreaPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x4439A87A), Color(0x0839A87A)],
      ).createShader(Rect.fromLTWH(left, top, chartWidth, chartHeight));
    canvas.drawPath(areaPath(_entregados), deliveredAreaPaint);

    void drawLine(List<double> values, Color color) {
      final path = Path();
      final first = pointFor(values, 0);
      path.moveTo(first.dx, first.dy);
      for (var i = 1; i < values.length; i++) {
        final previous = pointFor(values, i - 1);
        final current = pointFor(values, i);
        final controlX = (previous.dx + current.dx) / 2;
        path.cubicTo(
          controlX,
          previous.dy,
          controlX,
          current.dy,
          current.dx,
          current.dy,
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
      for (var i = 0; i < values.length; i++) {
        canvas.drawCircle(pointFor(values, i), 2.5, Paint()..color = color);
      }
    }

    drawLine(_ingresados, const Color(0xFF3973DD));
    drawLine(_entregados, const Color(0xFF39A87A));

    final activo = _activo;
    if (activo != null) {
      final p = pointFor(_ingresados, activo);
      canvas.drawLine(
        Offset(p.dx, top),
        Offset(p.dx, size.height - bottom),
        Paint()
          ..color = TC.muted.withValues(alpha: .5)
          ..strokeWidth = 1,
      );
      for (final (valores, color) in [
        (_ingresados, const Color(0xFF3973DD)),
        (_entregados, const Color(0xFF39A87A)),
      ]) {
        final o = pointFor(valores, activo);
        canvas.drawCircle(o, 6, Paint()..color = TC.surface);
        canvas.drawCircle(o, 4.5, Paint()..color = color);
      }
    }

    final labels = _etiquetas;
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    for (var i = 0; i < labels.length; i++) {
      textPainter.text = TextSpan(
        text: labels[i],
        style: TextStyle(color: TC.soft, fontSize: 9),
      );
      textPainter.layout();
      final x = left + chartWidth * i / (labels.length - 1);
      textPainter.paint(
        canvas,
        Offset(x - textPainter.width / 2, size.height - bottom + 6),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AreaLinePainter oldDelegate) =>
      oldDelegate._ingresados != _ingresados ||
      oldDelegate._entregados != _entregados ||
      oldDelegate._activo != _activo;
}

class _ChartLegend extends StatelessWidget {
  const _ChartLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: TC.muted,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SmallFilter extends StatelessWidget {
  const _SmallFilter(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: TC.border),
      ),
      child: Text(label, style: TextStyle(color: TC.muted, fontSize: 8)),
    );
  }
}

class _WorkflowRow extends StatelessWidget {
  const _WorkflowRow(this.label, this.count, this.progress);

  final String label;
  final String count;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: TC.muted,
                fontSize: 9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SizedBox(
            width: 24,
            child: Text(
              count,
              textAlign: TextAlign.center,
              style: TextStyle(color: TC.soft, fontSize: 9),
            ),
          ),
          SizedBox(
            width: 90,
            height: 5,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: TC.surfaceAlt,
                color: const Color(0xFF548BD7),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PanelCard extends StatelessWidget {
  const _PanelCard({
    required this.title,
    required this.children,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: TC.text,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        style: TextStyle(color: TC.soft, fontSize: 9),
                      ),
                    ],
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _DashboardResumen extends StatefulWidget {
  const _DashboardResumen({
    required this.accessToken,
    required this.nombre,
    required this.isMobile,
    required this.onAbrirExpediente,
    required this.onIrA,
  });

  final String accessToken;
  final String nombre;
  final bool isMobile;
  final void Function(String expedienteId) onAbrirExpediente;
  final void Function(String routeId) onIrA;

  @override
  State<_DashboardResumen> createState() => _DashboardResumenState();
}

class _DashboardResumenState extends State<_DashboardResumen> {
  static const _dias = [
    'LUNES',
    'MARTES',
    'MIÉRCOLES',
    'JUEVES',
    'VIERNES',
    'SÁBADO',
    'DOMINGO',
  ];
  static const _meses = [
    'ENERO',
    'FEBRERO',
    'MARZO',
    'ABRIL',
    'MAYO',
    'JUNIO',
    'JULIO',
    'AGOSTO',
    'SEPTIEMBRE',
    'OCTUBRE',
    'NOVIEMBRE',
    'DICIEMBRE',
  ];

  final _service = DashboardApiService();
  DashboardResumen? _data;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _service.close();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() => _error = null);
    try {
      final data = await _service.obtenerResumen(widget.accessToken);
      if (mounted) setState(() => _data = data);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo cargar el resumen.');
    }
  }

  String get _saludo {
    final hora = DateTime.now().hour;
    if (hora < 12) return 'Buenos días';
    if (hora < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  String get _fecha {
    final ahora = DateTime.now();
    return '${_dias[ahora.weekday - 1]}, ${ahora.day} DE '
        '${_meses[ahora.month - 1]} DE ${ahora.year}';
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final isMobile = widget.isMobile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.all(isMobile ? 18 : 24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF315F9F), Color(0xFF3973DD)],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _fecha,
                style: const TextStyle(
                  color: Color(0xFFB9D1ED),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                '$_saludo, ${widget.nombre.split(' ').first}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                data == null
                    ? 'Resumen general de operaciones y atención.'
                    : '${data.visitasHoy} visitas hoy · '
                          '${data.pendientesRevision} documentos por revisar.',
                style: const TextStyle(color: Color(0xFFDCE8FA), fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: Color(0xFFB42318),
                      fontSize: 12,
                    ),
                  ),
                ),
                TextButton(onPressed: _cargar, child: const Text('Reintentar')),
              ],
            ),
          ),
        if (data == null && _error == null)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (data != null) ..._contenido(data),
      ],
    );
  }

  List<Widget> _contenido(DashboardResumen data) {
    final isMobile = widget.isMobile;
    final finanzas = data.finanzas;
    final cards = [
      _MetricCard(
        title: 'Expedientes activos',
        value: '${data.expedientesActivos}',
        detail: '${data.ingresadosMes} ingresados este mes',
        icon: Icons.folder_outlined,
      ),
      _MetricCard(
        title: 'Pendientes de revisión',
        value: '${data.pendientesRevision}',
        detail: 'Documentos por verificar o validar',
        icon: Icons.assignment_outlined,
        iconColor: const Color(0xFF7C3AED),
      ),
      _MetricCard(
        title: 'Visitas de hoy',
        value: '${data.visitasHoy}',
        detail: '${data.visitasSemana} en los próximos 7 días',
        icon: Icons.event_outlined,
        iconColor: const Color(0xFFF59E0B),
      ),
      _MetricCard(
        title: 'Tasaciones del mes',
        value: '${data.entregadosMes}',
        detail: 'Valor tasado ${formatoDop(data.valorTasadoMes)}',
        icon: Icons.verified_outlined,
        iconColor: const Color(0xFF16A34A),
      ),
      if (finanzas != null)
        _MetricCard(
          title: 'Por cobrar',
          value: formatoDop(finanzas.porCobrar),
          detail: finanzas.expedientesSinHonorario == 0
              ? 'Honorarios pactados al día'
              : '${finanzas.expedientesSinHonorario} sin honorario fijado',
          icon: Icons.hourglass_bottom,
          iconColor: const Color(0xFFB42318),
        ),
      if (finanzas != null)
        _MetricCard(
          title: 'Cobrado este mes',
          value: formatoDop(finanzas.cobradoMes),
          detail: 'Pagos recibidos',
          icon: Icons.payments_outlined,
          iconColor: const Color(0xFF16A34A),
        ),
    ];

    final estados = [
      for (final e in EstadoExpediente.values)
        if ((data.porEstado[e.value] ?? 0) > 0) e,
    ];
    final maxEstado = estados.fold<int>(
      1,
      (m, e) =>
          (data.porEstado[e.value] ?? 0) > m ? data.porEstado[e.value]! : m,
    );

    return [
      LayoutBuilder(
        builder: (context, constraints) {
          final crossAxisCount = constraints.maxWidth >= 1180
              ? 4
              : constraints.maxWidth >= 760
              ? 3
              : constraints.maxWidth >= 520
              ? 2
              : 1;
          const spacing = 12.0;
          final cardWidth =
              (constraints.maxWidth - spacing * (crossAxisCount - 1)) /
              crossAxisCount;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: cards
                .map((card) => SizedBox(width: cardWidth, child: card))
                .toList(),
          );
        },
      ),
      const SizedBox(height: 16),
      LayoutBuilder(
        builder: (context, constraints) {
          final chartWidth = constraints.maxWidth >= 960
              ? constraints.maxWidth * .68
              : constraints.maxWidth;
          final flowWidth = constraints.maxWidth >= 960
              ? constraints.maxWidth * .32 - 12
              : constraints.maxWidth;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: chartWidth,
                child: _PanelCard(
                  title: 'Expedientes en el tiempo',
                  subtitle: 'Ingresados y entregados por mes',
                  trailing: const _SmallFilter('Últimos 12 meses'),
                  children: [
                    const SizedBox(height: 8),
                    const Row(
                      children: [
                        _ChartLegend(
                          color: Color(0xFF3973DD),
                          label: 'Ingresados',
                        ),
                        SizedBox(width: 16),
                        _ChartLegend(
                          color: Color(0xFF39A87A),
                          label: 'Entregados',
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 190,
                      child: _AreaLineChart(
                        ingresados: [
                          for (final m in data.actividad)
                            m.ingresados.toDouble(),
                        ],
                        entregados: [
                          for (final m in data.actividad)
                            m.entregados.toDouble(),
                        ],
                        etiquetas: [
                          for (final m in data.actividad) mesCorto(m.mes),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: flowWidth,
                child: _PanelCard(
                  title: 'Flujo operativo',
                  subtitle: '${data.expedientesActivos} casos en proceso',
                  children: [
                    if (estados.isEmpty)
                      Text(
                        'Sin expedientes en proceso.',
                        style: TextStyle(color: TC.muted, fontSize: 10),
                      ),
                    for (final e in estados)
                      _WorkflowRow(
                        e.label,
                        '${data.porEstado[e.value]}',
                        data.porEstado[e.value]! / maxEstado,
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          SizedBox(
            width: isMobile ? double.infinity : 520,
            child: _PanelCard(
              title: 'Expedientes que necesitan seguimiento',
              subtitle: 'Llevan más tiempo sin movimiento',
              children: [
                if (data.seguimiento.isEmpty)
                  Text(
                    'Todo al día.',
                    style: TextStyle(color: TC.muted, fontSize: 10),
                  ),
                for (final s in data.seguimiento)
                  InkWell(
                    onTap: () => widget.onAbrirExpediente(s.expedienteId),
                    child: _ListItem(
                      code: s.codigo,
                      title: s.inmueble ?? 'Sin inmueble',
                      status:
                          '${EstadoExpediente.fromValue(s.estado).label} · '
                          '${tiempoRelativo(s.ultimoMovimientoUtc)}',
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: isMobile ? double.infinity : 340,
            child: _PanelCard(
              title: 'Visitas de hoy',
              children: [
                if (data.visitasDeHoy.isEmpty)
                  Text(
                    'No hay visitas programadas para hoy.',
                    style: TextStyle(color: TC.muted, fontSize: 10),
                  ),
                for (final v in data.visitasDeHoy)
                  InkWell(
                    onTap: () => widget.onAbrirExpediente(v.expedienteId),
                    child: _ListItem(
                      code: v.codigo,
                      title: v.direccion ?? 'Dirección por confirmar',
                      status: _hora(v.fechaProgramadaUtc),
                    ),
                  ),
                if (data.visitasHoy > 0)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => widget.onIrA('calendar'),
                      child: const Text('Ver agenda'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ];
  }

  String _hora(DateTime utc) {
    final l = utc.toLocal();
    final h12 = l.hour % 12 == 0 ? 12 : l.hour % 12;
    return '$h12:${l.minute.toString().padLeft(2, '0')} '
        '${l.hour < 12 ? 'a. m.' : 'p. m.'}';
  }
}

class _ListItem extends StatelessWidget {
  const _ListItem({
    required this.code,
    required this.title,
    required this.status,
  });

  final String code;
  final String title;
  final String status;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: TC.surfaceAlt,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  code,
                  style: TextStyle(
                    color: TC.blue,
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  title,
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Text(status, style: TextStyle(color: TC.muted, fontSize: 8)),
        ],
      ),
    );
  }
}
