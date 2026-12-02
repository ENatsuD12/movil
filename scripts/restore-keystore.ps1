[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Backup,
    [string]$Destination = 'D:\PosLyEnd\movil\android'
)

$ErrorActionPreference = 'Stop'

function Fail([string]$message) {
    Write-Host "ERROR: $message" -ForegroundColor Red
    exit 1
}

if (-not (Test-Path $Backup)) {
    Fail "No existe el respaldo: $Backup"
}

$gpg = (Get-Command gpg -ErrorAction SilentlyContinue).Source
if (-not $gpg -and (Test-Path 'C:\Program Files\Git\usr\bin\gpg.exe')) {
    $gpg = 'C:\Program Files\Git\usr\bin\gpg.exe'
}
if (-not $gpg) {
    Fail 'GPG no esta disponible.'
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$tar = Join-Path $env:TEMP "posly-restore-$stamp.tar.gz"
$work = Join-Path $env:TEMP "posly-restore-$stamp"

Write-Host 'GPG pedira la contrasena del respaldo.' -ForegroundColor Yellow
& $gpg --decrypt --output $tar $Backup
if ($LASTEXITCODE -ne 0) {
    Fail 'No se pudo descifrar el respaldo.'
}

New-Item -ItemType Directory -Force -Path $work | Out-Null
tar -xzf $tar -C $work
if ($LASTEXITCODE -ne 0) {
    Fail 'No se pudo extraer el respaldo.'
}

$keyProps = Get-ChildItem $work -Recurse -Filter 'key.properties' | Select-Object -First 1
$keystore = Get-ChildItem $work -Recurse -Include '*.p12', '*.jks', '*.keystore' | Select-Object -First 1

if (-not $keyProps -or -not $keystore) {
    Fail 'El respaldo no contiene key.properties y la keystore.'
}

$keyPropsDest = Join-Path $Destination 'key.properties'
$keystoreDest = Join-Path $Destination 'keystore' $keystore.Name
New-Item -ItemType Directory -Force -Path (Split-Path $keystoreDest -Parent) | Out-Null

Copy-Item $keyProps.FullName $keyPropsDest -Force
Copy-Item $keystore.FullName $keystoreDest -Force

Remove-Item $tar -Force -ErrorAction SilentlyContinue
Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue

Write-Host ''
Write-Host 'Keystore restaurada:' -ForegroundColor Green
Write-Host "  $keystoreDest"
Write-Host "  $keyPropsDest"
Write-Host ''
Write-Host 'Revisa que storeFile en key.properties apunte a ../keystore/<archivo>.' -ForegroundColor Yellow
