import 'package:dio/dio.dart';
import 'package:face_app/app/home_page.dart';
import 'package:face_app/app/theme.dart';
import 'package:face_app/core/network/api_client.dart';
import 'package:face_app/features/auth/data/auth_controller.dart';
import 'package:face_app/features/clients/presentation/clients_page.dart';
import 'package:face_app/features/community/presentation/community_home_page.dart';
import 'package:face_app/features/invoices/presentation/emission_page.dart';
import 'package:face_app/features/invoices/presentation/invoices_page.dart';
import 'package:face_app/features/products/presentation/products_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'auth_test.dart' show MemoryStore;

void main() {
  testWidgets('inicio conserva el diseño y abre todos los módulos integrados', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final data = switch (options.path) {
            '/auth/login' => {
              'ok': true,
              'token': 'token-test',
              'expira': DateTime.now()
                  .add(const Duration(hours: 1))
                  .toIso8601String(),
              'debe_cambiar_clave': false,
            },
            '/clientes' => {
              'ok': true,
              'clientes': [],
              'total': 0,
              'pagina': 1,
            },
            '/productos' => {
              'ok': true,
              'productos': [],
              'total': 0,
              'pagina': 1,
            },
            '/facturas' => {
              'ok': true,
              'facturas': [],
              'total': 0,
              'pagina': 1,
            },
            _ => {'ok': true},
          };
          handler.resolve(
            Response(requestOptions: options, statusCode: 200, data: data),
          );
        },
      ),
    );
    final auth = AuthController(
      api: ApiClient(baseUrl: 'https://example.test', dio: dio),
      store: MemoryStore(),
      enrollment: '123',
    );
    await tester.runAsync(() => auth.login('test@example.test', 'clave'));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: HomePage(auth: auth),
      ),
    );
    expect(find.text('Resumen de facturación'), findsOneWidget);

    for (final entry in [
      ('Clientes', ClientsPage),
      ('Productos', ProductsPage),
      ('Mis facturas', InvoicesPage),
    ]) {
      final destination = find.text(entry.$1).first;
      await tester.ensureVisible(destination);
      await tester.tap(destination);
      await tester.pumpAndSettle();
      expect(find.byType(entry.$2), findsOneWidget, reason: entry.$1);
      if (entry.$1 == 'Clientes') {
        await tester.tap(find.text('Facturas'));
        await tester.pumpAndSettle();
        expect(find.byType(InvoicesPage), findsOneWidget);
        await tester.tap(find.text('Más'));
        await tester.pumpAndSettle();
        expect(find.byType(CommunityHomePage), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Inicio'));
        await tester.pumpAndSettle();
        expect(find.byType(HomePage), findsOneWidget);
        await tester.tap(find.text('Clientes').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Facturas'));
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Más'));
        await tester.pumpAndSettle();
        expect(find.byType(CommunityHomePage), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Más'));
    await tester.pumpAndSettle();
    expect(find.byType(CommunityHomePage), findsOneWidget);
    expect(find.text('Noticias'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Emitir factura'));
    await tester.pumpAndSettle();
    expect(find.byType(EmissionPage), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    auth.dispose();
    dio.close();
  });
}
