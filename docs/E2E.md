# Prueba E2E de la API local

Prueba de integración real del cliente Flutter (`lib/core/api/api_client.dart`)
contra una API Laravel en ejecución. No usa la UI ni `FlutterSecureStorage`:
hace login por HTTP, toma el contexto `business`/`branch` de la respuesta y
ejecuta los flujos con el token devuelto.

- Test: `test/e2e/api_e2e_test.dart`
- Script: `scripts/e2e-local.ps1`

## Ejecución rápida

Desde `D:\PosLyEnd\movil`:

```powershell
pwsh -File scripts/e2e-local.ps1
```

El script:

1. Comprueba `GET {API_BASE_URL}/up`.
2. Si la API no responde, inicia
   `php artisan serve --host=127.0.0.1 --port=8000 --no-reload` en
   `D:\PosLyEnd\Posly` como proceso hijo.
3. Espera hasta 60 s a que `/up` conteste.
4. Ejecuta `flutter test test/e2e/api_e2e_test.dart` con `POSLY_E2E=1` y
   `API_BASE_URL=http://127.0.0.1:8000`.
5. Detiene el proceso del servidor (árbol completo) y restaura las variables
   de entorno, incluso si la prueba falla.

Si la API ya estaba corriendo, el script la reutiliza y **no** la detiene.

### Parámetros

```powershell
pwsh -File scripts/e2e-local.ps1 `
  -BaseUrl http://127.0.0.1:8000 `
  -ApiPath D:\PosLyEnd\Posly `
  -MobilePath D:\PosLyEnd\movil `
  -StartupTimeoutSeconds 90
```

### Ejecución manual

```powershell
# Terminal 1: API
cd D:\PosLyEnd\Posly
php artisan serve --host=127.0.0.1 --port=8000 --no-reload

# Terminal 2: prueba
cd D:\PosLyEnd\movil
$env:POSLY_E2E = '1'
$env:API_BASE_URL = 'http://127.0.0.1:8000'
flutter test test/e2e/api_e2e_test.dart
```

Sin `POSLY_E2E=1` la prueba se marca como omitida, por lo que
`flutter test` sigue funcionando sin una API local.

## Credenciales y contexto

- Usuario: `owner-posly@posly.test`
- Contraseña: `posly.end_`
- `API_BASE_URL`: variable de entorno; por defecto
  `http://127.0.0.1:8000`. `ApiClient` añade `/api/v1`.
- `requireHttps: false` para permitir HTTP local.
- El negocio y la sucursal activos se toman de `memberships` del login
  (primer negocio y primera sucursal). Si el usuario no tiene ninguno, la
  prueba falla con un mensaje explícito.

## Cobertura

| Flujo | Endpoint(s) |
| --- | --- |
| Login y token | `POST auth/login` |
| Usuario y contexto | `GET auth/me` |
| Dashboard | `GET dashboard` |
| Productos | `GET products` |
| Inventario | `GET inventory` |
| Clientes | `GET customers` |
| Ventas | `GET sales` |
| Cliente de prueba | `POST customers`, `PUT customers/{id}`, `GET customers/{id}`, `DELETE customers/{id}` |
| Producto de servicio de prueba | `POST products`, `PATCH products/{id}`, `GET products/{id}`, `DELETE products/{id}` |
| Opciones de catálogo | `GET catalog/options` (unidad de medida, listas de precio) |
| Notificación | `GET notifications`, `PATCH notifications/{id}/read` si hay alguna sin leer |

## Limpieza

- Los registros creados se borran con `DELETE` al final del flujo y, de forma
  defensiva, en el bloque `finally` si el test falla antes.
- El token se revoca con `POST auth/logout` al terminar.
- Los productos y clientes usan borrado lógico (soft delete) en el backend,
  por lo que la fila permanece en la base de datos con `deleted_at`, pero deja
  de estar visible para la API. Los nombres y SKU llevan el prefijo `E2E` y un
  timestamp para poder identificarlos.
- La marca de lectura de una notificación no se puede revertir por API; solo
  se modifica si existe una notificación pendiente. Esta prueba no crea
  notificaciones.

## Diagnóstico

- **`La API no respondió en /up`**: revisa que PostgreSQL/Supabase esté
  accesible según `Posly/.env`, ejecuta `php artisan migrate:status` y revisa
  el log que imprime el script.
- **`Correo o contraseña incorrectos` o error de conexión a la base**:
  verifica el usuario owner y la conectividad con Supabase.
- **`El usuario de prueba no tiene sucursales activas`**: el seed debe dejar
  una sucursal activa asignada al owner.
- **`No se encontró flutter/php`**: agrega ambos binarios al `PATH`.
