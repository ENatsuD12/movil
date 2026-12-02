# Seguridad de PoSly Mobile

Estado de los controles de seguridad del cliente Flutter y su evidencia en
código.

## Sesión y datos locales

| Control | Estado | Implementación |
| --- | --- | --- |
| Token en almacenamiento seguro | Implementado | `flutter_secure_storage` en `core/auth/auth_repository.dart` |
| Base local cifrada | Implementado | Hive AES-256 en `features/offline/offline_store.dart`; llave en secure storage |
| Limpieza al cerrar sesión | Implementado | `AuthController.onSessionCleared` → `OfflineStore.clearAll()` en `main.dart` |
| Limpieza en 401 | Implementado | `handleUnauthorized()` dispara el mismo callback |
| Datos que se limpian | Cola offline, asignación, dispositivo y caché | `offline_queue`, `offline_meta`, `offline_cache` |
| Datos que no se limpian | Token/sesión (los borra `clearSession`), llave de cifrado | La llave se conserva para reutilizar las cajas |

## Privacidad de pantalla

| Control | Estado | Implementación |
| --- | --- | --- |
| Bloqueo de capturas / vista previa (Android) | Implementado | `MainActivity.kt` aplica `FLAG_SECURE` |
| Ocultar contenido al pasar a segundo plano (iOS) | Implementado, pendiente de compilar en macOS | `AppDelegate.swift` agrega un `UIVisualEffectView` con blur al perder foco |

> En iOS no se pudo ejecutar `xcodebuild` desde Windows. La implementación usa
> notificaciones estables (`willResignActiveNotification` /
> `didBecomeActiveNotification`) y la key window por `connectedScenes`.

## Red

| Control | Estado | Implementación |
| --- | --- | --- |
| HTTPS exclusivo en release | Implementado | `ApiClient.requireHttps = kReleaseMode` |
| HTTP local solo en debug/profile | Implementado | Manifest debug/profile + `network_security_config_debug.xml` |
| Cierre de sesión ante 401 | Implementado | `api.onUnauthorized = auth.handleUnauthorized` |
| Certificate pinning | Pendiente | Se implementará con pin SHA-256 configurable y modo desactivado por defecto |

## Dispositivo comprometido

| Control | Estado | Implementación |
| --- | --- | --- |
| Detección de root/jailbreak | Implementado | `core/security/security_service.dart` con `flutter_jailbreak_detection` |
| Aviso visible al usuario | Implementado | Banner en `posly_shell.dart` cuando `SecurityService.compromised` es true |
| Bloqueo total de la app | No aplicado | Solo se advierte; el backend sigue validando permisos |

## Logs y build

| Control | Estado | Implementación |
| --- | --- | --- |
| Sin `print`/`debugPrint` | Implementado | Sin coincidencias en `lib/` |
| Comentario de prueba eliminado | Implementado | `posly_app.dart` limpio |
| Ofuscación Dart | Implementado | `scripts/release.ps1` con `--obfuscate --split-debug-info` |
| Símbolos de ofuscación | Implementado | `build/symbols/<version>/` |
| Keystore fuera de Git | Implementado | `.p12`/`.jks` ignorados |
| Respaldo cifrado de keystore | Script y guía listos | `scripts/backup-keystore.ps1`, `docs/KEYSTORE.md`; falta ejecutarlo con la contraseña del usuario |

## Pendientes

- Implementar certificate pinning y documentar cómo calcular/rotar el pin.
- Validar la compilación iOS en macOS.
- Ejecutar el respaldo cifrado real de la keystore.
- Evaluar si el aviso de root/jailbreak debe bloquear la app o solo advertir.
- Validar en dispositivo que `FLAG_SECURE` y el blur de iOS no afectan la UX.
