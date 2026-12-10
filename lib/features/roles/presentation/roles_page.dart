import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/usuario/usuario_api_service.dart';
import '../../../domain/usuario/usuario_lista.dart';
import '../../dashboard/presentation/destinos_dashboard.dart';

// Matriz de módulos por rol. Se calcula con la misma regla que arma el menú,
// por lo que siempre refleja lo que cada rol ve realmente.
class RolesPage extends StatefulWidget {
  const RolesPage({super.key, required this.accessToken, this.service});
  final String accessToken;
  final UsuarioApiService? service;

  @override
  State<RolesPage> createState() => _RolesPageState();
}

class _RolInfo {
  const _RolInfo(this.clave, this.nombre, this.descripcion);
  final String clave;
  final String nombre;
  final String descripcion;
}

class _RolesPageState extends State<RolesPage> {
  static const _roles = [
    _RolInfo('Recepcion', 'Recepción', 'Registra clientes, inmuebles y expedientes.'),
    _RolInfo('Tasador', 'Tasador', 'Visita inmuebles y captura evidencias.'),
    _RolInfo('Revisor', 'Revisor', 'Valida documentos, datos y valoraciones.'),
    _RolInfo('Administracion', 'Administración', 'Pagos, finanzas y contabilidad.'),
    _RolInfo('Gerencia', 'Gerencia', 'Supervisa toda la operación y administra usuarios.'),
    _RolInfo('Firmante', 'Firmante', 'Firma los informes aprobados.'),
    _RolInfo('Desarrollador', 'Desarrollador', 'Acceso total para soporte técnico.'),
  ];

  late final UsuarioApiService _service;
  Map<String, int> _conteo = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? UsuarioApiService();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final List<UsuarioLista> usuarios = await _service.listar(
        accessToken: widget.accessToken,
      );
      final conteo = <String, int>{};
      for (final u in usuarios.where((u) => u.activo)) {
        for (final r in u.roles) {
          conteo[r] = (conteo[r] ?? 0) + 1;
        }
      }
      if (mounted) setState(() => _conteo = conteo);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo cargar el conteo de usuarios.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, Set<String>> _modulosPorRol() => {
    for (final r in _roles)
      r.clave: {
        for (final d in destinosParaRoles((x) => x == r.clave))
          if (d.routeId != 'detail') d.routeId,
      },
  };

  @override
  Widget build(BuildContext context) {
    final porRol = _modulosPorRol();
    final modulos = <String, DashboardDestination>{};
    for (final r in _roles) {
      for (final d in destinosParaRoles((x) => x == r.clave)) {
        if (d.routeId != 'detail') modulos.putIfAbsent(d.routeId, () => d);
      }
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Roles y permisos',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: TC.text),
        ),
        const SizedBox(height: 4),
        Text(
          'Qué módulos ve cada rol. Un usuario con varios roles ve la unión de todos. '
          'Para asignar roles usa Usuarios y roles.',
          style: TextStyle(color: TC.muted),
        ),
        const SizedBox(height: 16),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(_error!, style: TextStyle(color: TC.muted)),
          ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [for (final r in _roles) _tarjeta(r, porRol[r.clave]!.length)],
        ),
        const SizedBox(height: 20),
        Material(
          color: TC.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: TC.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: [
                const DataColumn(label: Text('Módulo')),
                for (final r in _roles) DataColumn(label: Text(r.nombre)),
              ],
              rows: [
                for (final m in modulos.values)
                  DataRow(
                    cells: [
                      DataCell(Text(m.label)),
                      for (final r in _roles)
                        DataCell(
                          porRol[r.clave]!.contains(m.routeId)
                              ? const Icon(Icons.check_circle, color: Color(0xFF1E9E6A), size: 20)
                              : Icon(Icons.remove, color: TC.muted, size: 18),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _tarjeta(_RolInfo r, int modulos) {
    final usuarios = _conteo[r.clave];
    return SizedBox(
      width: 250,
      child: Material(
        color: TC.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: TC.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                r.nombre,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: TC.text),
              ),
              const SizedBox(height: 4),
              Text(r.descripcion, style: TextStyle(color: TC.muted)),
              const SizedBox(height: 10),
              Text(
                '$modulos módulos · '
                '${_loading ? '…' : '${usuarios ?? 0} usuarios activos'}',
                style: TextStyle(color: TC.text, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
