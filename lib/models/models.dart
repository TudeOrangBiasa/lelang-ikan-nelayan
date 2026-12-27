enum LotStatus {
  siapLelang('Siap Lelang', 'siap_lelang'),
  lelangBerlangsung('Lelang Berlangsung', 'lelang_berlangsung'),
  menungguBayar('Menunggu Bayar', 'menunggu_bayar'),
  lunas('Lunas', 'lunas'),
  tidakTerjual('Tidak Terjual', 'tidak_terjual');

  const LotStatus(this.label, this.dbValue);
  final String label;
  final String dbValue;

  static LotStatus fromDb(String value) => LotStatus.values.firstWhere(
        (e) => e.dbValue == value,
        orElse: () => throw ArgumentError('Status lot tidak dikenal: $value'),
      );
}

enum MetodePembayaran {
  tunai('Tunai', 'tunai'),
  transfer('Transfer', 'transfer');

  const MetodePembayaran(this.label, this.dbValue);
  final String label;
  final String dbValue;

  static MetodePembayaran? fromDb(String? value) {
    if (value == null) return null;
    return MetodePembayaran.values.firstWhere(
          (e) => e.dbValue == value,
          orElse: () => throw ArgumentError('Metode pembayaran tidak dikenal: $value'),
        );
  }
}

enum PeriodeLaporan {
  semua('Semua Periode'),
  bulanIni('Bulan Ini'),
  tigaPuluhHari('30 Hari Terakhir');

  const PeriodeLaporan(this.label);
  final String label;
}

class AppException implements Exception {
  const AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

DateTime parseIso(Object? value) => DateTime.parse(value as String);

class Nelayan {
  const Nelayan({this.id, required this.nama, this.telepon, this.alamat, required this.createdAt, this.isDemo = false});
  final int? id;
  final String nama;
  final String? telepon;
  final String? alamat;
  final DateTime createdAt;
  final bool isDemo;

  factory Nelayan.fromMap(Map<String, Object?> m) => Nelayan(
        id: m['id'] as int?,
        nama: m['nama'] as String,
        telepon: m['telepon'] as String?,
        alamat: m['alamat'] as String?,
        createdAt: parseIso(m['createdAt']),
        isDemo: ((m['is_demo'] as int?) ?? 0) == 1,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'nama': nama,
        'telepon': telepon,
        'alamat': alamat,
        'createdAt': createdAt.toIso8601String(),
        'is_demo': isDemo ? 1 : 0,
      };

  Nelayan copyWith({int? id, String? nama, String? telepon, String? alamat, DateTime? createdAt, bool? isDemo}) =>
      Nelayan(
        id: id ?? this.id,
        nama: nama ?? this.nama,
        telepon: telepon ?? this.telepon,
        alamat: alamat ?? this.alamat,
        createdAt: createdAt ?? this.createdAt,
        isDemo: isDemo ?? this.isDemo,
      );
}

class Kapal {
  const Kapal({this.id, required this.nelayanId, required this.nama, this.nomorLambung, required this.createdAt, this.isDemo = false});
  final int? id;
  final int nelayanId;
  final String nama;
  final String? nomorLambung;
  final DateTime createdAt;
  final bool isDemo;

  factory Kapal.fromMap(Map<String, Object?> m) => Kapal(
        id: m['id'] as int?,
        nelayanId: m['nelayanId'] as int,
        nama: m['nama'] as String,
        nomorLambung: m['nomorLambung'] as String?,
        createdAt: parseIso(m['createdAt']),
        isDemo: ((m['is_demo'] as int?) ?? 0) == 1,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'nelayanId': nelayanId,
        'nama': nama,
        'nomorLambung': nomorLambung,
        'createdAt': createdAt.toIso8601String(),
        'is_demo': isDemo ? 1 : 0,
      };
}

class JenisIkan {
  const JenisIkan({this.id, required this.nama, required this.hargaAwalPerKg, required this.createdAt, this.isDemo = false});
  final int? id;
  final String nama;
  final int hargaAwalPerKg;
  final DateTime createdAt;
  final bool isDemo;

  factory JenisIkan.fromMap(Map<String, Object?> m) => JenisIkan(
        id: m['id'] as int?,
        nama: m['nama'] as String,
        hargaAwalPerKg: m['hargaAwalPerKg'] as int,
        createdAt: parseIso(m['createdAt']),
        isDemo: ((m['is_demo'] as int?) ?? 0) == 1,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'nama': nama,
        'hargaAwalPerKg': hargaAwalPerKg,
        'createdAt': createdAt.toIso8601String(),
        'is_demo': isDemo ? 1 : 0,
      };
}

class Lot {
  const Lot({
    this.id,
    required this.nelayanId,
    this.kapalId,
    required this.jenisIkanId,
    required this.beratKg,
    required this.tanggalTangkap,
    this.catatan,
    required this.hargaAwalPerKgSnapshot,
    required this.status,
    required this.createdAt,
    this.closedAt,
    this.berakhirPada,
    this.isDemo = false,
  });

  final int? id;
  final int nelayanId;
  final int? kapalId;
  final int jenisIkanId;
  final double beratKg;
  final DateTime tanggalTangkap;
  final String? catatan;
  final int hargaAwalPerKgSnapshot;
  final LotStatus status;
  final DateTime createdAt;
  final DateTime? closedAt;

  /// Batas waktu lelang. Null untuk lot yang belum dibuka; terisi saat buka lelang.
  final DateTime? berakhirPada;
  final bool isDemo;

  factory Lot.fromMap(Map<String, Object?> m) => Lot(
        id: m['id'] as int?,
        nelayanId: m['nelayanId'] as int,
        kapalId: m['kapalId'] as int?,
        jenisIkanId: m['jenisIkanId'] as int,
        beratKg: (m['beratKg'] as num).toDouble(),
        tanggalTangkap: parseIso(m['tanggalTangkap']),
        catatan: m['catatan'] as String?,
        hargaAwalPerKgSnapshot: m['hargaAwalPerKgSnapshot'] as int,
        status: LotStatus.fromDb(m['status'] as String),
        createdAt: parseIso(m['createdAt']),
        closedAt: m['closedAt'] == null ? null : parseIso(m['closedAt']),
        berakhirPada: m['berakhirPada'] == null ? null : parseIso(m['berakhirPada']),
        isDemo: ((m['is_demo'] as int?) ?? 0) == 1,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'nelayanId': nelayanId,
        'kapalId': kapalId,
        'jenisIkanId': jenisIkanId,
        'beratKg': beratKg,
        'tanggalTangkap': tanggalTangkap.toIso8601String(),
        'catatan': catatan,
        'hargaAwalPerKgSnapshot': hargaAwalPerKgSnapshot,
        'status': status.dbValue,
        'createdAt': createdAt.toIso8601String(),
        'closedAt': closedAt?.toIso8601String(),
        'berakhirPada': berakhirPada?.toIso8601String(),
        'is_demo': isDemo ? 1 : 0,
      };
}

class Penawaran {
  const Penawaran({this.id, required this.lotId, required this.namaPembeli, required this.hargaPerKg, required this.createdAt});
  final int? id;
  final int lotId;
  final String namaPembeli;
  final int hargaPerKg;
  final DateTime createdAt;

  factory Penawaran.fromMap(Map<String, Object?> m) => Penawaran(
        id: m['id'] as int?,
        lotId: m['lotId'] as int,
        namaPembeli: m['namaPembeli'] as String,
        hargaPerKg: m['hargaPerKg'] as int,
        createdAt: parseIso(m['createdAt']),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'lotId': lotId,
        'namaPembeli': namaPembeli,
        'hargaPerKg': hargaPerKg,
        'createdAt': createdAt.toIso8601String(),
      };
}

class HasilLelang {
  const HasilLelang({
    this.id,
    required this.lotId,
    required this.penawaranMenangId,
    required this.namaPemenang,
    required this.hargaMenangPerKg,
    required this.beratKgSnapshot,
    required this.nilaiLelang,
    required this.retribusiNelayan,
    required this.retribusiPembeli,
    required this.diterimaNelayan,
    required this.dibayarPembeli,
    this.metodePembayaran,
    this.nomorReferensi,
    this.tanggalBayar,
    required this.closedAt,
    this.paidAt,
  });

  final int? id;
  final int lotId;
  final int penawaranMenangId;
  final String namaPemenang;
  final int hargaMenangPerKg;
  final double beratKgSnapshot;
  final int nilaiLelang;
  final int retribusiNelayan;
  final int retribusiPembeli;
  final int diterimaNelayan;
  final int dibayarPembeli;
  final MetodePembayaran? metodePembayaran;
  final String? nomorReferensi;
  final DateTime? tanggalBayar;
  final DateTime closedAt;
  final DateTime? paidAt;

  factory HasilLelang.fromMap(Map<String, Object?> m) => HasilLelang(
        id: m['id'] as int?,
        lotId: m['lotId'] as int,
        penawaranMenangId: m['penawaranMenangId'] as int,
        namaPemenang: m['namaPemenang'] as String,
        hargaMenangPerKg: m['hargaMenangPerKg'] as int,
        beratKgSnapshot: (m['beratKgSnapshot'] as num).toDouble(),
        nilaiLelang: m['nilaiLelang'] as int,
        retribusiNelayan: m['retribusiNelayan'] as int,
        retribusiPembeli: m['retribusiPembeli'] as int,
        diterimaNelayan: m['diterimaNelayan'] as int,
        dibayarPembeli: m['dibayarPembeli'] as int,
        metodePembayaran: MetodePembayaran.fromDb(m['metodePembayaran'] as String?),
        nomorReferensi: m['nomorReferensi'] as String?,
        tanggalBayar: m['tanggalBayar'] == null ? null : parseIso(m['tanggalBayar']),
        closedAt: parseIso(m['closedAt']),
        paidAt: m['paidAt'] == null ? null : parseIso(m['paidAt']),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'lotId': lotId,
        'penawaranMenangId': penawaranMenangId,
        'namaPemenang': namaPemenang,
        'hargaMenangPerKg': hargaMenangPerKg,
        'beratKgSnapshot': beratKgSnapshot,
        'nilaiLelang': nilaiLelang,
        'retribusiNelayan': retribusiNelayan,
        'retribusiPembeli': retribusiPembeli,
        'diterimaNelayan': diterimaNelayan,
        'dibayarPembeli': dibayarPembeli,
        'metodePembayaran': metodePembayaran?.dbValue,
        'nomorReferensi': nomorReferensi,
        'tanggalBayar': tanggalBayar?.toIso8601String(),
        'closedAt': closedAt.toIso8601String(),
        'paidAt': paidAt?.toIso8601String(),
      };
}

class LotView {
  const LotView({
    required this.lot,
    required this.nelayan,
    this.kapal,
    required this.jenis,
    required this.penawaranCount,
    this.highestBid,
    this.latestBidAt,
  });
  final Lot lot;
  final Nelayan nelayan;
  final Kapal? kapal;
  final JenisIkan jenis;
  final int penawaranCount;
  final int? highestBid;
  final DateTime? latestBidAt;
}

class BarisLaporan {
  const BarisLaporan({
    required this.nelayan,
    required this.diterimaBersih,
    required this.nilaiLelang,
    required this.retribusiNelayan,
    required this.lotLunas,
    required this.lotMenunggu,
    required this.belumDibayar,
    this.menungguLotId,
  });
  final Nelayan nelayan;
  final int diterimaBersih;
  final int nilaiLelang;
  final int retribusiNelayan;
  final int lotLunas;
  final int lotMenunggu;
  final int belumDibayar;
  final int? menungguLotId;
}

class LaporanData {
  const LaporanData({required this.periode, required this.baris, required this.totalDiterimaBersih, required this.totalLotLunas, required this.totalLotMenunggu});
  final PeriodeLaporan periode;
  final List<BarisLaporan> baris;
  final int totalDiterimaBersih;
  final int totalLotLunas;
  final int totalLotMenunggu;
}

class LotFormData {
  const LotFormData({required this.nelayanId, this.kapalId, required this.jenisIkanId, required this.beratKg, required this.tanggalTangkap, this.catatan});
  final int nelayanId;
  final int? kapalId;
  final int jenisIkanId;
  final double beratKg;
  final DateTime tanggalTangkap;
  final String? catatan;
}
