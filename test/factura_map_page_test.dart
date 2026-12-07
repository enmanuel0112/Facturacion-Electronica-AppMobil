import 'package:dio/dio.dart';
import 'package:face_app/core/network/api_client.dart';
import 'package:face_app/features/auth/data/auth_controller.dart';
import 'package:face_app/features/auth/data/session_store.dart';
import 'package:face_app/features/invoices/domain/factura.dart';
import 'package:face_app/features/invoices/presentation/factura_map_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryStore implements SessionStore {
  Map<String, dynamic>? value;
  @override
  Future<void> clear() async {
    value = null;
  }

  @override
  Future<Map<String, dynamic>?> read() async =>
      value == null ? null : Map.of(value!);
  @override
  Future<void> write(Map<String, dynamic> value) async {
    this.value = Map.of(value);
  }
}

void main() {
  group('SCRUM-27: UbicacionFactura y FacturaMapPage', () {
    test(
      'UbicacionFactura.fromJson parsea correctamente coordenadas válidas',
      () {
        final json = {'latitud': 18.4861, 'longitud': -69.9312};
        final ubicacion = UbicacionFactura.fromJson(json);
        expect(ubicacion, isNotNull);
        expect(ubicacion!.latitud, 18.4861);
        expect(ubicacion.longitud, -69.9312);
      },
    );

    test(
      'UbicacionFactura.fromJson rechaza coordenadas fuera de rango o nulas',
      () {
        expect(
          UbicacionFactura.fromJson({'latitud': 91.0, 'longitud': 0.0}),
          isNull,
        );
        expect(
          UbicacionFactura.fromJson({'latitud': 0.0, 'longitud': 181.0}),
          isNull,
        );
        expect(UbicacionFactura.fromJson(null), isNull);
        expect(UbicacionFactura.fromJson({'latitud': 'invalido'}), isNull);
      },
    );

    testWidgets(
      'FacturaMapPage muestra estado vacío cuando no hay ubicaciones',
      (tester) async {
        final dio = Dio(BaseOptions(baseUrl: 'https://example.test/apix'));
        final api = ApiClient(baseUrl: 'https://example.test/apix', dio: dio);
        final store = MemoryStore();
        final auth = AuthController(
          api: api,
          store: store,
          enrollment: '20242485',
        );

        final facturaSinUbicacion = Factura(
          id: 'f1',
          uid: 'u1',
          tipoEcf: '31',
          tipoNombre: 'Factura',
          ncf: 'E310000000001',
          fechaEmision: '2026-12-03',
          subtotal: 100.0,
          totalItbis: 18.0,
          total: 118.0,
          estadoDgii: 'aceptado',
          ubicacion: null,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: FacturaMapPage(auth: auth, facturas: [facturaSinUbicacion]),
          ),
        );

        expect(find.text('Sin ubicaciones disponibles'), findsOneWidget);
        expect(
          find.text('Solo se muestran las facturas de la página actual.'),
          findsOneWidget,
        );
        expect(
          find.text('0 de 1 con ubicación (1 sin coordenadas)'),
          findsOneWidget,
        );

        auth.dispose();
        dio.close();
      },
    );
  });
}
