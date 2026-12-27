import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' show Sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:lelang_ikan_nelayan/models/models.dart';
import 'package:lelang_ikan_nelayan/providers/providers.dart';
import 'package:lelang_ikan_nelayan/screens/lot_list_screen.dart';
import 'package:lelang_ikan_nelayan/services/app_database.dart';
import 'package:lelang_ikan_nelayan/services/lelang_repository.dart';
import 'package:lelang_ikan_nelayan/services/lelang_rules.dart';
import 'package:lelang_ikan_nelayan/theme/app_theme.dart';
import 'package:lelang_ikan_nelayan/widgets/ui.dart';

Future<void> _createLegacyV1(Database db) async {
  final batch = db.batch();
  batch.execute('''
    CREATE TABLE nelayan (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nama TEXT NOT NULL,
      telepon TEXT,
      alamat TEXT,
      createdAt TEXT NOT NULL
    )
  ''');
  batch.execute('''
    CREATE TABLE kapal (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nelayanId INTEGER NOT NULL,
      nama TEXT NOT NULL,
      nomorLambung TEXT,
      createdAt TEXT NOT NULL,
      FOREIGN KEY (nelayanId) REFERENCES nelayan (id) ON DELETE RESTRICT ON UPDATE RESTRICT
    )
  ''');
  batch.execute('''
    CREATE TABLE jenis_ikan (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nama TEXT NOT NULL,
      hargaAwalPerKg INTEGER NOT NULL CHECK (hargaAwalPerKg > 0),
      createdAt TEXT NOT NULL
    )
  ''');
  batch.execute('CREATE UNIQUE INDEX idx_jenis_ikan_nama_unik ON jenis_ikan (nama COLLATE NOCASE)');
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
  await batch.commit(noResult: true);

  final nelayanIds = <int>[];
  final nNames = ['Budi Santoso', 'Made Wirawan', 'Ketut Sumerta', 'Wayan Sudana'];
  final nTimes = AppDatabase.legacyNelayanCreatedAt;
  for (var i = 0; i < 4; i++) {
    nelayanIds.add(await db.insert('nelayan', {
      'nama': nNames[i],
      'telepon': null,
      'alamat': i == 0 ? 'Kedonganan' : (i == 1 ? 'Jimbaran' : (i == 2 ? 'Kedonganan' : 'Pejeng')),
      'createdAt': nTimes[i],
    }));
  }
  final kapalIds = <int>[];
  final kNames = ['KM Sinar Bahari', 'KM Segara Jaya', 'KM Mina Lestari', 'KM Segara Biru'];
  for (var i = 0; i < 4; i++) {
    kapalIds.add(await db.insert('kapal', {
      'nelayanId': nelayanIds[i],
      'nama': kNames[i],
      'nomorLambung': 'BL ${102 + i * 7}',
      'createdAt': AppDatabase.legacyKapalCreatedAt[i],
    }));
  }
  final jenisIds = <int>[];
  final jNames = ['Tongkol', 'Cakalang', 'Layang', 'Selar'];
  final jPrices = [20000, 18000, 15000, 12000];
  for (var i = 0; i < 4; i++) {
    jenisIds.add(await db.insert('jenis_ikan', {
      'nama': jNames[i],
      'hargaAwalPerKg': jPrices[i],
      'createdAt': AppDatabase.legacyJenisCreatedAt[i],
    }));
  }

  final statuses = [
    'lelang_berlangsung',
    'siap_lelang',
    'lunas',
    'tidak_terjual',
    'menunggu_bayar',
    'lunas',
    'lunas',
  ];
  final closedAt = [
    null,
    null,
    '2026-12-19T09:30:00.000',
    '2026-12-19T09:15:00.000',
    '2026-12-18T09:44:00.000',
    '2026-12-17T10:20:00.000',
    '2026-12-17T08:40:00.000',
  ];
  final tglTangkap = [
    '2026-12-19T00:00:00.000',
    '2026-12-19T00:00:00.000',
    '2026-12-19T00:00:00.000',
    '2026-12-19T00:00:00.000',
    '2026-12-18T00:00:00.000',
    '2026-12-17T00:00:00.000',
    '2026-12-17T00:00:00.000',
  ];
  final lotIds = <int>[];
  for (var i = 0; i < 7; i++) {
    lotIds.add(await db.insert('lot', {
      'nelayanId': nelayanIds[i % 2],
      'kapalId': kapalIds[i % 2],
      'jenisIkanId': jenisIds[i % 2],
      'beratKg': 100,
      'tanggalTangkap': tglTangkap[i],
      'catatan': null,
      'hargaAwalPerKgSnapshot': 20000,
      'status': statuses[i],
      'createdAt': AppDatabase.legacyLotCreatedAt[i],
      'closedAt': closedAt[i],
    }));
  }
  final bid1 = await db.insert('penawaran', {
    'lotId': lotIds[0],
    'namaPembeli': 'Pak Ridwan',
    'hargaPerKg': 20000,
    'createdAt': '2026-12-19T09:38:00.000',
  });
  final bidLunas = await db.insert('penawaran', {
    'lotId': lotIds[2],
    'namaPembeli': 'Haji Mahmud',
    'hargaPerKg': 16000,
    'createdAt': '2026-12-19T09:30:00.000',
  });
  await db.insert('hasil_lelang', {
    'lotId': lotIds[2],
    'penawaranMenangId': bidLunas,
    'namaPemenang': 'Haji Mahmud',
    'hargaMenangPerKg': 16000,
    'beratKgSnapshot': 45,
    'nilaiLelang': 720000,
    'retribusiNelayan': 18000,
    'retribusiPembeli': 18000,
    'diterimaNelayan': 702000,
    'dibayarPembeli': 738000,
    'metodePembayaran': 'tunai',
    'nomorReferensi': null,
    'tanggalBayar': '2026-12-19T09:35:00.000',
    'closedAt': '2026-12-19T09:30:00.000',
    'paidAt': '2026-12-19T09:35:00.000',
  });
  final bidMenunggu = await db.insert('penawaran', {
    'lotId': lotIds[4],
    'namaPembeli': 'Haji Mahmud',
    'hargaPerKg': 22000,
    'createdAt': '2026-12-18T09:44:00.000',
  });
  await db.insert('hasil_lelang', {
    'lotId': lotIds[4],
    'penawaranMenangId': bidMenunggu,
    'namaPemenang': 'Haji Mahmud',
    'hargaMenangPerKg': 22000,
    'beratKgSnapshot': 100,
    'nilaiLelang': 2200000,
    'retribusiNelayan': 55000,
    'retribusiPembeli': 55000,
    'diterimaNelayan': 2145000,
    'dibayarPembeli': 2255000,
    'metodePembayaran': null,
    'nomorReferensi': null,
    'tanggalBayar': null,
    'closedAt': '2026-12-18T09:44:00.000',
    'paidAt': null,
  });
  expect(bid1, greaterThan(0));

  // Data buatan pengguna pada v1 tidak boleh ditandai demo atau digeser.
  final userNelayan = await db.insert('nelayan', {
    'nama': 'Pengguna Uji',
    'telepon': '0812',
    'alamat': 'Denpasar',
    'createdAt': '2026-12-24T12:00:00.000',
  });
  final userKapal = await db.insert('kapal', {
    'nelayanId': userNelayan,
    'nama': 'KM Pengguna',
    'nomorLambung': 'BL 999',
    'createdAt': '2026-12-24T12:01:00.000',
  });
  final userJenis = await db.insert('jenis_ikan', {
    'nama': 'Kerapu',
    'hargaAwalPerKg': 30000,
    'createdAt': '2026-12-24T12:02:00.000',
  });
  await db.insert('lot', {
    'nelayanId': userNelayan,
    'kapalId': userKapal,
    'jenisIkanId': userJenis,
    'beratKg': 50,
    'tanggalTangkap': '2026-12-24T00:00:00.000',
    'catatan': 'Data pengguna',
    'hargaAwalPerKgSnapshot': 30000,
    'status': 'siap_lelang',
    'createdAt': '2026-12-24T12:05:00.000',
    'closedAt': null,
  });
}

Future<AppDatabase> _openFreshApp([String? name]) async {
  final dbName = name ?? 'demo_test_${DateTime.now().microsecondsSinceEpoch}.db';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Fungsi murni pergeseran seed lama', () {
    test('delta hari dihitung dari jangkar 19 Desember 2026 ke hari upgrade', () {
      expect(AppDatabase.legacySeedShiftDays(DateTime(2026, 12, 25, 23, 59)), 6);
      expect(AppDatabase.legacySeedShiftDays(DateTime(2026, 12, 19, 0, 1)), 0);
      expect(AppDatabase.legacySeedShiftDays(DateTime(2026, 12, 18, 12)), -1);
    });

    test('timestamp bergeser dengan delta hari sama dan jam dipertahankan', () {
      expect(AppDatabase.shiftLegacySeedTimestamp('2026-12-19T09:36:00.000', 6), '2026-12-25T09:36:00.000');
      expect(AppDatabase.shiftLegacySeedTimestamp('2026-12-18T09:44:00.000', 6), '2026-12-24T09:44:00.000');
      expect(AppDatabase.shiftLegacySeedTimestamp('2026-12-29T23:15:00.000', 6), '2027-01-04T23:15:00.000');
      expect(AppDatabase.shiftLegacySeedTimestamp('2026-12-19T09:36:00.000Z', 6), '2026-12-25T09:36:00.000Z');
    });
  });

  group('Seed demo relatif terhadap hari pemuatan', () {
    test('seed tanggal tetap 25 Des 2026 menghasilkan komposisi dan nominal Tongkol yang sama', () async {
      final db = await databaseFactory.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      await AppDatabase.createSchema(db);
      final fixed = DateTime(2026, 12, 25, 14, 30);
      await AppDatabase.seedDemoData(db, now: fixed);

      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM nelayan WHERE is_demo = 1')), 4);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM kapal WHERE is_demo = 1')), 4);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM jenis_ikan WHERE is_demo = 1')), 4);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM lot WHERE is_demo = 1')), 7);

      final lots = await db.query('lot', where: 'is_demo = 1');
      final statusCount = <String, int>{};
      for (final lot in lots) {
        statusCount[lot['status'] as String] = (statusCount[lot['status'] as String] ?? 0) + 1;
      }
      expect(statusCount, {
        'lelang_berlangsung': 1,
        'siap_lelang': 1,
        'lunas': 3,
        'tidak_terjual': 1,
        'menunggu_bayar': 1,
      });

      final todayLots = lots.where((row) => DateTime.parse(row['createdAt'] as String).day == 25 && DateTime.parse(row['createdAt'] as String).month == 12).toList();
      expect(todayLots.map((row) => row['status']).toSet(), {'lelang_berlangsung', 'siap_lelang', 'lunas'});
      final berlangsung = lots.singleWhere((row) => row['status'] == 'lelang_berlangsung');
      expect(DateTime.parse(berlangsung['createdAt'] as String), fixed.subtract(const Duration(minutes: 2)));
      expect(DateTime.parse(berlangsung['berakhirPada'] as String), fixed.add(const Duration(minutes: 8)));
      expect(
        DateTime.parse(berlangsung['berakhirPada'] as String)
            .difference(DateTime.parse(berlangsung['createdAt'] as String)),
        LelangRules.durasiLelang,
      );
      final menunggu = lots.singleWhere((row) => row['status'] == 'menunggu_bayar');
      expect(DateTime.parse(menunggu['createdAt'] as String), DateTime(2026, 12, 24, 9, 36));
      expect(DateTime.parse(menunggu['closedAt'] as String), DateTime(2026, 12, 24, 9, 44));
      final tidakTerjual = lots.singleWhere((row) => row['status'] == 'tidak_terjual');
      expect(DateTime.parse(tidakTerjual['createdAt'] as String), DateTime(2026, 12, 24, 9, 10));

      final lunas = lots.where((row) => row['status'] == 'lunas').toList();
      final paidDates = <DateTime>[];
      for (final lot in lunas) {
        final hasilRows = await db.query('hasil_lelang', where: 'lotId = ?', whereArgs: [lot['id']]);
        paidDates.add(DateTime.parse(hasilRows.single['tanggalBayar'] as String));
      }
      expect(paidDates.map((d) => d.day).toSet(), {25, 22, 13});

      final tongkol = await db.query('jenis_ikan', where: 'nama = ?', whereArgs: ['Tongkol']);
      final bids = await db.query('penawaran', where: 'lotId = ?', whereArgs: [menunggu['id']], orderBy: 'hargaPerKg ASC');
      expect((menunggu['beratKg'] as num).toDouble(), 100);
      expect((menunggu['hargaAwalPerKgSnapshot'] as int), 20000);
      expect(bids.map((b) => b['hargaPerKg']).toList(), [20000, 21000, 22000]);
      expect((await db.query('hasil_lelang', where: 'lotId = ?', whereArgs: [menunggu['id']])).single, containsPair('nilaiLelang', 2200000));
      final hasil = (await db.query('hasil_lelang', where: 'lotId = ?', whereArgs: [menunggu['id']])).single;
      expect(hasil['retribusiNelayan'], 55000);
      expect(hasil['retribusiPembeli'], 55000);
      expect(hasil['diterimaNelayan'], 2145000);
      expect(hasil['dibayarPembeli'], 2255000);
      expect(tongkol.single['id'], menunggu['jenisIkanId']);

      await AppDatabase.seedDemoData(db, now: fixed);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM lot WHERE is_demo = 1')), 7);
    });

    test('seed pada tanggal berjalan mengisi ring hari ini lebih dari nol', () async {
      final app = await _openFreshApp();
      addTearDown(() => _disposeApp(app));
      final repo = LelangRepository(app);
      final rows = await repo.listLotViews();
      final now = DateTime.now();
      final today = rows.where((v) => DateUtils.isSameDay(v.lot.createdAt, now)).toList();
      expect(rows.length, 7);
      expect(rows.every((v) => v.lot.isDemo), isTrue);
      expect(today.length, 3);
      expect(today.where((v) => v.lot.status == LotStatus.lelangBerlangsung).length, 1);
      expect(today.where((v) => v.lot.status == LotStatus.siapLelang).length, 1);
      expect(today.where((v) => v.lot.status == LotStatus.lunas).length, 1);
      expect(await repo.demoModeEnabled(), isTrue);
    });
  });

  group('Migrasi v1 ke v3', () {
    test('menandai seed lama, menggeser timestamp seed, mengisi batas waktu, dan membiarkan data pengguna', () async {
      final name = 'migration_test_${DateTime.now().microsecondsSinceEpoch}.db';
      final dir = await getDatabasesPath();
      final path = p.join(dir, name);
      await deleteDatabase(path);
      final legacy = await openDatabase(
        path,
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) => _createLegacyV1(db),
      );
      await legacy.close();
      final app = AppDatabase(databaseName: name);
      addTearDown(() => _disposeApp(app));
      final db = await app.database;
      final delta = AppDatabase.legacySeedShiftDays(DateTime.now());

      expect(await db.rawQuery('PRAGMA user_version'), [{'user_version': 3}]);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM nelayan WHERE is_demo = 1')), 4);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM kapal WHERE is_demo = 1')), 4);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM jenis_ikan WHERE is_demo = 1')), 4);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM lot WHERE is_demo = 1')), 7);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM nelayan WHERE is_demo = 0')), 1);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM lot WHERE is_demo = 0')), 1);
      expect((await db.query('app_settings', where: 'key = ?', whereArgs: ['demo_mode'])).single['value'], '1');

      final lot1 = (await db.query('lot', where: 'createdAt = ?', whereArgs: [AppDatabase.shiftLegacySeedTimestamp('2026-12-19T09:36:00.000', delta)])).single;
      expect(lot1['status'], 'lelang_berlangsung');
      expect(lot1['is_demo'], 1);
      expect(lot1['tanggalTangkap'], AppDatabase.shiftLegacySeedTimestamp('2026-12-19T00:00:00.000', delta));
      expect(lot1['berakhirPada'], AppDatabase.shiftLegacySeedTimestamp('2026-12-19T09:46:00.000', delta));
      final lot5 = (await db.query('lot', where: 'status = ?', whereArgs: ['menunggu_bayar'])).single;
      expect(lot5['createdAt'], AppDatabase.shiftLegacySeedTimestamp('2026-12-18T09:36:00.000', delta));
      expect(lot5['closedAt'], AppDatabase.shiftLegacySeedTimestamp('2026-12-18T09:44:00.000', delta));
      final bid = await db.query('penawaran', where: 'lotId = ?', whereArgs: [lot5['id']]);
      expect(bid.single['createdAt'], AppDatabase.shiftLegacySeedTimestamp('2026-12-18T09:44:00.000', delta));
      final hasil = (await db.query('hasil_lelang', where: 'lotId = ?', whereArgs: [lot5['id']])).single;
      expect(hasil['closedAt'], AppDatabase.shiftLegacySeedTimestamp('2026-12-18T09:44:00.000', delta));
      expect(hasil['nilaiLelang'], 2200000);
      final lunas = (await db.query('lot', where: 'status = ?', whereArgs: ['lunas'])).firstWhere((row) => row['createdAt'] == AppDatabase.shiftLegacySeedTimestamp('2026-12-19T09:20:00.000', delta));
      final hasilLunas = (await db.query('hasil_lelang', where: 'lotId = ?', whereArgs: [lunas['id']])).single;
      expect(hasilLunas['tanggalBayar'], AppDatabase.shiftLegacySeedTimestamp('2026-12-19T09:35:00.000', delta));
      expect(hasilLunas['paidAt'], AppDatabase.shiftLegacySeedTimestamp('2026-12-19T09:35:00.000', delta));
      final hasilMenunggu = (await db.query('hasil_lelang', where: 'lotId = ?', whereArgs: [lot5['id']])).single;
      expect(hasilMenunggu['tanggalBayar'], isNull);

      final userLot = await db.query('lot', where: 'is_demo = 0');
      expect(userLot.single['createdAt'], '2026-12-24T12:05:00.000');
      expect(userLot.single['tanggalTangkap'], '2026-12-24T00:00:00.000');
      final userNelayan = await db.query('nelayan', where: 'is_demo = 0');
      expect(userNelayan.single['nama'], 'Pengguna Uji');
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM penawaran')) , 3);
      expect(await app.foreignKeysEnabled(), isTrue);
    });

    test('migrasi v2 ke v3 mengisi batas waktu hanya untuk lot Berlangsung', () async {
      final name = 'migration_v2_v3_${DateTime.now().microsecondsSinceEpoch}.db';
      final dir = await getDatabasesPath();
      final path = p.join(dir, name);
      await deleteDatabase(path);
      final legacy = await openDatabase(
        path,
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) => _createLegacyV1(db),
      );
      await legacy.transaction((txn) async {
        await AppDatabase.upgradeV1ToV2(txn, now: DateTime(2026, 12, 25, 10));
        final userNelayan = await txn.query('nelayan', where: 'nama = ?', whereArgs: ['Pengguna Uji']);
        final userKapal = await txn.query('kapal', where: 'nama = ?', whereArgs: ['KM Pengguna']);
        final userJenis = await txn.query('jenis_ikan', where: 'nama = ?', whereArgs: ['Kerapu']);
        await txn.insert('lot', {
          'nelayanId': userNelayan.first['id'],
          'kapalId': userKapal.first['id'],
          'jenisIkanId': userJenis.first['id'],
          'beratKg': 50,
          'tanggalTangkap': '2026-12-24T00:00:00.000',
          'catatan': 'Lot pengguna berjalan',
          'hargaAwalPerKgSnapshot': 30000,
          'status': 'lelang_berlangsung',
          'createdAt': '2026-12-24T12:00:00.000',
          'closedAt': null,
          'is_demo': 0,
        });
      });
      await legacy.execute('PRAGMA user_version = 2');
      await legacy.close();

      final app = AppDatabase(databaseName: name);
      addTearDown(() => _disposeApp(app));
      final db = await app.database;
      expect(await db.rawQuery('PRAGMA user_version'), [{'user_version': 3}]);

      final columns = await db.rawQuery('PRAGMA table_info(lot)');
      expect(columns.any((column) => column['name'] == 'berakhirPada'), isTrue);

      final userBerlangsung = (await db.query('lot', where: 'catatan = ?', whereArgs: ['Lot pengguna berjalan'])).single;
      expect(userBerlangsung['status'], 'lelang_berlangsung');
      expect(userBerlangsung['berakhirPada'], '2026-12-24T12:10:00.000');

      final seedBerlangsung = await db.query('lot', where: 'status = ? AND is_demo = 1', whereArgs: ['lelang_berlangsung']);
      final seedCreatedAt = DateTime.parse(seedBerlangsung.single['createdAt'] as String);
      expect(
        DateTime.parse(seedBerlangsung.single['berakhirPada'] as String),
        LelangRules.waktuBerakhirDari(seedCreatedAt),
      );

      final nonBerlangsung = await db.query('lot', where: 'status != ?', whereArgs: ['lelang_berlangsung']);
      expect(nonBerlangsung.every((row) => row['berakhirPada'] == null), isTrue);
    });
  });

  group('Repository dan provider Mode Demo', () {
    test('mati menghapus demo, mempertahankan pengguna dan master yang dirujuk, lalu nyala memuat ulang sekali', () async {
      final app = await _openFreshApp();
      addTearDown(() => _disposeApp(app));
      final repo = LelangRepository(app);
      final container = ProviderContainer(overrides: [appDatabaseProvider.overrideWithValue(app)]);
      addTearDown(container.dispose);

      final initial = await container.read(lotListProvider.future);
      expect(initial.length, 7);
      expect(await container.read(demoModeProvider.future), isTrue);

      final userId = await repo.tambahNelayan(nama: 'Andi Pengguna', alamat: 'Sanur');
      final userKapalId = await repo.tambahKapal(nelayanId: userId, nama: 'KM Pengguna');
      final userJenisId = await repo.tambahJenisIkan(nama: 'Kerapu', hargaAwalPerKg: 30000);
      await repo.tambahLot(LotFormData(
        nelayanId: userId,
        kapalId: userKapalId,
        jenisIkanId: userJenisId,
        beratKg: 50,
        tanggalTangkap: DateTime.now(),
      ));
      final seedNelayan = (await repo.listNelayan()).firstWhere((n) => n.nama == 'Budi Santoso');
      final seedKapal = (await repo.listKapal()).firstWhere((k) => k.nama == 'KM Sinar Bahari');
      final seedJenis = (await repo.listJenisIkan()).firstWhere((j) => j.nama == 'Tongkol');
      await repo.tambahLot(LotFormData(
        nelayanId: seedNelayan.id!,
        kapalId: seedKapal.id,
        jenisIkanId: seedJenis.id!,
        beratKg: 75,
        tanggalTangkap: DateTime.now(),
        catatan: 'Lot pengguna dengan master demo',
      ));
      container.read(dataRevisionProvider.notifier).bump();
      final beforeOff = await container.read(lotListProvider.future);
      expect(beforeOff.length, 9);
      expect(beforeOff.where((v) => !v.lot.isDemo).length, 2);
      expect(await container.read(demoModeProvider.future), isTrue);

      await repo.matikanModeDemo();
      container.read(dataRevisionProvider.notifier).bump();
      expect(await repo.demoModeEnabled(), isFalse);
      expect(Sqflite.firstIntValue(await (await app.database).rawQuery('SELECT COUNT(*) FROM lot WHERE is_demo = 1')), 0);
      expect(Sqflite.firstIntValue(await (await app.database).rawQuery('SELECT COUNT(*) FROM penawaran')), 0);
      expect(Sqflite.firstIntValue(await (await app.database).rawQuery('SELECT COUNT(*) FROM hasil_lelang')), 0);
      final afterOff = await container.read(lotListProvider.future);
      expect(afterOff.length, 2);
      expect(afterOff.every((v) => !v.lot.isDemo), isTrue);
      final nelayanAfter = await container.read(nelayanProvider.future);
      expect(nelayanAfter.map((n) => n.nama).toSet(), {'Andi Pengguna', 'Budi Santoso'});
      final kapalAfter = await container.read(kapalProvider.future);
      expect(kapalAfter.map((k) => k.nama).toSet(), {'KM Pengguna', 'KM Sinar Bahari'});
      final jenisAfter = await container.read(jenisIkanProvider.future);
      expect(jenisAfter.map((j) => j.nama).toSet(), {'Kerapu', 'Tongkol'});
      // Master demo yang tidak dirujuk lot pengguna ikut terhapus.
      expect((await repo.listKapal()).any((k) => k.nama == 'KM Segara Jaya'), isFalse);
      expect((await repo.listJenisIkan()).any((j) => j.nama == 'Cakalang'), isFalse);
      expect(await container.read(demoModeProvider.future), isFalse);

      final fixed = DateTime.now();
      await repo.aktifkanModeDemo(now: fixed);
      await repo.aktifkanModeDemo(now: fixed);
      container.read(dataRevisionProvider.notifier).bump();
      final afterOn = await container.read(lotListProvider.future);
      expect(afterOn.length, 9);
      expect(afterOn.where((v) => v.lot.isDemo).length, 7);
      final db = await app.database;
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM lot WHERE is_demo = 1')), 7);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM nelayan WHERE nama = ?', ['Budi Santoso'])), 1);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM kapal WHERE nama = ?', ['KM Sinar Bahari'])), 1);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM jenis_ikan WHERE nama = ?', ['Tongkol'])), 1);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM nelayan')), 5);
      final demoToday = afterOn.where((v) => v.lot.isDemo && DateUtils.isSameDay(v.lot.createdAt, fixed)).toList();
      expect(demoToday.map((v) => v.lot.status).toSet(), {LotStatus.lelangBerlangsung, LotStatus.siapLelang, LotStatus.lunas});
      expect(await container.read(demoModeProvider.future), isTrue);
    });

    test('mati tanpa data pengguna menyisakan daftar kosong dan nyala menghasilkan lagi 7 lot demo', () async {
      final app = await _openFreshApp();
      addTearDown(() => _disposeApp(app));
      final repo = LelangRepository(app);
      final container = ProviderContainer(overrides: [appDatabaseProvider.overrideWithValue(app)]);
      addTearDown(container.dispose);
      await container.read(lotListProvider.future);
      await repo.matikanModeDemo();
      container.read(dataRevisionProvider.notifier).bump();
      expect(await container.read(lotListProvider.future), isEmpty);
      final db = await app.database;
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM nelayan')), 0);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM kapal')), 0);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM jenis_ikan')), 0);
      expect(await repo.demoModeEnabled(), isFalse);

      final fixed = DateTime.now();
      await repo.aktifkanModeDemo(now: fixed);
      await repo.aktifkanModeDemo(now: fixed);
      container.read(dataRevisionProvider.notifier).bump();
      final again = await container.read(lotListProvider.future);
      expect(again.length, 7);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM nelayan WHERE is_demo = 1')), 4);
      expect(Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM lot WHERE is_demo = 1')), 7);
      expect(await repo.demoModeEnabled(), isTrue);
    });

    test('mode demo tersimpan di app_settings dan terbaca sesudah buka ulang database', () async {
      final app = await _openFreshApp();
      final name = app.databaseName;
      final repo = LelangRepository(app);
      expect(await repo.demoModeEnabled(), isTrue);
      await repo.matikanModeDemo();
      await app.close();
      final reopened = AppDatabase(databaseName: name);
      addTearDown(() => _disposeApp(reopened));
      expect(await LelangRepository(reopened).demoModeEnabled(), isFalse);
      expect(await LelangRepository(reopened).listLotViews(), isEmpty);
    });
  });

  group('Ringkasan lot-list dari seed database nyata', () {
    testWidgets('seed tujuh lot tampil di daftar dan angka ring cocok dengan list yang sama', (tester) async {
      tester.view.physicalSize = const Size(390, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final semantics = tester.ensureSemantics();

      late final AppDatabase app;
      late final ProviderContainer container;
      late final List<LotView> providerLots;
      await tester.runAsync(() async {
        app = await _openFreshApp();
        container = ProviderContainer(overrides: [appDatabaseProvider.overrideWithValue(app)]);
        providerLots = await container.read(lotListProvider.future);
      });
      addTearDown(() => _disposeApp(app));
      addTearDown(container.dispose);
      expect(providerLots, hasLength(7));
      expect(providerLots.every((view) => view.lot.isDemo), isTrue);

      final now = DateTime.now();
      final expectedToday = providerLots.where((view) => DateUtils.isSameDay(view.lot.createdAt, now)).toList();
      final expectedTotal = expectedToday.length;
      final expectedCounts = {
        for (final status in LotStatus.values)
          status: expectedToday.where((view) => view.lot.status == status).length,
      };
      expect(expectedTotal, 3, reason: 'Seed saat ini harus mengisi ring hari ini dengan 3 lot');
      expect(expectedCounts, {
        LotStatus.lelangBerlangsung: 1,
        LotStatus.siapLelang: 1,
        LotStatus.menungguBayar: 0,
        LotStatus.lunas: 1,
        LotStatus.tidakTerjual: 0,
      }, reason: 'Komposisi status lot hari ini dari seed relatif harus disesuaikan secara sadar bila berubah');
      const urutanLabel = [
        LotStatus.lelangBerlangsung,
        LotStatus.siapLelang,
        LotStatus.menungguBayar,
        LotStatus.lunas,
        LotStatus.tidakTerjual,
      ];
      final statusBerlabel = [
        LotStatus.lelangBerlangsung,
        LotStatus.siapLelang,
        for (final status in urutanLabel.skip(2))
          if (expectedCounts[status]! > 0) status,
      ];
      final expectedLabel =
          'Ringkasan lot hari ini: total $expectedTotal lot, ${statusBerlabel.map((status) => '${status.label} ${expectedCounts[status]}').join(', ')}';
      expect(expectedLabel, 'Ringkasan lot hari ini: total 3 lot, Lelang Berlangsung 1, Siap Lelang 1, Lunas 1');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(theme: AppTheme.build(), home: const LotListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final lotCards = find.byWidgetPredicate((widget) {
        if (widget is! AppCard) return false;
        final key = widget.key;
        return key is ValueKey<String> && key.value.startsWith('lot-card-');
      });
      expect(lotCards, findsNWidgets(7));
      expect(lotCards, findsNWidgets(providerLots.length));
      for (final view in providerLots) {
        final card = find.byKey(ValueKey('lot-card-${view.lot.id}'));
        expect(card, findsOneWidget);
        final rect = tester.getRect(card);
        expect(rect.top, greaterThanOrEqualTo(0));
        expect(rect.bottom, lessThanOrEqualTo(3000), reason: 'Seluruh kartu lot seed harus terlihat pada viewport tinggi');
      }
      final berlangsung = providerLots.singleWhere((view) => view.lot.status == LotStatus.lelangBerlangsung);
      expect(berlangsung.lot.berakhirPada, isNotNull);
      final countdown = find.byKey(ValueKey('lot-countdown-${berlangsung.lot.id}'));
      expect(countdown, findsOneWidget);
      expect(
        find.descendant(of: countdown, matching: find.textContaining(RegExp(r'^Sisa \d{2}:\d{2}$'))),
        findsOneWidget,
      );

      expect(find.bySemanticsLabel(expectedLabel), findsOneWidget);
      final ring = tester.widget<StatusRing>(find.byKey(const ValueKey('ringkasan-ring')));
      expect(ring.total, expectedTotal);
      expect(ring.total, 3);
      expect(ring.total, lessThan(providerLots.length),
          reason: 'Ring tetap subset hari ini, sedangkan daftar memuat semua lot seed');
      expect({for (final slice in ring.slices) slice.status: slice.count}, expectedCounts);
      for (final slice in ring.slices) {
        expect(slice.count, expectedCounts[slice.status],
            reason: 'Slice ${slice.status.dbValue} harus sama dengan hitungan dari list provider yang sama');
      }
      expect(ring.slices.fold<int>(0, (sum, slice) => sum + slice.count), ring.total);
      expect(
        find.descendant(of: find.byKey(const ValueKey('ringkasan-ring')), matching: find.text('$expectedTotal')),
        findsOneWidget,
      );

      // Asersi pelengkap: mode demo mati pada database yang sama mengosongkan daftar dan ring.
      late final List<LotView> afterOffLots;
      await tester.runAsync(() async {
        final repository = container.read(repositoryProvider);
        await repository.matikanModeDemo();
        container.read(dataRevisionProvider.notifier).bump();
        afterOffLots = await container.read(lotListProvider.future);
      });
      await tester.pumpAndSettle();
      expect(afterOffLots, isEmpty);
      expect(lotCards, findsNothing);
      expect(find.byKey(const ValueKey('lot-list-kosong')), findsOneWidget);
      expect(
        find.bySemanticsLabel('Ringkasan lot hari ini: total 0 lot, Lelang Berlangsung 0, Siap Lelang 0'),
        findsOneWidget,
      );
      final ringKosong = tester.widget<StatusRing>(find.byKey(const ValueKey('ringkasan-ring')));
      expect(ringKosong.total, 0);
      expect(ringKosong.total, afterOffLots.length);
      expect(ringKosong.slices.every((slice) => slice.count == 0), isTrue);
      expect(ringKosong.slices.fold<int>(0, (sum, slice) => sum + slice.count), ringKosong.total);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  });
}
