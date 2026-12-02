import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/auth/auth_controller.dart';
import '../../shared/posly_ui.dart';
import '../offline/offline_sync_service.dart';
import 'viewmodels/settings_view_model.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.auth,
    required this.isDarkMode,
    required this.onToggleTheme,
    required this.onOpenSync,
    this.offline,
    super.key,
  });

  final AuthController auth;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;
  final VoidCallback onOpenSync;
  final OfflineSyncService? offline;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final SettingsViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = SettingsViewModel(
      auth: widget.auth,
      isDarkMode: widget.isDarkMode,
      onToggleTheme: widget.onToggleTheme,
      onOpenSync: widget.onOpenSync,
      offline: widget.offline,
    );
  }

  @override
  void didUpdateWidget(SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isDarkMode != widget.isDarkMode) {
      _vm.updateTheme(widget.isDarkMode);
    }
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      children: [
        const PoslyPageHeader(
          eyebrow: 'Sistema',
          title: 'Configuración',
          description: 'Apariencia, sincronización y datos de la cuenta en este dispositivo.',
        ),
        const SizedBox(height: 22),
        const PoslySectionHeader(
          title: 'Apariencia',
          subtitle: 'El tema se guarda para toda la sesión.',
        ),
        const SizedBox(height: 8),
        PoslyPanel(
          padding: EdgeInsets.zero,
          child: Material(
            color: Colors.transparent,
            child: SwitchListTile.adaptive(
              value: _vm.isDarkMode,
              onChanged: (_) => _vm.toggleTheme(),
              secondary: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: PoslyColors.turquoise.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _vm.isDarkMode
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  size: 20,
                  color: PoslyColors.turquoise,
                ),
              ),
              title: const Text('Modo oscuro'),
              subtitle: Text(
                _vm.isDarkMode
                    ? 'Interfaz oscura activa'
                    : 'Interfaz clara activa',
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        const PoslySectionHeader(
          title: 'Sincronización',
          subtitle: 'Cola offline, conflictos y estado de conexión.',
        ),
        const SizedBox(height: 8),
        if (!_vm.hasOffline)
          const PoslyEmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Sincronización no disponible',
            message: 'Inicia sesión con conexión para habilitar la cola.',
          )
        else
          PoslyPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PoslyStatusBadge(
                      label: _vm.online ? 'En línea' : 'Sin conexión',
                      tone: _vm.online ? PoslyTone.success : PoslyTone.warning,
                    ),
                    const Spacer(),
                    Text(
                      '${_vm.pending} pendientes',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _vm.pending == 0
                      ? 'No hay operaciones pendientes de enviar.'
                      : 'Hay ${_vm.pending} operaciones guardadas en este dispositivo.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _vm.online && !_vm.syncing
                            ? _vm.syncNow
                            : null,
                        icon: _vm.syncing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: PoslyColors.white,
                                ),
                              )
                            : const Icon(Icons.sync_rounded, size: 18),
                        label: Text(
                          _vm.syncing ? 'Sincronizando…' : 'Sincronizar ahora',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _vm.openSync,
                  icon: const Icon(Icons.cloud_queue_rounded, size: 18),
                  label: const Text('Ver cola y conflictos'),
                ),
              ],
            ),
          ),
        const SizedBox(height: 22),
        const PoslySectionHeader(title: 'Cuenta'),
        const SizedBox(height: 8),
        PoslyPanel(
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: PoslyColors.turquoise.withValues(alpha: 0.16),
                child: Text(
                  _vm.initials,
                  style: const TextStyle(
                    color: PoslyColors.navy,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_vm.userName, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(_vm.contextLabel, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Cerrar sesión',
                onPressed: _vm.logout,
                icon: const Icon(Icons.logout_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Center(
          child: Text('Posly móvil · 1.0.0', style: theme.textTheme.labelSmall),
        ),
      ],
    );
  }
}
