import 'dart:async';
import 'dart:ui' show Locale;

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Resultado de pedir la ubicación del teléfono.
sealed class LocationResult {
  const LocationResult();
}

final class LocationFound extends LocationResult {
  const LocationFound(this.latitud, this.longitud, {this.lugar});

  final double latitud;
  final double longitud;

  /// Dirección legible (calle, sector, provincia); `null` si no se resolvió.
  final String? lugar;
}

/// Texto corto del lugar: calle, sector/ciudad y provincia, sin repetidos.
String? describirLugar(Placemark p) {
  final partes = <String>[];
  for (final parte in [
    p.street,
    p.subLocality,
    p.locality,
    p.administrativeArea,
  ]) {
    final texto = parte?.trim() ?? '';
    if (texto.isNotEmpty && !partes.contains(texto)) partes.add(texto);
  }
  return partes.isEmpty ? null : partes.join(', ');
}

/// El usuario negó el permiso. [permanent] indica "no volver a preguntar".
final class LocationDenied extends LocationResult {
  const LocationDenied({this.permanent = false});

  final bool permanent;
}

/// El GPS del teléfono está apagado.
final class LocationServiceDisabled extends LocationResult {
  const LocationServiceDisabled();
}

final class LocationUnavailable extends LocationResult {
  const LocationUnavailable(this.message);

  final String message;
}

abstract interface class LocationService {
  Future<LocationResult> current();
  Future<void> openAppSettings();
  Future<void> openLocationSettings();
}

/// Ubicación real del dispositivo mediante `geolocator`.
class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<LocationResult> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationServiceDisabled();
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const LocationDenied();
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationDenied(permanent: true);
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return LocationFound(
        position.latitude,
        position.longitude,
        lugar: await _lugar(position.latitude, position.longitude),
      );
    } on TimeoutException {
      return const LocationUnavailable(
        'No se obtuvo la ubicación a tiempo. Sal a un lugar abierto e inténtalo de nuevo.',
      );
    } catch (_) {
      return const LocationUnavailable(
        'No fue posible obtener la ubicación del teléfono.',
      );
    }
  }

  /// La dirección es solo para mostrar: si falla, se muestran coordenadas.
  Future<String?> _lugar(double latitud, double longitud) async {
    try {
      final marcas = await Geocoding(locale: const Locale('es', 'DO'))
          .placemarkFromCoordinates(latitud, longitud)
          .timeout(const Duration(seconds: 8));
      return marcas.isEmpty ? null : describirLugar(marcas.first);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }

  @override
  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }
}
