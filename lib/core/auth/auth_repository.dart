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
  Future<AuthResult> selectContext({
    required String businessId,
    required String branchId,
  });
  Future<List<PoslyBranch>> branchesForBusiness(String businessId);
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
  AuthResult? _session;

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
      _session = cached;
      _applyContext(cached);
      return cached;
    }
    final session = AuthResult(token: token);
    _session = session;
    return session;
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
  Future<List<PoslyBranch>> branchesForBusiness(String businessId) async {
    final current = _session;
    if (current == null) {
      throw const ApiException('No hay una sesión activa.');
    }
    return _fetchBranches(businessId, current.token);
  }

  Future<List<PoslyBranch>> _fetchBranches(
    String businessId,
    String token,
  ) async {
    final scopedContext = ApiContext()
      ..businessId = businessId
      ..deviceKey = _api.context.deviceKey;

    final response = await _api.request(
      'GET',
      'branches',
      token: token,
      contextOverride: scopedContext,
    );
    final data = response.data;
    if (data is! List) return const <PoslyBranch>[];
    return [
      for (final branch in data)
        if (branch is Map<String, dynamic>) PoslyBranch.fromJson(branch),
    ];
  }

  List<PoslyMembership> _mergeBranches(
    List<PoslyMembership> memberships,
    String businessId,
    List<PoslyBranch> branches,
  ) {
    if (branches.isEmpty) return memberships;
    return [
      for (final membership in memberships)
        if (membership.business?.id == businessId)
          PoslyMembership(
            id: membership.id,
            type: membership.type,
            business: membership.business,
            branches: branches,
          )
        else
          membership,
    ];
  }

  @override
  Future<AuthResult> selectContext({
    required String businessId,
    required String branchId,
  }) async {
    final current = _session;
    if (current == null) {
      throw const ApiException('No hay una sesión activa.');
    }

    final previousBusiness = _api.context.businessId;
    final previousBranch = _api.context.branchId;
    _api.context.businessId = businessId;
    _api.context.branchId = branchId;

    try {
      final response = await _api.request(
        'GET',
        'auth/me',
        token: current.token,
      );
      final data = response.data;

      var updated = current.copyWith(
        activeBusinessId: businessId,
        activeBranchId: branchId,
      );

      if (data is Map<String, dynamic>) {
        final user = data['user'] is Map<String, dynamic>
            ? PoslyUser.fromJson(data['user'] as Map<String, dynamic>)
            : current.user;

        final memberships = data['memberships'] is List
            ? [
                for (final membership in data['memberships'] as List)
                  if (membership is Map<String, dynamic>)
                    PoslyMembership.fromJson(membership),
              ]
            : current.memberships;

        var resolvedMemberships = memberships;
        try {
          final branches = await _fetchBranches(businessId, current.token);
          resolvedMemberships = _mergeBranches(
            memberships,
            businessId,
            branches,
          );
        } on ApiException {
          resolvedMemberships = memberships;
        }

        var permissions = current.permissions;
        final context = data['context'];
        if (context is Map<String, dynamic>) {
          final rawPermissions = context['permissions'];
          if (rawPermissions is List) {
            permissions = {
              for (final permission in rawPermissions)
                if (permission is String) permission,
            };
          }
        }

        updated = current.copyWith(
          user: user,
          memberships: resolvedMemberships,
          permissions: permissions,
          activeBusinessId: businessId,
          activeBranchId: branchId,
        );
      }

      await _saveSession(updated);
      return updated;
    } on ApiException catch (error) {
      if (!error.isUnauthorized) {
        _api.context.businessId = previousBusiness;
        _api.context.branchId = previousBranch;
      }
      rethrow;
    }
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
    _session = null;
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
    var enriched = result;

    try {
      final response = await _api.request(
        'GET',
        'auth/me',
        token: result.token,
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final context = data['context'];
        if (context is Map<String, dynamic>) {
          final rawPermissions = context['permissions'];
          if (rawPermissions is List) {
            enriched = enriched.copyWith(
              permissions: {
                for (final permission in rawPermissions)
                  if (permission is String) permission,
              },
            );
          }
        }
      }
    } on ApiException {
      // Si el contexto falla, el login sigue siendo válido y el backend
      // seguirá autorizando cada endpoint.
    }

    try {
      final branches = await _fetchBranches(
        result.activeBusinessId!,
        result.token,
      );
      enriched = enriched.copyWith(
        memberships: _mergeBranches(
          enriched.memberships,
          result.activeBusinessId!,
          branches,
        ),
        activeBranchId: enriched.activeBranchId ??
            (branches.isNotEmpty ? branches.first.id : null),
      );
    } on ApiException {
      // Si /branches falla, se conservan las sucursales del login.
    }

    return enriched;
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
    _session = result;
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
