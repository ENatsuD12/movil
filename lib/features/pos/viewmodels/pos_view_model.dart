import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../commerce/commerce_repository.dart';

/// Estado de pantalla del módulo POS.
///
/// Es dueño del [CommerceRepository] compartido por las pestañas para que las
/// vistas no construyan ni llamen repositorios. También conserva la pestaña
/// activa y los permisos del usuario.
class PosViewModel extends PoslyViewModel {
  PosViewModel({
    required ApiClient api,
    required String? token,
    required this.isDemo,
    required this.permissions,
  }) : _repository = CommerceRepository(api: api, token: token),
       super();

  final CommerceRepository _repository;
  final bool isDemo;
  final Set<String> permissions;

  int _tabIndex = 0;

  int get tabIndex => _tabIndex;

  CommerceRepository get repository => _repository;

  /// Sincroniza la pestaña activa del [TabController] de la vista.
  void onTabChanged(int index) {
    if (_tabIndex == index) return;
    _tabIndex = index;
    notify();
  }
}

/// Resultado de una acción del POS que la vista debe reflejar (snack/diálogo).
///
/// [isWarning] es `true` para validaciones de captura que no son errores del
/// servidor; así la vista conserva el color original de cada mensaje.
class PosActionResult<T> {
  const PosActionResult.success(this.value) : message = null, isWarning = false;

  const PosActionResult.failure(this.message, {this.isWarning = false})
    : value = null;

  final T? value;
  final String? message;
  final bool isWarning;

  bool get isSuccess => message == null;

  bool get isError => message != null && !isWarning;
}
