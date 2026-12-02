import 'package:flutter/material.dart';

import '../../app/demo_mode.dart';
import '../../app/posly_theme.dart';
import '../../core/auth/auth_controller.dart';
import '../../shared/posly_brand_mark.dart';
import 'viewmodels/auth_view_model.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({required this.auth, super.key});

  final AuthController auth;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  late final AuthViewModel _vm;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _vm = AuthViewModel(controller: widget.auth);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _vm.dispose();
    super.dispose();
  }

  void _setMode(AuthMode mode) {
    _vm.setMode(mode);
    _formKey.currentState?.reset();
  }

  /// El backend v1 solo expone login/logout/me: el alta de cuenta y la
  /// recuperación de contraseña se gestionan desde la web o por el
  /// administrador (F-01 y F-10).
  void _showWebOnlyNotice() {
    _vm.clearError();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'La creación de cuenta y la recuperación de contraseña se realizan '
          'desde la web de PoSly o con tu administrador.',
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    await _vm.submit(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => _buildScreen(context),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Scaffold(
      backgroundColor: isLight
          ? PoslyColors.cream
          : Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: wide ? _wideLayout() : _compactLayout(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wideLayout() {
    return Row(
      children: [
        Expanded(child: _heroPanel()),
        const SizedBox(width: 58),
        SizedBox(width: 420, child: _authPanel()),
      ],
    );
  }

  Widget _compactLayout() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_vm.mode == AuthMode.welcome) ...[
          const SizedBox(height: 24),
          _compactHero(),
          const SizedBox(height: 30),
        ] else ...[
          _compactAuthHeader(),
          const SizedBox(height: 18),
        ],
        _authPanel(),
      ],
    );
  }

  Widget _compactAuthHeader() {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [PoslyColors.navy, PoslyColors.navy, PoslyColors.turquoise],
          stops: [0, 0.88, 1],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -44,
            top: -66,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: PoslyColors.turquoise.withValues(alpha: 0.13),
                  width: 20,
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: PoslyBrandMark(
                      compact: true,
                      color: PoslyColors.white,
                    ),
                  ),
                  Icon(
                    Icons.shield_outlined,
                    color: PoslyColors.turquoise.withValues(alpha: 0.9),
                    size: 22,
                  ),
                ],
              ),
              const SizedBox(height: 17),
              Text(
                _vm.mode == AuthMode.forgotPassword
                    ? 'Recupera el acceso a tu tienda'
                    : 'Tu tienda, bajo control.',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: PoslyColors.white,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Administra tu negocio con PoSly.',
                style: TextStyle(
                  color: PoslyColors.white.withValues(alpha: 0.75),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroPanel() {
    return Container(
      constraints: const BoxConstraints(minHeight: 580),
      padding: const EdgeInsets.all(48),
      decoration: BoxDecoration(
        color: PoslyColors.navy,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const PoslyBrandMark(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tu negocio,\nsiempre en control.',
                style: TextStyle(
                  color: PoslyColors.white,
                  fontSize: 44,
                  height: 1.12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.5,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Ventas, inventario y clientes en un solo lugar. '
                'Una forma más sencilla de hacer crecer tu tienda.',
                style: TextStyle(
                  color: PoslyColors.white.withValues(alpha: 0.75),
                  fontSize: 17,
                  height: 1.6,
                ),
              ),
            ],
          ),
          Row(
            children: [
              _heroFeature(Icons.bolt_rounded, 'Rápido'),
              const SizedBox(width: 26),
              _heroFeature(Icons.insights_rounded, 'Claro'),
              const SizedBox(width: 26),
              _heroFeature(Icons.shield_outlined, 'Seguro'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroFeature(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, color: PoslyColors.turquoise, size: 19),
        const SizedBox(width: 7),
        Text(
          label,
          style: const TextStyle(
            color: PoslyColors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _compactHero() {
    return Column(
      children: [
        const PoslyBrandMark(),
        const SizedBox(height: 22),
        Text(
          'Tu negocio,\nsiempre en control.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -1),
        ),
        const SizedBox(height: 10),
        Text(
          'Ventas, inventario y clientes en un solo lugar.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    );
  }

  Widget _authPanel() {
    if (_vm.mode == AuthMode.welcome) return _welcomePanel();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      color: PoslyColors.turquoise.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: PoslyColors.turquoise,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _heading,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _subheading,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (_vm.mode == AuthMode.register) ...[
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (value) => value == null || value.trim().length < 2
                      ? 'Escribe tu nombre.'
                      : null,
                ),
                const SizedBox(height: 14),
              ],
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Correo electrónico',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
                validator: _validateEmail,
              ),
              if (_vm.mode != AuthMode.forgotPassword) ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: _vm.mode == AuthMode.register
                      ? TextInputAction.next
                      : TextInputAction.done,
                  autofillHints: _vm.mode == AuthMode.login
                      ? const [AutofillHints.password]
                      : const [AutofillHints.newPassword],
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword
                          ? 'Mostrar contraseña'
                          : 'Ocultar contraseña',
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Escribe tu contraseña.';
                    }
                    if (_vm.mode == AuthMode.register && value.length < 8) {
                      return 'Usa al menos 8 caracteres.';
                    }
                    return null;
                  },
                ),
              ],
              if (_vm.mode == AuthMode.register) ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _confirmController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    labelText: 'Confirmar contraseña',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                  ),
                  validator: (value) => value != _passwordController.text
                      ? 'Las contraseñas no coinciden.'
                      : null,
                ),
              ],
              if (_vm.mode == AuthMode.login)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _showWebOnlyNotice,
                    child: const Text('¿Olvidaste tu contraseña?'),
                  ),
                ),
              if (_vm.errorMessage != null) ...[
                const SizedBox(height: 12),
                _notice(_vm.errorMessage!, isError: true),
              ],
              if (_vm.successMessage != null) ...[
                const SizedBox(height: 12),
                _notice(_vm.successMessage!),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _vm.isBusy ? null : _submit,
                child: _vm.isBusy
                    ? const SizedBox(
                        width: 21,
                        height: 21,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: PoslyColors.white,
                        ),
                      )
                    : Text(_submitLabel),
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: _showWebOnlyNotice,
                child: const Text(
                  '¿No tienes cuenta? Solicítala a tu administrador',
                ),
              ),
              if (isDemoModeEnabled) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _vm.enterDemoMode,
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('Explorar dashboard de demostración'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
              if (_vm.mode == AuthMode.forgotPassword)
                TextButton(
                  onPressed: () => _setMode(AuthMode.login),
                  child: const Text('Volver a iniciar sesión'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _welcomePanel() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Empieza hoy',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            const Text('Administra tu punto de venta con más claridad.'),
            const SizedBox(height: 26),
            ElevatedButton(
              onPressed: () => _setMode(AuthMode.login),
              child: const Text('Iniciar sesión'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _showWebOnlyNotice,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 50),
                foregroundColor: Theme.of(context).colorScheme.onSurface,
                side: BorderSide(color: Theme.of(context).colorScheme.outline),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Solicitar cuenta'),
            ),
            if (isDemoModeEnabled) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _vm.enterDemoMode,
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('Explorar modo demo'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 50),
                  foregroundColor: Theme.of(context).colorScheme.onSurface,
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _notice(String message, {bool isError = false}) {
    final color = isError
        ? Theme.of(context).colorScheme.error
        : PoslyColors.turquoise;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: isError ? color : Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }

  String get _heading => switch (_vm.mode) {
    AuthMode.login => 'Qué bueno verte',
    AuthMode.register => 'Crea tu cuenta',
    AuthMode.forgotPassword => 'Recuperar contraseña',
    AuthMode.welcome => 'Bienvenido',
  };

  String get _subheading => switch (_vm.mode) {
    AuthMode.login => 'Ingresa tus datos para continuar.',
    AuthMode.register => 'Completa tus datos para comenzar.',
    AuthMode.forgotPassword => 'Te enviaremos instrucciones a tu correo.',
    AuthMode.welcome => '',
  };

  String get _submitLabel => switch (_vm.mode) {
    AuthMode.login => 'Iniciar sesión',
    AuthMode.register => 'Crear cuenta',
    AuthMode.forgotPassword => 'Enviar instrucciones',
    AuthMode.welcome => 'Continuar',
  };

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Escribe tu correo electrónico.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Escribe un correo válido.';
    }
    return null;
  }
}
