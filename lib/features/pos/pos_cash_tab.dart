import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../commerce/commerce_models.dart';
import '../commerce/commerce_repository.dart';
import 'pos_shared.dart';
import 'viewmodels/pos_cash_view_model.dart';

class PosCashTab extends StatefulWidget {
  const PosCashTab({
    required this.repository,
    required this.isDemo,
    required this.permissions,
    super.key,
  });

  final CommerceRepository repository;
  final bool isDemo;
  final Set<String> permissions;

  @override
  State<PosCashTab> createState() => PosCashTabState();
}

class PosCashTabState extends State<PosCashTab> {
  late final PosCashViewModel _vm;
  final _openingController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _vm = PosCashViewModel(
      repository: widget.repository,
      isDemo: widget.isDemo,
      permissions: widget.permissions,
    );
    _vm.reload();
  }

  @override
  void dispose() {
    _openingController.dispose();
    _vm.dispose();
    super.dispose();
  }

  Future<void> reload() => _vm.reload();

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
                  onPressed: reload,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_vm.isDemo) {
      return Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 42,
                  color: PoslyColors.turquoise,
                ),
                const SizedBox(height: 10),
                Text(
                  'Caja no disponible en modo demostración',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Abre la app con una sesión real para operar caja.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!_vm.session.isOpen)
          _openSessionCard(context)
        else ...[
          _sessionCard(context),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: _vm.canAddMovement
                    ? () => _showMovementDialog(context)
                    : null,
                icon: const Icon(Icons.swap_vert_rounded),
                label: const Text('Registrar movimiento'),
              ),
              OutlinedButton.icon(
                onPressed: _vm.canClose
                    ? () => _showCloseDialog(context)
                    : null,
                icon: const Icon(Icons.lock_clock_outlined),
                label: const Text('Cerrar caja'),
              ),
              IconButton.filledTonal(
                tooltip: 'Actualizar',
                onPressed: reload,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Movimientos del turno',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (_vm.movements.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('Todavía no hay movimientos en este turno.'),
              ),
            )
          else
            for (final movement in _vm.movements)
              Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  leading: Icon(
                    movement.amount >= 0
                        ? Icons.arrow_downward_rounded
                        : Icons.arrow_upward_rounded,
                    color: movement.amount >= 0
                        ? const Color(0xFF22C55E)
                        : const Color(0xFFEF4444),
                  ),
                  title: Text(
                    movement.reason ?? movement.type.replaceAll('_', ' '),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    [
                      posDate(movement.occurredAt),
                      if (movement.performedBy != null) movement.performedBy!,
                    ].join(' · '),
                  ),
                  trailing: Text(
                    posAmount(movement.amount, sign: true),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: movement.amount >= 0
                          ? const Color(0xFF22C55E)
                          : const Color(0xFFEF4444),
                    ),
                  ),
                ),
              ),
        ],
      ],
    );
  }

  Widget _openSessionCard(BuildContext context) {
    final canOpen = _vm.canOpen;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: PoslyColors.turquoise,
                ),
                const SizedBox(width: 8),
                Text(
                  'Abrir caja',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text('Selecciona la caja y captura el fondo inicial.'),
            const SizedBox(height: 16),
            if (_vm.registers.isEmpty)
              const Text('No hay cajas activas disponibles.')
            else
              DropdownButtonFormField<String>(
                initialValue: _vm.registerId,
                decoration: const InputDecoration(
                  labelText: 'Caja',
                  prefixIcon: Icon(Icons.point_of_sale_outlined),
                ),
                items: [
                  for (final register in _vm.registers)
                    DropdownMenuItem(
                      value: register.id,
                      child: Text(
                        register.code == null
                            ? register.name
                            : '${register.name} (${register.code})',
                      ),
                    ),
                ],
                onChanged: _vm.setRegister,
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _openingController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Fondo inicial',
                prefixText: '\$ ',
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: canOpen && _vm.registerId != null
                  ? () async {
                      final outcome = await _vm.openSession(
                        _openingController.text,
                      );
                      if (!context.mounted) return;
                      if (!outcome.isSuccess) {
                        posSnack(
                          context,
                          outcome.message!,
                          error: outcome.isError,
                        );
                        return;
                      }
                      _openingController.clear();
                    }
                  : null,
              icon: const Icon(Icons.lock_open_rounded),
              label: const Text('Abrir caja'),
            ),
            if (!canOpen)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'No tienes permiso para abrir caja.',
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sessionCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: PoslyColors.turquoise,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Caja abierta · ${_vm.session.registerName ?? 'Caja'}',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                const Chip(label: Text('Turno activo')),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 26,
              runSpacing: 12,
              children: [
                _metric('Fondo inicial', money(_vm.session.openingAmount)),
                _metric('Efectivo esperado', money(_vm.session.expectedAmount)),
                _metric('Abierta', posDate(_vm.session.openedAt)),
              ],
            ),
          ],
        ),
      ),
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
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }

  Future<void> _showMovementDialog(BuildContext context) async {
    var type = 'cash_in';
    final amountController = TextEditingController();
    final reasonController = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Movimiento de caja'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Tipo'),
                  items: const [
                    DropdownMenuItem(value: 'cash_in', child: Text('Ingreso')),
                    DropdownMenuItem(value: 'cash_out', child: Text('Egreso')),
                    DropdownMenuItem(
                      value: 'withdrawal',
                      child: Text('Retiro'),
                    ),
                    DropdownMenuItem(
                      value: 'contribution',
                      child: Text('Aportación'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setDialogState(() => type = value);
                  },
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
                TextField(
                  controller: reasonController,
                  decoration: const InputDecoration(labelText: 'Motivo'),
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
      ),
    );

    if (saved != true || !context.mounted) return;

    final outcome = await _vm.addMovement(
      type: type,
      amount: amountController.text,
      reason: reasonController.text,
    );
    if (!context.mounted) return;
    if (!outcome.isSuccess) {
      posSnack(context, outcome.message!, error: outcome.isError);
    }
  }

  Future<void> _showCloseDialog(BuildContext context) async {
    final countedController = TextEditingController();
    final notesController = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar caja'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Efectivo esperado: ${money(_vm.session.expectedAmount)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: countedController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Efectivo contado',
                  prefixText: '\$ ',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                decoration: const InputDecoration(
                  labelText: 'Notas (opcional)',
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
            child: const Text('Cerrar turno'),
          ),
        ],
      ),
    );

    if (saved != true || !context.mounted) return;

    final outcome = await _vm.closeSession(
      countedAmount: countedController.text,
      notes: notesController.text,
    );
    if (!context.mounted) return;
    if (!outcome.isSuccess) {
      posSnack(context, outcome.message!, error: outcome.isError);
      return;
    }

    final result = outcome.value!;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Corte de caja'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Esperado: ${money(result.expectedAmount)}'),
            Text('Contado: ${money(result.countedAmount)}'),
            Text(
              'Diferencia: ${posAmount(result.differenceAmount, sign: true)}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }
}
