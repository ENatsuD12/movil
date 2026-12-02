import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../commerce/commerce_models.dart';
import '../../commerce/commerce_repository.dart';
import '../pos_shared.dart';
import 'pos_view_model.dart';

/// Estado y lógica de la pestaña Caja del POS.
///
/// Maneja la sesión actual, cajas disponibles, movimientos del turno,
/// apertura y cierre. La vista conserva los diálogos y sus controladores.
class PosCashViewModel extends PoslyViewModel {
  PosCashViewModel({
    required this.repository,
    required this.isDemo,
    required this.permissions,
  }) : super(initialLoading: true);

  final CommerceRepository repository;
  final bool isDemo;
  final Set<String> permissions;

  CashSessionState _session = const CashSessionState();
  List<CashRegister> _registers = const <CashRegister>[];
  List<CashMovement> _movements = const <CashMovement>[];
  String? _registerId;

  CashSessionState get session => _session;

  List<CashRegister> get registers => _registers;

  List<CashMovement> get movements => _movements;

  String? get registerId => _registerId;

  bool get canOpen => canWrite('cash.open');

  bool get canAddMovement => canWrite('cash.movements');

  bool get canClose => canWrite('cash.close');

  bool canWrite(String permission) =>
      !isDemo && posCan(permissions, permission);

  void setRegister(String? id) {
    if (_registerId == id) return;
    _registerId = id;
    notify();
  }

  Future<void> reload() async {
    if (isDemo) {
      setError(null);
      setLoading(false);
      notify();
      return;
    }

    setLoading(true);
    setError(null);
    try {
      final session = await repository.fetchCashSession();
      var movements = <CashMovement>[];
      var registers = <CashRegister>[];
      if (session.isOpen) {
        movements = await repository.fetchCashMovements();
      } else {
        registers = await repository.fetchCashRegisters();
      }
      if (isDisposed) return;
      _session = session;
      _movements = movements;
      _registers = registers;
      _registerId ??= registers.isEmpty ? null : registers.first.id;
      setError(null);
    } on ApiException catch (error) {
      setError(error.message);
    } finally {
      setLoading(false);
      notify();
    }
  }

  Future<PosActionResult<bool>> openSession(String openingAmount) async {
    final amount = openingAmount.trim().replaceAll(',', '.');
    if (amount.isEmpty || double.tryParse(amount) == null) {
      return const PosActionResult.failure(
        'Captura un fondo inicial válido.',
        isWarning: true,
      );
    }

    final registerId = _registerId;
    if (registerId == null) {
      return const PosActionResult.failure(
        'Selecciona una caja para abrir el turno.',
        isWarning: true,
      );
    }

    try {
      await repository.openCashSession(
        cashRegisterId: registerId,
        openingAmount: amount,
      );
      await reload();
      return const PosActionResult.success(true);
    } on ApiException catch (error) {
      return PosActionResult.failure(error.message);
    }
  }

  Future<PosActionResult<bool>> addMovement({
    required String type,
    required String amount,
    required String reason,
  }) async {
    final parsedAmount = amount.trim().replaceAll(',', '.');
    final trimmedReason = reason.trim();
    if (parsedAmount.isEmpty ||
        double.tryParse(parsedAmount) == null ||
        trimmedReason.length < 3) {
      return const PosActionResult.failure(
        'Captura monto y motivo válidos.',
        isWarning: true,
      );
    }

    try {
      await repository.addCashMovement(
        type: type,
        amount: parsedAmount,
        reason: trimmedReason,
      );
      await reload();
      return const PosActionResult.success(true);
    } on ApiException catch (error) {
      return PosActionResult.failure(error.message);
    }
  }

  Future<PosActionResult<CashCloseResult>> closeSession({
    required String countedAmount,
    required String notes,
  }) async {
    final counted = countedAmount.trim().replaceAll(',', '.');
    if (counted.isEmpty || double.tryParse(counted) == null) {
      return const PosActionResult.failure(
        'Captura el efectivo contado.',
        isWarning: true,
      );
    }

    final sessionId = _session.sessionId;
    if (sessionId == null) {
      return const PosActionResult.failure(
        'No hay una caja abierta para cerrar.',
        isWarning: true,
      );
    }

    try {
      final result = await repository.closeCashSession(
        sessionId: sessionId,
        countedAmount: counted,
        notes: notes,
      );
      await reload();
      return PosActionResult.success(result);
    } on ApiException catch (error) {
      return PosActionResult.failure(error.message);
    }
  }
}
