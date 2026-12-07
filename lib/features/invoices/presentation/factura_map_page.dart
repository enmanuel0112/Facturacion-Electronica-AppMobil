import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/catalog_feedback.dart';
import '../../auth/data/auth_controller.dart';
import '../domain/factura.dart';
import 'factura_detail_page.dart';

class FacturaMapPage extends StatefulWidget {
  const FacturaMapPage({
    required this.auth,
    required this.facturas,
    this.tileProvider,
    super.key,
  });

  final AuthController auth;
  final List<Factura> facturas;
  final TileProvider? tileProvider;

  @override
  State<FacturaMapPage> createState() => _FacturaMapPageState();
}

class _FacturaMapPageState extends State<FacturaMapPage> {
  Factura? _facturaSeleccionada;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final facturasConUbicacion = widget.facturas
        .where((f) => f.ubicacion != null)
        .toList(growable: false);
    final totalFacturas = widget.facturas.length;
    final sinUbicacion = totalFacturas - facturasConUbicacion.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapa de ubicaciones'),
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text('Solo se muestran las facturas de la página actual.'),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.map_outlined, color: colors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${facturasConUbicacion.length} de $totalFacturas con ubicación ($sinUbicacion sin coordenadas)',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: facturasConUbicacion.isEmpty
                  ? const CatalogFeedback(
                      icon: Icons.location_off_outlined,
                      title: 'Sin ubicaciones disponibles',
                      message: 'Ninguna de las facturas cargadas registra coordenadas geográficas válidas.',
                    )
                  : Stack(
                      children: [
                        FlutterMap(
                          options: MapOptions(
                            initialCenter: LatLng(
                              facturasConUbicacion.first.ubicacion!.latitud,
                              facturasConUbicacion.first.ubicacion!.longitud,
                            ),
                            initialZoom: 13.0,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.example.face_app',
                              tileProvider:
                                  widget.tileProvider ?? NetworkTileProvider(),
                            ),
                            MarkerLayer(
                              markers: facturasConUbicacion
                                  .map((f) {
                                    final lat = f.ubicacion!.latitud;
                                    final lng = f.ubicacion!.longitud;
                                    final seleccionada =
                                        _facturaSeleccionada?.id == f.id;
                                    return Marker(
                                      point: LatLng(lat, lng),
                                      width: 40,
                                      height: 40,
                                      child: GestureDetector(
                                        onTap: () {
                                          setState(() {
                                            _facturaSeleccionada = f;
                                          });
                                        },
                                        child: Icon(
                                          Icons.location_pin,
                                          color: seleccionada
                                              ? colors.secondary
                                              : colors.primary,
                                          size: 40,
                                        ),
                                      ),
                                    );
                                  })
                                  .toList(growable: false),
                            ),
                          ],
                        ),
                        if (_facturaSeleccionada != null)
                          Positioned(
                            left: 16,
                            right: 16,
                            bottom: 16,
                            child: AppCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _facturaSeleccionada!.ncf.isNotEmpty
                                              ? _facturaSeleccionada!.ncf
                                              : 'Sin NCF',
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.close, size: 20),
                                        onPressed: () {
                                          setState(() {
                                            _facturaSeleccionada = null;
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                  Text(
                                    'Tipo e-CF: ${_facturaSeleccionada!.tipoEcf} · Total: RD\$ ${_facturaSeleccionada!.total.toStringAsFixed(2)}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => FacturaDetailPage(
                                              auth: widget.auth,
                                              facturaId:
                                                  _facturaSeleccionada!.id,
                                            ),
                                          ),
                                        );
                                      },
                                      child: const Text('Ver detalle'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                '© OpenStreetMap contributors',
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
