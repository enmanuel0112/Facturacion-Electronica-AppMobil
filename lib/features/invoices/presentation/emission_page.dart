import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../auth/data/auth_controller.dart';
import '../../clients/data/clients_controller.dart';
import '../../clients/data/clients_repository.dart';
import '../../clients/domain/cliente.dart';
import '../../clients/presentation/cliente_form_page.dart';
import '../../products/data/products_controller.dart';
import '../../products/data/products_repository.dart';
import '../../products/domain/producto.dart';
import '../../products/presentation/producto_form_page.dart';
import '../data/emission_controller.dart';
import '../data/emission_repository.dart';
import '../data/location_service.dart';
import '../domain/emission_item.dart';
import '../domain/emission_request.dart';
import 'emission_item_dialog.dart';
import 'entity_picker_page.dart';

/// Pantalla de emisión de e-CF 31 / 32.
class EmissionPage extends StatefulWidget {
  const EmissionPage({required this.auth, super.key});

  final AuthController auth;

  @override
  State<EmissionPage> createState() => _EmissionPageState();
}

class _EmissionPageState extends State<EmissionPage> {
  late final EmissionController _controller;

  @override
  void initState() {
    super.initState();
    _controller = EmissionController(
      gateway: EmissionRepository(widget.auth),
      location: const GeolocatorLocationService(),
    )..obtenerUbicacion();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _rd(int cents) => cents / 100;

  Future<void> _pickCliente() async {
    final clientes = ClientsController(ClientsRepository(widget.auth));
    final cliente = await Navigator.of(context).push<Cliente>(
      MaterialPageRoute(
        builder: (_) => EntityPickerPage<Cliente>(
          title: 'Seleccionar cliente',
          fetch: clientes.fetch,
          titleOf: (c) => c.nombre,
          subtitleOf: (c) => c.rnc == null ? 'Sin RNC' : 'RNC ${c.rnc}',
          createLabel: 'Nuevo cliente',
          onCreate: (ctx) => Navigator.of(ctx).push<bool>(
            MaterialPageRoute(
              builder: (_) => ClienteFormPage(controller: clientes),
            ),
          ),
        ),
      ),
    );
    clientes.dispose();
    if (cliente != null) _controller.setCliente(cliente);
  }

  Future<void> _pickProducto() async {
    final productos = ProductsController(ProductsRepository(widget.auth));
    final producto = await Navigator.of(context).push<Producto>(
      MaterialPageRoute(
        builder: (_) => EntityPickerPage<Producto>(
          title: 'Agregar producto',
          fetch: productos.fetch,
          titleOf: (p) => p.nombre,
          subtitleOf: (p) =>
              '${formatoRd(p.precio)} · ITBIS ${p.tasaItbis}%'
              '${p.activo ? '' : ' · Inactivo'}',
          enabledOf: (p) => p.activo,
          createLabel: 'Nuevo producto',
          onCreate: (ctx) => Navigator.of(ctx).push<bool>(
            MaterialPageRoute(
              builder: (_) => ProductoFormPage(controller: productos),
            ),
          ),
        ),
      ),
    );
    productos.dispose();
    if (producto != null) _controller.addProducto(producto);
  }

  Future<void> _editItem(int index) async {
    final updated = await showDialog<EmissionItem>(
      context: context,
      builder: (_) => EmissionItemDialog(item: _controller.items[index]),
    );
    if (updated != null) _controller.updateItem(index, updated);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) => PopScope(
      canPop: _controller.phase != EmissionPhase.emitting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Emitir factura')),
        body: SafeArea(
          child: _controller.showResult ? _result(context) : _form(context),
        ),
      ),
    ),
  );

  // ------------------------------------------------------------------
  // Formulario
  // ------------------------------------------------------------------

  Widget _form(BuildContext context) {
    final c = _controller;
    final theme = Theme.of(context);
    final busy = c.phase == EmissionPhase.emitting;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Tipo de comprobante', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        for (final tipo in EcfType.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              onTap: c.canEdit ? () => c.setTipo(tipo) : null,
              child: Row(
                children: [
                  Icon(
                    c.tipo == tipo
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tipo.label, style: theme.textTheme.titleSmall),
                        Text(tipo.description),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text('Cliente', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        AppCard(
          onTap: c.canEdit ? _pickCliente : null,
          child: Row(
            children: [
              const Icon(Icons.person_outline),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  c.cliente == null
                      ? (c.tipo == EcfType.creditoFiscal
                            ? 'Seleccionar cliente (obligatorio)'
                            : 'Seleccionar cliente (opcional)')
                      : '${c.cliente!.nombre}\n'
                            '${c.cliente!.rnc == null ? 'Sin RNC' : 'RNC ${c.cliente!.rnc}'}',
                ),
              ),
              if (c.cliente != null && c.canEdit)
                IconButton(
                  tooltip: 'Quitar cliente',
                  icon: const Icon(Icons.close),
                  onPressed: () => c.setCliente(null),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text('Partidas', style: theme.textTheme.titleSmall),
            ),
            TextButton.icon(
              onPressed: c.canEdit ? _pickProducto : null,
              icon: const Icon(Icons.add),
              label: const Text('Agregar'),
            ),
          ],
        ),
        if (c.items.isEmpty)
          const AppCard(child: Text('Aún no hay partidas.'))
        else
          for (var i = 0; i < c.items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _itemTile(c.items[i], i),
            ),
        const SizedBox(height: 8),
        _totals(context),
        const SizedBox(height: 16),
        _locationCard(context),
        const SizedBox(height: 16),
        for (final problem in c.validar())
          _message(problem, AppColors.warning, Icons.info_outline),
        for (final warning in c.advertencias())
          _message(warning, AppColors.warning, Icons.warning_amber),
        if (c.errorMessage != null)
          _message(c.errorMessage!, AppColors.error, Icons.error_outline),
        const SizedBox(height: 8),
        AppButton(
          label: 'Calcular con el servidor',
          variant: AppButtonVariant.secondary,
          icon: Icons.calculate_outlined,
          isLoading: c.calculando,
          onPressed:
              c.canEdit && !c.calculando && c.tipo != null && c.items.isNotEmpty
              ? c.calcular
              : null,
        ),
        const SizedBox(height: 8),
        AppButton(
          label: 'Emitir factura',
          icon: Icons.send,
          isLoading: busy,
          onPressed: c.puedeEmitir && !busy ? c.emitir : null,
        ),
      ],
    );
  }

  Widget _itemTile(EmissionItem item, int index) => AppCard(
    onTap: _controller.canEdit ? () => _editItem(index) : null,
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.descripcion,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(
                '${item.cantidadMillis / 1000} × ${formatoRd(_rd(item.precioCents))}'
                ' · ITBIS ${item.tasaItbis}%'
                '${item.descuentoCents > 0 ? ' · Desc. ${formatoRd(_rd(item.descuentoCents))}' : ''}',
              ),
              Text(
                'Total ${formatoRd(_rd(item.totalCents))}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Quitar partida',
          icon: const Icon(Icons.delete_outline),
          onPressed: _controller.canEdit
              ? () => _controller.removeItem(index)
              : null,
        ),
      ],
    ),
  );

  Widget _totals(BuildContext context) {
    final c = _controller;
    final t = c.totales;
    final server = c.calculo;
    Widget row(String label, int local, int? remote, {bool bold = false}) {
      final style = TextStyle(fontWeight: bold ? FontWeight.w700 : null);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(child: Text(label, style: style)),
            Text(formatoRd(_rd(local)), style: style),
            SizedBox(
              width: 120,
              child: Text(
                remote == null ? '—' : formatoRd(_rd(remote)),
                textAlign: TextAlign.right,
                style: style,
              ),
            ),
          ],
        ),
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(child: Text('Resumen')),
              const Text('Local'),
              const SizedBox(
                width: 120,
                child: Text('Servidor', textAlign: TextAlign.right),
              ),
            ],
          ),
          const Divider(),
          row('Descuento', t.descuentoCents, null),
          row('Subtotal', t.subtotalCents, server?.subtotalCents),
          row('ITBIS', t.itbisCents, server?.itbisCents),
          row('Total', t.totalCents, server?.totalCents, bold: true),
          if (c.calculoError != null)
            _message(c.calculoError!, AppColors.error, Icons.error_outline),
          if (c.calculoCoincide == true)
            _message(
              'Coincide con el servidor.',
              AppColors.success,
              Icons.check_circle_outline,
            ),
        ],
      ),
    );
  }

  Widget _locationCard(BuildContext context) {
    final c = _controller;
    final problem = c.problemaUbicacion;
    String text;
    if (c.buscandoUbicacion) {
      text = 'Obteniendo ubicación…';
    } else if (c.ubicacion != null) {
      final u = c.ubicacion!;
      text =
          u.lugar ??
          'Lat ${u.latitud.toStringAsFixed(5)}, '
              'Lon ${u.longitud.toStringAsFixed(5)}';
    } else {
      text = switch (problem) {
        LocationDenied(permanent: true) => 'El permiso de ubicación está bloqueado. Actívalo en los ajustes de la app.',
        LocationDenied() => 'Se necesita el permiso de ubicación para emitir.',
        LocationServiceDisabled() =>
          'El GPS está apagado. Actívalo para emitir.',
        LocationUnavailable(:final message) => message,
        _ => 'Ubicación no disponible.',
      };
    }
    final needsSettings =
        problem is LocationDenied && problem.permanent ||
        problem is LocationServiceDisabled;
    return AppCard(
      child: Row(
        children: [
          const Icon(Icons.my_location),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
          if (needsSettings)
            TextButton(
              onPressed: c.abrirAjustesUbicacion,
              child: const Text('Ajustes'),
            ),
          IconButton(
            tooltip: 'Actualizar ubicación',
            icon: const Icon(Icons.refresh),
            onPressed: c.buscandoUbicacion ? null : c.obtenerUbicacion,
          ),
        ],
      ),
    );
  }

  Widget _message(String text, Color color, IconData icon) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: TextStyle(color: color)),
        ),
      ],
    ),
  );

  // ------------------------------------------------------------------
  // Resultado y seguimiento DGII
  // ------------------------------------------------------------------

  Widget _result(BuildContext context) {
    final c = _controller;
    final theme = Theme.of(context);
    final status = c.status;
    final receipt = c.receipt;

    if (c.phase == EmissionPhase.uncertain) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _message(
            c.errorMessage ?? 'Resultado incierto.',
            AppColors.warning,
            Icons.help_outline,
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Reintentar (mismo identificador)',
            icon: Icons.refresh,
            onPressed: c.emitir,
          ),
          const SizedBox(height: 8),
          AppButton(
            label: 'Ya revisé: no se emitió, editar',
            variant: AppButtonVariant.secondary,
            onPressed: c.descartarIntentoIncierto,
          ),
        ],
      );
    }

    final finished = c.phase == EmissionPhase.finished;
    final ncf = status?.ncf ?? receipt?.ncf;
    final estado = status?.estadoDgii ?? receipt?.estadoDgii ?? 'Procesando';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (!finished)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    const Icon(Icons.check_circle, color: AppColors.success),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      finished
                          ? 'Estado final de la DGII'
                          : 'Consultando a la DGII…',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text('NCF: ${ncf ?? 'pendiente'}'),
              Text('Estado: $estado'),
              if (status?.trackId != null) Text('Track ID: ${status!.trackId}'),
              if ((status?.mensaje ?? receipt?.mensaje) != null)
                Text('Mensaje: ${status?.mensaje ?? receipt?.mensaje}'),
            ],
          ),
        ),
        if (c.statusError != null) ...[
          const SizedBox(height: 8),
          _message(c.statusError!, AppColors.warning, Icons.wifi_off),
        ],
        if (c.trackingPaused) ...[
          const SizedBox(height: 8),
          AppButton(
            label: 'Reanudar seguimiento',
            variant: AppButtonVariant.secondary,
            onPressed: c.reanudarSeguimiento,
          ),
        ],
        if (finished) ...[
          const SizedBox(height: 16),
          AppButton(
            label: 'Emitir otra factura',
            icon: Icons.add,
            onPressed: c.reiniciar,
          ),
        ],
      ],
    );
  }
}
