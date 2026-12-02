# MVVM en PoSly Mobile

Patrón aplicado en todo el cliente Flutter:

```text
View (screen/tab/dialog)
   │  eventos del usuario
   ▼
ViewModel (ChangeNotifier)
   │  estados: loading, error, data
   ▼
Repository
   │  HTTP / cache / demo
   ▼
ApiClient (Service)
```

## Reglas

1. **View**: solo widgets, controladores de UI (`TextEditingController`,
   `TabController`, scroll) y navegación. No llama `ApiClient` ni repositorios.
2. **ViewModel**: extiende `PoslyViewModel` (`lib/core/mvvm/posly_view_model.dart`).
   Expone estado de solo lectura y métodos públicos. No usa `BuildContext`.
3. **Repository**: única fuente de datos del módulo. Decide demo/red/caché.
4. **Service**: `ApiClient` para HTTP.
5. La View crea el ViewModel en `initState`, lo escucha con
   `ListenableBuilder` y lo destruye en `dispose`.
6. Se conservan constructores públicos de las pantallas para no romper
   `PoslyShell` ni las pruebas.
7. En modo demo se conserva el comportamiento actual.
8. Los permisos se evalúan en el ViewModel y la vista solo oculta acciones.

## Base

```dart
abstract class PoslyViewModel extends ChangeNotifier {
  bool get loading;
  String? get error;
  @protected void setLoading(bool value);
  @protected void setError(String? value);
  @protected void notify();
}
```

## Ejemplo

- `lib/features/catalog/viewmodels/catalog_view_model.dart`
- `lib/features/catalog/catalog_screen.dart`
- `test/catalog_view_model_test.dart`

## Checklist por módulo

- [ ] Crear `<feature>/viewmodels/<modulo>_view_model.dart`.
- [ ] Mover a él: carga, filtros, paginación, acciones de escritura,
      permisos, estado de carga/error y datos.
- [ ] La View conserva solo UI y `BuildContext`.
- [ ] Usar `ListenableBuilder` (o `AnimatedBuilder`) para reconstruir.
- [ ] `dispose()` del ViewModel.
- [ ] Mantener demo, permisos y mensajes actuales.
- [ ] Agregar pruebas unitarias del ViewModel.
- [ ] `flutter analyze` limpio y pruebas del módulo en verde.
