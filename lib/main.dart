import 'dart:async';

import 'package:flutter/material.dart';

import 'app/posly_app.dart';
import 'core/api/api_client.dart';
import 'core/auth/auth_controller.dart';
import 'core/auth/auth_repository.dart';
import 'core/security/security_service.dart';
import 'features/offline/offline_store.dart';
import 'features/offline/offline_sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await OfflineStore.initialize();

  final api = ApiClient();
  final auth = AuthController(AuthRepository(api));
  auth.onSessionCleared = OfflineStore.clearAll;
  api.onUnauthorized = auth.handleUnauthorized;

  final offline = OfflineSyncService(
    api: api,
    tokenProvider: () => auth.accessToken,
    branchIdProvider: () => auth.activeBranch?.id,
  );
  unawaited(offline.initialize());

  runApp(PoslyApp(auth: auth, api: api, offline: offline));
  auth.restoreSession();
  unawaited(SecurityService.check());
}
