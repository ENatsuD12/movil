import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/auth/auth_controller.dart';
import '../../shared/posly_ui.dart';
import '../offline/offline_sync_service.dart';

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
  bool _syncing = false;

  Future<void> _syncNow() async {
    final offline = widget.offline;
    if (offline == null || _syncing) return;

    setState(() => _syncing = true);
    try {
      await offline.flush();
      await offline.refreshCounts();
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final offline = widget.offline;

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
              value: widget.isDarkMode,
              onChanged: (_) => widget.onToggleTheme(),
              secondary: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: PoslyColors.turquoise.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  widget.isDarkMode
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  size: 20,
                  color: PoslyColors.turquoise,
                ),
              ),
              title: const Text('Modo oscuro'),
              subtitle: Text(
                widget.isDarkMode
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
        if (offline == null)
          const PoslyEmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Sincronización no disponible',
            message: 'Inicia sesión con conexión para habilitar la cola.',
          )
        else
          ValueListenableBuilder<bool>(
            valueListenable: offline.online,
            builder: (context, online, _) {
              return ValueListenableBuilder<int>(
                valueListenable: offline.pendingCount,
                builder: (context, pending, _) {
                  return PoslyPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            PoslyStatusBadge(
                              label: online ? 'En línea' : 'Sin conexión',
                              tone: online
                                  ? PoslyTone.success
                                  : PoslyTone.warning,
                            ),
                            const Spacer(),
                            Text(
                              '$pending pendientes',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          pending == 0
                              ? 'No hay operaciones pendientes de enviar.'
                              : 'Hay $pending operaciones guardadas en este dispositivo.',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: online && !_syncing
                                    ? _syncNow
                                    : null,
                                icon: _syncing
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
                                  _syncing
                                      ? 'Sincronizando…'
                                      : 'Sincronizar ahora',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: widget.onOpenSync,
                          icon: const Icon(Icons.cloud_queue_rounded, size: 18),
                          label: const Text('Ver cola y conflictos'),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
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
                  _initials(widget.auth.userName),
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
                    Text(
                      widget.auth.userName ?? 'Usuario',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.auth.contextLabel,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Cerrar sesión',
                onPressed: widget.auth.logout,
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

  String _initials(String? name) {
    final value = name?.trim();
    if (value == null || value.isEmpty) return 'P';
    final parts = value.split(RegExp(r'\s+'));
    return parts.length == 1
        ? parts.first.substring(0, 1).toUpperCase()
        : '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}
