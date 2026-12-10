import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../data/usuario/usuario_api_service.dart';
import '../../../domain/enums.dart';
import '../../../domain/usuario/crear_usuario.dart';
import '../../../domain/usuario/usuario_lista.dart';
import 'widgets/usuario_form_dialog.dart';
import 'widgets/subir_foto.dart';

class UsuariosPage extends StatefulWidget {
  const UsuariosPage({
    super.key,
    required this.accessToken,
    required this.puedeSubirFoto,
    required this.onFotoActualizada,
  });

  final String accessToken;
  final bool puedeSubirFoto;
  final void Function(String id, String urlTemporal) onFotoActualizada;

  @override
  State<UsuariosPage> createState() => _UsuariosPageState();
}

class _UsuariosPageState extends State<UsuariosPage> {
  static const _pageSize = 10;
  static const _green = Color(0xFF1F8A4C);
  static const _red = Color(0xFFB42318);

  final _service = UsuarioApiService();
  final _searchController = TextEditingController();

  List<UsuarioLista> _usuarios = const [];
  bool _loading = true;
  bool _subiendoFoto = false;
  String? _error;
  String _query = '';
  String? _rol;
  bool? _activo;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _service.close();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final usuarios = await _service.listar(accessToken: widget.accessToken);
      usuarios.sort(
        (a, b) => a.nombreCompleto.toLowerCase().compareTo(
          b.nombreCompleto.toLowerCase(),
        ),
      );
      if (!mounted) return;
      setState(() => _usuarios = usuarios);
    } on UsuarioApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.error ?? 'Error HTTP ${e.statusCode}');
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo conectar con el servidor.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<UsuarioLista> get _filtered {
    final query = _query.trim().toLowerCase();
    return _usuarios.where((u) {
      if (_activo != null && u.activo != _activo) return false;
      if (_rol != null && !u.roles.any((r) => _roleLabel(r) == _rol)) {
        return false;
      }
      if (query.isEmpty) return true;
      return u.nombreCompleto.toLowerCase().contains(query) ||
          u.correoElectronico.toLowerCase().contains(query) ||
          u.codigoEmpleado.toLowerCase().contains(query);
    }).toList();
  }

  String _roleLabel(String role) => RolSistema.fromName(role)?.label ?? role;

  void _snack(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _openForm([UsuarioLista? usuario]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => UsuarioFormDialog(
        service: _service,
        accessToken: widget.accessToken,
        usuario: usuario,
      ),
    );
    if (saved == true) {
      _snack(usuario == null ? 'Usuario creado.' : 'Usuario actualizado.');
      _load();
    }
  }

  Future<void> _subirFoto(UsuarioLista usuario) async {
    if (_subiendoFoto) return;
    setState(() => _subiendoFoto = true);
    try {
      final resultado = await seleccionarYSubirFoto(
        context: context,
        service: _service,
        accessToken: widget.accessToken,
        usuarioId: usuario.id,
      );
      if (!mounted || resultado == null) return;
      widget.onFotoActualizada(usuario.id, resultado.urlTemporal);
      await _load();
    } finally {
      if (mounted) setState(() => _subiendoFoto = false);
    }
  }

  Future<void> _toggleActivo(UsuarioLista usuario) async {
    final activar = !usuario.activo;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(activar ? 'Activar usuario' : 'Desactivar usuario'),
        content: Text(
          activar
              ? '¿Activar a ${usuario.nombreCompleto}?'
              : '¿Desactivar a ${usuario.nombreCompleto}? No podrá iniciar sesión.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(activar ? 'Activar' : 'Desactivar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _service.actualizar(
        accessToken: widget.accessToken,
        id: usuario.id,
        request: ActualizarUsuarioRequest(
          estado: activar ? EstadoUsuario.activo : EstadoUsuario.inactivo,
        ),
      );
      if (!mounted) return;
      _snack(activar ? 'Usuario activado.' : 'Usuario desactivado.');
      _load();
    } on UsuarioApiException catch (e) {
      if (!mounted) return;
      _snack(
        e.errors.isNotEmpty
            ? e.errors.join(' ')
            : e.error ?? 'No se pudo cambiar el estado.',
      );
    } catch (_) {
      if (mounted) _snack('No se pudo conectar con el servidor.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 760;
    final filtered = _filtered;
    final pages = (filtered.length / _pageSize).ceil().clamp(1, 9999);
    final page = _page.clamp(0, pages - 1);
    final visible = filtered.skip(page * _pageSize).take(_pageSize).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _metrics(isMobile),
        const SizedBox(height: 14),
        _toolbar(isMobile),
        const SizedBox(height: 14),
        if (_loading && _usuarios.isEmpty)
          const _Panel(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (_error != null)
          _Panel(
            child: Column(
              children: [
                Icon(Icons.error_outline, color: TC.muted, size: 32),
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: TC.muted)),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          )
        else if (visible.isEmpty)
          _Panel(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.group_off_outlined, color: TC.soft, size: 34),
                  const SizedBox(height: 8),
                  Text(
                    'No hay usuarios que coincidan con la búsqueda.',
                    style: TextStyle(color: TC.muted),
                  ),
                ],
              ),
            ),
          )
        else
          _Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                if (!isMobile) _tableHeader(),
                for (var i = 0; i < visible.length; i++) ...[
                  if (i > 0 || !isMobile) Divider(height: 1, color: TC.border),
                  _row(visible[i], isMobile),
                ],
              ],
            ),
          ),
        const SizedBox(height: 12),
        _pagination(filtered.length, page, pages),
      ],
    );
  }

  Widget _metrics(bool isMobile) {
    final total = _usuarios.length;
    final activos = _usuarios.where((u) => u.activo).length;
    final tasadores = _usuarios
        .where(
          (u) =>
              u.roles.any((r) => RolSistema.fromName(r) == RolSistema.tasador),
        )
        .length;
    final cards = [
      _Metric('Total de usuarios', '$total', Icons.groups_outlined, TC.blue),
      _Metric('Activos', '$activos', Icons.check_circle_outline, _green),
      _Metric('Inactivos', '${total - activos}', Icons.block_outlined, _red),
      _Metric(
        'Tasadores',
        '$tasadores',
        Icons.assignment_ind_outlined,
        const Color(0xFFD98A00),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900 ? 4 : 2;
        const spacing = 12.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final card in cards) SizedBox(width: width, child: card),
          ],
        );
      },
    );
  }

  Widget _toolbar(bool isMobile) {
    final search = TextField(
      controller: _searchController,
      onChanged: (value) => setState(() {
        _query = value;
        _page = 0;
      }),
      decoration: InputDecoration(
        hintText: 'Buscar por nombre, correo o código',
        prefixIcon: const Icon(Icons.search, size: 18),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close, size: 16),
                onPressed: () => setState(() {
                  _searchController.clear();
                  _query = '';
                }),
              ),
        isDense: true,
        border: const OutlineInputBorder(),
      ),
    );
    final rol = DropdownButtonFormField<String?>(
      initialValue: _rol,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Rol',
        isDense: true,
        border: OutlineInputBorder(),
      ),
      items: [
        const DropdownMenuItem(value: null, child: Text('Todos')),
        for (final role in RolSistema.values)
          DropdownMenuItem(value: role.label, child: Text(role.label)),
      ],
      onChanged: (value) => setState(() {
        _rol = value;
        _page = 0;
      }),
    );
    final estado = DropdownButtonFormField<bool?>(
      initialValue: _activo,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Estado',
        isDense: true,
        border: OutlineInputBorder(),
      ),
      items: const [
        DropdownMenuItem(value: null, child: Text('Todos')),
        DropdownMenuItem(value: true, child: Text('Activos')),
        DropdownMenuItem(value: false, child: Text('Inactivos')),
      ],
      onChanged: (value) => setState(() {
        _activo = value;
        _page = 0;
      }),
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Actualizar',
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.refresh),
        ),
        const SizedBox(width: 4),
        FilledButton.icon(
          onPressed: () => _openForm(),
          icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
          label: const Text('Nuevo usuario'),
        ),
      ],
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          search,
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: rol),
              const SizedBox(width: 10),
              Expanded(child: estado),
            ],
          ),
          const SizedBox(height: 10),
          Align(alignment: Alignment.centerRight, child: actions),
        ],
      );
    }
    return Row(
      children: [
        Expanded(flex: 4, child: search),
        const SizedBox(width: 12),
        Expanded(flex: 2, child: rol),
        const SizedBox(width: 12),
        Expanded(flex: 2, child: estado),
        const SizedBox(width: 12),
        actions,
      ],
    );
  }

  Widget _tableHeader() {
    TextStyle style() =>
        TextStyle(color: TC.muted, fontSize: 11, fontWeight: FontWeight.w700);
    return Container(
      color: TC.surfaceAlt,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text('USUARIO', style: style())),
          Expanded(flex: 2, child: Text('CÓDIGO', style: style())),
          Expanded(flex: 4, child: Text('ROLES', style: style())),
          Expanded(flex: 2, child: Text('ESTADO', style: style())),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _row(UsuarioLista u, bool isMobile) {
    final identity = Row(
      children: [
        UserAvatar(
          initials: u.iniciales,
          imageSource: u.foto,
          renovarFoto: widget.puedeSubirFoto
              ? () => _service.obtenerUrlFoto(
                  accessToken: widget.accessToken,
                  usuarioId: u.id,
                )
              : null,
          size: 40,
          radius: 10,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                u.nombreCompleto,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: TC.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                u.correoElectronico,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: TC.muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
    final roles = Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [for (final role in u.roles) _Pill(_roleLabel(role), TC.blue)],
    );
    final estado = _Pill(
      u.activo ? 'Activo' : 'Inactivo',
      u.activo ? _green : _red,
    );
    final menu = PopupMenuButton<String>(
      tooltip: 'Acciones',
      onSelected: (value) {
        switch (value) {
          case 'edit':
            _openForm(u);
          case 'toggle':
            _toggleActivo(u);
          case 'foto':
            _subirFoto(u);
          case 'copy':
            Clipboard.setData(ClipboardData(text: u.id));
            _snack('ID copiado.');
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(value: 'edit', child: Text('Editar')),
        if (widget.puedeSubirFoto)
          PopupMenuItem(
            value: 'foto',
            enabled: !_subiendoFoto,
            child: Text(_subiendoFoto ? 'Subiendo foto...' : 'Cambiar foto'),
          ),
        PopupMenuItem(
          value: 'toggle',
          child: Text(u.activo ? 'Desactivar' : 'Activar'),
        ),
        const PopupMenuItem(value: 'copy', child: Text('Copiar ID')),
      ],
    );

    if (isMobile) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: TC.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: TC.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: identity),
                menu,
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                estado,
                const SizedBox(width: 8),
                Text(
                  u.codigoEmpleado,
                  style: TextStyle(color: TC.muted, fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 8),
            roles,
          ],
        ),
      );
    }
    return InkWell(
      onTap: () => _openForm(u),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Row(
          children: [
            Expanded(flex: 4, child: identity),
            Expanded(
              flex: 2,
              child: Text(
                u.codigoEmpleado,
                style: TextStyle(color: TC.text, fontSize: 12),
              ),
            ),
            Expanded(flex: 4, child: roles),
            Expanded(
              flex: 2,
              child: Align(alignment: Alignment.centerLeft, child: estado),
            ),
            SizedBox(width: 40, child: menu),
          ],
        ),
      ),
    );
  }

  Widget _pagination(int total, int page, int pages) {
    final from = total == 0 ? 0 : page * _pageSize + 1;
    final to = ((page + 1) * _pageSize).clamp(0, total);
    return Row(
      children: [
        Expanded(
          child: Text(
            'Mostrando $from–$to de $total',
            style: TextStyle(color: TC.muted, fontSize: 11),
          ),
        ),
        IconButton(
          onPressed: page > 0 ? () => setState(() => _page = page - 1) : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Text(
          '${page + 1} / $pages',
          style: TextStyle(color: TC.text, fontSize: 12),
        ),
        IconButton(
          onPressed: page < pages - 1
              ? () => setState(() => _page = page + 1)
              : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.padding = const EdgeInsets.all(20)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      child: child,
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, this.icon, this.color);

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: TC.muted, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, this.color);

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
