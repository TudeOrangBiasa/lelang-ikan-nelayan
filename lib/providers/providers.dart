import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../services/app_database.dart';
import '../services/lelang_repository.dart';

/// Database sqflite tunggal untuk seluruh aplikasi.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Repository lokal; satu-satunya pintu tulis baca data.
final repositoryProvider = Provider<LelangRepository>((ref) {
  return LelangRepository(ref.watch(appDatabaseProvider));
});

/// Penanda revisi data. Setiap mutasi memanggil [bump] sehingga seluruh
/// AsyncNotifier koleksi memuat ulang data dari sqflite.
class DataRevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final dataRevisionProvider = NotifierProvider<DataRevisionNotifier, int>(
  DataRevisionNotifier.new,
);

/// Status Mode Demo yang persisten di app_settings. Semua koleksi memakai
/// dataRevisionProvider sehingga ikut segar sesudah toggle.
class DemoModeNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() {
    ref.watch(dataRevisionProvider);
    return ref.read(repositoryProvider).demoModeEnabled();
  }

  Future<void> setEnabled(bool enabled) async {
    final repo = ref.read(repositoryProvider);
    if (enabled) {
      await repo.aktifkanModeDemo();
    } else {
      await repo.matikanModeDemo();
    }
    ref.read(dataRevisionProvider.notifier).bump();
    state = AsyncData(await repo.demoModeEnabled());
  }
}

final demoModeProvider = AsyncNotifierProvider<DemoModeNotifier, bool>(
  DemoModeNotifier.new,
);

/// Koleksi Nelayan.
class NelayanNotifier extends AsyncNotifier<List<Nelayan>> {
  @override
  Future<List<Nelayan>> build() {
    ref.watch(dataRevisionProvider);
    return ref.read(repositoryProvider).listNelayan();
  }
}

final nelayanProvider = AsyncNotifierProvider<NelayanNotifier, List<Nelayan>>(
  NelayanNotifier.new,
);

/// Koleksi Kapal.
class KapalNotifier extends AsyncNotifier<List<Kapal>> {
  @override
  Future<List<Kapal>> build() {
    ref.watch(dataRevisionProvider);
    return ref.read(repositoryProvider).listKapal();
  }
}

final kapalProvider = AsyncNotifierProvider<KapalNotifier, List<Kapal>>(
  KapalNotifier.new,
);

/// Koleksi Jenis Ikan.
class JenisIkanNotifier extends AsyncNotifier<List<JenisIkan>> {
  @override
  Future<List<JenisIkan>> build() {
    ref.watch(dataRevisionProvider);
    return ref.read(repositoryProvider).listJenisIkan();
  }
}

final jenisIkanProvider = AsyncNotifierProvider<JenisIkanNotifier, List<JenisIkan>>(
  JenisIkanNotifier.new,
);

/// Koleksi lot beserta relasi dan ringkasan penawaran.
class LotListNotifier extends AsyncNotifier<List<LotView>> {
  @override
  Future<List<LotView>> build() {
    ref.watch(dataRevisionProvider);
    return ref.read(repositoryProvider).listLotViews();
  }
}

final lotListProvider = AsyncNotifierProvider<LotListNotifier, List<LotView>>(
  LotListNotifier.new,
);

/// Koleksi seluruh penawaran (diurutkan terbaru dulu di repository).
class PenawaranNotifier extends AsyncNotifier<List<Penawaran>> {
  @override
  Future<List<Penawaran>> build() {
    ref.watch(dataRevisionProvider);
    return ref.read(repositoryProvider).listPenawaran();
  }
}

final penawaranProvider = AsyncNotifierProvider<PenawaranNotifier, List<Penawaran>>(
  PenawaranNotifier.new,
);

/// Koleksi hasil lelang terjual.
class HasilLelangNotifier extends AsyncNotifier<List<HasilLelang>> {
  @override
  Future<List<HasilLelang>> build() {
    ref.watch(dataRevisionProvider);
    return ref.read(repositoryProvider).listHasilLelang();
  }
}

final hasilLelangProvider = AsyncNotifierProvider<HasilLelangNotifier, List<HasilLelang>>(
  HasilLelangNotifier.new,
);

/// Laporan penerimaan per nelayan. Periode disimpan di notifier agar pergantian
/// periode mengganti angka seketika tanpa keadaan loading di tengah layar.
class LaporanNotifier extends AsyncNotifier<LaporanData> {
  PeriodeLaporan _periode = PeriodeLaporan.semua;

  @override
  Future<LaporanData> build() {
    ref.watch(dataRevisionProvider);
    return ref.read(repositoryProvider).laporan(_periode);
  }

  Future<void> gantiPeriode(PeriodeLaporan periode) async {
    _periode = periode;
    final next = await AsyncValue.guard(() => ref.read(repositoryProvider).laporan(periode));
    if (ref.mounted) state = next;
  }
}

final laporanProvider = AsyncNotifierProvider<LaporanNotifier, LaporanData>(
  LaporanNotifier.new,
);
