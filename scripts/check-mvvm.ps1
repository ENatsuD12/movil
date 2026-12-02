[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

$views = Get-ChildItem lib\features -Recurse -File -Include *_screen.dart, *_tab.dart, *_dialog.dart
$forbidden = @(
    'Repository\(',
    '\.getJson\(',
    '\.postJson\(',
    '\.putJson\(',
    '\.patchJson\(',
    '\.deleteJson\(',
    'uploadFile\('
)

$violations = @()
foreach ($view in $views) {
    $content = Get-Content $view.FullName -Raw
    foreach ($pattern in $forbidden) {
        if ($content -match $pattern) {
            $violations += [pscustomobject]@{
                File = $view.FullName.Replace("$root\", '')
                Pattern = $pattern
            }
        }
    }
}

$viewModels = Get-ChildItem lib\features -Recurse -File -Filter '*_view_model.dart' |
    Where-Object { $_.FullName -match '\\viewmodels\\' }
$vmTests = Get-ChildItem test -File -Filter '*_view_model_test.dart' -ErrorAction SilentlyContinue

Write-Host "ViewModels encontrados: $($viewModels.Count)"
$viewModels | ForEach-Object { "  - $($_.FullName.Replace("$root\", ''))" }
Write-Host ""
Write-Host "Pruebas de ViewModel: $($vmTests.Count)"
$vmTests | ForEach-Object { "  - $($_.Name)" }
Write-Host ""

if ($violations.Count -eq 0) {
    Write-Host "OK: las Views no llaman repositorios ni la API." -ForegroundColor Green
    exit 0
}

Write-Host "VIOLACIONES MVVM:" -ForegroundColor Red
foreach ($v in $violations) {
    Write-Host "  $($v.File) -> $($v.Pattern)" -ForegroundColor Yellow
}
exit 1
