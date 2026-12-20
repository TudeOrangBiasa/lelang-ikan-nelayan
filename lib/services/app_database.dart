import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Database sqflite lokal. Enam tabel PRD, foreign key aktif pada setiap koneksi,
/// versi skema eksplisit, dan onCreate yang membuat skema lalu mengisi data contoh
/// resmi satu kali pada instalasi baru.
class AppDatabase {
  AppDatabase({this.databaseName = 'lelang_ikan_nelayan.db'});

  static const int schemaVersion = 1;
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
        await seedDemoData(db);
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

  static Future<void> createSchema(Database db) async {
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
    batch.execute('CREATE INDEX idx_kapal_nelayanId ON kapal (nelayanId)');
    batch.execute('CREATE INDEX idx_lot_nelayanId ON lot (nelayanId)');
    batch.execute('CREATE INDEX idx_lot_kapalId ON lot (kapalId)');
    batch.execute('CREATE INDEX idx_lot_jenisIkanId ON lot (jenisIkanId)');
    batch.execute('CREATE INDEX idx_penawaran_lotId ON penawaran (lotId)');
    await batch.commit(noResult: true);
  }

  /// Data contoh resmi. Angka laporan cocok dengan mockup: total Lunas Rp6.430.000,
  /// belum dibayar Rp2.145.000, dan tiga lot Lunas. Rantai penawaran sah BR-2/BR-3.
  static Future<void> seedDemoData(Database db) async {
    Future<int> ins(String table, Map<String, Object?> values) =>
        db.insert(table, values);

    // Tanggal acuan mockup: Sabtu, 19 Desember 2026.
    final n1 = await ins('nelayan', {
      'nama': 'Budi Santoso',
      'telepon': null,
      'alamat': 'Kedonganan',
      'createdAt': DateTime(2026, 12, 15, 8, 0).toIso8601String(),
    });
    final n2 = await ins('nelayan', {
      'nama': 'Made Wirawan',
      'telepon': null,
      'alamat': 'Jimbaran',
      'createdAt': DateTime(2026, 12, 15, 8, 1).toIso8601String(),
    });
    final n3 = await ins('nelayan', {
      'nama': 'Ketut Sumerta',
      'telepon': null,
      'alamat': 'Kedonganan',
      'createdAt': DateTime(2026, 12, 15, 8, 2).toIso8601String(),
    });
    final n4 = await ins('nelayan', {
      'nama': 'Wayan Sudana',
      'telepon': null,
      'alamat': 'Pejeng',
      'createdAt': DateTime(2026, 12, 15, 8, 3).toIso8601String(),
    });

    final k1 = await ins('kapal', {
      'nelayanId': n1,
      'nama': 'KM Sinar Bahari',
      'nomorLambung': 'BL 102',
      'createdAt': DateTime(2026, 12, 15, 8, 10).toIso8601String(),
    });
    final k2 = await ins('kapal', {
      'nelayanId': n2,
      'nama': 'KM Segara Jaya',
      'nomorLambung': 'BL 118',
      'createdAt': DateTime(2026, 12, 15, 8, 11).toIso8601String(),
    });
    final k3 = await ins('kapal', {
      'nelayanId': n3,
      'nama': 'KM Mina Lestari',
      'nomorLambung': 'BL 126',
      'createdAt': DateTime(2026, 12, 15, 8, 12).toIso8601String(),
    });
    final k4 = await ins('kapal', {
      'nelayanId': n4,
      'nama': 'KM Segara Biru',
      'nomorLambung': 'BL 133',
      'createdAt': DateTime(2026, 12, 15, 8, 13).toIso8601String(),
    });

    final j1 = await ins('jenis_ikan', {
      'nama': 'Tongkol',
      'hargaAwalPerKg': 20000,
      'createdAt': DateTime(2026, 12, 15, 8, 20).toIso8601String(),
    });
    final j2 = await ins('jenis_ikan', {
      'nama': 'Cakalang',
      'hargaAwalPerKg': 18000,
      'createdAt': DateTime(2026, 12, 15, 8, 21).toIso8601String(),
    });
    final j3 = await ins('jenis_ikan', {
      'nama': 'Layang',
      'hargaAwalPerKg': 15000,
      'createdAt': DateTime(2026, 12, 15, 8, 22).toIso8601String(),
    });
    final j4 = await ins('jenis_ikan', {
      'nama': 'Selar',
      'hargaAwalPerKg': 12000,
      'createdAt': DateTime(2026, 12, 15, 8, 23).toIso8601String(),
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
    }) =>
        ins('lot', {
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
        });

    Future<int> bid(int lotId, String nama, int harga, DateTime at) => ins('penawaran', {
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
        ins('hasil_lelang', {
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

    final tglTangkap = DateTime(2026, 12, 19);

    // 1. Tongkol 100 kg, Lelang Berlangsung, dua penawaran sah.
    final lot1 = await lot(
      nelayanId: n1,
      kapalId: k1,
      jenisIkanId: j1,
      beratKg: 100,
      tanggalTangkap: tglTangkap,
      catatan: 'Hasil tangkapan pagi',
      hargaAwal: 20000,
      status: 'lelang_berlangsung',
      createdAt: DateTime(2026, 12, 19, 9, 36),
    );
    await bid(lot1, 'Pak Ridwan', 20000, DateTime(2026, 12, 19, 9, 38));
    await bid(lot1, 'Sari Wulandari', 21000, DateTime(2026, 12, 19, 9, 42));

    // 2. Cakalang 80 kg, Siap Lelang, belum ada penawaran.
    await lot(
      nelayanId: n2,
      kapalId: k2,
      jenisIkanId: j2,
      beratKg: 80,
      tanggalTangkap: tglTangkap,
      hargaAwal: 18000,
      status: 'siap_lelang',
      createdAt: DateTime(2026, 12, 19, 9, 38),
    );

    // 3. Layang 45 kg, Lunas tunai.
    final lot3 = await lot(
      nelayanId: n3,
      kapalId: k3,
      jenisIkanId: j3,
      beratKg: 45,
      tanggalTangkap: tglTangkap,
      catatan: 'Tangkapan pagi',
      hargaAwal: 15000,
      status: 'lunas',
      createdAt: DateTime(2026, 12, 19, 9, 20),
      closedAt: DateTime(2026, 12, 19, 9, 30),
    );
    await bid(lot3, 'Pak Ridwan', 15000, DateTime(2026, 12, 19, 9, 24));
    final bid3Menang = await bid(lot3, 'Haji Mahmud', 16000, DateTime(2026, 12, 19, 9, 30));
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
      tanggalBayar: DateTime(2026, 12, 19, 9, 35),
      closedAt: DateTime(2026, 12, 19, 9, 30),
      paidAt: DateTime(2026, 12, 19, 9, 35),
    );

    // 4. Selar 60 kg, ditutup tanpa penawaran, Tidak Terjual.
    await lot(
      nelayanId: n4,
      kapalId: k4,
      jenisIkanId: j4,
      beratKg: 60,
      tanggalTangkap: tglTangkap,
      hargaAwal: 12000,
      status: 'tidak_terjual',
      createdAt: DateTime(2026, 12, 19, 9, 10),
      closedAt: DateTime(2026, 12, 19, 9, 15),
    );

    // 5. Tongkol 100 kg kemarin, Menunggu Bayar. Sumber angka belum dibayar Rp2.145.000.
    final lot5 = await lot(
      nelayanId: n1,
      kapalId: k1,
      jenisIkanId: j1,
      beratKg: 100,
      tanggalTangkap: DateTime(2026, 12, 18),
      catatan: 'Hasil tangkapan pagi',
      hargaAwal: 20000,
      status: 'menunggu_bayar',
      createdAt: DateTime(2026, 12, 18, 9, 36),
      closedAt: DateTime(2026, 12, 18, 9, 44),
    );
    await bid(lot5, 'Pak Ridwan', 20000, DateTime(2026, 12, 18, 9, 38));
    await bid(lot5, 'Sari Wulandari', 21000, DateTime(2026, 12, 18, 9, 42));
    final bid5Menang = await bid(lot5, 'Haji Mahmud', 22000, DateTime(2026, 12, 18, 9, 44));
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
      closedAt: DateTime(2026, 12, 18, 9, 44),
    );

    // 6. Tongkol 160 kg, Lunas tunai, diterima bersih Rp3.588.000.
    final lot6 = await lot(
      nelayanId: n1,
      kapalId: k1,
      jenisIkanId: j1,
      beratKg: 160,
      tanggalTangkap: DateTime(2026, 12, 17),
      hargaAwal: 20000,
      status: 'lunas',
      createdAt: DateTime(2026, 12, 17, 10, 5),
      closedAt: DateTime(2026, 12, 17, 10, 20),
    );
    await bid(lot6, 'Pak Ridwan', 20000, DateTime(2026, 12, 17, 10, 8));
    await bid(lot6, 'Sari Wulandari', 22000, DateTime(2026, 12, 17, 10, 14));
    final bid6Menang = await bid(lot6, 'Haji Mahmud', 23000, DateTime(2026, 12, 17, 10, 20));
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
      tanggalBayar: DateTime(2026, 12, 17, 10, 25),
      closedAt: DateTime(2026, 12, 17, 10, 20),
      paidAt: DateTime(2026, 12, 17, 10, 25),
    );

    // 7. Cakalang 91,453 kg, Lunas transfer, diterima bersih Rp2.140.000.
    final lot7 = await lot(
      nelayanId: n2,
      kapalId: k2,
      jenisIkanId: j2,
      beratKg: 91.453,
      tanggalTangkap: DateTime(2026, 12, 17),
      catatan: 'Harga awal saat lot dicatat.',
      hargaAwal: 20000,
      status: 'lunas',
      createdAt: DateTime(2026, 12, 17, 8, 15),
      closedAt: DateTime(2026, 12, 17, 8, 40),
    );
    await bid(lot7, 'Pak Ridwan', 20000, DateTime(2026, 12, 17, 8, 20));
    await bid(lot7, 'Haji Mahmud', 22000, DateTime(2026, 12, 17, 8, 30));
    final bid7Menang = await bid(lot7, 'Sari Wulandari', 24000, DateTime(2026, 12, 17, 8, 40));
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
      nomorReferensi: 'TRF-1712-001',
      tanggalBayar: DateTime(2026, 12, 17, 8, 50),
      closedAt: DateTime(2026, 12, 17, 8, 40),
      paidAt: DateTime(2026, 12, 17, 8, 50),
    );
  }
}
