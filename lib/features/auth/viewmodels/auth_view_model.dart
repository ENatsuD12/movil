import '../../../core/auth/auth_controller.dart';
import '../../../core/mvvm/posly_view_model.dart';

/// Modo de presentación del flujo de acceso.
enum AuthMode { welcome, login, register, forgotPassword }

/// Adaptador de presentación para [AuthController].
///
/// `AuthController` sigue siendo el ViewModel real de autenticación (sesión,
/// permisos y llamadas al gateway). Este ViewModel solo conserva el modo del
/// flujo, los mensajes de éxito y delega toda la lógica de negocio.
class AuthViewModel extends PoslyViewModel {
  AuthViewModel({required this.controller}) {
    controller.addListener(_onAuthChanged);
  }

  final AuthController controller;

  AuthMode _mode = AuthMode.welcome;
  String? _successMessage;

  AuthMode get mode => _mode;

  String? get successMessage => _successMessage;

  String? get errorMessage => controller.errorMessage;

  bool get isBusy => controller.isBusy;

  bool get isAuthenticated => controller.isAuthenticated;

  bool get isDemo => controller.isDemo;

  void clearError() => controller.clearError();

  void setMode(AuthMode mode) {
    controller.clearError();
    _mode = mode;
    _successMessage = null;
    notify();
  }

  /// Ejecuta el flujo del modo actual. La vista valida el formulario antes.
  Future<void> submit({
    required String email,
    required String password,
    String name = '',
  }) async {
    _successMessage = null;
    notify();

    switch (_mode) {
      case AuthMode.login:
        await controller.login(email, password);
      case AuthMode.register:
        final success = await controller.register(
          name: name,
          email: email,
          password: password,
        );
        if (success && !controller.isAuthenticated) {
          _mode = AuthMode.login;
          _successMessage =
              'Cuenta creada. Inicia sesión para comenzar a usar PoSly.';
        }
      case AuthMode.forgotPassword:
        final success = await controller.sendPasswordReset(email);
        if (success) {
          _successMessage =
              'Si el correo está registrado, recibirás instrucciones para '
              'recuperar tu contraseña.';
        }
      case AuthMode.welcome:
        break;
    }

    notify();
  }

  void enterDemoMode() => controller.enterDemoMode();

  Future<void> logout() => controller.logout();

  void _onAuthChanged() => notify();

  @override
  void dispose() {
    controller.removeListener(_onAuthChanged);
    super.dispose();
  }
}
