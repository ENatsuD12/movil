import 'package:flutter/material.dart';

import '../core/api/api_client.dart';
import '../core/auth/auth_controller.dart';
import '../features/auth/auth_screen.dart';
import '../features/offline/offline_sync_service.dart';
import '../features/shell/posly_shell.dart';
import 'posly_theme.dart';
import 'viewmodels/app_view_model.dart';

class PoslyApp extends StatefulWidget {
  const PoslyApp({
    required this.auth,
    required this.api,
    this.offline,
    super.key,
  });

  final AuthController auth;
  final ApiClient api;
  final OfflineSyncService? offline;

  @override
  State<PoslyApp> createState() => _PoslyAppState();
}

class _PoslyAppState extends State<PoslyApp> {
  late final AppViewModel _vm = AppViewModel();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.auth, _vm]),
      builder: (context, _) => MaterialApp(
        title: 'PoSly',
        debugShowCheckedModeBanner: false,
        theme: PoslyTheme.light,
        darkTheme: PoslyTheme.dark,
        themeMode: _vm.themeMode,
        home: widget.auth.isInitializing
            ? const _StartupScreen()
            : widget.auth.isAuthenticated
            ? PoslyShell(
                auth: widget.auth,
                api: widget.api,
                offline: widget.offline,
                onToggleTheme: _vm.toggleTheme,
                isDarkMode: _vm.isDarkMode,
              )
            : AuthScreen(auth: widget.auth),
      ),
    );
  }
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
