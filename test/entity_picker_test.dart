import 'package:face_app/core/models/pagina_catalogo.dart';
import 'package:face_app/features/invoices/presentation/entity_picker_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('"Nuevo" crea y recarga la lista para elegir lo creado', (
    tester,
  ) async {
    final nombres = <String>['Ana'];
    var cargas = 0;
    Future<PaginaCatalogo<String>> fetch({
      required String query,
      required int pagina,
      required int porPagina,
    }) async {
      cargas++;
      return PaginaCatalogo(
        items: List.of(nombres),
        total: nombres.length,
        pagina: pagina,
        porPagina: porPagina,
      );
    }

    String? elegido;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              elegido = await Navigator.of(context).push<String>(
                MaterialPageRoute(
                  builder: (_) => EntityPickerPage<String>(
                    title: 'Clientes',
                    fetch: fetch,
                    titleOf: (s) => s,
                    subtitleOf: (_) => '',
                    createLabel: 'Nuevo cliente',
                    onCreate: (_) async {
                      nombres.add('Beto');
                      return true;
                    },
                  ),
                ),
              );
            },
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Beto'), findsNothing);

    await tester.tap(find.text('Nuevo cliente'));
    await tester.pumpAndSettle();
    expect(cargas, 2);
    expect(find.text('Beto'), findsOneWidget);

    await tester.tap(find.text('Beto'));
    await tester.pumpAndSettle();
    expect(elegido, 'Beto');
  });

  testWidgets('sin onCreate no hay botón de alta', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: EntityPickerPage<String>(
          title: 'Productos',
          fetch:
              ({required query, required pagina, required porPagina}) async =>
                  PaginaCatalogo(
                    items: const [],
                    total: 0,
                    pagina: pagina,
                    porPagina: porPagina,
                  ),
          titleOf: (s) => s,
          subtitleOf: (_) => '',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FloatingActionButton), findsNothing);
  });
}
