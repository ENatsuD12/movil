# Iconos y nombre visible de PoSly Mobile

Iconos oficiales generados desde el logo del repositorio
(`assets/images/LOGO-CLARO.png`, 507×492 px, fondo transparente) y nombre
visible unificado como **PoSly**.

## Fuente

| Elemento | Valor |
| --- | --- |
| Asset fuente | `assets/images/LOGO-CLARO.png` |
| Tamaño original | 507 × 492 px (RGBA) |
| Área útil (bbox alfa) | 499 × 480 px, recortada antes de escalar |
| Paleta | Azul marino `#1B223C`, gris claro `#D0D3DC`, cian `#1FA8C4` aprox. |
| Fondo aplicado | Blanco `#FFFFFF` (el logo es la versión "clara") |

El script de generación recorta el margen transparente y escala con
`LANCZOS` conservando la relación de aspecto: **el logo nunca se deforma**.
La regeneración es reproducible con Pillow 13.0.0
(`D:\Tools\graphify\venv\Scripts\python.exe`).

## Android

### Icono legacy (API < 26) — `@mipmap/ic_launcher`

Lienzo cuadrado opaco con fondo blanco; el arte ocupa el **86 %** del lado
(margen uniforme de ~7 % por lado).

| Densidad | px | Archivo | Modo | Peso |
| --- | --- | --- | --- | --- |
| mdpi | 48 × 48 | `res/mipmap-mdpi/ic_launcher.png` | RGB | 2.1 KB |
| hdpi | 72 × 72 | `res/mipmap-hdpi/ic_launcher.png` | RGB | 3.8 KB |
| xhdpi | 96 × 96 | `res/mipmap-xhdpi/ic_launcher.png` | RGB | 5.8 KB |
| xxhdpi | 144 × 144 | `res/mipmap-xxhdpi/ic_launcher.png` | RGB | 10.8 KB |
| xxxhdpi | 192 × 192 | `res/mipmap-xxxhdpi/ic_launcher.png` | RGB | 16.3 KB |

### Icono adaptativo (API 26+) — `mipmap-anydpi-v26`

- `res/mipmap-anydpi-v26/ic_launcher.xml` → `<adaptive-icon>` con
  `background = @color/ic_launcher_background` y
  `foreground = @mipmap/ic_launcher_foreground`.
- `res/values/ic_launcher_background.xml` → color `#FFFFFF`.
- Capa foreground **transparente** (RGBA), lienzo de 108 dp por densidad:

| Densidad | px | Archivo | Peso |
| --- | --- | --- | --- |
| mdpi | 108 × 108 | `res/mipmap-mdpi/ic_launcher_foreground.png` | 5.1 KB |
| hdpi | 162 × 162 | `res/mipmap-hdpi/ic_launcher_foreground.png` | 9.7 KB |
| xhdpi | 216 × 216 | `res/mipmap-xhdpi/ic_launcher_foreground.png` | 15.2 KB |
| xxhdpi | 324 × 324 | `res/mipmap-xxhdpi/ic_launcher_foreground.png` | 27.6 KB |
| xxxhdpi | 432 × 432 | `res/mipmap-xxxhdpi/ic_launcher_foreground.png` | 41.8 KB |

**Zona segura:** Android recorta el foreground a la máscara del launcher y
garantiza visibilidad solo en un círculo de 66 dp de diámetro (33 dp de radio)
centrado en el lienzo de 108 dp. El arte se dimensiona al **60 % del lienzo**
(64.8 dp de ancho) y, medido sobre el alfa real, su punto más lejano del centro
queda a **≤ 30.7 dp** en todas las densidades: dentro de la zona segura, por lo
que queda íntegro en máscaras círculo, squircle, rounded-square y teardrop
(la esquina del *bounding box* está vacía, el logo no es un cuadrado lleno).

No se declara `roundIcon` en el manifiesto (el proyecto no lo usaba); los
launchers que piden icono redondo reciben el adaptativo. Tampoco se añadió
capa `monochrome` (iconos temáticos de Android 13): el logo es multicolor con
contraformas blancas y un silencio monocromo perdería legibilidad.

### Nombre visible Android

`android/app/src/main/AndroidManifest.xml`:

```xml
<application android:label="PoSly" ... >
```

## iOS

`ios/Runner/Assets.xcassets/AppIcon.appiconset/` — se conservaron **nombres y
tamaños exactos** exigidos por `Contents.json` (sin cambios en el catálogo).
Todos los PNG son **RGB sin canal alfa** (requisito de App Store para el icono
de marketing). Fondo blanco; el arte ocupa el **76 %** del lienzo (~12 % de
aire por lado), de modo que las esquinas redondeadas que aplica iOS no cortan
el logo.

| Archivo | px | Peso |
| --- | --- | --- |
| `Icon-App-20x20@1x.png` | 20 × 20 | 0.5 KB |
| `Icon-App-20x20@2x.png` / `Icon-App-40x40@1x.png` | 40 × 40 | 1.4 KB |
| `Icon-App-20x20@3x.png` | 60 × 60 | 2.5 KB |
| `Icon-App-29x29@1x.png` | 29 × 29 | 0.9 KB |
| `Icon-App-29x29@2x.png` | 58 × 58 | 2.3 KB |
| `Icon-App-29x29@3x.png` | 87 × 87 | 4.2 KB |
| `Icon-App-40x40@2x.png` | 80 × 80 | 3.7 KB |
| `Icon-App-40x40@3x.png` / `Icon-App-60x60@2x.png` | 120 × 120 | 6.8 KB |
| `Icon-App-60x60@3x.png` | 180 × 180 | 12.6 KB |
| `Icon-App-76x76@1x.png` | 76 × 76 | 3.5 KB |
| `Icon-App-76x76@2x.png` | 152 × 152 | 9.9 KB |
| `Icon-App-83.5x83.5@2x.png` | 167 × 167 | 11.4 KB |
| `Icon-App-1024x1024@1x.png` | 1024 × 1024 | 175.5 KB |

`Contents.json` no se modificó: los 19 slots (iPhone, iPad, ios-marketing)
siguen apuntando a los mismos archivos, incluidos los compartidos entre
idiomas (`20x20@2x`, `29x29@2x`, `40x40@2x`, `76x76@2x`).

### Nombre visible iOS

`ios/Runner/Info.plist`:

```xml
<key>CFBundleDisplayName</key>
<string>PoSly</string>
```

`CFBundleName` se mantiene en `posly` (nombre interno del bundle, no se
muestra al usuario cuando existe `CFBundleDisplayName`).

## Validación

```powershell
# Dimensiones y modo de todos los iconos generados
D:\Tools\graphify\venv\Scripts\python.exe -c "from PIL import Image;import glob;[print(f, Image.open(f).size, Image.open(f).mode) for f in glob.glob(r'D:\PosLyEnd\movil\**\*ic_launcher*.png', recursive=True)]"
```

Resultados verificados:

- Android legacy: 48, 72, 96, 144 y 192 px, RGB opaco.
- Android foreground: 108, 162, 216, 324 y 432 px, RGBA con alfa; radio máximo
  del arte 29.7–30.7 dp < 33 dp (zona segura).
- iOS: los 19 slots de `Contents.json` resuelven a los 15 archivos existentes,
  cada uno con `size × scale` exacto, RGB sin alfa.
- iPhone/iPad iconos pequeños: el detalle fino del logo se simplifica a ese
  tamaño por píxel, pero la silueta "P" con ondas se mantiene reconocible.

## Pendientes / notas

- No se ejecutó `flutter build` ni Gradle al generar los iconos: la
  verificación de compilación y del `AndroidManifest` la hacen los agentes de
  build.
- Si el logo se rediseña, volver a ejecutar la generación con el mismo
  criterio de márgenes (86 % legacy, 60 % adaptativo, 76 % iOS).
