<#
.SYNOPSIS
Genera el upload-keystore.jks y key.properties para firmar el .aab de Google Play,
y exporta el Base64 temporal para pegarlo en GitHub Actions Secrets.
#>
$ErrorActionPreference = 'Stop'

$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot '..')
$KeystorePath = Join-Path $RepoRoot 'android\app\upload-keystore.jks'
$KeyPropsPath = Join-Path $RepoRoot 'android\key.properties'
$Base64OutPath = Join-Path $RepoRoot 'android\keystore_base64.txt'

Write-Host '=== Generador de Keystore para Play Store ===' -ForegroundColor Cyan
$KeyAlias = Read-Host 'Alias de la clave (Enter para "upload")'
if ([string]::IsNullOrWhiteSpace($KeyAlias)) { $KeyAlias = 'upload' }

$OwnerName = Read-Host 'Tu nombre o estudio (ej. Joseph Pajuelo)'
if ([string]::IsNullOrWhiteSpace($OwnerName)) { $OwnerName = 'Joseph Pajuelo' }

$CountryCode = Read-Host 'Codigo de pais ISO de 2 letras (Enter para "PE")'
if ([string]::IsNullOrWhiteSpace($CountryCode)) { $CountryCode = 'PE' }

$StoreSec = Read-Host 'Contrasena del keystore (minimo 6 caracteres)' -AsSecureString
$KeySec = Read-Host 'Contrasena de la clave (Enter para usar la misma)' -AsSecureString

$Bstr1 = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($StoreSec)
$StorePass = [Runtime.InteropServices.Marshal]::PtrToStringAuto($Bstr1)
[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($Bstr1)

$Bstr2 = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($KeySec)
$KeyPass = [Runtime.InteropServices.Marshal]::PtrToStringAuto($Bstr2)
[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($Bstr2)
if ([string]::IsNullOrWhiteSpace($KeyPass)) { $KeyPass = $StorePass }

if ($StorePass.Length -lt 6) {
  throw 'La contrasena debe tener al menos 6 caracteres.'
}

if (Test-Path $KeystorePath) {
  throw "Ya existe un keystore en $KeystorePath. Respaldalo antes de sobrescribirlo."
}

$DName = "CN=$OwnerName, OU=Mobile, O=$OwnerName, L=Lima, S=Lima, C=$CountryCode"
& keytool -genkeypair -v `
  -keystore $KeystorePath `
  -alias $KeyAlias `
  -keyalg RSA `
  -keysize 2048 `
  -validity 10000 `
  -storepass $StorePass `
  -keypass $KeyPass `
  -dname $DName

if ($LASTEXITCODE -ne 0) {
  throw 'Error al ejecutar keytool.'
}

@"
storePassword=$StorePass
keyPassword=$KeyPass
keyAlias=$KeyAlias
storeFile=upload-keystore.jks
"@ | Set-Content -Path $KeyPropsPath -Encoding UTF8

$Bytes = [IO.File]::ReadAllBytes($KeystorePath)
$Base64 = [Convert]::ToBase64String($Bytes)
Set-Content -Path $Base64OutPath -Value $Base64 -Encoding ASCII

Write-Host ''
Write-Host 'Listo! Configura estos 4 Secrets en GitHub -> Settings -> Secrets and variables -> Actions:' -ForegroundColor Green
Write-Host "  1. ANDROID_KEYSTORE_BASE64   -> contenido de $Base64OutPath"
Write-Host "  2. ANDROID_KEYSTORE_PASSWORD -> tu storePassword"
Write-Host "  3. ANDROID_KEY_ALIAS         -> $KeyAlias"
Write-Host "  4. ANDROID_KEY_PASSWORD      -> tu keyPassword"
Write-Host ''
Write-Host 'IMPORTANTE:' -ForegroundColor Yellow
Write-Host " - Guarda una copia de seguridad segura de $KeystorePath fuera del repo (Google Play la exige para futuras actualizaciones)."
Write-Host " - Elimina $Base64OutPath una vez hayas pegado el secreto en GitHub."
