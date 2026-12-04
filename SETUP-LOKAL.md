# Persiapan lokal aplikasi presensi

Android Studio memakai Flutter dan Android SDK di C:\dev\si-melayur pada mesin pengembangan ini. Jalankan skrip pengaturan lingkungan dari folder absensi-dkp untuk mengaktifkan alat pengembangan pada terminal saat ini.

```powershell
. .\scripts\dev-env.ps1
flutter devices
```

## Login Google dan Laravel lokal

- Siapkan klien OAuth Android untuk application ID dan SHA-1 sertifikat yang menandatangani APK. Fingerprint debug bisa dilihat dengan .\gradlew.bat signingReport dari mobile\android. Sertifikat distribusi didaftarkan sesuai APK yang dipakai.
- Gunakan Google OAuth Web client ID yang sama di GOOGLE_WEB_CLIENT_ID pada Flutter dan ATTENDANCE_GOOGLE_WEB_CLIENT_ID pada Laravel. Peserta menggunakan akun Gmail atau Google Workspace yang terdaftar di SI-MELAYUR.
- Jalankan Laravel dari proyek KP-DKP, dengan database lokal terpisah. Terapkan migrasi dan siapkan peserta uji yang telah diterima, aktif, serta berada dalam periode resmi.
- Salin mobile/attendance-config.example.json ke mobile/attendance-config.local.json. Untuk emulator, ATTENDANCE_API_URL menggunakan http://10.0.2.2:8000/api/mobile. Untuk HP yang terhubung USB, gunakan adb reverse tcp:8000 tcp:8000 dan alamat http://127.0.0.1:8000/api/mobile.

```powershell
cd mobile
flutter pub get
flutter run --dart-define-from-file=attendance-config.local.json
```

## APK

Lakukan build dengan konfigurasi API HTTPS yang sudah terpasang di cPanel dan OAuth yang cocok dengan APK.

```powershell
flutter build apk --dart-define-from-file=attendance-config.local.json
```

APK hasil build ada di mobile/build/app/outputs/flutter-apk.
