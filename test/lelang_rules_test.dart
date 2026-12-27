import 'package:flutter_test/flutter_test.dart';
import 'package:lelang_ikan_nelayan/models/models.dart';
import 'package:lelang_ikan_nelayan/services/lelang_rules.dart';
import 'package:lelang_ikan_nelayan/utils/formatters.dart';

Penawaran _bid(int id, int harga, {String nama = 'Pembeli', int menit = 0}) => Penawaran(
      id: id,
      lotId: 1,
      namaPembeli: nama,
      hargaPerKg: harga,
      createdAt: DateTime(2026, 12, 19, 9, menit),
    );

Lot _lot({
  required int id,
  required int nelayanId,
  required LotStatus status,
  double beratKg = 100,
  int hargaAwal = 20000,
}) =>
    Lot(
      id: id,
      nelayanId: nelayanId,
      jenisIkanId: 1,
      beratKg: beratKg,
      tanggalTangkap: DateTime(2026, 12, 19),
      hargaAwalPerKgSnapshot: hargaAwal,
      status: status,
      createdAt: DateTime(2026, 12, 19, 9),
      closedAt: status == LotStatus.siapLelang || status == LotStatus.lelangBerlangsung
          ? null
          : DateTime(2026, 12, 19, 10),
    );

HasilLelang _hasil({
  required int lotId,
  required int hargaMenang,
  required double berat,
  required LotStatus status,
  DateTime? tanggalBayar,
  DateTime? closedAt,
  String namaPemenang = 'Haji Mahmud',
}) {
  final h = LelangRules.hitungHasil(hargaMenangPerKg: hargaMenang, beratKg: berat);
  return HasilLelang(
    id: lotId,
    lotId: lotId,
    penawaranMenangId: 1,
    namaPemenang: namaPemenang,
    hargaMenangPerKg: hargaMenang,
    beratKgSnapshot: berat,
    nilaiLelang: h.nilaiLelang,
    retribusiNelayan: h.retribusiNelayan,
    retribusiPembeli: h.retribusiPembeli,
    diterimaNelayan: h.diterimaNelayan,
    dibayarPembeli: h.dibayarPembeli,
    metodePembayaran: status == LotStatus.lunas ? MetodePembayaran.tunai : null,
    tanggalBayar: tanggalBayar,
    closedAt: closedAt ?? DateTime(2026, 12, 19, 10),
    paidAt: status == LotStatus.lunas ? (tanggalBayar ?? DateTime(2026, 12, 19, 10)) : null,
  );
}

void main() {
  group('Aturan bisnis lelang murni', () {
    test('konstanta terkunci: kenaikan minimum Rp1.000 dan tarif retribusi 2,5 persen', () {
      expect(LelangRules.kenaikanMinimum, 1000);
      expect(LelangRules.tarifRetribusi, 0.025);
      expect(LelangRules.durasiLelang, const Duration(minutes: 10));
      expect(LelangRules.ambangPeringatan, const Duration(seconds: 60));
    });

    test('nilai dari berat dan harga per kg memakai pembulatan rupiah yang sama dengan nilai lelang', () {
      expect(LelangRules.nilaiDariBeratDanHargaPerKg(beratKg: 100, hargaPerKg: 20000), 2000000);
      expect(LelangRules.nilaiDariBeratDanHargaPerKg(beratKg: 12.5, hargaPerKg: 18000), 225000);
      expect(LelangRules.nilaiDariBeratDanHargaPerKg(beratKg: 3.3, hargaPerKg: 16667), 55001);
      expect(LelangRules.nilaiDariBeratDanHargaPerKg(beratKg: 91.453, hargaPerKg: 24000), 2194872);
      final hasil = LelangRules.hitungHasil(hargaMenangPerKg: 16667, beratKg: 3.3);
      expect(
        LelangRules.nilaiDariBeratDanHargaPerKg(beratKg: 3.3, hargaPerKg: 16667),
        hasil.nilaiLelang,
        reason: 'Estimasi awal dan nilai lelang harus satu sumber hitung',
      );
    });

    test('sisa waktu positif, tepat pada batas berakhir, dan sesudah berakhir', () {
      final batas = DateTime(2026, 12, 27, 10, 10);
      final sebelum = DateTime(2026, 12, 27, 10, 9, 30);
      expect(LelangRules.sisaWaktu(berakhirPada: batas, now: sebelum), const Duration(seconds: 30));
      expect(LelangRules.sudahBerakhir(berakhirPada: batas, now: sebelum), isFalse);

      final tepat = DateTime(2026, 12, 27, 10, 10);
      expect(LelangRules.sisaWaktu(berakhirPada: batas, now: tepat), Duration.zero);
      expect(LelangRules.sudahBerakhir(berakhirPada: batas, now: tepat), isTrue);

      final sesudah = DateTime(2026, 12, 27, 10, 10, 1);
      expect(LelangRules.sisaWaktu(berakhirPada: batas, now: sesudah), Duration.zero);
      expect(LelangRules.sudahBerakhir(berakhirPada: batas, now: sesudah), isTrue);
    });

    test('waktu berakhir memakai konstanta durasi dan format tidak pernah negatif', () {
      final buka = DateTime(2026, 12, 27, 10);
      expect(
        LelangRules.waktuBerakhirDari(buka),
        buka.add(LelangRules.durasiLelang),
      );
      expect(LelangRules.waktuBerakhirDari(buka), DateTime(2026, 12, 27, 10, 10));
      expect(formatSisaWaktu(LelangRules.durasiLelang), '10:00');
      expect(formatSisaWaktu(const Duration(seconds: 59)), '00:59');
      expect(formatSisaWaktu(Duration.zero), '00:00');
      expect(formatSisaWaktu(const Duration(seconds: -5)), '00:00');
    });

    test('penawaran pada atau sesudah batas berakhir ditolak dengan pesan lelang berakhir', () {
      final batas = DateTime(2026, 12, 27, 10, 10);
      for (final waktu in [batas, batas.add(const Duration(seconds: 1))]) {
        final pesan = LelangRules.validasiPenawaran(
          status: LotStatus.lelangBerlangsung,
          namaPembeli: 'Pak Ridwan',
          hargaPerKg: 20000,
          hargaAwalPerKg: 20000,
          hargaTertinggi: null,
          berakhirPada: batas,
          now: waktu,
        );
        expect(pesan, isNotNull);
        expect(pesan, contains('lelang sudah berakhir'));
      }
      expect(
        LelangRules.validasiPenawaran(
          status: LotStatus.lelangBerlangsung,
          namaPembeli: 'Pak Ridwan',
          hargaPerKg: 20000,
          hargaAwalPerKg: 20000,
          hargaTertinggi: null,
          berakhirPada: batas,
          now: batas.subtract(const Duration(seconds: 1)),
        ),
        isNull,
      );
    });

    test('contoh Tongkol 100 kg persis: 20.000 diterima, 21.000 diterima, 21.500 ditolak', () {
      const status = LotStatus.lelangBerlangsung;
      const hargaAwal = 20000;
      const berat = 100.0;

      // Penawaran pertama tepat harga awal diterima.
      expect(
        LelangRules.validasiPenawaran(
          status: status,
          namaPembeli: 'Pak Ridwan',
          hargaPerKg: 20000,
          hargaAwalPerKg: hargaAwal,
          hargaTertinggi: null,
        ),
        isNull,
      );
      // Penawaran kedua tepat Rp1.000 di atas tertinggi diterima.
      expect(
        LelangRules.validasiPenawaran(
          status: status,
          namaPembeli: 'Sari Wulandari',
          hargaPerKg: 21000,
          hargaAwalPerKg: hargaAwal,
          hargaTertinggi: 20000,
        ),
        isNull,
      );
      // Rp21.500 setelah tertinggi Rp21.000 ditolak dan menyebut minimum sah Rp22.000.
      final tolak = LelangRules.validasiPenawaran(
        status: status,
        namaPembeli: 'Haji Mahmud',
        hargaPerKg: 21500,
        hargaAwalPerKg: hargaAwal,
        hargaTertinggi: 21000,
      );
      expect(tolak, isNotNull);
      expect(tolak, contains('Rp22.000'));

      // Rp22.000 sesudah tertinggi Rp21.000 diterima.
      expect(
        LelangRules.validasiPenawaran(
          status: status,
          namaPembeli: 'Haji Mahmud',
          hargaPerKg: 22000,
          hargaAwalPerKg: hargaAwal,
          hargaTertinggi: 21000,
        ),
        isNull,
      );

      final hasil = LelangRules.hitungHasil(hargaMenangPerKg: 22000, beratKg: berat);
      expect(hasil.nilaiLelang, 2200000);
      expect(hasil.retribusiNelayan, 55000);
      expect(hasil.retribusiPembeli, 55000);
      expect(hasil.diterimaNelayan, 2145000);
      expect(hasil.dibayarPembeli, 2255000);
    });

    test('penawaran pertama di bawah harga awal ditolak, nama kosong dan harga nol ditolak', () {
      final tolak = LelangRules.validasiPenawaran(
        status: LotStatus.lelangBerlangsung,
        namaPembeli: 'Pak Ridwan',
        hargaPerKg: 19999,
        hargaAwalPerKg: 20000,
        hargaTertinggi: null,
      );
      expect(tolak, isNotNull);
      expect(tolak, contains('Rp20.000'));

      expect(
        LelangRules.validasiPenawaran(
          status: LotStatus.lelangBerlangsung,
          namaPembeli: '   ',
          hargaPerKg: 20000,
          hargaAwalPerKg: 20000,
          hargaTertinggi: null,
        ),
        isNotNull,
      );
      expect(
        LelangRules.validasiPenawaran(
          status: LotStatus.lelangBerlangsung,
          namaPembeli: 'Pak Ridwan',
          hargaPerKg: 0,
          hargaAwalPerKg: 20000,
          hargaTertinggi: null,
        ),
        isNotNull,
      );
    });

    test('kenaikan kurang dari Rp1.000 ditolak dan tepat Rp1.000 diterima', () {
      const bawah = LelangRules.kenaikanMinimum - 1;
      final tolak = LelangRules.validasiPenawaran(
        status: LotStatus.lelangBerlangsung,
        namaPembeli: 'Sari Wulandari',
        hargaPerKg: 21000 + bawah,
        hargaAwalPerKg: 20000,
        hargaTertinggi: 21000,
      );
      expect(tolak, isNotNull);
      expect(tolak, contains('Rp22.000'));
      expect(
        LelangRules.validasiPenawaran(
          status: LotStatus.lelangBerlangsung,
          namaPembeli: 'Sari Wulandari',
          hargaPerKg: 21000 + LelangRules.kenaikanMinimum,
          hargaAwalPerKg: 20000,
          hargaTertinggi: 21000,
        ),
        isNull,
      );
      expect(
        LelangRules.minimumPenawaran(hargaAwalPerKg: 20000, hargaTertinggi: null),
        20000,
      );
      expect(
        LelangRules.minimumPenawaran(hargaAwalPerKg: 20000, hargaTertinggi: 21000),
        22000,
      );
    });

    test('pemenang memakai harga tertinggi eksplisit dari urutan tampil mana pun', () {
      final penawaran = [
        _bid(1, 20000, nama: 'Pak Ridwan', menit: 38),
        _bid(2, 21000, nama: 'Sari Wulandari', menit: 42),
        _bid(3, 22000, nama: 'Haji Mahmud', menit: 44),
      ];
      // Urutan daftar terbaru dulu dan urutan acak sama-sama menghasilkan pemenang sama.
      expect(LelangRules.pemenangDari(penawaran.reversed.toList())?.hargaPerKg, 22000);
      final pemenang = LelangRules.pemenangDari(penawaran);
      expect(pemenang?.namaPembeli, 'Haji Mahmud');
      final hasil = LelangRules.hitungHasil(hargaMenangPerKg: pemenang!.hargaPerKg, beratKg: 100);
      expect(hasil.nilaiLelang, 2200000);
      expect(hasil.diterimaNelayan, 2145000);
      expect(hasil.dibayarPembeli, 2255000);
    });

    test('lot tanpa penawaran berakhir Tidak Terjual tanpa pemenang dan tanpa hasil', () {
      expect(LelangRules.statusPenutupan(const []), LotStatus.tidakTerjual);
      expect(LelangRules.pemenangDari(const []), isNull);
      expect(
        LelangRules.statusPenutupan([_bid(1, 20000)]),
        LotStatus.menungguBayar,
      );
    });

    test('penawaran ditolak pada semua status selain Lelang Berlangsung', () {
      for (final status in LotStatus.values.where((s) => s != LotStatus.lelangBerlangsung)) {
        final pesan = LelangRules.validasiPenawaran(
          status: status,
          namaPembeli: 'Pak Ridwan',
          hargaPerKg: 50000,
          hargaAwalPerKg: 20000,
          hargaTertinggi: null,
        );
        expect(pesan, isNotNull, reason: 'Status ${status.label} harus menolak penawaran');
        expect(pesan, contains('Lelang Berlangsung'));
      }
    });

    test('laporan hanya menjumlah Lunas pada total utama dan Menunggu Bayar terpisah', () {
      final budi = Nelayan(id: 1, nama: 'Budi Santoso', createdAt: DateTime(2026, 12, 15));
      final made = Nelayan(id: 2, nama: 'Made Wirawan', createdAt: DateTime(2026, 12, 15));
      final lots = [
        _lot(id: 1, nelayanId: 1, status: LotStatus.lunas, beratKg: 100),
        _lot(id: 2, nelayanId: 1, status: LotStatus.menungguBayar, beratKg: 100),
        _lot(id: 3, nelayanId: 2, status: LotStatus.lunas, beratKg: 160),
        _lot(id: 4, nelayanId: 2, status: LotStatus.tidakTerjual, beratKg: 80),
        _lot(id: 5, nelayanId: 1, status: LotStatus.lelangBerlangsung, beratKg: 100),
        _lot(id: 6, nelayanId: 1, status: LotStatus.siapLelang, beratKg: 80),
      ];
      final hasil = [
        _hasil(
          lotId: 1,
          hargaMenang: 22000,
          berat: 100,
          status: LotStatus.lunas,
          tanggalBayar: DateTime(2026, 12, 19, 9, 35),
        ),
        _hasil(
          lotId: 2,
          hargaMenang: 22000,
          berat: 100,
          status: LotStatus.menungguBayar,
          closedAt: DateTime(2026, 12, 18, 9, 44),
        ),
        _hasil(
          lotId: 3,
          hargaMenang: 23000,
          berat: 160,
          status: LotStatus.lunas,
          tanggalBayar: DateTime(2026, 12, 17, 10, 25),
        ),
      ];
      final laporan = LelangRules.hitungLaporan(
        hasil: hasil,
        lots: lots,
        nelayan: [budi, made],
        periode: PeriodeLaporan.semua,
        now: DateTime(2026, 12, 19, 9, 45),
      );
      // Total utama hanya Lunas: 2.145.000 + 3.588.000. Menunggu Bayar 2.145.000 tidak masuk.
      expect(laporan.totalDiterimaBersih, 5733000);
      expect(laporan.totalLotLunas, 2);
      expect(laporan.totalLotMenunggu, 1);
      expect(laporan.baris.length, 2);
      // Urut dari diterima bersih terbesar.
      expect(laporan.baris.first.nelayan.nama, 'Made Wirawan');
      expect(laporan.baris.first.diterimaBersih, 3588000);
      expect(laporan.baris.first.belumDibayar, 0);
      final barisBudi = laporan.baris.last;
      expect(barisBudi.diterimaBersih, 2145000);
      expect(barisBudi.lotLunas, 1);
      expect(barisBudi.lotMenunggu, 1);
      expect(barisBudi.belumDibayar, 2145000);
      expect(barisBudi.menungguLotId, 2);
    });

    test('periode laporan: Lunas memakai tanggalBayar, Menunggu Bayar memakai closedAt', () {
      final budi = Nelayan(id: 1, nama: 'Budi Santoso', createdAt: DateTime(2026, 12, 15));
      final made = Nelayan(id: 2, nama: 'Made Wirawan', createdAt: DateTime(2026, 12, 15));
      final lots = [
        _lot(id: 1, nelayanId: 1, status: LotStatus.lunas, beratKg: 100), // dibayar November
        _lot(id: 2, nelayanId: 1, status: LotStatus.menungguBayar, beratKg: 100), // ditutup Desember
        _lot(id: 3, nelayanId: 2, status: LotStatus.lunas, beratKg: 160), // dibayar Desember
      ];
      final hasil = [
        _hasil(
          lotId: 1,
          hargaMenang: 22000,
          berat: 100,
          status: LotStatus.lunas,
          tanggalBayar: DateTime(2026, 11, 30, 10),
        ),
        _hasil(
          lotId: 2,
          hargaMenang: 22000,
          berat: 100,
          status: LotStatus.menungguBayar,
          closedAt: DateTime(2026, 12, 18, 9, 44),
        ),
        _hasil(
          lotId: 3,
          hargaMenang: 23000,
          berat: 160,
          status: LotStatus.lunas,
          tanggalBayar: DateTime(2026, 12, 17, 10),
        ),
      ];
      final desember = LelangRules.hitungLaporan(
        hasil: hasil,
        lots: lots,
        nelayan: [budi, made],
        periode: PeriodeLaporan.bulanIni,
        now: DateTime(2026, 12, 19, 9, 45),
      );
      expect(desember.totalDiterimaBersih, 3588000);
      expect(desember.totalLotLunas, 1);
      expect(desember.totalLotMenunggu, 1);
      final barisBudi = desember.baris.firstWhere((b) => b.nelayan.id == 1);
      expect(barisBudi.lotLunas, 0);
      expect(barisBudi.diterimaBersih, 0);
      expect(barisBudi.belumDibayar, 2145000);
    });

    test('BR-9 pembulatan rupiah desimal konsisten dengan penjumlahan komponen', () {
      final h = LelangRules.hitungHasil(hargaMenangPerKg: 24000, beratKg: 91.453);
      // 24.000 x 91,453 = 2.194.872; retribusi 2,5 persen = 54.871,8 -> 54.872.
      expect(h.nilaiLelang, 2194872);
      expect(h.retribusiNelayan, 54872);
      expect(h.retribusiPembeli, 54872);
      expect(h.diterimaNelayan, 2140000);
      expect(h.dibayarPembeli, 2249744);
      expect(h.nilaiLelang - h.retribusiNelayan, h.diterimaNelayan);
      expect(h.nilaiLelang + h.retribusiPembeli, h.dibayarPembeli);

      final lain = LelangRules.hitungHasil(hargaMenangPerKg: 16667, beratKg: 3.3);
      // 16.667 x 3,3 = 55.001,1 -> 55.001; retribusi 1.375,025 -> 1.375.
      expect(lain.nilaiLelang, 55001);
      expect(lain.retribusiNelayan, 1375);
      expect(lain.retribusiPembeli, 1375);
      expect(lain.diterimaNelayan, 53626);
      expect(lain.dibayarPembeli, 56376);
    });

    test('validasi pembayaran: metode wajib, referensi maksimal 40, tanggal tidak masa depan', () {
      final now = DateTime(2026, 12, 19, 10);
      expect(
        LelangRules.validasiPembayaran(metode: null, nomorReferensi: null, tanggalBayar: now, now: now),
        isNotNull,
      );
      expect(
        LelangRules.validasiPembayaran(
          metode: MetodePembayaran.transfer,
          nomorReferensi: 'x' * 41,
          tanggalBayar: now,
          now: now,
        ),
        isNotNull,
      );
      expect(
        LelangRules.validasiPembayaran(
          metode: MetodePembayaran.tunai,
          nomorReferensi: null,
          tanggalBayar: DateTime(2026, 12, 20),
          now: now,
        ),
        isNotNull,
      );
      expect(
        LelangRules.validasiPembayaran(
          metode: MetodePembayaran.transfer,
          nomorReferensi: 'x' * 40,
          tanggalBayar: DateTime(2026, 12, 19),
          now: now,
        ),
        isNull,
      );
    });
  });
}
