# Lelang Ikan Nelayan

**I Putu Gede Saputra**

NIM 2401020022

<p align="center">
  <img src="docs/logo/lockup-light.png#gh-light-mode-only" alt="Lelang Ikan Nelayan" width="520">
  <img src="docs/logo/lockup-dark.png#gh-dark-mode-only" alt="Lelang Ikan Nelayan" width="520">
</p>

Aplikasi Android untuk petugas Tempat Pelelangan Ikan (TPI). Petugas memakai aplikasi ini untuk mencatat nelayan, kapal, jenis ikan, lot hasil tangkapan, penawaran, pembayaran lunas, dan laporan penerimaan bersih per nelayan dari satu perangkat. Semua data tersimpan lokal, sehingga petugas dapat menjalankan alur lelang tanpa akun dan tanpa koneksi jaringan.

## Fitur

- Tambah, ubah, dan hapus data master nelayan, kapal milik nelayan, serta jenis ikan beserta harga awal per kg. Aplikasi menolak penghapusan data yang masih dipakai kapal atau lot.
- Catat lot dengan memilih nelayan, kapal opsional, jenis ikan, berat kg, tanggal tangkap, dan catatan opsional. Aplikasi menyimpan harga awal lot sebagai salinan tetap saat lot dicatat.
- Ubah dan hapus lot hanya saat berstatus **Siap Lelang** lewat tombol **Ubah Lot** dan **Hapus Lot** di Detail Lot. Lot berstatus **Lelang Berlangsung**, **Menunggu Bayar**, **Lunas**, dan **Tidak Terjual** ditolak dengan pesan jelas agar jejak lelang dan laporan tidak hilang.
- Buka lelang, catat penawaran per kg dengan validasi harga minimum, lihat riwayat penawaran dan harga tertinggi, lalu tutup lelang lewat dialog ringkasan pemenang.
- Hitung mundur waktu lelang per lot selama 10 menit dalam format menit dan detik. Hitung mundur berubah merah pada 60 detik terakhir dan lelang ditutup otomatis saat waktu berakhir.
- Lihat rincian nilai lelang, retribusi nelayan, retribusi pembeli, diterima nelayan, dan total bayar pembeli. Catat pelunasan penuh dengan metode Tunai atau Transfer, nomor referensi opsional untuk Transfer, dan tanggal bayar.
- Pilih periode laporan Semua Periode, Bulan Ini, atau 30 Hari Terakhir, lalu buka detail lot Menunggu Bayar lewat strip Belum dibayar.
- Lihat ringkasan lot hari ini dalam bentuk ring yang menunjukkan total lot dan jumlah lot per status.

## Alur kerja petugas

1. Buka tab **Data**, lalu tambah data master lewat tombol **Tambah Nelayan**, **Tambah Kapal**, dan **Tambah Jenis Ikan**. Untuk kapal, pilih **Nelayan pemilik** lebih dulu. Untuk jenis ikan, isi **Harga awal per kg (Rp)**.
2. Buka tab **Lot**, lalu ketuk tombol lingkaran Catat Lot dengan ikon **+** di kanan bawah untuk membuka **Catat Lot Baru**. Label aksesibilitas tombol ini adalah **Catat Lot baru**. Pilih **Nelayan**, **Kapal** opsional, dan **Jenis ikan**, isi **Berat (kg)**, **Tanggal tangkap**, dan **Catatan (opsional)**, lalu ketuk **Simpan Lot**. Lot baru berstatus **Siap Lelang**.
3. Ketuk kartu lot untuk membuka **Detail Lot**. Pada lot **Siap Lelang**, ketuk **Ubah Lot** untuk memperbarui data lewat formulir **Ubah Lot**, atau ketuk **Hapus Lot** lalu konfirmasi **Hapus Lot** untuk menghapus lot tersebut. Ketuk **Buka Lelang** untuk memulai lelang; hitung mundur 10 menit tampil di detail dan sisa waktu ringkas tampil pada kartu lot **Lelang Berlangsung**. Di bagian **Masukkan penawaran**, isi **Nama penawar** dan **Harga per kg (Rp)**, atau ketuk tombol **Pakai** berisi harga minimum sah, lalu ketuk **Catat Penawaran**.
4. Ketuk **Tutup Lelang**. Bila ada penawaran, periksa dialog **Tutup Lelang?** lalu ketuk **Tutup Lelang** untuk konfirmasi. Lot menjadi **Menunggu Bayar** dan layar **Hasil Lelang** terbuka. Bila belum ada penawaran, lot menjadi **Tidak Terjual**. Bila waktu berakhir lebih dulu, akses daftar atau detail menutup lelang otomatis dengan hasil yang sama: **Menunggu Bayar** bila ada penawaran atau **Tidak Terjual** bila kosong. Penawaran pada atau sesudah waktu berakhir ditolak.
5. Di **Hasil Lelang**, periksa ringkasan lalu isi kartu **Pembayaran**. Pilih **Tunai** atau **Transfer**, isi **Nomor referensi (opsional)** bila memilih Transfer, dan pilih **Tanggal bayar**. Ketuk **Catat Pembayaran Lunas**, lalu ketuk **Catat Lunas** pada dialog konfirmasi. Status lot menjadi **Lunas** dan pembayaran tidak dapat diubah.
6. Buka tab **Laporan** untuk melihat diterima bersih per nelayan. Ketuk **Periode** untuk memilih **Semua Periode**, **Bulan Ini**, atau **30 Hari Terakhir**. Ketuk strip **Belum dibayar** pada baris nelayan untuk membuka detail lot **Menunggu Bayar**.

## Menjalankan aplikasi

Prasyarat yang dibutuhkan adalah Flutter stabil dengan Dart 3.13 atau lebih baru sesuai `sdk: ^3.13.0` di `pubspec.yaml`, Android SDK, dan perangkat atau emulator Android untuk `flutter run`.

```bash
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --release
```

APK release berada di `build/app/outputs/flutter-apk/app-release.apk`.

## Struktur folder

```text
lib/
  main.dart      Titik masuk aplikasi dan ProviderScope
  router.dart    Route enam layar
  models/        Model data dan enum status
  providers/     Provider Riverpod untuk membaca dan mengubah data
  screens/       Layar aplikasi dan halaman galat rute
  services/      Skema SQLite, data contoh, repository, dan aturan bisnis
  theme/         Tema, warna, dan ukuran tampilan
  utils/         Formatter angka, tanggal, dan input
  widgets/       Komponen UI, dialog, dan lembar bawah
```

## Aturan bisnis

- Penawaran pertama minimal sama dengan harga awal lot. Penawaran berikutnya minimal Rp1.000 per kg di atas penawaran tertinggi saat itu.
- Retribusi nelayan dan retribusi pembeli masing-masing 2,5 persen dari nilai lelang. Nilai lelang adalah harga menang per kg dikali berat kg lot, dibulatkan ke rupiah bulat.
- Pemenang adalah penawaran dengan harga per kg tertinggi. Bila lelang ditutup tanpa penawaran, lot menjadi **Tidak Terjual** tanpa hasil dan tanpa pembayaran.
- Status lot hanya bergerak maju. Lot berpindah dari **Siap Lelang** ke **Lelang Berlangsung**, lalu ke **Menunggu Bayar** atau **Tidak Terjual**. Lot **Menunggu Bayar** menjadi **Lunas** setelah pembayaran dicatat.
- Durasi lelang adalah 10 menit dan diatur dari satu konstanta `LelangRules.durasiLelang`. Saat lelang dibuka, batas waktu dicatat dari waktu buka ditambah durasi; lot yang sudah dibuka tidak dapat dibuka ulang atau diperpanjang. Tepat pada batas waktu dianggap sudah berakhir, sisa waktu tidak pernah negatif, dan penawaran pada atau sesudah batas ditolak dengan pesan lelang sudah berakhir. Penutupan otomatis bersifat idempoten dan tidak menggandakan hasil.
- Ubah dan hapus lot hanya diizinkan saat **Siap Lelang**. Aturan ini ditegakkan di repository dalam transaksi sebagai pengaman lifecycle, bukan hanya dengan menyembunyikan tombol di layar. Mengubah jenis ikan pada lot **Siap Lelang** memperbarui snapshot harga awalnya; bila nelayan diubah dan kapal terpilih bukan milik nelayan baru, kapal dikosongkan sebelum disimpan.
- Pembayaran selalu lunas penuh dan tidak dapat diubah setelah dicatat. Metode pembayaran yang tersedia adalah **Tunai** dan **Transfer**.
- Total laporan hanya menjumlah lot **Lunas**. Lot **Menunggu Bayar** tampil sebagai informasi terpisah dan tidak masuk total diterima bersih.

## Data contoh dan Mode Demo

Instalasi baru mengisi data contoh secara otomatis dengan **Mode Demo** menyala, yaitu empat nelayan, empat kapal, empat jenis ikan, dan tujuh lot dengan berbagai status. Tanggal data contoh dihitung relatif terhadap hari seed dimuat, bukan tanggal tetap: sebagian lot dibuat hari ini dengan status Lelang Berlangsung, Siap Lelang, dan Lunas, satu lot Menunggu Bayar kemarin, satu lot Tidak Terjual kemarin, serta lot Lunas yang tanggal bayarnya beberapa hari lalu dan dua belas hari lalu. Lot **Lelang Berlangsung** pada seed segar dibuat dua menit sebelum seed dijalankan dengan batas waktu delapan menit sesudah seed, sehingga hitung mundur langsung hidup pada demo pertama. Dengan begitu ring lot hari ini, laporan Semua Periode, dan laporan Bulan Ini terisi sejak hari pertama.

Contoh hitungan memakai lot Tongkol 100 kg berstatus **Menunggu Bayar**. Harga awalnya Rp20.000 per kg, tiga penawarannya Rp20.000, Rp21.000, dan Rp22.000 per kg, dan harga menangnya Rp22.000 per kg. Nilai lelangnya Rp2.200.000, retribusi nelayan Rp55.000, diterima nelayan Rp2.145.000, retribusi pembeli Rp55.000, dan total bayar pembeli Rp2.255.000. Semua angka tersebut adalah data contoh, bukan harga pasar.

Sakelar **Mode Demo** ada di seksi Mode Demo pada tab **Data**. Saat menyala, aplikasi memuat data contoh relatif terhadap hari ini hanya bila data demo belum ada dan tidak menggandakan data bila dinyalakan berulang. Saat dimatikan melalui dialog konfirmasi, aplikasi menghapus lot demo beserta penawaran dan hasilnya, lalu menghapus master demo yang tidak lagi dipakai. Data buatan pengguna tetap disimpan; master contoh yang masih dirujuk data pengguna dipertahankan sebagai data pengguna. Bila tidak ada lot tersisa, daftar lot menampilkan pesan belum ada lot dan arahan mengetuk tombol Catat Lot. Menyalakan kembali Mode Demo memuat ulang data contoh relatif hari itu satu kali.

Pada pembaruan dari versi 1.0.0, data seed lama ditandai sebagai demo berdasarkan timestamp `createdAt` bawaan seed lama dan seluruh timestamp data demo lama digeser dengan delta hari yang sama dari jangkar 19 Desember 2026 ke hari pembaruan. Jarak antar tanggal, tanggal bayar, dan nominal tidak berubah, dan ring lot hari ini langsung terisi. Data buatan pengguna tidak ditandai demo dan tidak digeser. Pada pembaruan skema versi 3, kolom `berakhirPada` ditambahkan; lot **Lelang Berlangsung** lama yang belum memiliki batas waktu mendapat batas `createdAt` ditambah durasi lelang. Bila batas itu sudah lewat, lot ditutup otomatis saat daftar atau detail diakses berikutnya. Menghapus data aplikasi atau memasang ulang dari awal akan memuat data contoh kembali dengan Mode Demo menyala.

## Screenshot

Screenshot diambil dari aplikasi yang berjalan pada perangkat Android.

<table>
  <tr>
    <td align="center"><img src="docs/store/screenshot-01.png" width="200" alt="Daftar lot dengan ringkasan lot hari ini"><br>Dari lot sampai lunas, satu aplikasi</td>
    <td align="center"><img src="docs/store/screenshot-02.png" width="200" alt="Data master nelayan, kapal, dan jenis ikan"><br>Hitung retribusi, tak pakai kalkulator</td>
    <td align="center"><img src="docs/store/screenshot-03.png" width="200" alt="Formulir catat lot baru"><br>Lot baru, siap dilelang</td>
  </tr>
  <tr>
    <td align="center"><img src="docs/store/screenshot-04.png" width="200" alt="Detail lot dan riwayat penawaran"><br>Harga tertinggi, menentukan pemenang</td>
    <td align="center"><img src="docs/store/screenshot-05.png" width="200" alt="Hasil lelang dan pembayaran lunas"><br>Lunas tercatat, tunai atau transfer</td>
    <td align="center"><img src="docs/store/screenshot-06.png" width="200" alt="Laporan penerimaan bersih per nelayan"><br>Diterima bersih, jelas per nelayan</td>
  </tr>
</table>

<p align="center">
  <img src="docs/store/feature-graphic.png" width="720" alt="Feature graphic Lelang Ikan Nelayan">
</p>

## Kontribusi

Laporkan masalah lewat menu Issues di repositori proyek. Sebelum mengirim perubahan, jalankan `flutter analyze` dan `flutter test` sampai keduanya lulus.
