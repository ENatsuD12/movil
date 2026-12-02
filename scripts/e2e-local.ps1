#Requires -Version 5.1
<#
.SYNOPSIS
    Ejecuta la prueba E2E real del cliente Flutter contra la API Laravel local.

.DESCRIPTION
    - Comprueba que /up responda en la URL indicada.
    - Si no responde, inicia "php artisan serve" como proceso hijo en la carpeta
      de la API y espera a que /up esté disponible.
    - Ejecuta "flutter test test/e2e/api_e2e_test.dart" con POSLY_E2E=1 y
      API_BASE_URL apuntando a la API local.
    - Detiene el servidor y restaura las variables de entorno al terminar,
      incluso si la prueba falla.

.EXAMPLE
    pwsh -File scripts/e2e-local.ps1
    pwsh -File scripts/e2e-local.ps1 -BaseUrl http://127.0.0.1:8000
#>
[CmdletBinding()]
param(
    [string]$BaseUrl = 'http://127.0.0.1:8000',
    [string]$ApiPath = '',
    [string]$MobilePath = '',
    [int]$StartupTimeoutSeconds = 60
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($MobilePath)) {
    $MobilePath = Split-Path -Parent $PSScriptRoot
}
if ([string]::IsNullOrWhiteSpace($ApiPath)) {
    $ApiPath = Join-Path (Split-Path -Parent $MobilePath) 'Posly'
}

$BaseUrl = $BaseUrl.TrimEnd('/')

$startedServer = $null
$stdoutLog = Join-Path $env:TEMP "posly-e2e-server-$PID.out.log"
$stderrLog = Join-Path $env:TEMP "posly-e2e-server-$PID.err.log"
$previousPoslyE2E = $env:POSLY_E2E
$previousApiBaseUrl = $env:API_BASE_URL
$failure = $null

function Test-Up {
    param([string]$Url)

    try {
        $response = Invoke-WebRequest -Uri "$Url/up" -UseBasicParsing -TimeoutSec 3
        return ($response.StatusCode -ge 200 -and $response.StatusCode -lt 300)
    } catch {
        return $false
    }
}

function Wait-Up {
    param([string]$Url, [int]$TimeoutSeconds)

    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        if (Test-Up -Url $Url) { return $true }
        Start-Sleep -Milliseconds 750
    }
    return $false
}

function Write-LogTail {
    param([string]$Path, [string]$Label)

    if (Test-Path $Path) {
        $tail = Get-Content -Path $Path -Tail 40 -ErrorAction SilentlyContinue
        if ($tail) {
            Write-Host "--- $Label ---"
            $tail | ForEach-Object { Write-Host $_ }
            Write-Host '--- fin ---'
        }
    }
}

try {
    if (-not (Test-Path (Join-Path $ApiPath 'artisan'))) {
        throw "No se encontró la API Laravel en '$ApiPath' (falta artisan)."
    }
    if (-not (Test-Path (Join-Path $MobilePath 'pubspec.yaml'))) {
        throw "No se encontró el proyecto Flutter en '$MobilePath' (falta pubspec.yaml)."
    }

    $flutter = Get-Command flutter -ErrorAction SilentlyContinue
    if (-not $flutter) {
        throw 'No se encontró "flutter" en el PATH.'
    }

    if (Test-Up -Url $BaseUrl) {
        Write-Host "[E2E] La API ya responde en $BaseUrl/up; se reutiliza."
    } else {
        $php = Get-Command php -ErrorAction SilentlyContinue
        if (-not $php) {
            throw 'La API no responde y no se encontró "php" en el PATH.'
        }

        $baseUri = [System.Uri]$BaseUrl
        $serverHost = $baseUri.Host
        $serverPort = if ($baseUri.IsDefaultPort) {
            if ($baseUri.Scheme -eq 'https') { 443 } else { 80 }
        } else {
            $baseUri.Port
        }
        $isLoopback = $serverHost -in @('127.0.0.1', 'localhost', '::1', '[::1]')
        if (-not $isLoopback) {
            throw "La API remota ('$BaseUrl') no responde; este script solo puede iniciar una API local."
        }

        Write-Host "[E2E] Iniciando API: php artisan serve --host=$serverHost --port=$serverPort --no-reload"
        $serverArgs = @(
            'artisan', 'serve',
            "--host=$serverHost",
            "--port=$serverPort",
            '--no-reload'
        )
        $startedServer = Start-Process `
            -FilePath $php.Source `
            -ArgumentList $serverArgs `
            -WorkingDirectory $ApiPath `
            -WindowStyle Hidden `
            -PassThru `
            -RedirectStandardOutput $stdoutLog `
            -RedirectStandardError $stderrLog

        Write-Host "[E2E] Servidor PID $($startedServer.Id). Esperando /up..."
        if (-not (Wait-Up -Url $BaseUrl -TimeoutSeconds $StartupTimeoutSeconds)) {
            Write-LogTail -Path $stdoutLog -Label 'stdout del servidor'
            Write-LogTail -Path $stderrLog -Label 'stderr del servidor'
            throw "La API no respondió en $BaseUrl/up tras $StartupTimeoutSeconds segundos. Revisa la base de datos/Supabase y el log mostrado arriba."
        }
        Write-Host "[E2E] API disponible."
    }

    $env:POSLY_E2E = '1'
    $env:API_BASE_URL = $BaseUrl

    Write-Host "[E2E] Ejecutando flutter test test/e2e/api_e2e_test.dart"
    Push-Location $MobilePath
    try {
        & $flutter.Source test test/e2e/api_e2e_test.dart
        $testExitCode = $LASTEXITCODE
    } finally {
        Pop-Location
    }

    if ($testExitCode -ne 0) {
        throw "flutter test falló con código de salida $testExitCode."
    }

    Write-Host '[E2E] Prueba completada correctamente.'
} catch {
    $failure = $_
} finally {
    if ($null -eq $previousPoslyE2E) {
        Remove-Item Env:POSLY_E2E -ErrorAction SilentlyContinue
    } else {
        $env:POSLY_E2E = $previousPoslyE2E
    }

    if ($null -eq $previousApiBaseUrl) {
        Remove-Item Env:API_BASE_URL -ErrorAction SilentlyContinue
    } else {
        $env:API_BASE_URL = $previousApiBaseUrl
    }

    if ($null -ne $startedServer) {
        try {
            if (-not $startedServer.HasExited) {
                Write-Host "[E2E] Deteniendo servidor PID $($startedServer.Id)..."
                & taskkill.exe /PID $startedServer.Id /T /F 2>$null | Out-Null
            }
        } catch {
            Write-Warning "No se pudo detener el servidor PID $($startedServer.Id): $($_.Exception.Message)"
        }
    }

    Remove-Item -Path $stdoutLog, $stderrLog -Force -ErrorAction SilentlyContinue
}

if ($null -ne $failure) {
    Write-Host "[E2E] ERROR: $($failure.Exception.Message)"
    exit 1
}

exit 0
