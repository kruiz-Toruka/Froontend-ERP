import '../enums.dart';

class ActualizarUsuarioRequest {
  const ActualizarUsuarioRequest({
    this.nombre,
    this.apellido,
    this.email,
    this.codigoEmpleado,
    this.foto,
    this.estado,
  });

  final String? nombre;
  final String? apellido;
  final String? email;
  final String? codigoEmpleado;
  final String? foto;
  final EstadoUsuario? estado;

  List<Map<String, dynamic>> toPatchOperations() {
    final operations = <Map<String, dynamic>>[];
    if (nombre != null) {
      operations.add({'op': 'replace', 'path': '/nombre', 'value': nombre});
    }
    if (apellido != null) {
      operations.add({'op': 'replace', 'path': '/apellido', 'value': apellido});
    }
    if (email != null) {
      operations.add({'op': 'replace', 'path': '/Email', 'value': email});
    }
    if (codigoEmpleado != null) {
      operations.add({
        'op': 'replace',
        'path': '/codigoEmpleado',
        'value': codigoEmpleado,
      });
    }
    if (foto != null) {
      operations.add({'op': 'replace', 'path': '/foto', 'value': foto});
    }
    if (estado != null) {
      operations.add({
        'op': 'replace',
        'path': '/estado',
        'value': estado!.value,
      });
    }
    return operations;
  }
}

class CrearUsuarioRequest {
  const CrearUsuarioRequest({
    required this.nombre,
    required this.apellido,
    required this.correoElectronico,
    required this.contrasena,
    required this.codigoEmpleado,
    required this.estado,
    required this.roles,
    this.foto,
  });

  final String nombre;
  final String apellido;
  final String correoElectronico;
  final String contrasena;
  final String codigoEmpleado;
  final EstadoUsuario estado;
  final List<RolSistema> roles;
  final String? foto;

  Map<String, dynamic> toJson() => {
    'nombre': nombre,
    'apellido': apellido,
    'correoElectronico': correoElectronico,
    'contrasena': contrasena,
    'codigoEmpleado': codigoEmpleado,
    'estado': estado.value,
    'roles': roles.map((role) => role.value).toList(),
    'foto': foto,
  };
}

class CambiarRolesRequest {
  const CambiarRolesRequest({required this.roles});

  final List<RolSistema> roles;

  Map<String, dynamic> toJson() => {
    'roles': roles.map((role) => role.value).toList(),
  };
}

class UsuarioCreado {
  const UsuarioCreado({
    required this.id,
    required this.nombre,
    required this.apellido,
    required this.correoElectronico,
    required this.codigoEmpleado,
    required this.roles,
  });

  final String id;
  final String nombre;
  final String apellido;
  final String correoElectronico;
  final String codigoEmpleado;
  final List<String> roles;

  factory UsuarioCreado.fromJson(Map<String, dynamic> json) {
    return UsuarioCreado(
      id: json['id']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      apellido: json['apellido']?.toString() ?? '',
      correoElectronico: json['correoElectronico']?.toString() ?? '',
      codigoEmpleado: json['codigoEmpleado']?.toString() ?? '',
      roles: (json['roles'] as List<dynamic>? ?? const [])
          .map((role) => role.toString())
          .toList(),
    );
  }
}
