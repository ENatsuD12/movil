import 'dart:convert';

import 'package:flutter/material.dart';

import '../../app/posly_theme.dart';
import '../../core/api/api_client.dart';
import '../demo/demo_data.dart';
import '../shell/posly_modules.dart';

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
  late ModuleEndpoint _endpoint;
  late Future<dynamic> _data;

  List<ModuleEndpoint> get _visibleEndpoints =>
      widget.module.visibleEndpoints(widget.permissions);

  @override
  void initState() {
    super.initState();
    final endpoints = _visibleEndpoints;
    _endpoint = endpoints.isEmpty
        ? widget.module.endpoints.first
        : endpoints.first;
    _data = endpoints.isEmpty ? Future.value(const <dynamic>[]) : _load();
  }

  @override
  void didUpdateWidget(covariant ModuleScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final endpoints = _visibleEndpoints;
    if (endpoints.isEmpty) return;
    if (!endpoints.any((endpoint) => endpoint.path == _endpoint.path)) {
      setState(() {
        _endpoint = endpoints.first;
        _data = _load();
      });
    }
  }

  Future<dynamic> _load() => widget.isDemo
      ? Future.value(demoRowsFor(_endpoint.path))
      : widget.api.getJson(_endpoint.path, token: widget.token);

  void _selectEndpoint(ModuleEndpoint endpoint) {
    setState(() {
      _endpoint = endpoint;
      _data = _load();
    });
  }

  void _refresh() {
    setState(() => _data = _load());
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        compact ? 20 : 24,
        compact ? 18 : 24,
        compact ? 20 : 24,
        32,
      ),
      children: [
        if (widget.isDemo) ...[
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
        if (_visibleEndpoints.isEmpty)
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
              if (_visibleEndpoints.length > 1)
                Expanded(
                  child: DropdownButtonFormField<ModuleEndpoint>(
                    initialValue: _endpoint,
                    decoration: const InputDecoration(
                      labelText: 'Vista',
                      prefixIcon: Icon(Icons.filter_list_rounded),
                    ),
                    items: _visibleEndpoints
                        .map(
                          (endpoint) => DropdownMenuItem(
                            value: endpoint,
                            child: Text(endpoint.label),
                          ),
                        )
                        .toList(),
                    onChanged: (endpoint) {
                      if (endpoint != null) _selectEndpoint(endpoint);
                    },
                  ),
                )
              else
                Expanded(
                  child: Text(
                    _endpoint.label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              const SizedBox(width: 12),
              IconButton.filledTonal(
                tooltip: 'Actualizar',
                onPressed: _refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 18),
          FutureBuilder<dynamic>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const _StateCard(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(36),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                );
              }
              if (snapshot.hasError) {
                return _StateCard(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          snapshot.error.toString(),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Endpoint consultado: ${_endpoint.path}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: _refresh,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Intentar de nuevo'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final rows = _extractRows(snapshot.data);
              if (rows.isEmpty) {
                return const _StateCard(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(
                      child: Text('No hay registros para mostrar.'),
                    ),
                  ),
                );
              }
              return Column(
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
                        '${rows.length} ${rows.length == 1 ? 'registro' : 'registros'}',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...rows.map((row) => _RecordCard(row: row)),
                ],
              );
            },
          ),
        ],
      ],
    );
  }

  List<Map<String, dynamic>> _extractRows(dynamic response) {
    dynamic data = response;
    if (data is Map && data.containsKey('data')) data = data['data'];
    if (data is Map) return [Map<String, dynamic>.from(data)];
    if (data is! List) return const [];
    return data.map((item) {
      if (item is Map) return Map<String, dynamic>.from(item);
      return <String, dynamic>{'registro': item};
    }).toList();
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
