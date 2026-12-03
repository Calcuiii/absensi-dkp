# SI-MELAYUR — Presensi Mobile DKP Jatim

Aplikasi Android memakai Flutter, Google Sign-In, dan Geolocator. Backend presensi berada di proyek Laravel KP-DKP dan menggunakan database MySQL pada hosting DKP. Peserta dan admin masuk dengan akun Google yang terdaftar di SI-MELAYUR.

## Menjalankan dari Android Studio

1. Buka folder mobile dan nyalakan emulator Android di Device Manager.
2. Jalankan API Laravel KP-DKP pada branch feat/presensi-mobile-laravel. Panduan backend ada di docs/mobile-attendance-laravel.md pada proyek KP-DKP.
3. Salin attendance-config.example.json menjadi attendance-config.local.json di folder mobile. Isi GOOGLE_WEB_CLIENT_ID sesuai konfigurasi Google OAuth backend. Untuk emulator, alamat Laravel lokal menggunakan http://10.0.2.2:8000/api/mobile.
4. Dari terminal PowerShell Android Studio di folder mobile, jalankan perintah berikut.

```powershell
. ..\scripts\dev-env.ps1
flutter pub get
flutter run --dart-define-from-file=attendance-config.local.json
```

Flutter meminta token Google dan mengirimkannya ke Laravel untuk memeriksa akun. Alur presensi menggunakan hasil validasi dan riwayat dari server.

## Pengujian

```powershell
flutter analyze
flutter test
```

APK untuk hosting harus dibangun dengan alamat API HTTPS pada konfigurasi build. Atur application ID dan penandatangan APK sesuai klien OAuth Android yang terdaftar. Lihat [persiapan lokal](SETUP-LOKAL.md).

Direktori functions dan panduan Firebase di docs merujuk pada implementasi backend sebelumnya.
