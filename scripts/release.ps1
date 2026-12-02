[CmdletBinding()]
param(
    [string]$BuildName = '',
    [int]$BuildNumber = 0,
    [string]$ApiBaseUrl = 'https://posly-ljru.onrender.com',
    [switch]$SkipChecks,
    [switch]$RequireClean
)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

function Fail([string]$message) {
    Write-Host ""
    Write-Host "ERROR: $message" -ForegroundColor Red
    exit 1
}

Write-Host "=============================================="
Write-Host " PoSly Mobile - Build de release ofuscado"
Write-Host "=============================================="

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    Fail 'Flutter no esta en PATH.'
}

$api = $ApiBaseUrl.Trim().TrimEnd('/')
if ($api -notmatch '^https://') {
    Fail 'La URL de release debe usar HTTPS (la app rechaza HTTP en release).'
}

$pubspec = Get-Content 'pubspec.yaml' -Raw
if ($pubspec -notmatch '(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)') {
    Fail 'No se pudo leer version: X.Y.Z+build en pubspec.yaml.'
}

$pubName = $Matches[1]
$pubBuild = [int]$Matches[2]
if ([string]::IsNullOrWhiteSpace($BuildName)) { $BuildName = $pubName }
if ($BuildNumber -le 0) { $BuildNumber = $pubBuild }
$version = "$BuildName+$BuildNumber"

# --- Firma de release -------------------------------------------------------
$keyPropsPath = Join-Path $root 'android/key.properties'
if (-not (Test-Path $keyPropsPath)) {
    Fail 'Falta android/key.properties. Sin firma de release el build quedaria firmado con debug.'
}

$props = @{}
Get-Content $keyPropsPath | ForEach-Object {
    if ($_ -match '^\s*([^#=]+)=(.*)$') {
        $props[$Matches[1].Trim()] = $Matches[2].Trim()
    }
}

if (-not $props.ContainsKey('storeFile') -or [string]::IsNullOrWhiteSpace($props['storeFile'])) {
    Fail 'android/key.properties no define storeFile.'
}

$keystorePath = [IO.Path]::GetFullPath((Join-Path (Join-Path $root 'android/app') $props['storeFile']))
if (-not (Test-Path $keystorePath)) {
    Fail "No existe la keystore configurada: $keystorePath"
}

# --- Estado de Git ----------------------------------------------------------
$gitBranch = ''
$gitCommit = ''
try {
    $gitBranch = (git rev-parse --abbrev-ref HEAD 2>$null)
    $gitCommit = (git rev-parse --short HEAD 2>$null)
} catch {
    Write-Host "ADVERTENCIA: no se pudo leer el estado de Git." -ForegroundColor Yellow
}

$dirty = $false
try {
    $dirty = @(git status --porcelain 2>$null).Count -gt 0
} catch {
    $dirty = $true
}

if ($dirty) {
    if ($RequireClean) {
        Fail 'El repositorio tiene cambios sin commit y se uso -RequireClean.'
    }
    Write-Host "ADVERTENCIA: hay cambios sin commit; el artefacto no es reproducible desde un tag." -ForegroundColor Yellow
}

# --- Calidad ----------------------------------------------------------------
if (-not $SkipChecks) {
    Write-Host ""
    Write-Host "[1/4] flutter analyze"
    flutter analyze
    if ($LASTEXITCODE -ne 0) { Fail 'flutter analyze reporto problemas.' }

    Write-Host ""
    Write-Host "[2/4] flutter test"
    flutter test
    if ($LASTEXITCODE -ne 0) { Fail 'flutter test fallo.' }
} else {
    Write-Host ""
    Write-Host "[1/4] Checks omitidos (-SkipChecks)"
    Write-Host "[2/4] Checks omitidos (-SkipChecks)"
}

# --- Directorios de simbolos ------------------------------------------------
$symbolsRoot = Join-Path $root "build/symbols/$version"
$symbolsAab = Join-Path $symbolsRoot 'aab'
$symbolsApk = Join-Path $symbolsRoot 'apk'
New-Item -ItemType Directory -Force -Path $symbolsAab, $symbolsApk | Out-Null

$common = @(
    '--release',
    '--obfuscate',
    '--tree-shake-icons',
    "--dart-define=API_BASE_URL=$api",
    '--dart-define=POSLY_DEMO_MODE=false',
    "--build-name=$BuildName",
    "--build-number=$BuildNumber"
)
# --- AAB --------------------------------------------------------------------
Write-Host ""
Write-Host "[3/4] Compilando AAB ofuscado"
flutter build appbundle @common "--split-debug-info=build/symbols/$version/aab"
if ($LASTEXITCODE -ne 0) { Fail 'Fallo la compilacion del AAB.' }

# --- APK --------------------------------------------------------------------
Write-Host ""
Write-Host "[4/4] Compilando APK universal ofuscado"
flutter build apk @common "--split-debug-info=build/symbols/$version/apk"
if ($LASTEXITCODE -ne 0) { Fail 'Fallo la compilacion del APK.' }

# --- Verificacion de artefactos --------------------------------------------
$aab = Join-Path $root 'build/app/outputs/bundle/release/app-release.aab'
$apk = Join-Path $root 'build/app/outputs/flutter-apk/app-release.apk'

if (-not (Test-Path $aab)) { Fail 'No se genero el AAB.' }
if (-not (Test-Path $apk)) { Fail 'No se genero el APK.' }

$symbolFiles = @(Get-ChildItem $symbolsRoot -Recurse -File -ErrorAction SilentlyContinue)
if ($symbolFiles.Count -eq 0) {
    Fail 'No se generaron symbol files. La ofuscacion no se aplico correctamente.'
}

$releaseDir = Join-Path $root "build/release/$version"
New-Item -ItemType Directory -Force -Path $releaseDir | Out-Null

$aabOut = Join-Path $releaseDir "posly-$version.aab"
$apkOut = Join-Path $releaseDir "posly-$version.apk"
Copy-Item $aab $aabOut -Force
Copy-Item $apk $apkOut -Force

$aabHash = (Get-FileHash $aabOut -Algorithm SHA256).Hash
$apkHash = (Get-FileHash $apkOut -Algorithm SHA256).Hash
$flutterVersion = ((flutter --version 2>$null) | Select-Object -First 1)

$manifestPath = Join-Path $releaseDir 'release-manifest.txt'
@"
PoSly Mobile - Release
======================
Version:        $version
Fecha:          $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
API_BASE_URL:   $api
Git branch:     $gitBranch
Git commit:     $gitCommit
Git dirty:      $dirty
Flutter:        $flutterVersion
Ofuscacion:     Dart (--obfuscate --split-debug-info)
R8/minify:      No aplicado (solo Dart)

AAB:            $aabOut
AAB SHA256:     $aabHash
APK:            $apkOut
APK SHA256:     $apkHash

Simbolos AAB:   $symbolsAab
Simbolos APK:   $symbolsApk

Nota: build/ esta ignorado por Git y flutter clean borra los simbolos.
Guarda una copia fuera del proyecto antes de limpiar.
"@ | Set-Content -Path $manifestPath -Encoding UTF8

Write-Host ""
Write-Host "=============================================="
Write-Host " RELEASE LISTO" -ForegroundColor Green
Write-Host "=============================================="
Write-Host "Version:  $version"
Write-Host "AAB:      $aabOut"
Write-Host "APK:      $apkOut"
Write-Host "Manifest: $manifestPath"
Write-Host "Simbolos: $symbolsRoot"
Write-Host ""
Write-Host "ADVERTENCIA: build/ se borra con flutter clean." -ForegroundColor Yellow
Write-Host "Copia $symbolsRoot a un lugar seguro antes de limpiar." -ForegroundColor Yellow
