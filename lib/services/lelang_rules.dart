import '../models/models.dart';
import '../utils/formatters.dart';

class HitungHasil {
  const HitungHasil({
    required this.nilaiLelang,
    required this.retribusiNelayan,
    required this.retribusiPembeli,
    required this.diterimaNelayan,
    required this.dibayarPembeli,
  });
  final int nilaiLelang;
  final int retribusiNelayan;
  final int retribusiPembeli;
  final int diterimaNelayan;
  final int dibayarPembeli;
}

/// Aturan bisnis murni tanpa widget dan tanpa database.
class LelangRules {
  static const int kenaikanMinimum = 1000;
  static const double tarifRetribusi = 0.025;

  /// Satu-satunya sumber durasi lelang. Ubah nilai ini untuk mengubah batas waktu.
  static const Duration durasiLelang = Duration(minutes: 10);
  static const Duration ambangPeringatan = Duration(seconds: 60);

  static int minimumPenawaran({required int hargaAwalPerKg, int? hargaTertinggi}) {
    return hargaTertinggi == null ? hargaAwalPerKg : hargaTertinggi + kenaikanMinimum;
  }

  static DateTime waktuBerakhirDari(DateTime waktuBuka) => waktuBuka.add(durasiLelang);

  /// Sisa waktu dijepit ke nol agar tampilan tidak pernah menghasilkan angka negatif.
  static Duration sisaWaktu({required DateTime berakhirPada, required DateTime now}) {
    final sisa = berakhirPada.difference(now);
    return sisa.isNegative ? Duration.zero : sisa;
  }

  /// Tepat pada waktu berakhir sudah dianggap berakhir.
  static bool sudahBerakhir({required DateTime berakhirPada, required DateTime now}) =>
      !now.isBefore(berakhirPada);

  /// Mengembalikan pesan penolakan atau null bila penawaran sah.
  static String? validasiPenawaran({
    required LotStatus status,
    required String namaPembeli,
    required int? hargaPerKg,
    required int hargaAwalPerKg,
    required int? hargaTertinggi,
    DateTime? berakhirPada,
    DateTime? now,
  }) {
    if (berakhirPada != null &&
        now != null &&
        sudahBerakhir(berakhirPada: berakhirPada, now: now)) {
      return 'Penawaran belum tercatat karena lelang sudah berakhir. Buka Hasil Lelang untuk memeriksa penawaran terakhir.';
    }
    if (status != LotStatus.lelangBerlangsung) {
      return 'Penawaran belum dapat dicatat karena status lot bukan Lelang Berlangsung. Buka Lelang terlebih dahulu lalu catat penawaran.';
    }
    if (namaPembeli.trim().isEmpty) return 'Nama penawar masih kosong. Isi nama penawar, contoh: Pak Ridwan.';
    if (hargaPerKg == null || hargaPerKg <= 0) return 'Harga penawaran masih kosong atau nol. Isi harga di atas 0 per kg, contoh: 25.000.';
    final minimal = minimumPenawaran(hargaAwalPerKg: hargaAwalPerKg, hargaTertinggi: hargaTertinggi);
    if (hargaPerKg < minimal) {
      return 'Penawaran belum mencapai minimal sah ${formatRupiah(minimal)} per kg. Catat penawaran minimal ${formatRupiah(minimal)} per kg.';
    }
    return null;
  }

  /// Lot tanpa penawaran berakhir Tidak Terjual; lot dengan penawaran menunggu bayar.
  static LotStatus statusPenutupan(List<Penawaran> penawaran) =>
      penawaran.isEmpty ? LotStatus.tidakTerjual : LotStatus.menungguBayar;

  static Penawaran? pemenangDari(List<Penawaran> penawaran) {
    if (penawaran.isEmpty) return null;
    var best = penawaran.first;
    for (final p in penawaran.skip(1)) {
      if (p.hargaPerKg > best.hargaPerKg) best = p;
    }
    return best;
  }

  /// Nilai uang dari berat dikali harga per kg dengan pembulatan rupiah
  /// terdekat yang sama dengan nilai lelang. Dipakai juga untuk estimasi
  /// nilai awal lot dari berat dan snapshot harga awal per kg.
  static int nilaiDariBeratDanHargaPerKg({required double beratKg, required int hargaPerKg}) {
    return (hargaPerKg * beratKg).round();
  }

  static HitungHasil hitungHasil({required int hargaMenangPerKg, required double beratKg}) {
    final nilai = nilaiDariBeratDanHargaPerKg(beratKg: beratKg, hargaPerKg: hargaMenangPerKg);
    final retribusiNelayan = (nilai * tarifRetribusi).round();
    final retribusiPembeli = (nilai * tarifRetribusi).round();
    final diterima = nilai - retribusiNelayan;
    final dibayar = nilai + retribusiPembeli;
    return HitungHasil(
      nilaiLelang: nilai,
      retribusiNelayan: retribusiNelayan,
      retribusiPembeli: retribusiPembeli,
      diterimaNelayan: diterima,
      dibayarPembeli: dibayar,
    );
  }

  static String? validasiPembayaran({
    required MetodePembayaran? metode,
    required String? nomorReferensi,
    required DateTime? tanggalBayar,
    required DateTime now,
  }) {
    if (metode == null) return 'Metode pembayaran belum dipilih. Pilih Tunai atau Transfer untuk mencatat pembayaran lunas.';
    if (metode == MetodePembayaran.transfer && (nomorReferensi ?? '').length > 40) {
      return 'Nomor referensi terlalu panjang. Gunakan maksimal 40 karakter.';
    }
    if (tanggalBayar == null) return 'Tanggal bayar belum dipilih. Pilih tanggal bayar pada formulir pembayaran.';
    if (dateOnly(tanggalBayar).isAfter(dateOnly(now))) {
      return 'Tanggal bayar melewati hari ini. Pilih tanggal bayar hari ini atau sebelumnya.';
    }
    return null;
  }

  static bool masukPeriode(DateTime tanggal, PeriodeLaporan periode, DateTime now) {
    final d = dateOnly(tanggal);
    switch (periode) {
      case PeriodeLaporan.semua:
        return true;
      case PeriodeLaporan.bulanIni:
        return d.year == now.year && d.month == now.month;
      case PeriodeLaporan.tigaPuluhHari:
        final mulai = dateOnly(now).subtract(const Duration(days: 29));
        return !d.isBefore(mulai) && !d.isAfter(dateOnly(now));
    }
  }

  static LaporanData hitungLaporan({
    required List<HasilLelang> hasil,
    required List<Lot> lots,
    required List<Nelayan> nelayan,
    required PeriodeLaporan periode,
    required DateTime now,
  }) {
    final lotById = {for (final l in lots) l.id!: l};
    final nelayanById = {for (final n in nelayan) n.id!: n};
    final agregat = <int, _Agregat>{};

    for (final h in hasil) {
      final lot = lotById[h.lotId];
      if (lot == null) continue;
      final lunas = lot.status == LotStatus.lunas;
      if (lunas) {
        final tanggal = h.tanggalBayar ?? h.closedAt;
        if (!masukPeriode(tanggal, periode, now)) continue;
      } else if (lot.status == LotStatus.menungguBayar) {
        if (!masukPeriode(h.closedAt, periode, now)) continue;
      } else {
        continue;
      }
      final a = agregat.putIfAbsent(lot.nelayanId, () => _Agregat());
      if (lunas) {
        a.diterimaBersih += h.diterimaNelayan;
        a.nilaiLelang += h.nilaiLelang;
        a.retribusiNelayan += h.retribusiNelayan;
        a.lotLunas += 1;
      } else {
        a.lotMenunggu += 1;
        a.belumDibayar += h.diterimaNelayan;
        a.menungguLotId ??= h.lotId;
      }
    }

    final baris = <BarisLaporan>[];
    var totalDiterima = 0;
    var totalLunas = 0;
    var totalMenunggu = 0;
    for (final entry in agregat.entries) {
      final n = nelayanById[entry.key];
      if (n == null) continue;
      final a = entry.value;
      totalDiterima += a.diterimaBersih;
      totalLunas += a.lotLunas;
      totalMenunggu += a.lotMenunggu;
      baris.add(BarisLaporan(
        nelayan: n,
        diterimaBersih: a.diterimaBersih,
        nilaiLelang: a.nilaiLelang,
        retribusiNelayan: a.retribusiNelayan,
        lotLunas: a.lotLunas,
        lotMenunggu: a.lotMenunggu,
        belumDibayar: a.belumDibayar,
        menungguLotId: a.menungguLotId,
      ));
    }
    baris.sort((x, y) {
      final cmp = y.diterimaBersih.compareTo(x.diterimaBersih);
      if (cmp != 0) return cmp;
      return x.nelayan.nama.compareTo(y.nelayan.nama);
    });
    return LaporanData(
      periode: periode,
      baris: baris,
      totalDiterimaBersih: totalDiterima,
      totalLotLunas: totalLunas,
      totalLotMenunggu: totalMenunggu,
    );
  }
}

class _Agregat {
  int diterimaBersih = 0;
  int nilaiLelang = 0;
  int retribusiNelayan = 0;
  int lotLunas = 0;
  int lotMenunggu = 0;
  int belumDibayar = 0;
  int? menungguLotId;
}
