import 'dart:async';

import 'package:face_app/core/network/api_exception.dart';
import 'package:face_app/features/clients/domain/cliente.dart';
import 'package:face_app/features/invoices/data/emission_controller.dart';
import 'package:face_app/features/invoices/data/emission_repository.dart';
import 'package:face_app/features/invoices/data/location_service.dart';
import 'package:face_app/features/invoices/domain/emission_item.dart';
import 'package:face_app/features/invoices/domain/emission_money.dart';
import 'package:face_app/features/invoices/domain/emission_request.dart';
import 'package:face_app/features/invoices/domain/emission_responses.dart';
import 'package:face_app/features/products/domain/producto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart' show Placemark;

class _FakeLocation implements LocationService {
  _FakeLocation(this.result);
  LocationResult result;

  @override
  Future<LocationResult> current() async => result;
  @override
  Future<void> openAppSettings() async {}
  @override
  Future<void> openLocationSettings() async {}
}

class _FakeGateway implements EmissionGateway {
  final emitUids = <String?>[];
  final emitCalls = <Completer<EmissionReceipt>>[];
  Object? emitError;
  Completer<EmissionReceipt>? pending;
  final statuses = <InvoiceStatus>[];
  var statusCalls = 0;

  @override
  Future<InvoiceCalculation> calcular(EmissionRequest request) async =>
      const InvoiceCalculation(
        subtotalCents: 10000,
        itbisCents: 1800,
        totalCents: 11800,
        validaParaEmitir: true,
      );

  @override
  Future<EmissionReceipt> emitir(EmissionRequest request) {
    emitUids.add(request.uid);
    final error = emitError;
    if (error != null) return Future.error(error);
    final completer = pending;
    if (completer != null) return completer.future;
    return Future.value(const EmissionReceipt(id: '77'));
  }

  @override
  Future<InvoiceStatus> estado(String invoiceId) async {
    final index = statusCalls < statuses.length
        ? statusCalls
        : statuses.length - 1;
    statusCalls++;
    return statuses[index];
  }
}

Producto _producto({String id = '1', double precio = 100, int itbis = 18}) =>
    Producto(id: id, nombre: 'Servicio $id', precio: precio, tasaItbis: itbis);

EmissionController _controller(
  _FakeGateway gateway, {
  LocationResult? location,
}) => EmissionController(
  gateway: gateway,
  location: _FakeLocation(location ?? const LocationFound(18.48, -69.93)),
  pollInterval: const Duration(milliseconds: 5),
  uidFactory: () => 'uid-fijo',
);

Future<EmissionController> _ready(_FakeGateway gateway) async {
  final c = _controller(gateway);
  c.setTipo(EcfType.consumo);
  c.addProducto(_producto());
  await c.obtenerUbicacion();
  await c.calcular();
  return c;
}

void main() {
  group('dinero', () {
    test('parseCents y parseMillis', () {
      expect(parseCents('1,250.5'), 125050);
      expect(parseCents('10'), 1000);
      expect(parseCents('1.234'), isNull);
      expect(parseCents('abc'), isNull);
      expect(parseMillis('2.5'), 2500);
      expect(parseMillis('0.0001'), isNull);
      expect(formatMillis(2500), '2.5');
      expect(formatMillis(3000), '3');
    });

    test('totales de partida con descuento e ITBIS', () {
      final item = EmissionItem.fromProducto(_producto(precio: 100))
          .copyWith(cantidadMillis: 2000, descuentoCents: 1000);
      expect(item.brutoCents, 20000);
      expect(item.baseCents, 19000);
      expect(item.itbisCents, 3420);
      expect(item.totalCents, 22420);
    });
  });

  group('validación', () {
    test('e-CF 31 exige cliente con RNC', () {
      final c = _controller(_FakeGateway())
        ..setTipo(EcfType.creditoFiscal)
        ..addProducto(_producto());
      expect(c.validar(), isNotEmpty);
      c.setCliente(const Cliente(id: '1', nombre: 'Sin RNC'));
      expect(c.validar().single, contains('RNC'));
      c.setCliente(const Cliente(id: '1', nombre: 'ACME', rnc: '131234567'));
      expect(c.validar(), isEmpty);
    });

    test('sin partidas no se puede emitir', () {
      final c = _controller(_FakeGateway())..setTipo(EcfType.consumo);
      expect(c.validar(), contains('Agrega al menos una partida.'));
    });

    test('la ubicación muestra el lugar y conserva las coordenadas', () async {
      final c = _controller(
        _FakeGateway(),
        location: const LocationFound(
          18.48,
          -69.93,
          lugar: 'Av. Winston Churchill, Piantini, Santo Domingo',
        ),
      );
      await c.obtenerUbicacion();
      expect(
        c.ubicacion?.lugar,
        'Av. Winston Churchill, Piantini, Santo Domingo',
      );
      expect(c.ubicacion?.latitud, 18.48);
    });

    test('describirLugar arma el texto sin vacíos ni repetidos', () {
      expect(
        describirLugar(
          Placemark(
            street: 'Calle El Conde 5',
            subLocality: 'Zona Colonial',
            locality: 'Santo Domingo',
            administrativeArea: 'Santo Domingo',
          ),
        ),
        'Calle El Conde 5, Zona Colonial, Santo Domingo',
      );
      expect(describirLugar(Placemark(street: ' ', locality: '')), isNull);
    });

    test('sin ubicación no se emite', () async {
      final gateway = _FakeGateway();
      final c = _controller(gateway, location: const LocationServiceDisabled())
        ..setTipo(EcfType.consumo)
        ..addProducto(_producto());
      await c.obtenerUbicacion();
      expect(c.ubicacion, isNull);
      expect(c.puedeEmitir, isFalse);
      await c.emitir();
      expect(gateway.emitUids, isEmpty);
    });
  });

  group('cálculo', () {
    test('no emite sin calcular o después de modificar la factura', () async {
      final gateway = _FakeGateway();
      final c = _controller(gateway)
        ..setTipo(EcfType.consumo)
        ..addProducto(_producto());
      await c.obtenerUbicacion();
      expect(c.puedeEmitir, isFalse);
      await c.emitir();
      expect(gateway.emitUids, isEmpty);
      await c.calcular();
      expect(c.puedeEmitir, isTrue);
      c.addProducto(_producto(id: '2'));
      expect(c.puedeEmitir, isFalse);
      c.dispose();
    });

    test('serializa los tipos e identificadores como texto', () {
      final request = EmissionRequest(
        tipo: EcfType.creditoFiscal,
        clienteId: '001',
        items: [EmissionItem.fromProducto(_producto(id: '002'))],
      ).toJson();
      expect(request['tipo_ecf'], '31');
      expect(request['cliente_id'], '001');
      expect((request['items'] as List).single['producto_id'], '002');
    });
    test('contrasta con el servidor', () async {
      final c = await _ready(_FakeGateway());
      await c.calcular();
      expect(c.calculo, isNotNull);
      expect(c.calculoCoincide, isTrue);
    });

    test('editar el borrador descarta el cálculo anterior', () async {
      final c = await _ready(_FakeGateway());
      await c.calcular();
      c.addProducto(_producto(id: '2'));
      expect(c.calculo, isNull);
    });
  });

  group('emisión', () {
    test('doble toque envía una sola vez', () async {
      final gateway = _FakeGateway()..pending = Completer();
      gateway.statuses.add(const InvoiceStatus(esFinal: true, ncf: 'E32'));
      final c = await _ready(gateway);
      final first = c.emitir();
      await c.emitir();
      expect(gateway.emitUids, ['uid-fijo']);
      gateway.pending!.complete(const EmissionReceipt(id: '77'));
      await first;
      c.dispose();
    });

    test('error 5xx conserva el uid y reintenta con el mismo', () async {
      final gateway = _FakeGateway()
        ..emitError = const ApiException('boom', statusCode: 503);
      gateway.statuses.add(const InvoiceStatus(esFinal: true));
      final c = await _ready(gateway);
      await c.emitir();
      expect(c.phase, EmissionPhase.uncertain);
      gateway.emitError = null;
      await c.emitir();
      expect(gateway.emitUids, ['uid-fijo', 'uid-fijo']);
      c.dispose();
    });

    test('rechazo 422 vuelve a edición y reinicia el uid', () async {
      final gateway = _FakeGateway()
        ..emitError = const ApiException('inválido', statusCode: 422);
      final c = await _ready(gateway);
      await c.emitir();
      expect(c.phase, EmissionPhase.editing);
      expect(c.uid, isNull);
      expect(c.errorMessage, 'inválido');
    });

    test('seguimiento termina cuando es_final', () async {
      final gateway = _FakeGateway()
        ..statuses.addAll(const [
          InvoiceStatus(esFinal: false, estadoDgii: 'enviado'),
          InvoiceStatus(esFinal: false, estadoDgii: 'enviado'),
          InvoiceStatus(esFinal: true, estadoDgii: 'aceptado', ncf: 'E320001'),
        ]);
      final c = await _ready(gateway);
      await c.emitir();
      for (var i = 0; i < 100 && c.phase != EmissionPhase.finished; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(c.phase, EmissionPhase.finished);
      expect(c.status?.ncf, 'E320001');
      expect(gateway.statusCalls, 3);
      c.dispose();
    });
  });

  test('InvoiceStatus y EmissionReceipt leen la respuesta', () {
    final status = InvoiceStatus.fromJson({
      'ncf': 'E310000000001',
      'estado_dgii': 'aceptado',
      'es_final': true,
    });
    expect(status.esFinal, isTrue);
    final receipt = EmissionReceipt.fromJson({'id': 5, 'ncf': 'E32'});
    expect(receipt.id, '5');
    expect(
      () => EmissionReceipt.fromJson({'ok': true}),
      throwsA(isA<ApiException>()),
    );
  });
}
