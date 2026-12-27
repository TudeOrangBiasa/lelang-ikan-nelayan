import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' show Sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:lelang_ikan_nelayan/models/models.dart';
import 'package:lelang_ikan_nelayan/providers/providers.dart';
import 'package:lelang_ikan_nelayan/services/app_database.dart';
import 'package:lelang_ikan_nelayan/services/lelang_repository.dart';
import 'package:lelang_ikan_nelayan/services/lelang_rules.dart';

Future<AppDatabase> _openFreshApp([String? name]) async {
  final dbName = name ?? 'lifecycle_test_${DateTime.now().microsecondsSinceEpoch}.db';
  final dir = await getDatabasesPath();
  await deleteDatabase(p.join(dir, dbName));
  return AppDatabase(databaseName: dbName);
}

Future<void> _disposeApp(AppDatabase app) async {
  final name = app.databaseName;
  await app.close();
  final dir = await getDatabasesPath();
  await deleteDatabase(p.join(dir, name));
}

class _Master {
  _Master({
    required this.nelayanA,
    required this.nelayanB,
    required this.kapalA,
    required this.kapalB,
    required this.tongkol,
    required this.cakalang,
  });
  final int nelayanA;
  final int nelayanB;
  final int kapalA;
  final int kapalB;
  final int tongkol;
  final int cakalang;
}

Future<_Master> _buatMaster(LelangRepository repo) async {
  final nelayanA = await repo.tambahNelayan(nama: 'Nelayan A', alamat: 'Kedonganan');
  final nelayanB = await repo.tambahNelayan(nama: 'Nelayan B', alamat: 'Jimbaran');
  final kapalA = await repo.tambahKapal(nelayanId: nelayanA, nama: 'KM A');
  final kapalB = await repo.tambahKapal(nelayanId: nelayanB, nama: 'KM B');
  final tongkol = await repo.tambahJenisIkan(nama: 'Tongkol', hargaAwalPerKg: 20000);
  final cakalang = await repo.tambahJenisIkan(nama: 'Cakalang', hargaAwalPerKg: 18000);
  return _Master(
    nelayanA: nelayanA,
    nelayanB: nelayanB,
    kapalA: kapalA,
    kapalB: kapalB,
    tongkol: tongkol,
    cakalang: cakalang,
  );
}

Future<AppDatabase> _openKosong() async {
  final app = await _openFreshApp();
  await LelangRepository(app).matikanModeDemo();
  return app;
}

Future<int> _lotSiap(
  LelangRepository repo,
  _Master m, {
  double beratKg = 100,
  String? catatan,
}) =>
    repo.tambahLot(LotFormData(
      nelayanId: m.nelayanA,
      kapalId: m.kapalA,
      jenisIkanId: m.tongkol,
      beratKg: beratKg,
      tanggalTangkap: DateTime(2026, 12, 27),
      catatan: catatan,
    ));

Future<void> _paksaStatus(AppDatabase app, int lotId, LotStatus status) async {
  final db = await app.database;
  await db.update(
    'lot',
    {'status': status.dbValue},
    where: 'id = ?',
    whereArgs: [lotId],
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Buka lelang dan batas waktu', () {
    test('buka lelang mencatat berakhirPada dari konstanta durasi dan tidak dapat diperpanjang', () async {
      final app = await _openKosong();
      addTearDown(() => _disposeApp(app));
      final repo = LelangRepository(app);
      final m = await _buatMaster(repo);
      final lotId = await _lotSiap(repo, m);
      final buka = DateTime(2026, 12, 27, 10);

      await repo.bukaLelang(lotId, now: buka);
      final dibuka = (await repo.getLot(lotId, now: buka))!;
      expect(dibuka.status, LotStatus.lelangBerlangsung);
      expect(dibuka.berakhirPada, buka.add(LelangRules.durasiLelang));
      expect(dibuka.berakhirPada, DateTime(2026, 12, 27, 10, 10));

      await expectLater(
        repo.bukaLelang(lotId, now: buka.add(const Duration(minutes: 1))),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            contains('tidak dapat diperpanjang'),
          ),
        ),
      );
      final setelahTolak = (await repo.getLot(lotId, now: buka))!;
      expect(setelahTolak.status, LotStatus.lelangBerlangsung);
      expect(setelahTolak.berakhirPada, dibuka.berakhirPada);
    });

    test('penawaran pada atau sesudah batas ditolak dan lot langsung selesai konsisten', () async {
      final app = await _openKosong();
      addTearDown(() => _disposeApp(app));
      final repo = LelangRepository(app);
      final m = await _buatMaster(repo);
      final lotId = await _lotSiap(repo, m);
      final buka = DateTime(2026, 12, 27, 10);
      final batas = buka.add(LelangRules.durasiLelang);
      await repo.bukaLelang(lotId, now: buka);
      await repo.tambahPenawaran(
        lotId: lotId,
        namaPembeli: 'Pak Ridwan',
        hargaPerKg: 20000,
        now: buka.add(const Duration(minutes: 1)),
      );

      await expectLater(
        repo.tambahPenawaran(
          lotId: lotId,
          namaPembeli: 'Terlambat',
          hargaPerKg: 21000,
          now: batas,
        ),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            contains('lelang sudah berakhir'),
          ),
        ),
      );
      final lot = (await repo.getLot(lotId, now: batas))!;
      expect(lot.status, LotStatus.menungguBayar);
      expect(lot.closedAt, batas);
      final bids = await repo.listPenawaran(now: batas);
      expect(bids.where((b) => b.lotId == lotId).length, 1);
      expect(bids.singleWhere((b) => b.lotId == lotId).namaPembeli, 'Pak Ridwan');
      final hasil = await repo.listHasilLelang(now: batas);
      expect(hasil.where((h) => h.lotId == lotId).length, 1);
      expect(hasil.singleWhere((h) => h.lotId == lotId).nilaiLelang, 2000000);

      await expectLater(
        repo.tambahPenawaran(
          lotId: lotId,
          namaPembeli: 'Terlambat Lagi',
          hargaPerKg: 22000,
          now: batas.add(const Duration(seconds: 1)),
        ),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            contains('lelang sudah berakhir'),
          ),
        ),
      );
      expect((await repo.listPenawaran(now: batas.add(const Duration(seconds: 1)))).where((b) => b.lotId == lotId).length, 1);
    });

    test('penutupan otomatis dengan penawaran idempotent dan tidak menggandakan hasil', () async {
      final app = await _openKosong();
      addTearDown(() => _disposeApp(app));
      final repo = LelangRepository(app);
      final m = await _buatMaster(repo);
      final lotId = await _lotSiap(repo, m);
      final buka = DateTime(2026, 12, 27, 10);
      final batas = buka.add(LelangRules.durasiLelang);
      await repo.bukaLelang(lotId, now: buka);
      await repo.tambahPenawaran(
        lotId: lotId,
        namaPembeli: 'Pak Ridwan',
        hargaPerKg: 20000,
        now: buka.add(const Duration(minutes: 1)),
      );

      final rows = await repo.listLotViews(now: batas);
      final lotView = rows.singleWhere((v) => v.lot.id == lotId);
      expect(lotView.lot.status, LotStatus.menungguBayar);
      expect(lotView.lot.closedAt, batas);

      final hasilAwal = await repo.listHasilLelang(now: batas);
      expect(hasilAwal.where((h) => h.lotId == lotId).length, 1);
      final hasil = hasilAwal.singleWhere((h) => h.lotId == lotId);
      expect(hasil.namaPemenang, 'Pak Ridwan');
      expect(hasil.hargaMenangPerKg, 20000);
      expect(hasil.nilaiLelang, 2000000);
      expect(hasil.retribusiNelayan, 50000);
      expect(hasil.retribusiPembeli, 50000);
      expect(hasil.diterimaNelayan, 1950000);
      expect(hasil.dibayarPembeli, 2050000);
      expect(hasil.closedAt, batas);

      final ditutupLagi = await repo.tutupLelangKedaluwarsa(now: batas.add(const Duration(minutes: 5)));
      expect(ditutupLagi, 0);
      final rowsLagi = await repo.listLotViews(now: batas.add(const Duration(minutes: 5)));
      expect(rowsLagi.singleWhere((v) => v.lot.id == lotId).lot.status, LotStatus.menungguBayar);
      expect((await repo.listHasilLelang(now: batas)).where((h) => h.lotId == lotId).length, 1);
      final db = await app.database;
      expect(
        Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM hasil_lelang WHERE lotId = ?', [lotId])),
        1,
      );
    });

    test('penutupan otomatis tanpa penawaran menjadi Tidak Terjual tanpa hasil', () async {
      final app = await _openKosong();
      addTearDown(() => _disposeApp(app));
      final repo = LelangRepository(app);
      final m = await _buatMaster(repo);
      final lotId = await _lotSiap(repo, m);
      final buka = DateTime(2026, 12, 27, 10);
      final batas = buka.add(LelangRules.durasiLelang);
      await repo.bukaLelang(lotId, now: buka);

      final rows = await repo.listLotViews(now: batas.add(const Duration(seconds: 1)));
      final lot = rows.singleWhere((v) => v.lot.id == lotId).lot;
      expect(lot.status, LotStatus.tidakTerjual);
      expect(lot.closedAt, batas);
      expect((await repo.listHasilLelang(now: batas)).where((h) => h.lotId == lotId), isEmpty);
      expect(await repo.tutupLelangKedaluwarsa(now: batas.add(const Duration(minutes: 1))), 0);
      expect((await repo.getLot(lotId, now: batas))!.status, LotStatus.tidakTerjual);
    });

    test('penawaran dan kedaluwarsa yang berlomba berakhir pada satu keadaan konsisten', () async {
      final app = await _openKosong();
      addTearDown(() => _disposeApp(app));
      final repo = LelangRepository(app);
      final m = await _buatMaster(repo);
      final lotId = await _lotSiap(repo, m);
      final buka = DateTime(2026, 12, 27, 10);
      final batas = buka.add(LelangRules.durasiLelang);
      await repo.bukaLelang(lotId, now: buka);

      final bidFuture = repo
          .tambahPenawaran(
            lotId: lotId,
            namaPembeli: 'Pak Ridwan',
            hargaPerKg: 20000,
            now: batas.subtract(const Duration(seconds: 1)),
          )
          .then<Object?>((value) => value)
          .catchError((Object error) => error);
      final tutupFuture = repo.tutupLelangKedaluwarsa(now: batas).then<Object?>((value) => value);
      await Future.wait([bidFuture, tutupFuture]);

      final lot = (await repo.getLot(lotId, now: batas))!;
      final bids = (await repo.listPenawaran(now: batas)).where((b) => b.lotId == lotId).toList();
      final hasil = (await repo.listHasilLelang(now: batas)).where((h) => h.lotId == lotId).toList();
      if (lot.status == LotStatus.menungguBayar) {
        expect(bids, hasLength(1));
        expect(hasil, hasLength(1));
        expect(hasil.single.nilaiLelang, 2000000);
      } else {
        expect(lot.status, LotStatus.tidakTerjual);
        expect(bids, isEmpty);
        expect(hasil, isEmpty);
      }
      expect(await repo.tutupLelangKedaluwarsa(now: batas.add(const Duration(minutes: 1))), 0);
      expect((await repo.listHasilLelang(now: batas)).where((h) => h.lotId == lotId).length, hasil.length);
    });
  });

  group('CRUD lot dengan pengaman lifecycle', () {
    test('ubah lot Siap mengganti field dan snapshot jenis baru, kapal salah pemilik ditolak', () async {
      final app = await _openKosong();
      addTearDown(() => _disposeApp(app));
      final repo = LelangRepository(app);
      final m = await _buatMaster(repo);
      final lotId = await _lotSiap(repo, m, catatan: 'Catatan lama');
      final tanggal = DateTime(2026, 12, 26);

      await repo.ubahLot(
        lotId,
        LotFormData(
          nelayanId: m.nelayanB,
          kapalId: null,
          jenisIkanId: m.cakalang,
          beratKg: 80,
          tanggalTangkap: tanggal,
          catatan: 'Catatan baru',
        ),
      );
      final diubah = (await repo.getLot(lotId, now: DateTime(2026, 12, 27, 10)))!;
      expect(diubah.nelayanId, m.nelayanB);
      expect(diubah.kapalId, isNull);
      expect(diubah.jenisIkanId, m.cakalang);
      expect(diubah.beratKg, 80);
      expect(diubah.tanggalTangkap, tanggal);
      expect(diubah.catatan, 'Catatan baru');
      expect(diubah.hargaAwalPerKgSnapshot, 18000);
      expect(diubah.status, LotStatus.siapLelang);
      expect(diubah.berakhirPada, isNull);

      final lotLain = await _lotSiap(repo, m);
      await expectLater(
        repo.ubahLot(
          lotLain,
          LotFormData(
            nelayanId: m.nelayanB,
            kapalId: m.kapalA,
            jenisIkanId: m.cakalang,
            beratKg: 90,
            tanggalTangkap: tanggal,
          ),
        ),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            contains('bukan milik nelayan'),
          ),
        ),
      );
      final tetap = (await repo.getLot(lotLain, now: DateTime(2026, 12, 27, 10)))!;
      expect(tetap.nelayanId, m.nelayanA);
      expect(tetap.kapalId, m.kapalA);
      expect(tetap.beratKg, 100);
      expect(tetap.hargaAwalPerKgSnapshot, 20000);
    });

    test('ubah lot ditolak pada Berlangsung, Menunggu Bayar, Lunas, dan Tidak Terjual', () async {
      final app = await _openKosong();
      addTearDown(() => _disposeApp(app));
      final repo = LelangRepository(app);
      final m = await _buatMaster(repo);
      for (final status in [
        LotStatus.lelangBerlangsung,
        LotStatus.menungguBayar,
        LotStatus.lunas,
        LotStatus.tidakTerjual,
      ]) {
        final lotId = await _lotSiap(repo, m);
        await _paksaStatus(app, lotId, status);
        await expectLater(
          repo.ubahLot(
            lotId,
            LotFormData(
              nelayanId: m.nelayanB,
              kapalId: m.kapalB,
              jenisIkanId: m.cakalang,
              beratKg: 70,
              tanggalTangkap: DateTime(2026, 12, 27),
            ),
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.message,
              'message',
              allOf(contains('Siap Lelang'), contains(status.label)),
            ),
          ),
          reason: 'Ubah harus ditolak untuk ${status.label}',
        );
        final tetap = (await repo.getLot(lotId, now: DateTime(2026, 12, 27, 10)))!;
        expect(tetap.status, status);
        expect(tetap.beratKg, 100);
        expect(tetap.hargaAwalPerKgSnapshot, 20000);
      }
    });

    test('hapus lot berhasil hanya pada Siap Lelang', () async {
      final app = await _openKosong();
      addTearDown(() => _disposeApp(app));
      final repo = LelangRepository(app);
      final m = await _buatMaster(repo);
      final lotId = await _lotSiap(repo, m);
      final sisa = await _lotSiap(repo, m);

      await repo.hapusLot(lotId);
      expect(await repo.getLot(lotId, now: DateTime(2026, 12, 27, 10)), isNull);
      expect(await repo.getLot(sisa, now: DateTime(2026, 12, 27, 10)), isNotNull);
      final db = await app.database;
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM lot WHERE id = ?', [lotId])), 0);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM lot')), 1);
    });

    test('hapus lot ditolak pada Berlangsung, Menunggu Bayar, Lunas, dan Tidak Terjual', () async {
      final app = await _openKosong();
      addTearDown(() => _disposeApp(app));
      final repo = LelangRepository(app);
      final m = await _buatMaster(repo);
      for (final status in [
        LotStatus.lelangBerlangsung,
        LotStatus.menungguBayar,
        LotStatus.lunas,
        LotStatus.tidakTerjual,
      ]) {
        final lotId = await _lotSiap(repo, m);
        await _paksaStatus(app, lotId, status);
        await expectLater(
          repo.hapusLot(lotId),
          throwsA(
            isA<AppException>().having(
              (e) => e.message,
              'message',
              allOf(contains('Siap Lelang'), contains(status.label)),
            ),
          ),
          reason: 'Hapus harus ditolak untuk ${status.label}',
        );
        final tetap = await repo.getLot(lotId, now: DateTime(2026, 12, 27, 10));
        expect(tetap, isNotNull);
        expect(tetap!.status, status);
      }
    });

    test('daftar, ring, dan laporan segar lewat provider sesudah ubah dan hapus', () async {
      final app = await _openKosong();
      addTearDown(() => _disposeApp(app));
      final repo = LelangRepository(app);
      final m = await _buatMaster(repo);
      final lotId = await _lotSiap(repo, m);
      final container = ProviderContainer(overrides: [appDatabaseProvider.overrideWithValue(app)]);
      addTearDown(container.dispose);

      var rows = await container.read(lotListProvider.future);
      expect(rows, hasLength(1));
      expect(rows.single.jenis.nama, 'Tongkol');
      expect(rows.single.lot.hargaAwalPerKgSnapshot, 20000);
      expect((await container.read(laporanProvider.future)).totalLotLunas, 0);

      await repo.ubahLot(
        lotId,
        LotFormData(
          nelayanId: m.nelayanA,
          kapalId: m.kapalA,
          jenisIkanId: m.cakalang,
          beratKg: 80,
          tanggalTangkap: DateTime(2026, 12, 27),
          catatan: 'Sesudah ubah',
        ),
      );
      container.read(dataRevisionProvider.notifier).bump();
      rows = await container.read(lotListProvider.future);
      expect(rows, hasLength(1));
      expect(rows.single.jenis.nama, 'Cakalang');
      expect(rows.single.lot.beratKg, 80);
      expect(rows.single.lot.hargaAwalPerKgSnapshot, 18000);
      expect(rows.single.lot.catatan, 'Sesudah ubah');
      expect((await container.read(laporanProvider.future)).totalDiterimaBersih, 0);

      await repo.hapusLot(lotId);
      container.read(dataRevisionProvider.notifier).bump();
      rows = await container.read(lotListProvider.future);
      expect(rows, isEmpty);
      expect((await container.read(laporanProvider.future)).baris, isEmpty);
    });
  });
}
