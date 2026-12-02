import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import 'auth_repository.dart';

class AuthController extends ChangeNotifier {
  AuthController(this._gateway);

  final AuthGateway _gateway;

  /// Se invoca una sola vez por evento cuando se cierra la sesión local
  /// (logout o 401), para borrar los datos sensibles guardados offline.
  Future<void> Function()? onSessionCleared;

  bool isInitializing = true;
  bool isBusy = false;
  bool isAuthenticated = false;
  bool isDemo = false;
  String? userName;
  String? errorMessage;
  String? _token;
  AuthResult? _session;

  String? get accessToken => _token;

  PoslyMembership? get activeMembership => _session?.activeMembership;

  PoslyBusiness? get activeBusiness => _session?.activeBusiness;

  PoslyBranch? get activeBranch => _session?.activeBranch;

  List<PoslyMembership> get memberships =>
      _session?.memberships ?? const <PoslyMembership>[];

  Set<String> get permissions => _session?.permissions ?? const <String>{};

  String get businessName => activeBusiness?.tradeName ?? 'Mi tienda';

  String get branchName => activeBranch?.name ?? 'Sucursal principal';

  String get contextLabel => '$businessName · $branchName';

  bool get hasMultipleContexts {
    if (memberships.length > 1) return true;
    return memberships.any((membership) => membership.branches.length > 1);
  }

  /// La UI puede ocultar acciones sin permiso, pero el backend siempre
  /// vuelve a autorizar cada endpoint (RD-PRM-02).
  bool can(String permission) => isDemo || permissions.contains(permission);

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  void enterDemoMode() {
    isDemo = true;
    isAuthenticated = true;
    userName = 'Demo';
    _token = null;
    _session = null;
    errorMessage = null;
    notifyListeners();
  }

  Future<void> restoreSession() async {
    try {
      final session = await _gateway.restoreSession();
      _setSession(session);
    } on ApiException catch (error) {
      errorMessage = error.message;
    } finally {
      isInitializing = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    return _run(() async {
      final session = await _gateway.login(email, password);
      _setSession(session);
    });
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    return _run(() async {
      final session = await _gateway.register(
        name: name,
        email: email,
        password: password,
      );
      if (session != null) _setSession(session);
    });
  }

  Future<bool> sendPasswordReset(String email) async {
    return _run(() => _gateway.sendPasswordReset(email));
  }

  Future<bool> selectContext({
    required String businessId,
    required String branchId,
  }) async {
    return _run(() async {
      final session = await _gateway.selectContext(
        businessId: businessId,
        branchId: branchId,
      );
      _setSession(session);
    });
  }

  Future<List<PoslyBranch>> branchesForBusiness(String businessId) =>
      _gateway.branchesForBusiness(businessId);

  Future<void> logout() async {
    final hadSession = isAuthenticated || isDemo;
    if (isDemo) {
      isDemo = false;
      _setSession(null);
      errorMessage = null;
      notifyListeners();
      if (hadSession) await _notifySessionCleared();
      return;
    }
    _setSession(null);
    errorMessage = null;
    notifyListeners();
    if (hadSession) await _notifySessionCleared();
    try {
      await _gateway.logout();
    } on ApiException catch (error) {
      errorMessage = error.message;
      notifyListeners();
    }
  }

  /// Llamado por [ApiClient] cuando cualquier endpoint autenticado responde
  /// 401: se borra la sesión local y la app vuelve al login.
  void handleUnauthorized() {
    if (!isAuthenticated) return;
    unawaited(_gateway.clearSession().catchError((Object _) {}));
    _setSession(null);
    isDemo = false;
    errorMessage = 'Tu sesión expiró. Inicia sesión de nuevo.';
    notifyListeners();
    unawaited(_notifySessionCleared());
  }

  Future<void> _notifySessionCleared() async {
    final callback = onSessionCleared;
    if (callback == null) return;
    try {
      await callback();
    } catch (_) {
      // La limpieza local no debe impedir que la sesión se cierre.
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    isBusy = true;
    errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on ApiException catch (error) {
      errorMessage = error.message;
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  void _setSession(AuthResult? session) {
    _session = session;
    isDemo = false;
    _token = session?.token;
    userName = session?.name ?? session?.user?.name;
    isAuthenticated = session != null;
  }
}
