class ResumenEstadisticas {
  const ResumenEstadisticas({
    required this.facturas,
    required this.total,
    required this.itbis,
  });

  final int facturas;
  final double total;
  final double itbis;

  factory ResumenEstadisticas.fromJson(Map<String, dynamic> json) =>
      ResumenEstadisticas(
        facturas: (json['facturas'] as num?)?.toInt() ?? 0,
        total: (json['total'] as num?)?.toDouble() ?? 0.0,
        itbis: (json['itbis'] as num?)?.toDouble() ?? 0.0,
      );
}

class PuntoSerie {
  const PuntoSerie({
    required this.periodo,
    required this.cantidad,
    required this.total,
  });

  final String periodo;
  final int cantidad;
  final double total;

  factory PuntoSerie.fromJson(Map<String, dynamic> json) => PuntoSerie(
    periodo: json['periodo']?.toString() ?? '',
    cantidad: (json['cantidad'] as num?)?.toInt() ?? 0,
    total: (json['total'] as num?)?.toDouble() ?? 0.0,
  );
}

class Estadisticas {
  const Estadisticas({
    required this.resumen,
    this.porDia = const [],
    this.porMes = const [],
  });

  final ResumenEstadisticas resumen;
  final List<PuntoSerie> porDia;
  final List<PuntoSerie> porMes;

  factory Estadisticas.fromJson(Map<String, dynamic> json) {
    final resumenJson = json['resumen'];
    final porDiaJson =
        json['por_dia'] as List<dynamic>? ??
        json['porDia'] as List<dynamic>? ??
        const [];
    final porMesJson =
        json['por_mes'] as List<dynamic>? ??
        json['porMes'] as List<dynamic>? ??
        const [];

    return Estadisticas(
      resumen: resumenJson is Map<String, dynamic>
          ? ResumenEstadisticas.fromJson(resumenJson)
          : const ResumenEstadisticas(facturas: 0, total: 0.0, itbis: 0.0),
      porDia: porDiaJson
          .whereType<Map<String, dynamic>>()
          .map(PuntoSerie.fromJson)
          .toList(growable: false),
      porMes: porMesJson
          .whereType<Map<String, dynamic>>()
          .map(PuntoSerie.fromJson)
          .toList(growable: false),
    );
  }
}
