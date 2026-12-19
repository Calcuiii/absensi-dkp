# Menjalankan SI-MELAYUR di komputer baru

[Beranda](README.md) · [Peta kode](mobile/README.md) · [Panduan API](docs/INTEGRASI-SI-MELAYUR.md)

Gunakan langkah 1 untuk memeriksa kode tanpa login. Untuk melihat data di aplikasi, lanjutkan sampai langkah 4. Contoh perintah menggunakan PowerShell.

## 1. Siapkan Flutter dan Android

- Gunakan Flutter yang memenuhi [versi terkunci](mobile/pubspec.lock). Lingkungan acuan memakai Flutter 3.47.7 dan Dart 3.13.5.
- Siapkan Android Studio, Android SDK Platform 37 atau versi lebih tinggi yang diminta Flutter, Platform Tools (ADB), dan JDK 17. Pasang plugin Flutter dan Dart bila menjalankan dari IDE.
- Sediakan emulator dengan Google Play atau HP Android yang terhubung melalui USB atau Wireless debugging.

```powershell
git clone https://github.com/Calcuiii/absensi-dkp.git
Set-Location absensi-dkp
git branch --show-current
flutter doctor -v
Set-Location mobile
flutter pub get
flutter analyze
flutter test
```

Jika sudah memiliki salinan repo, mulai dari folder `absensi-dkp` dan lewati perintah clone. [dev-env.ps1](scripts/dev-env.ps1) memuat jalur khusus komputer lama di `C:\dev\si-melayur`. Lewati skrip tersebut jika `flutter`, `java` dan `adb` sudah tersedia di PATH.

## 2. Siapkan API untuk pengujian

Jika tim menyediakan API uji HTTPS dan akun uji, minta alamat dasar yang berakhir dengan `/api/mobile` dan lanjutkan ke langkah 3.

Untuk menjalankan Laravel sendiri, buka terminal kedua di repo [KP-DKP](https://github.com/Calcuiii/KP-DKP). Siapkan PHP 8.3, Composer, dan database lokal kosong yang terpisah dari database DKP. Gunakan ekstensi ZIP untuk versi dengan ekspor Excel.

```powershell
composer install
if (-not (Test-Path .env)) {
    Copy-Item .env.example .env
    php artisan key:generate
}
```

Periksa `DB_*` dan `APP_URL` di `.env` lokal sebelum migrasi. Gunakan URL yang bisa dijangkau perangkat untuk tautan unduhan. Isi `ATTENDANCE_GOOGLE_WEB_CLIENT_ID` dan batas akurasi `ATTENDANCE_OFFICE_MAX_ACCURACY_METERS`. Untuk pengujian area pertama, gunakan titik uji yang disetujui melalui akun admin atau [konfigurasi awal server](docs/ARSITEKTUR.md).

```powershell
php artisan migrate
php artisan route:list --path=api/mobile
php artisan serve --host=127.0.0.1 --port=8000
```

Biarkan terminal Laravel berjalan. Siapkan akun peserta yang diterima dan masih dalam periode magang, serta akun admin aktif. Migrasi saja tidak membuat kedua akun tersebut.

## 3. Hubungkan Google dan API

Kembali ke terminal di `absensi-dkp/mobile`. Salin contoh hanya bila berkas lokal belum ada.

```powershell
if (-not (Test-Path attendance-config.local.json)) {
    Copy-Item attendance-config.example.json attendance-config.local.json
}
```

Isi [kedua kunci](mobile/attendance-config.example.json) di `attendance-config.local.json`.

| Kunci | Nilai yang digunakan |
| --- | --- |
| `ATTENDANCE_API_URL` | Alamat dasar di tabel berikut, tanpa parameter atau kredensial |
| `GOOGLE_WEB_CLIENT_ID` | Client ID OAuth **Web** yang sama dengan `ATTENDANCE_GOOGLE_WEB_CLIENT_ID` pada Laravel. Jangan isi dengan client secret. |

| Perangkat dan server | URL dasar | Langkah tambahan |
| --- | --- | --- |
| Emulator Android Studio dan Laravel lokal | `http://10.0.2.2:8000/api/mobile` | Jalankan dalam mode debug |
| HP Android dan Laravel lokal | `http://127.0.0.1:8000/api/mobile` | Jalankan `adb reverse tcp:8000 tcp:8000` pada perangkat yang terhubung |
| HP atau emulator dan server uji | `https://host-uji.example/api/mobile` | Ganti dengan URL HTTPS yang diberikan pengelola, termasuk subfolder jika ada |

HTTP lokal hanya diizinkan saat debug untuk host tertentu. Alamat IP Wi-Fi laptop dengan HTTP biasa akan ditolak. Untuk beberapa perangkat, gunakan `adb -s SERIAL reverse tcp:8000 tcp:8000` dengan serial dari `adb devices -l`.

Login Google juga memerlukan klien OAuth **Android** dengan pasangan application ID (`com.example.si_melayur`) dan SHA-1 sertifikat yang menandatangani APK. Setelah build Android pertama, lihat sidik jari dari `mobile/android` dengan `.\gradlew.bat signingReport`. Koordinasikan pendaftaran sertifikat dengan pengelola OAuth. Jangan salin keystore milik pengembang lain.

## 4. Jalankan dan periksa

```powershell
flutter devices
flutter run --dart-define-from-file=attendance-config.local.json
```

Jika ada beberapa target, pakai `flutter run -d "ID_PERANGKAT" --dart-define-from-file=attendance-config.local.json`. Ganti `ID_PERANGKAT` dengan ID Android dari daftar. Setelah mengganti konfigurasi, hentikan aplikasi dan jalankan ulang perintah tersebut. Hot reload tidak memuat ulang nilai build.

Pastikan peserta dapat membuka profilnya dan admin dapat melihat tanggal yang sama. Gunakan [daftar uji](docs/SERAH-TERIMA.md) sebelum membuat APK. Jika login gagal, lihat [penelusuran masalah](docs/INTEGRASI-SI-MELAYUR.md).
