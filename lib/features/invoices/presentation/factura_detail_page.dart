import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_status_badge.dart';
import '../../../core/widgets/catalog_feedback.dart';
import '../../auth/data/auth_controller.dart';
import '../data/invoices_repository.dart';
import '../domain/factura.dart';

class FacturaDetailPage extends StatefulWidget {
  const FacturaDetailPage({
    required this.auth,
    required this.facturaId,
    super.key,
  });

  final AuthController auth;
  final String facturaId;

  @override
  State<FacturaDetailPage> createState() => _FacturaDetailPageState();
}

class _FacturaDetailPageState extends State<FacturaDetailPage> {
  late final InvoicesRepository _repository;
  bool _cargando = true;
  bool _ejecutandoAccion = false;
  String? _error;
  Factura? _factura;

  @override
  void initState() {
    super.initState();
    _repository = InvoicesRepository(widget.auth);
    _cargarDetalle();
  }

  Future<void> _cargarDetalle() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final factura = await _repository.obtenerDetalle(widget.facturaId);
      if (!mounted) return;
      setState(() {
        _factura = factura;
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
        _error = 'No fue posible cargar el detalle de la factura.';
        _cargando = false;
      });
    }
  }

  Future<void> _verPdf() async {
    if (_ejecutandoAccion) return;
    setState(() => _ejecutandoAccion = true);
    try {
      final path = await _repository.descargarYGuardarPdf(widget.facturaId);
      await OpenFile.open(path);
    } on ApiException catch (e) {
      if (!mounted) return;
      _mostrarMensaje(e.message, error: true);
    } catch (_) {
      if (!mounted) return;
      _mostrarMensaje('No fue posible abrir el PDF.', error: true);
    } finally {
      if (mounted) setState(() => _ejecutandoAccion = false);
    }
  }

  Future<void> _compartir() async {
    if (_ejecutandoAccion) return;
    setState(() => _ejecutandoAccion = true);
    try {
      // 1. Notificar al servidor según el contrato POST /facturas/{id}/compartir
      await _repository.compartir(widget.facturaId);
      // 2. Descargar o usar archivo local para compartir mediante share_plus
      final path = await _repository.descargarYGuardarPdf(widget.facturaId);
      await SharePlus.instance.share(
        ShareParams(
          text: 'Comprobante e-CF NCF: ${_factura?.ncf ?? widget.facturaId}',
          files: [XFile(path)],
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      _mostrarMensaje(e.message, error: true);
    } catch (_) {
      if (!mounted) return;
      _mostrarMensaje('No fue posible compartir la factura.', error: true);
    } finally {
      if (mounted) setState(() => _ejecutandoAccion = false);
    }
  }

  void _mostrarMensaje(String texto, {bool error = false}) {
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de factura'),
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
        actions: [
          if (!_cargando && _error == null && _factura != null) ...[
            IconButton(
              tooltip: 'Ver PDF',
              icon: _ejecutandoAccion
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.picture_as_pdf_outlined),
              onPressed: _ejecutandoAccion ? null : _verPdf,
            ),
            IconButton(
              tooltip: 'Compartir',
              icon: const Icon(Icons.share_outlined),
              onPressed: _ejecutandoAccion ? null : _compartir,
            ),
          ],
        ],
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_cargando) {
      return const CatalogFeedback(
        icon: Icons.receipt_long_outlined,
        title: 'Cargando detalle...',
        isLoading: true,
      );
    }

    if (_error != null) {
      return CatalogFeedback(
        icon: Icons.cloud_off_outlined,
        iconColor: Theme.of(context).colorScheme.error,
        title: 'No se pudo cargar la factura',
        message: _error,
        actionLabel: 'Reintentar',
        onAction: _cargarDetalle,
      );
    }

    final f = _factura;
    if (f == null) {
      return const CatalogFeedback(
        icon: Icons.error_outline,
        title: 'Factura no encontrada',
        message: 'No se pudieron obtener los datos de este comprobante.',
      );
    }

    AppStatusTone tone;
    switch (f.estadoDgii.toLowerCase()) {
      case 'aceptado':
      case 'aprobado':
        tone = AppStatusTone.success;
      case 'rechazado':
        tone = AppStatusTone.error;
      default:
        tone = AppStatusTone.warning;
    }

    return RefreshIndicator(
      onRefresh: _cargarDetalle,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          // Cabecera Principal
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        f.ncf.isNotEmpty ? f.ncf : 'Sin NCF',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    AppStatusBadge(
                      label: f.estadoDgii.toUpperCase(),
                      tone: tone,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Tipo e-CF: ${f.tipoEcf}${f.tipoNombre.isNotEmpty ? ' - ${f.tipoNombre}' : ''}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Fecha de emisión: ${f.fechaEmision}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (f.trackId != null && f.trackId!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Track ID: ${f.trackId}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                if (f.mensajeDgii != null && f.mensajeDgii!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'DGII: ${f.mensajeDgii}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(fontStyle: FontStyle.italic),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Información del Receptor
          if (f.receptor != null) ...[
            Text(
              'Receptor',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    f.receptor!.razonSocial,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'RNC: ${f.receptor!.rnc}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  if (f.receptor!.direccion.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Dirección: ${f.receptor!.direccion}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Partidas / Items
          Text(
            'Partidas (${f.items.length})',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (f.items.isEmpty)
            const AppCard(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: Text('Esta factura no registra partidas.'),
                ),
              ),
            )
          else
            ...f.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.descripcion,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Text(
                            'RD\$ ${item.subtotal.toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            'Cant: ${item.cantidad} × RD\$ ${item.precioUnitario.toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const Spacer(),
                          if (item.descuento > 0)
                            Text(
                              'Desc: RD\$ ${item.descuento.toStringAsFixed(2)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'ITBIS (${item.tasaItbis}%): RD\$ ${item.itbis.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),

          // Resumen Económico
          Text(
            'Resumen económico',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              children: [
                _RowResumen(
                  label: 'Subtotal',
                  value: 'RD\$ ${f.subtotal.toStringAsFixed(2)}',
                ),
                const Divider(height: 16),
                _RowResumen(
                  label: 'Total ITBIS',
                  value: 'RD\$ ${f.totalItbis.toStringAsFixed(2)}',
                ),
                const Divider(height: 16),
                _RowResumen(
                  label: 'Total',
                  value: 'RD\$ ${f.total.toStringAsFixed(2)}',
                  isBold: true,
                ),
                if (f.saldo != null) ...[
                  const Divider(height: 16),
                  _RowResumen(
                    label: 'Saldo',
                    value: 'RD\$ ${f.saldo!.toStringAsFixed(2)}',
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _RowResumen extends StatelessWidget {
  const _RowResumen({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  final String label;
  final String value;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      color: isBold ? Theme.of(context).colorScheme.primary : null,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value, style: style),
      ],
    );
  }
}
