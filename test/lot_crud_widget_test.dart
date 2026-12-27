import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:lelang_ikan_nelayan/models/models.dart';
import 'package:lelang_ikan_nelayan/providers/providers.dart';
import 'package:lelang_ikan_nelayan/screens/lot_detail_screen.dart';
import 'package:lelang_ikan_nelayan/screens/lot_form_screen.dart';
import 'package:lelang_ikan_nelayan/screens/lot_list_screen.dart';
import 'package:lelang_ikan_nelayan/services/app_database.dart';
import 'package:lelang_ikan_nelayan/services/lelang_repository.dart';
import 'package:lelang_ikan_nelayan/theme/app_theme.dart';
import 'package:lelang_ikan_nelayan/theme/tokens.dart';
import 'package:lelang_ikan_nelayan/widgets/lelang_countdown.dart';
import 'package:lelang_ikan_nelayan/widgets/ui.dart';

LotView _lotView({
  int id = 1,
  LotStatus status = LotStatus.siapLelang,
  DateTime? berakhirPada,
  int nelayanId = 1,
  int? kapalId = 1,
  int jenisIkanId = 1,
  double beratKg = 100,
  String? catatan = 'Catatan lama',
}) {
  final now = DateTime(2026, 12, 27, 10);
  return LotView(
    lot: Lot(
      id: id,
      nelayanId: nelayanId,
      kapalId: kapalId,
      jenisIkanId: jenisIkanId,
      beratKg: beratKg,
      tanggalTangkap: DateTime(2026, 12, 26),
      catatan: catatan,
      hargaAwalPerKgSnapshot: 20000,
      status: status,
      createdAt: now,
      berakhirPada: berakhirPada,
    ),
    nelayan: Nelayan(id: 1, nama: 'Budi Santoso', createdAt: now),
    kapal: Kapal(id: 1, nelayanId: 1, nama: 'KM Sinar Bahari', createdAt: now),
    jenis: JenisIkan(id: 1, nama: 'Tongkol', hargaAwalPerKg: 20000, createdAt: now),
    penawaranCount: 0,
  );
}

class _FakeLotListNotifier extends LotListNotifier {
  _FakeLotListNotifier(this.items);
  final List<LotView> items;
  @override
  Future<List<LotView>> build() async => items;
}

class _FakePenawaranNotifier extends PenawaranNotifier {
  _FakePenawaranNotifier(this.items);
  final List<Penawaran> items;
  @override
  Future<List<Penawaran>> build() async => items;
}

class _FakeHasilLelangNotifier extends HasilLelangNotifier {
  _FakeHasilLelangNotifier(this.items);
  final List<HasilLelang> items;
  @override
  Future<List<HasilLelang>> build() async => items;
}

class _FakeNelayanNotifier extends NelayanNotifier {
  _FakeNelayanNotifier(this.items);
  final List<Nelayan> items;
  @override
  Future<List<Nelayan>> build() async => items;
}

class _FakeKapalNotifier extends KapalNotifier {
  _FakeKapalNotifier(this.items);
  final List<Kapal> items;
  @override
  Future<List<Kapal>> build() async => items;
}

class _FakeJenisIkanNotifier extends JenisIkanNotifier {
  _FakeJenisIkanNotifier(this.items);
  final List<JenisIkan> items;
  @override
  Future<List<JenisIkan>> build() async => items;
}

class _FakeRepository extends LelangRepository {
  _FakeRepository() : super(AppDatabase(databaseName: 'fake_widget_test.db'));

  int? ubahId;
  LotFormData? ubahData;
  int? hapusId;

  @override
  Future<void> ubahLot(int id, LotFormData data) async {
    ubahId = id;
    ubahData = data;
  }

  @override
  Future<void> hapusLot(int id) async {
    hapusId = id;
  }
}

List<Nelayan> _nelayan() {
  final t = DateTime(2026, 12, 27);
  return [
    Nelayan(id: 1, nama: 'Budi Santoso', createdAt: t),
    Nelayan(id: 2, nama: 'Made Wirawan', createdAt: t),
  ];
}

List<Kapal> _kapal() {
  final t = DateTime(2026, 12, 27);
  return [
    Kapal(id: 1, nelayanId: 1, nama: 'KM Sinar Bahari', createdAt: t),
    Kapal(id: 2, nelayanId: 2, nama: 'KM Segara Jaya', createdAt: t),
  ];
}

List<JenisIkan> _jenis() {
  final t = DateTime(2026, 12, 27);
  return [
    JenisIkan(id: 1, nama: 'Tongkol', hargaAwalPerKg: 20000, createdAt: t),
    JenisIkan(id: 2, nama: 'Cakalang', hargaAwalPerKg: 18000, createdAt: t),
  ];
}

ProviderScope _scope({
  required Widget child,
  required LotView lot,
  required _FakeRepository repo,
  List<Penawaran> bids = const [],
  List<HasilLelang> hasil = const [],
}) =>
    ProviderScope(
      overrides: [
        lotListProvider.overrideWith(() => _FakeLotListNotifier([lot])),
        penawaranProvider.overrideWith(() => _FakePenawaranNotifier(bids)),
        hasilLelangProvider.overrideWith(() => _FakeHasilLelangNotifier(hasil)),
        nelayanProvider.overrideWith(() => _FakeNelayanNotifier(_nelayan())),
        kapalProvider.overrideWith(() => _FakeKapalNotifier(_kapal())),
        jenisIkanProvider.overrideWith(() => _FakeJenisIkanNotifier(_jenis())),
        repositoryProvider.overrideWithValue(repo),
      ],
      child: child,
    );

MaterialApp _routerApp(GoRouter router, {double textScale = 1.0}) => MaterialApp.router(
      theme: AppTheme.build(),
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    );

GoRouter _router({String initialLocation = '/lot-detail/1'}) => GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: '/lot-list',
          builder: (_, state) => LotListScreen(pesan: state.uri.queryParameters['pesan']),
        ),
        GoRoute(
          path: '/lot-detail/:id',
          builder: (_, state) => LotDetailScreen(rawId: state.pathParameters['id']),
        ),
        GoRoute(
          path: '/lot-form',
          builder: (_, state) => LotFormScreen(rawId: state.uri.queryParameters['id']),
        ),
      ],
    );

void main() {
  testWidgets('detail Siap menampilkan Ubah dan Hapus, dialog hapus menyebut aksi dan lot, batal tidak menghapus', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = _FakeRepository();
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _scope(lot: _lotView(), repo: repo, child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('detail-ubah-lot')), findsOneWidget);
    expect(find.byKey(const ValueKey('detail-hapus-lot')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('detail-hapus-lot')));
    await tester.pumpAndSettle();
    expect(find.text('Hapus Lot Tongkol 100 kg?'), findsOneWidget);
    expect(find.textContaining('berstatus Siap Lelang dan belum memiliki penawaran'), findsOneWidget);
    expect(find.byKey(const ValueKey('dialog-hapus-lot')), findsOneWidget);
    expect(find.byKey(const ValueKey('dialog-hapus-lot-batal')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('dialog-hapus-lot-batal')));
    await tester.pumpAndSettle();
    expect(find.text('Hapus Lot Tongkol 100 kg?'), findsNothing);
    expect(repo.hapusId, isNull);
    expect(find.byKey(const ValueKey('detail-hapus-lot')), findsOneWidget);
  });

  testWidgets('banner lot Siap tidak menyebut TERTINGGI sebelum ada penawaran', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _scope(
        lot: _lotView(),
        repo: _FakeRepository(),
        child: _routerApp(router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('TERTINGGI'), findsNothing);
    expect(find.text('Belum ada'), findsOneWidget);
    expect(find.text('Lelang belum dibuka.'), findsOneWidget);
  });

  testWidgets('banner pemenang memakai waktu buat penawaran pemenang dan fallback menyebut waktu tutup', (tester) async {
    final bids = [
      Penawaran(
        id: 11,
        lotId: 1,
        namaPembeli: 'Haji Mahmud',
        hargaPerKg: 22000,
        createdAt: DateTime(2026, 12, 27, 9, 30),
      ),
    ];
    final hasil = HasilLelang(
      id: 1,
      lotId: 1,
      penawaranMenangId: 11,
      namaPemenang: 'Haji Mahmud',
      hargaMenangPerKg: 22000,
      beratKgSnapshot: 100,
      nilaiLelang: 2200000,
      retribusiNelayan: 55000,
      retribusiPembeli: 55000,
      diterimaNelayan: 2145000,
      dibayarPembeli: 2255000,
      closedAt: DateTime(2026, 12, 27, 9, 45),
    );
    var router = _router();
    await tester.pumpWidget(
      _scope(
        lot: _lotView(status: LotStatus.menungguBayar),
        repo: _FakeRepository(),
        bids: bids,
        hasil: [hasil],
        child: _routerApp(router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Harga menang dari Haji Mahmud pukul 09.30'), findsOneWidget);
    expect(find.textContaining('09.45'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();

    final hasilTanpaBid = HasilLelang(
      id: 2,
      lotId: 1,
      penawaranMenangId: 99,
      namaPemenang: 'Haji Mahmud',
      hargaMenangPerKg: 22000,
      beratKgSnapshot: 100,
      nilaiLelang: 2200000,
      retribusiNelayan: 55000,
      retribusiPembeli: 55000,
      diterimaNelayan: 2145000,
      dibayarPembeli: 2255000,
      closedAt: DateTime(2026, 12, 27, 9, 45),
    );
    router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _scope(
        lot: _lotView(status: LotStatus.menungguBayar),
        repo: _FakeRepository(),
        hasil: [hasilTanpaBid],
        child: _routerApp(router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Harga menang dari Haji Mahmud, ditutup pukul 09.45'), findsOneWidget);
  });

  testWidgets('detail Siap 390dp memakai dua kolom Ubah dan Hapus di bawah Buka Lelang dengan jarak sp2', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _scope(
        lot: _lotView(),
        repo: _FakeRepository(),
        child: _routerApp(router),
      ),
    );
    await tester.pumpAndSettle();

    final buka = tester.getRect(find.byKey(const ValueKey('detail-buka-lelang')));
    final ubah = tester.getRect(find.byKey(const ValueKey('detail-ubah-lot')));
    final hapus = tester.getRect(find.byKey(const ValueKey('detail-hapus-lot')));
    expect(ubah.top, closeTo(hapus.top, 0.01));
    expect(hapus.left - ubah.right, closeTo(AppSpacing.sp2, 0.01));
    expect(ubah.top - buka.bottom, closeTo(AppSpacing.sp2, 0.01));
    expect(buka.width, closeTo(ubah.width + AppSpacing.sp2 + hapus.width, 0.01));
    expect(buka.width, greaterThan(ubah.width));
    expect(ubah.height, greaterThanOrEqualTo(AppSizes.sentuhMin));
    expect(hapus.height, greaterThanOrEqualTo(AppSizes.sentuhMin));
    expect(buka.height, greaterThanOrEqualTo(AppSizes.sentuhMin));
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail Siap 320dp tetap dua kolom tanpa overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _scope(
        lot: _lotView(),
        repo: _FakeRepository(),
        child: _routerApp(router),
      ),
    );
    await tester.pumpAndSettle();

    final buka = tester.getRect(find.byKey(const ValueKey('detail-buka-lelang')));
    final ubah = tester.getRect(find.byKey(const ValueKey('detail-ubah-lot')));
    final hapus = tester.getRect(find.byKey(const ValueKey('detail-hapus-lot')));
    expect(ubah.top, closeTo(hapus.top, 0.01));
    expect(hapus.left - ubah.right, closeTo(AppSpacing.sp2, 0.01));
    expect(ubah.top - buka.bottom, closeTo(AppSpacing.sp2, 0.01));
    expect(ubah.height, greaterThanOrEqualTo(AppSizes.sentuhMin));
    expect(hapus.height, greaterThanOrEqualTo(AppSizes.sentuhMin));
    expect(hapus.right, lessThanOrEqualTo(320 - AppSpacing.tepiHalaman + 0.01));
    expect(tester.renderObject<RenderParagraph>(find.text('Ubah Lot')).didExceedMaxLines, isFalse);
    expect(tester.renderObject<RenderParagraph>(find.text('Hapus Lot')).didExceedMaxLines, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('aksi lot Siap pada lebar 320dp dan skala teks 200 persen menumpuk tanpa overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2.0)),
          child: child!,
        ),
        home: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tepiHalaman),
              child: Center(
                child: LotSiapActions(
                  busyMembuka: false,
                  busyMenghapus: false,
                  onBuka: () {},
                  onUbah: () {},
                  onHapus: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final buka = tester.getRect(find.byKey(const ValueKey('detail-buka-lelang')));
    final ubah = tester.getRect(find.byKey(const ValueKey('detail-ubah-lot')));
    final hapus = tester.getRect(find.byKey(const ValueKey('detail-hapus-lot')));
    expect(ubah.top, greaterThan(buka.bottom));
    expect(hapus.top, greaterThan(ubah.bottom));
    expect(ubah.top - buka.bottom, closeTo(AppSpacing.sp2, 0.01));
    expect(hapus.top - ubah.bottom, closeTo(AppSpacing.sp2, 0.01));
    expect(ubah.width, closeTo(buka.width, 0.01));
    expect(hapus.width, closeTo(buka.width, 0.01));
    expect(ubah.height, greaterThanOrEqualTo(AppSizes.sentuhMin));
    expect(hapus.height, greaterThanOrEqualTo(AppSizes.sentuhMin));
    expect(tester.renderObject<RenderParagraph>(find.text('Ubah Lot')).didExceedMaxLines, isFalse);
    expect(tester.renderObject<RenderParagraph>(find.text('Hapus Lot')).didExceedMaxLines, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dialog hapus lot Siap pada 320dp tetap terbaca dan tombolnya dapat diketuk', (tester) async {
    tester.view.physicalSize = const Size(320, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _scope(
        lot: _lotView(),
        repo: _FakeRepository(),
        child: _routerApp(router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('detail-hapus-lot')));
    await tester.tap(find.byKey(const ValueKey('detail-hapus-lot')));
    await tester.pumpAndSettle();
    expect(find.text('Hapus Lot Tongkol 100 kg?'), findsOneWidget);
    expect(find.textContaining('berstatus Siap Lelang'), findsOneWidget);
    expect(find.byKey(const ValueKey('dialog-hapus-lot')), findsOneWidget);
    expect(find.byKey(const ValueKey('dialog-hapus-lot-batal')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('dialog-hapus-lot-batal')));
    await tester.pumpAndSettle();
  });

  testWidgets('konfirmasi hapus lot Siap memanggil repository dan kembali ke daftar dengan pesan sukses', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = _FakeRepository();
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _scope(lot: _lotView(), repo: repo, child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('detail-hapus-lot')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('dialog-hapus-lot')));
    await tester.pumpAndSettle();
    expect(repo.hapusId, 1);
    expect(find.byKey(const ValueKey('lot-list-pesan')), findsOneWidget);
    expect(find.text('Lot Tongkol 100 kg berhasil dihapus.'), findsOneWidget);
    expect(find.byKey(const ValueKey('lot-card-1')), findsOneWidget);
  });

  testWidgets('detail status selain Siap tidak menampilkan tombol Ubah atau Hapus', (tester) async {
    for (final status in [
      LotStatus.lelangBerlangsung,
      LotStatus.menungguBayar,
      LotStatus.lunas,
      LotStatus.tidakTerjual,
    ]) {
      final router = _router();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        _scope(
          lot: _lotView(status: status),
          repo: _FakeRepository(),
          child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('detail-ubah-lot')), findsNothing, reason: 'Ubah tidak boleh muncul untuk ${status.label}');
      expect(find.byKey(const ValueKey('detail-hapus-lot')), findsNothing, reason: 'Hapus tidak boleh muncul untuk ${status.label}');
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('detail Berlangsung menampilkan hitung mundur dalam semantik pembaca layar', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    final router = _router();
    addTearDown(router.dispose);
    final countdown = _lotView(
      status: LotStatus.lelangBerlangsung,
      berakhirPada: DateTime.now().add(const Duration(minutes: 4, seconds: 30)),
    );
    await tester.pumpWidget(
      _scope(
        lot: countdown,
        repo: _FakeRepository(),
        child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('detail-countdown')), findsOneWidget);
    expect(find.byType(LelangCountdown), findsOneWidget);
    expect(find.byKey(const ValueKey('countdown-teks')), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^Sisa waktu lelang \d+ menit$')),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    semantics.dispose();
  });

  testWidgets('form ubah mengisi nilai awal, mengosongkan kapal yang tidak cocok dengan pemberitahuan, lalu menyimpan dan kembali dengan pesan sukses', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = _FakeRepository();
    final router = _router(initialLocation: '/lot-form?id=1');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _scope(lot: _lotView(), repo: repo, child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ubah Lot'), findsOneWidget);
    expect(find.text('Simpan Perubahan'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('KM Sinar Bahari'), findsOneWidget);
    expect(find.text('Tongkol'), findsOneWidget);
    expect(tester.widget<AppFormField>(find.byKey(const ValueKey('lot-form-berat'))).controller?.text, '100');
    expect(tester.widget<AppFormField>(find.byKey(const ValueKey('lot-form-catatan'))).controller?.text, 'Catatan lama');
    expect(find.text('Harga awal Tongkol: Rp20.000 per kg (snapshot lot)'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lot-form-nelayan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pick-nelayan-2')));
    await tester.pumpAndSettle();
    expect(find.text('Tanpa kapal terdaftar'), findsOneWidget);
    expect(find.text('Kapal dikosongkan karena nelayan berubah.'), findsOneWidget);
    expect(find.bySemanticsLabel('Kapal: Tanpa kapal terdaftar. Kapal dikosongkan karena nelayan berubah.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lot-form-jenis')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pick-jenis-2')));
    await tester.pumpAndSettle();
    expect(find.text('Harga awal Cakalang: Rp18.000 per kg'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lot-form-simpan')));
    await tester.pumpAndSettle();
    expect(repo.ubahId, 1);
    expect(repo.ubahData?.nelayanId, 2);
    expect(repo.ubahData?.kapalId, isNull);
    expect(repo.ubahData?.jenisIkanId, 2);
    expect(repo.ubahData?.beratKg, 100);
    expect(find.byKey(const ValueKey('lot-list-pesan')), findsOneWidget);
    expect(find.text('Lot Cakalang 100 kg berhasil diubah.'), findsOneWidget);
  });
}
