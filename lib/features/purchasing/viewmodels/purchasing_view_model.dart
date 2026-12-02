import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../catalog/catalog_repository.dart';
import '../../commerce/commerce_repository.dart';
import '../../pos/pos_shared.dart';
import '../purchasing_repository.dart';

/// Estado de la pantalla de Compras y punto de composición del módulo.
///
/// Posee los repositorios compartidos por las pestañas y el estado de la
/// pestaña activa. Cada pestaña crea su propio ViewModel a partir de estas
/// dependencias para que conserve su constructor público.
class PurchasingViewModel extends PoslyViewModel {
  PurchasingViewModel({
    required ApiClient api,
    required String? token,
    required this.isDemo,
    required this.permissions,
  }) : repository = PurchasingRepository(api: api, token: token),
       catalog = CatalogRepository(api: api, token: token),
       commerce = CommerceRepository(api: api, token: token);

  final PurchasingRepository repository;
  final CatalogRepository catalog;
  final CommerceRepository commerce;

  final bool isDemo;
  final Set<String> permissions;

  static const int tabCount = 4;

  int _activeTab = 0;

  int get activeTab => _activeTab;

  bool get canManageSuppliers =>
      !isDemo && posCan(permissions, 'suppliers.manage');

  bool get canCreatePurchases =>
      !isDemo && posCan(permissions, 'purchases.create');

  void selectTab(int index) {
    if (index < 0 || index >= tabCount || index == _activeTab) return;
    _activeTab = index;
    notify();
  }
}
