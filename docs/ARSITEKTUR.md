# Arsitektur dan aturan presensi

[Beranda](../README.md) · [Kontrak API](INTEGRASI-SI-MELAYUR.md) · [Serah terima](SERAH-TERIMA.md)

## Dari pendaftaran sampai rekap

```mermaid
flowchart LR
    Web["Web SI-MELAYUR"] -->|Penerimaan dan periode| DB[("MySQL")]
    Peserta["Peserta di Android"] -->|Login Google| Google["Google"]
    Google -->|ID token| Peserta
    Peserta -->|Login, presensi, izin| API["API Laravel"]
    Admin["Admin di Android"] -->|Monitoring, pengaturan, rekap| API
    API <-->|Baca dan simpan| DB
```

Web dan aplikasi menggunakan data kepesertaan SI-MELAYUR yang sama. Aplikasi hanya mengakses data melalui API. Tim aplikasi mengelola Flutter di repo ini, sedangkan pengelola [KP-DKP](https://github.com/Calcuiii/KP-DKP) mengelola validasi akhir, migrasi database, dan pembuatan rekap.

### Akses pengguna

1. Peserta masuk dengan akun Google yang digunakan saat mendaftar. Laravel memverifikasi ID token dan mencocokkan email dengan pengajuan.
2. Pengajuan harus diterima, berada dalam periode aktif, dan belum tercatat selesai. Jika `attendance_active` bernilai `NULL`, akses mengikuti ketentuan tersebut. Nilai `false` memblokir akses.
3. Admin memakai **Akses Administrator** dengan Google atau email dan kata sandi akun admin aktif. Aplikasi memeriksa kesesuaian peran dengan pintu masuk. Server memeriksa izin akses setiap permintaan.
4. Laravel menerbitkan token sesi. [LaravelGateway](../mobile/lib/services/laravel_gateway.dart) menyimpannya di memori dan mengirimkannya bersama permintaan berikutnya.

### Saat peserta menggeser tombol

[ConnectedHome](../mobile/lib/screens/common/connected_home.dart) memuat ulang area, meminta sampel lokasi terbaru, dan memeriksanya dengan [geofence.dart](../mobile/lib/services/geofence.dart). Laravel mengulangi pemeriksaan sebelum mencatat masuk atau pulang. Status pada layar baru berubah menjadi berhasil setelah ada respons server.

| Pemeriksaan | Keputusan |
| --- | --- |
| Area | Harus ada koordinat pusat, radius, dan batas akurasi yang valid. |
| Waktu sampel | Tolak jika lokasi lebih tua dari 60 detik atau lebih dari 15 detik di masa depan. |
| Lokasi simulasi | Tolak jika Android menandai sampel dengan `isMocked`. |
| Akurasi | Tunggu jika angka akurasi dalam meter melebihi ambang server. |
| Jarak | Bandingkan jarak Haversine tanpa pembulatan dengan radius. Toleransi hitungnya 0,001 m. |
| Urutan | Presensi pulang membutuhkan catatan masuk. Pengiriman ulang tahap yang sama tidak membuat catatan kedua. |

**Contoh.** Dengan radius 2 m dan ambang akurasi 10 m, sampel berjarak 2,4 m tetap berada di luar area. Sampel berjarak 1 m dengan akurasi 15 m perlu diambil ulang. Angka 10 m membatasi ketidakpastian pembacaan, bukan memperluas radius.

Sampel yang lolos tidak membuktikan posisi fisik hingga ketelitian 2 m. Penanda `isMocked` juga hanya menyatakan apa yang dilaporkan perangkat. Catat hasil uji lapangan dan kemungkinan salah tolak ketika menetapkan radius bersama DKP.

### Satu kantor pusat

Admin membuka **Profil → Pengaturan Area Presensi**, mencari alamat, memeriksa posisi pin, dan menetapkan radius. [Pencarian alamat Android](../mobile/android/app/src/main/kotlin/com/example/si_melayur/MainActivity.kt) memberikan kandidat lokasi. Periksa posisi pin terhadap tempat peserta benar-benar melakukan presensi sebelum menyimpan.

Laravel mengutamakan pengaturan area yang diaktifkan admin di database. Sebelum ada pengaturan tersebut, server dapat menggunakan `ATTENDANCE_OFFICE_ACTIVE`, `ATTENDANCE_OFFICE_LATITUDE`, `ATTENDANCE_OFFICE_LONGITUDE` dan `ATTENDANCE_OFFICE_RADIUS_METERS` dari lingkungan server. Batas akurasi tetap berasal dari `ATTENDANCE_OFFICE_MAX_ACCURACY_METERS`. Perubahan alamat atau radius rutin cukup dilakukan melalui aplikasi.

### Waktu dan pengingat

Laravel menggunakan waktu server dalam zona `Asia/Jakarta`. Pada [versi dengan jadwal admin](SERAH-TERIMA.md), contoh jadwal awal berikut berlaku jika pengelola belum mengubahnya.

| Jam server (WIB) | Aturan |
| --- | --- |
| Sebelum 05.00 | Presensi masuk belum dibuka |
| 05.00–07.30 | Masuk tepat waktu |
| 07.31–15.29 | Masuk terlambat |
| 15.30–18.00 | Hanya presensi pulang bagi yang sudah masuk |
| Mulai 18.01 | Presensi pulang ditutup |

Jam diperiksa per menit. Perubahan jadwal berlaku untuk transaksi berikutnya. Status masuk yang sudah disimpan memakai batas yang berlaku saat itu. Mengubah jam HP dapat menggeser notifikasi lokal atau membuat sampel GPS dianggap usang. Waktu resmi presensi tetap berasal dari server.

### Data di HP dan di server

- **Di HP** tersimpan daftar tugas harian dan preferensi pengingat. Android menjadwalkan notifikasi lokal. Notifikasi tidak mencatat kehadiran.
- **Di server** tersimpan data peserta, presensi, pengaturan area, serta catatan izin dan sakit. Peserta wajib menyertakan bukti untuk sakit. Bukti izin bersifat opsional. Tanda sudah dilihat oleh admin tidak berarti persetujuan.
- **Di berkas unduhan** terdapat rekap sesuai tanggal pilihan. Lindungi berkas dan tautan unduhan. Jangan sertakan bukti sakit atau data peserta asli dalam dokumentasi dan laporan masalah.
