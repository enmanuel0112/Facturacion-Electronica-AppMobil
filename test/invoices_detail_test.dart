import 'package:dio/dio.dart';
import 'package:face_app/core/network/api_client.dart';
import 'package:face_app/core/network/api_exception.dart';
import 'package:face_app/features/auth/data/auth_controller.dart';
import 'package:face_app/features/auth/data/session_store.dart';
import 'package:face_app/features/invoices/data/invoices_repository.dart';
import 'package:face_app/features/invoices/domain/detalle_factura.dart';
import 'package:face_app/features/invoices/domain/factura.dart';
import 'package:face_app/features/invoices/domain/receptor_factura.dart';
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
  group('SCRUM-25 & SCRUM-26: Factura, Detalle, Receptor, PDF y Compartir', () {
    test(
      'DetalleFactura.fromJson convierte correctamente todos los campos',
      () {
        final json = {
          'linea': 2,
          'descripcion': 'Servicio avanzado',
          'cantidad': 3.0,
          'precio_unitario': 1500.0,
          'descuento': 100.0,
          'tasa_itbis': 18,
          'itbis': 810.0,
          'subtotal': 4400.0,
        };

        final detalle = DetalleFactura.fromJson(json);
        expect(detalle.linea, 2);
        expect(detalle.descripcion, 'Servicio avanzado');
        expect(detalle.cantidad, 3.0);
        expect(detalle.precioUnitario, 1500.0);
        expect(detalle.descuento, 100.0);
        expect(detalle.tasaItbis, 18);
        expect(detalle.itbis, 810.0);
        expect(detalle.subtotal, 4400.0);
      },
    );

    test('DetalleFactura.fromJson lanza FormatException si un campo numérico tiene tipo incorrecto', () {
      final json = {
        'linea': 'no-es-numero',
        'descripcion': 'Test',
        'cantidad': 1.0,
        'precio_unitario': 100.0,
        'descuento': 0.0,
        'tasa_itbis': 18,
        'itbis': 18.0,
        'subtotal': 100.0,
      };

      expect(() => DetalleFactura.fromJson(json), throwsFormatException);
    });

    test(
      'ReceptorFactura.fromJson convierte correctamente todos los campos',
      () {
        final json = {
          'rnc': '131234567',
          'razon_social': 'Compañia ABC SRL',
          'direccion': 'Av. Central #10',
        };

        final receptor = ReceptorFactura.fromJson(json);
        expect(receptor.rnc, '131234567');
        expect(receptor.razonSocial, 'Compañia ABC SRL');
        expect(receptor.direccion, 'Av. Central #10');
      },
    );

    test('ReceptorFactura.fromJson lanza FormatException si un campo de texto tiene tipo incorrecto', () {
      final json = {
        'rnc': 131234567, // int en vez de String
        'razon_social': 'Compañia ABC SRL',
        'direccion': 'Av. Central #10',
      };

      expect(() => ReceptorFactura.fromJson(json), throwsFormatException);
    });

    test(
      'Factura.fromJson con respuesta válida incluyendo items y receptor',
      () {
        final json = {
          'id': 'f1',
          'uid': 'u1',
          'tipo_ecf': '31',
          'tipo_nombre': 'Factura de Crédito Fiscal',
          'ncf': 'E310000000001',
          'fecha_emision': '2026-12-03',
          'subtotal': 1000.0,
          'total_itbis': 180.0,
          'total': 1180.0,
          'estado_dgii': 'aceptado_obs',
          'track_id': 'TRK-123',
          'mensaje_dgii': 'Aceptado con observaciones',
          'saldo': 1180.0,
          'receptor': {
            'rnc': '131234567',
            'razon_social': 'Empresa SRL',
            'direccion': 'Calle Principal',
          },
          'items': [
            {
              'linea': 1,
              'descripcion': 'Item 1',
              'cantidad': 2.0,
              'precio_unitario': 500.0,
              'descuento': 0.0,
              'tasa_itbis': 18,
              'itbis': 180.0,
              'subtotal': 1000.0,
            },
          ],
        };

        final factura = Factura.fromJson(json);
        expect(factura.id, 'f1');
        expect(factura.ncf, 'E310000000001');
        expect(factura.estadoDgii, 'aceptado_obs');
        expect(factura.receptor, isNotNull);
        expect(factura.receptor!.razonSocial, 'Empresa SRL');
        expect(factura.items.length, 1);
        expect(factura.items.first.descripcion, 'Item 1');
        expect(factura.items.first.itbis, 180.0);
      },
    );

    test('Factura.fromJson cuando items está vacío o ausente', () {
      final json = {
        'id': 'f2',
        'tipo_ecf': '32',
        'ncf': 'E320000000001',
        'fecha_emision': '2026-12-03',
        'subtotal': 500.0,
        'total_itbis': 0.0,
        'total': 500.0,
        'estado_dgii': 'enviado',
      };

      final factura = Factura.fromJson(json);
      expect(factura.items, isEmpty);
      expect(factura.receptor, isNull);
    });

    test('Factura.fromJson lanza excepción si items no es una lista', () {
      final json = {
        'id': 'f3',
        'tipo_ecf': '31',
        'ncf': 'E310000000002',
        'fecha_emision': '2026-12-03',
        'subtotal': 100.0,
        'total_itbis': 18.0,
        'total': 118.0,
        'estado_dgii': 'enviado',
        'items': 'no-es-lista',
      };

      expect(() => Factura.fromJson(json), throwsFormatException);
    });

    test(
      'Factura.fromJson lanza excepción si un elemento de items no es un mapa',
      () {
        final json = {
          'id': 'f4',
          'tipo_ecf': '31',
          'ncf': 'E310000000003',
          'fecha_emision': '2026-12-03',
          'subtotal': 100.0,
          'total_itbis': 18.0,
          'total': 118.0,
          'estado_dgii': 'enviado',
          'items': ['elemento-invalido-string'],
        };

        expect(() => Factura.fromJson(json), throwsFormatException);
      },
    );

    test('InvoicesRepository.obtenerDetalle procesa correctamente la respuesta con factura', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/apix'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path == '/facturas/det_1') {
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'ok': true,
                    'factura': {
                      'id': 'det_1',
                      'tipo_ecf': '31',
                      'ncf': 'E310000000010',
                      'fecha_emision': '2026-12-03',
                      'subtotal': 2000.0,
                      'total_itbis': 360.0,
                      'total': 2360.0,
                      'estado_dgii': 'aceptado',
                      'items': [],
                    },
                  },
                ),
              );
            } else if (options.path == '/auth/login') {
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
            }
          },
        ),
      );

      final api = ApiClient(baseUrl: 'https://example.test/apix', dio: dio);
      final store = MemoryStore();
      final auth = AuthController(
        api: api,
        store: store,
        enrollment: '20242485',
      );
      await auth.login('a@b.com', 'pwd');

      final repo = InvoicesRepository(auth);
      final factura = await repo.obtenerDetalle('det_1');

      expect(factura.id, 'det_1');
      expect(factura.estadoDgii, 'aceptado');
      expect(factura.subtotal, 2000.0);

      auth.dispose();
      dio.close();
    });

    test('InvoicesRepository.obtenerDetalle lanza ApiException si falta el objeto factura', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/apix'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path == '/facturas/det_2') {
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'ok': true,
                    // sin objeto factura
                  },
                ),
              );
            } else if (options.path == '/auth/login') {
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
            }
          },
        ),
      );

      final api = ApiClient(baseUrl: 'https://example.test/apix', dio: dio);
      final store = MemoryStore();
      final auth = AuthController(
        api: api,
        store: store,
        enrollment: '20242485',
      );
      await auth.login('a@b.com', 'pwd');

      final repo = InvoicesRepository(auth);
      await expectLater(
        repo.obtenerDetalle('det_2'),
        throwsA(isA<ApiException>()),
      );

      auth.dispose();
      dio.close();
    });

    test('InvoicesRepository.obtenerDetalle convierte detalle malformado en ApiException', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/apix'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path == '/facturas/det_malformada') {
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'ok': true,
                    'factura': {
                      'id': 'det_malformada',
                      'tipo_ecf': '31',
                      'ncf': 'E310000000011',
                      'fecha_emision': '2026-12-03',
                      'subtotal': 'no-es-numero', // malformado
                      'total_itbis': 0.0,
                      'total': 0.0,
                      'estado_dgii': 'enviado',
                    },
                  },
                ),
              );
            } else if (options.path == '/auth/login') {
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
            }
          },
        ),
      );

      final api = ApiClient(baseUrl: 'https://example.test/apix', dio: dio);
      final store = MemoryStore();
      final auth = AuthController(
        api: api,
        store: store,
        enrollment: '20242485',
      );
      await auth.login('a@b.com', 'pwd');

      final repo = InvoicesRepository(auth);
      await expectLater(
        repo.obtenerDetalle('det_malformada'),
        throwsA(isA<ApiException>()),
      );

      auth.dispose();
      dio.close();
    });

    test('InvoicesRepository.obtenerDetalle maneja respuesta HTTP de error (404/500)', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/apix'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path == '/facturas/no_existe') {
              return handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response(
                    requestOptions: options,
                    statusCode: 404,
                    data: {'ok': false, 'error': 'Factura no encontrada'},
                  ),
                  type: DioExceptionType.badResponse,
                ),
              );
            } else if (options.path == '/auth/login') {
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
            }
          },
        ),
      );

      final api = ApiClient(baseUrl: 'https://example.test/apix', dio: dio);
      final store = MemoryStore();
      final auth = AuthController(
        api: api,
        store: store,
        enrollment: '20242485',
      );
      await auth.login('a@b.com', 'pwd');

      final repo = InvoicesRepository(auth);
      await expectLater(
        repo.obtenerDetalle('no_existe'),
        throwsA(isA<ApiException>()),
      );

      auth.dispose();
      dio.close();
    });

    test('InvoicesRepository.compartir procesa correctamente la respuesta de éxito', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/apix'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path == '/facturas/f1/compartir') {
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {'ok': true},
                ),
              );
            } else if (options.path == '/auth/login') {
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
            }
          },
        ),
      );

      final api = ApiClient(baseUrl: 'https://example.test/apix', dio: dio);
      final store = MemoryStore();
      final auth = AuthController(
        api: api,
        store: store,
        enrollment: '20242485',
      );
      await auth.login('a@b.com', 'pwd');

      final repo = InvoicesRepository(auth);
      await expectLater(repo.compartir('f1'), completes);

      auth.dispose();
      dio.close();
    });

    test(
      'InvoicesRepository.descargarYGuardarPdf rechaza bytes que no son PDF',
      () async {
        final dio = Dio(BaseOptions(baseUrl: 'https://example.test/apix'));
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              if (options.path == '/facturas/f1/pdf') {
                handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: [1, 2, 3, 4], // No son %PDF ([37, 80, 68, 70])
                  ),
                );
              } else if (options.path == '/auth/login') {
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
              }
            },
          ),
        );

        final api = ApiClient(baseUrl: 'https://example.test/apix', dio: dio);
        final store = MemoryStore();
        final auth = AuthController(
          api: api,
          store: store,
          enrollment: '20242485',
        );
        await auth.login('a@b.com', 'pwd');

        final repo = InvoicesRepository(auth);
        await expectLater(
          repo.descargarYGuardarPdf('f1'),
          throwsA(isA<ApiException>()),
        );

        auth.dispose();
        dio.close();
      },
    );
  });
}
