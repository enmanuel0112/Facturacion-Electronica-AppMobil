import 'emission_item.dart';

/// Tipos de comprobante que exige la rúbrica.
enum EcfType {
  creditoFiscal(
    31,
    'e-CF 31 · Crédito fiscal',
    'Para empresas o profesionales con RNC que necesitan sustentar gastos e '
        'ITBIS ante la DGII.',
  ),
  consumo(
    32,
    'e-CF 32 · Consumo',
    'Para ventas a consumidor final. No requiere RNC obligatorio salvo montos '
        'altos.',
  );

  const EcfType(this.code, this.label, this.description);

  final int code;
  final String label;
  final String description;
}

/// Totales calculados localmente a partir de las partidas.
class EmissionTotals {
  const EmissionTotals({
    required this.descuentoCents,
    required this.subtotalCents,
    required this.itbisCents,
  });

  factory EmissionTotals.of(List<EmissionItem> items) {
    var descuento = 0;
    var subtotal = 0;
    var itbis = 0;
    for (final item in items) {
      descuento += item.descuentoCents;
      subtotal += item.baseCents;
      itbis += item.itbisCents;
    }
    return EmissionTotals(
      descuentoCents: descuento,
      subtotalCents: subtotal,
      itbisCents: itbis,
    );
  }

  final int descuentoCents;
  final int subtotalCents;
  final int itbisCents;

  int get totalCents => subtotalCents + itbisCents;
}

/// Solicitud de emisión (`FacturaNueva`).
class EmissionRequest {
  const EmissionRequest({
    required this.tipo,
    required this.items,
    this.clienteId,
    this.latitud,
    this.longitud,
    this.uid,
  });

  final EcfType tipo;
  final List<EmissionItem> items;
  final String? clienteId;
  final double? latitud;
  final double? longitud;

  /// Identificador estable del intento; evita duplicados al reintentar.
  final String? uid;

  Map<String, dynamic> toJson({bool includeUid = true}) => {
    'tipo_ecf': tipo.code.toString(),
    if (clienteId != null) 'cliente_id': clienteId,
    'items': [for (final item in items) item.toJson()],
    if (latitud != null) 'latitud': latitud,
    if (longitud != null) 'longitud': longitud,
    if (includeUid && uid != null) 'uid': uid,
  };
}
