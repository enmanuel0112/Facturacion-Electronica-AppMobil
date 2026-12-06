import '../../products/domain/producto.dart';

/// Partida de una factura en preparación.
///
/// Cantidades en milésimas y dinero en centavos (ver `emission_money.dart`).
class EmissionItem {
  const EmissionItem({
    required this.descripcion,
    required this.cantidadMillis,
    required this.precioCents,
    required this.tasaItbis,
    this.productoId,
    this.descuentoCents = 0,
  });

  factory EmissionItem.fromProducto(
    Producto producto, {
    int cantidadMillis = 1000,
  }) => EmissionItem(
    productoId: producto.id,
    descripcion: producto.nombre,
    cantidadMillis: cantidadMillis,
    precioCents: (producto.precio * 100).round(),
    tasaItbis: producto.tasaItbis,
  );

  final String? productoId;
  final String descripcion;
  final int cantidadMillis;
  final int precioCents;
  final int tasaItbis;
  final int descuentoCents;

  EmissionItem copyWith({int? cantidadMillis, int? descuentoCents}) =>
      EmissionItem(
        productoId: productoId,
        descripcion: descripcion,
        cantidadMillis: cantidadMillis ?? this.cantidadMillis,
        precioCents: precioCents,
        tasaItbis: tasaItbis,
        descuentoCents: descuentoCents ?? this.descuentoCents,
      );

  /// Importe antes de descuento: cantidad × precio.
  int get brutoCents => (cantidadMillis * precioCents + 500) ~/ 1000;

  /// Base imponible de la partida (importe menos descuento).
  int get baseCents => brutoCents - descuentoCents;

  int get itbisCents => (baseCents * tasaItbis + 50) ~/ 100;

  int get totalCents => baseCents + itbisCents;

  /// Mensaje de error si la partida no es válida; `null` si lo es.
  String? validar() {
    if (cantidadMillis <= 0) {
      return '$descripcion: la cantidad debe ser mayor que cero.';
    }
    if (precioCents < 0) return '$descripcion: el precio no es válido.';
    if (descuentoCents < 0 || descuentoCents > brutoCents) {
      return '$descripcion: el descuento no puede superar el importe.';
    }
    return null;
  }

  /// Cuerpo JSON de la partida para el API.
  ///
  /// CONTRATO A VERIFICAR en Swagger (`Item`): nombres `producto_id`,
  /// `descripcion`, `cantidad`, `precio_unitario`, `tasa_itbis`, `descuento`
  /// y que `descuento` sea un importe en RD$ (no un porcentaje).
  Map<String, dynamic> toJson() => {
    if (productoId != null) 'producto_id': productoId,
    'descripcion': descripcion,
    'cantidad': cantidadMillis / 1000,
    'precio_unitario': precioCents / 100,
    'tasa_itbis': tasaItbis,
    if (descuentoCents > 0) 'descuento': descuentoCents / 100,
  };
}
