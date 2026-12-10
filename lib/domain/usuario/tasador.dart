class Tasador {
  const Tasador({
    required this.id,
    required this.nombre,
    required this.apellido,
    required this.nombreCompleto,
    required this.codigoEmpleado,
    required this.correoElectronico,
    this.foto,
  });

  final String id;
  final String nombre;
  final String apellido;
  final String nombreCompleto;
  final String codigoEmpleado;
  final String correoElectronico;
  final String? foto;

  factory Tasador.fromJson(Map<String, dynamic> json) {
    return Tasador(
      id: json['id']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      apellido: json['apellido']?.toString() ?? '',
      nombreCompleto:
          json['nombreCompleto']?.toString() ??
          '${json['nombre'] ?? ''} ${json['apellido'] ?? ''}'.trim(),
      codigoEmpleado: json['codigoEmpleado']?.toString() ?? '',
      correoElectronico: json['correoElectronico']?.toString() ?? '',
      foto: json['foto']?.toString(),
    );
  }
}
