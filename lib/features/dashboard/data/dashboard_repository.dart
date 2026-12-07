import '../../../core/network/api_exception.dart';
import '../../auth/data/auth_controller.dart';
import '../domain/estadisticas.dart';

class DashboardRepository {
  DashboardRepository(this._auth);

  final AuthController _auth;

  Future<Estadisticas> obtenerEstadisticas() async {
    final data = await _auth.authenticatedRequest('GET', '/estadisticas');

    if (data['ok'] != true) {
      throw const ApiException(
        'La respuesta del servidor no indicó éxito al consultar las estadísticas.',
      );
    }

    return Estadisticas.fromJson(data);
  }
}
