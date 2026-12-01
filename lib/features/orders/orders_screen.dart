import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../commerce/commerce_models.dart';
import '../commerce/commerce_repository.dart';
import '../pos/pos_shared.dart';
import '../../shared/posly_ui.dart';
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
    final pending = _orders
        .where((order) => order.status == 'pending_approval')
        .length;
    final ready = _orders
        .where((order) => order.status == 'ready_for_pickup')
        .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      children: [
        PoslyPageHeader(
          eyebrow: 'Operación',
          title: 'Pedidos Pick Up',
          description:
              'Aprueba, prepara y entrega los pedidos de la tienda en línea.',
          actions: [
            OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Actualizar'),
            ),
          ],
        ),
        if (widget.isDemo) ...[
          const SizedBox(height: 14),
          const _DemoNotice(
            message: 'Modo demostración: los cambios de estado y pagos no se guardan.',
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: PoslyMetricCard(
                label: 'Pendientes',
                value: '$pending',
                hint: 'Por aprobar',
                icon: Icons.schedule_rounded,
                tone: PoslyTone.warning,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PoslyMetricCard(
                label: 'Listos',
                value: '$ready',
                hint: 'Para recoger',
                icon: Icons.check_circle_outline_rounded,
                tone: PoslyTone.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        PoslyPanel(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String?>(
                  initialValue: _statusFilter,
                  decoration: const InputDecoration(
                    labelText: 'Estado',
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Todos'),
                    ),
                    DropdownMenuItem(
                      value: 'pending_approval',
                      child: Text('Pendiente'),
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
                      child: Text('Listo'),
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
            ],
          ),
        ),
        const SizedBox(height: 18),
        PoslySectionHeader(
          title: 'Bandeja reciente',
          subtitle: '${_orders.length} en esta vista',
        ),
        const SizedBox(height: 10),
        if (_orders.isEmpty)
          PoslyEmptyState(
            icon: Icons.shopping_bag_outlined,
            title: 'Sin pedidos',
            message: 'No hay pedidos para el filtro seleccionado.',
            action: TextButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Volver a cargar'),
            ),
          )
        else
          for (final order in _orders)
            _OrderCard(
              order: order,
              statusColor: _statusColor(order.status),
              statusLabel: _statusLabel(order.status),
              onTap: () => _openOrder(order),
            ),
      ],
    );
  }

  Widget _reconciliationTab() {
    final review = _reconciliation.where((row) => row.needsReview).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      children: [
        PoslyPageHeader(
          eyebrow: 'Operación',
          title: 'Conciliación de pagos',
          description:
              'Compara los pedidos en línea con los pagos registrados.',
        ),
        const SizedBox(height: 16),
        PoslyMetricCard(
          label: 'Por revisar',
          value: '$review',
          hint: 'Pedidos con diferencia',
          icon: Icons.rule_rounded,
          tone: review == 0 ? PoslyTone.success : PoslyTone.warning,
        ),
        const SizedBox(height: 16),
        PoslyPanel(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: FilterChip(
                  label: const Text('Solo revisiones'),
                  selected: _onlyReview,
                  onSelected: (value) {
                    setState(() => _onlyReview = value);
                    _load();
                  },
                ),
              ),
              IconButton(
                tooltip: 'Actualizar',
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        PoslySectionHeader(
          title: 'Pagos por pedido',
          subtitle: '${_reconciliation.length} registros',
        ),
        const SizedBox(height: 10),
        if (_reconciliation.isEmpty)
          const PoslyEmptyState(
            icon: Icons.check_circle_outline_rounded,
            title: 'Todo cuadrado',
            message: 'No hay pedidos pendientes de conciliación.',
          )
        else
          for (final row in _reconciliation) _ReconciliationCard(row: row),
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

class _DemoNotice extends StatelessWidget {
  const _DemoNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: dark ? PoslyColors.darkSurface : PoslyColors.infoBg,
        borderRadius: BorderRadius.circular(PoslyRadii.control),
        border: Border.all(
          color: dark ? PoslyColors.darkBorder : PoslyColors.infoBorder,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.science_outlined,
            size: 17,
            color: dark ? PoslyColors.turquoise : PoslyColors.infoText,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: dark ? PoslyColors.darkText : PoslyColors.infoText,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReconciliationCard extends StatelessWidget {
  const _ReconciliationCard({required this.row});

  final OrderReconciliationRow row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = row.needsReview ? PoslyTone.warning : PoslyTone.success;

    return PoslyPanel(
      padding: const EdgeInsets.all(14),
      color: theme.colorScheme.surface,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: poslyToneColor(context, tone).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              row.needsReview
                  ? Icons.warning_amber_rounded
                  : Icons.check_circle_outline_rounded,
              size: 20,
              color: poslyToneColor(context, tone),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        row.number,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    PoslyStatusBadge(
                      label: row.needsReview ? 'Revisar' : 'Cuadrado',
                      tone: tone,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Total ${money(row.orderTotal)} · Pagado ${money(row.paidTotal)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            money(row.difference),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: row.needsReview
                  ? PoslyColors.warningDot
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.statusColor,
    required this.statusLabel,
    required this.onTap,
  });

  final OnlineOrderSummary order;
  final Color statusColor;
  final String statusLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pickup = order.pickupFrom?.toLocal();
    final pickupLabel = pickup == null
        ? 'Sin recolección'
        : '${pickup.day.toString().padLeft(2, '0')}/'
              '${pickup.month.toString().padLeft(2, '0')} · '
              '${pickup.hour.toString().padLeft(2, '0')}:'
              '${pickup.minute.toString().padLeft(2, '0')}';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.number,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                order.customerName ?? 'Cliente',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(pickupLabel, style: theme.textTheme.bodySmall),
                  ),
                  Text(
                    money(order.total),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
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
