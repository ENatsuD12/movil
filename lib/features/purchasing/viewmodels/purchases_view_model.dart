import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../commerce/commerce_models.dart';
import '../../commerce/commerce_repository.dart';
import '../../pos/pos_shared.dart';
import '../purchasing_demo_data.dart';
import '../purchasing_models.dart';
import '../purchasing_repository.dart';

/// Estado y lógica de compras registradas y su recepción/pago.
///
/// La vista (`PurchasesTab` y sus diálogos) conserva los controladores y el
/// layout; las consultas, el alta y los pagos viven aquí.
class PurchasesViewModel extends PoslyViewModel {
  PurchasesViewModel({
    required this.repository,
    required this.commerce,
    required this.isDemo,
    required this.permissions,
  }) : super(initialLoading: true);

  final PurchasingRepository repository;
  final CommerceRepository commerce;
  final bool isDemo;
  final Set<String> permissions;

  List<PurchaseSummary> _purchases = const <PurchaseSummary>[];
  List<SupplierSummary> _suppliers = const <SupplierSummary>[];
  List<PaymentMethodOption> _methods = const <PaymentMethodOption>[];
  PurchaseDetail? _purchaseDetail;
  bool _detailBusy = false;

  List<PurchaseSummary> get purchases => _purchases;

  List<SupplierSummary> get suppliers => _suppliers;

  List<PaymentMethodOption> get methods => _methods;

  PurchaseDetail? get purchaseDetail => _purchaseDetail;

  bool get detailBusy => _detailBusy;

  bool get canCreate => !isDemo && posCan(permissions, 'purchases.create');

  /// Solo se puede pagar una compra a crédito pendiente y con permiso.
  bool get canPayDetail {
    final summary = _purchaseDetail?.summary;
    return canCreate &&
        summary != null &&
        summary.condition == 'credit' &&
        summary.paymentStatus == 'pending';
  }

  Future<void> load() async {
    setError(null);

    if (isDemo) {
      _purchases = demoPurchases;
      _suppliers = demoSuppliers;
      _methods = const [
        PaymentMethodOption(
          id: 'demo-cash',
          code: 'CASH',
          name: 'Efectivo',
          isDigital: false,
        ),
      ];
      setLoading(false);
      notify();
      return;
    }

    setLoading(true);
    try {
      // Un fallo al cargar métodos de pago no impide ver las compras.
      final results = await Future.wait<Object?>([
        repository.fetchPurchases(),
        repository.fetchSuppliers(),
        commerce
            .fetchPaymentMethods()
            .catchError((_) => <PaymentMethodOption>[]),
      ]);
      _purchases = results[0] as List<PurchaseSummary>;
      _suppliers = results[1] as List<SupplierSummary>;
      _methods = results[2] as List<PaymentMethodOption>;
    } on ApiException catch (error) {
      setError(error.message);
    } finally {
      setLoading(false);
      notify();
    }
  }

  /// Carga el detalle de una compra antes de abrir su diálogo.
  Future<bool> openPurchase(String id) async {
    if (isDemo) return false;
    setError(null);
    try {
      _purchaseDetail = await repository.fetchPurchase(id);
      notify();
      return true;
    } on ApiException catch (error) {
      setError(error.message);
      return false;
    }
  }

  Future<void> refreshDetail() async {
    final id = _purchaseDetail?.summary.id;
    if (id == null || isDemo) return;
    setError(null);
    try {
      await _loadDetail(id);
    } on ApiException catch (error) {
      setError(error.message);
    }
  }

  /// Registra una compra y devuelve el resultado para el mensaje de la vista.
  /// Devuelve `null` si falla o no hay permiso (ver [error]).
  Future<PurchaseResult?> createPurchase({
    required String supplierId,
    required List<Map<String, Object?>> items,
    required String condition,
    String? paymentMethodId,
    String? invoiceReference,
    String? notes,
  }) async {
    if (!canCreate) return null;
    setError(null);
    try {
      final result = await repository.createPurchase(
        supplierId: supplierId,
        items: items,
        condition: condition,
        paymentMethodId: paymentMethodId,
        invoiceReference: invoiceReference,
        notes: notes,
      );
      await load();
      return result;
    } on ApiException catch (error) {
      setError(error.message);
      return null;
    }
  }

  Future<bool> pay({
    required String paymentMethodId,
    String? reference,
  }) async {
    final id = _purchaseDetail?.summary.id;
    if (id == null || !canPayDetail) return false;

    setError(null);
    _detailBusy = true;
    notify();
    try {
      await repository.payPurchase(
        purchaseId: id,
        paymentMethodId: paymentMethodId,
        reference: reference,
      );
      await _loadDetail(id);
      return true;
    } on ApiException catch (error) {
      setError(error.message);
      return false;
    } finally {
      _detailBusy = false;
      notify();
    }
  }

  Future<void> _loadDetail(String id) async {
    _purchaseDetail = await repository.fetchPurchase(id);
    notify();
  }
}
