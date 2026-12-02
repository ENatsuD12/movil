import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../commerce/commerce_models.dart';
import '../../commerce/commerce_repository.dart';
import '../pos_demo_data.dart';
import '../pos_shared.dart';
import 'pos_view_model.dart';

/// Estado y lógica de la pestaña Historial del POS.
///
/// Carga ventas, detalle, comprobante, cancelación y devoluciones. La vista se
/// queda con los diálogos y controladores de captura.
class PosHistoryViewModel extends PoslyViewModel {
  PosHistoryViewModel({
    required this.repository,
    required this.isDemo,
    required this.permissions,
  }) : super(initialLoading: true);

  final CommerceRepository repository;
  final bool isDemo;
  final Set<String> permissions;

  List<SaleSummary> _sales = const <SaleSummary>[];
  String? _actionError;

  List<SaleSummary> get sales => _sales;

  /// Error de una acción puntual (detalle, comprobante, cancelación). No
  /// reemplaza al error de carga de la pestaña.
  String? get actionError => _actionError;

  bool canCancel(SaleDetail detail) =>
      detail.summary.status == 'confirmed' &&
      posCan(permissions, 'sales.cancel');

  bool canReturn(SaleDetail detail) =>
      detail.summary.status != 'cancelled' &&
      posCan(permissions, 'sales.refund');

  Future<void> reload() async {
    if (isDemo) {
      _sales = demoPosSales;
      setError(null);
      setLoading(false);
      notify();
      return;
    }

    setLoading(true);
    setError(null);
    try {
      final sales = await repository.fetchSales();
      if (isDisposed) return;
      _sales = sales;
      setError(null);
    } on ApiException catch (error) {
      setError(error.message);
    } finally {
      setLoading(false);
      notify();
    }
  }

  Future<SaleDetail?> fetchDetail(String id) async {
    _actionError = null;
    try {
      return await repository.fetchSale(id);
    } on ApiException catch (error) {
      _actionError = error.message;
      notify();
      return null;
    }
  }

  Future<ReceiptData?> fetchReceipt(String saleId) async {
    _actionError = null;
    try {
      return await repository.fetchReceipt(saleId);
    } on ApiException catch (error) {
      _actionError = error.message;
      notify();
      return null;
    }
  }

  Future<PosActionResult<bool>> cancelSale({
    required String saleId,
    required String reason,
    bool restock = false,
  }) async {
    final trimmed = reason.trim();
    if (trimmed.length < 10) {
      return const PosActionResult.failure(
        'El motivo debe tener al menos 10 caracteres.',
        isWarning: true,
      );
    }

    _actionError = null;
    try {
      await repository.cancelSale(
        saleId: saleId,
        reason: trimmed,
        restock: restock,
      );
      await reload();
      return const PosActionResult.success(true);
    } on ApiException catch (error) {
      _actionError = error.message;
      return PosActionResult.failure(error.message);
    }
  }

  Future<PosActionResult<bool>> returnSale({
    required String saleId,
    required Map<String, String> quantities,
    required String reason,
  }) async {
    final items = <Map<String, Object?>>[];
    quantities.forEach((itemId, raw) {
      final text = raw.trim().replaceAll(',', '.');
      final quantity = double.tryParse(text) ?? 0;
      if (quantity > 0) {
        items.add({'sale_item_id': itemId, 'quantity': quantity.toString()});
      }
    });

    final trimmed = reason.trim();
    if (trimmed.length < 3 || items.isEmpty) {
      return const PosActionResult.failure(
        'Captura al menos una cantidad y un motivo válido.',
        isWarning: true,
      );
    }

    _actionError = null;
    try {
      await repository.returnSale(
        saleId: saleId,
        items: items,
        reason: trimmed,
      );
      await reload();
      return const PosActionResult.success(true);
    } on ApiException catch (error) {
      _actionError = error.message;
      return PosActionResult.failure(error.message);
    }
  }
}
