class ReceptorFactura {
  const ReceptorFactura({
    required this.rnc,
    required this.razonSocial,
    required this.direccion,
  });

  final String rnc;
  final String razonSocial;
  final String direccion;

  factory ReceptorFactura.fromJson(Map<String, dynamic> json) {
    if (json['rnc'] != null && json['rnc'] is! String) {
      throw const FormatException('El campo rnc debe ser una cadena de texto.');
    }
    if (json['razon_social'] != null && json['razon_social'] is! String) {
      throw const FormatException(
        'El campo razon_social debe ser una cadena de texto.',
      );
    }
    if (json['direccion'] != null && json['direccion'] is! String) {
      throw const FormatException(
        'El campo direccion debe ser una cadena de texto.',
      );
    }

    return ReceptorFactura(
      rnc: json['rnc']?.toString() ?? '',
      razonSocial: json['razon_social']?.toString() ?? '',
      direccion: json['direccion']?.toString() ?? '',
    );
  }
}
