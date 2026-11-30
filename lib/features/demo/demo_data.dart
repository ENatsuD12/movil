const demoDashboardSummary = <String, Object>{
  'Ventas de hoy': '\$8,450.00',
  'Transacciones': 36,
  'Productos activos': 128,
  'Por reabastecer': 5,
};

const demoRecentSales = <Map<String, String>>[
  {
    'code': 'Venta #1042',
    'customer': 'Venta de mostrador',
    'amount': '\$186.50',
  },
  {'code': 'Venta #1041', 'customer': 'María López', 'amount': '\$92.00'},
  {
    'code': 'Venta #1040',
    'customer': 'Venta de mostrador',
    'amount': '\$245.00',
  },
];

List<Map<String, Object>> demoRowsFor(String endpoint) {
  return switch (endpoint) {
    'products' => [
      {'Producto': 'Leche entera 1 L', 'Precio': '\$28.00', 'Existencia': 24},
      {'Producto': 'Arroz 1 kg', 'Precio': '\$32.50', 'Existencia': 18},
      {'Producto': 'Frijol negro 1 kg', 'Precio': '\$39.00', 'Existencia': 12},
    ],
    'categories' => [
      {'Categoría': 'Abarrotes', 'Productos': 48},
      {'Categoría': 'Bebidas', 'Productos': 32},
      {'Categoría': 'Lácteos', 'Productos': 16},
    ],
    'price-lists' => [
      {'Lista': 'Precio general', 'Moneda': 'MXN', 'Estado': 'Activa'},
      {'Lista': 'Mayoreo', 'Moneda': 'MXN', 'Estado': 'Activa'},
    ],
    'tax-profiles' => [
      {'Perfil': 'IVA 16%', 'Tasa': '16%', 'Estado': 'Activo'},
      {'Perfil': 'Tasa 0%', 'Tasa': '0%', 'Estado': 'Activo'},
    ],
    'inventory' => [
      {'Producto': 'Leche entera 1 L', 'Existencia': 24, 'Mínimo': 10},
      {'Producto': 'Arroz 1 kg', 'Existencia': 18, 'Mínimo': 8},
      {'Producto': 'Frijol negro 1 kg', 'Existencia': 12, 'Mínimo': 10},
    ],
    'inventory/movements' => [
      {'Movimiento': 'Entrada de mercancía', 'Producto': 'Leche entera 1 L'},
      {'Movimiento': 'Venta', 'Producto': 'Arroz 1 kg'},
    ],
    'sales' => [
      {'Folio': 'V-1042', 'Total': '\$186.50', 'Estado': 'Completada'},
      {'Folio': 'V-1041', 'Total': '\$92.00', 'Estado': 'Completada'},
      {'Folio': 'V-1040', 'Total': '\$245.00', 'Estado': 'Completada'},
    ],
    'payment-methods' => [
      {'Método': 'Efectivo', 'Estado': 'Activo'},
      {'Método': 'Tarjeta', 'Estado': 'Activo'},
    ],
    'cash/sessions/current' => [
      {
        'Caja': 'Caja principal',
        'Turno': 'Abierto',
        'Fondo': '\$1,000.00',
        'Esperado': '\$1,320.00',
      },
    ],
    'cash/movements' => [
      {'Movimiento': 'Fondo inicial', 'Monto': '\$1,000.00'},
      {'Movimiento': 'Retiro', 'Monto': '\$200.00'},
    ],
    'customers' => [
      {
        'Cliente': 'María López',
        'Teléfono': '555 010 2040',
        'Saldo': '\$320.00',
      },
      {
        'Cliente': 'Carlos Ruiz',
        'Teléfono': '555 010 2078',
        'Saldo': '\$185.00',
      },
    ],
    'suppliers' => [
      {'Proveedor': 'Distribuidora del Norte', 'Contacto': '555 100 3000'},
      {'Proveedor': 'Lácteos Central', 'Contacto': '555 100 4050'},
    ],
    'supplier-visits' => [
      {
        'Proveedor': 'Distribuidora del Norte',
        'Día': 'Martes',
        'Horario': '09:00–11:00',
      },
      {
        'Proveedor': 'Lácteos Central',
        'Día': 'Jueves',
        'Horario': '10:00–12:00',
      },
    ],
    'purchases' => [
      {
        'Compra': 'C-20261127-01',
        'Proveedor': 'Distribuidora del Norte',
        'Total': '\$4,250.00',
      },
    ],
    'purchase-lists' => [
      {'Lista': 'Reposición semanal', 'Productos': 8, 'Estado': 'Activa'},
    ],
    'purchase-recommendations/missing' => [
      {'Producto': 'Frijol negro 1 kg', 'Faltante': 4},
      {'Producto': 'Leche entera 1 L', 'Faltante': 2},
    ],
    'online-orders' => [
      {'Pedido': 'PED-1042', 'Cliente': 'María López', 'Estado': 'Aprobado'},
      {
        'Pedido': 'PED-1043',
        'Cliente': 'Carlos Ruiz',
        'Estado': 'En preparación',
      },
    ],
    'reports/inventory' => [
      {'Indicador': 'Valor a costo', 'Valor': '\$42,800.00'},
      {'Indicador': 'Productos bajos', 'Valor': 5},
      {'Indicador': 'Productos agotados', 'Valor': 2},
    ],
    'reports/products' => [
      {
        'Producto': 'Leche entera 1 L',
        'Ingreso': '\$2,240.00',
        'Margen': '18%',
      },
      {'Producto': 'Arroz 1 kg', 'Ingreso': '\$1,625.00', 'Margen': '22%'},
    ],
    _ => const [],
  };
}
