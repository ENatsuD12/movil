import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../commerce/commerce_models.dart';
import '../commerce/commerce_repository.dart';
import 'pos_shared.dart';
import 'viewmodels/pos_customers_view_model.dart';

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
  late final PosCustomersViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = PosCustomersViewModel(
      repository: widget.repository,
      isDemo: widget.isDemo,
      permissions: widget.permissions,
    );
    _vm.load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _vm.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _vm.onSearchChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_vm.loading) return const Center(child: CircularProgressIndicator());
    if (_vm.error != null) {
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
                Text(_vm.error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => _vm.load(),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    }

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
                onPressed: _vm.canCreate ? () => _showCreateDialog() : null,
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: const Text('Nuevo cliente'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _vm.customers.isEmpty
              ? const Center(child: Text('No hay clientes para mostrar.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: _vm.customers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final customer = _vm.customers[index];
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
    if (_vm.isDemo) {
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

    final account = await _vm.fetchAccount(customer.id);
    if (!mounted) return;
    if (account == null) {
      posSnack(
        context,
        _vm.actionError ?? 'No se pudo cargar la cuenta del cliente.',
        error: true,
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (context) =>
          _CustomerAccountDialog(viewModel: _vm, account: account),
    );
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

    if (save != true || !mounted) return;

    final outcome = await _vm.createCustomer(
      fullName: nameController.text,
      phone: phoneController.text,
      email: emailController.text,
    );
    if (!mounted) return;
    if (!outcome.isSuccess) {
      posSnack(context, outcome.message!, error: outcome.isError);
    }
  }
}

class _CustomerAccountDialog extends StatefulWidget {
  const _CustomerAccountDialog({
    required this.viewModel,
    required this.account,
  });

  final PosCustomersViewModel viewModel;
  final CustomerAccount account;

  @override
  State<_CustomerAccountDialog> createState() => _CustomerAccountDialogState();
}

class _CustomerAccountDialogState extends State<_CustomerAccountDialog> {
  late CustomerAccount _account = widget.account;
  bool _busy = false;

  Future<void> _pay() async {
    if (widget.viewModel.methods.isEmpty) {
      posSnack(context, 'No hay métodos de pago disponibles.', error: true);
      return;
    }

    final amountController = TextEditingController();
    final referenceController = TextEditingController();
    var methodId = widget.viewModel.methods.first.id;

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
                    for (final method in widget.viewModel.methods)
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

    if (save != true || !mounted) return;

    setState(() => _busy = true);
    final outcome = await widget.viewModel.pay(
      customerId: _account.customer.id,
      amount: amountController.text,
      paymentMethodId: methodId,
      reference: referenceController.text,
    );
    if (!mounted) return;
    if (!outcome.isSuccess) {
      setState(() => _busy = false);
      posSnack(context, outcome.message!, error: outcome.isError);
      return;
    }

    final result = outcome.value!;
    final updated = await widget.viewModel.fetchAccount(_account.customer.id);
    if (!mounted) return;
    setState(() {
      if (updated != null) _account = updated;
      _busy = false;
    });
    posSnack(
      context,
      'Abono aplicado. Nuevo saldo: ${money(result.balanceAfter)}',
    );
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
        if (widget.viewModel.canPay && _account.balance > 0)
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
