import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/models/pagina_catalogo.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/catalog_feedback.dart';

/// Selector genérico con búsqueda para elegir un cliente o un producto.
///
/// Devuelve el elemento elegido con `Navigator.pop`. Reutiliza los
/// repositorios de otros módulos solo para leer, sin modificarlos.
class EntityPickerPage<T> extends StatefulWidget {
  const EntityPickerPage({
    required this.title,
    required this.fetch,
    required this.titleOf,
    required this.subtitleOf,
    this.enabledOf,
    this.onCreate,
    this.createLabel = 'Nuevo',
    super.key,
  });

  /// Abre el formulario de alta; devuelve `true` si se guardó algo.
  final Future<bool?> Function(BuildContext context)? onCreate;
  final String createLabel;

  final String title;
  final CatalogFetcher<T> fetch;
  final String Function(T item) titleOf;
  final String Function(T item) subtitleOf;
  final bool Function(T item)? enabledOf;

  @override
  State<EntityPickerPage<T>> createState() => _EntityPickerPageState<T>();
}

class _EntityPickerPageState<T> extends State<EntityPickerPage<T>> {
  final _search = TextEditingController();
  Timer? _debounce;
  late Future<PaginaCatalogo<T>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<PaginaCatalogo<T>> _load() =>
      widget.fetch(query: _search.text, pagina: 1, porPagina: 30);

  // Cuerpo con llaves: setState no acepta un callback que devuelva Future.
  void _reload() => setState(() {
    _future = _load();
  });

  void _onChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) _reload();
    });
  }

  Future<void> _create() async {
    final created = await widget.onCreate!(context);
    if (created != true || !mounted) return;
    _reload();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Guardado. Tócalo en la lista para elegirlo.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    floatingActionButton: widget.onCreate == null
        ? null
        : FloatingActionButton.extended(
            onPressed: _create,
            icon: const Icon(Icons.add),
            label: Text(widget.createLabel),
          ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _search,
            onChanged: _onChanged,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Buscar por nombre',
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<PaginaCatalogo<T>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const CatalogFeedback(
                  icon: Icons.hourglass_empty,
                  title: 'Cargando…',
                  isLoading: true,
                );
              }
              if (snapshot.hasError) {
                final error = snapshot.error;
                return CatalogFeedback(
                  icon: Icons.error_outline,
                  title: 'No se pudo cargar la lista',
                  message: error is ApiException
                      ? error.message
                      : 'Ocurrió un error inesperado.',
                  onAction: _reload,
                );
              }
              final items = snapshot.requireData.items;
              if (items.isEmpty) {
                return const CatalogFeedback(
                  icon: Icons.search_off,
                  title: 'Sin resultados',
                  message: 'Prueba con otro nombre.',
                );
              }
              return ListView.separated(
                // 88 abajo para que el botón flotante no tape el último.
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final enabled = widget.enabledOf?.call(item) ?? true;
                  return Opacity(
                    opacity: enabled ? 1 : 0.5,
                    child: AppCard(
                      onTap: enabled
                          ? () => Navigator.of(context).pop(item)
                          : null,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.titleOf(item),
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(widget.subtitleOf(item)),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}
