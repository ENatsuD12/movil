import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../demo/demo_data.dart';
import '../../shell/posly_modules.dart';

/// Estado y lógica de un módulo genérico.
///
/// Administra los endpoints visibles según permisos, la carga de datos del
/// endpoint seleccionado y la extracción de filas. La vista solo pinta.
class ModuleViewModel extends PoslyViewModel {
  ModuleViewModel({
    required this.module,
    required this.api,
    required this.token,
    required this.isDemo,
    required this.permissions,
  }) {
    _visibleEndpoints = module.visibleEndpoints(permissions);
    // Si no hay permisos, se conserva el primer endpoint como referencia para
    // mostrar el mensaje de acceso restringido, igual que antes.
    _endpoint = _visibleEndpoints.isEmpty
        ? module.endpoints.first
        : _visibleEndpoints.first;
  }

  final PoslyModule module;
  final ApiClient api;
  final String? token;
  final bool isDemo;

  Set<String> permissions;
  List<ModuleEndpoint> _visibleEndpoints = const <ModuleEndpoint>[];
  late ModuleEndpoint _endpoint;
  List<Map<String, dynamic>> _rows = const <Map<String, dynamic>>[];

  ModuleEndpoint get endpoint => _endpoint;

  List<ModuleEndpoint> get visibleEndpoints => _visibleEndpoints;

  List<Map<String, dynamic>> get rows => _rows;

  bool get hasAccess => _visibleEndpoints.isNotEmpty;

  /// Carga el endpoint seleccionado. Sin permisos no consulta la API.
  Future<void> load() async {
    if (_visibleEndpoints.isEmpty) {
      _rows = const <Map<String, dynamic>>[];
      setLoading(false);
      setError(null);
      notify();
      return;
    }

    setLoading(true);
    setError(null);
    try {
      final dynamic response = isDemo
          ? demoRowsFor(_endpoint.path)
          : await api.getJson(_endpoint.path, token: token);
      _rows = extractRows(response);
      setError(null);
    } catch (error) {
      _rows = const <Map<String, dynamic>>[];
      setError(error.toString());
    } finally {
      setLoading(false);
      notify();
    }
  }

  Future<void> refresh() => load();

  Future<void> selectEndpoint(ModuleEndpoint endpoint) async {
    if (endpoint.path == _endpoint.path) return;
    _endpoint = endpoint;
    notify();
    await load();
  }

  /// Recalcula los endpoints visibles cuando cambian los permisos (por
  /// ejemplo, al terminar de cargar la sesión).
  Future<void> syncPermissions(Set<String> granted) async {
    permissions = granted;
    final endpoints = module.visibleEndpoints(granted);
    _visibleEndpoints = endpoints;

    if (endpoints.isEmpty) {
      _rows = const <Map<String, dynamic>>[];
      setLoading(false);
      setError(null);
      notify();
      return;
    }

    if (!endpoints.any((endpoint) => endpoint.path == _endpoint.path)) {
      _endpoint = endpoints.first;
      await load();
    } else {
      notify();
    }
  }

  /// Normaliza la respuesta de la API en filas clave/valor.
  List<Map<String, dynamic>> extractRows(dynamic response) {
    dynamic data = response;
    if (data is Map && data.containsKey('data')) data = data['data'];
    if (data is Map) return [Map<String, dynamic>.from(data)];
    if (data is! List) return const <Map<String, dynamic>>[];
    return data.map((item) {
      if (item is Map) return Map<String, dynamic>.from(item);
      return <String, dynamic>{'registro': item};
    }).toList();
  }
}
