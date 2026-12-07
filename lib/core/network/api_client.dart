import 'package:dio/dio.dart';

import 'api_exception.dart';

/// Single transport for the course API. Callers choose the credential explicitly.
class ApiClient {
  ApiClient({required String baseUrl, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 20),
            ),
          );
  final Dio _dio;
  Future<void> Function(String token)? onUnauthorized;

  /// Base de la API; permite resolver rutas relativas y comprobar el origen.
  Uri get baseUri => Uri.parse(_dio.options.baseUrl);

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    required String credential,
    bool authenticated = false,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
  }) => _execute(
    credential: credential,
    authenticated: authenticated,
    send: () => _dio.request<dynamic>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: Options(method: method, headers: {'Authorization': credential}),
    ),
  );

  /// Sube un archivo como `multipart/form-data`, con campos opcionales.
  ///
  /// No reintenta: una subida incierta debe decidirla quien llama.
  Future<Map<String, dynamic>> upload(
    String path, {
    required String credential,
    required String fieldName,
    required String filePath,
    required String fileName,
    required String mimeType,
    Map<String, String>? fields,
    bool authenticated = false,
    void Function(int sent, int total)? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    if (fields?.containsKey(fieldName) ?? false) {
      throw ArgumentError.value(
        fieldName,
        'fieldName',
        'El campo del archivo no puede repetirse en fields.',
      );
    }
    final form = FormData.fromMap({
      ...?fields,
      fieldName: await MultipartFile.fromFile(
        filePath,
        filename: fileName,
        contentType: DioMediaType.parse(mimeType),
      ),
    });
    return _execute(
      credential: credential,
      authenticated: authenticated,
      send: () => _dio.post<dynamic>(
        path,
        data: form,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        options: Options(
          headers: {'Authorization': credential},
          sendTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 30),
        ),
      ),
    );
  }

  Future<Map<String, dynamic>> _execute({
    required String credential,
    required bool authenticated,
    required Future<Response<dynamic>> Function() send,
  }) async {
    try {
      final response = await send();
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const ApiException(
          'La respuesta del servidor no tiene el formato esperado.',
        );
      }
      if (body['ok'] == false) {
        throw ApiException(
          body['error']?.toString() ?? 'La solicitud no pudo completarse.',
          statusCode: response.statusCode,
        );
      }
      return body;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw const ApiException(
          'La operación fue cancelada.',
          isCancelled: true,
        );
      }
      if (e.response?.statusCode == 401 &&
          authenticated &&
          onUnauthorized != null) {
        await onUnauthorized!(credential);
      }
      final body = e.response?.data;
      final message = body is Map ? body['error']?.toString() : null;
      final delay =
          int.tryParse(e.response?.headers.value('retry-after') ?? '') ??
          (body is Map ? int.tryParse('${body['reintentar_en']}') : null);
      final status = e.response?.statusCode;
      throw ApiException(
        status == 429
            ? 'Demasiadas solicitudes. Espera ${delay == null ? 'un momento' : '$delay segundos'} antes de intentarlo de nuevo.'
            : (message ??
                  (status == 401
                      ? 'Credenciales incorrectas o sesión vencida.'
                      : 'No fue posible conectar con el servidor.')),
        statusCode: status,
        retryAfter: delay,
      );
    }
  }

  Future<List<int>> downloadBytes(
    String path, {
    required String credential,
  }) async {
    try {
      final response = await _dio.get<List<int>>(
        path,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'Authorization': credential},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw const ApiException('No se recibieron datos del archivo PDF.');
      }
      return data;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401 && onUnauthorized != null) {
        await onUnauthorized!(credential);
      }
      final body = e.response?.data;
      final message = body is Map ? body['error']?.toString() : null;
      final delay =
          int.tryParse(e.response?.headers.value('retry-after') ?? '') ??
          (body is Map ? int.tryParse('${body['reintentar_en']}') : null);
      final status = e.response?.statusCode;
      throw ApiException(
        status == 429
            ? 'Demasiadas solicitudes. Espera ${delay == null ? 'un momento' : '$delay segundos'} antes de intentarlo de nuevo.'
            : (message ??
                  (status == 401
                      ? 'Credenciales incorrectas o sesión vencida.'
                      : 'No fue posible conectar con el servidor.')),
        statusCode: status,
        retryAfter: delay,
      );
    }
  }
}
