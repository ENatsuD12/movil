import 'package:flutter/material.dart';

/// Grupos de navegación móvil alineados con el sidebar web, limitados a las
/// funciones que la Especificación Maestra asigna a la operación móvil.
enum PoslyModuleGroup { operation, catalog, inventory, purchasing, reports }

extension PoslyModuleGroupLabel on PoslyModuleGroup {
  String get label => switch (this) {
    PoslyModuleGroup.operation => 'Operación',
    PoslyModuleGroup.catalog => 'Catálogo',
    PoslyModuleGroup.inventory => 'Inventario',
    PoslyModuleGroup.purchasing => 'Compras',
    PoslyModuleGroup.reports => 'Reportes',
  };

  IconData get icon => switch (this) {
    PoslyModuleGroup.operation => Icons.receipt_long_outlined,
    PoslyModuleGroup.catalog => Icons.inventory_2_outlined,
    PoslyModuleGroup.inventory => Icons.warehouse_outlined,
    PoslyModuleGroup.purchasing => Icons.shopping_cart_outlined,
    PoslyModuleGroup.reports => Icons.insights_outlined,
  };
}

class ModuleEndpoint {
  const ModuleEndpoint({
    required this.label,
    required this.path,
    this.permission,
  });

  final String label;
  final String path;

  /// Permiso requerido por el endpoint, según el reporte de rutas v1.
  /// `null` significa que el endpoint no exige permiso adicional.
  final String? permission;
}

class PoslyModule {
  const PoslyModule({
    required this.title,
    required this.description,
    required this.icon,
    required this.group,
    required this.endpoints,
  });

  final String title;
  final String description;
  final IconData icon;
  final PoslyModuleGroup group;
  final List<ModuleEndpoint> endpoints;

  /// Si no se pudieron cargar los permisos, la UI deja pasar y el backend
  /// sigue siendo la autoridad (RD-PRM-02).
  bool canView(Set<String> granted) {
    if (granted.isEmpty) return true;
    return endpoints.any(
      (endpoint) =>
          endpoint.permission == null || granted.contains(endpoint.permission),
    );
  }

  List<ModuleEndpoint> visibleEndpoints(Set<String> granted) {
    if (granted.isEmpty) return endpoints;
    return [
      for (final endpoint in endpoints)
        if (endpoint.permission == null ||
            granted.contains(endpoint.permission))
          endpoint,
    ];
  }
}

/// Módulos visibles en la app móvil.
///
/// Se excluyen usuarios, roles, sucursales, configuración, precios/impuestos,
/// métodos de pago, finanzas, auditoría y tienda en línea porque la
/// especificación los asigna principalmente a la web.
const poslyModules = <PoslyModule>[
  PoslyModule(
    title: 'Punto de Venta',
    description: 'Registra ventas, cobros, caja y clientes desde el mostrador.',
    icon: Icons.point_of_sale_rounded,
    group: PoslyModuleGroup.operation,
    endpoints: [
      ModuleEndpoint(label: 'Ventas', path: 'sales', permission: 'sales.view'),
    ],
  ),
  PoslyModule(
    title: 'Pedidos',
    description: 'Da seguimiento a los pedidos Pick Up de la tienda.',
    icon: Icons.shopping_bag_outlined,
    group: PoslyModuleGroup.operation,
    endpoints: [
      ModuleEndpoint(
        label: 'Pedidos',
        path: 'online-orders',
        permission: 'sales.view',
      ),
    ],
  ),
  PoslyModule(
    title: 'Clientes',
    description: 'Consulta la cartera de clientes y su saldo de crédito.',
    icon: Icons.groups_outlined,
    group: PoslyModuleGroup.operation,
    endpoints: [
      ModuleEndpoint(
        label: 'Clientes',
        path: 'customers',
        permission: 'customers.view',
      ),
    ],
  ),
  PoslyModule(
    title: 'Productos',
    description: 'Consulta y captura productos con precio y código de barras.',
    icon: Icons.inventory_2_outlined,
    group: PoslyModuleGroup.catalog,
    endpoints: [
      ModuleEndpoint(
        label: 'Productos',
        path: 'products',
        permission: 'catalog.products.view',
      ),
    ],
  ),
  PoslyModule(
    title: 'Inventario',
    description: 'Existencias, movimientos, ajustes, conteos y mermas.',
    icon: Icons.warehouse_outlined,
    group: PoslyModuleGroup.inventory,
    endpoints: [
      ModuleEndpoint(
        label: 'Inventario',
        path: 'inventory',
        permission: 'inventory.view',
      ),
      ModuleEndpoint(
        label: 'Movimientos',
        path: 'inventory/movements',
        permission: 'inventory.movements.view',
      ),
    ],
  ),
  PoslyModule(
    title: 'Proveedores',
    description: 'Consulta proveedores y el calendario de visitas.',
    icon: Icons.local_shipping_outlined,
    group: PoslyModuleGroup.purchasing,
    endpoints: [
      ModuleEndpoint(
        label: 'Proveedores',
        path: 'suppliers',
        permission: 'suppliers.view',
      ),
      ModuleEndpoint(
        label: 'Visitas',
        path: 'supplier-visits',
        permission: 'suppliers.view',
      ),
    ],
  ),
  PoslyModule(
    title: 'Compras',
    description: 'Compras, listas de compra y productos faltantes.',
    icon: Icons.shopping_cart_outlined,
    group: PoslyModuleGroup.purchasing,
    endpoints: [
      ModuleEndpoint(
        label: 'Compras',
        path: 'purchases',
        permission: 'purchases.view',
      ),
      ModuleEndpoint(
        label: 'Listas de compra',
        path: 'purchase-lists',
        permission: 'purchases.view',
      ),
      ModuleEndpoint(
        label: 'Faltantes',
        path: 'purchase-recommendations/missing',
        permission: 'purchases.view',
      ),
    ],
  ),
  PoslyModule(
    title: 'Reportes',
    description: 'Indicadores generales de inventario y productos vendidos.',
    icon: Icons.insights_outlined,
    group: PoslyModuleGroup.reports,
    endpoints: [
      ModuleEndpoint(
        label: 'Inventario',
        path: 'reports/inventory',
        permission: 'reports.view',
      ),
      ModuleEndpoint(
        label: 'Productos',
        path: 'reports/products',
        permission: 'reports.view',
      ),
    ],
  ),
];

/// Índice del módulo que contiene una ruta, o `null` si no existe.
int? moduleIndexForPath(String path) {
  for (var index = 0; index < poslyModules.length; index++) {
    if (poslyModules[index].endpoints.any(
      (endpoint) => endpoint.path == path,
    )) {
      return index;
    }
  }
  return null;
}

/// Índice de página del módulo dentro del shell (0 es Dashboard).
int? pageIndexForPath(String path) {
  final index = moduleIndexForPath(path);
  return index == null ? null : index + 1;
}
