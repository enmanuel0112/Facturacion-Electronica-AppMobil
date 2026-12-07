import 'detalle_factura.dart';
import 'receptor_factura.dart';

class UbicacionFactura {
  const UbicacionFactura({required this.latitud, required this.longitud});

  final double latitud;
  final double longitud;

  static UbicacionFactura? fromJson(dynamic json) {
    if (json is! Map<String, dynamic>) return null;
    final rawLat = json['latitud'];
    final rawLng = json['longitud'];
    if (rawLat is! num || rawLng is! num) return null;
    final lat = rawLat.toDouble();
    final lng = rawLng.toDouble();
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    return UbicacionFactura(latitud: lat, longitud: lng);
  }
}

class Factura {
  const Factura({
    required this.id,
    required this.uid,
    required this.tipoEcf,
    required this.tipoNombre,
    required this.ncf,
    required this.fechaEmision,
    required this.subtotal,
    required this.totalItbis,
    required this.total,
    required this.estadoDgii,
    this.receptor,
    this.trackId,
    this.mensajeDgii,
    this.qrUrl,
    this.saldo,
    this.ubicacion,
    this.items = const [],
  });

  final String id;
  final String uid;
  final String tipoEcf;
  final String tipoNombre;
  final String ncf;
  final String fechaEmision;
  final double subtotal;
  final double totalItbis;
  final double total;
  final String estadoDgii;
  final ReceptorFactura? receptor;
  final String? trackId;
  final String? mensajeDgii;
  final String? qrUrl;
  final double? saldo;
  final UbicacionFactura? ubicacion;
  final List<DetalleFactura> items;

  factory Factura.fromJson(Map<String, dynamic> json) {
    if (json['id'] != null && json['id'] is! String) {
      throw const FormatException('El campo id debe ser una cadena de texto.');
    }
    if (json['uid'] != null && json['uid'] is! String) {
      throw const FormatException('El campo uid debe ser una cadena de texto.');
    }
    if (json['tipo_ecf'] != null && json['tipo_ecf'] is! String) {
      throw const FormatException(
        'El campo tipo_ecf debe ser una cadena de texto.',
      );
    }
    if (json['ncf'] != null && json['ncf'] is! String) {
      throw const FormatException('El campo ncf debe ser una cadena de texto.');
    }
    if (json['fecha_emision'] != null && json['fecha_emision'] is! String) {
      throw const FormatException(
        'El campo fecha_emision debe ser una cadena de texto.',
      );
    }
    if (json['estado_dgii'] != null && json['estado_dgii'] is! String) {
      throw const FormatException(
        'El campo estado_dgii debe ser una cadena de texto.',
      );
    }
    if (json['subtotal'] != null && json['subtotal'] is! num) {
      throw const FormatException('El campo subtotal debe ser numérico.');
    }
    if (json['total_itbis'] != null && json['total_itbis'] is! num) {
      throw const FormatException('El campo total_itbis debe ser numérico.');
    }
    if (json['total'] != null && json['total'] is! num) {
      throw const FormatException('El campo total debe ser numérico.');
    }
    if (json['saldo'] != null && json['saldo'] is! num) {
      throw const FormatException('El campo saldo debe ser numérico.');
    }

    final rawItems = json['items'];
    List<DetalleFactura> parsedItems = const [];
    if (rawItems != null) {
      if (rawItems is! List<dynamic>) {
        throw const FormatException('El campo items no es una lista válida.');
      }
      parsedItems = rawItems
          .map((item) {
            if (item is! Map<String, dynamic>) {
              throw const FormatException(
                'Un elemento de items no tiene un formato válido.',
              );
            }
            return DetalleFactura.fromJson(item);
          })
          .toList(growable: false);
    }

    ReceptorFactura? parsedReceptor;
    final rawReceptor = json['receptor'];
    if (rawReceptor != null) {
      if (rawReceptor is! Map<String, dynamic>) {
        throw const FormatException(
          'El campo receptor no tiene un formato válido.',
        );
      }
      parsedReceptor = ReceptorFactura.fromJson(rawReceptor);
    }

    return Factura(
      id: json['id']?.toString() ?? '',
      uid: json['uid']?.toString() ?? '',
      tipoEcf: json['tipo_ecf']?.toString() ?? '',
      tipoNombre: json['tipo_nombre']?.toString() ?? '',
      ncf: json['ncf']?.toString() ?? '',
      fechaEmision: json['fecha_emision']?.toString() ?? '',
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      totalItbis: (json['total_itbis'] as num?)?.toDouble() ?? 0.0,
      total: (json['total'] as num?)?.toDouble() ?? 0.0,
      estadoDgii: json['estado_dgii']?.toString() ?? 'enviado',
      receptor: parsedReceptor,
      trackId: json['track_id']?.toString(),
      mensajeDgii: json['mensaje_dgii']?.toString(),
      qrUrl: json['qr_url']?.toString(),
      saldo: (json['saldo'] as num?)?.toDouble(),
      ubicacion: UbicacionFactura.fromJson(json['ubicacion']),
      items: parsedItems,
    );
  }
}
