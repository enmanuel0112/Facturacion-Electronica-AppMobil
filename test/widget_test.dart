import 'package:dio/dio.dart';
import 'package:face_app/app/face_app.dart';
import 'package:face_app/core/network/api_client.dart';
import 'package:face_app/features/auth/data/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'auth_test.dart' show MemoryStore;

void main() {
  testWidgets('el acceso muestra registro y recuperación', (tester) async {
    final dio = Dio();
    final auth = AuthController(
      api: ApiClient(baseUrl: 'https://example.test', dio: dio),
      store: MemoryStore(),
      enrollment: '123',
    );
    await tester.pumpWidget(FaceApp(controller: auth));
    await tester.pumpAndSettle();
    expect(find.text('Iniciar sesión'), findsWidgets);
    expect(find.text('Crear cuenta'), findsOneWidget);
    await tester.tap(find.text('Iniciar sesión').last);
    await tester.pumpAndSettle();
    expect(find.text('Este campo es obligatorio.'), findsNWidgets(2));
    final passwordField = find.byType(EditableText).last;
    expect(tester.widget<EditableText>(passwordField).obscureText, isTrue);
    await tester.tap(find.byTooltip('Mostrar clave'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(passwordField).obscureText, isFalse);
    await tester.tap(find.text('Olvidé mi clave'));
    await tester.pumpAndSettle();
    expect(find.text('Recuperar clave'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Crear cuenta'));
    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(4));
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Crear cuenta'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Crear cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('Este campo es obligatorio.'), findsNWidgets(3));
    expect(find.text('Debe tener al menos 6 caracteres.'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Volver a iniciar sesión'));
    await tester.tap(find.byTooltip('Volver a iniciar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Olvidé mi clave'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    auth.dispose();
    dio.close();
  });
}
