import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  testWidgets('detail Siap menampilkan chip kode, estimasi, kartu kesiapan, dan satu aksi bawah tanpa teks keadaan lama', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    final repo = _FakeRepository();
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _scope(lot: _lotView(), repo: repo, child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('detail-kode-lot')), findsOneWidget);
    expect(find.text('Lot #01'), findsOneWidget);
    expect(find.bySemanticsLabel('Lot nomor 1'), findsOneWidget);
    expect(find.text('Estimasi harga awal'), findsOneWidget);
    expect(find.text('Rp2.000.000'), findsOneWidget, reason: 'Estimasi harus 100 kg dikali snapshot Rp20.000');
    expect(find.byKey(const ValueKey('detail-estimasi-nilai')), findsOneWidget);

    expect(find.byKey(const ValueKey('detail-kartu-siap')), findsOneWidget);
    expect(find.text('Lelang belum dibuka'), findsOneWidget);
    expect(find.text('Periksa berat dan harga awal.'), findsOneWidget);
    expect(find.text('Riwayat muncul setelah dibuka.'), findsOneWidget);

    expect(find.text('Belum ada'), findsNothing, reason: 'Hero kosong lama tidak boleh tampil pada fase Siap');
    expect(find.text('Belum ada penawaran masuk.'), findsNothing);
    expect(find.text('Belum ada penawaran.'), findsNothing);
    expect(find.text('0 penawaran'), findsNothing);
    expect(find.text('Riwayat penawaran'), findsNothing);
    expect(find.text('Lot siap dilelang. Buka lelang agar penawaran dapat dicatat.'), findsNothing);
    expect(find.text('TERTINGGI'), findsNothing);

    expect(find.byKey(const ValueKey('detail-ubah-lot')), findsOneWidget);
    expect(find.byKey(const ValueKey('detail-aksi-lainnya')), findsOneWidget);
    expect(find.bySemanticsLabel('Ubah Lot'), findsOneWidget);
    expect(find.bySemanticsLabel('Aksi lot lainnya'), findsOneWidget);
    expect(find.text('Ubah Lot'), findsNothing, reason: 'Ubah Lot hanya tombol ikon header, bukan teks di lembar bawah');
    expect(find.text('Hapus Lot'), findsNothing, reason: 'Hapus Lot hanya item menu overflow, bukan tombol di lembar bawah');

    final buka = tester.getRect(find.byKey(const ValueKey('detail-buka-lelang')));
    expect(buka.width, closeTo(390 - AppSpacing.tepiHalaman * 2 - 2, 0.01), reason: 'Buka Lelang harus selebar penuh');
    expect(buka.height, greaterThanOrEqualTo(AppSizes.tinggiTombol));
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('detail Siap: tombol edit header membuka formulir Ubah Lot', (tester) async {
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
        child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('detail-ubah-lot')));
    await tester.pumpAndSettle();
    expect(find.text('Simpan Perubahan'), findsOneWidget);
    expect(find.text('Ubah Lot'), findsOneWidget);
  });

  testWidgets('detail Siap: overflow membuka menu Hapus Lot lalu dialog, batal mempertahankan lot', (tester) async {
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

    await tester.tap(find.byKey(const ValueKey('detail-aksi-lainnya')));
    await tester.pumpAndSettle();
    expect(find.text('Hapus Lot'), findsOneWidget, reason: 'Menu overflow harus berisi item Hapus Lot');
    await tester.tap(find.byKey(const ValueKey('detail-hapus-lot')));
    await tester.pumpAndSettle();
    expect(find.text('Lot #01'), findsOneWidget, reason: 'Chip kode lot pada header harus tampil sebelum dialog dibuka');
    expect(find.text('Hapus Lot #01 (Tongkol, 100 kg)'), findsOneWidget, reason: 'Judul dialog harus memakai kode lot yang sama dengan chip pada header layar yang sama');
    expect(find.textContaining('berstatus Siap Lelang dan belum memiliki penawaran'), findsOneWidget);
    expect(find.byKey(const ValueKey('dialog-hapus-lot')), findsOneWidget);
    expect(find.byKey(const ValueKey('dialog-hapus-lot-batal')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('dialog-hapus-lot-batal')));
    await tester.pumpAndSettle();
    expect(find.text('Hapus Lot #01 (Tongkol, 100 kg)'), findsNothing);
    expect(repo.hapusId, isNull);
    expect(find.byKey(const ValueKey('detail-aksi-lainnya')), findsOneWidget);
    expect(find.byKey(const ValueKey('detail-ubah-lot')), findsOneWidget);
  });

  testWidgets('detail Siap: menu overflow berjarak 4 sampai 8dp di bawah tombol pemicu tanpa menutup tombol header dan judul', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final width in [320.0, 390.0, 393.0]) {
      tester.view.physicalSize = Size(width, 844);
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
      final trigger = tester.getRect(find.byKey(const ValueKey('detail-aksi-lainnya')));
      final edit = tester.getRect(find.byKey(const ValueKey('detail-ubah-lot')));
      final judul = tester.getRect(find.byKey(const ValueKey('detail-judul')));
      await tester.tap(find.byKey(const ValueKey('detail-aksi-lainnya')));
      await tester.pumpAndSettle();
      expect(find.text('Hapus Lot'), findsOneWidget, reason: 'Menu overflow harus terbuka pada lebar $width');
      final menu = tester.getRect(
        find.ancestor(of: find.byKey(const ValueKey('detail-hapus-lot')), matching: find.byType(Material)).first,
      );
      final gap = menu.top - trigger.bottom;
      expect(gap, inInclusiveRange(4, 8), reason: 'Celah tepi bawah tombol overflow ke tepi atas menu harus 4 sampai 8dp pada lebar $width; menu=$menu trigger=$trigger');
      expect(menu.overlaps(trigger), isFalse, reason: 'Menu tidak boleh menimpa tombol overflow pada lebar $width');
      expect(menu.overlaps(edit), isFalse, reason: 'Menu tidak boleh menimpa tombol edit pada lebar $width');
      expect(menu.top, greaterThanOrEqualTo(judul.bottom - 0.01), reason: 'Menu tidak boleh menutup baris judul pada lebar $width');
      expect(menu.right, closeTo(trigger.right, 1.0), reason: 'Menu harus sejajar kanan terhadap tombol pemicu pada lebar $width');
      expect(menu.left, greaterThanOrEqualTo(-0.01));
      expect(menu.right, lessThanOrEqualTo(width - 8 + 0.01), reason: 'Menu harus di dalam batas layar pada lebar $width');
      expect(tester.takeException(), isNull);
      await tester.tapAt(const Offset(10, 700));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('detail Siap: tombol header dapat difokuskan dan diaktifkan dengan keyboard, menu kembali fokus sesudah Escape', (tester) async {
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
        child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;

    Finder gestureDari(String key) => find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(GestureDetector),
        ).first;

    final overflowGesture = gestureDari('detail-aksi-lainnya');
    Focus.of(tester.element(overflowGesture)).requestFocus();
    await tester.pumpAndSettle();
    expect(Focus.of(tester.element(gestureDari('detail-aksi-lainnya'))).hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Hapus Lot'), findsOneWidget, reason: 'Enter pada overflow harus membuka menu');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Hapus Lot'), findsNothing);
    expect(
      Focus.of(tester.element(gestureDari('detail-aksi-lainnya'))).hasFocus,
      isTrue,
      reason: 'Fokus harus kembali ke tombol overflow sesudah menu ditutup',
    );

    Focus.of(tester.element(gestureDari('detail-ubah-lot'))).requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('Simpan Perubahan'), findsOneWidget, reason: 'Spasi pada tombol edit harus membuka formulir ubah');
  });

  testWidgets('fase Berlangsung tetap menampilkan TERTINGGI dan riwayat tanpa kartu kesiapan', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = _router();
    addTearDown(router.dispose);
    final now = DateTime(2026, 12, 27, 10);
    await tester.pumpWidget(
      _scope(
        lot: _lotView(
          status: LotStatus.lelangBerlangsung,
          berakhirPada: now.add(const Duration(minutes: 5)),
        ),
        repo: _FakeRepository(),
        bids: [
          Penawaran(id: 1, lotId: 1, namaPembeli: 'Budi Santoso', hargaPerKg: 21000, createdAt: now),
        ],
        child: _routerApp(router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('TERTINGGI'), findsOneWidget);
    expect(find.text('Riwayat penawaran'), findsOneWidget);
    expect(find.byKey(const ValueKey('detail-kartu-siap')), findsNothing);
    expect(find.byKey(const ValueKey('detail-ubah-lot')), findsNothing);
    expect(find.byKey(const ValueKey('detail-aksi-lainnya')), findsNothing);
    expect(find.text('Estimasi harga awal'), findsNothing);
    expect(find.text('Lot #01'), findsNothing);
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

  testWidgets('detail Siap 390dp: tombol header 48dp di kanan judul dan Buka Lelang satu baris selebar halaman', (tester) async {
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

    final judul = tester.getRect(find.byKey(const ValueKey('detail-judul')));
    final ubah = tester.getRect(find.byKey(const ValueKey('detail-ubah-lot')));
    final lainnya = tester.getRect(find.byKey(const ValueKey('detail-aksi-lainnya')));
    expect(ubah.width, greaterThanOrEqualTo(AppSizes.sentuhMin));
    expect(ubah.height, greaterThanOrEqualTo(AppSizes.sentuhMin));
    expect(lainnya.width, greaterThanOrEqualTo(AppSizes.sentuhMin));
    expect(lainnya.height, greaterThanOrEqualTo(AppSizes.sentuhMin));
    expect(ubah.right, lessThanOrEqualTo(lainnya.left + 0.01));
    expect(lainnya.right, closeTo(390 - AppSpacing.tepiHalaman, 0.01), reason: 'Overflow harus berhenti pada garis tepi halaman kanan');
    expect(judul.right, lessThanOrEqualTo(ubah.left + 0.01), reason: 'Judul tidak boleh mendorong tombol header keluar');

    final buka = tester.getRect(find.byKey(const ValueKey('detail-buka-lelang')));
    // Lebar halaman dikurangi padding 20 dua sisi dan batas lembar 1px dua sisi.
    expect(buka.width, closeTo(390 - AppSpacing.tepiHalaman * 2 - 2, 0.01));
    expect(buka.left, closeTo(AppSpacing.tepiHalaman + 1, 0.01));
    expect(buka.height, greaterThanOrEqualTo(AppSizes.tinggiTombol));
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail Siap pada 320dp skala teks 200 persen tidak overflow dan permukaan preflight utuh', (tester) async {
    // Tinggi viewport diperbesar khusus harness ini karena font uji Ahem
    // membungkus teks jauh lebih tinggi daripada Roboto perangkat; lebar
    // 320dp dan skala 200 persen adalah permukaan yang diuji.
    tester.view.physicalSize = const Size(320, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _scope(
        lot: _lotView(),
        repo: _FakeRepository(),
        child: _routerApp(router, textScale: 2.0),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull, reason: 'Tidak boleh ada overflow pada 320dp skala teks 200 persen');

    final judul = tester.getRect(find.byKey(const ValueKey('detail-judul')));
    final ubah = tester.getRect(find.byKey(const ValueKey('detail-ubah-lot')));
    final lainnya = tester.getRect(find.byKey(const ValueKey('detail-aksi-lainnya')));
    expect(ubah.width, greaterThanOrEqualTo(AppSizes.sentuhMin));
    expect(lainnya.width, greaterThanOrEqualTo(AppSizes.sentuhMin));
    expect(ubah.right, lessThanOrEqualTo(lainnya.left + 0.01));
    expect(lainnya.right, lessThanOrEqualTo(320 - AppSpacing.tepiHalaman + 0.01), reason: 'Tombol header tidak boleh keluar layar');
    expect(judul.right, lessThanOrEqualTo(ubah.left + 0.01), reason: 'Judul tidak boleh mendorong tombol header keluar');
    expect(tester.widget<Text>(find.byKey(const ValueKey('detail-judul'))).data, 'Tongkol');

    expect(find.text('Lot #01'), findsOneWidget);
    final chip = tester.getRect(find.byKey(const ValueKey('detail-kode-lot')));
    expect(chip.left, greaterThanOrEqualTo(AppSpacing.tepiHalaman - 0.01));
    expect(chip.right, lessThanOrEqualTo(320 - AppSpacing.tepiHalaman + 0.01));

    expect(find.text('Estimasi harga awal'), findsOneWidget);
    expect(find.text('Rp2.000.000'), findsOneWidget, reason: 'Nominal estimasi harus tampil penuh tanpa ellipsis');
    final kartuRingkasan = tester.getRect(
      find.ancestor(of: find.byKey(const ValueKey('detail-estimasi-nilai')), matching: find.byType(AppCard)).first,
    );
    final estimasi = tester.getRect(find.byKey(const ValueKey('detail-estimasi-nilai')));
    expect(estimasi.left, greaterThanOrEqualTo(kartuRingkasan.left - 0.01));
    expect(estimasi.right, lessThanOrEqualTo(kartuRingkasan.right + 0.01), reason: 'Nominal estimasi harus berada di dalam kartu ringkasan');

    expect(find.text('Lelang belum dibuka'), findsOneWidget);
    expect(find.text('Periksa berat dan harga awal.'), findsOneWidget);
    expect(find.text('Riwayat muncul setelah dibuka.'), findsOneWidget);

    final buka = tester.getRect(find.byKey(const ValueKey('detail-buka-lelang')));
    expect(buka.width, closeTo(320 - AppSpacing.tepiHalaman * 2 - 2, 0.01), reason: 'Buka Lelang harus satu baris selebar halaman');
    expect(buka.height, greaterThanOrEqualTo(AppSizes.tinggiTombol));
    expect(find.text('Ubah Lot'), findsNothing);
    expect(find.text('Hapus Lot'), findsNothing);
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
    await tester.tap(find.byKey(const ValueKey('detail-aksi-lainnya')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('detail-hapus-lot')));
    await tester.pumpAndSettle();
    expect(find.text('Lot #01'), findsOneWidget, reason: 'Chip kode lot pada header harus tampil sebelum dialog dibuka');
    expect(find.text('Hapus Lot #01 (Tongkol, 100 kg)'), findsOneWidget, reason: 'Judul dialog harus memakai kode lot yang sama dengan chip pada header layar yang sama');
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

    await tester.tap(find.byKey(const ValueKey('detail-aksi-lainnya')));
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
      expect(find.byKey(const ValueKey('detail-aksi-lainnya')), findsNothing, reason: 'Overflow tidak boleh muncul untuk ${status.label}');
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
