import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../pos/pos_shared.dart';
import 'reports_demo_data.dart';
import 'reports_models.dart';
import 'reports_repository.dart';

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
  late final ReportsRepository _repository;
  List<NotificationItem> _items = const <NotificationItem>[];
  bool _loading = true;
  String? _error;
  bool _unreadOnly = false;

  @override
  void initState() {
    super.initState();
    _repository = ReportsRepository(api: widget.api, token: widget.token);
    _load();
  }

  Future<void> _load() async {
    if (widget.isDemo) {
      if (!mounted) return;
      setState(() {
        _items = _unreadOnly
            ? demoNotifications.where((item) => item.isUnread).toList()
            : demoNotifications;
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _repository.fetchNotifications(
        unreadOnly: _unreadOnly,
      );
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _markRead(NotificationItem item) async {
    if (!item.isUnread) return;
    if (widget.isDemo) {
      setState(() {
        _items = [
          for (final current in _items)
            if (current.id == item.id)
              NotificationItem(
                id: current.id,
                type: current.type,
                title: current.title,
                message: current.message,
                severity: current.severity,
                createdAt: current.createdAt,
                readAt: DateTime.now(),
              )
            else
              current,
        ];
      });
      return;
    }
    try {
      await _repository.markNotificationRead(item.id);
      await _load();
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    }
  }

  Future<void> _markAll() async {
    if (widget.isDemo) {
      setState(() {
        _items = [
          for (final current in _items)
            NotificationItem(
              id: current.id,
              type: current.type,
              title: current.title,
              message: current.message,
              severity: current.severity,
              createdAt: current.createdAt,
              readAt: DateTime.now(),
            ),
        ];
      });
      return;
    }
    try {
      await _repository.markAllNotificationsRead();
      await _load();
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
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
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final unread = _items.where((item) => item.isUnread).length;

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
                selected: _unreadOnly,
                onSelected: (value) {
                  setState(() => _unreadOnly = value);
                  _load();
                },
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
          child: _items.isEmpty
              ? const Center(child: Text('No tienes notificaciones.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: _items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final item = _items[index];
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
