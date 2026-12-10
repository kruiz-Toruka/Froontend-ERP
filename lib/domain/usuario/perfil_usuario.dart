class PerfilUsuario {
  const PerfilUsuario({
    required this.id,
    required this.nombre,
    required this.apellido,
    required this.correoElectronico,
    required this.codigoEmpleado,
    required this.estado,
    required this.roles,
    this.foto,
    this.miniatura,
  });

  final String id;
  final String nombre;
  final String apellido;
  final String correoElectronico;
  final String codigoEmpleado;
  final String estado;
  final List<String> roles;
  final String? foto;
  final String? miniatura;

  String get nombreCompleto => '$nombre $apellido'.trim();

  String get iniciales {
    final parts = [nombre, apellido].where((part) => part.trim().isNotEmpty);
    final value = parts.map((part) => part.trim()[0]).join().toUpperCase();
    return value.isEmpty ? 'T' : value;
  }

  bool get activo => estado.toLowerCase() == 'activo';

  PerfilUsuario conFoto(String url) => PerfilUsuario(
    id: id,
    nombre: nombre,
    apellido: apellido,
    correoElectronico: correoElectronico,
    codigoEmpleado: codigoEmpleado,
    estado: estado,
    roles: roles,
    foto: url,
    miniatura: miniatura,
  );

  factory PerfilUsuario.fromJson(Map<String, dynamic> json) {
    String? optional(dynamic value) {
      final text = value?.toString().trim();
      return text == null || text.isEmpty ? null : text;
    }

    return PerfilUsuario(
      id: json['id']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      apellido: json['apellido']?.toString() ?? '',
      correoElectronico: json['correoElectronico']?.toString() ?? '',
      codigoEmpleado: json['codigoEmpleado']?.toString() ?? '',
      estado: json['estado']?.toString() ?? '',
      roles: (json['roles'] as List<dynamic>? ?? const [])
          .map((role) => role.toString())
          .toList(),
      foto: optional(json['foto']),
      miniatura: optional(json['miniatura']),
    );
  }
}
