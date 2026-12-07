// Los parámetros públicos gateway y location inicializan campos privados.
// ignore_for_file: prefer_initializing_formals

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../clients/domain/cliente.dart';
import '../../products/domain/producto.dart';
import '../domain/emission_item.dart';
import '../domain/emission_request.dart';
import '../domain/emission_responses.dart';
import 'emission_repository.dart';
import 'location_service.dart';

/// Fases del intento de emisión.
enum EmissionPhase {
  /// Armando la factura; se puede editar todo.
  editing,

  /// Petición de emisión en vuelo.
  emitting,

  /// No se sabe si el servidor emitió (sin respuesta o error 5xx).
  uncertain,

  /// Emitida; consultando el estado DGII hasta que sea final.
  tracking,

  /// Estado final recibido.
  finished,
}

/// Estado y reglas del flujo de emisión e-CF 31/32.
///
/// Garantías: un solo envío a la vez, `uid` estable por intento, nunca se
/// reintenta una emisión sola y el seguimiento se cancela al salir.
class EmissionController extends ChangeNotifier {
  EmissionController({
    required EmissionGateway gateway,
    required LocationService location,
    this.pollInterval = const Duration(seconds: 3),
    this.maxTracking = const Duration(minutes: 3),
    String Function()? uidFactory,
  }) : _gateway = gateway,
       _location = location,
       _uidFactory = uidFactory ?? _randomUid;

  final EmissionGateway _gateway;
  final LocationService _location;
  final String Function() _uidFactory;

  /// Intervalo del seguimiento (el mandato pide 3 segundos).
  final Duration pollInterval;

  /// Tiempo máximo de seguimiento automático antes de pausar.
  final Duration maxTracking;

  static const _highAmountCents = 25000000; // RD$ 250,000

  // ---- Borrador ----
  EcfType? _tipo;
  Cliente? _cliente;
  final List<EmissionItem> _items = [];
  ({double latitud, double longitud, String? lugar})? _ubicacion;

  // ---- Cálculo del servidor ----
  InvoiceCalculation? _calculo;
  bool _calculando = false;
  String? _calculoError;
  int _draftRevision = 0;

  // ---- Ubicación ----
  bool _buscandoUbicacion = false;
  LocationResult? _problemaUbicacion;

  // ---- Emisión ----
  EmissionPhase _phase = EmissionPhase.editing;
  String? _uid;
  String? _errorMessage;
  EmissionReceipt? _receipt;
  InvoiceStatus? _status;

  // ---- Seguimiento ----
  int _trackGeneration = 0;
  bool _trackingPaused = false;
  String? _statusError;
  bool _disposed = false;

  EcfType? get tipo => _tipo;
  Cliente? get cliente => _cliente;
  List<EmissionItem> get items => List.unmodifiable(_items);
  ({double latitud, double longitud, String? lugar})? get ubicacion =>
      _ubicacion;
  InvoiceCalculation? get calculo => _calculo;
  bool get calculando => _calculando;
  String? get calculoError => _calculoError;
  bool get buscandoUbicacion => _buscandoUbicacion;
  LocationResult? get problemaUbicacion => _problemaUbicacion;
  EmissionPhase get phase => _phase;
  String? get errorMessage => _errorMessage;
  EmissionReceipt? get receipt => _receipt;
  InvoiceStatus? get status => _status;
  bool get trackingPaused => _trackingPaused;
  String? get statusError => _statusError;
  String? get uid => _uid;

  bool get canEdit => _phase == EmissionPhase.editing;

  /// `true` cuando hay que mostrar el resultado en vez del formulario.
  bool get showResult =>
      _phase == EmissionPhase.uncertain ||
      _phase == EmissionPhase.tracking ||
      _phase == EmissionPhase.finished;

  EmissionTotals get totales => EmissionTotals.of(_items);

  /// Compara el cálculo local con el del servidor; `null` si aún no hay cálculo.
  bool? get calculoCoincide {
    final server = _calculo;
    if (server == null) return null;
    final local = totales;
    return server.coincideCon(
      subtotal: local.subtotalCents,
      itbis: local.itbisCents,
      total: local.totalCents,
    );
  }

  // ------------------------------------------------------------------
  // Edición del borrador
  // ------------------------------------------------------------------

  void setTipo(EcfType tipo) {
    if (!canEdit || _tipo == tipo) return;
    _tipo = tipo;
    _draftChanged();
  }

  void setCliente(Cliente? cliente) {
    if (!canEdit) return;
    _cliente = cliente;
    _draftChanged();
  }

  /// Agrega un producto; si ya está en la factura suma una unidad.
  void addProducto(Producto producto) {
    if (!canEdit) return;
    final index = _items.indexWhere((i) => i.productoId == producto.id);
    if (index >= 0) {
      final current = _items[index];
      _items[index] = current.copyWith(
        cantidadMillis: current.cantidadMillis + 1000,
      );
    } else {
      _items.add(EmissionItem.fromProducto(producto));
    }
    _draftChanged();
  }

  void updateItem(int index, EmissionItem item) {
    if (!canEdit || index < 0 || index >= _items.length) return;
    _items[index] = item;
    _draftChanged();
  }

  void removeItem(int index) {
    if (!canEdit || index < 0 || index >= _items.length) return;
    _items.removeAt(index);
    _draftChanged();
  }

  void _draftChanged() {
    _draftRevision++;
    _calculo = null;
    _calculoError = null;
    _errorMessage = null;
    _notify();
  }

  // ------------------------------------------------------------------
  // Validación
  // ------------------------------------------------------------------

  /// Motivos que impiden continuar o emitir (vacío si todo está bien).
  List<String> validar() {
    final problems = <String>[];
    final tipo = _tipo;
    if (tipo == null) {
      problems.add('Selecciona el tipo de comprobante.');
      return problems;
    }
    if (tipo == EcfType.creditoFiscal) {
      final cliente = _cliente;
      if (cliente == null) {
        problems.add('El e-CF 31 requiere seleccionar un cliente.');
      } else {
        if (cliente.rnc == null) {
          problems.add(
            'El cliente seleccionado no tiene RNC y el e-CF 31 lo exige.',
          );
        }
        if (cliente.nombre.trim().isEmpty) {
          problems.add('El cliente seleccionado no tiene razón social.');
        }
      }
    }
    if (_items.isEmpty) {
      problems.add('Agrega al menos una partida.');
    }
    for (final item in _items) {
      final problem = item.validar();
      if (problem != null) problems.add(problem);
    }
    return problems;
  }

  /// Avisos que no bloquean la emisión.
  List<String> advertencias() {
    final warnings = <String>[];
    if (_tipo == EcfType.consumo &&
        _cliente == null &&
        totales.totalCents >= _highAmountCents) {
      warnings.add(
        'Los e-CF 32 de RD\$250,000 o más normalmente exigen identificar al '
        'comprador. Considera seleccionar un cliente.',
      );
    }
    if (calculoCoincide == false) {
      warnings.add(
        'El cálculo del servidor difiere del local; prevalece el del servidor.',
      );
    }
    if (_calculo?.validaParaEmitir == false) {
      warnings.add(
        'El servidor indica que la factura no es válida para emitir.',
      );
    }
    return warnings;
  }

  /// `true` si se puede pulsar "Emitir".
  bool get puedeEmitir =>
      canEdit &&
      validar().isEmpty &&
      _ubicacion != null &&
      !_calculando &&
      _calculo != null &&
      _calculo!.subtotalCents != null &&
      _calculo!.itbisCents != null &&
      _calculo!.totalCents != null &&
      _calculo?.validaParaEmitir != false;

  // ------------------------------------------------------------------
  // Cálculo con el servidor
  // ------------------------------------------------------------------

  Future<void> calcular() async {
    if (!canEdit || _calculando || _tipo == null || _items.isEmpty) return;
    final revision = ++_draftRevision;
    _calculando = true;
    _calculoError = null;
    _notify();
    try {
      final result = await _gateway.calcular(_buildRequest(includeUid: false));
      if (revision == _draftRevision) _calculo = result;
    } on ApiException catch (e) {
      if (revision == _draftRevision && !e.isCancelled) {
        _calculo = null;
        _calculoError = e.message;
      }
    } finally {
      _calculando = false;
      _notify();
    }
  }

  // ------------------------------------------------------------------
  // Ubicación real
  // ------------------------------------------------------------------

  Future<void> obtenerUbicacion() async {
    if (_buscandoUbicacion) return;
    _buscandoUbicacion = true;
    _problemaUbicacion = null;
    _notify();
    final result = await _location.current();
    _buscandoUbicacion = false;
    switch (result) {
      case LocationFound(:final latitud, :final longitud, :final lugar):
        _ubicacion = (latitud: latitud, longitud: longitud, lugar: lugar);
      default:
        _ubicacion = null;
        _problemaUbicacion = result;
    }
    _notify();
  }

  Future<void> abrirAjustesUbicacion() => switch (_problemaUbicacion) {
    LocationDenied() => _location.openAppSettings(),
    _ => _location.openLocationSettings(),
  };

  // ------------------------------------------------------------------
  // Emisión
  // ------------------------------------------------------------------

  /// Emite la factura. Seguro ante doble toque: solo un envío a la vez.
  ///
  /// Si el resultado es incierto, conserva el mismo `uid`; al volver a
  /// llamar se reenvía con ese identificador para que el servidor no duplique.
  Future<void> emitir() async {
    final canSend =
        _phase == EmissionPhase.editing || _phase == EmissionPhase.uncertain;
    if (!canSend) return;
    final problems = validar();
    if (problems.isNotEmpty) {
      _errorMessage = problems.first;
      _notify();
      return;
    }
    if (_ubicacion == null) {
      _errorMessage = 'Obtén tu ubicación antes de emitir.';
      _notify();
      return;
    }

    if (_phase == EmissionPhase.editing && !puedeEmitir) {
      _errorMessage =
          'Calcula y valida los totales con el servidor antes de emitir.';
      _notify();
      return;
    }

    _uid ??= _uidFactory();
    _phase = EmissionPhase.emitting;
    _errorMessage = null;
    _notify();

    try {
      final receipt = await _gateway.emitir(_buildRequest());
      _receipt = receipt;
      _phase = EmissionPhase.tracking;
      _notify();
      unawaited(_track(receipt.id));
    } on ApiException catch (e) {
      if (_disposed) return;
      final status = e.statusCode;
      final uncertain = e.isCancelled || status == null || status >= 500;
      if (uncertain) {
        _phase = EmissionPhase.uncertain;
        _errorMessage =
            'No se pudo confirmar si la factura fue emitida. No la crees '
            'otra vez: reintenta con el mismo identificador o revisa '
            '"Mis facturas".';
      } else {
        // El servidor respondió con rechazo: no se creó nada.
        _phase = EmissionPhase.editing;
        _uid = null;
        _errorMessage = e.message;
      }
      _notify();
    } catch (_) {
      _phase = EmissionPhase.uncertain;
      _errorMessage =
          'No se pudo confirmar si la factura fue emitida. Revisa '
          '"Mis facturas" antes de reintentar.';
      _notify();
    }
  }

  /// Abandona un intento incierto y deja editar de nuevo con un `uid` nuevo.
  ///
  /// Solo debe usarse tras comprobar en "Mis facturas" que no se emitió.
  void descartarIntentoIncierto() {
    if (_phase != EmissionPhase.uncertain) return;
    _uid = null;
    _errorMessage = null;
    _phase = EmissionPhase.editing;
    _notify();
  }

  /// Limpia todo para una factura nueva.
  void reiniciar() {
    if (_phase == EmissionPhase.emitting) return;
    _trackGeneration++;
    _tipo = null;
    _cliente = null;
    _items.clear();
    _calculo = null;
    _calculoError = null;
    _calculando = false;
    _draftRevision++;
    _uid = null;
    _errorMessage = null;
    _receipt = null;
    _status = null;
    _statusError = null;
    _trackingPaused = false;
    _phase = EmissionPhase.editing;
    _notify();
  }

  EmissionRequest _buildRequest({bool includeUid = true}) => EmissionRequest(
    tipo: _tipo!,
    items: List.of(_items),
    clienteId: _cliente?.id,
    latitud: _ubicacion?.latitud,
    longitud: _ubicacion?.longitud,
    uid: includeUid ? _uid : null,
  );

  // ------------------------------------------------------------------
  // Seguimiento del estado DGII
  // ------------------------------------------------------------------

  /// Reanuda el seguimiento si se pausó por tiempo o por errores.
  void reanudarSeguimiento() {
    final id = _receipt?.id;
    if (_phase != EmissionPhase.tracking || id == null) return;
    unawaited(_track(id));
  }

  Future<void> _track(String id) async {
    final generation = ++_trackGeneration;
    final deadline = DateTime.now().add(maxTracking);
    var failures = 0;
    _trackingPaused = false;
    _statusError = null;
    _notify();

    bool active() => !_disposed && generation == _trackGeneration;

    while (active()) {
      try {
        final result = await _gateway.estado(id);
        if (!active()) return;
        _status = result;
        _statusError = null;
        failures = 0;
        if (result.esFinal) {
          _phase = EmissionPhase.finished;
          _notify();
          return;
        }
        _notify();
      } on ApiException catch (e) {
        if (!active()) return;
        // 401: AuthController cierra la sesión y la app vuelve al login.
        if (e.statusCode == 401) return;
        _statusError = e.message;
        if (e.statusCode == 429) {
          _notify();
          await Future<void>.delayed(Duration(seconds: e.retryAfter ?? 10));
          continue;
        }
        failures++;
        if (failures >= 3) {
          _trackingPaused = true;
          _notify();
          return;
        }
        _notify();
      }
      if (DateTime.now().isAfter(deadline)) {
        _trackingPaused = true;
        _notify();
        return;
      }
      await Future<void>.delayed(pollInterval);
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _trackGeneration++; // cancela el seguimiento en curso
    super.dispose();
  }

  static String _randomUid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // versión 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }
}
