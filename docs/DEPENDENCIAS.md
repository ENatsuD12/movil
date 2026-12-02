# Auditoría de dependencias — PoSly Mobile

Registro de la revisión de dependencias Flutter del cliente móvil.
**No se modificaron versiones, `pubspec.yaml` ni `pubspec.lock`**: este
documento solo reporta el estado observado.

## Entorno de la auditoría

| Elemento | Valor |
| --- | --- |
| Flutter | 3.47.8 (stable, 2026-10-22) |
| Dart | 3.13.7 (SDK del proyecto: `^3.13.4`) |
| Restricción lock | `dart >=3.13.4 <4.0.0`, `flutter >=3.47.0` |
| Paquetes en `pubspec.lock` | 102 (94 resueltos desde pub.dev, resto SDK/path) |
| Fecha de revisión | 2026-12-01 |

## Herramientas de escaneo

| Herramienta | Estado |
| --- | --- |
| `osv-scanner` | **No instalado** (no está en `PATH`) |
| `snyk` / `snyk test` | **No configurado** (binario y token ausentes) |
| `flutter pub outdated` | Ejecutado ✔ (resultado abajo) |
| OSV.dev API (`POST https://api.osv.dev/v1/querybatch`) | Ejecutado ✔ vía HTTP |

Snyk **no está configurado** en el proyecto ni en el entorno de build: no
existe `.snyk`, `SNYK_TOKEN` ni paso de CI asociado. No se instalaron
herramientas globales durante la auditoría.

Como sustituto de `osv-scanner` se consultó la **API pública de OSV** (mismo
origen de datos que usa el scanner) con las 94 dependencias hosted del
`pubspec.lock` (ecosistema `Pub`, versión exacta):

```text
consultadas: 94   con hallazgos: 0
```

**Resultado: 0 vulnerabilidades conocidas** en las dependencias resueltas a
fecha 2026-12-01.

## Dependencias directas

`flutter pub outdated` no marca diferencias entre "Current" y "Upgradable" salvo
en las tres filas señaladas.

| Paquete | pubspec | Resuelto | Última | Estado |
| --- | --- | --- | --- | --- |
| `connectivity_plus` | `^7.3.2` | 7.3.2 | 7.3.2 | Al día |
| `cupertino_icons` | `^1.0.8` | 1.0.9 | 2.0.0 | **Desactualizado** (major) |
| `flutter_jailbreak_detection` | path override | 1.10.0 | 1.10.0 | Local (`packages/…`), al día |
| `flutter_secure_storage` | `^9.2.4` | 9.2.4 | 11.2.0 | **Desactualizado** (2 majors) |
| `graphify` | `^1.0.5` | 1.2.1 | 1.2.1 | Al día |
| `hive` | `^2.2.3` | 2.2.3 | 2.2.3 | Al día |
| `hive_flutter` | `^1.1.0` | 1.1.0 | 1.1.0 | Al día |
| `http` | `^1.3.0` | 1.6.0 | 1.6.0 | Al día |
| `image_picker` | `^1.2.4` | 1.2.4 | 1.2.4 | Al día |
| `mobile_scanner` | `^7.5.0` | 7.5.0 | 7.5.0 | Al día |
| `uuid` | `^4.6.0` | 4.6.0 | 4.6.0 | Al día |

### Dev dependencies

| Paquete | pubspec | Resuelto | Estado |
| --- | --- | --- | --- |
| `flutter_lints` | `^6.0.0` | 6.0.0 | Al día |
| `flutter_test` / `integration_test` | SDK | — | Al día (SDK) |

## Paquetes con actualización disponible (transitivas)

8 dependencias quedaron fijadas por el lock en versiones anteriores a la última
compatible ("8 upgradable dependencies are locked"):

| Paquete | Actual | Disponible | Salto |
| --- | --- | --- | --- |
| `code_assets` | 1.2.1 | 2.2.0 | major |
| `hooks` | 2.0.2 | 2.2.0 | minor |
| `meta` | 1.18.3 | 1.19.0 | minor |
| `objective_c` | 9.5.0 | 9.6.4 | patch/minor |
| `petitparser` | 7.0.2 | 7.1.0 | minor |
| `record_use` | 0.6.0 | 1.1.1 | major |
| `vector_math` | 2.4.0 | 2.4.4 | patch |
| `xml` | 7.0.1 | 7.1.0 | minor |

Además, 7 dependencias están restringidas por `pubspec` a versiones menores
que la resolvible: `cupertino_icons` (→2.0.0), `flutter_secure_storage`
(→11.2.0), `cross_file` (→0.4.0), `flutter_secure_storage_linux` (→3.0.3),
`flutter_secure_storage_platform_interface` (→2.1.1),
`flutter_secure_storage_web` (→2.1.1), `flutter_secure_storage_windows`
(→4.2.2), `win32` (→6.4.0). `material_color_utilities` 0.13.0 → 0.13.1 y
`test_api` 0.7.12 → 0.7.15 también tienen parche pendiente.

## Paquetes discontinuados

`flutter pub outdated` reporta dos dependencias sin mantenimiento:

| Paquete | Versión | Vía | Impacto |
| --- | --- | --- | --- |
| `flutter_secure_storage_macos` | 3.1.3 | transitiva de `flutter_secure_storage` 9.x | Solo macOS; irrelevante para el build móvil, se resuelve al subir a 11.x |
| `js` | 0.6.7 | transitiva (cadena de `flutter_secure_storage_web`) | Solo web; no afecta Android/iOS |

Ninguna de las dos entra en el binario de Android/iOS. Ambas desaparecen al
actualizar `flutter_secure_storage` a 11.x.

## Observaciones y recomendaciones

1. **Sin riesgos conocidos hoy**: OSV no reporta CVEs para ninguna de las 94
   dependencias hosted.
2. **`flutter_secure_storage` 9.2.4 → 11.2.0** es la actualización de mayor
   valor: elimina las dos dependencias discontinuadas y acumula dos majors de
   correcciones. Requiere revisar la API (`AndroidOptions`, `IOSOptions`) en
   `lib/` — fuera del alcance de esta auditoría (otros agentes trabajan Dart).
3. **`cupertino_icons` 1.0.9 → 2.0.0** es un cambio de fuente de iconos; el
   proyecto usa `uses-material-design: true`, así que conviene validar que no
   se referencien glifos de Cupertino antes de saltar de major.
4. **`flutter_secure_storage` es dependencia de seguridad** (almacenamiento de
   tokens). Conviene planificar el upgrade antes del release aunque hoy no
   tenga CVEs, porque la rama 9.x ya no recibe parches.
5. Las 8 transitivas desactualizadas se destraban solas con
   `flutter pub upgrade` (sin tocar `pubspec.yaml`); no se ejecutó porque el
   alcance de esta tarea prohíbe cambiar versiones.
6. **Snyk**: si el equipo quiere escaneo continuo, hace falta `SNYK_TOKEN` y un
   paso de CI dedicado. `osv-scanner` (binario Go, sin token) es la alternativa
   más simple de integrar.

## Reproducir la auditoría

```powershell
cd D:\PosLyEnd\movil
flutter pub outdated

# Equivalente a osv-scanner usando la API pública de OSV
D:\Tools\graphify\venv\Scripts\python.exe -c "import yaml,json,urllib.request; pk=yaml.safe_load(open('pubspec.lock',encoding='utf-8'))['packages']; q=[{'package':{'ecosystem':'Pub','name':k},'version':v['version']} for k,v in pk.items() if v.get('source')=='hosted']; req=urllib.request.Request('https://api.osv.dev/v1/querybatch',data=json.dumps({'queries':q}).encode(),headers={'Content-Type':'application/json'}); r=json.load(urllib.request.urlopen(req)); print([n['package']['name'] for n,x in zip(q,r['results']) if x.get('vulns')] or 'sin hallazgos')"
```
