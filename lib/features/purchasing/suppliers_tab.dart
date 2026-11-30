import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import 'purchasing_demo_data.dart';
import 'purchasing_models.dart';
import 'purchasing_repository.dart';
import 'purchasing_shared.dart';

class SuppliersTab extends StatefulWidget {
  const SuppliersTab({
    required this.repository,
    required this.isDemo,
    required this.permissions,
    super.key,
  });

  final PurchasingRepository repository;
  final bool isDemo;
  final Set<String> permissions;

  @override
  State<SuppliersTab> createState() => _SuppliersTabState();
}

class _SuppliersTabState extends State<SuppliersTab> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<SupplierSummary> _suppliers = const <SupplierSummary>[];
  bool _loading = true;
  String? _error;

  bool get _canManage =>
      !widget.isDemo && purchasingCan(widget.permissions, 'suppliers.manage');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load([String search = '']) async {
    if (widget.isDemo) {
      final term = search.trim().toLowerCase();
      if (!mounted) return;
      setState(() {
        _suppliers = demoSuppliers
            .where(
              (supplier) =>
                  term.isEmpty ||
                  supplier.tradeName.toLowerCase().contains(term) ||
                  (supplier.phone?.toLowerCase().contains(term) ?? false),
            )
            .toList();
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final suppliers = await widget.repository.fetchSuppliers(search: search);
      if (!mounted) return;
      setState(() {
        _suppliers = suppliers;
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

  Future<void> _openForm([SupplierSummary? supplier]) async {
    if (!_canManage) {
      purchasingSnack(
        context,
        'No tienes permiso para administrar proveedores.',
        error: true,
      );
      return;
    }
    final draft = await showDialog<SupplierDraft>(
      context: context,
      builder: (context) => _SupplierFormDialog(supplier: supplier),
    );
    if (draft == null) return;

    try {
      if (supplier == null) {
        await widget.repository.createSupplier(draft);
      } else {
        await widget.repository.updateSupplier(supplier.id, draft);
      }
      await _load(_search.text);
      if (mounted) {
        purchasingSnack(
          context,
          supplier == null ? 'Proveedor creado.' : 'Proveedor actualizado.',
        );
      }
    } on ApiException catch (error) {
      if (mounted) purchasingSnack(context, error.message, error: true);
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
                  onPressed: () => _load(_search.text),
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
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (_) {
                    _debounce?.cancel();
                    _debounce = Timer(
                      const Duration(milliseconds: 350),
                      () => _load(_search.text),
                    );
                  },
                  decoration: const InputDecoration(
                    labelText: 'Buscar proveedor',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _canManage ? () => _openForm() : null,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Nuevo'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _suppliers.isEmpty
              ? const Center(child: Text('No hay proveedores registrados.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: _suppliers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final supplier = _suppliers[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: PoslyColors.turquoise.withValues(
                            alpha: 0.14,
                          ),
                          child: const Icon(
                            Icons.local_shipping_outlined,
                            color: PoslyColors.turquoise,
                          ),
                        ),
                        title: Text(
                          supplier.tradeName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          [
                            if (supplier.phone != null) supplier.phone!,
                            'Crédito ${supplier.creditDays} días',
                            if (!supplier.isActive) 'Inactivo',
                          ].join(' · '),
                        ),
                        trailing: IconButton(
                          tooltip: 'Editar proveedor',
                          onPressed: _canManage
                              ? () => _openForm(supplier)
                              : null,
                          icon: const Icon(Icons.edit_outlined),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _SupplierFormDialog extends StatefulWidget {
  const _SupplierFormDialog({this.supplier});

  final SupplierSummary? supplier;

  @override
  State<_SupplierFormDialog> createState() => _SupplierFormDialogState();
}

class _SupplierFormDialogState extends State<_SupplierFormDialog> {
  late final TextEditingController _tradeName;
  late final TextEditingController _legalName;
  late final TextEditingController _taxId;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _creditDays;
  late final TextEditingController _notes;
  late bool _isActive;
  String? _error;

  @override
  void initState() {
    super.initState();
    final supplier = widget.supplier;
    _tradeName = TextEditingController(text: supplier?.tradeName ?? '');
    _legalName = TextEditingController(text: supplier?.legalName ?? '');
    _taxId = TextEditingController(text: supplier?.taxId ?? '');
    _email = TextEditingController(text: supplier?.email ?? '');
    _phone = TextEditingController(text: supplier?.phone ?? '');
    _creditDays = TextEditingController(text: '${supplier?.creditDays ?? 0}');
    _notes = TextEditingController();
    _isActive = supplier?.isActive ?? true;
  }

  @override
  void dispose() {
    _tradeName.dispose();
    _legalName.dispose();
    _taxId.dispose();
    _email.dispose();
    _phone.dispose();
    _creditDays.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _save() {
    final tradeName = _tradeName.text.trim();
    if (tradeName.isEmpty) {
      setState(() => _error = 'El nombre comercial es obligatorio.');
      return;
    }
    final creditDays = int.tryParse(_creditDays.text.trim()) ?? 0;
    if (creditDays < 0 || creditDays > 365) {
      setState(() => _error = 'Los días de crédito deben estar entre 0 y 365.');
      return;
    }
    Navigator.pop(
      context,
      SupplierDraft(
        tradeName: tradeName,
        legalName: _legalName.text,
        taxId: _taxId.text,
        email: _email.text,
        phone: _phone.text,
        creditDays: creditDays,
        notes: _notes.text,
        isActive: _isActive,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.supplier == null ? 'Nuevo proveedor' : 'Editar proveedor',
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _tradeName,
                decoration: const InputDecoration(
                  labelText: 'Nombre comercial *',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _legalName,
                decoration: const InputDecoration(labelText: 'Razón social'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _taxId,
                      decoration: const InputDecoration(labelText: 'RFC'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Teléfono'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Correo'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _creditDays,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Días de crédito'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notes,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Notas'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Activo'),
                value: _isActive,
                onChanged: (value) => setState(() => _isActive = value),
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _save, child: const Text('Guardar')),
      ],
    );
  }
}
