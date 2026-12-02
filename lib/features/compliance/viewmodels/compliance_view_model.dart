import '../../../core/mvvm/posly_view_model.dart';
import '../project_compliance.dart';

/// Estado y lógica de la pantalla de cumplimiento.
///
/// La pantalla es casi estática: el ViewModel expone los ítems, totales,
/// categorías y consultas por categoría; la vista solo dibuja.
class ComplianceViewModel extends PoslyViewModel {
  ComplianceViewModel({
    this.items = complianceItems,
    this.lastReviewed = complianceLastReviewed,
  });

  final List<ComplianceItem> items;
  final String lastReviewed;

  int get total => items.length;

  /// Categorías en el orden en que aparecen en la guía.
  List<String> get categories {
    final seen = <String>{};
    return [
      for (final item in items)
        if (seen.add(item.category)) item.category,
    ];
  }

  Map<ComplianceStatus, int> get totals {
    final result = {for (final status in ComplianceStatus.values) status: 0};
    for (final item in items) {
      result[item.status] = result[item.status]! + 1;
    }
    return result;
  }

  Map<String, Map<ComplianceStatus, int>> get byCategory {
    return {
      for (final category in categories)
        category: {
          for (final status in ComplianceStatus.values)
            status: items
                .where((item) => item.category == category)
                .where((item) => item.status == status)
                .length,
        },
    };
  }

  int countFor(ComplianceStatus status) => totals[status] ?? 0;

  /// Porcentaje de puntos cumplidos, redondeado como en la vista.
  int get compliancePercent {
    if (total == 0) return 0;
    return ((countFor(ComplianceStatus.cumplido) / total) * 100).round();
  }

  List<ComplianceItem> itemsFor(String category) =>
      items.where((item) => item.category == category).toList();
}
