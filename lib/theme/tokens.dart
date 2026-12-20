import 'package:flutter/material.dart';

/// Satu sumber token visual hasil sinkronisasi `design/tokens.css` dengan
/// sumber token Apple. Semua layar mengambil warna, radius, jarak, ukuran
/// kontrol, tipografi, dan gerak dari berkas ini. Elevasi memakai color-blocking
/// tanpa drop shadow visual. Pengelompokan kartu terbaca dari isian permukaan,
/// spacing, dan konten, sedangkan kontrol yang dapat diketuk di dalam kartu wajib
/// memiliki chevron atau ring fokus 2px.
class AppColors {
  AppColors._();

  // Sumber warna Apple
  static const primary = Color(0xFF0071E3);
  static const accent1 = Color(0xFF0066CC);
  static const canvas = Color(0xFFFFFFFF);
  static const surface = Color(0xFFF5F5F7);
  static const surfaceRaised = Color(0xFFEBEBED);
  static const onPrimary = Color(0xFFFFFFFF);
  static const ink = Color(0xFF000000);
  static const body = Color(0xFF1D1D1F);
  static const muted = Color(0xFF6E6E73);
  static const faint = Color(0xFF86868B);
  static const hairline = Color(0xFFD2D2D7);

  // Alias peran lama ke nilai Apple
  static const latar = surface;
  static const kartu = canvas;
  static const permukaanInset = surface;
  static const permukaanRaised = surfaceRaised;

  static const teksUtama = ink;
  static const teksIsi = body;
  static const teksSekunder = muted;
  static const teksTersier = faint;
  static const teksPlaceholder = muted; // accessible placeholder: 5.07 on canvas, 4.66 on surface
  static const teksDiAtasRaised = Color(0xFF5F5F64); // derived neutral: 5.33 on raised #EBEBED
  static const teksDiAtasBiru = onPrimary;

  static const pemisah = hairline;
  static const garisField = faint; // interactive field boundary: 3.62 on canvas, 3.33 on surface

  static const biruUtama = primary;
  static const biruTeks = primary;
  static const biruTekan = accent1; // hanya untuk keadaan hover atau tertekan
  static const biruDiWash = accent1; // teks dan ikon di atas wash #E8F2FD: 4.92:1
  static const biruMuda = Color(0xFFE8F2FD); // turunan 10% primary untuk latar terpilih
  static const fokus = primary;

  // Semantik fungsional dipertahankan (deviasi terdokumentasi dari ramp Apple)
  static const merahDestruktif = Color(0xFFD70015); // white on #D70015 = 5.38:1
  static const merahTeks = Color(0xFFD70015);
  static const hijauTeks = Color(0xFF1B7A36);
  static const hijauMuda = Color(0xFFE3F6E9);

  // Kategori fungsional; kategori biru mengikuti primary
  static const oranyeTeks = Color(0xFFAD4E00); // 4.86:1 on #FFF0E0
  static const oranyeMuda = Color(0xFFFFF0E0);
  static const unguTeks = Color(0xFF7E3FA3);
  static const unguMuda = Color(0xFFF3EAFC);
  static const tealTeks = Color(0xFF0A7486); // 4.86:1 on #E5F5F8
  static const tealMuda = Color(0xFFE5F5F8);

  // Status pastel fungsional
  static const statusSiapBg = Color(0xFFE6F1FC);
  static const statusSiapTeks = Color(0xFF1463B0);
  static const statusBerlangsungBg = Color(0xFFFFEBD9);
  static const statusBerlangsungTeks = Color(0xFFA64A00);
  static const statusMenungguBg = Color(0xFFF2E8FC);
  static const statusMenungguTeks = Color(0xFF6D3BA6);
  static const statusLunasBg = Color(0xFFE1F5E8);
  static const statusLunasTeks = Color(0xFF1A7A38);
  static const statusTidakBg = Color(0xFFF6E7E6);
  static const statusTidakTeks = Color(0xFF9B2C25);
  static const belumBg = Color(0xFFFFE9D6);
  static const belumTeks = Color(0xFF8F4500);

  // Netral turunan dan garis fungsional
  static const netralIsi = surfaceRaised;
  static const netralSegmen = surfaceRaised;
  static const garisBahaya = Color(0xFFD70015); // boundary danger: 5.38:1 on canvas
  static const scrim = Color(0x66000000);

}

/// Spasi: nama token Apple sebagai sumber kebenaran di samping alias sp lama.
/// sp1 4px dipertahankan sebagai setengah langkah xxs untuk micro spacing yang sudah hidup.
class AppSpacing {
  AppSpacing._();
  static const double sp1 = 4; // setengah langkah xxs (micro spacing)
  static const double xxs = 8;
  static const double xs = 12;
  static const double sm = 16;
  static const double md = 20;
  static const double lg = 24;
  static const double xl = 28;
  static const double section = 40;

  static const double sp2 = xxs;
  static const double sp3 = xs;
  static const double sp4 = sm;
  static const double sp5 = md;
  static const double sp6 = lg;

  static const double tepiHalaman = md;
  static const double insetKartu = sm;
}

/// Bentuk dan ukuran kontrol. Radius mengikuti sumber Apple: xs 8, sm 11,
/// md 28, full 9999. Tinggi minimum 48dp dan tombol penuh 52dp tetap menang.
class AppSizes {
  AppSizes._();
  static const double radiusXs = 8;
  static const double radiusSm = 11;
  static const double radiusMd = 28;
  static const double radiusFull = 9999;

  static const double radiusKartu = radiusMd;
  static const double radiusField = radiusSm;
  static const double radiusFieldDalam = radiusXs;
  static const double radiusPil = radiusFull;

  static const double sentuhMin = 48;
  static const double tinggiTombol = 52; // --tinggi-tombol: 52px
  static const double tinggiChip = 48;
  static const double tinggiSegmen = 48;
  static const double tinggiCatatanMaks = 96;
  static const double tinggiNamaMaks = 64;
  static const double slotBanner = 36;
}

/// Skala tipografi: ukuran, bobot, dan tracking mengikuti peran terdekat token Apple.
/// Hero numerik mempertahankan tangga 42, 34, 28 dengan semangat display semibold.
class AppFontSizes {
  AppFontSizes._();
  static const double judulLayar = 32; // heading-xl 32px 600
  static const double judulPanjang = 28; // heading-lg-strong 28px 600
  static const double judulBagian = 24; // heading-md 24px 600
  static const double judulKartu = 19; // heading-sm 19px 600
  static const double heroUtama = 42;
  static const double heroPanjang = 34;
  static const double heroEkstrem = 28;
  static const double heroKecil = 28;
  static const double nominalBesar = 20; // peran angka data aplikasi, bobot 600
  static const double nominal = 17; // body-md 17px 600 untuk harga dan tombol
  static const double isi = 17; // body-md 17px 400, tracking -0.37px
  static const double label = 14; // body-sm-strong 14px 600
  static const double keterangan = 12; // caption 12px 400

  static const double trackingBodyMd = -0.37;
  static const double trackingJudul = -0.64;
  static const double trackingHeroEm = 0.025; // letterSpacing = -size * nilai ini
  static const double trackingHeadingMd = -0.4;
  static const double trackingHeadingSm = -0.2;
  static const double trackingLabel = -0.15;
}

/// Kontrak gerak dari docs/research-emil-design.md.
class AppMotion {
  AppMotion._();
  static const easeOutStrong = Cubic(0.23, 1, 0.32, 1);
  static const easeInOutStrong = Cubic(0.77, 0, 0.175, 1);
  static const drawer = Cubic(0.32, 0.72, 0, 1);

  static const tekanTombolPenuh = Duration(milliseconds: 110);
  static const tekanKecil = Duration(milliseconds: 160);
  static const ubahWarna = Duration(milliseconds: 120);
  static const bannerMasuk = Duration(milliseconds: 200);
  static const bannerKeluar = Duration(milliseconds: 150);
  static const barisBaru = Duration(milliseconds: 180);
  static const dialogMasuk = Duration(milliseconds: 220);
  static const dialogKeluar = Duration(milliseconds: 180);
  static const lembarMasuk = Duration(milliseconds: 260);
  static const lembarKeluar = Duration(milliseconds: 200);
  static const pushMasuk = Duration(milliseconds: 200);
  static const pushKeluar = Duration(milliseconds: 180);
  static const radioTitik = Duration(milliseconds: 150);
  static const fieldKondisional = Duration(milliseconds: 200);
  static const fokusField = Duration(milliseconds: 150);

}

/// Gerakan dimatikan bila pengguna mengaktifkan pengurangan gerak Android.
bool reducedMotion(BuildContext context) => MediaQuery.disableAnimationsOf(context);

Duration motion(BuildContext context, Duration duration) =>
    reducedMotion(context) ? Duration.zero : duration;

/// Gaya teks bersama. Bobot 600 semibold, 500 medium, 400 regular.
class AppTextStyles {
  AppTextStyles._();

  static const judulBesar = TextStyle(
    fontSize: AppFontSizes.judulLayar,
    height: 1.1,
    fontWeight: FontWeight.w600,
    letterSpacing: AppFontSizes.trackingJudul,
    color: AppColors.teksUtama,
  );
  static const judulPanjang = TextStyle(
    fontSize: AppFontSizes.judulPanjang,
    height: 1.1,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.5,
    color: AppColors.teksUtama,
  );
  static const judulBagian = TextStyle(
    fontSize: AppFontSizes.judulBagian,
    height: 1.15,
    fontWeight: FontWeight.w600,
    letterSpacing: AppFontSizes.trackingHeadingMd,
    color: AppColors.teksUtama,
  );
  static const judulKartu = TextStyle(
    fontSize: AppFontSizes.judulKartu,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: AppFontSizes.trackingHeadingSm,
    color: AppColors.teksUtama,
  );
  static const nominalBesar = TextStyle(
    fontSize: AppFontSizes.nominalBesar,
    height: 1.1,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    color: AppColors.teksUtama,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const nominal = TextStyle(
    fontSize: AppFontSizes.nominal,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    color: AppColors.teksUtama,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const isi = TextStyle(
    fontSize: AppFontSizes.isi,
    height: 1.35,
    fontWeight: FontWeight.w400,
    letterSpacing: AppFontSizes.trackingBodyMd,
    color: AppColors.teksIsi,
  );
  static const label = TextStyle(
    fontSize: AppFontSizes.label,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: AppFontSizes.trackingLabel,
    color: AppColors.teksSekunder,
  );
  static const keterangan = TextStyle(
    fontSize: AppFontSizes.keterangan,
    height: 1.35,
    fontWeight: FontWeight.w400,
    color: AppColors.teksSekunder,
  );
  static const keteranganTebal = TextStyle(
    fontSize: AppFontSizes.keterangan,
    height: 1.3,
    fontWeight: FontWeight.w600,
    color: AppColors.teksSekunder,
  );
  static const tabular = [FontFeature.tabularFigures()];
}

/// Status visual lima nilai. Warna dan label selalu berpasangan.
class AppStatusVisual {
  const AppStatusVisual({
    required this.label,
    required this.bg,
    required this.fg,
    required this.accent,
    required this.icon,
  });
  final String label;
  final Color bg;
  final Color fg;
  final Color accent;
  final IconData icon;
}

/// Aturan tangga hero berdasarkan panjang teks terformat termasuk Rp dan titik.
class HeroLadder {
  HeroLadder._();

  /// Laporan: <=12 karakter 42px, 13-16 karakter 34px, >=17 karakter 28px.
  static double reportFontSize(String formatted) {
    final n = formatted.length;
    if (n <= 12) return AppFontSizes.heroUtama;
    if (n <= 16) return AppFontSizes.heroPanjang;
    return AppFontSizes.heroEkstrem;
  }

  /// Detail lot: <=10 karakter 42px, 11-12 karakter 34px, >=13 karakter 28px.
  static double detailFontSize(String formatted) {
    final n = formatted.length;
    if (n <= 10) return AppFontSizes.heroUtama;
    if (n <= 12) return AppFontSizes.heroPanjang;
    return AppFontSizes.heroEkstrem;
  }
}
