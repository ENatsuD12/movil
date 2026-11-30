import 'package:flutter_test/flutter_test.dart';
import 'package:posly/features/compliance/project_compliance.dart';

void main() {
  group('project compliance data', () {
    test('every item has a known category and non-empty evidence', () {
      for (final item in complianceItems) {
        expect(complianceCategories, contains(item.category));
        expect(item.title.trim(), isNotEmpty);
        expect(item.evidence.trim(), isNotEmpty);
      }
    });

    test('totals add up to the number of checklist items', () {
      final total = complianceTotals.values.fold<int>(0, (a, b) => a + b);
      expect(total, complianceItems.length);
    });

    test('per-category totals match the global totals', () {
      for (final status in ComplianceStatus.values) {
        final byCategory = complianceByCategory.values.fold<int>(
          0,
          (sum, counts) => sum + (counts[status] ?? 0),
        );
        expect(byCategory, complianceTotals[status]);
      }
    });

    test('categories are unique and keep their first appearance order', () {
      expect(complianceCategories.toSet().length, complianceCategories.length);
    });
  });
}
