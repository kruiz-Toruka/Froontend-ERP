import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../data/usuario/usuario_api_service.dart';
import '../../../../domain/enums.dart';
import '../../../../domain/usuario/crear_usuario.dart';
import '../../../../domain/usuario/usuario_lista.dart';

/// Crea un usuario o edita uno existente. Devuelve `true` si hubo cambios.
class UsuarioFormDialog extends StatefulWidget {
  const UsuarioFormDialog({
    super.key,
    required this.service,
    required this.accessToken,
    this.usuario,
  });

  final UsuarioApiService service;
  final String accessToken;
  final UsuarioLista? usuario;

  @override
  State<UsuarioFormDialog> createState() => _UsuarioFormDialogState();
}

class _UsuarioFormDialogState extends State<UsuarioFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.usuario?.nombre);
  late final _apellido = TextEditingController(text: widget.usuario?.apellido);
  late final _correo = TextEditingController(
    text: widget.usuario?.correoElectronico,
  );
  late final _codigo = TextEditingController(
    text: widget.usuario?.codigoEmpleado,
  );
  late final _foto = TextEditingController(text: widget.usuario?.foto);
  final _contrasena = TextEditingController();

  late EstadoUsuario _estado = widget.usuario == null || widget.usuario!.activo
      ? EstadoUsuario.activo
      : EstadoUsuario.inactivo;
  late final Set<RolSistema> _roles = {
    for (final role in widget.usuario?.roles ?? const <String>[])
      ?RolSistema.fromName(role),
  };
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  bool get _isEdit => widget.usuario != null;

  @override
  void dispose() {
    for (final controller in [
      _nombre,
      _apellido,
      _correo,
      _codigo,
      _foto,
      _contrasena,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _required(String? value, String message) =>
      value == null || value.trim().isEmpty ? message : null;

  String _errorMessage(UsuarioApiException error) {
    if (error.errors.isNotEmpty) return error.errors.join('\n');
    return switch (error.statusCode) {
      409 => 'Ya existe un usuario con ese correo electrónico.',
      404 => 'No se encontró el usuario.',
      401 || 403 => 'No tienes permiso para realizar esta acción.',
      _ => error.error ?? 'No se pudo guardar el usuario.',
    };
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_roles.isEmpty) {
      setState(() => _error = 'Selecciona al menos un rol.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_isEdit) {
        await _saveEdit();
      } else {
        await widget.service.crear(
          accessToken: widget.accessToken,
          request: CrearUsuarioRequest(
            nombre: _nombre.text.trim(),
            apellido: _apellido.text.trim(),
            correoElectronico: _correo.text.trim(),
            contrasena: _contrasena.text,
            codigoEmpleado: _codigo.text.trim(),
            estado: _estado,
            roles: _roles.toList(),
            foto: _foto.text.trim().isEmpty ? null : _foto.text.trim(),
          ),
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on UsuarioApiException catch (error) {
      if (mounted) setState(() => _error = _errorMessage(error));
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo conectar con el servidor.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveEdit() async {
    final original = widget.usuario!;
    String? changed(String value, String? current) {
      final text = value.trim();
      return text == (current ?? '') ? null : text;
    }

    final request = ActualizarUsuarioRequest(
      nombre: changed(_nombre.text, original.nombre),
      apellido: changed(_apellido.text, original.apellido),
      email: changed(_correo.text, original.correoElectronico),
      codigoEmpleado: changed(_codigo.text, original.codigoEmpleado),
      foto: changed(_foto.text, original.foto),
      estado: _estado.value == (original.activo ? 1 : 2) ? null : _estado,
    );
    if (request.toPatchOperations().isNotEmpty) {
      await widget.service.actualizar(
        accessToken: widget.accessToken,
        id: original.id,
        request: request,
      );
    }

    final originalRoles = {
      for (final role in original.roles) ?RolSistema.fromName(role),
    };
    if (originalRoles.length != _roles.length ||
        !originalRoles.containsAll(_roles)) {
      await widget.service.cambiarRoles(
        accessToken: widget.accessToken,
        id: original.id,
        request: CambiarRolesRequest(roles: _roles.toList()),
      );
    }
  }

  InputDecoration _decoration(String label, {IconData? icon}) =>
      InputDecoration(
        labelText: label,
        prefixIcon: icon == null ? null : Icon(icon, size: 18),
        border: const OutlineInputBorder(),
        isDense: true,
      );

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    Widget pair(Widget a, Widget b) => wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: a),
              const SizedBox(width: 12),
              Expanded(child: b),
            ],
          )
        : Column(children: [a, const SizedBox(height: 12), b]);

    return AlertDialog(
      title: Text(_isEdit ? 'Editar usuario' : 'Nuevo usuario'),
      content: SizedBox(
        width: 560,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                pair(
                  TextFormField(
                    controller: _nombre,
                    maxLength: 100,
                    decoration: _decoration('Nombre'),
                    validator: (v) => _required(v, 'Ingresa el nombre'),
                  ),
                  TextFormField(
                    controller: _apellido,
                    maxLength: 100,
                    decoration: _decoration('Apellido'),
                    validator: (v) => _required(v, 'Ingresa el apellido'),
                  ),
                ),
                const SizedBox(height: 4),
                TextFormField(
                  controller: _correo,
                  maxLength: 256,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _decoration(
                    'Correo electrónico',
                    icon: Icons.mail_outline,
                  ),
                  validator: (v) {
                    final text = v?.trim() ?? '';
                    if (text.isEmpty) return 'Ingresa el correo';
                    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)
                        ? null
                        : 'Correo no válido';
                  },
                ),
                const SizedBox(height: 4),
                pair(
                  TextFormField(
                    controller: _codigo,
                    maxLength: 50,
                    decoration: _decoration('Código de empleado'),
                    validator: (v) => _required(v, 'Ingresa el código'),
                  ),
                  _isEdit
                      ? DropdownButtonFormField<EstadoUsuario>(
                          initialValue: _estado,
                          decoration: _decoration('Estado'),
                          items: [
                            for (final item in EstadoUsuario.values)
                              DropdownMenuItem(
                                value: item,
                                child: Text(item.label),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => _estado = value ?? _estado),
                        )
                      : TextFormField(
                          controller: _contrasena,
                          obscureText: _obscure,
                          maxLength: 256,
                          decoration: _decoration('Contraseña inicial')
                              .copyWith(
                                suffixIcon: IconButton(
                                  onPressed: () =>
                                      setState(() => _obscure = !_obscure),
                                  icon: Icon(
                                    _obscure
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 18,
                                  ),
                                ),
                              ),
                          validator: (v) => (v ?? '').length < 12
                              ? 'Mínimo 12 caracteres'
                              : null,
                        ),
                ),
                const SizedBox(height: 4),
                TextFormField(
                  controller: _foto,
                  maxLength: 2048,
                  decoration: _decoration(
                    'Foto (URL, opcional)',
                    icon: Icons.image_outlined,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Roles',
                  style: TextStyle(
                    color: TC.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final role in RolSistema.values)
                      FilterChip(
                        label: Text(role.label),
                        selected: _roles.contains(role),
                        onSelected: (selected) => setState(() {
                          selected ? _roles.add(role) : _roles.remove(role);
                        }),
                      ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFB42318).withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: Color(0xFFD64545),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_isEdit ? 'Guardar cambios' : 'Crear usuario'),
        ),
      ],
    );
  }
}
