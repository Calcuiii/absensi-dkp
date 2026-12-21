# Rilis Android SI-MELAYUR

[Beranda](../README.md) · [Serah terima](SERAH-TERIMA.md) · [Persiapan laptop](../SETUP-LOKAL.md)

## APK yang dikirim ke DKP

| Informasi | Nilai |
| --- | --- |
| Versi | 1.0.0, build 2 |
| Paket | `com.example.si_melayur` |
| Kode Flutter dan penandatanganan | [0e419dc](https://github.com/Calcuiii/absensi-dkp/commit/0e419dc) |
| Acuan API Laravel untuk jadwal dan Excel | [b621afe](https://github.com/Calcuiii/KP-DKP/commit/b621afe) |
| Ukuran | 62.550.028 byte |
| SHA-256 file APK | `62BF588033F71A440BB94127681997BE3FFE47C95FFDF2433328A2AF8537C062` |
| SHA-256 sertifikat | `8B:C2:84:91:DF:C6:A4:45:77:1D:AD:88:15:76:29:70:09:8F:7D:9D:2A:74:C4:E2:C1:67:6A:D4:5C:93:16:6C` |

Untuk memeriksa file yang diterima, jalankan `Get-FileHash -Algorithm SHA256 -LiteralPath 'lokasi-file.apk'` di PowerShell. Cocokkan hasilnya dengan SHA-256 **file APK**. Nilai ini khusus untuk salinan build 2 yang dikirim. Pada pembaruan berikutnya, periksa juga sertifikat dengan `apksigner verify --print-certs`. Sidik jari sertifikat harus tetap sama.

Build 2 dipasang di Samsung Galaxy A51 setelah versi debug dicopot. Penguji mengonfirmasi login Google berhasil sampai beranda. Analisis Flutter bersih, 125 tes lulus dan 37 dilewati. Hasil ini belum mencakup semua perangkat atau seluruh alur produksi. Ikuti [daftar uji penerimaan](SERAH-TERIMA.md#daftar-uji-penerimaan) untuk pengujian lanjutan.

## Petunjuk untuk penerima

1. Periksa asal dan identitas APK. Jika versi uji dengan tanda tangan debug masih terpasang, simpan pekerjaan lokal terlebih dahulu, lalu copot versi tersebut. Sesi dan pengaturan lokal akan hilang. Riwayat presensi ada di server.
2. Pasang APK rilis. Peserta masuk dengan akun Google yang terdaftar di SI-MELAYUR selama periode aktif. Admin memilih **Akses Administrator**.
3. Aktifkan lokasi akurat saat menggunakan aplikasi. Izinkan notifikasi jika ingin menerima pengingat. Untuk kendala, catat versi, waktu WIB, model HP, dan pesan galat. Tutupi data peserta pada tangkapan layar.
4. Untuk pembaruan dengan sertifikat yang sama dan nomor build lebih tinggi, pasang langsung di atas versi rilis. Jika Android menolak, periksa identitas paket dan tanda tangan sebelum mencopot aplikasi.

## Cadangan untuk pengelola kunci

Hanya petugas yang ditunjuk DKP yang perlu memegang kunci rilis. Tim magang dapat memakai sertifikat debug untuk pengembangan. Jangan mencampur APK distribusi, cadangan kunci, dan sandi dalam satu pengiriman.

1. Pada komputer penandatangan, jalankan `.\scripts\backup-release.ps1` dari akar repo. Pilih sandi unik 16–128 karakter ASCII tanpa spasi. Simpan di pengelola sandi terpisah. Skrip menolak menimpa cadangan.
2. Setelah pemeriksaan berhasil, pindahkan salinan berkas `$HOME\SI-MELAYUR-Privat\SI-MELAYUR-Android-Release.p12` ke media privat di luar laptop yang dikelola DKP. Bandingkan hash salinan dengan sumber. Pertahankan sumber sampai pemulihan diuji.
3. Catat penanggung jawab, tanggal serah terima, dan hasil uji pemulihan di inventaris internal DKP. Jangan mencatat kata sandi di sana.

## Pemulihan pada komputer Windows baru

Siapkan Java 17 dan Flutter sesuai panduan lokal. Jalankan perintah berikut dari akar repo memakai akun penandatangan yang berwenang. Gunakan folder baru. Masukkan sandi cadangan saat diminta untuk sumber. Untuk tujuan, buat sandi kuat dan simpan di pengelola sandi. Gunakan sandi tujuan yang sama untuk kunci dan penyimpanan JKS.

```powershell
. .\scripts\dev-env.ps1
$dir = "$HOME\.android\si-melayur-release"
if (Test-Path -LiteralPath $dir) { throw 'Periksa kunci yang sudah ada dahulu.' }
New-Item -ItemType Directory -Path $dir -ErrorAction Stop | Out-Null
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
icacls $dir /inheritance:r /grant:r "*${sid}:(OI)(CI)F"
if ($LASTEXITCODE) { throw 'Gagal membatasi akses.' }
$src = Read-Host 'Lokasi lengkap berkas .p12'
keytool -importkeystore -srckeystore "$src" -srcstoretype PKCS12 -srcalias simelayur -destkeystore "$dir\si-melayur.jks" -deststoretype JKS
if ($LASTEXITCODE) { throw 'Impor gagal.' }
keytool -keypasswd -alias simelayur -keystore "$dir\si-melayur.jks"
if ($LASTEXITCODE) { throw 'Periksa sandi kunci.' }
keytool -list -v -alias simelayur -keystore "$dir\si-melayur.jks"
```

Saat menjalankan `-keypasswd`, sandi lama kunci hasil impor biasanya mengikuti sandi sumber. Gunakan sandi tujuan sebagai sandi baru kunci. Cocokkan SHA-256 sertifikat dengan tabel di atas sebelum melanjutkan.

```powershell
Read-Host 'Sandi tujuan JKS' -AsSecureString | ConvertFrom-SecureString | Set-Content "$dir\password.dpapi"
```

Ikuti [langkah build](SERAH-TERIMA.md#menyiapkan-apk), naikkan nomor build, lalu verifikasi tanda tangan dan uji pembaruan serta login Google di HP uji. Berkas DPAPI hanya berlaku pada profil Windows yang membuatnya. Jangan membuat kunci pengganti jika pemulihan gagal.
