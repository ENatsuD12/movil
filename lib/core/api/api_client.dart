import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

/// Error uniforme de la API. Laravel devuelve `errors[]` con `code`,
/// `message`, `field`, `details`, `retryable` y `meta.trace_id`.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.code,
    this.field,
    this.retryable = false,
    this.traceId,
    this.statusCode,
    this.details,
  });

  final String message;
  final String? code;
  final String? field;
  final bool retryable;
  final String? traceId;
  final int? statusCode;
  final Map<String, dynamic>? details;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Contexto multi-tenant que viaja en las cabeceras de cada petición.
/// Se comparte con el cliente HTTP para no repetirlo en cada pantalla.
class ApiContext {
  String? businessId;
  String? branchId;
  String? deviceKey;

  void clear() {
    businessId = null;
    branchId = null;
    deviceKey = null;
  }
}

class ApiResult {
  const ApiResult({required this.data, this.meta, this.raw});

  final dynamic data;
  final Map<String, dynamic>? meta;
  final Map<String, dynamic>? raw;
}

class ApiClient {
  ApiClient({
    http.Client? client,
    String? baseUrl,
    ApiContext? context,
    this.onUnauthorized,
    this.requireHttps = kReleaseMode,
  }) : _client = client ?? http.Client(),
       _baseUrlOverride = baseUrl,
       context = context ?? ApiContext();

  static const _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const _uuid = Uuid();
  static const _timeout = Duration(seconds: 20);

  final http.Client _client;
  final String? _baseUrlOverride;
  final ApiContext context;

  /// En builds de release solo se permite HTTPS.
  final bool requireHttps;

  /// Se invoca una sola vez cuando la API responde 401 en una petición
  /// autenticada, para que la app limpie la sesión y vuelva al login.
  void Function()? onUnauthorized;

  /// Estado de la última petición: `true` si el servidor respondió (aunque
  /// fuera 4xx/5xx) y `false` si hubo fallo de red o timeout.
  final ValueNotifier<bool> isOnline = ValueNotifier(true);

  String get baseUrl {
    final raw = (_baseUrlOverride ?? _envBaseUrl).trim().replaceFirst(
      RegExp(r'/+$'),
      '',
    );
    if (raw.isEmpty) return '';
    return raw.contains('/api/') ? raw : '$raw/api/v1';
  }

  Future<dynamic> getJson(
    String path, {
    String? token,
    bool auth = true,
  }) async {
    final result = await request('GET', path, token: token, auth: auth);
    return result.data;
  }

  Future<dynamic> postJson(
    String path, {
    Map<String, Object?> body = const {},
    String? token,
    bool auth = true,
    String? idempotencyKey,
  }) async {
    final result = await request(
      'POST',
      path,
      body: body,
      token: token,
      auth: auth,
      idempotencyKey: idempotencyKey,
    );
    return result.data;
  }

  Future<dynamic> putJson(
    String path, {
    Map<String, Object?> body = const {},
    String? token,
    String? idempotencyKey,
  }) async {
    final result = await request(
      'PUT',
      path,
      body: body,
      token: token,
      idempotencyKey: idempotencyKey,
    );
    return result.data;
  }

  Future<dynamic> patchJson(
    String path, {
    Map<String, Object?> body = const {},
    String? token,
    String? idempotencyKey,
  }) async {
    final result = await request(
      'PATCH',
      path,
      body: body,
      token: token,
      idempotencyKey: idempotencyKey,
    );
    return result.data;
  }

  Future<dynamic> deleteJson(
    String path, {
    Map<String, Object?>? body,
    String? token,
    String? idempotencyKey,
  }) async {
    final result = await request(
      'DELETE',
      path,
      body: body,
      token: token,
      idempotencyKey: idempotencyKey,
    );
    return result.data;
  }

  Future<ApiResult> uploadFile(
    String path, {
    required List<int> bytes,
    required String filename,
    String field = 'photo',
    String? token,
    String? idempotencyKey,
    ApiContext? contextOverride,
  }) async {
    final base = baseUrl;
    if (base.isEmpty) {
      throw const ApiException(
        'Configura API_BASE_URL para conectar con el backend Laravel.',
      );
    }

    final uri = Uri.parse('$base/${path.replaceFirst(RegExp(r'^/+'), '')}');
    if (requireHttps && uri.scheme != 'https') {
      throw const ApiException(
        'La app de producción requiere una conexión HTTPS.',
      );
    }
    final activeContext = contextOverride ?? context;
    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll({
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
        if (activeContext.businessId != null)
          'X-Business-Id': activeContext.businessId!,
        if (activeContext.branchId != null)
          'X-Branch-Id': activeContext.branchId!,
        if (activeContext.deviceKey != null)
          'X-Device-Key': activeContext.deviceKey!,
        'X-Idempotency-Key': ?idempotencyKey,
      })
      ..files.add(
        http.MultipartFile.fromBytes(field, bytes, filename: filename),
      );

    try {
      final streamed = await _client.send(request).timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      isOnline.value = true;

      final dynamic decoded;
      if (response.body.isEmpty) {
        decoded = null;
      } else {
        try {
          decoded = jsonDecode(response.body);
        } on FormatException {
          throw ApiException(
            'El servidor respondió con un formato que no es JSON.',
            statusCode: response.statusCode,
          );
        }
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        if (response.statusCode == 401) onUnauthorized?.call();
        throw _exceptionFrom(decoded, response.statusCode);
      }

      if (decoded is Map<String, dynamic>) {
        final meta = decoded['meta'];
        return ApiResult(
          data: decoded.containsKey('data') ? decoded['data'] : decoded,
          meta: meta is Map<String, dynamic> ? meta : null,
          raw: decoded,
        );
      }
      return ApiResult(data: decoded);
    } on http.ClientException {
      isOnline.value = false;
      throw const ApiException(
        'No se pudo conectar con el servidor. Revisa la URL y tu conexión.',
      );
    } on TimeoutException {
      isOnline.value = false;
      throw const ApiException(
        'La solicitud tardó demasiado. Intenta de nuevo.',
      );
    }
  }

  Future<ApiResult> request(
    String method,
    String path, {
    Map<String, Object?>? body,
    String? token,
    bool auth = true,
    String? idempotencyKey,
    Map<String, String>? extraHeaders,
    bool notifyUnauthorized = true,
    ApiContext? contextOverride,
  }) async {
    final base = baseUrl;
    if (base.isEmpty) {
      throw const ApiException(
        'Configura API_BASE_URL para conectar con el backend Laravel.',
      );
    }

    late final Uri uri;
    try {
      uri = Uri.parse('$base/${path.replaceFirst(RegExp(r'^/+'), '')}');
      if (!uri.hasScheme || (uri.scheme != 'https' && uri.scheme != 'http')) {
        throw const FormatException();
      }
    } on FormatException {
      throw const ApiException(
        'API_BASE_URL debe ser una URL HTTP o HTTPS válida.',
      );
    }

    if (requireHttps && uri.scheme != 'https') {
      throw const ApiException(
        'La app de producción requiere una conexión HTTPS.',
      );
    }

    final isWrite = method != 'GET';
    final effectiveIdempotencyKey =
        idempotencyKey ?? (isWrite ? _uuid.v4() : null);
    final activeContext = contextOverride ?? context;

    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (auth && token != null) 'Authorization': 'Bearer $token',
      if (activeContext.businessId != null)
        'X-Business-Id': activeContext.businessId!,
      if (activeContext.branchId != null)
        'X-Branch-Id': activeContext.branchId!,
      if (activeContext.deviceKey != null)
        'X-Device-Key': activeContext.deviceKey!,
      'X-Idempotency-Key': ?effectiveIdempotencyKey,
      ...?extraHeaders,
    };

    try {
      final response = await _send(
        method,
        uri,
        headers,
        body,
      ).timeout(_timeout);
      isOnline.value = true;

      final dynamic decoded;
      if (response.body.isEmpty) {
        decoded = null;
      } else {
        try {
          decoded = jsonDecode(response.body);
        } on FormatException {
          throw ApiException(
            'El servidor respondió con un formato que no es JSON.',
            statusCode: response.statusCode,
          );
        }
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        if (response.statusCode == 401 && auth && notifyUnauthorized) {
          onUnauthorized?.call();
        }
        throw _exceptionFrom(decoded, response.statusCode);
      }

      if (decoded is Map<String, dynamic>) {
        final meta = decoded['meta'];
        return ApiResult(
          data: decoded.containsKey('data') ? decoded['data'] : decoded,
          meta: meta is Map<String, dynamic> ? meta : null,
          raw: decoded,
        );
      }
      return ApiResult(data: decoded);
    } on http.ClientException {
      isOnline.value = false;
      throw const ApiException(
        'No se pudo conectar con el servidor. Revisa la URL y tu conexión.',
      );
    } on TimeoutException {
      isOnline.value = false;
      throw const ApiException(
        'La solicitud tardó demasiado. Intenta de nuevo.',
      );
    }
  }

  Future<http.Response> _send(
    String method,
    Uri uri,
    Map<String, String> headers,
    Map<String, Object?>? body,
  ) {
    final encoded = body == null ? null : jsonEncode(body);
    return switch (method) {
      'GET' => _client.get(uri, headers: headers),
      'DELETE' => _client.delete(uri, headers: headers, body: encoded),
      'PUT' => _client.put(uri, headers: headers, body: encoded),
      'PATCH' => _client.patch(uri, headers: headers, body: encoded),
      _ => _client.post(uri, headers: headers, body: encoded),
    };
  }

  ApiException _exceptionFrom(dynamic decoded, int statusCode) {
    String? traceId;
    if (decoded is Map<String, dynamic>) {
      final meta = decoded['meta'];
      if (meta is Map<String, dynamic>) {
        final trace = meta['trace_id'];
        if (trace is String && trace.isNotEmpty) traceId = trace;
      }

      final errors = decoded['errors'];
      if (errors is List && errors.isNotEmpty && errors.first is Map) {
        final error = errors.first as Map;
        final details = error['details'];
        final message = error['message'];
        return ApiException(
          message is String && message.trim().isNotEmpty
              ? message
              : 'La solicitud falló (HTTP $statusCode).',
          code: error['code'] is String ? error['code'] as String : null,
          field: error['field'] is String ? error['field'] as String : null,
          retryable: error['retryable'] == true,
          traceId: traceId,
          statusCode: statusCode,
          details: details is Map<String, dynamic> ? details : null,
        );
      }

      final message = decoded['message'];
      if (message is String && message.trim().isNotEmpty) {
        return ApiException(message, statusCode: statusCode, traceId: traceId);
      }
    }
    return ApiException(
      'La solicitud falló (HTTP $statusCode).',
      statusCode: statusCode,
      traceId: traceId,
    );
  }
}
