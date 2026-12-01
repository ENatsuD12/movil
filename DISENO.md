# Diseño móvil — Posly

Este documento resume cómo la app Flutter aplica el sistema de diseño de `Posly/docs/design-system.md`.

## Tokens

- **Marca:** `#101B2F` azul marino, `#03BBD7` turquesa, `#FAF7EE` crema, `#FFFFFF` superficie, `#DBDFE8` borde.
- **Texto:** `#101B2F` principal, `#4A5261` secundario, `#475569` muted, `#7A879C` deshabilitado.
- **Estados:** éxito `#10B981`, advertencia `#F59E0B`, error `#EF4444`, información `#03BBD7`, con fondos y textos del design system web.
- **Oscuro:** fondo `#09090B`, superficie `#101B2F`, borde `#27272A`, texto `#FAFAFA`.
- **Radios:** controles 12 px, tarjetas 20 px, paneles 24 px, píldoras completas.
- **Tipografía:** Montserrat 400/500/600/700/800, incluida en `assets/fonts`.

## Implementación

- `lib/app/posly_theme.dart` define `PoslyColors`, `PoslyRadii`, `PoslySpacing` y todos los temas de componentes (botones, inputs, tarjetas, tabs, navegación, diálogos, snackbars).
- El fondo de la app interna es blanco; auth y bienvenida usan crema.
- El botón primario es azul marino con texto blanco; el turquesa queda como acento y foco.
- `PoslyBrandMark` usa el logo oficial `assets/images/LOGO-CLARO.png` dentro de un chip blanco.
- El shell tiene AppBar con título y contexto, rail lateral/drawer agrupado por Principal, Módulos y Sistema, y navegación inferior con borde superior.
- El dashboard usa el banner de marca, KPIs en dos columnas en móvil y tarjetas con borde del tema.
- `ModuleScreen` usa un encabezado con icono, descripción, selector de vista y tarjetas de registros consistentes.

## Sidebar móvil

El drawer replica el sidebar web adaptado a pantalla táctil:

- Fondo blanco en claro y `#09090B` en oscuro, con el mismo borde y acento que
  la web.
- Encabezado con logo oficial dentro de un chip blanco, nombre **Posly** y
  descriptor **Tu punto de venta**.
- El sidebar contiene las opciones secundarias: Operación → Clientes,
  Catálogo → Productos, Compras → Proveedores y Compras, Reportes y
  Configuración.
- Los accesos principales viven solo en la barra inferior: Inicio, POS, Pedidos
  e Inventario. No se duplican en el sidebar.
- El grupo activo se abre automáticamente; el hijo activo usa fondo de acento,
  icono turquesa y punto de estado.
- Selector de negocio/sucursal y usuario al pie, con cierre de sesión.
- Notificaciones está en la barra superior, junto al avatar.
- El cambio de tema y la sincronización viven en Configuración.

## Navegación móvil

La navegación se agrupa igual que el sidebar web, pero solo muestra lo que la
Especificación Maestra asigna a la operación móvil:

| Ubicación | Elementos |
|---|---|
| Barra inferior | Inicio, POS, Pedidos, Inventario |
| Sidebar · Operación | Clientes |
| Sidebar · Catálogo | Productos |
| Sidebar · Compras | Proveedores, Compras y reposición |
| Sidebar · Reportes | Reportes generales |
| Sidebar · Configuración | Tema y sincronización |

Notificaciones se abre desde el icono de campana en la barra superior.

**No se muestran en móvil:** usuarios, roles, sucursales, configuración del
negocio, precios e impuestos, métodos de pago, finanzas, auditoría, tienda en
línea, catálogo público ni cumplimiento interno. La caja, ventas y clientes se
operan desde el Punto de Venta.

Cada elemento se filtra por permisos reales (`_canSee`) y el backend sigue
siendo la autoridad.

## Arquitectura

La app mantiene la separación de capas recomendada por la guía móvil:

- `features/*/..._screen.dart` → vistas.
- `features/*/..._repository.dart` y `..._models.dart` → datos y reglas de
  presentación.
- `core/api`, `core/auth`, `core/security` y `features/offline` → servicios,
  sesión, seguridad y cola offline.
- `flutter_secure_storage` para el token; Hive para la cola local; HTTPS para
  las llamadas; cierre de sesión ante `401`.

## Validación

```powershell
flutter pub get
flutter analyze
flutter test
```

Resultado: análisis sin issues y 104 pruebas en verde.
