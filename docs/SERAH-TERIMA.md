# Serah terima pengembangan SI-MELAYUR

[Beranda](../README.md) · [Persiapan lokal](../SETUP-LOKAL.md) · [API](INTEGRASI-SI-MELAYUR.md)

## Hari pertama

1. Minta akses ke repo [absensi-dkp](https://github.com/Calcuiii/absensi-dkp) dan [KP-DKP](https://github.com/Calcuiii/KP-DKP). Koordinasikan akun uji peserta, akun admin, serta klien OAuth dengan pengelola. Gunakan data fiktif.
2. Catat commit masing-masing repo dengan `git rev-parse --short HEAD`. Cocokkan fitur dengan tabel versi di bawah.
3. Ikuti [persiapan lokal](../SETUP-LOKAL.md) dan jalankan satu alur lengkap. Masuk sebagai peserta, catat kehadiran di lingkungan uji, lalu periksa peserta dan tanggal yang sama sebagai admin.
4. Buat branch sendiri sebelum mengubah kode. Ikuti [aturan repo](../AGENTS.md) dan sertakan langkah reproduksi serta hasil tes pada pull request.

## Pengaturan jam dan rekap Excel

Kedua fitur menggunakan pasangan commit berikut. Pada instalasi baru, siapkan Laravel terlebih dahulu, periksa rute dan migrasi, lalu jalankan aplikasi Android.

| Komponen | Versi yang diperiksa | Cara mengenali |
| --- | --- | --- |
| Flutter | [bd97869](https://github.com/Calcuiii/absensi-dkp/commit/bd97869a17e728ce3f5bc5170551ab3ec7736446) | Profil admin memuat pengaturan jam. Pengingat pulang mengikuti jadwal. Data Presensi menampilkan tombol Unduh Excel. |
| Laravel | [b621afe](https://github.com/Calcuiii/KP-DKP/commit/b621afe7d539d041807f68ba264671d40afb7668) | API menyediakan `/api/mobile/admin/schedule` dan rekap harian `.xlsx`. Pastikan ekstensi PHP ZIP aktif. |

Label tombol pada APK lama dapat tetap menyebut CSV walaupun server sudah mengirim Excel. Periksa ekstensi dan isi file. Untuk jadwal, pastikan migrasi `2026_12_18_000000_create_mobile_attendance_schedules_table.php` sudah diterapkan di lingkungan yang menjalankan versi baru.

## Daftar uji penerimaan

Gunakan lingkungan uji untuk semua tindakan yang menulis data. Perubahan pin dan jam di produksi memengaruhi peserta berikutnya. Saat memeriksa produksi, cukup baca nilai yang aktif kecuali ada persetujuan khusus.

| Skenario | Hasil yang diharapkan |
| --- | --- |
| Peserta aktif dan akun di luar periode | Peserta aktif masuk. Akun di luar periode ditolak. |
| Peserta melalui akses admin dan sebaliknya | Aplikasi menolak pintu yang salah dan tidak menampilkan data peran lain. |
| Masuk, kirim ulang, lalu pulang | Tersimpan satu catatan hari itu dengan waktu server. Detail admin cocok dengan riwayat peserta. |
| Radius uji 2 m, akurasi memadai | 2,00 m diterima dan 2,01 m ditolak pada sampel uji terkontrol. Uji terpisah di HP nyata untuk menilai akurasi GPS. |
| Lokasi simulasi, sampel usang, akurasi rendah, GPS mati | Presensi tidak tersimpan. Alasan atau langkah pemulihan tampil. |
| Sakit besok dengan bukti contoh | Admin memilih tanggal besok, melihat catatan dan lampiran tanpa membuat presensi untuk hari mendatang. |
| Alarm lokal | Periksa izin notifikasi, waktu perangkat, dan jadwal. Pastikan pengingat tidak membuat catatan hadir. |
| Jadwal admin pada rilis baru | Dengan [jam awal](ARSITEKTUR.md), cek 04.59, 05.00, 07.30, 07.31, 15.29, 15.30, 18.00, dan 18.01 WIB melalui tes server. Perubahan jadwal tidak mengubah status lama. |
| Rekap pada rilis baru | Buka **Data Presensi → pilih tanggal → Unduh Excel**. Cocokkan total hadir dengan tepat waktu ditambah terlambat. Filter pencarian layar tidak membatasi isi file. Periksa izin dan sakit secara terpisah. |

Untuk tes otomatis Flutter, jalankan `flutter analyze` dan `flutter test` dari `mobile/`. Untuk Laravel, pastikan database pengujian terisolasi lalu jalankan `php artisan test --filter=Mobile` dari KP-DKP. Catat tes yang dilewati dan pengujian HP secara terpisah.

Pada salinan bersih Flutter `bd97869`, analisis tidak menemukan masalah. Sebanyak 125 tes lulus dan 37 dilewati. Pengambilan tangkapan layar memerlukan opsi khusus. Tes integrasi izin memerlukan `LOCAL_E2E_URL` dan `LOCAL_E2E_SECRETS` untuk server lokal.

## Menyiapkan APK

Untuk APK yang diserahkan ke DKP, lihat [identitas build 2, pemeriksaan file, serta pemulihan kunci](RILIS-ANDROID.md). Tim pengembang dapat bekerja dengan build debug tanpa menerima kunci rilis.

1. Cocokkan versi Flutter dan Laravel. Periksa endpoint HTTPS, ID OAuth, nomor versi di [pubspec.yaml](../mobile/pubspec.yaml), dan sertifikat aplikasi.
2. Build rilis memakai kunci khusus dengan alias `simelayur`. Google Cloud mengenali paket `com.example.si_melayur` melalui klien Android `SI-MELAYUR Android Release` dengan SHA-1 `40:97:21:EF:E2:D5:59:3A:7B:88:5B:32:F0:DC:C0:CF:7E:BA:5E:F4`. Pengguna versi debug perlu mencopot versi lama sekali dan masuk kembali.
3. Jalankan dari akar repo pada komputer penandatangan. Naikkan nomor build untuk setiap pembaruan setelah build 2.

```powershell
.\scripts\build-release.ps1 -BuildNumber 3
Get-FileHash -Algorithm SHA256 .\mobile\build\app\outputs\flutter-apk\app-release.apk
```

4. Catat nama APK, versi, kedua commit, checksum, perangkat uji, hasil uji, dan kendala yang tersisa. Simpan artefak di ruang distribusi yang disetujui DKP. Simpan juga versi terakhir yang lulus uji untuk pemulihan.

Sebelum memindahkan komputer atau menghapus profil Windows, cadangkan `si-melayur.jks` dari `$HOME\.android\si-melayur-release` secara aman. Simpan sandinya secara terpisah di pengelola sandi yang disetujui DKP. Berkas `password.dpapi` terikat pada akun Windows dan komputer asal. Menyalin kedua berkas saja tidak cukup untuk pemulihan di komputer lain. Uji pemulihan dengan mencocokkan sidik jari sertifikat. Jangan menyertakan kunci atau sandi di Git maupun paket APK.

## Batas akses dan pekerjaan lanjutan

- Konfirmasi cakupan data PJ sebelum memberi akses. Jangan menganggap daftar peserta sudah dibatasi per pembimbing hanya karena layar menampilkan label PJ.
- Koreksi presensi belum tersedia di alur aktif. Jika fitur ini dikembangkan, sertakan otorisasi admin, riwayat perubahan, dan pengujian server.
- Kelola akses hosting, kunci penandatanganan, dan OAuth melalui pengelola DKP. Tinjau kembali akses anggota yang selesai magang.
- Jangan commit `.env`, `attendance-config.local.json`, token, keystore, database, APK, bukti sakit, atau rekap peserta. Gunakan data sintetis untuk tangkapan layar. Tinjau `git diff --cached` sebelum commit.

## Salinan lama yang masih memakai branch backend

Branch utama sekarang bernama `main`. Jika salinan lokal masih memiliki `backend` dan belum memiliki `main`, gunakan perintah berikut dari root repo. Perintah ini mempertahankan commit lokal. Lewati langkah ini untuk clone baru.

```powershell
git fetch origin
git branch -m backend main
git branch --set-upstream-to=origin/main main
git remote set-head origin -a
```

Periksa `git status` sebelum berpindah branch. Jika sudah berada di `main` dan pekerjaan lokal telah tersimpan, jalankan `git pull --ff-only`. Dokumentasi dan implementasi Firebase terdahulu tetap bisa ditelusuri di [riwayat sebelum pembersihan](https://github.com/Calcuiii/absensi-dkp/tree/fa613154c06c928f18056caf513e90808ad8ab6e).
