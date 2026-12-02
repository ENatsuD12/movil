import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../pos/pos_shared.dart';
import 'reports_models.dart';
import 'viewmodels/notifications_view_model.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    required this.api,
    required this.token,
    required this.isDemo,
    super.key,
  });

  final ApiClient api;
  final String? token;
  final bool isDemo;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationsViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = NotificationsViewModel(
      api: widget.api,
      token: widget.token,
      isDemo: widget.isDemo,
    );
    _vm.load();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _markRead(NotificationItem item) async {
    final ok = await _vm.markRead(item);
    if (!ok && mounted) {
      posSnack(
        context,
        _vm.actionError ?? 'No se pudo marcar la notificación.',
        error: true,
      );
    }
  }

  Future<void> _markAll() async {
    final ok = await _vm.markAllRead();
    if (!ok && mounted) {
      posSnack(
        context,
        _vm.actionError ?? 'No se pudieron marcar las notificaciones.',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_vm.loading) return const Center(child: CircularProgressIndicator());
    if (_vm.error != null) {
      return Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 40,
                  color: PoslyColors.turquoise,
                ),
                const SizedBox(height: 10),
                Text(_vm.error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _vm.load,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final unread = _vm.unreadCount;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '$unread no leídas',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              FilterChip(
                label: const Text('Solo no leídas'),
                selected: _vm.unreadOnly,
                onSelected: _vm.setUnreadOnly,
              ),
              const SizedBox(width: 4),
              TextButton(
                onPressed: unread == 0 ? null : _markAll,
                child: const Text('Marcar todas'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _vm.items.isEmpty
              ? const Center(child: Text('No tienes notificaciones.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: _vm.items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final item = _vm.items[index];
                    final color = _severityColor(item.severity);
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: color.withValues(alpha: 0.14),
                          child: Icon(
                            _severityIcon(item.severity),
                            color: color,
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                style: TextStyle(
                                  fontWeight: item.isUnread
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                            if (item.isUnread)
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: PoslyColors.turquoise,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                        subtitle: Text(
                          '${item.message}\n${posDate(item.createdAt)}',
                        ),
                        isThreeLine: true,
                        onTap: () => _markRead(item),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Color _severityColor(String severity) => switch (severity) {
    'urgent' || 'error' => const Color(0xFFEF4444),
    'warning' => const Color(0xFFF59E0B),
    _ => PoslyColors.turquoise,
  };

  IconData _severityIcon(String severity) => switch (severity) {
    'urgent' || 'error' => Icons.error_outline_rounded,
    'warning' => Icons.warning_amber_rounded,
    _ => Icons.notifications_none_rounded,
  };
}
