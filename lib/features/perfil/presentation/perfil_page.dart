import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../domain/usuario/perfil_usuario.dart';

class PerfilPage extends StatelessWidget {
  const PerfilPage({
    super.key,
    required this.perfil,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.onChangePassword,
    required this.onLogout,
    required this.onSubirFoto,
    required this.subiendoFoto,
    required this.renovarFoto,
  });

  final PerfilUsuario? perfil;
  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  final VoidCallback onChangePassword;
  final VoidCallback onLogout;
  final VoidCallback onSubirFoto;
  final bool subiendoFoto;
  final Future<String?> Function() renovarFoto;

  @override
  Widget build(BuildContext context) {
    final perfil = this.perfil;
    if (perfil == null) {
      return _Card(
        child: Center(
          child: loading
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline, color: TC.muted, size: 32),
                    const SizedBox(height: 8),
                    Text(
                      error ?? 'No se pudo cargar el perfil.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: TC.muted),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
        ),
      );
    }

    final themeController = ThemeScope.of(context);
    final isDark = themeController.mode == TorukaThemeMode.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 820;
        final header = _Header(
          perfil: perfil,
          onSubirFoto: onSubirFoto,
          subiendoFoto: subiendoFoto,
          renovarFoto: renovarFoto,
        );
        final datos = _Card(
          title: 'Información de la cuenta',
          child: Column(
            children: [
              _Field(Icons.badge_outlined, 'Nombre', perfil.nombre),
              _Field(Icons.badge_outlined, 'Apellido', perfil.apellido),
              _Field(
                Icons.mail_outline,
                'Correo electrónico',
                perfil.correoElectronico,
              ),
              _Field(
                Icons.numbers_outlined,
                'Código de empleado',
                perfil.codigoEmpleado,
              ),
              _Field(Icons.fingerprint, 'ID de usuario', perfil.id),
            ],
          ),
        );
        final preferencias = _Card(
          title: 'Preferencias y seguridad',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: isDark,
                onChanged: (_) => themeController.toggle(),
                title: Text(
                  'Tema oscuro',
                  style: TextStyle(color: TC.text, fontSize: 13),
                ),
                subtitle: Text(
                  'Cambia la apariencia de toda la aplicación.',
                  style: TextStyle(color: TC.muted, fontSize: 11),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: onChangePassword,
                    icon: const Icon(Icons.lock_outline, size: 16),
                    label: const Text('Cambiar contraseña'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onLogout,
                    icon: const Icon(Icons.logout_outlined, size: 16),
                    label: const Text('Cerrar sesión'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Para modificar tus datos o roles contacta a Gerencia.',
                style: TextStyle(color: TC.soft, fontSize: 11),
              ),
            ],
          ),
        );

        if (!wide) {
          return Column(
            children: [
              header,
              const SizedBox(height: 14),
              datos,
              const SizedBox(height: 14),
              preferencias,
            ],
          );
        }
        return Column(
          children: [
            header,
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: datos),
                const SizedBox(width: 14),
                Expanded(flex: 2, child: preferencias),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.perfil,
    required this.onSubirFoto,
    required this.subiendoFoto,
    required this.renovarFoto,
  });

  final PerfilUsuario perfil;
  final VoidCallback onSubirFoto;
  final bool subiendoFoto;
  final Future<String?> Function() renovarFoto;

  @override
  Widget build(BuildContext context) {
    final statusColor = perfil.activo
        ? const Color(0xFF1F8A4C)
        : const Color(0xFFB42318);
    return _Card(
      child: Wrap(
        spacing: 18,
        runSpacing: 14,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          UserAvatar(
            initials: perfil.iniciales,
            imageSource: perfil.foto,
            renovarFoto: renovarFoto,
            size: 84,
            radius: 20,
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                perfil.nombreCompleto,
                style: TextStyle(
                  color: TC.text,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                perfil.correoElectronico,
                style: TextStyle(color: TC.muted, fontSize: 13),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _Chip(perfil.estado, statusColor),
                  for (final role in perfil.roles) _Chip(role, TC.blue),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: subiendoFoto ? null : onSubirFoto,
                icon: subiendoFoto
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.photo_camera_outlined, size: 16),
                label: Text(subiendoFoto ? 'Subiendo...' : 'Cambiar foto'),
              ),
              Text(
                'JPG, PNG o WebP · máximo 5 MB',
                style: TextStyle(color: TC.muted, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: TC.soft),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: TC.muted, fontSize: 11)),
                const SizedBox(height: 2),
                SelectableText(
                  value.isEmpty ? '—' : value,
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.title});

  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: TextStyle(
                color: TC.text,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
          ],
          child,
        ],
      ),
    );
  }
}
