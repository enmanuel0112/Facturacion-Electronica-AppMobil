import 'package:dio/dio.dart';
import 'package:face_app/core/network/api_client.dart';
import 'package:face_app/features/auth/data/auth_controller.dart';
import 'package:face_app/features/auth/data/session_store.dart';
import 'package:face_app/features/dashboard/data/dashboard_repository.dart';
import 'package:face_app/features/dashboard/domain/estadisticas.dart';
import 'package:face_app/features/dashboard/presentation/dashboard_page.dart';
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
  group(
    'SCRUM-28 & SCRUM-29: Estadisticas, DashboardRepository y DashboardPage',
    () {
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
              if (options.path == '/estadisticas') {
                if (failDetails) {
                  return handler.reject(
                    DioException(
                      requestOptions: options,
                      response: Response(
                        requestOptions: options,
                        statusCode: 500,
                        data: {'ok': false, 'error': 'Error de servidor'},
                      ),
                      type: DioExceptionType.badResponse,
                    ),
                  );
                }
                handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'ok': true,
                      'resumen': {
                        'facturas': 12,
                        'total': 25000.0,
                        'itbis': 4500.0,
                      },
                      'por_mes': [
                        {
                          'periodo': '2026-12',
                          'cantidad': 12,
                          'total': 25000.0,
                        },
                      ],
                    },
                  ),
                );
              } else {
                final data = options.path == '/auth/login'
                    ? {
                        'ok': true,
                        'token': 'token-test',
                        'expira': DateTime.now()
                            .add(const Duration(hours: 1))
                            .toIso8601String(),
                        'debe_cambiar_clave': false,
                      }
                    : {'ok': true};
                handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: data,
                  ),
                );
              }
            },
          ),
        );
        api = ApiClient(baseUrl: 'https://example.test/apix', dio: dio);
        store = MemoryStore();
        auth = AuthController(api: api, store: store, enrollment: '20242485');
        await auth.login('a@b.com', 'pwd');
      });

      tearDown(() {
        auth.dispose();
        dio.close();
      });

      test(
        'Estadisticas.fromJson parsea correctamente el resumen y series',
        () {
          final json = {
            'ok': true,
            'resumen': {'facturas': 10, 'total': 15000.0, 'itbis': 2700.0},
            'por_mes': [
              {'periodo': '2026-12', 'cantidad': 10, 'total': 15000.0},
            ],
          };

          final estadisticas = Estadisticas.fromJson(json);
          expect(estadisticas.resumen.facturas, 10);
          expect(estadisticas.resumen.total, 15000.0);
          expect(estadisticas.resumen.itbis, 2700.0);
          expect(estadisticas.porMes.length, 1);
          expect(estadisticas.porMes.first.periodo, '2026-12');
          expect(estadisticas.porMes.first.total, 15000.0);
        },
      );

      test(
        'DashboardRepository.obtenerEstadisticas procesa respuesta exitosa',
        () async {
          final repo = DashboardRepository(auth);
          final stats = await repo.obtenerEstadisticas();

          expect(stats.resumen.facturas, 12);
          expect(stats.resumen.total, 25000.0);
        },
      );

      testWidgets('DashboardPage muestra estadísticas y gráfica con éxito', (
        tester,
      ) async {
        await tester.pumpWidget(MaterialApp(home: DashboardPage(auth: auth)));

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('RD\$ 25000.00'), findsOneWidget);
        expect(find.text('12'), findsOneWidget);
        expect(find.text('RD\$ 4500.00'), findsOneWidget);
        expect(find.text('Evolución por período'), findsOneWidget);
        expect(find.text('2026-12'), findsOneWidget);
      });

      testWidgets('DashboardPage muestra estado de error y reintenta', (
        tester,
      ) async {
        failDetails = true;

        await tester.pumpWidget(MaterialApp(home: DashboardPage(auth: auth)));

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          find.text('No se pudieron cargar las estadísticas'),
          findsOneWidget,
        );
        expect(find.text('Reintentar'), findsOneWidget);

        failDetails = false;

        await tester.tap(find.text('Reintentar'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('RD\$ 25000.00'), findsOneWidget);
      });

      testWidgets(
        'DashboardChartWidget se adapta sin overflow con múltiples períodos',
        (tester) async {
          final seriesMultiples = List.generate(
            8,
            (i) => PuntoSerie(
              periodo: '2026-0${i + 1}',
              cantidad: (i + 1) * 2,
              total: (i + 1) * 1000.0,
            ),
          );

          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SizedBox(
                  width: 320,
                  child: DashboardChartWidget(series: seriesMultiples),
                ),
              ),
            ),
          );

          await tester.pump();

          expect(find.text('Evolución por período'), findsOneWidget);
          expect(find.text('Desliza →'), findsOneWidget);
          expect(find.text('2026-01'), findsOneWidget);
        },
      );
    },
  );
}
