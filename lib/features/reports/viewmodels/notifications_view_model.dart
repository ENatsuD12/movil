import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../reports_demo_data.dart';
import '../reports_models.dart';
import '../reports_repository.dart';

/// Estado y lógica de la bandeja de notificaciones.
///
/// La vista conserva el layout y los filtros visuales; aquí viven la carga,
/// el filtro de no leídas y las acciones de marcado.
class NotificationsViewModel extends PoslyViewModel {
  NotificationsViewModel({
    required ApiClient api,
    required String? token,
    required this.isDemo,
  }) : _repository = ReportsRepository(api: api, token: token),
       super(initialLoading: true);

  final ReportsRepository _repository;
  final bool isDemo;

  List<NotificationItem> _items = const <NotificationItem>[];
  bool _unreadOnly = false;
  String? _actionError;

  List<NotificationItem> get items => _items;

  bool get unreadOnly => _unreadOnly;

  int get unreadCount => _items.where((item) => item.isUnread).length;

  /// Error de una acción puntual (marcar leída). No reemplaza la bandeja.
  String? get actionError => _actionError;

  Future<void> load() async {
    setError(null);
    _actionError = null;

    if (isDemo) {
      _items = _unreadOnly
          ? demoNotifications.where((item) => item.isUnread).toList()
          : demoNotifications;
      setLoading(false);
      notify();
      return;
    }

    setLoading(true);
    try {
      _items = await _repository.fetchNotifications(unreadOnly: _unreadOnly);
      setError(null);
    } on ApiException catch (error) {
      setError(error.message);
    } finally {
      setLoading(false);
      notify();
    }
  }

  Future<void> setUnreadOnly(bool value) async {
    if (_unreadOnly == value) return;
    _unreadOnly = value;
    await load();
  }

  Future<bool> markRead(NotificationItem item) async {
    if (!item.isUnread) return true;
    _actionError = null;

    if (isDemo) {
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
      notify();
      return true;
    }

    try {
      await _repository.markNotificationRead(item.id);
      await load();
      return true;
    } on ApiException catch (error) {
      _actionError = error.message;
      notify();
      return false;
    }
  }

  Future<bool> markAllRead() async {
    _actionError = null;

    if (isDemo) {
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
      notify();
      return true;
    }

    try {
      await _repository.markAllNotificationsRead();
      await load();
      return true;
    } on ApiException catch (error) {
      _actionError = error.message;
      notify();
      return false;
    }
  }
}
