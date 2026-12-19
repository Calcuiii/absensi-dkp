# Aplikasi Android SI-MELAYUR

Buka direktori ini sebagai proyek Flutter di Android Studio. File `pubspec.yaml` berada di sini. Jika baru bergabung, ikuti [persiapan lokal](../SETUP-LOKAL.md) untuk membuat konfigurasi dan menyiapkan API.

Dari terminal yang sudah berada di `mobile/`, jalankan perintah berikut setelah konfigurasi siap.

```powershell
flutter devices
flutter run --dart-define-from-file=attendance-config.local.json
```

## Peta kode

| Saat ingin mengubah | Mulai dari | Tes terkait |
| --- | --- | --- |
| Inisialisasi dan pemeriksaan konfigurasi | [app.dart](lib/app.dart) dan [main.dart](lib/main.dart) | [Konfigurasi API](test/local_backend_test.dart) |
| Login peserta, akses admin, dan sesi | [ConnectedHome](lib/screens/common/connected_home.dart) dan [LaravelGateway](lib/services/laravel_gateway.dart) | [Google](test/laravel_login_test.dart) dan [kata sandi](test/admin_password_login_test.dart) |
| Beranda dan tombol presensi | [Beranda peserta](lib/screens/participant/connected_dashboard.dart) | [Beranda](test/connected_dashboard_test.dart) |
| GPS, lokasi simulasi, dan radius | [Pembacaan lokasi](lib/services/device_location.dart) dan [perhitungan jarak](lib/services/geofence.dart) | [Batas area](test/geofence_test.dart) |
| Peta kantor dan posisi peserta | [Peta](lib/widgets/attendance_map_view.dart) | [Tampilan peta](test/attendance_map_test.dart) |
| Titik kantor dan pencarian alamat | [Pengaturan area](lib/screens/admin/office_area_screen.dart) dan [pencarian](lib/services/office_address_search.dart) | [Area kantor](test/office_area_test.dart) |
| Izin dan sakit | [Formulir peserta](lib/screens/participant/leave_form_screen.dart) dan [pemeriksaan admin](lib/screens/admin/leave_admin.dart) | [Izin dan sakit](test/leave_test.dart) |
| Monitoring dan unduhan rekap | [Data Presensi](lib/screens/admin/attendance_data_screen.dart) | [Monitoring](test/admin_monitoring_test.dart) |
| Jam presensi dan pergantian jadwal | [Pengaturan admin](lib/screens/admin/attendance_schedule_screen.dart) dan [aturan waktu WIB](lib/services/attendance_schedule.dart) | [Jadwal admin](test/admin_schedule_test.dart) dan [beranda](test/connected_dashboard_test.dart) |
| Jadwal notifikasi lokal | [Aturan pengingat](lib/services/attendance_reminders.dart) dan [penjadwalan Android](lib/services/reminder_notifications.dart) | [Pengingat](test/attendance_reminders_test.dart) |
| Tugas harian | [Penyimpanan lokal](lib/services/daily_tasks.dart) | [Tugas](test/today_tasks_test.dart) |

Ikuti alur dari `ConnectedHome` untuk melihat layar yang benar-benar digunakan saat login. Periksa juga [tema](lib/theme/app_theme.dart), [komponen bersama](lib/widgets/) dan [panduan desain](../DESIGN.md) sebelum menambah komponen baru.

## Menjalankan tes tertentu

```powershell
flutter test test/geofence_test.dart
flutter test test/admin_monitoring_test.dart
flutter test test/attendance_reminders_test.dart
```

Tes widget dan layanan dapat berjalan tanpa akun DKP. [Tes integrasi izin](test/local_leave_e2e_test.dart) memerlukan konfigurasi lokal tersendiri. Periksa hasil tes yang dilewati sebelum menyatakan alur antarperangkat berhasil.
