import 'package:flutter/foundation.dart';

/// Base para los ViewModels de PoSly.
///
/// Centraliza el estado de carga/error y evita notificar después de `dispose`.
/// Las vistas escuchan con `ListenableBuilder` y solo se encargan de pintar.
abstract class PoslyViewModel extends ChangeNotifier {
  PoslyViewModel({bool initialLoading = false}) : _loading = initialLoading;

  bool _loading;
  String? _error;
  bool _disposed = false;

  bool get loading => _loading;

  String? get error => _error;

  bool get hasError => _error != null;

  bool get isDisposed => _disposed;

  @protected
  void setLoading(bool value) {
    if (_loading == value) return;
    _loading = value;
    notify();
  }

  @protected
  void setError(String? value) {
    if (_error == value) return;
    _error = value;
    notify();
  }

  /// Notifica a la vista solo si el ViewModel sigue vivo.
  @protected
  void notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
