import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../commerce/commerce_models.dart';
import '../commerce/commerce_repository.dart';
import 'pos_shared.dart';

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
  CashSessionState _session = const CashSessionState();
  List<CashRegister> _registers = const <CashRegister>[];
  List<CashMovement> _movements = const <CashMovement>[];
  bool _loading = true;
  String? _error;
  String? _registerId;
  final _openingController = TextEditingController();

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void dispose() {
    _openingController.dispose();
    super.dispose();
  }

  Future<void> reload() async {
    if (widget.isDemo) {
      if (!mounted) return;
      setState(() => _loading = false);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final session = await widget.repository.fetchCashSession();
      var movements = <CashMovement>[];
      var registers = <CashRegister>[];
      if (session.isOpen) {
        movements = await widget.repository.fetchCashMovements();
      } else {
        registers = await widget.repository.fetchCashRegisters();
      }
      if (!mounted) return;
      setState(() {
        _session = session;
        _movements = movements;
        _registers = registers;
        _registerId ??= registers.isEmpty ? null : registers.first.id;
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

  bool _canWrite(String permission) =>
      !widget.isDemo && posCan(widget.permissions, permission);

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

    if (widget.isDemo) {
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
        if (!_session.isOpen)
          _openSessionCard(context)
        else ...[
          _sessionCard(context),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: _canWrite('cash.movements')
                    ? () => _showMovementDialog(context)
                    : null,
                icon: const Icon(Icons.swap_vert_rounded),
                label: const Text('Registrar movimiento'),
              ),
              OutlinedButton.icon(
                onPressed: _canWrite('cash.close')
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
          if (_movements.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('Todavía no hay movimientos en este turno.'),
              ),
            )
          else
            for (final movement in _movements)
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
    final canOpen = _canWrite('cash.open');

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
            if (_registers.isEmpty)
              const Text('No hay cajas activas disponibles.')
            else
              DropdownButtonFormField<String>(
                initialValue: _registerId,
                decoration: const InputDecoration(
                  labelText: 'Caja',
                  prefixIcon: Icon(Icons.point_of_sale_outlined),
                ),
                items: [
                  for (final register in _registers)
                    DropdownMenuItem(
                      value: register.id,
                      child: Text(
                        register.code == null
                            ? register.name
                            : '${register.name} (${register.code})',
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _registerId = value),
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
              onPressed: canOpen && _registerId != null
                  ? () async {
                      final amount = _openingController.text.trim().replaceAll(
                        ',',
                        '.',
                      );
                      if (amount.isEmpty || double.tryParse(amount) == null) {
                        posSnack(context, 'Captura un fondo inicial válido.');
                        return;
                      }
                      try {
                        await widget.repository.openCashSession(
                          cashRegisterId: _registerId!,
                          openingAmount: amount,
                        );
                        _openingController.clear();
                        await reload();
                      } on ApiException catch (error) {
                        if (context.mounted) {
                          posSnack(context, error.message, error: true);
                        }
                      }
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
                    'Caja abierta · ${_session.registerName ?? 'Caja'}',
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
                _metric('Fondo inicial', money(_session.openingAmount)),
                _metric('Efectivo esperado', money(_session.expectedAmount)),
                _metric('Abierta', posDate(_session.openedAt)),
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

    if (saved != true) return;
    final amount = amountController.text.trim().replaceAll(',', '.');
    final reason = reasonController.text.trim();
    if (amount.isEmpty ||
        double.tryParse(amount) == null ||
        reason.length < 3) {
      if (context.mounted) posSnack(context, 'Captura monto y motivo válidos.');
      return;
    }
    try {
      await widget.repository.addCashMovement(
        type: type,
        amount: amount,
        reason: reason,
      );
      await reload();
    } on ApiException catch (error) {
      if (context.mounted) posSnack(context, error.message, error: true);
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
                'Efectivo esperado: ${money(_session.expectedAmount)}',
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

    if (saved != true) return;
    final counted = countedController.text.trim().replaceAll(',', '.');
    if (counted.isEmpty || double.tryParse(counted) == null) {
      if (context.mounted) posSnack(context, 'Captura el efectivo contado.');
      return;
    }

    try {
      final result = await widget.repository.closeCashSession(
        sessionId: _session.sessionId!,
        countedAmount: counted,
        notes: notesController.text,
      );
      await reload();
      if (!context.mounted) return;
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
    } on ApiException catch (error) {
      if (context.mounted) posSnack(context, error.message, error: true);
    }
  }
}
