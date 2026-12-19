# API presensi SI-MELAYUR

[Beranda](../README.md) · [Persiapan lokal](../SETUP-LOKAL.md) · [Aturan presensi](ARSITEKTUR.md)

Bandingkan [LaravelGateway di Flutter](../mobile/lib/services/laravel_gateway.dart) dengan [rute di KP-DKP](https://github.com/Calcuiii/KP-DKP/blob/main/routes/api.php) ketika mengubah API. Untuk memeriksa versi yang sedang berjalan, gunakan `php artisan route:list --path=api/mobile` di salinan Laravel yang sesuai.

Semua jalur di bawah relatif terhadap `ATTENDANCE_API_URL`, misalnya `http://10.0.2.2:8000/api/mobile` di emulator. Gunakan HTTPS untuk APK rilis. Tanggal memakai `YYYY-MM-DD` menurut WIB.

## Login dan sesi

| Metode dan jalur | Isi permintaan | Hasil |
| --- | --- | --- |
| `POST /login/google` | `idToken` dari Google Sign-In | Sesi peserta atau admin sesuai akun |
| `POST /login/admin` | `email`, `password`, `device_name` | Sesi admin aktif |
| `POST /logout` | Token sesi pada header | Sesi tersebut dibatalkan |

Respons login harus berisi `token` dan `access.role` dengan nilai `participant` atau `admin`. Setelah login, aplikasi mengirim `Authorization: Bearer <token-sesi>`. Tautan unduh sementara dibuka di peramban dengan tanda tangan dari server. Jangan mencetak token, tautan lengkap, atau isi respons pribadi ke log.

## Peserta

| Metode dan jalur | Fungsi |
| --- | --- |
| `GET /attendance` | Memuat riwayat dan area aktif sebelum memeriksa lokasi |
| `POST /attendance` | Mencatat masuk atau pulang setelah validasi |
| `GET /leave` | Menampilkan izin dan sakit milik peserta |
| `POST /leave` | Mengirim formulir `multipart/form-data` berisi `type`, `startDate`, `endDate`, keterangan dan lampiran bila diperlukan |

Contoh struktur presensi dengan nilai fiktif. Sampel waktu sengaja usang agar contoh ini tidak menghasilkan presensi yang valid.

```json
{
  "stage": "checkIn",
  "latitude": 0.0,
  "longitude": 0.0,
  "accuracy": 5.0,
  "capturedAt": 0,
  "isMocked": false
}
```

`stage` bernilai `checkIn` atau `checkOut`. `capturedAt` adalah waktu pengambilan lokasi dalam milidetik Unix. `accuracy` dalam meter dan `isMocked` berupa boolean dari sampel Android. Aplikasi membaca `office.latitude`, `office.longitude`, `office.radiusMeters` dan `office.maxAccuracyMeters` dari server.

## Admin dan PJ

| Metode dan jalur | Fungsi |
| --- | --- |
| `GET /admin/attendance?date=YYYY-MM-DD` | Ringkasan dan daftar presensi |
| `GET /admin/attendance/{application}?date=YYYY-MM-DD` | Detail berdasarkan ID pengajuan peserta |
| `POST /admin/attendance/export?date=YYYY-MM-DD` | Mengembalikan `url` untuk diunduh melalui peramban |
| `GET /admin/leave?date=YYYY-MM-DD` | Izin dan sakit yang mencakup tanggal pilihan, termasuk tanggal mendatang |
| `POST /admin/leave/{leave}/seen` | Menandai catatan sudah dilihat |
| `GET /admin/leave/{leave}/attachment` | Membaca lampiran dengan sesi admin |
| `POST /admin/leave/{leave}/attachment-link` | Meminta tautan unduh lampiran |
| `GET` atau `PUT /admin/office` | Membaca atau mengganti area kantor pusat |
| `GET` atau `PUT /admin/schedule` | Membaca atau mengganti jadwal pada [rilis jam dan Excel](SERAH-TERIMA.md) |

Untuk jadwal, pertahankan `revision` yang dikirim server. Jam memakai format `HH:mm` dengan urutan `checkInOpens < checkInDeadline < checkOutOpens < checkOutCloses`. Jika terjadi konflik revisi, muat ulang dan periksa perubahan admin lain sebelum menyimpan kembali.

## Penelusuran masalah

| Gejala | Langkah pertama |
| --- | --- |
| Aplikasi meminta alamat API dan login Google | Pastikan kedua nilai konfigurasi terisi saat `flutter run` atau build. Jalankan ulang dengan `--dart-define-from-file`. |
| Google gagal hanya pada APK tertentu | Cocokkan ID aplikasi dan SHA-1 sertifikat APK itu dengan klien Android, lalu bandingkan ID Web dengan Laravel. |
| Server tidak dapat dihubungi | Cek host emulator, pemetaan `adb reverse`, HTTPS, dan subfolder URL. Pastikan Laravel lokal berjalan. |
| `401` atau `403` | Periksa kredensial atau sesi untuk `401`. Untuk `403`, baca pesan server dan periksa peran, periode peserta, serta hasil validasi lokasi. |
| `404` pada satu fitur | Cocokkan rute dan versi backend. Jangan menonaktifkan pemeriksaan akses untuk melewati galat. |
| Area belum disiapkan | Cek area aktif dan batas akurasi di server. Jika sudah tersedia, muat ulang beranda. |
| Lokasi usang atau akurasi rendah | Gunakan waktu otomatis, periksa izin lokasi presisi, lalu ambil sampel baru di tempat terbuka. |
| `409 SCHEDULE_CHANGED` | Muat ulang pengaturan jam. |
| `429` | Tunggu sebelum mencoba kembali. Hindari pengulangan otomatis tanpa jeda. |
| Unduhan gagal | Minta tautan baru. Cocokkan skema dan host tautan dengan API, periksa peramban dan ekstensi ZIP untuk Excel. |
