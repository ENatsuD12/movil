import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/catalog/viewmodels/catalog_view_model.dart';

void main() {
  group('CatalogViewModel', () {
    test('carga productos y opciones en modo demo', () async {
      final vm = CatalogViewModel(
        api: ApiClient(),
        token: null,
        isDemo: true,
        permissions: const <String>{},
      );

      await vm.load();

      expect(vm.loading, isFalse);
      expect(vm.products, isNotEmpty);
      expect(vm.options.units, isNotEmpty);
      expect(vm.error, isNull);

      vm.dispose();
    });

    test('filtra productos por nombre en modo demo', () async {
      final vm = CatalogViewModel(
        api: ApiClient(),
        token: null,
        isDemo: true,
        permissions: const <String>{},
      );

      await vm.load('refresco');

      expect(vm.products, isNotEmpty);
      expect(
        vm.products.every(
          (product) => product.name.toLowerCase().contains('refresco'),
        ),
        isTrue,
      );

      vm.dispose();
    });

    test('calcula permisos de crear y editar fuera de demo', () {
      final vm = CatalogViewModel(
        api: ApiClient(),
        token: null,
        isDemo: false,
        permissions: const {'catalog.products.create'},
      );

      expect(vm.canCreate, isTrue);
      expect(vm.canEdit, isFalse);

      vm.dispose();
    });

    test('en demo no permite crear ni editar', () {
      final vm = CatalogViewModel(
        api: ApiClient(),
        token: null,
        isDemo: true,
        permissions: const {'catalog.products.create', 'catalog.products.update'},
      );

      expect(vm.canCreate, isFalse);
      expect(vm.canEdit, isFalse);

      vm.dispose();
    });
  });
}
