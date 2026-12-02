[CmdletBinding()]
param(
    [string]$OutputDir = 'D:\PosLyEnd\keystore-backups',
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

function Fail([string]$message) {
    Write-Host "ERROR: $message" -ForegroundColor Red
    exit 1
}

$keyPropsPath = Join-Path $root 'android/key.properties'
if (-not (Test-Path $keyPropsPath)) {
    Fail 'Falta android/key.properties.'
}

$props = @{}
Get-Content $keyPropsPath | ForEach-Object {
    if ($_ -match '^\s*([^#=]+)=(.*)$') {
        $props[$Matches[1].Trim()] = $Matches[2].Trim()
    }
}

if (-not $props.ContainsKey('storeFile') -or [string]::IsNullOrWhiteSpace($props['storeFile'])) {
    Fail 'key.properties no define storeFile.'
}

$keystorePath = [IO.Path]::GetFullPath((Join-Path (Join-Path $root 'android/app') $props['storeFile']))
if (-not (Test-Path $keystorePath)) {
    Fail "No existe la keystore: $keystorePath"
}

$gpg = (Get-Command gpg -ErrorAction SilentlyContinue).Source
if (-not $gpg -and (Test-Path 'C:\Program Files\Git\usr\bin\gpg.exe')) {
    $gpg = 'C:\Program Files\Git\usr\bin\gpg.exe'
}
if (-not $gpg) {
    Fail 'GPG no esta disponible. Instala GnuPG o usa Git for Windows.'
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$work = Join-Path $env:TEMP "posly-keystore-$stamp"
$tar = Join-Path $env:TEMP "posly-keystore-$stamp.tar.gz"
$output = Join-Path $OutputDir "posly-keystore-$stamp.tar.gz.gpg"

New-Item -ItemType Directory -Force -Path $work, $OutputDir | Out-Null
Copy-Item $keystorePath (Join-Path $work (Split-Path $keystorePath -Leaf))
Copy-Item $keyPropsPath (Join-Path $work 'key.properties')

@"
PoSly - Respaldo de keystore de release
=======================================
Fecha: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')

Contenido:
- $(Split-Path $keystorePath -Leaf): almacen de llaves de firma.
- key.properties: alias y contrasenas de la keystore.

Restauracion:
1. Descifra el archivo .gpg con la contrasena usada al crearlo.
2. Extrae el contenido.
3. Copia la keystore a android/keystore/ y key.properties a android/.

No subas este respaldo al repositorio.
"@ | Set-Content -Path (Join-Path $work 'README.txt') -Encoding UTF8

tar -czf $tar -C $work .
if ($LASTEXITCODE -ne 0) {
    Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
    Fail 'No se pudo crear el archivo tar.'
}

if ($DryRun) {
    Write-Host 'DRY RUN OK: keystore y key.properties empaquetados.' -ForegroundColor Green
    Write-Host "Se omitio el cifrado. Archivo temporal: $tar"
    Remove-Item $tar -Force -ErrorAction SilentlyContinue
    Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
    exit 0
}

Write-Host ''
Write-Host 'GPG pedira una contrasena para cifrar el respaldo.' -ForegroundColor Yellow
Write-Host 'Usa una contrasena distinta a la de la keystore y guardala fuera del equipo.' -ForegroundColor Yellow
Write-Host ''

& $gpg --symmetric --cipher-algo AES256 --output $output $tar
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $output)) {
    Remove-Item $tar -Force -ErrorAction SilentlyContinue
    Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
    Fail 'GPG no pudo cifrar el respaldo.'
}

Remove-Item $tar -Force -ErrorAction SilentlyContinue
Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue

Write-Host ''
Write-Host 'Respaldo cifrado creado:' -ForegroundColor Green
Write-Host "  $output"
Write-Host ''
Write-Host 'Guarda este archivo fuera del equipo y del repositorio.' -ForegroundColor Yellow
Write-Host 'Sin la keystore no podras publicar actualizaciones de la app.' -ForegroundColor Yellow
