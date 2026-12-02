# Release de PoSly Mobile

Flujo oficial para compilar el AAB y el APK de Android con **ofuscación de
Dart** y firma de release.

## Decisiones de este flujo

- Artefactos: **AAB + APK universal**.
- Ofuscación: **solo Dart** (`--obfuscate --split-debug-info`).
- R8/minify de Android: **no se activa** para evitar romper plugins.
- Firma: se mantiene la keystore actual.
- Símbolos: `build/symbols/<version>/`.
- Automatización: script local de PowerShell.

## Requisitos

- Flutter y Android SDK en PATH.
- `android/key.properties` con la firma de release.
- Keystore en la ruta indicada por `storeFile`
  (`android/keystore/posly-release.p12`).
- `pubspec.yaml` con versión semántica `X.Y.Z+build`.

## Uso

Desde `D:\PosLyEnd\movil`:

```powershell
.\scripts\release.ps1
```

Opciones:

```powershell
# Cambiar build number sin tocar pubspec
.\scripts\release.ps1 -BuildNumber 2

# Cambiar la URL de la API (debe ser HTTPS)
.\scripts\release.ps1 -ApiBaseUrl https://posly-ljru.onrender.com

# Omitir analyze/test (no recomendado)
.\scripts\release.ps1 -SkipChecks

# Exigir árbol de Git limpio
.\scripts\release.ps1 -RequireClean
```

## Qué hace el script

1. Valida que la URL sea HTTPS y que exista la keystore de release.
2. Advierte si hay cambios sin commit.
3. Ejecuta `flutter analyze` y `flutter test`.
4. Compila el AAB:

```powershell
flutter build appbundle --release --obfuscate `
  --split-debug-info=build/symbols/<version>/aab `
  --tree-shake-icons `
  --dart-define=API_BASE_URL=https://posly-ljru.onrender.com `
  --dart-define=POSLY_DEMO_MODE=false
```

5. Compila el APK universal con la misma configuración:

```powershell
flutter build apk --release --obfuscate `
  --split-debug-info=build/symbols/<version>/apk `
  --tree-shake-icons `
  --dart-define=API_BASE_URL=https://posly-ljru.onrender.com `
  --dart-define=POSLY_DEMO_MODE=false
```

6. Copia los artefactos y genera un manifiesto con hashes:

```text
build/release/<version>/
├── posly-<version>.aab
├── posly-<version>.apk
└── release-manifest.txt
```

## Rutas de salida

```text
build/release/<version>/posly-<version>.aab
build/release/<version>/posly-<version>.apk
build/symbols/<version>/aab/
build/symbols/<version>/apk/
```

## Símbolos de ofuscación

Los symbol files permiten convertir un stack trace ofuscado en nombres
legibles. Se generan por arquitectura:

```text
build/symbols/<version>/aab/app.android-arm64.symbols
build/symbols/<version>/aab/app.android-arm.symbols
build/symbols/<version>/aab/app.android-x64.symbols
```

Para simbolizar un stack trace:

```powershell
flutter symbolize `
  -i crash.txt `
  -d build/symbols/<version>/aab/app.android-arm64.symbols
```

Usa el archivo que corresponda a la arquitectura del dispositivo y al
artefacto (AAB o APK).

### Respaldo obligatorio

`build/` está ignorado por Git y **`flutter clean` borra los símbolos**.
Antes de limpiar, copia:

```powershell
Copy-Item build/symbols/<version> D:\PosLyEnd\release-symbols\<version> -Recurse
```

Guarda los símbolos de cada versión publicada. Sin ellos no se pueden leer
los reportes de fallos ofuscados.

## Firma

El script **no** firma con debug: si falta `key.properties` o la keystore,
aborta. Esto evita publicar un artefacto firmado incorrectamente.

La autoevaluación del proyecto indica que la contraseña de la keystore actual
es débil y quedó expuesta. Como se decidió mantenerla:

- No publiques el AAB en producción sin antes respaldarla de forma cifrada.
- Si aún no has subido nada a Play Console, conviene rotarla antes del primer
  envío. Si ya publicaste, cambiarla impediría actualizar la app.
- Nunca subas `key.properties` ni el `.p12` al repositorio.
- Respaldo cifrado: `docs/KEYSTORE.md` y `scripts/backup-keystore.ps1`.
- Controles de seguridad del cliente: `docs/SEGURIDAD.md`.

## Verificación posterior

- Instala el APK en un dispositivo real y prueba login + dashboard + POS.
- Sube el AAB a la pista interna de Play Console.
- Conserva `release-manifest.txt` y los símbolos junto al artefacto.
- Confirma que la app apunta a `https://posly-ljru.onrender.com`.

## Solución de problemas

- **`No se pudo leer version`**: revisa `version: X.Y.Z+build` en `pubspec.yaml`.
- **`La URL debe usar HTTPS`**: el release rechaza HTTP; usa `https://`.
- **Falta la keystore**: revisa `android/key.properties` y `storeFile`.
- **Advertencia de Kotlin Gradle Plugin**: viene del paquete local
  `flutter_jailbreak_detection`; no impide compilar.
- **`flutter clean` borró los símbolos**: vuelve a compilar; los símbolos no
  se pueden reconstruir para un artefacto ya publicado.
