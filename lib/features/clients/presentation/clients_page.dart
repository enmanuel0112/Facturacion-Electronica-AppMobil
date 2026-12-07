import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/catalog_feedback.dart';
import '../../../core/widgets/pagination_bar.dart';
import '../../auth/data/auth_controller.dart';
import '../../community/presentation/community_home_page.dart';
import '../../invoices/presentation/invoices_page.dart';
import '../../products/presentation/products_page.dart';
import '../data/clients_controller.dart';
import '../data/clients_repository.dart';
import '../domain/cliente.dart';
import 'cliente_form_page.dart';

class ClientsPage extends StatefulWidget {
  const ClientsPage({required this.auth, super.key});

  final AuthController auth;

  @override
  State<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends State<ClientsPage> {
  late final ClientsController _controller;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = ClientsController(ClientsRepository(widget.auth));
    _controller.cargar();
  }

  @override
  void dispose() {
    _search.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _abrirFormulario([Cliente? cliente]) async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            ClienteFormPage(controller: _controller, cliente: cliente),
      ),
    );

    if (guardado == true && mounted) {
      await _controller.refrescar();
      if (mounted) {
        _mensaje(cliente == null ? 'Cliente creado.' : 'Cliente actualizado.');
      }
    }
  }

  Future<void> _eliminar(Cliente cliente) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar cliente'),
        content: Text(
          '¿Seguro que deseas eliminar a ${cliente.nombre}? '
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      await _controller.eliminar(cliente.id);
      if (mounted) _mensaje('Cliente eliminado.');
    } on ApiException catch (e) {
      if (mounted) _mensaje(e.message, error: true);
    } catch (_) {
      if (mounted) _mensaje('No fue posible eliminar el cliente.', error: true);
    }
  }

  void _mensaje(String texto, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(texto),
          backgroundColor: error ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.groups_rounded,
                        color: colors.onPrimary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Clientes',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colors.primary,
                                ),
                          ),
                          Text(
                            '${_controller.total} ${_controller.total == 1 ? 'registrado' : 'registrados'}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => _abrirFormulario(),
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.secondary,
                        foregroundColor: colors.onSecondary,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      icon: const Icon(Icons.person_add_alt_1, size: 19),
                      label: const Text('Nuevo'),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _search,
                  onChanged: _controller.buscar,
                  decoration: const InputDecoration(
                    hintText: 'Buscar por nombre, RNC o correo...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Chip(
                    label: const Text('Todos'),
                    labelStyle: TextStyle(
                      color: colors.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                    backgroundColor: colors.primary,
                    side: BorderSide.none,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
              if (_controller.cargando && _controller.items.isNotEmpty)
                const LinearProgressIndicator(minHeight: 2),
              Expanded(child: _contenido()),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 2,
        onDestinationSelected: _navegar,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            label: 'Facturas',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Clientes',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            label: 'Productos',
          ),
          NavigationDestination(icon: Icon(Icons.menu), label: 'Más'),
        ],
      ),
    );
  }

  Widget _contenido() {
    final c = _controller;

    if (c.cargando && c.items.isEmpty) {
      return const CatalogFeedback(
        icon: Icons.people_outline,
        title: 'Cargando clientes...',
        isLoading: true,
      );
    }

    if (c.error != null) {
      return CatalogFeedback(
        icon: Icons.cloud_off_outlined,
        iconColor: Theme.of(context).colorScheme.error,
        title: 'No se pudieron cargar los clientes',
        message: c.error,
        actionLabel: 'Reintentar',
        onAction: c.refrescar,
      );
    }

    if (c.items.isEmpty) {
      final buscando = c.query.isNotEmpty;

      return CatalogFeedback(
        icon: Icons.people_outline,
        title: buscando ? 'Sin resultados' : 'Aún no hay clientes',
        message: buscando
            ? 'Prueba con otra búsqueda.'
            : 'Crea el primer cliente para empezar a facturar.',
        actionLabel: buscando ? 'Limpiar búsqueda' : 'Crear cliente',
        onAction: buscando
            ? () {
                _search.clear();
                c.buscar('');
              }
            : () => _abrirFormulario(),
      );
    }

    return RefreshIndicator(
      onRefresh: c.refrescar,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        itemCount: c.items.length + (c.totalPaginas > 1 ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          if (index == c.items.length) {
            return PaginationBar(
              page: c.pagina,
              totalPages: c.totalPaginas,
              onPrevious: c.hayAnterior
                  ? () => c.cargar(pagina: c.pagina - 1)
                  : null,
              onNext: c.haySiguiente
                  ? () => c.cargar(pagina: c.pagina + 1)
                  : null,
            );
          }

          final cliente = c.items[index];

          return _ClienteCard(
            cliente: cliente,
            onEdit: () => _abrirFormulario(cliente),
            onDelete: () => _eliminar(cliente),
          );
        },
      ),
    );
  }

  void _navegar(int index) {
    if (index == 2) return;

    if (index == 0) {
      Navigator.of(context).pop();
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => switch (index) {
          1 => InvoicesPage(auth: widget.auth),
          3 => ProductsPage(auth: widget.auth),
          _ => CommunityHomePage(auth: widget.auth),
        },
      ),
    );
  }
}

class _ClienteCard extends StatelessWidget {
  const _ClienteCard({
    required this.cliente,
    required this.onEdit,
    required this.onDelete,
  });

  final Cliente cliente;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final detalle = [
      cliente.telefono,
      cliente.direccion,
    ].where((value) => value.isNotEmpty).join(' · ');

    return AppCard(
      onTap: onEdit,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cliente.nombre,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  cliente.rnc == null ? 'Sin RNC' : 'RNC ${cliente.rnc}',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: Theme.of(context).colorScheme.primary),
                ),
                if (detalle.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    detalle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Acciones',
            icon: const Icon(Icons.chevron_right),
            onSelected: (value) {
              if (value == 'editar') onEdit();
              if (value == 'eliminar') onDelete();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'editar', child: Text('Editar')),
              PopupMenuItem(value: 'eliminar', child: Text('Eliminar')),
            ],
          ),
        ],
      ),
    );
  }
}
