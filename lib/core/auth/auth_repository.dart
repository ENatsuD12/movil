import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../api/api_client.dart';
import 'auth_session.dart';

export 'auth_session.dart';

abstract interface class AuthGateway {
  Future<AuthResult?> restoreSession();
  Future<AuthResult> login(String email, String password);
  Future<AuthResult?> register({
    required String name,
    required String email,
    required String password,
  });
  Future<void> sendPasswordReset(String email);
  Future<void> logout();
  Future<void> clearSession();
}

class AuthRepository implements AuthGateway {
  AuthRepository(this._api, {FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'posly_access_token';
  static const _sessionKey = 'posly_session';
  static const _deviceName = 'posly-movil';

  final ApiClient _api;
  final FlutterSecureStorage _storage;
  String? _token;

  @override
  Future<AuthResult?> restoreSession() async {
    final String? token;
    try {
      token = await _storage.read(key: _tokenKey);
    } on PlatformException {
      throw const ApiException(
        'No se pudo acceder al almacenamiento seguro del dispositivo.',
      );
    }
    if (token == null || token.isEmpty) return null;
    _token = token;

    AuthResult? cached;
    try {
      final raw = await _storage.read(key: _sessionKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          cached = AuthResult.fromJson(decoded).copyWith(token: token);
        }
      }
    } on PlatformException {
      cached = null;
    } on FormatException {
      cached = null;
    }

    if (cached != null) {
      _applyContext(cached);
      return cached;
    }
    return AuthResult(token: token);
  }

  @override
  Future<AuthResult> login(String email, String password) async {
    final response = await _api.request(
      'POST',
      'auth/login',
      auth: false,
      body: {'email': email, 'password': password, 'device_name': _deviceName},
    );
    final result = _readResult(response.data);
    if (result == null) {
      throw const ApiException(
        'La respuesta de autenticación no incluyó un token de acceso.',
      );
    }
    final enriched = await _loadContext(result);
    await _saveSession(enriched);
    return enriched;
  }

  @override
  Future<AuthResult?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    // El backend v1 solo expone login/logout/me. El alta de usuarios se hace
    // desde la web (F-10/F-11) o la aprovisiona un administrador.
    throw const ApiException(
      'La creación de cuenta se realiza desde la web de PoSly o con tu '
      'administrador.',
    );
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    // La recuperación de contraseña sigue como bloqueo de F-01 y no tiene
    // endpoint en la API v1.
    throw const ApiException(
      'La recuperación de contraseña se realiza desde la web de PoSly o con '
      'tu administrador.',
    );
  }

  @override
  Future<void> logout() async {
    final token = _token;
    await clearSession();
    if (token == null) return;
    try {
      await _api.request(
        'POST',
        'auth/logout',
        token: token,
        notifyUnauthorized: false,
      );
    } on ApiException {
      // La sesión local ya se borró; si el token estaba vencido no hay nada
      // más que revocar desde el dispositivo.
    }
  }

  @override
  Future<void> clearSession() async {
    _token = null;
    _api.context.clear();
    try {
      await _storage.delete(key: _tokenKey);
      await _storage.delete(key: _sessionKey);
    } on PlatformException {
      throw const ApiException(
        'No se pudo borrar la sesión del almacenamiento seguro.',
      );
    }
  }

  Future<AuthResult> _loadContext(AuthResult result) async {
    if (result.activeBusinessId == null) return result;

    _applyContext(result);
    try {
      final response = await _api.request(
        'GET',
        'auth/me',
        token: result.token,
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) return result;

      final context = data['context'];
      if (context is! Map<String, dynamic>) return result;

      final rawPermissions = context['permissions'];
      final permissions = rawPermissions is List
          ? {
              for (final permission in rawPermissions)
                if (permission is String) permission,
            }
          : result.permissions;

      return result.copyWith(permissions: permissions);
    } on ApiException {
      // Si el contexto falla, el login sigue siendo válido y el backend
      // seguirá autorizando cada endpoint. La próxima petición puede
      // reintentar la carga de permisos.
      return result;
    }
  }

  void _applyContext(AuthResult result) {
    _api.context.businessId = result.activeBusinessId;
    _api.context.branchId = result.activeBranchId;
  }

  Future<void> _saveSession(AuthResult result) async {
    try {
      await _storage.write(key: _tokenKey, value: result.token);
      await _storage.write(
        key: _sessionKey,
        value: jsonEncode(result.toJson()),
      );
    } on PlatformException {
      throw const ApiException(
        'No se pudo guardar la sesión en el almacenamiento seguro.',
      );
    }
    _token = result.token;
    _applyContext(result);
  }

  AuthResult? _readResult(dynamic response) {
    final payload =
        response is Map<String, dynamic> &&
            response['data'] is Map<String, dynamic>
        ? response['data'] as Map<String, dynamic>
        : response;
    if (payload is! Map<String, dynamic>) return null;

    final token = payload['token'] ?? payload['access_token'];
    if (token is! String || token.isEmpty) return null;

    final user = payload['user'] is Map<String, dynamic>
        ? PoslyUser.fromJson(payload['user'] as Map<String, dynamic>)
        : null;

    final memberships = payload['memberships'] is List
        ? [
            for (final membership in payload['memberships'] as List)
              if (membership is Map<String, dynamic>)
                PoslyMembership.fromJson(membership),
          ]
        : const <PoslyMembership>[];

    final firstMembership = memberships.isEmpty ? null : memberships.first;
    final firstBranch =
        firstMembership == null || firstMembership.branches.isEmpty
        ? null
        : firstMembership.branches.first;

    return AuthResult(
      token: token,
      tokenType: payload['token_type'] is String
          ? payload['token_type'] as String
          : 'Bearer',
      name:
          user?.name ??
          (payload['name'] is String ? payload['name'] as String : null),
      user: user,
      memberships: memberships,
      activeBusinessId: firstMembership?.business?.id,
      activeBranchId: firstBranch?.id,
    );
  }
}
