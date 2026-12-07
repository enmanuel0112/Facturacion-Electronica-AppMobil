class DetalleFactura {
  const DetalleFactura({
    required this.linea,
    required this.descripcion,
    required this.cantidad,
    required this.precioUnitario,
    required this.descuento,
    required this.tasaItbis,
    required this.itbis,
    required this.subtotal,
  });

  final int linea;
  final String descripcion;
  final double cantidad;
  final double precioUnitario;
  final double descuento;
  final int tasaItbis;
  final double itbis;
  final double subtotal;

  factory DetalleFactura.fromJson(Map<String, dynamic> json) {
    if (json['linea'] != null && json['linea'] is! num) {
      throw const FormatException('El campo linea debe ser numérico.');
    }
    if (json['descripcion'] != null && json['descripcion'] is! String) {
      throw const FormatException(
        'El campo descripcion debe ser una cadena de texto.',
      );
    }
    if (json['cantidad'] != null && json['cantidad'] is! num) {
      throw const FormatException('El campo cantidad debe ser numérico.');
    }
    if (json['precio_unitario'] != null && json['precio_unitario'] is! num) {
      throw const FormatException(
        'El campo precio_unitario debe ser numérico.',
      );
    }
    if (json['descuento'] != null && json['descuento'] is! num) {
      throw const FormatException('El campo descuento debe ser numérico.');
    }
    if (json['tasa_itbis'] != null && json['tasa_itbis'] is! num) {
      throw const FormatException('El campo tasa_itbis debe ser numérico.');
    }
    if (json['itbis'] != null && json['itbis'] is! num) {
      throw const FormatException('El campo itbis debe ser numérico.');
    }
    if (json['subtotal'] != null && json['subtotal'] is! num) {
      throw const FormatException('El campo subtotal debe ser numérico.');
    }

    return DetalleFactura(
      linea: (json['linea'] as num?)?.toInt() ?? 0,
      descripcion: json['descripcion']?.toString() ?? '',
      cantidad: (json['cantidad'] as num?)?.toDouble() ?? 0.0,
      precioUnitario: (json['precio_unitario'] as num?)?.toDouble() ?? 0.0,
      descuento: (json['descuento'] as num?)?.toDouble() ?? 0.0,
      tasaItbis: (json['tasa_itbis'] as num?)?.toInt() ?? 0,
      itbis: (json['itbis'] as num?)?.toDouble() ?? 0.0,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
