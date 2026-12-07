import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'session_store.dart';

class AuthController extends ChangeNotifier {
  AuthController({
    required this.api,
    required this.store,
    required this.enrollment,
  }) {
    api.onUnauthorized = (token) async {
      if (_token == token) {
        await _clear();
      }
    };
  }

  final ApiClient api;
  final SessionStore store;
  final String enrollment;

  String? _token;
  bool initializing = true;
  bool mustChangePassword = false;

  bool get signedIn => _token != null;

  String get _matricula {
    if (enrollment.trim().isEmpty) {
      throw const ApiException(
        'Falta configurar CAPTAIN_ENROLLMENT al iniciar la aplicación.',
      );
    }
    return enrollment.trim();
  }

  String get _sessionToken =>
      _token ?? (throw const ApiException('Inicia sesión para continuar.'));

  Future<void> restore() async {
    try {
      final saved = await store.read();
      final token = saved?['token'];
      final expires = DateTime.tryParse(saved?['expira']?.toString() ?? '');

      if (token is String &&
          token.isNotEmpty &&
          expires != null &&
          expires.isAfter(DateTime.now())) {
        _token = token;
        mustChangePassword = saved?['debeCambiarClave'] == true;

        // Preserve a saved session during network outages; only authenticated 401 clears it.
        try {
          await api.request(
            'GET',
            '/auth/me',
            credential: token,
            authenticated: true,
          );
        } on ApiException catch (e) {
          if (e.statusCode != 401) rethrow;
        }
      } else {
        await store.clear();
      }
    } finally {
      initializing = false;
      notifyListeners();
    }
  }

  /// Shared entry point for calls that require the current authenticated token.
  Future<Map<String, dynamic>> authenticatedRequest(
    String method,
    String path, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
  }) => api.request(
    method,
    path,
    credential: _sessionToken,
    authenticated: true,
    data: data,
    queryParameters: queryParameters,
  );

  /// Descarga archivos protegidos con el token de la sesión actual.
  Future<List<int>> downloadBytes(String path) =>
      api.downloadBytes(path, credential: _sessionToken);

  /// La consulta de RNC usa la matrícula según Swagger, no el token de sesión.
  /// Entry point for operations authenticated with the configured enrollment.
  Future<Map<String, dynamic>> enrollmentRequest(
    String method,
    String path, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
  }) => api.request(
    method,
    path,
    credential: _matricula,
    data: data,
    queryParameters: queryParameters,
  );

  /// Sube un archivo (multipart) con el token de la sesión actual.
  Future<Map<String, dynamic>> authenticatedUpload(
    String path, {
    required String fieldName,
    required String filePath,
    required String fileName,
    required String mimeType,
    Map<String, String>? fields,
    void Function(int sent, int total)? onSendProgress,
    CancelToken? cancelToken,
  }) => api.upload(
    path,
    credential: _sessionToken,
    authenticated: true,
    fieldName: fieldName,
    filePath: filePath,
    fileName: fileName,
    mimeType: mimeType,
    fields: fields,
    onSendProgress: onSendProgress,
    cancelToken: cancelToken,
  );

  Future<void> login(String email, String password) async {
    final result = await api.request(
      'POST',
      '/auth/login',
      credential: _matricula,
      data: {'correo': email, 'clave': password},
    );

    final token = result['token'];
    final expires = DateTime.tryParse(result['expira']?.toString() ?? '');

    if (token is! String ||
        token.isEmpty ||
        expires == null ||
        !expires.isAfter(DateTime.now()) ||
        result['debe_cambiar_clave'] is! bool) {
      throw const ApiException(
        'La respuesta de inicio de sesión está incompleta.',
      );
    }

    final force = result['debe_cambiar_clave'] as bool;

    await store.write({
      'token': token,
      'expira': expires.toIso8601String(),
      'debeCambiarClave': force,
    });

    _token = token;
    mustChangePassword = force;
    notifyListeners();
  }

  Future<void> register(
    String email,
    String name,
    String surname,
    String password,
  ) async => api.request(
    'POST',
    '/usuarios',
    credential: _matricula,
    data: {
      'correo': email,
      'nombre': name,
      'apellido': surname,
      'clave': password,
    },
  );

  Future<String> reset(String email) async {
    final r = await api.request(
      'POST',
      '/auth/reset',
      credential: _matricula,
      data: {'correo': email},
    );

    final temporary = r['clave_temporal'];

    if (temporary is! String || temporary.isEmpty) {
      throw const ApiException('La respuesta no incluye la clave temporal.');
    }

    return temporary;
  }

  Future<void> changePassword(String current, String next) async {
    final token = _sessionToken;

    await api.request(
      'POST',
      '/auth/cambiar-clave',
      credential: token,
      authenticated: true,
      data: {if (!mustChangePassword) 'actual': current, 'nueva': next},
    );

    if (_token != token) return;

    // Persist before lifting the forced-change gate.
    final saved = await store.read();

    if (saved == null || saved['token'] != token) {
      throw const ApiException('No fue posible actualizar la sesión guardada.');
    }

    saved['debeCambiarClave'] = false;
    await store.write(saved);

    mustChangePassword = false;
    notifyListeners();
  }

  Future<void> logout() async {
    final token = _token;

    try {
      if (token != null) {
        await api.request(
          'POST',
          '/auth/logout',
          credential: token,
          authenticated: true,
        );
      }
    } finally {
      await _clear();
    }
  }

  Future<void> _clear() async {
    _token = null;
    mustChangePassword = false;

    try {
      await store.clear();
    } finally {
      notifyListeners();
    }
  }
}
