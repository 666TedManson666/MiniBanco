# Ejecuta la app Flutter contra la API local por HTTPS, sin desactivar la validacion de certificados.
#
# Busca el certificado de desarrollo de ASP.NET Core (dotnet dev-certs) en tu almacen de Windows,
# calcula su huella SHA-256 y se la pasa a la app con --dart-define. En modo debug la app acepta
# SOLO ese certificado concreto. Requisitos: la API corriendo (perfil https) y un emulador abierto.
#
# Uso:  .\scripts\ejecutar-app.ps1            (emulador por defecto)
#       .\scripts\ejecutar-app.ps1 -Dispositivo emulator-5554

param(
    [string]$Dispositivo = "",
    [string]$ApiBaseUrl = "https://10.0.2.2:7237"
)

$ErrorActionPreference = "Stop"

# OID que marca el certificado de desarrollo de ASP.NET Core.
$oidDevCert = "1.3.6.1.4.1.311.84.1.1"
$cert = Get-ChildItem Cert:\CurrentUser\My |
    Where-Object { $_.Subject -eq "CN=localhost" -and ($_.Extensions | Where-Object { $_.Oid.Value -eq $oidDevCert }) } |
    Sort-Object NotAfter -Descending |
    Select-Object -First 1

if (-not $cert) {
    throw "No hay certificado de desarrollo. Ejecuta: dotnet dev-certs https --trust"
}

$sha = [System.Security.Cryptography.SHA256]::Create()
$huella = -join ($sha.ComputeHash($cert.RawData) | ForEach-Object { $_.ToString("x2") })
$sha.Dispose()
Write-Host "Certificado de desarrollo: $($cert.Thumbprint) (vence $($cert.NotAfter.ToShortDateString()))"

$argumentos = @("run", "--dart-define=API_BASE_URL=$ApiBaseUrl", "--dart-define=DEV_CERT_SHA256=$huella")
if ($Dispositivo) { $argumentos += @("-d", $Dispositivo) }

Push-Location (Join-Path $PSScriptRoot "..\app")
try { & flutter @argumentos } finally { Pop-Location }
