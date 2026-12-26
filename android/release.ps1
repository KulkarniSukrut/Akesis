# Run on the owner's Windows account, with the Android SDK and Flutter installed.
$ErrorActionPreference = 'Stop'
$dir = Join-Path $env:LOCALAPPDATA 'Akesis/Signing'
$keystore = Join-Path $dir 'akesis-release.p12'
$protected = Join-Path $dir 'password.dpapi'
if (!(Test-Path -LiteralPath $keystore) -or !(Test-Path -LiteralPath $protected)) {
    throw 'Existing release key required. Do not create a replacement for an update.'
}
if ($env:AKESIS_KEYSTORE -or $env:AKESIS_SIGN_PASS) {
    throw 'Start with a fresh shell without signing overrides.'
}
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
    $pass = Get-Content -LiteralPath $protected -Raw | ConvertTo-SecureString
    $env:AKESIS_KEYSTORE = $keystore
    $env:AKESIS_SIGN_PASS = [System.Net.NetworkCredential]::new('', $pass).Password
    flutter.bat build apk --release
    if ($LASTEXITCODE -ne 0) { throw 'APK build failed.' }
} finally {
    $env:AKESIS_SIGN_PASS = $null
    $env:AKESIS_KEYSTORE = $null
    if ($pass) { $pass.Dispose() }
    Pop-Location
}
