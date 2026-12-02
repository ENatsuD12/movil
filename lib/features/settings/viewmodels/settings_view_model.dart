import 'package:flutter/foundation.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../offline/offline_sync_service.dart';

/// Estado y acciones de la pantalla de Configuración.
///
/// La vista solo pinta el tema, el estado de sincronización y los datos de la
/// cuenta; los callbacks de navegación/tema se conservan tal cual para no
/// romper el shell.
class SettingsViewModel extends PoslyViewModel {
  SettingsViewModel({
    required this.auth,
    required this.isDarkMode,
    required this.onToggleTheme,
    required this.onOpenSync,
    this.offline,
  }) {
    auth.addListener(_onChanged);
    offline?.online.addListener(_onChanged);
    offline?.pendingCount.addListener(_onChanged);
  }

  final AuthController auth;
  final VoidCallback onToggleTheme;
  final VoidCallback onOpenSync;
  final OfflineSyncService? offline;

  bool isDarkMode;
  bool _syncing = false;

  bool get syncing => _syncing;

  bool get hasOffline => offline != null;

  bool get online => offline?.online.value ?? false;

  int get pending => offline?.pendingCount.value ?? 0;

  String get userName => auth.userName ?? 'Usuario';

  String get contextLabel => auth.contextLabel;

  String get initials {
    final value = auth.userName?.trim();
    if (value == null || value.isEmpty) return 'P';
    final parts = value.split(RegExp(r'\s+'));
    return parts.length == 1
        ? parts.first.substring(0, 1).toUpperCase()
        : '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  /// Mantiene el estado local alineado cuando el shell cambia el tema.
  void updateTheme(bool value) {
    if (isDarkMode == value) return;
    isDarkMode = value;
    notify();
  }

  void toggleTheme() {
    isDarkMode = !isDarkMode;
    onToggleTheme();
    notify();
  }

  void openSync() => onOpenSync();

  Future<void> syncNow() async {
    final service = offline;
    if (service == null || _syncing) return;

    _syncing = true;
    setError(null);
    notify();
    try {
      await service.flush();
      await service.refreshCounts();
    } catch (_) {
      setError(
        'No se pudo sincronizar. Revisa la conexión e inténtalo de nuevo.',
      );
    } finally {
      _syncing = false;
      notify();
    }
  }

  Future<void> logout() => auth.logout();

  void _onChanged() => notify();

  @override
  void dispose() {
    auth.removeListener(_onChanged);
    offline?.online.removeListener(_onChanged);
    offline?.pendingCount.removeListener(_onChanged);
    super.dispose();
  }
}
