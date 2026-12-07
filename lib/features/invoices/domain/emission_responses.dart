import '../../../core/network/api_exception.dart';

// CONTRATO A VERIFICAR en Swagger: nombres de campos de las respuestas de
// `POST /facturas/calcular` (`Calculo`), `POST /facturas` y
// `GET /facturas/{id}/estado`. Todo el mapeo está en este archivo; si Swagger
// usa otros nombres, solo hay que ajustar aquí.

/// Devuelve el objeto anidado bajo alguna de [keys], o [data] si es plano.
Map<String, dynamic> _unwrap(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value is Map<String, dynamic>) return value;
  }
  return data;
}

double? _asDouble(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('${value ?? ''}');

int? _toCents(double? value) => value == null ? null : (value * 100).round();

/// Resultado de `POST /facturas/calcular`.
class InvoiceCalculation {
  const InvoiceCalculation({
    this.subtotalCents,
    this.itbisCents,
    this.totalCents,
    this.cantidadItems,
    this.validaParaEmitir,
  });

  factory InvoiceCalculation.fromJson(Map<String, dynamic> json) {
    final data = _unwrap(json, const ['calculo', 'resumen']);
    return InvoiceCalculation(
      subtotalCents: _toCents(_asDouble(data['subtotal'])),
      itbisCents: _toCents(_asDouble(data['total_itbis'] ?? data['itbis'])),
      totalCents: _toCents(_asDouble(data['total'])),
      cantidadItems: (data['cantidad_items'] as num?)?.toInt(),
      validaParaEmitir: data['valida_para_emitir'] as bool?,
    );
  }

  final int? subtotalCents;
  final int? itbisCents;
  final int? totalCents;
  final int? cantidadItems;
  final bool? validaParaEmitir;

  /// `true` si el servidor coincide con el cálculo local (tolerancia 1 centavo).
  bool coincideCon({
    required int subtotal,
    required int itbis,
    required int total,
  }) =>
      _near(subtotalCents, subtotal) &&
      _near(itbisCents, itbis) &&
      _near(totalCents, total);

  static bool _near(int? server, int local) =>
      server == null || (server - local).abs() <= 1;
}

/// Respuesta inmediata de `POST /facturas`.
class EmissionReceipt {
  const EmissionReceipt({
    required this.id,
    this.ncf,
    this.estadoDgii,
    this.mensaje,
  });

  factory EmissionReceipt.fromJson(Map<String, dynamic> json) {
    final data = _unwrap(json, const ['factura']);
    final id = data['id'];
    if (id is! String && id is! num) {
      // Sin id no se puede consultar el estado: el resultado es incierto.
      throw const ApiException(
        'La respuesta de emisión no incluye el identificador de la factura.',
      );
    }
    return EmissionReceipt(
      id: id.toString(),
      ncf: data['ncf']?.toString(),
      estadoDgii: data['estado_dgii']?.toString(),
      mensaje: (data['mensaje_dgii'] ?? json['mensaje'])?.toString(),
    );
  }

  final String id;
  final String? ncf;
  final String? estadoDgii;
  final String? mensaje;
}

/// Respuesta de `GET /facturas/{id}/estado`.
class InvoiceStatus {
  const InvoiceStatus({
    required this.esFinal,
    this.ncf,
    this.trackId,
    this.estadoDgii,
    this.mensaje,
  });

  factory InvoiceStatus.fromJson(Map<String, dynamic> json) {
    final data = _unwrap(json, const ['estado', 'factura']);
    return InvoiceStatus(
      esFinal: (data['es_final'] ?? json['es_final']) == true,
      ncf: data['ncf']?.toString(),
      trackId: data['track_id']?.toString(),
      estadoDgii: data['estado_dgii']?.toString(),
      mensaje: data['mensaje_dgii']?.toString(),
    );
  }

  final bool esFinal;
  final String? ncf;
  final String? trackId;
  final String? estadoDgii;
  final String? mensaje;
}
