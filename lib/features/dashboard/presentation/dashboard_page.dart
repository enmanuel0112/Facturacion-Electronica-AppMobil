import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/catalog_feedback.dart';
import '../../auth/data/auth_controller.dart';
import '../data/dashboard_repository.dart';
import '../domain/estadisticas.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({required this.auth, super.key});

  final AuthController auth;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late final DashboardRepository _repository;
  bool _cargando = true;
  String? _error;
  Estadisticas? _estadisticas;

  @override
  void initState() {
    super.initState();
    _repository = DashboardRepository(widget.auth);
    _cargarEstadisticas(setCargando: false);
  }

  Future<void> _cargarEstadisticas({bool setCargando = true}) async {
    if (setCargando && mounted) {
      setState(() {
        _cargando = true;
        _error = null;
      });
    }
    try {
      final estadisticas = await _repository.obtenerEstadisticas();
      if (!mounted) return;
      setState(() {
        _estadisticas = estadisticas;
        _cargando = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No fue posible cargar las estadísticas.';
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_cargando && _estadisticas == null) {
      return const CatalogFeedback(
        icon: Icons.bar_chart_outlined,
        title: 'Cargando estadísticas...',
        isLoading: true,
      );
    }

    if (_error != null && _estadisticas == null) {
      return CatalogFeedback(
        icon: Icons.cloud_off_outlined,
        iconColor: Theme.of(context).colorScheme.error,
        title: 'No se pudieron cargar las estadísticas',
        message: _error,
        actionLabel: 'Reintentar',
        onAction: () => _cargarEstadisticas(setCargando: true),
      );
    }

    final resumen = _estadisticas?.resumen;
    if (resumen == null) {
      return const CatalogFeedback(
        icon: Icons.bar_chart_outlined,
        title: 'Sin estadísticas',
        message: 'Aún no hay datos de facturación disponibles.',
      );
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final series = _estadisticas?.porMes.isNotEmpty == true
        ? _estadisticas!.porMes
        : _estadisticas?.porDia ?? const [];

    return RefreshIndicator(
      onRefresh: () => _cargarEstadisticas(setCargando: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Resumen general',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Total facturado',
                        style: theme.textTheme.bodySmall,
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
                  'RD\$ ${resumen.total.toStringAsFixed(2)}',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _MetricItem(
                        label: 'ITBIS del período',
                        value: 'RD\$ ${resumen.itbis.toStringAsFixed(2)}',
                      ),
                    ),
                    Expanded(
                      child: _MetricItem(
                        label: 'Facturas emitidas',
                        value: '${resumen.facturas}',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Gráfica estadística',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          DashboardChartWidget(series: series),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class DashboardChartWidget extends StatelessWidget {
  const DashboardChartWidget({required this.series, super.key});

  final List<PuntoSerie> series;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (series.isEmpty) {
      return AppCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            children: [
              Icon(Icons.bar_chart_outlined, size: 40, color: colors.outline),
              const SizedBox(height: 8),
              Text(
                'Sin datos de gráfico',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'No hay series estadísticas registradas para mostrar en la gráfica.',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final maxTotal = series
        .map((s) => s.total)
        .fold<double>(0.0, (prev, element) => element > prev ? element : prev);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Evolución por período',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (series.length > 4)
                Text(
                  'Desliza →',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: constraints.maxWidth),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: series
                        .map((p) {
                          final heightFactor = maxTotal > 0
                              ? (p.total / maxTotal).clamp(0.05, 1.0)
                              : 0.05;
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  'RD\$ ${p.total.toStringAsFixed(0)}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: 10,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: 28,
                                  height: 120 * heightFactor,
                                  decoration: BoxDecoration(
                                    color: colors.primary,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  p.periodo,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        })
                        .toList(growable: false),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  const _MetricItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 2),
      Text(
        value,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    ],
  );
}
