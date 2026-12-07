import '../../auth/data/auth_controller.dart';
import '../domain/emission_request.dart';
import '../domain/emission_responses.dart';

/// Contrato mínimo que necesita el flujo de emisión (permite pruebas sin red).
abstract interface class EmissionGateway {
  Future<InvoiceCalculation> calcular(EmissionRequest request);
  Future<EmissionReceipt> emitir(EmissionRequest request);
  Future<InvoiceStatus> estado(String invoiceId);
}

/// Implementación sobre el cliente HTTP compartido (token de la sesión).
class EmissionRepository implements EmissionGateway {
  EmissionRepository(this._auth);

  final AuthController _auth;

  @override
  Future<InvoiceCalculation> calcular(EmissionRequest request) async {
    final data = await _auth.authenticatedRequest(
      'POST',
      '/facturas/calcular',
      data: request.toJson(includeUid: false),
    );
    return InvoiceCalculation.fromJson(data);
  }

  /// Emite el comprobante. Nunca se reintenta automáticamente.
  @override
  Future<EmissionReceipt> emitir(EmissionRequest request) async {
    final data = await _auth.authenticatedRequest(
      'POST',
      '/facturas',
      data: request.toJson(),
    );
    return EmissionReceipt.fromJson(data);
  }

  @override
  Future<InvoiceStatus> estado(String invoiceId) async {
    final data = await _auth.authenticatedRequest(
      'GET',
      '/facturas/${Uri.encodeComponent(invoiceId)}/estado',
    );
    return InvoiceStatus.fromJson(data);
  }
}
