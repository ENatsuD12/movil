import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../shell/posly_modules.dart';
import 'viewmodels/module_view_model.dart';

class ModuleScreen extends StatefulWidget {
  const ModuleScreen({
    required this.module,
    required this.api,
    required this.token,
    required this.isDemo,
    this.permissions = const <String>{},
    super.key,
  });

  final PoslyModule module;
  final ApiClient api;
  final String? token;
  final bool isDemo;
  final Set<String> permissions;

  @override
  State<ModuleScreen> createState() => _ModuleScreenState();
}

class _ModuleScreenState extends State<ModuleScreen> {
  late final ModuleViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = ModuleViewModel(
      module: widget.module,
      api: widget.api,
      token: widget.token,
      isDemo: widget.isDemo,
      permissions: widget.permissions,
    );
    _vm.load();
  }

  @override
  void didUpdateWidget(covariant ModuleScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!setEquals(oldWidget.permissions, widget.permissions)) {
      _vm.syncPermissions(widget.permissions);
    }
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        compact ? 20 : 24,
        compact ? 18 : 24,
        compact ? 20 : 24,
        32,
      ),
      children: [
        if (_vm.isDemo) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.light
                  ? PoslyColors.infoBg
                  : PoslyColors.darkSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Theme.of(context).brightness == Brightness.light
                    ? PoslyColors.infoBorder
                    : PoslyColors.darkBorder,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.science_outlined,
                  size: 18,
                  color: PoslyColors.infoText,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Modo demostración: datos de ejemplo, no se guardan.',
                    style: TextStyle(
                      color: PoslyColors.infoText,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],
        _ModuleHeader(module: widget.module),
        const SizedBox(height: 22),
        if (!_vm.hasAccess)
          const _StateCard(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No tienes permiso para consultar esta vista. '
                'Solicita acceso a tu administrador.',
              ),
            ),
          )
        else ...[
          Row(
            children: [
              if (_vm.visibleEndpoints.length > 1)
                Expanded(
                  child: DropdownButtonFormField<ModuleEndpoint>(
                    initialValue: _vm.endpoint,
                    decoration: const InputDecoration(
                      labelText: 'Vista',
                      prefixIcon: Icon(Icons.filter_list_rounded),
                    ),
                    items: _vm.visibleEndpoints
                        .map(
                          (endpoint) => DropdownMenuItem(
                            value: endpoint,
                            child: Text(endpoint.label),
                          ),
                        )
                        .toList(),
                    onChanged: (endpoint) {
                      if (endpoint != null) _vm.selectEndpoint(endpoint);
                    },
                  ),
                )
              else
                Expanded(
                  child: Text(
                    _vm.endpoint.label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              const SizedBox(width: 12),
              IconButton.filledTonal(
                tooltip: 'Actualizar',
                onPressed: _vm.refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_vm.loading)
            const _StateCard(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(36),
                  child: CircularProgressIndicator(),
                ),
              ),
            )
          else if (_vm.error != null)
            _StateCard(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _vm.error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Endpoint consultado: ${_vm.endpoint.path}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _vm.refresh,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Intentar de nuevo'),
                    ),
                  ],
                ),
              ),
            )
          else if (_vm.rows.isEmpty)
            const _StateCard(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: Center(child: Text('No hay registros para mostrar.')),
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(PoslyRadii.pill),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                    child: Text(
                      '${_vm.rows.length} '
                      '${_vm.rows.length == 1 ? 'registro' : 'registros'}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ..._vm.rows.map((row) => _RecordCard(row: row)),
              ],
            ),
        ],
      ],
    );
  }
}

class _ModuleHeader extends StatelessWidget {
  const _ModuleHeader({required this.module});

  final PoslyModule module;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(PoslyRadii.card),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: PoslyColors.turquoise.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(module.icon, color: PoslyColors.turquoise, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(module.title, style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(module.description, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StateCard extends StatelessWidget {
  const _StateCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: SizedBox(width: double.infinity, child: child),
  );
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.row});

  final Map<String, dynamic> row;

  @override
  Widget build(BuildContext context) {
    final fields = row.entries.take(6).toList();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 28,
          runSpacing: 12,
          children: fields.map((field) {
            final label = field.key
                .replaceAll(RegExp(r'[_-]+'), ' ')
                .split(' ')
                .map(
                  (word) => word.isEmpty
                      ? word
                      : '${word[0].toUpperCase()}${word.substring(1)}',
                )
                .join(' ');
            final value = field.value is Map || field.value is List
                ? jsonEncode(field.value)
                : field.value?.toString() ?? '—';
            return SizedBox(
              width: 185,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.labelSmall),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
