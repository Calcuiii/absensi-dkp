# Arah desain SI-MELAYUR

SI-MELAYUR membantu peserta melihat apakah mereka sudah bisa mencatat kehadiran. Admin dan PJ perlu melihat siapa yang hadir, terlambat, izin, atau sakit pada tanggal yang dipilih. Gunakan [tema aplikasi](mobile/lib/theme/app_theme.dart) dan [tema admin](mobile/lib/screens/admin/admin_theme.dart) sebagai acuan warna dan tipografi.

- Biru laut `#1A5FA8` menandai tindakan utama dan navy `#0C2340` menegaskan teks utama. Gradasi biru dan garis arus mengikat panel utama dengan identitas kelautan. Warna status selalu disertai kata yang menjelaskan hasil.
- Maskot layur menggunakan desain SI-MELAYUR yang sudah dibuat, dengan ekor melengkung dan sirip punggung panjang. Ilustrasi muncul di layar login dan kartu presensi peserta sebagai penanda identitas, dengan ukuran yang tidak mengganggu pembacaan tanggal dan status.
- Jam masuk, jam pulang, dan tindakan berikutnya berada dalam satu kartu pada beranda peserta. Waktu menggunakan angka tabular agar mudah dibandingkan. Peta tetap tersedia untuk memahami posisi kantor dan area presensi.
- Layar admin membuka dengan ringkasan berbasis data yang sedang tampil. Jumlah yang belum masuk, terlambat, atau izin/sakit diletakkan berdekatan dengan total. Daftar peserta memakai baris dengan pemisah agar nama, status, dan waktu masuk mudah dibandingkan. Detail membuka data milik peserta yang dipilih.
- Layar detail memakai jarak dan garis pemisah untuk membedakan kelompok informasi. Bentuk tombol dan kolom isian konsisten. Status kosong, gagal, dan memuat memberi langkah berikutnya bila tersedia.
- Layar masuk peserta menyediakan login Google dan tautan **Akses Administrator**. Tampilkan pesan yang mengarahkan pengguna ke pintu yang sesuai jika perannya berbeda.
- Saat presensi belum tersedia, jelaskan penyebabnya di dekat tombol. Bedakan GPS yang belum akurat, lokasi di luar area, dan izin lokasi yang belum diberikan.
- Untuk contoh layar dan pull request, gunakan data fiktif. Jangan tampilkan alamat email, lokasi peserta, atau bukti sakit asli.
