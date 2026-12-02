import 'package:flutter_test/flutter_test.dart';
import 'package:posly/features/compliance/project_compliance.dart';
import 'package:posly/features/compliance/viewmodels/compliance_view_model.dart';

void main() {
  group('ComplianceViewModel', () {
    test('expone items, categorías y totales de la guía', () {
      final vm = ComplianceViewModel();

      expect(vm.items, hasLength(complianceItems.length));
      expect(vm.categories, complianceCategories);
      expect(vm.total, complianceItems.length);

      final total = vm.totals.values.fold<int>(0, (sum, value) => sum + value);
      expect(total, vm.total);
      expect(vm.lastReviewed, complianceLastReviewed);

      vm.dispose();
    });

    test('agrupa por categoría y calcula el avance', () {
      const items = <ComplianceItem>[
        ComplianceItem(
          category: 'Uno',
          title: 'A',
          status: ComplianceStatus.cumplido,
          evidence: 'A',
        ),
        ComplianceItem(
          category: 'Uno',
          title: 'B',
          status: ComplianceStatus.parcial,
          evidence: 'B',
        ),
        ComplianceItem(
          category: 'Dos',
          title: 'C',
          status: ComplianceStatus.cumplido,
          evidence: 'C',
        ),
        ComplianceItem(
          category: 'Dos',
          title: 'D',
          status: ComplianceStatus.pendiente,
          evidence: 'D',
        ),
      ];
      final vm = ComplianceViewModel(items: items);

      expect(vm.categories, const ['Uno', 'Dos']);
      expect(vm.countFor(ComplianceStatus.cumplido), 2);
      expect(vm.countFor(ComplianceStatus.parcial), 1);
      expect(vm.countFor(ComplianceStatus.pendiente), 1);
      expect(vm.compliancePercent, 50);
      expect(vm.itemsFor('Uno'), hasLength(2));
      expect(vm.byCategory['Dos']?[ComplianceStatus.pendiente], 1);

      vm.dispose();
    });

    test('sin items el avance es cero', () {
      final vm = ComplianceViewModel(items: const <ComplianceItem>[]);

      expect(vm.total, 0);
      expect(vm.compliancePercent, 0);
      expect(vm.categories, isEmpty);
      expect(vm.totals[ComplianceStatus.cumplido], 0);

      vm.dispose();
    });
  });
}
