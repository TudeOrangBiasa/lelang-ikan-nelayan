import 'package:sqflite/sqflite.dart';

import '../models/models.dart';
import '../utils/formatters.dart';
import 'app_database.dart';
import 'lelang_rules.dart';

/// Repository sqflite. Semua nominal dan status dihitung oleh [LelangRules]
/// atau disimpan apa adanya dari hasil layanan; widget tidak menghitung uang.
class LelangRepository {
  LelangRepository(this._appDb);

  final AppDatabase _appDb;
  Future<Database> get _db => _appDb.database;

  Future<bool> foreignKeysEnabled() => _appDb.foreignKeysEnabled();

  // ---------------------------------------------------------------------------
  // Mode Demo
  // ---------------------------------------------------------------------------

  Future<bool> demoModeEnabled() async {
    final db = await _db;
    final rows = await db.query(
      'app_settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [AppDatabase.demoModeKey],
      limit: 1,
    );
    if (rows.isEmpty) return true;
    return rows.first['value'] == '1';
  }

  /// Menyalakan Mode Demo. Seed relatif hari ini hanya dimuat bila belum ada
  /// lot demo satu pun; pemanggilan berulang tidak menggandakan data.
  Future<void> aktifkanModeDemo({DateTime? now}) async {
    final db = await _db;
    await db.transaction((txn) async {
      final demoLots = Sqflite.firstIntValue(
            await txn.rawQuery('SELECT COUNT(*) FROM lot WHERE is_demo = 1'),
          ) ??
          0;
      if (demoLots == 0) {
        await AppDatabase.seedDemoData(txn, now: now ?? DateTime.now());
      }
      await AppDatabase.writeDemoMode(txn, true);
    }, exclusive: true);
  }

  /// Mematikan Mode Demo dalam satu transaksi: hapus hasil, penawaran, dan lot
  /// demo; master demo yang masih dirujuk data non-demo diadopsi (is_demo=0),
  /// sisanya dihapus sesuai urutan foreign key.
  Future<void> matikanModeDemo() async {
    final db = await _db;
    await db.transaction((txn) async {
      final demoLotIds = (await txn.query('lot', columns: ['id'], where: 'is_demo = 1'))
          .map((row) => row['id'] as int)
          .toList();
      if (demoLotIds.isNotEmpty) {
        final placeholders = List.filled(demoLotIds.length, '?').join(',');
        await txn.delete('hasil_lelang', where: 'lotId IN ($placeholders)', whereArgs: demoLotIds);
        await txn.delete('penawaran', where: 'lotId IN ($placeholders)', whereArgs: demoLotIds);
        await txn.delete('lot', where: 'is_demo = 1');
      }
      // Kapal demo yang masih dipakai lot pengguna tetap ada dan menjadi milik data pengguna.
      await txn.rawUpdate('''
        UPDATE kapal SET is_demo = 0
        WHERE is_demo = 1 AND id IN (SELECT kapalId FROM lot WHERE kapalId IS NOT NULL)
      ''');
      await txn.rawDelete('DELETE FROM kapal WHERE is_demo = 1');
      // Nelayan demo yang masih dirujuk kapal atau lot pengguna dipertahankan.
      await txn.rawUpdate('''
        UPDATE nelayan SET is_demo = 0
        WHERE is_demo = 1
          AND (id IN (SELECT nelayanId FROM kapal) OR id IN (SELECT nelayanId FROM lot))
      ''');
      await txn.rawDelete('DELETE FROM nelayan WHERE is_demo = 1');
      // Jenis ikan demo yang masih dipakai lot pengguna dipertahankan.
      await txn.rawUpdate('''
        UPDATE jenis_ikan SET is_demo = 0
        WHERE is_demo = 1 AND id IN (SELECT jenisIkanId FROM lot)
      ''');
      await txn.rawDelete('DELETE FROM jenis_ikan WHERE is_demo = 1');
      await AppDatabase.writeDemoMode(txn, false);
    }, exclusive: true);
  }

  // ---------------------------------------------------------------------------
  // Nelayan
  // ---------------------------------------------------------------------------

  Future<List<Nelayan>> listNelayan() async {
    final db = await _db;
    final rows = await db.query('nelayan', orderBy: 'id ASC');
    return rows.map(Nelayan.fromMap).toList();
  }

  Future<Nelayan?> getNelayan(int id) async {
    final db = await _db;
    final rows = await db.query('nelayan', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Nelayan.fromMap(rows.first);
  }

  Future<int> tambahNelayan({required String nama, String? telepon, String? alamat}) async {
    final namaBersih = nama.trim();
    final teleponBersih = _nullableTrim(telepon);
    final alamatBersih = _nullableTrim(alamat);
    if (namaBersih.isEmpty) throw const AppException('Nama nelayan masih kosong. Isi nama nelayan, contoh: Budi Santoso.');
    if (namaBersih.length > 60) throw const AppException('Nama nelayan terlalu panjang. Gunakan maksimal 60 karakter.');
    if ((teleponBersih ?? '').length > 24) throw const AppException('Nomor telepon terlalu panjang. Gunakan maksimal 24 karakter.');
    if ((alamatBersih ?? '').length > 120) throw const AppException('Alamat terlalu panjang. Gunakan maksimal 120 karakter.');
    try {
      final db = await _db;
      return await db.insert('nelayan', {
        'nama': namaBersih,
        'telepon': teleponBersih,
        'alamat': alamatBersih,
        'createdAt': DateTime.now().toIso8601String(),
        'is_demo': 0,
      });
    } on DatabaseException {
      throw const AppException('Data nelayan belum tersimpan. Periksa isian formulir lalu coba simpan lagi.');
    }
  }

  Future<void> ubahNelayan(int id, {required String nama, String? telepon, String? alamat}) async {
    final namaBersih = nama.trim();
    final teleponBersih = _nullableTrim(telepon);
    final alamatBersih = _nullableTrim(alamat);
    if (namaBersih.isEmpty) throw const AppException('Nama nelayan masih kosong. Isi nama nelayan, contoh: Budi Santoso.');
    if (namaBersih.length > 60) throw const AppException('Nama nelayan terlalu panjang. Gunakan maksimal 60 karakter.');
    if ((teleponBersih ?? '').length > 24) throw const AppException('Nomor telepon terlalu panjang. Gunakan maksimal 24 karakter.');
    if ((alamatBersih ?? '').length > 120) throw const AppException('Alamat terlalu panjang. Gunakan maksimal 120 karakter.');
    try {
      final db = await _db;
      final count = await db.update(
        'nelayan',
        {'nama': namaBersih, 'telepon': teleponBersih, 'alamat': alamatBersih},
        where: 'id = ?',
        whereArgs: [id],
      );
      if (count == 0) throw const AppException('Data nelayan tidak ditemukan. Kembali ke tab Data lalu pilih nelayan dari daftar.');
    } on DatabaseException {
      throw const AppException('Perubahan data nelayan belum tersimpan. Periksa isian formulir lalu coba simpan lagi.');
    }
  }

  Future<void> hapusNelayan(int id) async {
    final db = await _db;
    final kapalCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM kapal WHERE nelayanId = ?', [id]),
        ) ??
        0;
    final lotCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM lot WHERE nelayanId = ?', [id]),
        ) ??
        0;
    if (kapalCount > 0 || lotCount > 0) {
      final bagian = <String>[
        if (kapalCount > 0) '$kapalCount kapal',
        if (lotCount > 0) '$lotCount lot',
      ];
      throw AppException(
        'Nelayan belum dapat dihapus karena masih memiliki ${bagian.join(' dan ')}. Hapus data terkait di tab Data terlebih dahulu.',
      );
    }
    try {
      await db.delete('nelayan', where: 'id = ?', whereArgs: [id]);
    } on DatabaseException {
      throw const AppException('Nelayan belum dapat dihapus karena masih berhubungan dengan data lain. Hapus data terkait terlebih dahulu.');
    }
  }

  // ---------------------------------------------------------------------------
  // Kapal
  // ---------------------------------------------------------------------------

  Future<List<Kapal>> listKapal() async {
    final db = await _db;
    final rows = await db.query('kapal', orderBy: 'id ASC');
    return rows.map(Kapal.fromMap).toList();
  }

  Future<Kapal?> getKapal(int id) async {
    final db = await _db;
    final rows = await db.query('kapal', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Kapal.fromMap(rows.first);
  }

  Future<int> tambahKapal({required int nelayanId, required String nama, String? nomorLambung}) async {
    final namaBersih = nama.trim();
    if (namaBersih.isEmpty) throw const AppException('Nama kapal masih kosong. Isi nama kapal, contoh: KM Sinar Bahari.');
    if (namaBersih.length > 80) throw const AppException('Nama kapal terlalu panjang. Gunakan maksimal 80 karakter.');
    final nomorBersih = _nullableTrim(nomorLambung);
    if ((nomorBersih ?? '').length > 40) {
      throw const AppException('Nomor lambung terlalu panjang. Gunakan maksimal 40 karakter.');
    }
    final db = await _db;
    final pemilik = await db.query('nelayan', where: 'id = ?', whereArgs: [nelayanId], limit: 1);
    if (pemilik.isEmpty) throw const AppException('Nelayan pemilik kapal tidak ditemukan. Pilih nelayan pemilik dari tab Data terlebih dahulu.');
    try {
      return await db.insert('kapal', {
        'nelayanId': nelayanId,
        'nama': namaBersih,
        'nomorLambung': nomorBersih,
        'createdAt': DateTime.now().toIso8601String(),
        'is_demo': 0,
      });
    } on DatabaseException {
      throw const AppException('Data kapal belum tersimpan. Periksa isian formulir lalu coba simpan lagi.');
    }
  }

  Future<void> ubahKapal(int id, {required int nelayanId, required String nama, String? nomorLambung}) async {
    final namaBersih = nama.trim();
    if (namaBersih.isEmpty) throw const AppException('Nama kapal masih kosong. Isi nama kapal, contoh: KM Sinar Bahari.');
    if (namaBersih.length > 80) throw const AppException('Nama kapal terlalu panjang. Gunakan maksimal 80 karakter.');
    final nomorBersih = _nullableTrim(nomorLambung);
    if ((nomorBersih ?? '').length > 40) {
      throw const AppException('Nomor lambung terlalu panjang. Gunakan maksimal 40 karakter.');
    }
    final db = await _db;
    final existingRows = await db.query('kapal', where: 'id = ?', whereArgs: [id], limit: 1);
    if (existingRows.isEmpty) throw const AppException('Data kapal tidak ditemukan. Kembali ke tab Data lalu pilih kapal dari daftar.');
    final existing = Kapal.fromMap(existingRows.first);
    if (existing.nelayanId != nelayanId) {
      final lotCount = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM lot WHERE kapalId = ?', [id]),
          ) ??
          0;
      if (lotCount > 0) {
        throw AppException(
          'Pemilik kapal tidak dapat diubah karena kapal sudah dipakai $lotCount lot. Pilih kembali pemilik awal untuk menyimpan perubahan.',
        );
      }
      final pemilikBaru =
          await db.query('nelayan', where: 'id = ?', whereArgs: [nelayanId], limit: 1);
      if (pemilikBaru.isEmpty) throw const AppException('Nelayan pemilik kapal tidak ditemukan. Pilih nelayan pemilik dari tab Data terlebih dahulu.');
    }
    try {
      await db.update(
        'kapal',
        {'nelayanId': nelayanId, 'nama': namaBersih, 'nomorLambung': nomorBersih},
        where: 'id = ?',
        whereArgs: [id],
      );
    } on DatabaseException {
      throw const AppException('Perubahan data kapal belum tersimpan. Periksa isian formulir lalu coba simpan lagi.');
    }
  }

  Future<void> hapusKapal(int id) async {
    final db = await _db;
    final lotCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM lot WHERE kapalId = ?', [id]),
        ) ??
        0;
    if (lotCount > 0) {
      throw AppException('Kapal belum dapat dihapus karena sudah dipakai $lotCount lot. Hapus lot terkait terlebih dahulu.');
    }
    try {
      await db.delete('kapal', where: 'id = ?', whereArgs: [id]);
    } on DatabaseException {
      throw const AppException('Kapal belum dapat dihapus karena masih berhubungan dengan data lain. Hapus data terkait terlebih dahulu.');
    }
  }

  Future<int> jumlahLotKapal(int kapalId) async {
    final db = await _db;
    return Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM lot WHERE kapalId = ?', [kapalId]),
        ) ??
        0;
  }

  // ---------------------------------------------------------------------------
  // Jenis ikan
  // ---------------------------------------------------------------------------

  Future<List<JenisIkan>> listJenisIkan() async {
    final db = await _db;
    final rows = await db.query('jenis_ikan', orderBy: 'id ASC');
    return rows.map(JenisIkan.fromMap).toList();
  }

  Future<JenisIkan?> getJenisIkan(int id) async {
    final db = await _db;
    final rows = await db.query('jenis_ikan', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return JenisIkan.fromMap(rows.first);
  }

  Future<void> _pastikanNamaJenisUnik(DatabaseExecutor db, String nama, {int? kecualiId}) async {
    final rows = await db.rawQuery(
      'SELECT id FROM jenis_ikan WHERE nama = ? COLLATE NOCASE AND id != ? LIMIT 1',
      [nama, kecualiId ?? -1],
    );
    if (rows.isNotEmpty) throw const AppException('Nama jenis ikan sudah terdaftar. Gunakan nama jenis ikan yang berbeda.');
  }

  Future<int> tambahJenisIkan({required String nama, required int hargaAwalPerKg}) async {
    final namaBersih = nama.trim();
    if (namaBersih.isEmpty) throw const AppException('Nama jenis ikan masih kosong. Isi nama jenis ikan, contoh: Tongkol.');
    if (namaBersih.length > 40) throw const AppException('Nama jenis ikan terlalu panjang. Gunakan maksimal 40 karakter.');
    if (hargaAwalPerKg <= 0) throw const AppException('Harga awal per kg masih kosong atau nol. Isi harga di atas 0, contoh: 20.000.');
    final db = await _db;
    await _pastikanNamaJenisUnik(db, namaBersih);
    try {
      return await db.insert('jenis_ikan', {
        'nama': namaBersih,
        'hargaAwalPerKg': hargaAwalPerKg,
        'createdAt': DateTime.now().toIso8601String(),
        'is_demo': 0,
      });
    } on DatabaseException {
      throw const AppException('Nama jenis ikan sudah terdaftar. Gunakan nama jenis ikan yang berbeda.');
    }
  }

  Future<void> ubahJenisIkan(int id, {required String nama, required int hargaAwalPerKg}) async {
    final namaBersih = nama.trim();
    if (namaBersih.isEmpty) throw const AppException('Nama jenis ikan masih kosong. Isi nama jenis ikan, contoh: Tongkol.');
    if (namaBersih.length > 40) throw const AppException('Nama jenis ikan terlalu panjang. Gunakan maksimal 40 karakter.');
    if (hargaAwalPerKg <= 0) throw const AppException('Harga awal per kg masih kosong atau nol. Isi harga di atas 0, contoh: 20.000.');
    final db = await _db;
    await _pastikanNamaJenisUnik(db, namaBersih, kecualiId: id);
    try {
      final count = await db.update(
        'jenis_ikan',
        {'nama': namaBersih, 'hargaAwalPerKg': hargaAwalPerKg},
        where: 'id = ?',
        whereArgs: [id],
      );
      if (count == 0) throw const AppException('Data jenis ikan tidak ditemukan. Kembali ke tab Data lalu pilih jenis ikan dari daftar.');
    } on DatabaseException {
      throw const AppException('Nama jenis ikan sudah terdaftar. Gunakan nama jenis ikan yang berbeda.');
    }
  }

  Future<void> hapusJenisIkan(int id) async {
    final db = await _db;
    final lotCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM lot WHERE jenisIkanId = ?', [id]),
        ) ??
        0;
    if (lotCount > 0) {
      throw AppException('Jenis ikan belum dapat dihapus karena sudah dipakai $lotCount lot. Hapus lot terkait terlebih dahulu.');
    }
    try {
      await db.delete('jenis_ikan', where: 'id = ?', whereArgs: [id]);
    } on DatabaseException {
      throw const AppException('Jenis ikan belum dapat dihapus karena masih berhubungan dengan data lain. Hapus data terkait terlebih dahulu.');
    }
  }

  // ---------------------------------------------------------------------------
  // Lot
  // ---------------------------------------------------------------------------

  Future<List<LotView>> listLotViews({DateTime? now}) async {
    final db = await _db;
    await _tutupKedaluwarsa(db, now: now ?? DateTime.now());
    final lotRows = await db.query('lot', orderBy: 'createdAt DESC, id DESC');
    final nelayanRows = await db.query('nelayan');
    final kapalRows = await db.query('kapal');
    final jenisRows = await db.query('jenis_ikan');
    final bidRows = await db.query('penawaran');

    final nelayanById = {
      for (final row in nelayanRows) row['id'] as int: Nelayan.fromMap(row),
    };
    final kapalById = {
      for (final row in kapalRows) row['id'] as int: Kapal.fromMap(row),
    };
    final jenisById = {
      for (final row in jenisRows) row['id'] as int: JenisIkan.fromMap(row),
    };
    final bidByLot = <int, List<Penawaran>>{};
    for (final row in bidRows) {
      final bid = Penawaran.fromMap(row);
      bidByLot.putIfAbsent(bid.lotId, () => []).add(bid);
    }

    final result = <LotView>[];
    for (final row in lotRows) {
      final lot = Lot.fromMap(row);
      final nelayan = nelayanById[lot.nelayanId];
      final jenis = jenisById[lot.jenisIkanId];
      if (nelayan == null || jenis == null) continue;
      final bids = bidByLot[lot.id] ?? const <Penawaran>[];
      var tertinggi = 0;
      DateTime? terbaru;
      for (final bid in bids) {
        if (bid.hargaPerKg > tertinggi) tertinggi = bid.hargaPerKg;
        if (terbaru == null || bid.createdAt.isAfter(terbaru)) terbaru = bid.createdAt;
      }
      result.add(LotView(
        lot: lot,
        nelayan: nelayan,
        kapal: lot.kapalId == null ? null : kapalById[lot.kapalId],
        jenis: jenis,
        penawaranCount: bids.length,
        highestBid: bids.isEmpty ? null : tertinggi,
        latestBidAt: terbaru,
      ));
    }
    // Urut aktivitas terbaru: penawaran terakhir, waktu tutup, atau waktu catat.
    DateTime aktivitas(LotView v) => v.latestBidAt ?? v.lot.closedAt ?? v.lot.createdAt;
    result.sort((a, b) {
      final cmp = aktivitas(b).compareTo(aktivitas(a));
      if (cmp != 0) return cmp;
      return (b.lot.id ?? 0).compareTo(a.lot.id ?? 0);
    });
    return result;
  }

  Future<Lot?> getLot(int id, {DateTime? now}) async {
    final db = await _db;
    await _tutupKedaluwarsa(db, now: now ?? DateTime.now(), lotId: id);
    final rows = await db.query('lot', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Lot.fromMap(rows.first);
  }

  Future<List<Penawaran>> listPenawaran({DateTime? now}) async {
    final db = await _db;
    await _tutupKedaluwarsa(db, now: now ?? DateTime.now());
    final rows = await db.query('penawaran', orderBy: 'createdAt DESC, id DESC');
    return rows.map(Penawaran.fromMap).toList();
  }

  Future<List<HasilLelang>> listHasilLelang({DateTime? now}) async {
    final db = await _db;
    await _tutupKedaluwarsa(db, now: now ?? DateTime.now());
    final rows = await db.query('hasil_lelang', orderBy: 'id ASC');
    return rows.map(HasilLelang.fromMap).toList();
  }

  /// Menutup semua lot Berlangsung yang sudah mencapai batas waktu. Idempotent:
  /// lot yang sudah ditutup tidak lagi berstatus Berlangsung sehingga dilewati.
  Future<int> tutupLelangKedaluwarsa({DateTime? now}) async {
    final db = await _db;
    return _tutupKedaluwarsa(db, now: now ?? DateTime.now());
  }

  Future<int> _tutupKedaluwarsa(Database db, {required DateTime now, int? lotId}) async {
    return db.transaction((txn) async {
      final rows = await txn.query(
        'lot',
        where: lotId == null ? 'status = ?' : 'id = ? AND status = ?',
        whereArgs: lotId == null
            ? [LotStatus.lelangBerlangsung.dbValue]
            : [lotId, LotStatus.lelangBerlangsung.dbValue],
      );
      var ditutup = 0;
      for (final row in rows) {
        final lot = Lot.fromMap(row);
        final batas = lot.berakhirPada;
        if (batas == null || !LelangRules.sudahBerakhir(berakhirPada: batas, now: now)) continue;
        final (berubah, _) = await _finalisasiPenutupan(txn, lot, closedAt: batas);
        if (berubah) ditutup += 1;
      }
      return ditutup;
    }, exclusive: true);
  }

  /// Menyelesaikan satu lot Berlangsung di dalam transaksi yang sudah dimiliki
  /// pemanggil. Update bersyarat status membuat penutupan ganda menjadi no-op.
  Future<(bool, HasilLelang?)> _finalisasiPenutupan(
    DatabaseExecutor txn,
    Lot lot, {
    required DateTime closedAt,
  }) async {
    final lotId = lot.id!;
    final bidRows = await txn.query('penawaran', where: 'lotId = ?', whereArgs: [lotId]);
    final bids = bidRows.map(Penawaran.fromMap).toList();
    final winner = LelangRules.pemenangDari(bids);
    final statusBaru = LelangRules.statusPenutupan(bids);

    if (statusBaru == LotStatus.tidakTerjual || winner == null) {
      final diubah = await txn.update(
        'lot',
        {'status': LotStatus.tidakTerjual.dbValue, 'closedAt': closedAt.toIso8601String()},
        where: 'id = ? AND status = ?',
        whereArgs: [lotId, LotStatus.lelangBerlangsung.dbValue],
      );
      return (diubah == 1, null);
    }

    final existingRows =
        await txn.query('hasil_lelang', where: 'lotId = ?', whereArgs: [lotId], limit: 1);
    if (existingRows.isNotEmpty) {
      final diubah = await txn.update(
        'lot',
        {'status': LotStatus.menungguBayar.dbValue, 'closedAt': existingRows.first['closedAt']},
        where: 'id = ? AND status = ?',
        whereArgs: [lotId, LotStatus.lelangBerlangsung.dbValue],
      );
      return (diubah == 1, HasilLelang.fromMap(existingRows.first));
    }

    final diubah = await txn.update(
      'lot',
      {'status': LotStatus.menungguBayar.dbValue, 'closedAt': closedAt.toIso8601String()},
      where: 'id = ? AND status = ?',
      whereArgs: [lotId, LotStatus.lelangBerlangsung.dbValue],
    );
    if (diubah != 1) {
      final fallback =
          await txn.query('hasil_lelang', where: 'lotId = ?', whereArgs: [lotId], limit: 1);
      return (false, fallback.isEmpty ? null : HasilLelang.fromMap(fallback.first));
    }

    final hitung = LelangRules.hitungHasil(
      hargaMenangPerKg: winner.hargaPerKg,
      beratKg: lot.beratKg,
    );
    final hasilId = await txn.insert('hasil_lelang', {
      'lotId': lotId,
      'penawaranMenangId': winner.id,
      'namaPemenang': winner.namaPembeli,
      'hargaMenangPerKg': winner.hargaPerKg,
      'beratKgSnapshot': lot.beratKg,
      'nilaiLelang': hitung.nilaiLelang,
      'retribusiNelayan': hitung.retribusiNelayan,
      'retribusiPembeli': hitung.retribusiPembeli,
      'diterimaNelayan': hitung.diterimaNelayan,
      'dibayarPembeli': hitung.dibayarPembeli,
      'metodePembayaran': null,
      'nomorReferensi': null,
      'tanggalBayar': null,
      'closedAt': closedAt.toIso8601String(),
      'paidAt': null,
    });
    return (
      true,
      HasilLelang(
        id: hasilId,
        lotId: lotId,
        penawaranMenangId: winner.id!,
        namaPemenang: winner.namaPembeli,
        hargaMenangPerKg: winner.hargaPerKg,
        beratKgSnapshot: lot.beratKg,
        nilaiLelang: hitung.nilaiLelang,
        retribusiNelayan: hitung.retribusiNelayan,
        retribusiPembeli: hitung.retribusiPembeli,
        diterimaNelayan: hitung.diterimaNelayan,
        dibayarPembeli: hitung.dibayarPembeli,
        closedAt: closedAt,
      ),
    );
  }

  Future<HasilLelang?> getHasilLelangByLot(int lotId) async {
    final db = await _db;
    final rows = await db.query('hasil_lelang', where: 'lotId = ?', whereArgs: [lotId], limit: 1);
    if (rows.isEmpty) return null;
    return HasilLelang.fromMap(rows.first);
  }

  Future<void> _validasiLotForm(DatabaseExecutor db, LotFormData data) async {
    if (data.beratKg <= 0 || data.beratKg.isNaN || data.beratKg.isInfinite) {
      throw const AppException('Berat lot masih kosong atau nol. Isi berat di atas 0 kg, contoh: 100.');
    }
    final catatan = data.catatan?.trim();
    if (catatan != null && catatan.length > 120) {
      throw const AppException('Catatan terlalu panjang. Gunakan maksimal 120 karakter.');
    }
    final nelayan = await db.query('nelayan', where: 'id = ?', whereArgs: [data.nelayanId], limit: 1);
    if (nelayan.isEmpty) throw const AppException('Nelayan belum dipilih. Pilih nelayan pada formulir lot terlebih dahulu.');
    final jenis = await db.query('jenis_ikan', where: 'id = ?', whereArgs: [data.jenisIkanId], limit: 1);
    if (jenis.isEmpty) throw const AppException('Jenis ikan belum dipilih. Pilih jenis ikan pada formulir lot terlebih dahulu.');
    if (data.kapalId != null) {
      final kapal = await db.query('kapal', where: 'id = ?', whereArgs: [data.kapalId], limit: 1);
      if (kapal.isEmpty) throw const AppException('Kapal terpilih tidak ditemukan. Pilih ulang kapal milik nelayan terpilih.');
      if ((kapal.first['nelayanId'] as int) != data.nelayanId) {
        throw const AppException('Kapal yang dipilih bukan milik nelayan tersebut. Pilih kapal milik nelayan terpilih.');
      }
    }
  }

  Future<int> tambahLot(LotFormData data) async {
    final db = await _db;
    await _validasiLotForm(db, data);
    final jenisRows =
        await db.query('jenis_ikan', where: 'id = ?', whereArgs: [data.jenisIkanId], limit: 1);
    final jenis = JenisIkan.fromMap(jenisRows.first);
    final catatan = _nullableTrim(data.catatan);
    try {
      return await db.insert('lot', {
        'nelayanId': data.nelayanId,
        'kapalId': data.kapalId,
        'jenisIkanId': data.jenisIkanId,
        'beratKg': data.beratKg,
        'tanggalTangkap': data.tanggalTangkap.toIso8601String(),
        'catatan': catatan,
        'hargaAwalPerKgSnapshot': jenis.hargaAwalPerKg,
        'status': LotStatus.siapLelang.dbValue,
        'createdAt': DateTime.now().toIso8601String(),
        'closedAt': null,
        'berakhirPada': null,
        'is_demo': 0,
      });
    } on DatabaseException {
      throw const AppException('Lot belum tersimpan. Periksa kembali nelayan, kapal, dan jenis ikan terpilih lalu coba simpan lagi.');
    }
  }

  /// Mengubah lot hanya saat Siap Lelang, di dalam satu transaksi.
  Future<void> ubahLot(int id, LotFormData data) async {
    final db = await _db;
    await db.transaction((txn) async {
      final rows = await txn.query('lot', where: 'id = ?', whereArgs: [id], limit: 1);
      if (rows.isEmpty) throw const AppException('Lot tidak ditemukan. Kembali ke Daftar Lot lalu pilih lot dari daftar.');
      final existing = Lot.fromMap(rows.first);
      if (existing.status != LotStatus.siapLelang) {
        throw AppException(
          'Lot belum dapat diubah karena statusnya ${existing.status.label}. Ubah lot hanya untuk lot berstatus Siap Lelang.',
        );
      }
      await _validasiLotForm(txn, data);
      var snapshot = existing.hargaAwalPerKgSnapshot;
      if (data.jenisIkanId != existing.jenisIkanId) {
        final jenisRows = await txn.query(
          'jenis_ikan',
          where: 'id = ?',
          whereArgs: [data.jenisIkanId],
          limit: 1,
        );
        snapshot = JenisIkan.fromMap(jenisRows.first).hargaAwalPerKg;
      }
      try {
        await txn.update(
          'lot',
          {
            'nelayanId': data.nelayanId,
            'kapalId': data.kapalId,
            'jenisIkanId': data.jenisIkanId,
            'beratKg': data.beratKg,
            'tanggalTangkap': data.tanggalTangkap.toIso8601String(),
            'catatan': _nullableTrim(data.catatan),
            'hargaAwalPerKgSnapshot': snapshot,
          },
          where: 'id = ? AND status = ?',
          whereArgs: [id, LotStatus.siapLelang.dbValue],
        );
      } on DatabaseException {
        throw const AppException('Perubahan lot belum tersimpan. Periksa kembali nelayan, kapal, dan jenis ikan terpilih lalu coba simpan lagi.');
      }
    }, exclusive: true);
  }

  /// Menghapus lot hanya saat Siap Lelang; jejak lelang status lain dilindungi.
  Future<void> hapusLot(int id) async {
    final db = await _db;
    await db.transaction((txn) async {
      final rows = await txn.query('lot', where: 'id = ?', whereArgs: [id], limit: 1);
      if (rows.isEmpty) throw const AppException('Lot tidak ditemukan. Kembali ke Daftar Lot lalu pilih lot dari daftar.');
      final existing = Lot.fromMap(rows.first);
      if (existing.status != LotStatus.siapLelang) {
        throw AppException(
          'Lot belum dapat dihapus karena statusnya ${existing.status.label}. Hapus lot hanya untuk lot berstatus Siap Lelang.',
        );
      }
      try {
        final dihapus = await txn.delete(
          'lot',
          where: 'id = ? AND status = ?',
          whereArgs: [id, LotStatus.siapLelang.dbValue],
        );
        if (dihapus != 1) {
          throw const AppException('Lot belum dapat dihapus karena status lot bukan Siap Lelang. Hapus lot hanya untuk lot berstatus Siap Lelang.');
        }
      } on DatabaseException {
        throw const AppException('Lot belum terhapus karena masih memiliki data terkait. Periksa kembali data penawaran lot ini terlebih dahulu.');
      }
    }, exclusive: true);
  }

  /// Membuka lelang dan mencatat batas waktu dalam satu transaksi. Lot yang
  /// sudah pernah dibuka ditolak sehingga tidak dapat diperpanjang.
  Future<void> bukaLelang(int lotId, {DateTime? now}) async {
    final db = await _db;
    final waktuBuka = now ?? DateTime.now();
    await db.transaction((txn) async {
      final rows = await txn.query('lot', where: 'id = ?', whereArgs: [lotId], limit: 1);
      if (rows.isEmpty) throw const AppException('Lot tidak ditemukan. Kembali ke Daftar Lot lalu pilih lot dari daftar.');
      final lot = Lot.fromMap(rows.first);
      if (lot.status != LotStatus.siapLelang) {
        if (lot.status == LotStatus.lelangBerlangsung) {
          throw const AppException('Lelang untuk lot ini sudah dibuka dan tidak dapat diperpanjang. Catat penawaran pada lelang yang berjalan ini.');
        }
        throw const AppException('Lelang belum dapat dibuka karena status lot bukan Siap Lelang. Buka lelang hanya untuk lot berstatus Siap Lelang.');
      }
      final diubah = await txn.update(
        'lot',
        {
          'status': LotStatus.lelangBerlangsung.dbValue,
          'berakhirPada': LelangRules.waktuBerakhirDari(waktuBuka).toIso8601String(),
        },
        where: 'id = ? AND status = ?',
        whereArgs: [lotId, LotStatus.siapLelang.dbValue],
      );
      if (diubah != 1) {
        throw const AppException('Lelang belum dapat dibuka karena status lot bukan Siap Lelang. Buka lelang hanya untuk lot berstatus Siap Lelang.');
      }
    }, exclusive: true);
  }

  Future<int> tambahPenawaran({
    required int lotId,
    required String namaPembeli,
    required int? hargaPerKg,
    DateTime? now,
  }) async {
    final db = await _db;
    final sekarang = now ?? DateTime.now();
    final (penawaranId, pesan) = await db.transaction<(int?, String?)>((txn) async {
      final lotRows = await txn.query('lot', where: 'id = ?', whereArgs: [lotId], limit: 1);
      if (lotRows.isEmpty) return (null, 'Lot tidak ditemukan. Kembali ke Daftar Lot lalu pilih lot dari daftar.');
      final lot = Lot.fromMap(lotRows.first);
      final bidRows = await txn.query('penawaran', where: 'lotId = ?', whereArgs: [lotId]);
      final bids = bidRows.map(Penawaran.fromMap).toList();
      int? tertinggi;
      for (final bid in bids) {
        if (tertinggi == null || bid.hargaPerKg > tertinggi) tertinggi = bid.hargaPerKg;
      }
      final pesan = LelangRules.validasiPenawaran(
        status: lot.status,
        namaPembeli: namaPembeli,
        hargaPerKg: hargaPerKg,
        hargaAwalPerKg: lot.hargaAwalPerKgSnapshot,
        hargaTertinggi: tertinggi,
        berakhirPada: lot.berakhirPada,
        now: sekarang,
      );
      if (pesan != null) {
        // Penawaran terlambat tetap menutup lot pada transaksi yang sama agar
        // keadaan akhir konsisten, lalu pesan penolakan dilempar sesudah commit.
        if (lot.status == LotStatus.lelangBerlangsung &&
            lot.berakhirPada != null &&
            LelangRules.sudahBerakhir(berakhirPada: lot.berakhirPada!, now: sekarang)) {
          await _finalisasiPenutupan(txn, lot, closedAt: lot.berakhirPada!);
        }
        return (null, pesan);
      }
      final id = await txn.insert('penawaran', {
        'lotId': lotId,
        'namaPembeli': namaPembeli.trim(),
        'hargaPerKg': hargaPerKg,
        'createdAt': sekarang.toIso8601String(),
      });
      return (id, null);
    }, exclusive: true);
    if (pesan != null) throw AppException(pesan);
    return penawaranId!;
  }

  /// Menutup lelang dalam satu transaksi atomik: update status Lot dan insert
  /// HasilLelang. Tanpa penawaran, lot menjadi Tidak Terjual dan hasil null.
  Future<HasilLelang?> tutupLelang(int lotId, {DateTime? now}) async {
    final db = await _db;
    return db.transaction((txn) async {
      final lotRows = await txn.query('lot', where: 'id = ?', whereArgs: [lotId], limit: 1);
      if (lotRows.isEmpty) throw const AppException('Lot tidak ditemukan. Kembali ke Daftar Lot lalu pilih lot dari daftar.');
      final lot = Lot.fromMap(lotRows.first);
      if (lot.status != LotStatus.lelangBerlangsung) {
        throw const AppException('Lelang belum dapat ditutup karena status lot bukan Lelang Berlangsung. Tutup lelang yang sedang berlangsung dari detail lot.');
      }
      final (_, hasil) = await _finalisasiPenutupan(txn, lot, closedAt: now ?? DateTime.now());
      return hasil;
    }, exclusive: true);
  }

  /// Mencatat pelunasan penuh. Tidak dapat diubah sesudah tersimpan.
  Future<HasilLelang> catatPembayaran({
    required int lotId,
    required MetodePembayaran? metode,
    String? nomorReferensi,
    required DateTime? tanggalBayar,
  }) async {
    final db = await _db;
    return db.transaction((txn) async {
      final lotRows = await txn.query('lot', where: 'id = ?', whereArgs: [lotId], limit: 1);
      if (lotRows.isEmpty) throw const AppException('Lot tidak ditemukan. Kembali ke Daftar Lot lalu pilih lot dari daftar.');
      final lot = Lot.fromMap(lotRows.first);
      if (lot.status != LotStatus.menungguBayar) {
        throw const AppException('Pembayaran belum dapat dicatat karena status lot bukan Menunggu Bayar. Catat pembayaran dari Hasil Lelang.');
      }
      final hasilRows =
          await txn.query('hasil_lelang', where: 'lotId = ?', whereArgs: [lotId], limit: 1);
      if (hasilRows.isEmpty) {
        throw const AppException('Hasil lelang lot ini tidak ditemukan. Tutup lelang berpenawaran terlebih dahulu untuk membuat hasil lelang.');
      }
      final refBersih = _nullableTrim(nomorReferensi);
      final now = DateTime.now();
      final pesan = LelangRules.validasiPembayaran(
        metode: metode,
        nomorReferensi: refBersih,
        tanggalBayar: tanggalBayar,
        now: now,
      );
      if (pesan != null) throw AppException(pesan);
      await txn.update(
        'hasil_lelang',
        {
          'metodePembayaran': metode!.dbValue,
          'nomorReferensi': refBersih,
          'tanggalBayar': tanggalBayar!.toIso8601String(),
          'paidAt': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [hasilRows.first['id']],
      );
      await txn.update(
        'lot',
        {'status': LotStatus.lunas.dbValue},
        where: 'id = ?',
        whereArgs: [lotId],
      );
      final updated = await txn.query('hasil_lelang', where: 'lotId = ?', whereArgs: [lotId], limit: 1);
      return HasilLelang.fromMap(updated.first);
    }, exclusive: true);
  }

  // ---------------------------------------------------------------------------
  // Laporan: hanya lot Lunas yang masuk total utama, Menunggu Bayar terpisah.
  // Agregasi JOIN ke lot dan GROUP BY nelayan sesuai PRD.
  // ---------------------------------------------------------------------------

  Future<LaporanData> laporan(PeriodeLaporan periode, {DateTime? now}) async {
    final db = await _db;
    final acuan = now ?? DateTime.now();
    await _tutupKedaluwarsa(db, now: acuan);
    final hariIni = dateOnly(acuan);
    late final String mulai;
    late final String selesai;
    switch (periode) {
      case PeriodeLaporan.semua:
        mulai = '0000-01-01';
        selesai = '9999-12-31';
      case PeriodeLaporan.bulanIni:
        mulai = _tanggalSql(DateTime(acuan.year, acuan.month, 1));
        selesai = _tanggalSql(DateTime(acuan.year, acuan.month + 1, 0));
      case PeriodeLaporan.tigaPuluhHari:
        mulai = _tanggalSql(hariIni.subtract(const Duration(days: 29)));
        selesai = _tanggalSql(hariIni);
    }
    final rows = await db.rawQuery('''
      SELECT
        n.id AS n_id,
        n.nama AS n_nama,
        n.telepon AS n_telepon,
        n.alamat AS n_alamat,
        n.createdAt AS n_createdAt,
        COALESCE(SUM(CASE WHEN l.status = 'lunas' THEN h.diterimaNelayan ELSE 0 END), 0) AS diterimaBersih,
        COALESCE(SUM(CASE WHEN l.status = 'lunas' THEN h.nilaiLelang ELSE 0 END), 0) AS nilaiLelang,
        COALESCE(SUM(CASE WHEN l.status = 'lunas' THEN h.retribusiNelayan ELSE 0 END), 0) AS retribusiNelayan,
        COALESCE(SUM(CASE WHEN l.status = 'lunas' THEN 1 ELSE 0 END), 0) AS lotLunas,
        COALESCE(SUM(CASE WHEN l.status = 'menunggu_bayar' THEN 1 ELSE 0 END), 0) AS lotMenunggu,
        COALESCE(SUM(CASE WHEN l.status = 'menunggu_bayar' THEN h.diterimaNelayan ELSE 0 END), 0) AS belumDibayar,
        MIN(CASE WHEN l.status = 'menunggu_bayar' THEN l.id END) AS menungguLotId
      FROM hasil_lelang h
      JOIN lot l ON l.id = h.lotId
      JOIN nelayan n ON n.id = l.nelayanId
      WHERE (
        l.status = 'lunas'
        AND substr(COALESCE(h.tanggalBayar, h.closedAt), 1, 10) BETWEEN ? AND ?
      ) OR (
        l.status = 'menunggu_bayar'
        AND substr(h.closedAt, 1, 10) BETWEEN ? AND ?
      )
      GROUP BY n.id, n.nama, n.telepon, n.alamat, n.createdAt
      HAVING lotLunas > 0 OR lotMenunggu > 0
      ORDER BY diterimaBersih DESC, n.nama COLLATE NOCASE ASC
    ''', [mulai, selesai, mulai, selesai]);

    final baris = <BarisLaporan>[];
    var totalDiterima = 0;
    var totalLunas = 0;
    var totalMenunggu = 0;
    for (final row in rows) {
      final nelayan = Nelayan(
        id: row['n_id'] as int,
        nama: row['n_nama'] as String,
        telepon: row['n_telepon'] as String?,
        alamat: row['n_alamat'] as String?,
        createdAt: DateTime.parse(row['n_createdAt'] as String),
      );
      final b = BarisLaporan(
        nelayan: nelayan,
        diterimaBersih: (row['diterimaBersih'] as num).toInt(),
        nilaiLelang: (row['nilaiLelang'] as num).toInt(),
        retribusiNelayan: (row['retribusiNelayan'] as num).toInt(),
        lotLunas: (row['lotLunas'] as num).toInt(),
        lotMenunggu: (row['lotMenunggu'] as num).toInt(),
        belumDibayar: (row['belumDibayar'] as num).toInt(),
        menungguLotId: (row['menungguLotId'] as num?)?.toInt(),
      );
      totalDiterima += b.diterimaBersih;
      totalLunas += b.lotLunas;
      totalMenunggu += b.lotMenunggu;
      baris.add(b);
    }
    return LaporanData(
      periode: periode,
      baris: baris,
      totalDiterimaBersih: totalDiterima,
      totalLotLunas: totalLunas,
      totalLotMenunggu: totalMenunggu,
    );
  }

  String? _nullableTrim(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  String _tanggalSql(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
