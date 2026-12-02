# Permisos y configuración nativa de PoSly Mobile

Documento de referencia de los permisos que declara (y que **no** declara) la
app, dónde se declaran y quién los consume.

Última revisión: 2026-12-01.

## Matriz de permisos

| Permiso / clave | Plataforma | Para qué se usa | ¿Runtime? | Estado | Archivo donde se declara |
| --- | --- | --- | --- | --- | --- |
| `android.permission.INTERNET` | Android | Llamadas HTTP/HTTPS a la API (`ApiClient`), descarga de imágenes y WebSocket de sincronización | No (permiso normal, se concede al instalar) | Declarado explícitamente | `android/app/src/main/AndroidManifest.xml` |
| `android.permission.ACCESS_NETWORK_STATE` | Android | Detectar conectividad / modo offline antes de llamar a la API | No (permiso normal) | Declarado explícitamente | `android/app/src/main/AndroidManifest.xml` |
| `android.permission.CAMERA` | Android | Escaneo de códigos de barras con `mobile_scanner` y captura de evidencia de mermas con `image_picker` | **Sí** (`dangerous`) | Declarado | `android/app/src/main/AndroidManifest.xml` |
| `android.hardware.camera` (`uses-feature`, `required="false"`) | Android | Marca el uso de cámara sin excluir dispositivos sin cámara en Play Store | No aplica | Declarado | `android/app/src/main/AndroidManifest.xml` |
| `NSCameraUsageDescription` | iOS | Texto del prompt del sistema al abrir la cámara (escaneo / evidencia) | **Sí** (prompt del sistema) | Declarado con descripción en español | `ios/Runner/Info.plist` |
| `NSPhotoLibraryUsageDescription` | iOS | Texto del prompt al elegir una foto de la galería como evidencia | **Sí** (prompt del sistema) | Declarado con descripción en español | `ios/Runner/Info.plist` |

Notas de plataforma:

- En iOS no se declaran claves de ATS (`NSAppTransportSecurity`): en release la
  app exige HTTPS y en desarrollo se usa `localhost`/IPs de LAN desde el
  simulador, que iOS ya permite sin excepciones para `localhost`.
- En iOS no se declara `NSPhotoLibraryAddUsageDescription` porque la app solo
  **lee** de la galería, nunca escribe en ella.
- En Android no se declara `READ_MEDIA_IMAGES` ni `READ_EXTERNAL_STORAGE`:
  `image_picker` usa el Photo Picker / SAF, que no requiere permiso de
  almacenamiento.

## Permisos deliberadamente ausentes

La app no los usa; si en el futuro se agrega una función que los requiera, debe
justificarse aquí antes de declararlos.

- Ubicación (`ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`,
  `ACCESS_BACKGROUND_LOCATION`).
- Micrófono (`RECORD_AUDIO`).
- Contactos (`READ_CONTACTS`, `WRITE_CONTACTS`).
- Notificaciones push (`POST_NOTIFICATIONS`, Firebase Messaging) y cualquier
  servicio de push.
- Deep links / App Links (no hay `intent-filter` con `VIEW` +
  `BROWSABLE` ni `CFBundleURLTypes` en iOS). `MainActivity` solo tiene el
  `intent-filter` `MAIN`/`LAUNCHER`.
- Almacenamiento externo (`WRITE_EXTERNAL_STORAGE`).
- Biometría/huella, SMS, teléfono, calendario.

## Seguridad de respaldo (Android backup)

- `android:allowBackup="false"`: la app no participa en Auto Backup ni en
  transferencia directa entre dispositivos, por lo que tokens de sesión,
  cajas Hive y caché nunca salen del dispositivo.
- Aun así se declaran reglas de exclusión como **defensa en profundidad**
  (algunos OEM y `adb backup` no respetan el flag estrictamente):
  - `android:fullBackupContent="@xml/backup_rules"` (API 23–30).
  - `android:dataExtractionRules="@xml/data_extraction_rules"` (API 31+,
    cubre `cloud-backup` y `device-transfer`).
- Ambas reglas excluyen **todo** el almacenamiento de la app
  (`root`, `file`, `database`, `sharedpref`, `external` y sus variantes
  `device_*`), lo que incluye:
  - `flutter_secure_storage` (`sharedpref`: `FlutterSecureStorage.xml` y los
    keysets de `androidx.security`).
  - Hive (`file`: cajas `.hive` y `.lock`).
  - Sesiones y caché propias (`file`, `database`).

Archivos:

- `android/app/src/main/AndroidManifest.xml`
- `android/app/src/main/res/xml/backup_rules.xml`
- `android/app/src/main/res/xml/data_extraction_rules.xml`

## HTTP en claro (cleartext) solo en desarrollo

- **Release:** `android:usesCleartextTraffic="false"` en el manifest principal y
  sin `networkSecurityConfig`. La app además valida que `API_BASE_URL` sea
  HTTPS en release (ver `docs/RELEASE.md` y `scripts/release.ps1`).
- **Debug y profile:** sus manifests activan `usesCleartextTraffic="true"` y
  apuntan a `@xml/network_security_config_debug`, que permite HTTP **solo** a:
  - `10.0.2.2` (host desde el emulador Android)
  - `localhost`
  - `127.0.0.1`
  - `10.3.3.236` (backend de pruebas en LAN)

  Cualquier otro host en debug/profile sigue exigiendo HTTPS
  (`base-config cleartextTrafficPermitted="false"`).

`network_security_config_debug.xml` vive en `res/xml` de `main` para no
duplicarlo entre `debug` y `profile`, pero **solo** lo referencian
`src/debug/AndroidManifest.xml` y `src/profile/AndroidManifest.xml`; el manifest
de release no lo referencia, por lo que en producción es un recurso inerte.

Archivos:

- `android/app/src/main/AndroidManifest.xml` (`usesCleartextTraffic="false"`)
- `android/app/src/debug/AndroidManifest.xml`
- `android/app/src/profile/AndroidManifest.xml`
- `android/app/src/main/res/xml/network_security_config_debug.xml`

> Los manifests de debug/profile usan `tools:replace="android:usesCleartextTraffic"`
> porque el valor de `main` es `false`. Es el mecanismo estándar de fusión de
> manifests de AGP y no afecta al build de release.

## Pendiente (siguiente agente)

El **manejo de denegación permanente** de permisos runtime (CAMERA en Android y
cámara/fotos en iOS) todavía no está implementado: hoy, si el usuario marca
"No volver a preguntar" o niega el permiso en iOS, la app no muestra un diálogo
que explique el problema ni un atajo a los ajustes del sistema. Ese flujo
(`permission_handler` + `openAppSettings()`, mensajes de UI y estados de
error del escáner) queda a cargo del siguiente agente; este documento y los
manifests ya dejan los permisos declarados y acotados para ese trabajo.

## Cómo validar los cambios

```powershell
# XML bien formado
[xml](Get-Content .\android\app\src\main\AndroidManifest.xml) | Out-Null

# Permisos efectivos del APK/AAB (requiere build; no ejecutar en este cambio)
# .\gradlew :app:processReleaseManifest
```

Revisión manual esperada en el manifest fusionado de release:

- `INTERNET`, `ACCESS_NETWORK_STATE`, `CAMERA` presentes.
- `allowBackup="false"`.
- Sin `usesCleartextTraffic="true"` ni `networkSecurityConfig`.
- Sin permisos de ubicación, micrófono, contactos, notificaciones ni deep links.
