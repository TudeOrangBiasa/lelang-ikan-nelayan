import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';
import 'lelang_rules.dart';

/// Database sqflite lokal. Versi skema eksplisit, foreign key aktif pada
/// setiap koneksi, onCreate membuat skema lalu mengisi seed demo relatif
/// terhadap hari pemuatan, dan onUpgrade memigrasikan data versi lama.
class AppDatabase {
  AppDatabase({this.databaseName = 'lelang_ikan_nelayan.db'});

  static const int schemaVersion = 3;
  static const String demoModeKey = 'demo_mode';
  static final DateTime legacySeedAnchor = DateTime(2026, 12, 19);

  final String databaseName;
  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    final path = p.join(dir, databaseName);
    return openDatabase(
      path,
      version: schemaVersion,
      onConfigure: (db) async {
        // Wajib pada setiap koneksi agar foreign key SQLite benar-benar menolak relasi yatim.
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await createSchema(db);
        await seedDemoData(db, now: DateTime.now());
        await writeDemoMode(db, true);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await upgradeV1ToV2(db, now: DateTime.now());
        }
        if (oldVersion < 3) {
          await upgradeV2ToV3(db);
        }
      },
    );
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Future<bool> foreignKeysEnabled() async {
    final rows = await (await database).rawQuery('PRAGMA foreign_keys');
    return rows.isNotEmpty && (rows.first.values.first as int) == 1;
  }

  static Future<void> writeDemoMode(DatabaseExecutor db, bool enabled) async {
    await db.insert(
      'app_settings',
      {'key': demoModeKey, 'value': enabled ? '1' : '0'},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<void> createSchema(DatabaseExecutor db) async {
    final batch = db.batch();
    batch.execute('''
      CREATE TABLE nelayan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        telepon TEXT,
        alamat TEXT,
        createdAt TEXT NOT NULL,
        is_demo INTEGER NOT NULL DEFAULT 0
      )
    ''');
    batch.execute('''
      CREATE TABLE kapal (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nelayanId INTEGER NOT NULL,
        nama TEXT NOT NULL,
        nomorLambung TEXT,
        createdAt TEXT NOT NULL,
        is_demo INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (nelayanId) REFERENCES nelayan (id) ON DELETE RESTRICT ON UPDATE RESTRICT
      )
    ''');
    batch.execute('''
      CREATE TABLE jenis_ikan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        hargaAwalPerKg INTEGER NOT NULL CHECK (hargaAwalPerKg > 0),
        createdAt TEXT NOT NULL,
        is_demo INTEGER NOT NULL DEFAULT 0
      )
    ''');
    batch.execute('''
      CREATE UNIQUE INDEX idx_jenis_ikan_nama_unik
      ON jenis_ikan (nama COLLATE NOCASE)
    ''');
    batch.execute('''
      CREATE TABLE lot (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nelayanId INTEGER NOT NULL,
        kapalId INTEGER,
        jenisIkanId INTEGER NOT NULL,
        beratKg REAL NOT NULL CHECK (beratKg > 0),
        tanggalTangkap TEXT NOT NULL,
        catatan TEXT,
        hargaAwalPerKgSnapshot INTEGER NOT NULL CHECK (hargaAwalPerKgSnapshot > 0),
        status TEXT NOT NULL CHECK (status IN ('siap_lelang','lelang_berlangsung','menunggu_bayar','lunas','tidak_terjual')),
        createdAt TEXT NOT NULL,
        closedAt TEXT,
        berakhirPada TEXT,
        is_demo INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (nelayanId) REFERENCES nelayan (id) ON DELETE RESTRICT ON UPDATE RESTRICT,
        FOREIGN KEY (kapalId) REFERENCES kapal (id) ON DELETE RESTRICT ON UPDATE RESTRICT,
        FOREIGN KEY (jenisIkanId) REFERENCES jenis_ikan (id) ON DELETE RESTRICT ON UPDATE RESTRICT
      )
    ''');
    batch.execute('''
      CREATE TABLE penawaran (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        lotId INTEGER NOT NULL,
        namaPembeli TEXT NOT NULL,
        hargaPerKg INTEGER NOT NULL CHECK (hargaPerKg > 0),
        createdAt TEXT NOT NULL,
        FOREIGN KEY (lotId) REFERENCES lot (id) ON DELETE RESTRICT ON UPDATE RESTRICT
      )
    ''');
    batch.execute('''
      CREATE TABLE hasil_lelang (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        lotId INTEGER NOT NULL UNIQUE,
        penawaranMenangId INTEGER NOT NULL,
        namaPemenang TEXT NOT NULL,
        hargaMenangPerKg INTEGER NOT NULL CHECK (hargaMenangPerKg > 0),
        beratKgSnapshot REAL NOT NULL CHECK (beratKgSnapshot > 0),
        nilaiLelang INTEGER NOT NULL,
        retribusiNelayan INTEGER NOT NULL,
        retribusiPembeli INTEGER NOT NULL,
        diterimaNelayan INTEGER NOT NULL,
        dibayarPembeli INTEGER NOT NULL,
        metodePembayaran TEXT CHECK (metodePembayaran IN ('tunai','transfer')),
        nomorReferensi TEXT,
        tanggalBayar TEXT,
        closedAt TEXT NOT NULL,
        paidAt TEXT,
        FOREIGN KEY (lotId) REFERENCES lot (id) ON DELETE RESTRICT ON UPDATE RESTRICT,
        FOREIGN KEY (penawaranMenangId) REFERENCES penawaran (id) ON DELETE RESTRICT ON UPDATE RESTRICT
      )
    ''');
    batch.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
    batch.execute('CREATE INDEX idx_kapal_nelayanId ON kapal (nelayanId)');
    batch.execute('CREATE INDEX idx_lot_nelayanId ON lot (nelayanId)');
    batch.execute('CREATE INDEX idx_lot_kapalId ON lot (kapalId)');
    batch.execute('CREATE INDEX idx_lot_jenisIkanId ON lot (jenisIkanId)');
    batch.execute('CREATE INDEX idx_penawaran_lotId ON penawaran (lotId)');
    await batch.commit(noResult: true);
  }

  // ---------------------------------------------------------------------------
  // Fingerprint seed lama dan migrasi v1 ke v2
  // ---------------------------------------------------------------------------

  static const List<String> legacyNelayanCreatedAt = [
    '2026-12-15T08:00:00.000',
    '2026-12-15T08:01:00.000',
    '2026-12-15T08:02:00.000',
    '2026-12-15T08:03:00.000',
  ];

  static const List<String> legacyKapalCreatedAt = [
    '2026-12-15T08:10:00.000',
    '2026-12-15T08:11:00.000',
    '2026-12-15T08:12:00.000',
    '2026-12-15T08:13:00.000',
  ];

  static const List<String> legacyJenisCreatedAt = [
    '2026-12-15T08:20:00.000',
    '2026-12-15T08:21:00.000',
    '2026-12-15T08:22:00.000',
    '2026-12-15T08:23:00.000',
  ];

  static const List<String> legacyLotCreatedAt = [
    '2026-12-19T09:36:00.000',
    '2026-12-19T09:38:00.000',
    '2026-12-19T09:20:00.000',
    '2026-12-19T09:10:00.000',
    '2026-12-18T09:36:00.000',
    '2026-12-17T10:05:00.000',
    '2026-12-17T08:15:00.000',
  ];

  static DateTime dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

  static int legacySeedShiftDays(DateTime upgradeDay) =>
      dateOnly(upgradeDay).difference(dateOnly(legacySeedAnchor)).inDays;

  /// Menggeser satu timestamp ISO dengan delta hari yang sama tanpa mengubah jam.
  static String shiftLegacySeedTimestamp(String iso, int days) {
    final d = DateTime.parse(iso);
    final shifted = d.isUtc
        ? DateTime.utc(d.year, d.month, d.day + days, d.hour, d.minute, d.second, d.millisecond, d.microsecond)
        : DateTime(d.year, d.month, d.day + days, d.hour, d.minute, d.second, d.millisecond, d.microsecond);
    return shifted.toIso8601String();
  }

  static Future<void> _markLegacySeedRows(DatabaseExecutor db) async {
    Future<void> mark(String table, List<String> stamps) async {
      final placeholders = List.filled(stamps.length, '?').join(',');
      await db.update(table, {'is_demo': 1}, where: 'createdAt IN ($placeholders)', whereArgs: stamps);
    }

    await mark('nelayan', legacyNelayanCreatedAt);
    await mark('kapal', legacyKapalCreatedAt);
    await mark('jenis_ikan', legacyJenisCreatedAt);
    await mark('lot', legacyLotCreatedAt);
  }

  static String? _shiftNullable(Object? value, int days) =>
      value == null ? null : shiftLegacySeedTimestamp(value as String, days);

  /// Dipanggil di dalam transaksi onUpgrade sqflite.
  static Future<void> upgradeV1ToV2(DatabaseExecutor db, {required DateTime now}) async {
    for (final table in ['nelayan', 'kapal', 'jenis_ikan', 'lot']) {
      await db.execute('ALTER TABLE $table ADD COLUMN is_demo INTEGER NOT NULL DEFAULT 0');
    }
    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
    await _markLegacySeedRows(db);
    final delta = legacySeedShiftDays(now);
    if (delta != 0) {
      for (final table in ['nelayan', 'kapal', 'jenis_ikan']) {
        final rows = await db.query(table, where: 'is_demo = 1');
        for (final row in rows) {
          await db.update(
            table,
            {'createdAt': shiftLegacySeedTimestamp(row['createdAt'] as String, delta)},
            where: 'id = ?',
            whereArgs: [row['id']],
          );
        }
      }
      final lotRows = await db.query('lot', where: 'is_demo = 1');
      final demoLotIds = <int>[];
      for (final row in lotRows) {
        final lotId = row['id'] as int;
        demoLotIds.add(lotId);
        await db.update(
          'lot',
          {
            'createdAt': shiftLegacySeedTimestamp(row['createdAt'] as String, delta),
            'tanggalTangkap': shiftLegacySeedTimestamp(row['tanggalTangkap'] as String, delta),
            'closedAt': _shiftNullable(row['closedAt'], delta),
          },
          where: 'id = ?',
          whereArgs: [lotId],
        );
      }
      if (demoLotIds.isNotEmpty) {
        final placeholders = List.filled(demoLotIds.length, '?').join(',');
        final bidRows = await db.query('penawaran', where: 'lotId IN ($placeholders)', whereArgs: demoLotIds);
        for (final row in bidRows) {
          await db.update(
            'penawaran',
            {'createdAt': shiftLegacySeedTimestamp(row['createdAt'] as String, delta)},
            where: 'id = ?',
            whereArgs: [row['id']],
          );
        }
        final hasilRows = await db.query('hasil_lelang', where: 'lotId IN ($placeholders)', whereArgs: demoLotIds);
        for (final row in hasilRows) {
          await db.update(
            'hasil_lelang',
            {
              'closedAt': shiftLegacySeedTimestamp(row['closedAt'] as String, delta),
              'tanggalBayar': _shiftNullable(row['tanggalBayar'], delta),
              'paidAt': _shiftNullable(row['paidAt'], delta),
            },
            where: 'id = ?',
            whereArgs: [row['id']],
          );
        }
      }
    }
    await writeDemoMode(db, true);
  }

  /// Migrasi skema v2 ke v3: kolom batas waktu lelang. Lot yang masih
  /// Berlangsung tanpa batas waktu mendapat createdAt + durasi lelang.
  static Future<void> upgradeV2ToV3(DatabaseExecutor db) async {
    await db.execute('ALTER TABLE lot ADD COLUMN berakhirPada TEXT');
    final rows = await db.query(
      'lot',
      columns: ['id', 'createdAt'],
      where: 'status = ? AND berakhirPada IS NULL',
      whereArgs: [LotStatus.lelangBerlangsung.dbValue],
    );
    for (final row in rows) {
      final createdAt = DateTime.parse(row['createdAt'] as String);
      await db.update(
        'lot',
        {'berakhirPada': LelangRules.waktuBerakhirDari(createdAt).toIso8601String()},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Seed demo relatif terhadap hari pemuatan
  // ---------------------------------------------------------------------------

  static Future<void> seedDemoData(DatabaseExecutor db, {DateTime? now}) async {
    final existingDemoLots = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM lot WHERE is_demo = 1'),
        ) ??
        0;
    if (existingDemoLots > 0) return;

    final seedTime = now ?? DateTime.now();
    final anchor = dateOnly(seedTime);
    DateTime at(int daysAgo, int hour, int minute) =>
        DateTime(anchor.year, anchor.month, anchor.day - daysAgo, hour, minute);

    Future<int> ensureNelayan(Map<String, Object?> values) async {
      final rows = await db.query(
        'nelayan',
        columns: ['id'],
        where: 'nama = ?',
        whereArgs: [values['nama']],
        orderBy: 'is_demo DESC, id ASC',
        limit: 1,
      );
      if (rows.isNotEmpty) return rows.first['id'] as int;
      return db.insert('nelayan', {...values, 'is_demo': 1});
    }

    Future<int> ensureKapal(Map<String, Object?> values) async {
      final rows = await db.query(
        'kapal',
        columns: ['id'],
        where: 'nama = ? AND nelayanId = ?',
        whereArgs: [values['nama'], values['nelayanId']],
        orderBy: 'is_demo DESC, id ASC',
        limit: 1,
      );
      if (rows.isNotEmpty) return rows.first['id'] as int;
      return db.insert('kapal', {...values, 'is_demo': 1});
    }

    Future<int> ensureJenis(Map<String, Object?> values) async {
      final rows = await db.query(
        'jenis_ikan',
        columns: ['id'],
        where: 'nama = ? COLLATE NOCASE',
        whereArgs: [values['nama']],
        orderBy: 'is_demo DESC, id ASC',
        limit: 1,
      );
      if (rows.isNotEmpty) return rows.first['id'] as int;
      return db.insert('jenis_ikan', {...values, 'is_demo': 1});
    }

    final n1 = await ensureNelayan({
      'nama': 'Budi Santoso',
      'telepon': null,
      'alamat': 'Kedonganan',
      'createdAt': at(4, 8, 0).toIso8601String(),
    });
    final n2 = await ensureNelayan({
      'nama': 'Made Wirawan',
      'telepon': null,
      'alamat': 'Jimbaran',
      'createdAt': at(4, 8, 1).toIso8601String(),
    });
    final n3 = await ensureNelayan({
      'nama': 'Ketut Sumerta',
      'telepon': null,
      'alamat': 'Kedonganan',
      'createdAt': at(4, 8, 2).toIso8601String(),
    });
    final n4 = await ensureNelayan({
      'nama': 'Wayan Sudana',
      'telepon': null,
      'alamat': 'Pejeng',
      'createdAt': at(4, 8, 3).toIso8601String(),
    });

    final k1 = await ensureKapal({
      'nelayanId': n1,
      'nama': 'KM Sinar Bahari',
      'nomorLambung': 'BL 102',
      'createdAt': at(4, 8, 10).toIso8601String(),
    });
    final k2 = await ensureKapal({
      'nelayanId': n2,
      'nama': 'KM Segara Jaya',
      'nomorLambung': 'BL 118',
      'createdAt': at(4, 8, 11).toIso8601String(),
    });
    final k3 = await ensureKapal({
      'nelayanId': n3,
      'nama': 'KM Mina Lestari',
      'nomorLambung': 'BL 126',
      'createdAt': at(4, 8, 12).toIso8601String(),
    });
    final k4 = await ensureKapal({
      'nelayanId': n4,
      'nama': 'KM Segara Biru',
      'nomorLambung': 'BL 133',
      'createdAt': at(4, 8, 13).toIso8601String(),
    });

    final j1 = await ensureJenis({
      'nama': 'Tongkol',
      'hargaAwalPerKg': 20000,
      'createdAt': at(4, 8, 20).toIso8601String(),
    });
    final j2 = await ensureJenis({
      'nama': 'Cakalang',
      'hargaAwalPerKg': 18000,
      'createdAt': at(4, 8, 21).toIso8601String(),
    });
    final j3 = await ensureJenis({
      'nama': 'Layang',
      'hargaAwalPerKg': 15000,
      'createdAt': at(4, 8, 22).toIso8601String(),
    });
    final j4 = await ensureJenis({
      'nama': 'Selar',
      'hargaAwalPerKg': 12000,
      'createdAt': at(4, 8, 23).toIso8601String(),
    });

    Future<int> lot({
      required int nelayanId,
      required int? kapalId,
      required int jenisIkanId,
      required double beratKg,
      required DateTime tanggalTangkap,
      String? catatan,
      required int hargaAwal,
      required String status,
      required DateTime createdAt,
      DateTime? closedAt,
      DateTime? berakhirPada,
    }) =>
        db.insert('lot', {
          'nelayanId': nelayanId,
          'kapalId': kapalId,
          'jenisIkanId': jenisIkanId,
          'beratKg': beratKg,
          'tanggalTangkap': tanggalTangkap.toIso8601String(),
          'catatan': catatan,
          'hargaAwalPerKgSnapshot': hargaAwal,
          'status': status,
          'createdAt': createdAt.toIso8601String(),
          'closedAt': closedAt?.toIso8601String(),
          'berakhirPada': berakhirPada?.toIso8601String(),
          'is_demo': 1,
        });

    Future<int> bid(int lotId, String nama, int harga, DateTime at) => db.insert('penawaran', {
          'lotId': lotId,
          'namaPembeli': nama,
          'hargaPerKg': harga,
          'createdAt': at.toIso8601String(),
        });

    Future<void> hasil({
      required int lotId,
      required int penawaranMenangId,
      required String namaPemenang,
      required int hargaMenangPerKg,
      required double beratKg,
      required int nilaiLelang,
      required int retribusiNelayan,
      required int retribusiPembeli,
      required int diterimaNelayan,
      required int dibayarPembeli,
      String? metodePembayaran,
      String? nomorReferensi,
      DateTime? tanggalBayar,
      required DateTime closedAt,
      DateTime? paidAt,
    }) =>
        db.insert('hasil_lelang', {
          'lotId': lotId,
          'penawaranMenangId': penawaranMenangId,
          'namaPemenang': namaPemenang,
          'hargaMenangPerKg': hargaMenangPerKg,
          'beratKgSnapshot': beratKg,
          'nilaiLelang': nilaiLelang,
          'retribusiNelayan': retribusiNelayan,
          'retribusiPembeli': retribusiPembeli,
          'diterimaNelayan': diterimaNelayan,
          'dibayarPembeli': dibayarPembeli,
          'metodePembayaran': metodePembayaran,
          'nomorReferensi': nomorReferensi,
          'tanggalBayar': tanggalBayar?.toIso8601String(),
          'closedAt': closedAt.toIso8601String(),
          'paidAt': paidAt?.toIso8601String(),
        });

    // 1. Tongkol 100 kg, Lelang Berlangsung: dibuka 2 menit sebelum seed,
    // berakhir 8 menit sesudah seed sehingga hitung mundur langsung hidup.
    final waktuBuka = seedTime.subtract(const Duration(minutes: 2));
    final batasLelang = LelangRules.waktuBerakhirDari(waktuBuka);
    final lot1 = await lot(
      nelayanId: n1,
      kapalId: k1,
      jenisIkanId: j1,
      beratKg: 100,
      tanggalTangkap: anchor,
      catatan: 'Hasil tangkapan pagi',
      hargaAwal: 20000,
      status: 'lelang_berlangsung',
      createdAt: waktuBuka,
      berakhirPada: batasLelang,
    );
    await bid(lot1, 'Pak Ridwan', 20000, waktuBuka.add(const Duration(seconds: 30)));
    await bid(lot1, 'Sari Wulandari', 21000, waktuBuka.add(const Duration(seconds: 90)));

    // 2. Cakalang 80 kg, Siap Lelang, dibuat hari ini.
    await lot(
      nelayanId: n2,
      kapalId: k2,
      jenisIkanId: j2,
      beratKg: 80,
      tanggalTangkap: anchor,
      hargaAwal: 18000,
      status: 'siap_lelang',
      createdAt: at(0, 9, 38),
    );

    // 3. Layang 45 kg, Lunas tunai hari ini.
    final lot3 = await lot(
      nelayanId: n3,
      kapalId: k3,
      jenisIkanId: j3,
      beratKg: 45,
      tanggalTangkap: anchor,
      catatan: 'Tangkapan pagi',
      hargaAwal: 15000,
      status: 'lunas',
      createdAt: at(0, 9, 20),
      closedAt: at(0, 9, 30),
    );
    await bid(lot3, 'Pak Ridwan', 15000, at(0, 9, 24));
    final bid3Menang = await bid(lot3, 'Haji Mahmud', 16000, at(0, 9, 30));
    await hasil(
      lotId: lot3,
      penawaranMenangId: bid3Menang,
      namaPemenang: 'Haji Mahmud',
      hargaMenangPerKg: 16000,
      beratKg: 45,
      nilaiLelang: 720000,
      retribusiNelayan: 18000,
      retribusiPembeli: 18000,
      diterimaNelayan: 702000,
      dibayarPembeli: 738000,
      metodePembayaran: 'tunai',
      tanggalBayar: at(0, 9, 35),
      closedAt: at(0, 9, 30),
      paidAt: at(0, 9, 35),
    );

    // 4. Selar 60 kg, ditutup tanpa penawaran, Tidak Terjual kemarin.
    await lot(
      nelayanId: n4,
      kapalId: k4,
      jenisIkanId: j4,
      beratKg: 60,
      tanggalTangkap: at(1, 9, 0),
      hargaAwal: 12000,
      status: 'tidak_terjual',
      createdAt: at(1, 9, 10),
      closedAt: at(1, 9, 15),
    );

    // 5. Tongkol 100 kg kemarin, Menunggu Bayar. Sumber angka belum dibayar Rp2.145.000.
    final lot5 = await lot(
      nelayanId: n1,
      kapalId: k1,
      jenisIkanId: j1,
      beratKg: 100,
      tanggalTangkap: at(1, 9, 0),
      catatan: 'Hasil tangkapan pagi',
      hargaAwal: 20000,
      status: 'menunggu_bayar',
      createdAt: at(1, 9, 36),
      closedAt: at(1, 9, 44),
    );
    await bid(lot5, 'Pak Ridwan', 20000, at(1, 9, 38));
    await bid(lot5, 'Sari Wulandari', 21000, at(1, 9, 42));
    final bid5Menang = await bid(lot5, 'Haji Mahmud', 22000, at(1, 9, 44));
    await hasil(
      lotId: lot5,
      penawaranMenangId: bid5Menang,
      namaPemenang: 'Haji Mahmud',
      hargaMenangPerKg: 22000,
      beratKg: 100,
      nilaiLelang: 2200000,
      retribusiNelayan: 55000,
      retribusiPembeli: 55000,
      diterimaNelayan: 2145000,
      dibayarPembeli: 2255000,
      closedAt: at(1, 9, 44),
    );

    // 6. Tongkol 160 kg, Lunas tunai tiga hari lalu.
    final lot6 = await lot(
      nelayanId: n1,
      kapalId: k1,
      jenisIkanId: j1,
      beratKg: 160,
      tanggalTangkap: at(3, 9, 0),
      hargaAwal: 20000,
      status: 'lunas',
      createdAt: at(3, 10, 5),
      closedAt: at(3, 10, 20),
    );
    await bid(lot6, 'Pak Ridwan', 20000, at(3, 10, 8));
    await bid(lot6, 'Sari Wulandari', 22000, at(3, 10, 14));
    final bid6Menang = await bid(lot6, 'Haji Mahmud', 23000, at(3, 10, 20));
    await hasil(
      lotId: lot6,
      penawaranMenangId: bid6Menang,
      namaPemenang: 'Haji Mahmud',
      hargaMenangPerKg: 23000,
      beratKg: 160,
      nilaiLelang: 3680000,
      retribusiNelayan: 92000,
      retribusiPembeli: 92000,
      diterimaNelayan: 3588000,
      dibayarPembeli: 3772000,
      metodePembayaran: 'tunai',
      tanggalBayar: at(3, 10, 25),
      closedAt: at(3, 10, 20),
      paidAt: at(3, 10, 25),
    );

    // 7. Cakalang 91,453 kg, Lunas transfer dua belas hari lalu.
    final lot7 = await lot(
      nelayanId: n2,
      kapalId: k2,
      jenisIkanId: j2,
      beratKg: 91.453,
      tanggalTangkap: at(12, 8, 0),
      catatan: 'Harga awal saat lot dicatat.',
      hargaAwal: 20000,
      status: 'lunas',
      createdAt: at(12, 8, 15),
      closedAt: at(12, 8, 40),
    );
    await bid(lot7, 'Pak Ridwan', 20000, at(12, 8, 20));
    await bid(lot7, 'Haji Mahmud', 22000, at(12, 8, 30));
    final bid7Menang = await bid(lot7, 'Sari Wulandari', 24000, at(12, 8, 40));
    await hasil(
      lotId: lot7,
      penawaranMenangId: bid7Menang,
      namaPemenang: 'Sari Wulandari',
      hargaMenangPerKg: 24000,
      beratKg: 91.453,
      nilaiLelang: 2194872,
      retribusiNelayan: 54872,
      retribusiPembeli: 54872,
      diterimaNelayan: 2140000,
      dibayarPembeli: 2249744,
      metodePembayaran: 'transfer',
      nomorReferensi: 'TRF-${at(12, 8, 50).day.toString().padLeft(2, '0')}${at(12, 8, 50).month.toString().padLeft(2, '0')}-001',
      tanggalBayar: at(12, 8, 50),
      closedAt: at(12, 8, 40),
      paidAt: at(12, 8, 50),
    );
  }
}
