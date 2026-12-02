import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../pos/pos_shared.dart';
import '../purchasing_demo_data.dart';
import '../purchasing_models.dart';
import '../purchasing_repository.dart';

/// Estado y lógica de visitas de proveedor y ofertas pendientes.
///
/// La vista (`VisitsOffersTab` y el diálogo de detalle) solo pinta; las
/// consultas, decisiones y permisos viven aquí.
class VisitsViewModel extends PoslyViewModel {
  VisitsViewModel({
    required this.repository,
    required this.isDemo,
    required this.permissions,
  }) : super(initialLoading: true);

  final PurchasingRepository repository;
  final bool isDemo;
  final Set<String> permissions;

  List<SupplierVisitSummary> _visits = const <SupplierVisitSummary>[];
  List<SupplierOffer> _offers = const <SupplierOffer>[];
  List<SupplierSummary> _suppliers = const <SupplierSummary>[];
  SupplierVisitDetail? _visitDetail;
  bool _detailBusy = false;

  List<SupplierVisitSummary> get visits => _visits;

  List<SupplierOffer> get offers => _offers;

  List<SupplierSummary> get suppliers => _suppliers;

  SupplierVisitDetail? get visitDetail => _visitDetail;

  bool get detailBusy => _detailBusy;

  bool get canManage => !isDemo && posCan(permissions, 'suppliers.manage');

  Future<void> load() async {
    setError(null);

    if (isDemo) {
      _visits = demoVisits;
      _offers = demoOffers;
      _suppliers = demoSuppliers;
      setLoading(false);
      notify();
      return;
    }

    setLoading(true);
    try {
      // Las tres consultas son independientes: una sola ráfaga paralela.
      final results = await Future.wait<Object?>([
        repository.fetchVisits(),
        repository.fetchOffers(),
        repository.fetchSuppliers(),
      ]);
      _visits = results[0] as List<SupplierVisitSummary>;
      _offers = results[1] as List<SupplierOffer>;
      _suppliers = results[2] as List<SupplierSummary>;
    } on ApiException catch (error) {
      setError(error.message);
    } finally {
      setLoading(false);
      notify();
    }
  }

  Future<bool> createVisit({
    required String supplierId,
    DateTime? scheduledFor,
    String? notes,
  }) async {
    if (!canManage) return false;
    setError(null);
    try {
      await repository.createVisit(
        supplierId: supplierId,
        scheduledFor: scheduledFor,
        notes: notes,
      );
      await load();
      return true;
    } on ApiException catch (error) {
      setError(error.message);
      return false;
    }
  }

  Future<bool> createOffer({
    required String supplierId,
    required String productId,
    required String price,
    required String factor,
  }) async {
    if (!canManage) return false;
    setError(null);
    try {
      await repository.createOffer(
        supplierId: supplierId,
        productId: productId,
        price: price,
        factor: factor,
      );
      await load();
      return true;
    } on ApiException catch (error) {
      setError(error.message);
      return false;
    }
  }

  Future<bool> decideOffer(SupplierOffer offer, bool approve) async {
    if (!canManage) return false;
    setError(null);
    try {
      if (approve) {
        await repository.approveOffer(offer.id);
      } else {
        await repository.rejectOffer(offer.id);
      }
      await load();
      return true;
    } on ApiException catch (error) {
      setError(error.message);
      return false;
    }
  }

  /// Carga el detalle de una visita antes de abrir su diálogo.
  Future<bool> openVisit(String id) async {
    if (isDemo) return false;
    setError(null);
    try {
      _visitDetail = await repository.fetchVisit(id);
      notify();
      return true;
    } on ApiException catch (error) {
      setError(error.message);
      return false;
    }
  }

  /// Vuelve a pedir el detalle abierto (por ejemplo, tras otra edición).
  Future<void> refreshDetail() async {
    final id = _visitDetail?.summary.id;
    if (id == null || isDemo) return;
    setError(null);
    try {
      await _loadDetail(id);
    } on ApiException catch (error) {
      setError(error.message);
    }
  }

  Future<bool> setStatus(String status) async {
    final id = _visitDetail?.summary.id;
    if (id == null || !canManage) return false;

    setError(null);
    _detailBusy = true;
    notify();
    try {
      await repository.updateVisit(id, status: status);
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

  Future<bool> addVisitItem({
    required String productId,
    double offered = 0,
    double purchased = 0,
    double pending = 0,
    double? offeredPrice,
    String status = 'offered',
    String? reason,
  }) async {
    final id = _visitDetail?.summary.id;
    if (id == null || !canManage) return false;

    setError(null);
    _detailBusy = true;
    notify();
    try {
      await repository.addVisitItem(
        visitId: id,
        productId: productId,
        offered: offered,
        purchased: purchased,
        pending: pending,
        offeredPrice: offeredPrice,
        status: status,
        reason: reason,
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
    _visitDetail = await repository.fetchVisit(id);
    notify();
  }
}
