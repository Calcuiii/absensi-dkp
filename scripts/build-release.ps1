param([int]$BuildNumber = 2)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\dev-env.ps1"
$dir = "$HOME\.android\si-melayur-release"
$secret = Get-Content -LiteralPath "$dir\password.dpapi" | ConvertTo-SecureString
Push-Location "$PSScriptRoot\..\mobile"
try {
    $config = Get-Content attendance-config.local.json -Raw | ConvertFrom-Json
    if ($config.ATTENDANCE_API_URL -ne 'https://ppid.dkp.jatimprov.go.id/si-melayur/api/mobile' -or
        $config.GOOGLE_WEB_CLIENT_ID -notlike '*.apps.googleusercontent.com') {
        throw 'Periksa alamat API produksi dan Web Client ID Google.'
    }
    $env:SI_MELAYUR_KEYSTORE = (Resolve-Path "$dir\si-melayur.jks").Path
    $env:SI_MELAYUR_SIGNING_PASSWORD = [Net.NetworkCredential]::new('', $secret).Password
    flutter build apk --release --build-number=$BuildNumber --dart-define-from-file=attendance-config.local.json
    if ($LASTEXITCODE) { throw 'Build APK gagal.' }
} finally {
    Remove-Item Env:SI_MELAYUR_SIGNING_PASSWORD, Env:SI_MELAYUR_KEYSTORE -ErrorAction SilentlyContinue
    Pop-Location
}
