import 'package:flutter/material.dart';

import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_status_badge.dart';
import '../../../core/widgets/catalog_feedback.dart';
import '../../../core/widgets/pagination_bar.dart';
import '../../auth/data/auth_controller.dart';
import '../../clients/presentation/clients_page.dart';
import '../../community/presentation/community_home_page.dart';
import '../../products/presentation/products_page.dart';
import '../data/invoices_controller.dart';
import '../data/invoices_repository.dart';
import '../domain/factura.dart';
import '../domain/invoice_summary.dart';
import 'factura_detail_page.dart';
import 'factura_map_page.dart';
import 'invoice_attachments_page.dart';

class InvoicesPage extends StatefulWidget {
  const InvoicesPage({required this.auth, super.key});

  final AuthController auth;

  @override
  State<InvoicesPage> createState() => _InvoicesPageState();
}

class _InvoicesPageState extends State<InvoicesPage> {
  late final InvoicesController _controller;

  @override
  void initState() {
    super.initState();
    _controller = InvoicesController(InvoicesRepository(widget.auth));
    _controller.cargar();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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
                    const BackButton(),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.description_outlined,
                        color: colors.onPrimary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Mis facturas',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colors.primary,
                                ),
                          ),
                          Text(
                            '${_controller.total} ${_controller.total == 1 ? 'comprobante' : 'comprobantes'}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Mapa de ubicaciones',
                      icon: const Icon(Icons.map_outlined),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => FacturaMapPage(
                              auth: widget.auth,
                              facturas: _controller.items,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: colors.outlineVariant),
              if (_controller.cargando && _controller.items.isNotEmpty)
                const LinearProgressIndicator(minHeight: 2),
              Expanded(child: _contenido()),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 1,
        onDestinationSelected: _navegar,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            selectedIcon: Icon(Icons.description),
            label: 'Facturas',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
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
        icon: Icons.description_outlined,
        title: 'Cargando facturas...',
        isLoading: true,
      );
    }

    if (c.error != null) {
      return CatalogFeedback(
        icon: Icons.cloud_off_outlined,
        iconColor: Theme.of(context).colorScheme.error,
        title: 'No se pudieron cargar las facturas',
        message: c.error,
        actionLabel: 'Reintentar',
        onAction: c.refrescar,
      );
    }

    if (c.items.isEmpty) {
      return const CatalogFeedback(
        icon: Icons.description_outlined,
        title: 'Aún no hay facturas',
        message: 'Emite tu primer comprobante e-CF para empezar.',
      );
    }

    return RefreshIndicator(
      onRefresh: c.refrescar,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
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

          final factura = c.items[index];

          return _FacturaCard(factura: factura, auth: widget.auth);
        },
      ),
    );
  }

  void _navegar(int index) {
    if (index == 1) return;

    if (index == 0) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => switch (index) {
          2 => ClientsPage(auth: widget.auth),
          3 => ProductsPage(auth: widget.auth),
          _ => CommunityHomePage(auth: widget.auth),
        },
      ),
    );
  }
}

class _FacturaCard extends StatelessWidget {
  const _FacturaCard({required this.factura, required this.auth});

  final Factura factura;
  final AuthController auth;

  void _abrirDetalle(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FacturaDetailPage(auth: auth, facturaId: factura.id),
      ),
    );
  }

  void _abrirAdjuntos(BuildContext context) {
    final invoice = InvoiceSummary(
      id: factura.id,
      ncf: factura.ncf.isEmpty ? null : factura.ncf,
      type: factura.tipoEcf,
      date: factura.fechaEmision,
      total: factura.total,
      status: factura.estadoDgii,
    );

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InvoiceAttachmentsPage(auth: auth, invoice: invoice),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    AppStatusTone tone;

    switch (factura.estadoDgii.toLowerCase()) {
      case 'aceptado':
      case 'aprobado':
        tone = AppStatusTone.success;
      case 'rechazado':
        tone = AppStatusTone.error;
      default:
        tone = AppStatusTone.warning;
    }

    return AppCard(
      onTap: () => _abrirDetalle(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        factura.ncf.isNotEmpty ? factura.ncf : 'Sin NCF',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    AppStatusBadge(
                      label: factura.estadoDgii.toUpperCase(),
                      tone: tone,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Tipo e-CF: ${factura.tipoEcf}${factura.tipoNombre.isNotEmpty ? ' - ${factura.tipoNombre}' : ''}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Fecha: ${factura.fechaEmision}',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 6),
                Text(
                  'RD\$ ${factura.total.toStringAsFixed(2)}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Ver y agregar fotografías',
            onPressed: () => _abrirAdjuntos(context),
            icon: const Icon(Icons.attach_file),
          ),
        ],
      ),
    );
  }
}
