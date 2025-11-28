class Package {
  final int id;
  final String idUnico;
  final String direccion;
  final String estado;
  final double latitud;
  final double longitud;

  Package({
    required this.id,
    required this.idUnico,
    required this.direccion,
    required this.estado,
    required this.latitud,
    required this.longitud,
  });

  factory Package.fromJson(Map<String, dynamic> json) {
    return Package(
      id: json['id'] ?? 0,
      idUnico: json['id_unico'] ?? '',
      direccion: json['direccion'] ?? '',
      estado: json['estado'] ?? 'pendiente',
      latitud: json['latitud'] != null ? double.parse(json['latitud'].toString()) : 0.0,
      longitud: json['longitud'] != null ? double.parse(json['longitud'].toString()) : 0.0,
    );
  }
}