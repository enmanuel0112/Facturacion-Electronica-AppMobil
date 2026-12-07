import 'package:dio/dio.dart';
import 'package:face_app/core/network/api_client.dart';
import 'package:face_app/features/auth/data/auth_controller.dart';
import 'package:face_app/features/auth/data/session_store.dart';
import 'package:face_app/features/invoices/presentation/factura_detail_page.dart';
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
  group('FacturaDetailPage Widget Tests', () {
    late Dio dio;
    late ApiClient api;
    late MemoryStore store;
    late AuthController auth;
    var failDetails = false;

    setUp(() async {
      failDetails = false;
      dio = Dio(BaseOptions(baseUrl: 'https://example.test/apix'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path == '/auth/login') {
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'ok': true,
                    'token': 't-1',
                    'expira': DateTime.now()
                        .add(const Duration(hours: 1))
                        .toIso8601String(),
                    'debe_cambiar_clave': false,
                  },
                ),
              );
            } else if (options.path == '/facturas/f_success') {
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'ok': true,
                    'factura': {
                      'id': 'f_success',
                      'tipo_ecf': '31',
                      'tipo_nombre': 'Factura de Crédito Fiscal',
                      'ncf': 'E310000000002',
                      'fecha_emision': '2026-12-03',
                      'subtotal': 1000.0,
                      'total_itbis': 180.0,
                      'total': 1180.0,
                      'estado_dgii': 'aceptado',
                      'receptor': {
                        'rnc': '131234567',
                        'razon_social': 'Cliente Test SRL',
                        'direccion': 'Av. Test #1',
                      },
                      'items': [],
                    },
                  },
                ),
              );
            } else if (options.path == '/facturas/f_items') {
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'ok': true,
                    'factura': {
                      'id': 'f_items',
                      'tipo_ecf': '31',
                      'ncf': 'E310000000003',
                      'fecha_emision': '2026-12-03',
                      'subtotal': 500.0,
                      'total_itbis': 90.0,
                      'total': 590.0,
                      'estado_dgii': 'enviado',
                      'items': [
                        {
                          'linea': 1,
                          'descripcion': 'Producto de prueba',
                          'cantidad': 1.0,
                          'precio_unitario': 500.0,
                          'descuento': 0.0,
                          'tasa_itbis': 18,
                          'itbis': 90.0,
                          'subtotal': 500.0,
                        },
                      ],
                    },
                  },
                ),
              );
            } else if (options.path == '/facturas/f_empty_items') {
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'ok': true,
                    'factura': {
                      'id': 'f_empty_items',
                      'tipo_ecf': '31',
                      'ncf': 'E310000000005',
                      'fecha_emision': '2026-12-03',
                      'subtotal': 0.0,
                      'total_itbis': 0.0,
                      'total': 0.0,
                      'estado_dgii': 'enviado',
                      'items': [],
                    },
                  },
                ),
              );
            } else if (options.path == '/facturas/f_error') {
              if (failDetails) {
                return handler.reject(
                  DioException(
                    requestOptions: options,
                    response: Response(
                      requestOptions: options,
                      statusCode: 500,
                      data: {'ok': false, 'error': 'Error interno de prueba'},
                    ),
                    type: DioExceptionType.badResponse,
                  ),
                );
              } else {
                handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'ok': true,
                      'factura': {
                        'id': 'f_error',
                        'tipo_ecf': '31',
                        'ncf': 'E310000000004',
                        'fecha_emision': '2026-12-03',
                        'subtotal': 100.0,
                        'total_itbis': 18.0,
                        'total': 118.0,
                        'estado_dgii': 'aceptado',
                        'items': [],
                      },
                    },
                  ),
                );
              }
            }
          },
        ),
      );

      api = ApiClient(baseUrl: 'https://example.test/apix', dio: dio);
      store = MemoryStore();
      auth = AuthController(api: api, store: store, enrollment: '20242485');
      await auth.login('test@test.com', 'pwd');
    });

    tearDown(() {
      auth.dispose();
      dio.close();
    });

    testWidgets('1. Aparece el indicador de carga al abrir la pantalla', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: FacturaDetailPage(auth: auth, facturaId: 'f_success'),
        ),
      );

      // Verify loading indicator is present on initial pump before futures resolve
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpAndSettle();
    });

    testWidgets(
      '2. Tras respuesta exitosa se muestra NCF, estado DGII, receptor y resumen',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: FacturaDetailPage(auth: auth, facturaId: 'f_success'),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('E310000000002'), findsOneWidget);
        expect(find.text('ACEPTADO'), findsOneWidget);
        expect(find.text('Cliente Test SRL'), findsOneWidget);
        expect(find.text('RD\$ 1000.00'), findsOneWidget);
        expect(find.text('RD\$ 1180.00'), findsOneWidget);
      },
    );

    testWidgets(
      '3. Se muestran las partidas con su descripción, cantidad, precio e ITBIS',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: FacturaDetailPage(auth: auth, facturaId: 'f_items'),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Producto de prueba'), findsOneWidget);
        expect(find.text('Cant: 1.0 × RD\$ 500.00'), findsOneWidget);
        expect(find.text('ITBIS (18%): RD\$ 90.00'), findsOneWidget);
      },
    );

    testWidgets(
      '4. Cuando items está vacío aparece el mensaje de sin partidas',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: FacturaDetailPage(auth: auth, facturaId: 'f_empty_items'),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Esta factura no registra partidas.'), findsOneWidget);
      },
    );

    testWidgets(
      '5 y 6. Aparece error y botón Reintentar, y al pulsar se reintenta',
      (tester) async {
        failDetails = true;

        await tester.pumpWidget(
          MaterialApp(
            home: FacturaDetailPage(auth: auth, facturaId: 'f_error'),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('No se pudo cargar la factura'), findsOneWidget);
        expect(find.text('Reintentar'), findsOneWidget);

        failDetails = false;

        await tester.tap(find.text('Reintentar'));
        await tester.pumpAndSettle();

        expect(find.text('E310000000004'), findsOneWidget);
      },
    );
  });
}
