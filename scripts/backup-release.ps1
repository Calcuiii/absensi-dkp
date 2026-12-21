$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\dev-env.ps1"
$source = "$HOME\.android\si-melayur-release"
$dir = "$HOME\SI-MELAYUR-Privat"
$target = "$dir\SI-MELAYUR-Android-Release.p12"
if (Test-Path -LiteralPath $target) { throw 'Cadangan sudah ada. Tidak ditimpa.' }
if (!(Test-Path -LiteralPath $dir)) {
    New-Item -ItemType Directory -Path $dir | Out-Null
    $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    icacls $dir /inheritance:r /grant:r "*${sid}:(OI)(CI)F" | Out-Null
    if ($LASTEXITCODE) { throw 'Gagal membatasi akses folder.' }
}
$secret = Get-Content -LiteralPath "$source\password.dpapi" | ConvertTo-SecureString
Add-Type -AssemblyName System.Windows.Forms
$form = New-Object Windows.Forms.Form
$form.Text = 'SI-MELAYUR | Cadangan kunci rilis'
$form.TopMost = $true
$form.StartPosition = 'CenterScreen'
$form.ClientSize = '500,240'
$label = New-Object Windows.Forms.Label
$label.SetBounds(15,12,470,62)
$label.Text = "Buat sandi baru untuk cadangan. Simpan di pengelola sandi terpisah.`nMinimal 16 karakter (huruf, angka, atau simbol ASCII).`nKetik sandi yang sama di kedua kolom. Jangan kirim ke chat."
$form.Controls.Add($label)
$boxes = foreach ($y in 80,120) {
    $box = New-Object Windows.Forms.TextBox
    $box.SetBounds(15,$y,465,28)
    $box.UseSystemPasswordChar = $true
    $form.Controls.Add($box)
    $box
}
$button = New-Object Windows.Forms.Button
$button.SetBounds(15,170,200,42)
$button.Text = 'Buat cadangan'
$button.Add_Click({
    if ($boxes[0].Text -cne $boxes[1].Text -or $boxes[0].Text -notmatch '^[!-~]{16,128}$') {
        $label.Text = 'Sandi harus sama dan berisi 16-128 karakter ASCII tanpa spasi. Coba kembali.'
    } else { $form.DialogResult = 'OK' }
})
$form.Controls.Add($button)
$form.AcceptButton = $button
try {
    if ($form.ShowDialog() -ne 'OK') { throw 'Dibatalkan.' }
    $env:SM_BACKUP_PASS = $boxes[0].Text
    $env:SM_ORIGINAL_PASS = [Net.NetworkCredential]::new('', $secret).Password
    keytool -importkeystore -srckeystore "$source\si-melayur.jks" -srcstoretype JKS -srcstorepass:env SM_ORIGINAL_PASS -srckeypass:env SM_ORIGINAL_PASS -srcalias simelayur -destkeystore $target -deststoretype PKCS12 -deststorepass:env SM_BACKUP_PASS -destkeypass:env SM_BACKUP_PASS -noprompt
    if ($LASTEXITCODE) { throw 'Gagal membuat cadangan.' }
    $info = keytool -list -v -keystore $target -alias simelayur -storepass:env SM_BACKUP_PASS
    if ($LASTEXITCODE -or !($info -match '8B:C2:84:91:DF:C6:A4:45:77:1D:AD:88:15:76:29:70:09:8F:7D:9D:2A:74:C4:E2:C1:67:6A:D4:5C:93:16:6C')) { throw 'Sertifikat tidak cocok.' }
    keytool -certreq -alias simelayur -keystore $target -storepass:env SM_BACKUP_PASS | Out-Null
    if ($LASTEXITCODE) { throw 'Kunci tidak dapat digunakan.' }
    Write-Host "Cadangan terverifikasi di $target"
} finally {
    Remove-Item Env:SM_ORIGINAL_PASS, Env:SM_BACKUP_PASS -ErrorAction SilentlyContinue
    $form.Dispose()
}
