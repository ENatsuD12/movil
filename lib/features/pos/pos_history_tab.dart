import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../commerce/commerce_models.dart';
import '../commerce/commerce_repository.dart';
import 'pos_shared.dart';
import 'viewmodels/pos_history_view_model.dart';

class PosHistoryTab extends StatefulWidget {
  const PosHistoryTab({
    required this.repository,
    required this.isDemo,
    required this.permissions,
    super.key,
  });

  final CommerceRepository repository;
  final bool isDemo;
  final Set<String> permissions;

  @override
  State<PosHistoryTab> createState() => PosHistoryTabState();
}

class PosHistoryTabState extends State<PosHistoryTab> {
  late final PosHistoryViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = PosHistoryViewModel(
      repository: widget.repository,
      isDemo: widget.isDemo,
      permissions: widget.permissions,
    );
    _vm.reload();
  }

  @override
  void dispose() {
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

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${_vm.sales.length} ventas recientes',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Actualizar historial',
                onPressed: reload,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        Expanded(
          child: _vm.sales.isEmpty
              ? const Center(child: Text('Todavía no hay ventas.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: _vm.sales.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final sale = _vm.sales[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: PoslyColors.turquoise.withValues(
                            alpha: 0.14,
                          ),
                          child: const Icon(
                            Icons.receipt_long_rounded,
                            color: PoslyColors.turquoise,
                          ),
                        ),
                        title: Text(
                          sale.number,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${posDate(sale.soldAt)} · '
                          '${posStatusLabel(sale.status)}',
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              money(sale.total),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (sale.creditAmount > 0)
                              Text(
                                'Fiado ${money(sale.creditAmount)}',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                          ],
                        ),
                        onTap: () => _openDetail(sale),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _openDetail(SaleSummary sale) async {
    if (_vm.isDemo) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(sale.number),
          content: Text(
            'Total: ${money(sale.total)}\nEstado: ${posStatusLabel(sale.status)}',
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

    final detail = await _vm.fetchDetail(sale.id);
    if (!mounted) return;
    if (detail == null) {
      posSnack(
        context,
        _vm.actionError ?? 'No se pudo cargar la venta.',
        error: true,
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (context) => _SaleDetailDialog(viewModel: _vm, detail: detail),
    );
  }
}

class _SaleDetailDialog extends StatelessWidget {
  const _SaleDetailDialog({required this.viewModel, required this.detail});

  final PosHistoryViewModel viewModel;
  final SaleDetail detail;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(detail.summary.number),
      content: SizedBox(
        width: 480,
        child: ListView(
          shrinkWrap: true,
          children: [
            Wrap(
              spacing: 22,
              runSpacing: 8,
              children: [
                Text(
                  'Estado: ${posStatusLabel(detail.summary.status)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text('Fecha: ${posDate(detail.summary.soldAt)}'),
                Text('Total: ${money(detail.summary.total)}'),
                if (detail.summary.creditAmount > 0)
                  Text('Fiado: ${money(detail.summary.creditAmount)}'),
              ],
            ),
            const Divider(height: 24),
            for (final item in detail.items)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  item.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${item.quantity.toStringAsFixed(0)} × '
                  '${money(item.unitPrice)}',
                ),
                trailing: Text(
                  money(item.total),
                  style: const TextStyle(fontWeight: FontWeight.w800),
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
        TextButton.icon(
          onPressed: () => _showReceipt(context),
          icon: const Icon(Icons.receipt_long_rounded),
          label: const Text('Comprobante'),
        ),
        if (viewModel.canReturn(detail))
          OutlinedButton.icon(
            onPressed: () => _return(context),
            icon: const Icon(Icons.assignment_return_rounded),
            label: const Text('Devolver'),
          ),
        if (viewModel.canCancel(detail))
          FilledButton.icon(
            onPressed: () => _cancel(context),
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('Cancelar venta'),
          ),
      ],
    );
  }

  Future<void> _showReceipt(BuildContext context) async {
    final receipt = await viewModel.fetchReceipt(detail.summary.id);
    if (!context.mounted) return;
    if (receipt == null) {
      posSnack(
        context,
        viewModel.actionError ?? 'No se pudo cargar el comprobante.',
        error: true,
      );
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => _ReceiptDialog(receipt: receipt),
    );
  }

  Future<void> _cancel(BuildContext context) async {
    final reasonController = TextEditingController();
    var restock = false;

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Cancelar venta'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: reasonController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Motivo (mínimo 10 caracteres)',
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: restock,
                  title: const Text('Reingresar inventario'),
                  onChanged: (value) => setDialogState(() => restock = value),
                ),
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
              child: const Text('Cancelar venta'),
            ),
          ],
        ),
      ),
    );

    if (save != true || !context.mounted) return;

    final outcome = await viewModel.cancelSale(
      saleId: detail.summary.id,
      reason: reasonController.text,
      restock: restock,
    );
    if (!context.mounted) return;
    if (!outcome.isSuccess) {
      posSnack(context, outcome.message!, error: outcome.isError);
      return;
    }
    Navigator.pop(context);
  }

  Future<void> _return(BuildContext context) async {
    final reasonController = TextEditingController();
    final controllers = {
      for (final item in detail.items) item.id: TextEditingController(),
    };

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Devolver productos'),
        content: SizedBox(
          width: 440,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final item in detail.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      SizedBox(
                        width: 120,
                        child: TextField(
                          controller: controllers[item.id],
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Cantidad',
                            helperText:
                                'Máx ${item.quantity.toStringAsFixed(0)}',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              TextField(
                controller: reasonController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Motivo de la devolución',
                ),
              ),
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
            child: const Text('Registrar devolución'),
          ),
        ],
      ),
    );

    if (save != true || !context.mounted) return;

    final quantities = {
      for (final item in detail.items)
        if (controllers[item.id] != null) item.id: controllers[item.id]!.text,
    };
    final outcome = await viewModel.returnSale(
      saleId: detail.summary.id,
      quantities: quantities,
      reason: reasonController.text,
    );
    if (!context.mounted) return;
    if (!outcome.isSuccess) {
      posSnack(context, outcome.message!, error: outcome.isError);
      return;
    }
    Navigator.pop(context);
  }
}

class _ReceiptDialog extends StatelessWidget {
  const _ReceiptDialog({required this.receipt});

  final ReceiptData receipt;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Expanded(child: Text(receipt.saleNumber)),
          if (receipt.reprint) const Chip(label: Text('Reimpresión')),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: ListView(
          shrinkWrap: true,
          children: [
            if (receipt.businessName != null)
              Text(
                receipt.businessName!,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            if (receipt.branchName != null) Text(receipt.branchName!),
            if (receipt.date != null) Text(receipt.date!),
            const Divider(height: 20),
            for (final item in receipt.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.quantity.toStringAsFixed(0)} × ${item.name}',
                      ),
                    ),
                    Text(
                      money(item.total),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            const Divider(height: 20),
            _row('Subtotal', money(receipt.subtotal)),
            if (receipt.discountTotal > 0)
              _row('Descuento', money(receipt.discountTotal)),
            _row('Impuestos', money(receipt.taxTotal)),
            _row('Total', money(receipt.total), bold: true),
            _row('Pagado', money(receipt.paidAmount)),
            if (receipt.creditAmount > 0)
              _row('Fiado', money(receipt.creditAmount)),
            if (receipt.paymentMethod != null)
              _row('Método', receipt.paymentMethod!),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      fontSize: bold ? 18 : 13,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
