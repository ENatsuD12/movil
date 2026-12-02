import 'dart:async';

import '../../../core/api/api_client.dart';
import '../../../core/mvvm/posly_view_model.dart';
import '../../commerce/commerce_models.dart';
import '../../commerce/commerce_repository.dart';
import '../pos_demo_data.dart';
import '../pos_shared.dart';
import 'pos_view_model.dart';

/// Estado y lógica de la pestaña Clientes del POS.
///
/// Búsqueda, alta, cuenta de crédito y abonos. La vista solo pinta y captura
/// texto en los diálogos.
class PosCustomersViewModel extends PoslyViewModel {
  PosCustomersViewModel({
    required this.repository,
    required this.isDemo,
    required this.permissions,
  }) : super(initialLoading: true);

  final CommerceRepository repository;
  final bool isDemo;
  final Set<String> permissions;

  Timer? _debounce;
  List<CustomerSummary> _customers = const <CustomerSummary>[];
  List<PaymentMethodOption> _methods = const <PaymentMethodOption>[];
  String _search = '';
  String? _actionError;

  List<CustomerSummary> get customers => _customers;

  List<PaymentMethodOption> get methods => _methods;

  String get searchTerm => _search;

  String? get actionError => _actionError;

  bool get canCreate => !isDemo && posCan(permissions, 'customers.create');

  bool get canPay => posCan(permissions, 'customers.manage');

  Future<void> load([String search = '']) async {
    _debounce?.cancel();
    _search = search;

    if (isDemo) {
      final term = search.trim().toLowerCase();
      _customers = demoPosCustomers.where((customer) {
        return customer.name.toLowerCase().contains(term) ||
            (customer.phone?.toLowerCase().contains(term) ?? false);
      }).toList();
      _methods = demoPosPaymentMethods;
      setError(null);
      setLoading(false);
      notify();
      return;
    }

    setLoading(true);
    setError(null);
    try {
      final customers = await repository.searchCustomers(search);
      var methods = <PaymentMethodOption>[];
      try {
        methods = await repository.fetchPaymentMethods();
      } on ApiException {
        methods = <PaymentMethodOption>[];
      }
      if (isDisposed) return;
      _customers = customers;
      _methods = methods;
      setError(null);
    } on ApiException catch (error) {
      setError(error.message);
    } finally {
      setLoading(false);
      notify();
    }
  }

  void onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      load(value);
    });
  }

  Future<PosActionResult<bool>> createCustomer({
    required String fullName,
    String? phone,
    String? email,
  }) async {
    final name = fullName.trim();
    if (name.isEmpty) {
      return const PosActionResult.failure(
        'El nombre es obligatorio.',
        isWarning: true,
      );
    }

    _actionError = null;
    try {
      await repository.createCustomer(
        fullName: name,
        phone: phone,
        email: email,
      );
      await load(_search);
      return const PosActionResult.success(true);
    } on ApiException catch (error) {
      _actionError = error.message;
      return PosActionResult.failure(error.message);
    }
  }

  Future<CustomerAccount?> fetchAccount(String id) async {
    _actionError = null;
    try {
      return await repository.fetchCustomerAccount(id);
    } on ApiException catch (error) {
      _actionError = error.message;
      notify();
      return null;
    }
  }

  Future<PosActionResult<CustomerPaymentResult>> pay({
    required String customerId,
    required String amount,
    required String paymentMethodId,
    String? reference,
  }) async {
    if (_methods.isEmpty) {
      return const PosActionResult.failure(
        'No hay métodos de pago disponibles.',
      );
    }

    final parsedAmount = amount.trim().replaceAll(',', '.');
    if (parsedAmount.isEmpty || double.tryParse(parsedAmount) == null) {
      return const PosActionResult.failure(
        'Captura un monto válido.',
        isWarning: true,
      );
    }

    _actionError = null;
    try {
      final result = await repository.payCustomer(
        customerId: customerId,
        amount: parsedAmount,
        paymentMethodId: paymentMethodId,
        reference: reference,
      );
      await load(_search);
      return PosActionResult.success(result);
    } on ApiException catch (error) {
      _actionError = error.message;
      return PosActionResult.failure(error.message);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
