import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../commerce/commerce_models.dart';
import '../../commerce/commerce_repository.dart';
import '../../pos/pos_shared.dart';
import '../order_models.dart';
import '../orders_demo_data.dart';
import '../orders_repository.dart';

/// Estado y lógica de los pedidos Pick Up y su conciliación.
///
/// La vista (`OrdersScreen` y el diálogo de detalle) solo pinta y conserva
/// controladores y diálogos; las consultas, transiciones y permisos viven aquí.
class OrdersViewModel extends PoslyViewModel {
  OrdersViewModel({
    required ApiClient api,
    required String? token,
    required this.isDemo,
    required this.permissions,
  }) : _repository = OrdersRepository(api: api, token: token),
       _commerce = CommerceRepository(api: api, token: token),
       super(initialLoading: true);

  final OrdersRepository _repository;
  final CommerceRepository _commerce;
  final bool isDemo;
  final Set<String> permissions;

  List<OnlineOrderSummary> _orders = const <OnlineOrderSummary>[];
  List<OrderReconciliationRow> _reconciliation =
      const <OrderReconciliationRow>[];
  List<PaymentMethodOption> _methods = const <PaymentMethodOption>[];
  String? _statusFilter;
  bool _onlyReview = false;

  OnlineOrderDetail? _detail;
  OnlineOrderPayments _payments = const OnlineOrderPayments();
  bool _detailBusy = false;

  List<OnlineOrderSummary> get orders => _orders;

  List<OrderReconciliationRow> get reconciliation => _reconciliation;

  List<PaymentMethodOption> get methods => _methods;

  String? get statusFilter => _statusFilter;

  bool get onlyReview => _onlyReview;

  OnlineOrderDetail? get detail => _detail;

  OnlineOrderPayments get payments => _payments;

  bool get detailBusy => _detailBusy;

  int get pendingCount =>
      _orders.where((order) => order.status == 'pending_approval').length;

  int get readyCount =>
      _orders.where((order) => order.status == 'ready_for_pickup').length;

  int get reviewCount => _reconciliation.where((row) => row.needsReview).length;

  /// Los permisos vacíos significan que no se pudieron cargar; la UI deja
  /// pasar y el backend sigue siendo la autoridad.
  bool get canManage => !isDemo && posCan(permissions, 'sales.create');

  /// Solo se puede registrar un pago parcial en pedidos que ya tienen pagos
  /// en línea y siguen en un estado operable.
  bool get canRegisterPayment {
    final status = _detail?.summary.status;
    return canManage &&
        _payments.paidTotal > 0 &&
        !_payments.isPaid &&
        (status == 'approved' ||
            status == 'preparing' ||
            status == 'ready_for_pickup');
  }

  Future<void> load() async {
    setError(null);

    if (isDemo) {
      _orders = _statusFilter == null
          ? demoOnlineOrders
          : demoOnlineOrders
                .where((order) => order.status == _statusFilter)
                .toList();
      _methods = const [
        PaymentMethodOption(
          id: 'demo-cash',
          code: 'CASH',
          name: 'Efectivo',
          isDigital: false,
        ),
      ];
      _reconciliation = demoReconciliation;
      setLoading(false);
      notify();
      return;
    }

    setLoading(true);
    try {
      // Las tres consultas son independientes: una sola ráfaga paralela.
      final results = await Future.wait<Object?>([
        _repository.fetchOrders(status: _statusFilter),
        _commerce.fetchPaymentMethods().catchError(
          (_) => <PaymentMethodOption>[],
        ),
        _repository.fetchReconciliation(onlyReview: _onlyReview),
      ]);
      _orders = results[0] as List<OnlineOrderSummary>;
      _methods = results[1] as List<PaymentMethodOption>;
      _reconciliation = results[2] as List<OrderReconciliationRow>;
      setError(null);
    } on ApiException catch (error) {
      setError(error.message);
    } finally {
      setLoading(false);
      notify();
    }
  }

  Future<void> setStatusFilter(String? value) async {
    if (_statusFilter == value) return;
    _statusFilter = value;
    await load();
  }

  Future<void> setOnlyReview(bool value) async {
    if (_onlyReview == value) return;
    _onlyReview = value;
    await load();
  }

  /// Carga el detalle y los pagos del pedido. Devuelve `false` si falla para
  /// que la vista muestre el mensaje de [error].
  Future<bool> openOrder(String orderId) async {
    if (isDemo) {
      _detail = demoOnlineOrderDetail;
      _payments = demoOrderPayments;
      notify();
      return true;
    }

    setError(null);
    try {
      await _loadDetailData(orderId);
      return true;
    } on ApiException catch (error) {
      setError(error.message);
      return false;
    }
  }

  Future<void> refreshDetail() async {
    final id = _detail?.summary.id;
    if (isDemo || id == null) return;
    setError(null);
    try {
      await _loadDetailData(id);
    } on ApiException catch (error) {
      setError(error.message);
    }
  }

  Future<bool> approve() => _transition(_repository.approve);

  Future<bool> prepare() => _transition(_repository.prepare);

  Future<bool> ready() => _transition(_repository.ready);

  Future<bool> reject({String? note}) =>
      _transition((id) => _repository.reject(id, note: note));

  Future<bool> cancel({String? note}) =>
      _transition((id) => _repository.cancel(id, note: note));

  Future<OrderActionResult?> deliver({
    String? paymentMethodId,
    double? receivedAmount,
  }) async {
    final id = _detail?.summary.id;
    if (id == null || isDemo) return null;

    setError(null);
    _detailBusy = true;
    notify();
    try {
      final result = await _repository.deliver(
        id,
        paymentMethodId: paymentMethodId,
        receivedAmount: receivedAmount,
      );
      await _loadDetailData(id);
      return result;
    } on ApiException catch (error) {
      setError(error.message);
      return null;
    } finally {
      _detailBusy = false;
      notify();
    }
  }

  Future<bool> recordPayment({
    required String amount,
    String? paymentMethodId,
    String? reference,
  }) async {
    final id = _detail?.summary.id;
    if (id == null || isDemo) return false;

    setError(null);
    _detailBusy = true;
    notify();
    try {
      await _repository.recordPayment(
        id,
        amount: amount,
        paymentMethodId: paymentMethodId,
        reference: reference,
      );
      await _loadDetailData(id);
      return true;
    } on ApiException catch (error) {
      setError(error.message);
      return false;
    } finally {
      _detailBusy = false;
      notify();
    }
  }

  Future<bool> _transition(Future<void> Function(String id) action) async {
    final id = _detail?.summary.id;
    if (id == null || isDemo) return false;

    setError(null);
    _detailBusy = true;
    notify();
    try {
      await action(id);
      await _loadDetailData(id);
      return true;
    } on ApiException catch (error) {
      setError(error.message);
      return false;
    } finally {
      _detailBusy = false;
      notify();
    }
  }

  /// Detalle y pagos se piden en paralelo; un fallo de pagos no impide ver el
  /// detalle y conserva los pagos que ya se tenían.
  Future<void> _loadDetailData(String orderId) async {
    final results = await Future.wait<Object?>([
      _repository.fetchOrder(orderId),
      _repository.fetchPayments(orderId).catchError((_) => _payments),
    ]);
    _detail = results[0] as OnlineOrderDetail;
    _payments = results[1] as OnlineOrderPayments;
    notify();
  }
}
