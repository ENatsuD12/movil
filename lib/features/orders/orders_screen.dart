import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../commerce/commerce_models.dart';
import '../commerce/commerce_repository.dart';
import '../pos/pos_shared.dart';
import 'order_models.dart';
import 'orders_demo_data.dart';
import 'orders_repository.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({
    required this.api,
    required this.token,
    required this.isDemo,
    required this.permissions,
    super.key,
  });

  final ApiClient api;
  final String? token;
  final bool isDemo;
  final Set<String> permissions;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late final OrdersRepository _repository;
  late final CommerceRepository _commerce;
  List<OnlineOrderSummary> _orders = const <OnlineOrderSummary>[];
  List<OrderReconciliationRow> _reconciliation =
      const <OrderReconciliationRow>[];
  List<PaymentMethodOption> _methods = const <PaymentMethodOption>[];
  bool _loading = true;
  String? _error;
  String? _statusFilter;
  bool _onlyReview = false;

  bool get _canManage =>
      !widget.isDemo && posCan(widget.permissions, 'sales.create');

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _repository = OrdersRepository(api: widget.api, token: widget.token);
    _commerce = CommerceRepository(api: widget.api, token: widget.token);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (widget.isDemo) {
      if (!mounted) return;
      setState(() {
        _orders = demoOnlineOrders
            .where(
              (order) => _statusFilter == null || order.status == _statusFilter,
            )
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
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final orders = await _repository.fetchOrders(status: _statusFilter);
      var methods = <PaymentMethodOption>[];
      try {
        methods = await _commerce.fetchPaymentMethods();
      } on ApiException {
        methods = <PaymentMethodOption>[];
      }
      final reconciliation = await _repository.fetchReconciliation(
        onlyReview: _onlyReview,
      );
      if (!mounted) return;
      setState(() {
        _orders = orders;
        _methods = methods;
        _reconciliation = reconciliation;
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

  Future<void> _openOrder(OnlineOrderSummary order) async {
    if (widget.isDemo) {
      await showDialog<void>(
        context: context,
        builder: (context) => _OrderDetailDialog(
          repository: _repository,
          methods: _methods,
          initial: demoOnlineOrderDetail,
          payments: demoOrderPayments,
          canManage: false,
          onChange: _load,
        ),
      );
      return;
    }

    try {
      final detail = await _repository.fetchOrder(order.id);
      OnlineOrderPayments payments;
      try {
        payments = await _repository.fetchPayments(order.id);
      } on ApiException {
        payments = const OnlineOrderPayments();
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => _OrderDetailDialog(
          repository: _repository,
          methods: _methods,
          initial: detail,
          payments: payments,
          canManage: _canManage,
          onChange: _load,
        ),
      );
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    }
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
                  onPressed: _load,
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
        if (widget.isDemo)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: PoslyColors.turquoise.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Modo demostración: los cambios de estado y pagos no se guardan.',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        Material(
          color: Theme.of(context).colorScheme.surface,
          child: TabBar(
            controller: _tabs,
            tabs: const [
              Tab(icon: Icon(Icons.shopping_bag_outlined), text: 'Pedidos'),
              Tab(icon: Icon(Icons.fact_check_outlined), text: 'Conciliación'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [_ordersTab(), _reconciliationTab()],
          ),
        ),
      ],
    );
  }

  Widget _ordersTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String?>(
                  initialValue: _statusFilter,
                  decoration: const InputDecoration(labelText: 'Estado'),
                  items: const [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Todos'),
                    ),
                    DropdownMenuItem(
                      value: 'pending_approval',
                      child: Text('Pendiente de aprobación'),
                    ),
                    DropdownMenuItem(
                      value: 'approved',
                      child: Text('Aprobado'),
                    ),
                    DropdownMenuItem(
                      value: 'preparing',
                      child: Text('En preparación'),
                    ),
                    DropdownMenuItem(
                      value: 'ready_for_pickup',
                      child: Text('Listo para recoger'),
                    ),
                    DropdownMenuItem(
                      value: 'delivered',
                      child: Text('Entregado'),
                    ),
                    DropdownMenuItem(
                      value: 'cancelled',
                      child: Text('Cancelado'),
                    ),
                    DropdownMenuItem(
                      value: 'rejected',
                      child: Text('Rechazado'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() => _statusFilter = value);
                    _load();
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Actualizar',
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        Expanded(
          child: _orders.isEmpty
              ? const Center(child: Text('No hay pedidos para este filtro.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  itemCount: _orders.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final order = _orders[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _statusColor(order.status)
                              .withValues(alpha: 0.14),
                          child: Icon(
                            Icons.shopping_bag_outlined,
                            color: _statusColor(order.status),
                          ),
                        ),
                        title: Text(
                          order.number,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${order.customerName ?? 'Cliente'} · '
                          '${_statusLabel(order.status)} · '
                          '${money(order.total)}',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _openOrder(order),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _reconciliationTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Conciliación de pagos',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              FilterChip(
                label: const Text('Solo revisar'),
                selected: _onlyReview,
                onSelected: (value) {
                  setState(() => _onlyReview = value);
                  _load();
                },
              ),
              const SizedBox(width: 4),
              IconButton.filledTonal(
                tooltip: 'Actualizar',
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        Expanded(
          child: _reconciliation.isEmpty
              ? const Center(child: Text('No hay pedidos por conciliar.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  itemCount: _reconciliation.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final row = _reconciliation[index];
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          row.needsReview
                              ? Icons.warning_amber_rounded
                              : Icons.check_circle_outline_rounded,
                          color: row.needsReview
                              ? const Color(0xFFF59E0B)
                              : const Color(0xFF22C55E),
                        ),
                        title: Text(
                          row.number,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Total ${money(row.orderTotal)} · '
                          'Pagado ${money(row.paidTotal)}',
                        ),
                        trailing: Text(
                          money(row.difference),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: row.needsReview
                                ? const Color(0xFFF59E0B)
                                : null,
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Color _statusColor(String status) => switch (status) {
    'pending_approval' => const Color(0xFFF59E0B),
    'approved' || 'preparing' => PoslyColors.turquoise,
    'ready_for_pickup' => const Color(0xFF22C55E),
    'delivered' => const Color(0xFF22C55E),
    'cancelled' || 'rejected' => const Color(0xFFEF4444),
    _ => PoslyColors.turquoise,
  };

  String _statusLabel(String status) => switch (status) {
    'pending_approval' => 'Pendiente',
    'approved' => 'Aprobado',
    'preparing' => 'En preparación',
    'ready_for_pickup' => 'Listo para recoger',
    'delivered' => 'Entregado',
    'cancelled' => 'Cancelado',
    'rejected' => 'Rechazado',
    _ => status,
  };
}

class _OrderDetailDialog extends StatefulWidget {
  const _OrderDetailDialog({
    required this.repository,
    required this.methods,
    required this.initial,
    required this.payments,
    required this.canManage,
    required this.onChange,
  });

  final OrdersRepository repository;
  final List<PaymentMethodOption> methods;
  final OnlineOrderDetail initial;
  final OnlineOrderPayments payments;
  final bool canManage;
  final VoidCallback onChange;

  @override
  State<_OrderDetailDialog> createState() => _OrderDetailDialogState();
}

class _OrderDetailDialogState extends State<_OrderDetailDialog> {
  late OnlineOrderDetail _detail = widget.initial;
  late OnlineOrderPayments _payments = widget.payments;
  bool _busy = false;

  Future<void> _reload() async {
    final detail = await widget.repository.fetchOrder(_detail.summary.id);
    var payments = _payments;
    try {
      payments = await widget.repository.fetchPayments(_detail.summary.id);
    } on ApiException {
      payments = _payments;
    }
    if (!mounted) return;
    setState(() {
      _detail = detail;
      _payments = payments;
    });
    widget.onChange();
  }

  Future<void> _action(String action) async {
    setState(() => _busy = true);
    try {
      switch (action) {
        case 'approve':
          await widget.repository.approve(_detail.summary.id);
        case 'prepare':
          await widget.repository.prepare(_detail.summary.id);
        case 'ready':
          await widget.repository.ready(_detail.summary.id);
        case 'reject':
          final note = await _askNote('Rechazar pedido');
          if (note == null) return;
          await widget.repository.reject(_detail.summary.id, note: note);
        case 'cancel':
          final note = await _askNote('Cancelar pedido');
          if (note == null) return;
          await widget.repository.cancel(_detail.summary.id, note: note);
        case 'deliver':
          final delivered = await _deliver();
          if (!delivered) return;
        case 'payment':
          final paid = await _recordPayment();
          if (!paid) return;
      }
      await _reload();
    } on ApiException catch (error) {
      if (mounted) posSnack(context, error.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _askNote(String title) async {
    final controller = TextEditingController();
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Nota (opcional)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    return save == true ? controller.text : null;
  }

  Future<bool> _deliver() async {
    String? methodId = widget.methods.isEmpty ? null : widget.methods.first.id;
    final received = TextEditingController();
    final prepaid = _payments.isPaid;

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Entregar pedido'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Total: ${money(_detail.summary.total)} · '
                  'Pagado en línea: ${money(_payments.paidTotal)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (!prepaid) ...[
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
                      if (value != null) {
                        setDialogState(() => methodId = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: received,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Efectivo recibido',
                      prefixText: '\$ ',
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Volver'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Entregar'),
            ),
          ],
        ),
      ),
    );

    if (save != true) return false;
    if (!prepaid && methodId == null) return false;
    final receivedValue = received.text.trim().isEmpty
        ? null
        : double.tryParse(received.text.replaceAll(',', '.'));
    final result = await widget.repository.deliver(
      _detail.summary.id,
      paymentMethodId: prepaid ? null : methodId,
      receivedAmount: receivedValue,
    );
    if (!mounted) return false;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(result.saleNumber ?? result.number),
        content: Text(
          'Pedido entregado.\n'
          '${result.total == null ? '' : 'Venta total: ${money(result.total!)}'}',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
    return true;
  }

  Future<bool> _recordPayment() async {
    final amount = TextEditingController();
    final reference = TextEditingController();
    String? methodId = widget.methods.isEmpty ? null : widget.methods.first.id;

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Registrar pago en línea'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: amount,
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
                    if (value != null) {
                      setDialogState(() => methodId = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reference,
                  decoration: const InputDecoration(
                    labelText: 'Referencia externa',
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
              child: const Text('Registrar'),
            ),
          ],
        ),
      ),
    );

    if (save != true) return false;
    final amountText = amount.text.trim().replaceAll(',', '.');
    if (amountText.isEmpty || double.tryParse(amountText) == null) {
      return false;
    }
    await widget.repository.recordPayment(
      _detail.summary.id,
      amount: amountText,
      paymentMethodId: methodId,
      reference: reference.text,
    );
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final status = _detail.summary.status;
    final canPayOnline =
        widget.canManage &&
        _payments.paidTotal > 0 &&
        !_payments.isPaid &&
        (status == 'approved' ||
            status == 'preparing' ||
            status == 'ready_for_pickup');

    return AlertDialog(
      title: Row(
        children: [
          Expanded(child: Text(_detail.summary.number)),
          Chip(label: Text(_statusLabel(status))),
        ],
      ),
      content: SizedBox(
        width: 560,
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(
              '${_detail.customerName ?? 'Cliente'}'
              '${_detail.customerPhone == null ? '' : ' · ${_detail.customerPhone}'}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Text(
              'Recoger: ${posDate(_detail.summary.pickupFrom)} — '
              '${posDate(_detail.summary.pickupUntil)}',
            ),
            Text(
              'Total: ${money(_detail.summary.total)} · '
              'Pagado: ${money(_payments.paidTotal)}',
            ),
            const Divider(height: 20),
            for (final item in _detail.items)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(item.productName),
                subtitle: Text(
                  '${item.quantity.toStringAsFixed(0)} × ${money(item.unitPrice)}',
                ),
                trailing: Text(
                  money(item.total),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            const Divider(height: 20),
            Text(
              'Historial',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            for (final entry in _detail.history)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${entry.oldStatus == null ? '' : '${entry.oldStatus} → '}'
                  '${entry.newStatus ?? ''}',
                ),
                subtitle: Text(entry.note ?? posDate(entry.changedAt)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
        if (canPayOnline)
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _action('payment'),
            icon: const Icon(Icons.payments_outlined),
            label: const Text('Registrar pago'),
          ),
        if (widget.canManage && status == 'pending_approval')
          FilledButton(
            onPressed: _busy ? null : () => _action('approve'),
            child: const Text('Aprobar'),
          ),
        if (widget.canManage && status == 'pending_approval')
          TextButton(
            onPressed: _busy ? null : () => _action('reject'),
            child: const Text('Rechazar'),
          ),
        if (widget.canManage && status == 'approved')
          FilledButton(
            onPressed: _busy ? null : () => _action('prepare'),
            child: const Text('Preparar'),
          ),
        if (widget.canManage && status == 'preparing')
          FilledButton(
            onPressed: _busy ? null : () => _action('ready'),
            child: const Text('Listo'),
          ),
        if (widget.canManage && status == 'ready_for_pickup')
          FilledButton(
            onPressed: _busy ? null : () => _action('deliver'),
            child: const Text('Entregar'),
          ),
        if (widget.canManage &&
            (status == 'approved' ||
                status == 'preparing' ||
                status == 'ready_for_pickup'))
          TextButton(
            onPressed: _busy ? null : () => _action('cancel'),
            child: const Text('Cancelar'),
          ),
      ],
    );
  }

  String _statusLabel(String status) => switch (status) {
    'pending_approval' => 'Pendiente',
    'approved' => 'Aprobado',
    'preparing' => 'En preparación',
    'ready_for_pickup' => 'Listo',
    'delivered' => 'Entregado',
    'cancelled' => 'Cancelado',
    'rejected' => 'Rechazado',
    _ => status,
  };
}
