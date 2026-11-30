import 'package:flutter/material.dart';

class ModuleEndpoint {
  const ModuleEndpoint({required this.label, required this.path});

  final String label;
  final String path;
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
      ModuleEndpoint(label: 'Productos', path: 'products'),
      ModuleEndpoint(label: 'Categorías', path: 'categories'),
    ],
  ),
  PoslyModule(
    title: 'Precios e impuestos',
    description: 'Revisa listas de precios y perfiles fiscales vigentes.',
    icon: Icons.sell_outlined,
    endpoints: [
      ModuleEndpoint(label: 'Listas de precios', path: 'price-lists'),
      ModuleEndpoint(label: 'Perfiles fiscales', path: 'tax-profiles'),
    ],
  ),
  PoslyModule(
    title: 'Inventario y movimientos',
    description: 'Consulta existencias y movimientos de inventario.',
    icon: Icons.warehouse_outlined,
    endpoints: [
      ModuleEndpoint(label: 'Inventario', path: 'inventory'),
      ModuleEndpoint(label: 'Movimientos', path: 'inventory/movements'),
    ],
  ),
  PoslyModule(
    title: 'Ventas',
    description: 'Consulta las ventas registradas en el punto de venta.',
    icon: Icons.point_of_sale_rounded,
    endpoints: [ModuleEndpoint(label: 'Ventas', path: 'sales')],
  ),
  PoslyModule(
    title: 'Métodos de pago',
    description: 'Consulta las formas de pago habilitadas para el comercio.',
    icon: Icons.payments_outlined,
    endpoints: [
      ModuleEndpoint(label: 'Métodos de pago', path: 'payment-methods'),
    ],
  ),
  PoslyModule(
    title: 'Caja y sesiones',
    description: 'Consulta la sesión de caja actual y sus movimientos.',
    icon: Icons.account_balance_wallet_outlined,
    endpoints: [
      ModuleEndpoint(label: 'Sesión actual', path: 'cash/sessions/current'),
      ModuleEndpoint(label: 'Movimientos', path: 'cash/movements'),
    ],
  ),
  PoslyModule(
    title: 'Clientes',
    description: 'Consulta la cartera de clientes y su saldo de crédito.',
    icon: Icons.groups_outlined,
    endpoints: [ModuleEndpoint(label: 'Clientes', path: 'customers')],
  ),
  PoslyModule(
    title: 'Proveedores y visitas',
    description: 'Consulta proveedores y el calendario de visitas.',
    icon: Icons.local_shipping_outlined,
    endpoints: [
      ModuleEndpoint(label: 'Proveedores', path: 'suppliers'),
      ModuleEndpoint(label: 'Visitas', path: 'supplier-visits'),
    ],
  ),
  PoslyModule(
    title: 'Compras y reposición',
    description: 'Revisa compras, listas de compra y productos faltantes.',
    icon: Icons.shopping_cart_outlined,
    endpoints: [
      ModuleEndpoint(label: 'Compras', path: 'purchases'),
      ModuleEndpoint(label: 'Listas de compra', path: 'purchase-lists'),
      ModuleEndpoint(
        label: 'Faltantes',
        path: 'purchase-recommendations/missing',
      ),
    ],
  ),
  PoslyModule(
    title: 'Pedidos en línea',
    description: 'Da seguimiento a los pedidos Pick Up de la tienda.',
    icon: Icons.shopping_bag_outlined,
    endpoints: [ModuleEndpoint(label: 'Pedidos', path: 'online-orders')],
  ),
  PoslyModule(
    title: 'Reportes',
    description: 'Consulta indicadores de inventario y productos vendidos.',
    icon: Icons.insights_outlined,
    endpoints: [
      ModuleEndpoint(label: 'Inventario', path: 'reports/inventory'),
      ModuleEndpoint(label: 'Productos', path: 'reports/products'),
    ],
  ),
];
