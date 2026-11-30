import 'package:flutter/material.dart';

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
    required this.endpoints,
  });

  final String title;
  final String description;
  final IconData icon;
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

/// Rutas alineadas con el Reporte Técnico Integral (174 endpoints v1).
/// Solo se incluyen `GET` globales que el módulo genérico puede consumir;
/// las acciones por documento (devolver, cancelar, abonar) se abren desde el
/// detalle en fases posteriores.
const poslyModules = <PoslyModule>[
  PoslyModule(
    title: 'Productos y categorías',
    description: 'Consulta el catálogo y organiza los productos de tu tienda.',
    icon: Icons.inventory_2_outlined,
    endpoints: [
      ModuleEndpoint(
        label: 'Productos',
        path: 'products',
        permission: 'catalog.products.view',
      ),
      ModuleEndpoint(
        label: 'Categorías',
        path: 'categories',
        permission: 'catalog.categories.manage',
      ),
    ],
  ),
  PoslyModule(
    title: 'Precios e impuestos',
    description: 'Revisa listas de precios y perfiles fiscales vigentes.',
    icon: Icons.sell_outlined,
    endpoints: [
      ModuleEndpoint(
        label: 'Listas de precios',
        path: 'price-lists',
        permission: 'catalog.prices.manage',
      ),
      ModuleEndpoint(
        label: 'Perfiles fiscales',
        path: 'tax-profiles',
        permission: 'catalog.taxes.manage',
      ),
    ],
  ),
  PoslyModule(
    title: 'Inventario y movimientos',
    description: 'Consulta existencias y movimientos de inventario.',
    icon: Icons.warehouse_outlined,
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
    title: 'Ventas',
    description: 'Consulta las ventas registradas en el punto de venta.',
    icon: Icons.point_of_sale_rounded,
    endpoints: [
      ModuleEndpoint(label: 'Ventas', path: 'sales', permission: 'sales.view'),
    ],
  ),
  PoslyModule(
    title: 'Métodos de pago',
    description: 'Consulta las formas de pago habilitadas para el comercio.',
    icon: Icons.payments_outlined,
    endpoints: [
      ModuleEndpoint(
        label: 'Métodos de pago',
        path: 'payment-methods',
        permission: 'sales.create',
      ),
    ],
  ),
  PoslyModule(
    title: 'Caja y sesiones',
    description: 'Consulta la sesión de caja actual y sus movimientos.',
    icon: Icons.account_balance_wallet_outlined,
    endpoints: [
      ModuleEndpoint(
        label: 'Sesión actual',
        path: 'cash/sessions/current',
        permission: 'cash.view',
      ),
      ModuleEndpoint(
        label: 'Movimientos',
        path: 'cash/movements',
        permission: 'cash.view',
      ),
    ],
  ),
  PoslyModule(
    title: 'Clientes',
    description: 'Consulta la cartera de clientes y su saldo de crédito.',
    icon: Icons.groups_outlined,
    endpoints: [
      ModuleEndpoint(
        label: 'Clientes',
        path: 'customers',
        permission: 'customers.view',
      ),
    ],
  ),
  PoslyModule(
    title: 'Proveedores y visitas',
    description: 'Consulta proveedores y el calendario de visitas.',
    icon: Icons.local_shipping_outlined,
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
    title: 'Compras y reposición',
    description: 'Revisa compras, listas de compra y productos faltantes.',
    icon: Icons.shopping_cart_outlined,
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
    title: 'Pedidos en línea',
    description: 'Da seguimiento a los pedidos Pick Up de la tienda.',
    icon: Icons.shopping_bag_outlined,
    endpoints: [
      ModuleEndpoint(
        label: 'Pedidos',
        path: 'online-orders',
        permission: 'sales.view',
      ),
    ],
  ),
  PoslyModule(
    title: 'Reportes',
    description: 'Consulta indicadores de inventario y productos vendidos.',
    icon: Icons.insights_outlined,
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
