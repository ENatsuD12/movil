import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../demo/demo_data.dart';
import '../../shell/posly_modules.dart';

/// Una cifra del resumen del inicio, ya formateada para pintarse.
class DashboardMetric {
  const DashboardMetric({required this.label, required this.value});

  final String label;
  final String value;
}

/// Estado y lógica del inicio (Dashboard).
///
/// La vista solo pinta: aquí viven la carga del resumen, la extracción de
/// métricas, los datos demo y la evaluación de permisos.
class DashboardViewModel extends PoslyViewModel {
  DashboardViewModel({
    required this.api,
    required this.token,
    required this.isDemo,
    this.permissions = const <String>{},
    this.visibleModuleIndices,
  }) : super(initialLoading: true);

  final ApiClient api;
  final String? token;
  final bool isDemo;
  final Set<String> permissions;

  /// Índices de `poslyModules` visibles para el usuario. `null` significa
  /// todos (modo demo o permisos todavía no cargados).
  final List<int>? visibleModuleIndices;

  List<DashboardMetric> _metrics = const <DashboardMetric>[];

  List<DashboardMetric> get metrics => _metrics;

  /// Los indicadores de negocio requieren `reports.view`. Los roles
  /// operativos (por ejemplo almacenista) ven un inicio sin métricas.
  bool get canSeeIndicators =>
      isDemo || permissions.isEmpty || permissions.contains('reports.view');

  List<int> get visibleIndices =>
      visibleModuleIndices ??
      [for (var index = 0; index < poslyModules.length; index++) index];

  /// Índice de `poslyModules` del módulo de ventas, si existe.
  int? get salesModuleIndex => moduleIndexForPath('sales');

  /// Índice de página del shell (0 es Dashboard) para abrir ventas.
  int? get salesPageIndex {
    final index = salesModuleIndex;
    return index == null ? null : index + 1;
  }

  bool get canOpenSales {
    final index = salesModuleIndex;
    return index != null && visibleIndices.contains(index);
  }

  /// Ventas recientes de ejemplo que acompañan al resumen demo.
  List<Map<String, String>> get recentSales => demoRecentSales;

  Future<void> load() async {
    setLoading(true);
    setError(null);
    try {
      final dynamic response;
      if (isDemo) {
        response = demoDashboardSummary;
      } else if (!canSeeIndicators) {
        response = const <String, dynamic>{};
      } else {
        response = await api.getJson('dashboard', token: token);
      }
      _metrics = extractMetrics(response);
      setError(null);
    } catch (error) {
      _metrics = const <DashboardMetric>[];
      setError(error.toString());
    } finally {
      setLoading(false);
      notify();
    }
  }

  Future<void> refresh() => load();

  /// Convierte la respuesta del backend (o el resumen demo) en métricas.
  ///
  /// El dashboard de la API agrupa las cifras por secciones; si no las trae,
  /// se muestran las entradas planas de primer nivel.
  List<DashboardMetric> extractMetrics(dynamic response) {
    if (response is! Map) return const <DashboardMetric>[];
    final data = response['data'];
    final source = data is Map ? data : response;

    final today = source['today'];
    final month = source['month'];
    final inventory = source['inventory'];
    final receivables = source['receivables'];
    final pending = source['pending_purchases'];
    final cash = source['cash'];

    if (today is Map || month is Map || inventory is Map) {
      final metrics = <DashboardMetric>[];

      void add(String label, dynamic value, {bool money = false}) {
        if (value == null) return;
        final text = money ? '\$$value' : '$value';
        metrics.add(DashboardMetric(label: label, value: text));
      }

      if (today is Map) {
        add('Ventas de hoy', today['sales_total'], money: true);
        add('Tickets de hoy', today['sales_count']);
      }
      if (month is Map) {
        add('Ventas del mes', month['sales_total'], money: true);
      }
      if (inventory is Map) {
        add('Productos', inventory['items']);
        add('Bajo stock', inventory['low_stock']);
        add('Agotados', inventory['out_of_stock']);
      }
      if (receivables is Map) {
        add('Por cobrar', receivables['total'], money: true);
      }
      if (pending is Map) {
        add('Compras pendientes', pending['total'], money: true);
      }
      if (cash is Map) {
        add('Caja', cash['open'] == true ? 'Abierta' : 'Cerrada');
      }

      return metrics;
    }

    return source.entries
        .where((entry) => entry.value is! Map && entry.value is! List)
        .map(
          (entry) => DashboardMetric(
            label: _readable(entry.key.toString()),
            value: entry.value?.toString() ?? '—',
          ),
        )
        .toList();
  }

  String _readable(String value) {
    final spaced = value.replaceAll(RegExp(r'[_-]+'), ' ');
    if (spaced.isEmpty) return spaced;
    return '${spaced[0].toUpperCase()}${spaced.substring(1)}';
  }
}
