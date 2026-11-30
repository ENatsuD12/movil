import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../commerce/commerce_models.dart';
import '../commerce/commerce_repository.dart';
import 'pos_demo_data.dart';
import 'pos_shared.dart';

class PosCustomersTab extends StatefulWidget {
  const PosCustomersTab({
    required this.repository,
    required this.isDemo,
    required this.permissions,
    super.key,
  });

  final CommerceRepository repository;
  final bool isDemo;
  final Set<String> permissions;

  @override
  State<PosCustomersTab> createState() => _PosCustomersTabState();
}

class _PosCustomersTabState extends State<PosCustomersTab> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  List<CustomerSummary> _customers = const <CustomerSummary>[];
  List<PaymentMethodOption> _methods = const <PaymentMethodOption>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load([String search = '']) async {
    if (widget.isDemo) {
      final term = search.trim().toLowerCase();
      if (!mounted) return;
      setState(() {
        _customers = demoPosCustomers.where((customer) {
          return customer.name.toLowerCase().contains(term) ||
              (customer.phone?.toLowerCase().contains(term) ?? false);
        }).toList();
        _methods = demoPosPaymentMethods;
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final customers = await widget.repository.searchCustomers(search);
      var methods = <PaymentMethodOption>[];
      try {
        methods = await widget.repository.fetchPaymentMethods();
      } on ApiException {
        methods = <PaymentMethodOption>[];
      }
      if (!mounted) return;
      setState(() {
        _customers = customers;
        _methods = methods;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _load(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 40,
                  color: PoslyColors.turquoise,
                ),
                const SizedBox(height: 10),
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => _load(),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final canCreate =
        !widget.isDemo && posCan(widget.permissions, 'customers.create');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: const InputDecoration(
                    labelText: 'Buscar cliente',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: canCreate ? () => _showCreateDialog() : null,
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: const Text('Nuevo cliente'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _customers.isEmpty
              ? const Center(child: Text('No hay clientes para mostrar.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: _customers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final customer = _customers[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: PoslyColors.turquoise.withValues(
                            alpha: 0.14,
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            color: PoslyColors.turquoise,
                          ),
                        ),
                        title: Text(
                          customer.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          [
                            if (customer.phone != null) customer.phone!,
                            'Saldo: ${money(customer.balance)}',
                            'Límite: ${money(customer.creditLimit)}',
                          ].join(' · '),
                        ),
                        trailing: customer.creditBlocked
                            ? const Chip(label: Text('Bloqueado'))
                            : const Icon(Icons.chevron_right_rounded),
                        onTap: () => _openAccount(customer),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _openAccount(CustomerSummary customer) async {
    if (widget.isDemo) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(customer.name),
          content: Text(
            'Saldo: ${money(customer.balance)}\n'
            'Límite: ${money(customer.creditLimit)}',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
          ],
        ),
      );
      return;
    }

    try {
      final account = await widget.repository.fetchCustomerAccount(customer.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => _CustomerAccountDialog(
          repository: widget.repository,
          account: account,
          methods: _methods,
          canPay: posCan(widget.permissions, 'customers.manage'),
          onUpdated: () => _load(_searchController.text),
        ),
      );
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    }
  }

  Future<void> _showCreateDialog() async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final emailController = TextEditingController();

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nuevo cliente'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nombre completo'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Teléfono'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Correo'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (save != true) return;
    final name = nameController.text.trim();
    if (name.isEmpty) {
      if (mounted) posSnack(context, 'El nombre es obligatorio.');
      return;
    }

    try {
      await widget.repository.createCustomer(
        fullName: name,
        phone: phoneController.text,
        email: emailController.text,
      );
      await _load(_searchController.text);
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    }
  }
}

class _CustomerAccountDialog extends StatefulWidget {
  const _CustomerAccountDialog({
    required this.repository,
    required this.account,
    required this.methods,
    required this.canPay,
    required this.onUpdated,
  });

  final CommerceRepository repository;
  final CustomerAccount account;
  final List<PaymentMethodOption> methods;
  final bool canPay;
  final VoidCallback onUpdated;

  @override
  State<_CustomerAccountDialog> createState() => _CustomerAccountDialogState();
}

class _CustomerAccountDialogState extends State<_CustomerAccountDialog> {
  late CustomerAccount _account = widget.account;
  bool _busy = false;

  Future<void> _pay() async {
    if (widget.methods.isEmpty) {
      posSnack(context, 'No hay métodos de pago disponibles.', error: true);
      return;
    }

    final amountController = TextEditingController();
    final referenceController = TextEditingController();
    var methodId = widget.methods.first.id;

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Abonar a cuenta'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Saldo actual: ${money(_account.balance)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Monto',
                    prefixText: '\$ ',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: methodId,
                  decoration: const InputDecoration(
                    labelText: 'Método de pago',
                  ),
                  items: [
                    for (final method in widget.methods)
                      DropdownMenuItem(
                        value: method.id,
                        child: Text(method.name),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setDialogState(() => methodId = value);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: referenceController,
                  decoration: const InputDecoration(
                    labelText: 'Referencia (opcional)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Abonar'),
            ),
          ],
        ),
      ),
    );

    if (save != true) return;
    final amount = amountController.text.trim().replaceAll(',', '.');
    if (amount.isEmpty || double.tryParse(amount) == null) {
      if (mounted) posSnack(context, 'Captura un monto válido.');
      return;
    }

    setState(() => _busy = true);
    try {
      final result = await widget.repository.payCustomer(
        customerId: _account.customer.id,
        amount: amount,
        paymentMethodId: methodId,
        reference: referenceController.text,
      );
      final updated = await widget.repository.fetchCustomerAccount(
        _account.customer.id,
      );
      if (!mounted) return;
      setState(() {
        _account = updated;
        _busy = false;
      });
      widget.onUpdated();
      posSnack(
        context,
        'Abono aplicado. Nuevo saldo: ${money(result.balanceAfter)}',
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      posSnack(context, error.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_account.customer.name),
      content: SizedBox(
        width: 430,
        child: ListView(
          shrinkWrap: true,
          children: [
            Wrap(
              spacing: 24,
              runSpacing: 10,
              children: [
                _metric('Saldo', money(_account.balance)),
                _metric('Límite', money(_account.creditLimit)),
                _metric(
                  'Crédito',
                  _account.creditBlocked ? 'Bloqueado' : 'Disponible',
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Movimientos de crédito',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            if (_account.entries.isEmpty)
              const Text('Sin movimientos de crédito.')
            else
              for (final entry in _account.entries.take(15))
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.description ?? entry.type),
                  subtitle: Text(posDate(entry.occurredAt)),
                  trailing: Text(
                    posAmount(entry.amount, sign: true),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: entry.amount >= 0
                          ? const Color(0xFFEF4444)
                          : const Color(0xFF22C55E),
                    ),
                  ),
                ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
        if (widget.canPay && _account.balance > 0)
          FilledButton.icon(
            onPressed: _busy ? null : _pay,
            icon: const Icon(Icons.payments_rounded),
            label: Text(_busy ? 'Procesando…' : 'Abonar'),
          ),
      ],
    );
  }

  Widget _metric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}
