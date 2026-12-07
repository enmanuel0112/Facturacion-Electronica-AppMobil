import 'package:flutter/material.dart';

import '../core/widgets/app_card.dart';
import '../core/widgets/module_placeholder.dart';
import '../features/auth/data/auth_controller.dart';
import '../features/auth/presentation/auth_page.dart';
import '../features/clients/presentation/clients_page.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/community/presentation/community_home_page.dart';
import '../features/invoices/presentation/emission_page.dart';
import '../features/invoices/presentation/invoices_page.dart';
import '../features/products/presentation/products_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({required this.auth, super.key});

  final AuthController auth;

  void _open(BuildContext context, String name) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => switch (name) {
          'Clientes' => ClientsPage(auth: auth),
          'Productos' => ProductsPage(auth: auth),
          'Emitir factura' => EmissionPage(auth: auth),
          'Mis facturas' => InvoicesPage(auth: auth),
          'Dashboard' => DashboardPage(auth: auth),
          'Perfil y comunidad' => CommunityHomePage(auth: auth),
          _ => ModulePlaceholder(title: name),
        },
      ),
    );
  }

  Future<void> _accountAction(BuildContext context, String value) async {
    if (value == 'change') {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AuthPage(auth: auth, mode: AuthMode.change),
        ),
      );
    } else if (value == 'logout') {
      try {
        await auth.logout();
      } catch (_) {
        // El controlador elimina la sesión local incluso si falla la conexión.
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.receipt_long_outlined,
                      color: colors.onPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'FACe',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Facturación electrónica',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Opciones de cuenta',
                    onSelected: (value) => _accountAction(context, value),
                    icon: CircleAvatar(
                      backgroundColor: colors.surfaceContainer,
                      foregroundColor: colors.primary,
                      child: const Icon(Icons.person_outline),
                    ),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'change',
                        child: Text('Cambiar clave'),
                      ),
                      PopupMenuItem(
                        value: 'logout',
                        child: Text('Cerrar sesión'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: colors.outlineVariant),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    '¡Hola!',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Gestiona tus comprobantes electrónicos desde tu teléfono.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => _open(context, 'Emitir factura'),
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.secondary,
                      foregroundColor: colors.onSecondary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.add_circle_outline),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Emitir factura',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: colors.onSecondary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Nuevo comprobante e-CF 31 o 32',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Resumen de facturación',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.account_balance_wallet_outlined,
                              color: colors.primary,
                              size: 20,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Los indicadores estarán disponibles al integrar el dashboard.',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Total facturado',
                          style: theme.textTheme.bodySmall,
                        ),
                        Text(
                          '—',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Divider(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: _Metric(label: 'ITBIS del período'),
                            ),
                            Expanded(
                              child: _Metric(label: 'Facturas emitidas'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Accesos rápidos',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _QuickAccess(
                          label: 'Mis facturas',
                          subtitle: 'Consultar',
                          icon: Icons.description_outlined,
                          onTap: () => _open(context, 'Mis facturas'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickAccess(
                          label: 'Clientes',
                          subtitle: 'Gestionar',
                          icon: Icons.groups_outlined,
                          onTap: () => _open(context, 'Clientes'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _QuickAccess(
                          label: 'Productos',
                          subtitle: 'Catálogo',
                          icon: Icons.inventory_2_outlined,
                          onTap: () => _open(context, 'Productos'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickAccess(
                          label: 'Dashboard',
                          subtitle: 'Gráficos y estadísticas',
                          icon: Icons.bar_chart_outlined,
                          onTap: () => _open(context, 'Dashboard'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Actividad reciente',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _open(context, 'Mis facturas'),
                        child: const Text('Ver todas'),
                      ),
                    ],
                  ),
                  AppCard(
                    child: Row(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'La actividad estará disponible al integrar Mis facturas.',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) {
          switch (index) {
            case 1:
              _open(context, 'Mis facturas');
            case 2:
              _open(context, 'Clientes');
            case 3:
              _open(context, 'Productos');
            case 4:
              _open(context, 'Perfil y comunidad');
          }
        },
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
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.bodySmall),
      Text('—', style: Theme.of(context).textTheme.titleSmall),
    ],
  );
}

class _QuickAccess extends StatelessWidget {
  const _QuickAccess({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: theme.colorScheme.primary, size: 20),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
