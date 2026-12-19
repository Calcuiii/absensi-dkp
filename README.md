<img src="mobile/assets/brand/layur-mascot.png" align="right" width="116" alt="Maskot Layur">

# SI-MELAYUR · Presensi DKP Jawa Timur

Aplikasi Android untuk mencatat kehadiran peserta magang, kerja praktik (KP), dan praktik kerja lapangan (PKL) di kantor pusat Dinas Kelautan dan Perikanan Provinsi Jawa Timur.

Peserta mendaftar melalui web SI-MELAYUR. Setelah diterima, mereka masuk ke aplikasi dengan akun Google yang sama. Penanggung jawab (PJ) dan admin memantau kehadiran dari aplikasi yang sama melalui **Akses Administrator**.

[Mulai di komputer baru](SETUP-LOKAL.md) · [Panduan serah terima](docs/SERAH-TERIMA.md) · [Integrasi API](docs/INTEGRASI-SI-MELAYUR.md)

## Apa yang bisa dilakukan?

| Peserta | Admin dan PJ |
| --- | --- |
| Melihat status hari ini, lokasi kantor, dan jarak ke titik presensi | Melihat ringkasan harian dan mencari peserta berdasarkan nama |
| Menggeser tombol presensi masuk dan pulang, lalu memeriksa riwayat | Memeriksa jam, status, dan detail lokasi presensi peserta |
| Mencatat izin atau sakit, melampirkan bukti, dan menghubungi PJ | Membuka bukti, menandai sudah dilihat, dan memeriksa izin mendatang |
| Mengatur pengingat di HP dan mencatat tugas harian | Mengatur titik serta radius kantor dan mengunduh rekap per tanggal |

## Mulai dari mana?

| Kebutuhan | Panduan |
| --- | --- |
| Mencoba alur peserta dan admin di HP | [Panduan penggunaan](docs/PENGGUNAAN.md) |
| Menyiapkan Android Studio, Google OAuth, emulator atau HP | [Persiapan lokal](SETUP-LOKAL.md) |
| Menemukan layar, layanan, dan tes Flutter | [Peta kode aplikasi](mobile/README.md) |
| Memahami alur login, validasi lokasi, dan waktu | [Arsitektur dan aturan presensi](docs/ARSITEKTUR.md) |
| Mencocokkan permintaan aplikasi dengan Laravel | [Kontrak API dan penanganan galat](docs/INTEGRASI-SI-MELAYUR.md) |
| Meneruskan pekerjaan, menguji, dan menyiapkan rilis | [Serah terima tim magang](docs/SERAH-TERIMA.md) |
| Menjaga tampilan aplikasi tetap konsisten | [Panduan desain](DESIGN.md) |

## Menjalankan pemeriksaan awal

Branch utama repo ini bernama **`backend`**, meskipun aplikasi Flutter berada di [`mobile/`](mobile/). API Laravel dan database dikelola di [KP-DKP](https://github.com/Calcuiii/KP-DKP). Untuk memeriksa kode dan menjalankan tes Flutter, cukup siapkan Flutter SDK lalu jalankan dari root repo ini.

```powershell
Set-Location mobile
flutter pub get
flutter analyze
flutter test
```

Untuk mencoba login, lanjutkan ke [konfigurasi aplikasi](SETUP-LOKAL.md). Gunakan server dan akun uji. Presensi serta perubahan pengaturan yang dikirim ke server DKP memengaruhi data operasional.

> **Catatan versi.** APK dengan pengaturan jam dan unduhan Excel memerlukan versi Laravel yang sesuai. Jika aplikasi yang dibangun dari GitHub masih menyebut CSV, periksa [perbedaan versi dan langkah verifikasi](docs/SERAH-TERIMA.md) sebelum mengubah kode.

## Teknologi

Flutter dan Dart menjalankan antarmuka Android. `google_sign_in` menangani login Google, `geolocator` membaca lokasi, dan `flutter_map` menampilkan peta. Laravel memeriksa akses dan menyimpan presensi di MySQL. Pengingat dijadwalkan di perangkat dengan `flutter_local_notifications`.

Dokumen Firebase lama tersedia di [arsip](docs/arsip/firebase/). Aplikasi yang terhubung ke Laravel tidak memerlukan Firebase atau mode demo.
