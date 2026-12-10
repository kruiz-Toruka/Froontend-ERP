class UsuarioLista {
  const UsuarioLista({
    required this.id,
    required this.nombre,
    required this.apellido,
    required this.nombreCompleto,
    required this.correoElectronico,
    required this.codigoEmpleado,
    required this.estado,
    required this.activo,
    required this.roles,
    this.foto,
    this.miniatura,
  });

  final String id;
  final String nombre;
  final String apellido;
  final String nombreCompleto;
  final String correoElectronico;
  final String codigoEmpleado;
  final String estado;
  final bool activo;
  final List<String> roles;
  final String? foto;
  final String? miniatura;

  String get iniciales {
    final parts = [nombre, apellido].where((part) => part.trim().isNotEmpty);
    final value = parts.map((part) => part.trim()[0]).join().toUpperCase();
    return value.isEmpty ? 'T' : value;
  }

  factory UsuarioLista.fromJson(Map<String, dynamic> json) {
    String? optional(dynamic value) {
      final text = value?.toString().trim();
      return text == null || text.isEmpty ? null : text;
    }

    final nombre = json['nombre']?.toString() ?? '';
    final apellido = json['apellido']?.toString() ?? '';
    final estado = json['estado']?.toString() ?? '';
    return UsuarioLista(
      id: json['id']?.toString() ?? '',
      nombre: nombre,
      apellido: apellido,
      nombreCompleto:
          optional(json['nombreCompleto']) ?? '$nombre $apellido'.trim(),
      correoElectronico: json['correoElectronico']?.toString() ?? '',
      codigoEmpleado: json['codigoEmpleado']?.toString() ?? '',
      estado: estado,
      activo: json['activo'] as bool? ?? estado.toLowerCase() == 'activo',
      roles: (json['roles'] as List<dynamic>? ?? const [])
          .map((role) => role.toString())
          .toList(),
      foto: optional(json['foto']),
      miniatura: optional(json['miniatura']),
    );
  }
}
