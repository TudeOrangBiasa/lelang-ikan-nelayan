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
import 'package:lelang_ikan_nelayan/screens/lot_result_screen.dart';
import 'package:lelang_ikan_nelayan/screens/master_data_screen.dart';
import 'package:lelang_ikan_nelayan/screens/report_screen.dart';
import 'package:lelang_ikan_nelayan/theme/app_theme.dart';
import 'package:lelang_ikan_nelayan/theme/tokens.dart';
import 'package:lelang_ikan_nelayan/widgets/overlays.dart';
import 'package:lelang_ikan_nelayan/widgets/ui.dart';

void _noop() {}

bool hasFocusRing(WidgetTester tester) {
  return tester.widgetList<DecoratedBox>(find.byType(DecoratedBox)).any((box) {
    if (box.position != DecorationPosition.foreground) return false;
    final decoration = box.decoration;
    if (decoration is! BoxDecoration) return false;
    final border = decoration.border;
    if (border is! Border) return false;
    return border.top.color == AppColors.fokus && border.top.width == 2;
  });
}

Future<void> pumpControl(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(),
      home: Scaffold(body: Center(child: child)),
    ),
  );
  await tester.pump();
  FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
}

LotView sampleLot({
  int id = 1,
  String jenis = 'Tongkol',
  String nelayan = 'Budi Santoso',
  LotStatus status = LotStatus.lelangBerlangsung,
  DateTime? createdAt,
}) {
  final now = DateTime.now();
  return LotView(
    lot: Lot(
      id: id,
      nelayanId: 1,
      kapalId: 1,
      jenisIkanId: 1,
      beratKg: 100,
      tanggalTangkap: now,
      hargaAwalPerKgSnapshot: 20000,
      status: status,
      createdAt: createdAt ?? now,
    ),
    nelayan: Nelayan(id: 1, nama: nelayan, createdAt: now),
    kapal: Kapal(id: 1, nelayanId: 1, nama: 'KM Sinar Bahari', createdAt: now),
    jenis: JenisIkan(id: 1, nama: jenis, hargaAwalPerKg: 20000, createdAt: now),
    penawaranCount: 1,
    highestBid: 21000,
    latestBidAt: now,
  );
}

class _FakeDemoModeNotifier extends DemoModeNotifier {
  _FakeDemoModeNotifier({this.initial = true});

  final bool initial;

  @override
  Future<bool> build() async => initial;

  @override
  Future<void> setEnabled(bool enabled) async {
    state = AsyncData(enabled);
  }
}

class _FakeLotListNotifier extends LotListNotifier {
  _FakeLotListNotifier(this.items);

  final List<LotView> items;

  @override
  Future<List<LotView>> build() async => items;
}

class _FakeLaporanNotifier extends LaporanNotifier {
  _FakeLaporanNotifier(this.data);

  final LaporanData data;

  @override
  Future<LaporanData> build() async => data;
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

class _SkalaDua extends StatelessWidget {
  const _SkalaDua(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2.0)),
      child: child,
    );
  }
}

Future<void> _pumpHasilSkala200(WidgetTester tester, {required double width}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final now = DateTime.now();
  final lot = sampleLot(id: 1, status: LotStatus.menungguBayar);
  final bids = [
    Penawaran(id: 1, lotId: 1, namaPembeli: 'Budi Santoso', hargaPerKg: 21000, createdAt: now),
  ];
  final hasil = [
    HasilLelang(
      id: 1,
      lotId: 1,
      penawaranMenangId: 1,
      namaPemenang: 'Budi Santoso',
      hargaMenangPerKg: 21000,
      beratKgSnapshot: 100,
      nilaiLelang: 2100000,
      retribusiNelayan: 52500,
      retribusiPembeli: 52500,
      diterimaNelayan: 2047500,
      dibayarPembeli: 2152500,
      closedAt: now,
    ),
  ];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        lotListProvider.overrideWith(() => _FakeLotListNotifier([lot])),
        penawaranProvider.overrideWith(() => _FakePenawaranNotifier(bids)),
        hasilLelangProvider.overrideWith(() => _FakeHasilLelangNotifier(hasil)),
      ],
      child: MaterialApp(
        theme: AppTheme.build(),
        home: MediaQuery(
          data: MediaQueryData(size: Size(width, 900)),
          child: _SkalaDua(const LotResultScreen(rawId: '1')),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _assertHasilUtuh(WidgetTester tester) {
  expect(tester.takeException(), isNull, reason: 'Tidak boleh ada overflow pada skala teks 200 persen');

  final namaPemenang = tester.widget<Text>(find.byKey(const ValueKey('result-pemenang')));
  expect(namaPemenang.data, 'Budi Santoso', reason: 'Nama pemenang harus utuh tanpa ellipsis');
  final hargaMenang = tester.widget<Text>(find.byKey(const ValueKey('result-harga-menang')));
  expect(hargaMenang.data, 'Rp21.000', reason: 'Nominal harga menang harus utuh tanpa ellipsis');

  const labelBaris = [
    'Berat lot',
    'Nilai lelang',
    'Retribusi nelayan 2,5 persen',
    'Diterima nelayan',
    'Retribusi pembeli 2,5 persen',
    'Total bayar pembeli',
  ];
  for (final label in labelBaris) {
    expect(find.text(label), findsOneWidget, reason: 'Label $label harus utuh');
  }
  expect(find.text('Harga menang per kg'), findsWidgets, reason: 'Label harga menang harus utuh');
  expect(find.text('100 kg'), findsWidgets);
  expect(find.text('Rp2.100.000'), findsOneWidget, reason: 'Nilai lelang harus utuh');
  expect(find.text('Rp52.500'), findsNWidgets(2), reason: 'Kedua retribusi harus utuh');
  expect(find.text('Rp2.047.500'), findsOneWidget, reason: 'Diterima nelayan harus utuh');
  expect(find.text('Rp2.152.500'), findsOneWidget, reason: 'Total bayar pembeli harus utuh');
  expect(find.text('Pembayaran'), findsOneWidget);
  expect(find.text('Metode pembayaran'), findsWidgets, reason: 'Keterangan Metode pembayaran harus terbaca penuh');

  final kartuRingkasan = tester.getRect(find.byKey(const ValueKey('result-ringkasan')));
  for (final nilai in ['Rp2.100.000', 'Rp52.500', 'Rp2.047.500', 'Rp2.152.500']) {
    final rect = tester.getRect(find.text(nilai).first);
    expect(rect.left, greaterThanOrEqualTo(kartuRingkasan.left - 0.01), reason: '$nilai harus berada di dalam kartu ringkasan');
    expect(rect.right, lessThanOrEqualTo(kartuRingkasan.right + 0.01), reason: '$nilai harus berada di dalam kartu ringkasan');
  }

  final kartuPemenang = tester.getRect(
    find.ancestor(of: find.byKey(const ValueKey('result-pemenang')), matching: find.byType(AppCard)).first,
  );
  for (final key in ['result-pemenang', 'result-harga-menang']) {
    final rect = tester.getRect(find.byKey(ValueKey(key)));
    expect(rect.left, greaterThanOrEqualTo(kartuPemenang.left - 0.01), reason: '$key harus berada di dalam kartu pemenang');
    expect(rect.right, lessThanOrEqualTo(kartuPemenang.right + 0.01), reason: '$key harus berada di dalam kartu pemenang');
  }

  final kartuPembayaran = tester.getRect(find.byKey(const ValueKey('result-pembayaran')));
  final keterangan = tester.getRect(find.text('Metode pembayaran').first);
  expect(keterangan.left, greaterThanOrEqualTo(kartuPembayaran.left - 0.01));
  expect(keterangan.right, lessThanOrEqualTo(kartuPembayaran.right + 0.01), reason: 'Keterangan Metode pembayaran harus berada di dalam kartu');
}

void main() {
  testWidgets('cincin fokus tampil dari focus node dan Enter serta Spasi aktif', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    var aktivasi = 0;
    await pumpControl(
      tester,
      AppFocusRing(
        focusNode: node,
        enabled: true,
        onActivate: () => aktivasi++,
        child: const SizedBox(width: 120, height: 48),
      ),
    );
    expect(node.hasFocus, isFalse);
    node.requestFocus();
    await tester.pumpAndSettle();
    expect(node.hasFocus, isTrue);
    expect(hasFocusRing(tester), isTrue, reason: 'Cincin 2px primary harus tampil saat focus node melekat');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(aktivasi, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(aktivasi, 2);
    node.unfocus();
    await tester.pumpAndSettle();
    expect(hasFocusRing(tester), isFalse);
  });

  final wrappedControls = <String, Widget Function(VoidCallback)>{
    'PrimaryButton': (onTap) => PrimaryButton(label: 'Simpan Lot', onPressed: onTap),
    'DangerOutlineButton': (onTap) => DangerOutlineButton(label: 'Tutup Lelang', onPressed: onTap),
    'OutlineBlueButton': (onTap) => OutlineBlueButton(label: 'Ubah Lot', onPressed: onTap),
    'TextActionButton': (onTap) => TextActionButton(label: 'Batal', onPressed: onTap),
    'PressableScale': (onTap) => PressableScale(
          semanticLabel: 'Kembali',
          onTap: onTap,
          child: const SizedBox(width: 48, height: 48),
        ),
    'AppCard': (onTap) => AppCard(
          onTap: onTap,
          semanticLabel: 'Buka kartu contoh',
          padding: const EdgeInsets.all(AppSpacing.sp4),
          child: const SizedBox(width: 160, height: 48, child: Center(child: Text('Kartu'))),
        ),
    'CardActionRow': (onTap) => CardActionRow(label: 'Catat Lot', onTap: onTap),
    'PickerRow': (onTap) => PickerRow(label: 'Nelayan', value: 'Budi Santoso', onTap: onTap),
    'TapFieldBox': (onTap) => TapFieldBox(value: '20 Des 2026', onTap: onTap),
    'FilterChipButton': (onTap) => FilterChipButton(label: 'Semua', selected: true, onTap: onTap),
    'AppSegmentControl': (onTap) => SizedBox(
          width: 320,
          child: AppSegmentControl<int>(
            items: const [1, 2, 3],
            selected: 2,
            onChanged: (_) => onTap(),
            keyFor: (item) => ValueKey('segmen-$item'),
            labelFor: (item) => 'Pilihan $item',
            semanticLabel: 'Pilihan segmen',
          ),
        ),
    'PickerOptionTile': (onTap) => PickerOptionTile(title: 'Pilihan', subtitle: 'Keterangan', onTap: onTap),
  };

  for (final entry in wrappedControls.entries) {
    testWidgets('fokus keyboard cincin dan aktivasi ${entry.key}', (tester) async {
      var aktivasi = 0;
      await pumpControl(tester, entry.value(() => aktivasi++));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(hasFocusRing(tester), isTrue, reason: '${entry.key} harus menampilkan cincin fokus 2px primary');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(aktivasi, 1, reason: '${entry.key} harus aktif dengan Enter');
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(aktivasi, 2, reason: '${entry.key} harus aktif dengan Spasi');
    });
  }

  testWidgets('tab bawah menampilkan cincin fokus dan aktif dengan keyboard', (tester) async {
    final router = GoRouter(
      initialLocation: '/lot-list',
      routes: [
        GoRoute(
          path: '/lot-list',
          builder: (_, _) => const Scaffold(body: Center(child: AppBottomNav(active: AppTab.lot))),
        ),
        GoRoute(
          path: '/master-data',
          builder: (_, _) => const Scaffold(body: Center(child: AppBottomNav(active: AppTab.data))),
        ),
        GoRoute(
          path: '/report',
          builder: (_, _) => const Scaffold(body: Center(child: AppBottomNav(active: AppTab.laporan))),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.build(), routerConfig: router));
    await tester.pumpAndSettle();
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(hasFocusRing(tester), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(hasFocusRing(tester), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/master-data');
  });

  testWidgets('tombol nonaktif tidak bereaksi terhadap keyboard', (tester) async {
    await pumpControl(tester, const PrimaryButton(label: 'Simpan Lot', onPressed: null));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(hasFocusRing(tester), isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('spinner menghormati pengurangan gerak', (tester) async {
    Widget loading({required bool reduce}) => MaterialApp(
          theme: AppTheme.build(),
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduce, size: const Size(390, 844)),
            child: const Scaffold(body: LoadingView()),
          ),
        );

    await tester.pumpWidget(loading(reduce: true));
    var indicator = tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator));
    expect(indicator.value, isNotNull, reason: 'Spinner harus statis saat disableAnimations aktif');

    await tester.pumpWidget(loading(reduce: false));
    await tester.pump();
    indicator = tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator));
    expect(indicator.value, isNull, reason: 'Spinner tetap berputar saat gerak normal');

    Widget busyButton({required bool reduce}) => MaterialApp(
          theme: AppTheme.build(),
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduce, size: const Size(390, 844)),
            child: Scaffold(
              body: Center(
                child: PrimaryButton(label: 'Menyimpan', busy: true, onPressed: () {}),
              ),
            ),
          ),
        );

    await tester.pumpWidget(busyButton(reduce: true));
    indicator = tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator));
    expect(indicator.value, isNotNull);
    await tester.pumpWidget(busyButton(reduce: false));
    await tester.pump();
    indicator = tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator));
    expect(indicator.value, isNull);
  });

  testWidgets('lot-list menampilkan label Cari lot, semantik field, tombol hapus 48px, dan daftar dapat digulir', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    final lots = [
      sampleLot(id: 1, jenis: 'Tongkol'),
      sampleLot(id: 2, jenis: 'Cakalang'),
      sampleLot(id: 3, jenis: 'Layang'),
      sampleLot(id: 4, jenis: 'Selar'),
      sampleLot(id: 5, jenis: 'Tuna'),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [lotListProvider.overrideWith(() => _FakeLotListNotifier(lots))],
        child: MaterialApp(theme: AppTheme.build(), home: const LotListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final labelFinder = find.byKey(const ValueKey('lot-cari-label'));
    expect(labelFinder, findsOneWidget);
    expect(find.text('Cari lot'), findsOneWidget);
    final label = tester.widget<Text>(labelFinder);
    expect(label.style?.fontSize, AppFontSizes.keterangan);
    expect(label.style?.color, AppColors.teksSekunder);
    expect(label.style?.fontWeight, FontWeight.w600);

    final field = tester.widget<TextField>(find.byKey(const ValueKey('lot-cari')));
    expect(field.decoration?.hintText, 'Cari jenis ikan, nelayan, atau kapal');
    expect(find.byType(FittedBox), findsNothing);
    expect(find.bySemanticsLabel('Cari lot berdasarkan jenis ikan, nelayan, atau kapal'), findsOneWidget);

    final firstCard = find.byKey(const ValueKey('lot-card-1'));
    expect(firstCard, findsOneWidget);
    expect(tester.getTopLeft(firstCard).dy, lessThan(844));
    expect(tester.getBottomLeft(firstCard).dy, greaterThan(0));

    await tester.enterText(find.byKey(const ValueKey('lot-cari')), 'Tongkol');
    await tester.pumpAndSettle();
    final clear = find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'Hapus pencarian');
    expect(clear, findsOneWidget);
    expect(tester.getSize(clear), const Size(48, 48));
    final fieldRect = tester.getRect(find.byKey(const ValueKey('lot-cari')));
    final clearRect = tester.getRect(clear);
    expect(clearRect.left - fieldRect.right, closeTo(8, 0.01), reason: 'Target hapus pencarian harus berjarak tepat 8dp dari area teks');
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byKey(const ValueKey('lot-cari'))).controller?.text, isEmpty);

    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('label ringkasan lot-list membungkus pada skala teks besar tanpa FittedBox', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [lotListProvider.overrideWith(() => _FakeLotListNotifier([sampleLot()]))],
        child: MaterialApp(
          theme: AppTheme.build(),
          home: const MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2.0), size: Size(390, 844)),
            child: LotListScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FittedBox), findsNothing);
    final summaryLabel = tester.widget<Text>(find.text('Lelang Berlangsung').first);
    expect(summaryLabel.style?.fontSize, AppFontSizes.label);
    expect(summaryLabel.maxLines, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lot-list: ring ringkasan menghitung status lot hari ini dari provider dan membacakan semantik gabungan', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    final kemarin = DateTime.now().subtract(const Duration(days: 1));
    final lots = [
      sampleLot(id: 1, status: LotStatus.lelangBerlangsung),
      sampleLot(id: 2, status: LotStatus.lelangBerlangsung),
      sampleLot(id: 3, status: LotStatus.siapLelang),
      sampleLot(id: 4, status: LotStatus.menungguBayar),
      sampleLot(id: 5, status: LotStatus.lunas),
      sampleLot(id: 6, status: LotStatus.lunas),
      sampleLot(id: 7, status: LotStatus.tidakTerjual),
      sampleLot(id: 8, status: LotStatus.siapLelang, createdAt: kemarin),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [lotListProvider.overrideWith(() => _FakeLotListNotifier(lots))],
        child: MaterialApp(theme: AppTheme.build(), home: const LotListScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(
        'Ringkasan lot hari ini: total 7 lot, Lelang Berlangsung 2, Siap Lelang 1, Menunggu Bayar 1, Lunas 2, Tidak Terjual 1',
      ),
      findsOneWidget,
    );
    final ring = tester.widget<StatusRing>(find.byKey(const ValueKey('ringkasan-ring')));
    expect(ring.total, 7);
    expect(
      [for (final slice in ring.slices) slice.status],
      [
        LotStatus.lelangBerlangsung,
        LotStatus.siapLelang,
        LotStatus.menungguBayar,
        LotStatus.lunas,
        LotStatus.tidakTerjual,
      ],
    );
    expect(
      {for (final slice in ring.slices) slice.status: slice.count},
      {
        LotStatus.lelangBerlangsung: 2,
        LotStatus.siapLelang: 1,
        LotStatus.menungguBayar: 1,
        LotStatus.lunas: 2,
        LotStatus.tidakTerjual: 1,
      },
    );
    expect(find.descendant(of: find.byKey(const ValueKey('ringkasan-ring')), matching: find.text('7')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('ringkasan-ring')), matching: find.text('Lot hari ini')), findsOneWidget);
    expect(tester.getSize(find.byKey(const ValueKey('ringkasan-ring'))), const Size(108, 108));
    final expectedRows = {
      'lelang_berlangsung': ('Lelang Berlangsung', '2'),
      'siap_lelang': ('Siap Lelang', '1'),
      'menunggu_bayar': ('Menunggu Bayar', '1'),
      'lunas': ('Lunas', '2'),
      'tidak_terjual': ('Tidak Terjual', '1'),
    };
    expectedRows.forEach((key, value) {
      final row = find.byKey(ValueKey('ringkasan-baris-$key'));
      expect(row, findsOneWidget);
      expect(find.descendant(of: row, matching: find.text(value.$1)), findsOneWidget);
      expect(find.descendant(of: row, matching: find.text(value.$2)), findsOneWidget);
    });
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('lot-list: ring ringkasan kosong jujur dengan total nol saat tidak ada lot hari ini', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [lotListProvider.overrideWith(() => _FakeLotListNotifier([]))],
        child: MaterialApp(theme: AppTheme.build(), home: const LotListScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Ringkasan lot hari ini: total 0 lot, Lelang Berlangsung 0, Siap Lelang 0'),
      findsOneWidget,
    );
    final ring = tester.widget<StatusRing>(find.byKey(const ValueKey('ringkasan-ring')));
    expect(ring.total, 0);
    expect(ring.slices.every((slice) => slice.count == 0), isTrue);
    expect(find.descendant(of: find.byKey(const ValueKey('ringkasan-ring')), matching: find.text('0')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('ringkasan-ring')), matching: find.text('Lot hari ini')), findsOneWidget);
    expect(find.byKey(const ValueKey('ringkasan-baris-lelang_berlangsung')), findsOneWidget);
    expect(find.byKey(const ValueKey('ringkasan-baris-siap_lelang')), findsOneWidget);
    expect(find.byKey(const ValueKey('ringkasan-baris-lunas')), findsNothing);
    expect(find.byKey(const ValueKey('ringkasan-baris-tidak_terjual')), findsNothing);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('report: pil periode dan strip belum dibayar punya cincin fokus, semantik spesifik, dan aktivasi', (tester) async {
    final now = DateTime.now();
    final data = LaporanData(
      periode: PeriodeLaporan.semua,
      baris: [
        BarisLaporan(
          nelayan: Nelayan(id: 1, nama: 'Budi Santoso', createdAt: now),
          diterimaBersih: 2145000,
          nilaiLelang: 2200000,
          retribusiNelayan: 55000,
          lotLunas: 0,
          lotMenunggu: 2,
          belumDibayar: 4000000,
          menungguLotId: 7,
        ),
      ],
      totalDiterimaBersih: 0,
      totalLotLunas: 0,
      totalLotMenunggu: 2,
    );
    final router = GoRouter(
      initialLocation: '/report',
      routes: [
        GoRoute(
          path: '/report',
          builder: (_, _) => const ReportScreen(),
        ),
        GoRoute(
          path: '/lot-detail/:id',
          builder: (_, state) => Scaffold(body: Text('detail-${state.pathParameters['id']}')),
        ),
      ],
    );
    addTearDown(router.dispose);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [laporanProvider.overrideWith(() => _FakeLaporanNotifier(data))],
        child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsLabel('Belum dibayar 2 lot, Rp4.000.000. Buka detail lot Menunggu Bayar id 7.'),
      findsOneWidget,
    );

    final periodInk = find.byKey(const ValueKey('report-periode'));
    Focus.of(tester.element(periodInk)).requestFocus();
    await tester.pumpAndSettle();
    expect(hasFocusRing(tester), isTrue, reason: 'Pil Periode harus menampilkan cincin fokus');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Pilih Periode'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    final stripInk = find.byKey(const ValueKey('report-belum-dibayar-1'));
    Focus.of(tester.element(stripInk)).requestFocus();
    await tester.pumpAndSettle();
    expect(hasFocusRing(tester), isTrue, reason: 'Strip Belum dibayar harus menampilkan cincin fokus');
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('detail-7'), findsOneWidget);
    semantics.dispose();
  });
  testWidgets('lot-detail: chip Pakai minimum menampilkan cincin fokus dan aktif dengan Enter', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    final lot = sampleLot(id: 1);
    final bids = [
      Penawaran(id: 1, lotId: 1, namaPembeli: 'Budi Santoso', hargaPerKg: 21000, createdAt: now),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          lotListProvider.overrideWith(() => _FakeLotListNotifier([lot])),
          penawaranProvider.overrideWith(() => _FakePenawaranNotifier(bids)),
          hasilLelangProvider.overrideWith(() => _FakeHasilLelangNotifier(const [])),
        ],
        child: MaterialApp(
          theme: AppTheme.build(),
          home: const MediaQuery(
            data: MediaQueryData(size: Size(390, 844)),
            child: LotDetailScreen(rawId: '1'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final chip = find.byKey(const ValueKey('bid-pakai-minimum'));
    expect(chip, findsOneWidget);
    final priceField = find.descendant(
      of: find.byKey(const ValueKey('bid-harga')),
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(priceField).controller?.text, isEmpty);
    Focus.of(tester.element(chip)).requestFocus();
    await tester.pumpAndSettle();
    expect(hasFocusRing(tester), isTrue, reason: 'Chip Pakai harus menampilkan cincin fokus');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(priceField).controller?.text, isNotEmpty);
  });

  testWidgets('lot-result: radio metode menampilkan cincin fokus dan aktif dengan Spasi', (tester) async {
    final now = DateTime.now();
    final lot = sampleLot(id: 1, status: LotStatus.menungguBayar);
    final bids = [
      Penawaran(id: 1, lotId: 1, namaPembeli: 'Budi Santoso', hargaPerKg: 21000, createdAt: now),
    ];
    final hasil = [
      HasilLelang(
        id: 1,
        lotId: 1,
        penawaranMenangId: 1,
        namaPemenang: 'Budi Santoso',
        hargaMenangPerKg: 21000,
        beratKgSnapshot: 100,
        nilaiLelang: 2100000,
        retribusiNelayan: 52500,
        retribusiPembeli: 52500,
        diterimaNelayan: 2047500,
        dibayarPembeli: 2152500,
        closedAt: now,
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          lotListProvider.overrideWith(() => _FakeLotListNotifier([lot])),
          penawaranProvider.overrideWith(() => _FakePenawaranNotifier(bids)),
          hasilLelangProvider.overrideWith(() => _FakeHasilLelangNotifier(hasil)),
        ],
        child: MaterialApp(
          theme: AppTheme.build(),
          home: const MediaQuery(
            data: MediaQueryData(size: Size(390, 844)),
            child: LotResultScreen(rawId: '1'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final transferInk = find.descendant(
      of: find.byKey(const ValueKey('metode-transfer')),
      matching: find.byType(InkWell),
    );
    expect(transferInk, findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const ValueKey('metode-tunai')), matching: find.byIcon(Icons.payments_outlined)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byKey(const ValueKey('metode-transfer')), matching: find.byIcon(Icons.account_balance_outlined)),
      findsOneWidget,
    );
    final paymentTop = tester.getTopLeft(find.byKey(const ValueKey('result-pembayaran'))).dy;
    final historyTop = tester.getTopLeft(find.text('Riwayat penawaran terakhir')).dy;
    expect(paymentTop, lessThan(historyTop), reason: 'Kartu Pembayaran harus berada sebelum Riwayat singkat');
    Focus.of(tester.element(transferInk)).requestFocus();
    await tester.pumpAndSettle();
    expect(hasFocusRing(tester), isTrue, reason: 'Radio metode harus menampilkan cincin fokus');
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bayar-referensi')), findsOneWidget);
  });

  testWidgets('master-data: segmen dan baris menampilkan cincin fokus serta segmen aktif dengan keyboard', (tester) async {
    final now = DateTime.now();
    final nelayan = [Nelayan(id: 1, nama: 'Budi Santoso', alamat: 'Kedonganan', createdAt: now)];
    final kapal = [Kapal(id: 1, nelayanId: 1, nama: 'KM Sinar Bahari', createdAt: now)];
    final jenis = [JenisIkan(id: 1, nama: 'Tongkol', hargaAwalPerKg: 20000, createdAt: now)];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          nelayanProvider.overrideWith(() => _FakeNelayanNotifier(nelayan)),
          kapalProvider.overrideWith(() => _FakeKapalNotifier(kapal)),
          jenisIkanProvider.overrideWith(() => _FakeJenisIkanNotifier(jenis)),
          lotListProvider.overrideWith(() => _FakeLotListNotifier([sampleLot(id: 1)])),
          demoModeProvider.overrideWith(() => _FakeDemoModeNotifier(initial: true)),
        ],
        child: MaterialApp(
          theme: AppTheme.build(),
          home: const MediaQuery(
            data: MediaQueryData(size: Size(390, 844)),
            child: MasterDataScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final rowInk = find.descendant(
      of: find.byKey(const ValueKey('master-row-nelayan-1')),
      matching: find.byType(InkWell),
    );
    expect(rowInk, findsOneWidget);
    Focus.of(tester.element(rowInk)).requestFocus();
    await tester.pumpAndSettle();
    expect(hasFocusRing(tester), isTrue, reason: 'Baris master harus menampilkan cincin fokus');

    final segment = find.byKey(const ValueKey('master-segmen-kapal'));
    Focus.of(tester.element(segment)).requestFocus();
    await tester.pumpAndSettle();
    expect(hasFocusRing(tester), isTrue, reason: 'Segmen master harus menampilkan cincin fokus');
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('Tambah Kapal'), findsOneWidget);
  });


  testWidgets('dialog bersama: target 48, jarak tombol 12, token padding, dan Escape menutup', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    expect(AppDialogSpacing.padding, AppSpacing.sp6);
    expect(AppDialogSpacing.titleGap, AppSpacing.sp3);
    expect(AppDialogSpacing.actionsGap, AppSpacing.sp5);
    expect(AppDialogSpacing.buttonGap, AppSpacing.sp3);
    expect(AppDialogSpacing.stackedButtonGap, AppSpacing.sp2);
    expect(AppDialogSpacing.summaryRowGap, AppSpacing.sp1);

    bool? hasil;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: PrimaryButton(
                key: const ValueKey('buka-dialog'),
                label: 'Buka',
                onPressed: () async {
                  hasil = await showConfirmDialog(
                    context,
                    title: 'Tutup Lelang?',
                    message: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        DialogSummaryRow(label: 'Penawaran tertinggi', value: 'Rp21.000 per kg'),
                        DialogSummaryRow(label: 'Jumlah penawaran', value: '2 penawaran'),
                      ],
                    ),
                    confirmLabel: 'Tutup Lelang',
                    destructive: true,
                    confirmKey: const ValueKey('dialog-ya'),
                    cancelKey: const ValueKey('dialog-batal'),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('buka-dialog')));
    await tester.pumpAndSettle();
    expect(find.text('Tutup Lelang?'), findsOneWidget);
    final ya = tester.getRect(find.byKey(const ValueKey('dialog-ya')));
    final batal = tester.getRect(find.byKey(const ValueKey('dialog-batal')));
    expect(ya.width, greaterThanOrEqualTo(48));
    expect(ya.height, greaterThanOrEqualTo(48));
    expect(batal.width, greaterThanOrEqualTo(48));
    expect(batal.height, greaterThanOrEqualTo(48));
    final gap = ya.left - batal.right;
    expect(gap, greaterThanOrEqualTo(8));
    final card = tester.getRect(
      find.ancestor(of: find.text('Tutup Lelang?'), matching: find.byType(Container)).first,
    );
    expect(card.width, lessThanOrEqualTo(390 - AppSpacing.sp5 * 2));

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Tutup Lelang?'), findsNothing);
    expect(hasil, isFalse);
  });

  testWidgets('lembar bawah: seret mengikuti jari, lepas jauh menutup, lepas dekat kembali, Escape menutup', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: PrimaryButton(
                key: const ValueKey('buka-lembar'),
                label: 'Buka',
                onPressed: () => showAppSheet<void>(
                  context,
                  builder: (_) => AppSheetShell(
                    title: 'Pilih Periode',
                    subtitle: 'Contoh lembar',
                    child: PickerOptionList(
                      children: [
                        PickerOptionTile(title: 'Semua', onTap: () => Navigator.of(context).pop()),
                        PickerOptionTile(title: 'Bulan ini', onTap: () => Navigator.of(context).pop()),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('buka-lembar')));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Periode'), findsOneWidget);
    final handle = find.byKey(const ValueKey('sheet-drag-handle'));
    AnimatedContainer sheetContainer() {
      return tester.widget<AnimatedContainer>(
        find.descendant(of: find.byType(AppSheetShell), matching: find.byType(AnimatedContainer)).first,
      );
    }

    final gesture = await tester.startGesture(tester.getCenter(handle));
    await gesture.moveBy(const Offset(0, 80));
    await tester.pump();
    expect(sheetContainer().transform!.getTranslation().y, closeTo(80, 0.01));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('Pilih Periode'), findsOneWidget);
    expect(sheetContainer().transform!.getTranslation().y, closeTo(0, 0.01));

    final jauh = await tester.startGesture(tester.getCenter(handle));
    await jauh.moveBy(const Offset(0, 260));
    await tester.pump();
    expect(sheetContainer().transform!.getTranslation().y, closeTo(260, 0.01));
    await jauh.up();
    await tester.pumpAndSettle();
    expect(find.text('Pilih Periode'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('buka-lembar')));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Periode'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Pilih Periode'), findsNothing);
  });

  testWidgets('lot-detail: nama penawar 60 karakter muat, tombol jangkar penuh, destruktif di atas aksi utama', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    final lot = sampleLot(id: 1);
    final bids = [
      Penawaran(
        id: 1,
        lotId: 1,
        namaPembeli: ('Bapak Nama Penawar Panjang Sekali ' * 3).substring(0, 60),
        hargaPerKg: 21000,
        createdAt: now,
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          lotListProvider.overrideWith(() => _FakeLotListNotifier([lot])),
          penawaranProvider.overrideWith(() => _FakePenawaranNotifier(bids)),
          hasilLelangProvider.overrideWith(() => _FakeHasilLelangNotifier(const [])),
        ],
        child: MaterialApp(
          theme: AppTheme.build(),
          home: const MediaQuery(
            data: MediaQueryData(size: Size(390, 844)),
            child: LotDetailScreen(rawId: '1'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final utama = find.byKey(const ValueKey('bid-submit'));
    final destruktif = find.byKey(const ValueKey('tutup-lelang'));
    expect(utama, findsOneWidget);
    expect(destruktif, findsOneWidget);
    final rUtama = tester.getRect(utama);
    final rDestruktif = tester.getRect(destruktif);
    expect(rUtama.height, greaterThanOrEqualTo(48));
    expect(rDestruktif.height, greaterThanOrEqualTo(48));
    expect(rUtama.left - rDestruktif.right, greaterThanOrEqualTo(12));
    expect(rUtama.width, greaterThan(rDestruktif.width));
    expect(rUtama.bottom, lessThanOrEqualTo(844));
    expect(rDestruktif.bottom, lessThanOrEqualTo(844));
    expect(tester.getSize(find.byKey(const ValueKey('detail-riwayat-scroll'))).height, greaterThan(0));
  });

  testWidgets('tempel teks clipboard bekerja pada field bersama dan field pencarian', (tester) async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') {
        return <String, dynamic>{'text': 'Tongkol Segar 100 kg'};
      }
      if (call.method == 'Clipboard.setData' || call.method == 'Clipboard.hasStrings') {
        return call.method == 'Clipboard.hasStrings' ? <String, dynamic>{'value': true} : null;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

    final controller = TextEditingController(text: '')
      ..selection = const TextSelection.collapsed(offset: 0);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Scaffold(
          body: AppFormField(
            key: const ValueKey('tempel-field'),
            controller: controller,
            hintText: 'Catatan',
          ),
        ),
      ),
    );
    final state = tester.state<EditableTextState>(
      find.descendant(of: find.byKey(const ValueKey('tempel-field')), matching: find.byType(EditableText)),
    );
    await state.pasteText(SelectionChangedCause.toolbar);
    await tester.pump();
    expect(controller.text, 'Tongkol Segar 100 kg');

    final searchCtrl = TextEditingController(text: '')
      ..selection = const TextSelection.collapsed(offset: 0);
    addTearDown(searchCtrl.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Scaffold(
          body: TextField(key: const ValueKey('cari-tempel'), controller: searchCtrl),
        ),
      ),
    );
    final searchState = tester.state<EditableTextState>(
      find.descendant(of: find.byKey(const ValueKey('cari-tempel')), matching: find.byType(EditableText)),
    );
    await searchState.pasteText(SelectionChangedCause.toolbar);
    await tester.pump();
    expect(searchCtrl.text, 'Tongkol Segar 100 kg');
  });


  testWidgets('lot-list: teks kartu dapat diseleksi, ketuk kartu membuka detail, tombol Catat Lot melayang bebas di kanan bawah', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation: '/lot-list',
      routes: [
        GoRoute(path: '/lot-list', builder: (_, _) => const LotListScreen()),
        GoRoute(
          path: '/lot-detail/:id',
          builder: (_, state) => Scaffold(body: Text('detail-${state.pathParameters['id']}')),
        ),
        GoRoute(path: '/lot-form', builder: (_, _) => const Scaffold(body: Text('form-route'))),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          lotListProvider.overrideWith(() => _FakeLotListNotifier([sampleLot(id: 1, jenis: 'Tongkol', nelayan: 'Budi Santoso')])),
        ],
        child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SelectableText, 'Tongkol'), findsOneWidget);
    expect(find.widgetWithText(SelectableText, 'Budi Santoso'), findsOneWidget);
    expect(find.widgetWithText(SelectableText, 'Rp20.000'), findsOneWidget);
    expect(find.widgetWithText(SelectableText, 'Rp21.000'), findsOneWidget);
    final catat = find.byKey(const ValueKey('lot-catat'));
    expect(catat, findsOneWidget);
    expect(find.descendant(of: find.byType(AppCard).first, matching: catat), findsNothing);
    final catatRect = tester.getRect(catat);
    expect(catatRect.size, const Size(56, 56));
    expect(catatRect.right, 390 - AppSpacing.tepiHalaman);
    expect(catatRect.center.dx, 390 - AppSpacing.tepiHalaman - 28);
    expect(catatRect.center.dy, closeTo(743, 1.5));
    expect(tester.getRect(find.byType(AppBottomNav)).top - catatRect.bottom, closeTo(AppSpacing.sp3, 0.01));

    final fabPosition = find.ancestor(of: catat, matching: find.byType(Positioned));
    expect(fabPosition, findsOneWidget, reason: 'Tombol Catat Lot harus melayang lewat Positioned, bukan baris dock');
    final positioned = tester.widget<Positioned>(fabPosition);
    expect(positioned.left, isNull);
    expect(positioned.top, isNull);
    expect(positioned.right, AppSpacing.tepiHalaman);
    expect(positioned.bottom, AppSpacing.sp3);
    expect(find.ancestor(of: catat, matching: find.byType(Container)), findsNothing);
    expect(find.ancestor(of: catat, matching: find.byType(Column)), findsNothing);
    expect(find.ancestor(of: catat, matching: find.byType(Row)), findsNothing);
    final permukaanLatarPenuh = find.byWidgetPredicate((widget) {
      if (widget is Container) {
        final decoration = widget.decoration;
        if (decoration is BoxDecoration && decoration.color == AppColors.latar) return true;
        if (widget.color == AppColors.latar) return true;
      }
      return false;
    });
    expect(permukaanLatarPenuh, findsNothing, reason: 'Tidak boleh ada bilah latar penuh di belakang tombol Catat Lot');
    final lingkaran = tester.widget<DecoratedBox>(find.descendant(of: catat, matching: find.byType(DecoratedBox)));
    final dekorasi = lingkaran.decoration as BoxDecoration;
    expect(dekorasi.shape, BoxShape.circle);
    expect(dekorasi.color, AppColors.kartu);
    expect(dekorasi.boxShadow, hasLength(1));
    expect(dekorasi.boxShadow!.single.offset.dx, 0);
    expect(dekorasi.boxShadow!.single.offset.dy, greaterThan(0));
    expect(dekorasi.boxShadow!.single.blurRadius, lessThanOrEqualTo(12));
    final summaryRect = tester.getRect(find.byType(AppCard).first);
    expect(summaryRect.height, lessThan(160));

    await tester.tap(find.widgetWithText(SelectableText, 'Tongkol'));
    await tester.pumpAndSettle();
    expect(find.text('detail-1'), findsOneWidget);

    router.go('/lot-list');
    await tester.pumpAndSettle();
    await tester.tap(catat);
    await tester.pumpAndSettle();
    expect(find.text('form-route'), findsOneWidget);
  });

  testWidgets('lot-form: nilai pemilih, info harga, bantuan dapat diseleksi dan ketuk pemilih membuka lembar', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          lotListProvider.overrideWith(() => _FakeLotListNotifier([sampleLot(id: 1)])),
          nelayanProvider.overrideWith(() => _FakeNelayanNotifier([Nelayan(id: 1, nama: 'Budi Santoso', createdAt: now)])),
          kapalProvider.overrideWith(() => _FakeKapalNotifier([Kapal(id: 1, nelayanId: 1, nama: 'KM Sinar Bahari', createdAt: now)])),
          jenisIkanProvider.overrideWith(() => _FakeJenisIkanNotifier([JenisIkan(id: 1, nama: 'Tongkol', hargaAwalPerKg: 20000, createdAt: now)])),
        ],
        child: MaterialApp(theme: AppTheme.build(), home: const LotFormScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SelectableText, 'Pilih nelayan'), findsOneWidget);
    expect(find.widgetWithText(SelectableText, 'Tanpa kapal terdaftar'), findsOneWidget);
    expect(find.ancestor(of: find.textContaining('Harga awal muncul'), matching: find.byType(SelectionArea)), findsOneWidget);
    expect(find.ancestor(of: find.text('Dalam kilogram.'), matching: find.byType(SelectionArea)), findsOneWidget);

    await tester.tap(find.widgetWithText(SelectableText, 'Pilih nelayan'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Nelayan'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Pilih Nelayan'), findsNothing);
  });

  testWidgets('master-data: nama dan keterangan dapat diseleksi dan ketuk baris membuka lembar', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          nelayanProvider.overrideWith(() => _FakeNelayanNotifier([
                Nelayan(id: 1, nama: 'Budi Santoso', alamat: 'Kedonganan', createdAt: now),
              ])),
          kapalProvider.overrideWith(() => _FakeKapalNotifier([Kapal(id: 1, nelayanId: 1, nama: 'KM Sinar Bahari', createdAt: now)])),
          jenisIkanProvider.overrideWith(() => _FakeJenisIkanNotifier([JenisIkan(id: 1, nama: 'Tongkol', hargaAwalPerKg: 20000, createdAt: now)])),
          lotListProvider.overrideWith(() => _FakeLotListNotifier([sampleLot(id: 1)])),
          demoModeProvider.overrideWith(() => _FakeDemoModeNotifier(initial: true)),
        ],
        child: MaterialApp(theme: AppTheme.build(), home: const MasterDataScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SelectableText, 'Budi Santoso'), findsOneWidget);
    expect(find.widgetWithText(SelectableText, 'Kedonganan, 1 lot'), findsOneWidget);

    await tester.tap(find.widgetWithText(SelectableText, 'Budi Santoso'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah Nelayan'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Ubah Nelayan'), findsNothing);
  });

  testWidgets('report: nama nominal subline dapat diseleksi dan strip tetap dapat diketuk', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    final data = LaporanData(
      periode: PeriodeLaporan.semua,
      baris: [
        BarisLaporan(
          nelayan: Nelayan(id: 1, nama: 'Budi Santoso', createdAt: now),
          diterimaBersih: 2145000,
          nilaiLelang: 2200000,
          retribusiNelayan: 55000,
          lotLunas: 0,
          lotMenunggu: 2,
          belumDibayar: 4000000,
          menungguLotId: 7,
        ),
      ],
      totalDiterimaBersih: 0,
      totalLotLunas: 0,
      totalLotMenunggu: 2,
    );
    final router = GoRouter(
      initialLocation: '/report',
      routes: [
        GoRoute(path: '/report', builder: (_, _) => const ReportScreen()),
        GoRoute(
          path: '/lot-detail/:id',
          builder: (_, state) => Scaffold(body: Text('detail-${state.pathParameters['id']}')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [laporanProvider.overrideWith(() => _FakeLaporanNotifier(data))],
        child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.ancestor(of: find.text('Budi Santoso'), matching: find.byType(SelectionArea)), findsOneWidget);
    expect(find.ancestor(of: find.text('Rp2.145.000'), matching: find.byType(SelectionArea)), findsOneWidget);
    expect(find.ancestor(of: find.text('Belum ada lot Lunas pada periode ini.'), matching: find.byType(SelectionArea)), findsOneWidget);

    final strip = find.byKey(const ValueKey('report-belum-dibayar-1'));
    await tester.ensureVisible(strip);
    await tester.pumpAndSettle();
    await tester.tap(strip);
    await tester.pumpAndSettle();
    expect(find.text('detail-7'), findsOneWidget);
  });

  testWidgets('lot-list: tombol lingkaran Catat Lot dapat difokuskan, aktif dengan Enter dan Spasi, membuka form lot', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation: '/lot-list',
      routes: [
        GoRoute(path: '/lot-list', builder: (_, _) => const LotListScreen()),
        GoRoute(path: '/lot-form', builder: (_, _) => const Scaffold(body: Text('form-route'))),
      ],
    );
    addTearDown(router.dispose);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          lotListProvider.overrideWith(() => _FakeLotListNotifier([sampleLot(id: 1)])),
        ],
        child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Catat Lot baru'), findsOneWidget);
    expect(find.byKey(const ValueKey('lot-catat')), findsOneWidget);
    final catat = find.byKey(const ValueKey('lot-catat'));
    Focus.of(tester.element(catat)).requestFocus();
    await tester.pumpAndSettle();
    expect(hasFocusRing(tester), isTrue, reason: 'Tombol lingkaran Catat Lot harus menampilkan cincin fokus');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('form-route'), findsOneWidget);

    router.go('/lot-list');
    await tester.pumpAndSettle();
    Focus.of(tester.element(find.byKey(const ValueKey('lot-catat')))).requestFocus();
    await tester.pumpAndSettle();
    expect(hasFocusRing(tester), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('form-route'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('lot-list: tombol melayang tidak menutup permanen daftar dan kartu di belakangnya tetap dapat diketuk', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation: '/lot-list',
      routes: [
        GoRoute(path: '/lot-list', builder: (_, _) => const LotListScreen()),
        GoRoute(
          path: '/lot-detail/:id',
          builder: (_, state) => Scaffold(body: Text('detail-${state.pathParameters['id']}')),
        ),
        GoRoute(path: '/lot-form', builder: (_, _) => const Scaffold(body: Text('form-route'))),
      ],
    );
    addTearDown(router.dispose);
    final lots = [for (var id = 1; id <= 6; id++) sampleLot(id: id, jenis: 'Ikan $id')];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [lotListProvider.overrideWith(() => _FakeLotListNotifier(lots))],
        child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    final listFinder = find.byType(SingleChildScrollView).first;
    final list = tester.widget<SingleChildScrollView>(listFinder);
    final padding = list.padding as EdgeInsets;
    expect(padding.bottom, 56 + AppSpacing.sp3, reason: 'Padding bawah = diameter 56dp + sp3 12dp');
    expect(padding.bottom, 68);
    final catat = find.byKey(const ValueKey('lot-catat'));
    final catatRect = tester.getRect(catat);
    final targetCard = find.byKey(const ValueKey('lot-card-4'));
    final cardAwal = tester.getRect(targetCard);
    final scrollable = Scrollable.of(tester.element(targetCard));
    final targetOffset = cardAwal.top + cardAwal.height / 2 - catatRect.center.dy;
    expect(targetOffset, greaterThan(0));
    expect(targetOffset, lessThanOrEqualTo(scrollable.position.maxScrollExtent));
    scrollable.position.jumpTo(targetOffset);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final cardDiBelakang = tester.getRect(targetCard);
    expect(cardDiBelakang.top, lessThan(catatRect.center.dy));
    expect(cardDiBelakang.bottom, greaterThan(catatRect.center.dy));
    expect(cardDiBelakang.overlaps(catatRect), isTrue, reason: 'Kartu harus lewat di belakang area tombol melayang');
    final titikKartu = Offset(cardDiBelakang.left + AppSpacing.sp4, catatRect.center.dy);
    expect(catatRect.contains(titikKartu), isFalse);
    await tester.tapAt(titikKartu);
    await tester.pumpAndSettle();
    expect(find.text('detail-4'), findsOneWidget, reason: 'Kartu di belakang area tombol harus tetap dapat diketuk');

    router.go('/lot-list');
    await tester.pumpAndSettle();
    final lastCardFinder = find.byKey(const ValueKey('lot-card-6'));
    final scrollableAfter = Scrollable.of(tester.element(lastCardFinder));
    scrollableAfter.position.jumpTo(scrollableAfter.position.maxScrollExtent);
    await tester.pumpAndSettle();
    final lastCard = tester.getRect(find.byKey(const ValueKey('lot-card-6')));
    final catatTopAfter = tester.getRect(find.byKey(const ValueKey('lot-catat'))).top;
    expect(lastCard.bottom, closeTo(catatTopAfter, 0.01),
        reason: 'Kartu terakhir dapat digulir penuh sampai tepat di atas zona tombol melayang');
    expect(lastCard.top, greaterThanOrEqualTo(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('lot-detail: urutan fokus Tutup Lelang lalu Catat Penawaran, Enter dan Spasi mengaktifkan keduanya', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    final lot = sampleLot(id: 1);
    final bids = [
      Penawaran(id: 1, lotId: 1, namaPembeli: 'Sari Wulandari', hargaPerKg: 21000, createdAt: now),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          lotListProvider.overrideWith(() => _FakeLotListNotifier([lot])),
          penawaranProvider.overrideWith(() => _FakePenawaranNotifier(bids)),
          hasilLelangProvider.overrideWith(() => _FakeHasilLelangNotifier(const [])),
        ],
        child: MaterialApp(
          theme: AppTheme.build(),
          home: const MediaQuery(
            data: MediaQueryData(size: Size(390, 844)),
            child: LotDetailScreen(rawId: '1'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final utama = find.byKey(const ValueKey('bid-submit'));
    final destruktif = find.byKey(const ValueKey('tutup-lelang'));
    FocusNode focusOf(Finder button) {
      final gesture = find.descendant(of: button, matching: find.byType(GestureDetector)).first;
      return Focus.of(tester.element(gesture));
    }

    final fDestruktif = focusOf(destruktif);
    final fUtama = focusOf(utama);
    fDestruktif.requestFocus();
    await tester.pumpAndSettle();
    expect(fDestruktif.hasFocus, isTrue);
    expect(hasFocusRing(tester), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Tutup Lelang?'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Tutup Lelang?'), findsNothing);

    fDestruktif.requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(fUtama.hasFocus, isTrue, reason: 'Tab dari Tutup Lelang harus pindah ke Catat Penawaran');
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bid-error')), findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(fDestruktif.hasFocus, isTrue, reason: 'Shift Tab dari Catat Penawaran harus kembali ke Tutup Lelang');
  });

  testWidgets('inset bawah sistem gestur 24dp dan tiga tombol 48dp dihormati CTA, nav, lembar, dan dialog', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Widget withInset(Widget home, double bottom) => MaterialApp(
          theme: AppTheme.build(),
          builder: (context, child) => MediaQuery(
            data: MediaQueryData(size: const Size(390, 900), padding: EdgeInsets.only(bottom: bottom)),
            child: child!,
          ),
          home: home,
        );

    final now = DateTime.now();
    final bids = [
      Penawaran(id: 1, lotId: 1, namaPembeli: 'Budi Santoso', hargaPerKg: 21000, createdAt: now),
    ];
    final hasil = [
      HasilLelang(
        id: 1,
        lotId: 1,
        penawaranMenangId: 1,
        namaPemenang: 'Budi Santoso',
        hargaMenangPerKg: 21000,
        beratKgSnapshot: 100,
        nilaiLelang: 2100000,
        retribusiNelayan: 52500,
        retribusiPembeli: 52500,
        diterimaNelayan: 2047500,
        dibayarPembeli: 2152500,
        closedAt: now,
      ),
    ];

    for (final inset in [24.0, 48.0]) {
      await tester.pumpWidget(
        withInset(
          const Scaffold(body: SizedBox(), bottomNavigationBar: AppBottomNav(active: AppTab.lot)),
          inset,
        ),
      );
      await tester.pumpAndSettle();
      final tab = tester.getRect(find.byKey(const ValueKey('nav-lot')));
      expect(tab.bottom, lessThanOrEqualTo(900 - inset - AppSpacing.sp2 + 0.01), reason: 'nav inset $inset');

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [lotListProvider.overrideWith(() => _FakeLotListNotifier([sampleLot(id: 1)]))],
          child: withInset(const LotListScreen(), inset),
        ),
      );
      await tester.pumpAndSettle();
      final navTopLot = tester.getRect(find.byType(AppBottomNav)).top;
      final fabLot = tester.getRect(find.byKey(const ValueKey('lot-catat')));
      expect(navTopLot - fabLot.bottom, closeTo(AppSpacing.sp3, 0.01), reason: 'fab inset $inset');
      expect(fabLot.bottom, lessThanOrEqualTo(900 - inset - AppSpacing.sp3 - AppSizes.sentuhMin),
          reason: 'fab ikut terangkat inset $inset');

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            lotListProvider.overrideWith(() => _FakeLotListNotifier([sampleLot(id: 1)])),
            penawaranProvider.overrideWith(() => _FakePenawaranNotifier(bids)),
            hasilLelangProvider.overrideWith(() => _FakeHasilLelangNotifier(const [])),
          ],
          child: withInset(const LotDetailScreen(rawId: '1'), inset),
        ),
      );
      await tester.pumpAndSettle();
      final submit = tester.getRect(find.byKey(const ValueKey('bid-submit')));
      final tutup = tester.getRect(find.byKey(const ValueKey('tutup-lelang')));
      expect(submit.bottom, lessThanOrEqualTo(900 - inset - AppSpacing.sp2 + 0.01), reason: 'detail inset $inset');
      expect(submit.left - tutup.right, greaterThanOrEqualTo(12));
      expect(submit.top, closeTo(tutup.top, 0.01));

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            lotListProvider.overrideWith(() => _FakeLotListNotifier([sampleLot(id: 1)])),
            nelayanProvider.overrideWith(() => _FakeNelayanNotifier([Nelayan(id: 1, nama: 'Budi Santoso', createdAt: now)])),
            kapalProvider.overrideWith(() => _FakeKapalNotifier([Kapal(id: 1, nelayanId: 1, nama: 'KM Sinar Bahari', createdAt: now)])),
            jenisIkanProvider.overrideWith(() => _FakeJenisIkanNotifier([JenisIkan(id: 1, nama: 'Tongkol', hargaAwalPerKg: 20000, createdAt: now)])),
          ],
          child: withInset(const LotFormScreen(), inset),
        ),
      );
      await tester.pumpAndSettle();
      final simpan = tester.getRect(find.byKey(const ValueKey('lot-form-simpan')));
      expect(simpan.bottom, lessThanOrEqualTo(900 - inset - AppSpacing.sp3 + 0.01), reason: 'form inset $inset');

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            lotListProvider.overrideWith(() => _FakeLotListNotifier([sampleLot(id: 1, status: LotStatus.menungguBayar)])),
            penawaranProvider.overrideWith(() => _FakePenawaranNotifier(bids)),
            hasilLelangProvider.overrideWith(() => _FakeHasilLelangNotifier(hasil)),
          ],
          child: withInset(const LotResultScreen(rawId: '1'), inset),
        ),
      );
      await tester.pumpAndSettle();
      final lunas = tester.getRect(find.byKey(const ValueKey('bayar-lunas-submit')));
      expect(lunas.bottom, lessThanOrEqualTo(900 - inset - AppSpacing.sp3 + 0.01), reason: 'result inset $inset');

      await tester.pumpWidget(
        withInset(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: PrimaryButton(
                  key: const ValueKey('buka-lembar-inset'),
                  label: 'Buka',
                  onPressed: () => showAppSheet<void>(
                    context,
                    builder: (_) => AppSheetShell(
                      title: 'Pilih',
                      footer: const SizedBox(key: ValueKey('sheet-footer-inset'), height: 52),
                      child: const SizedBox(height: 80),
                    ),
                  ),
                ),
              ),
            ),
          ),
          inset,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('buka-lembar-inset')));
      await tester.pumpAndSettle();
      final sheetFooter = tester.getRect(find.byKey(const ValueKey('sheet-footer-inset')));
      expect(sheetFooter.bottom, lessThanOrEqualTo(900 - inset + 0.01), reason: 'sheet inset $inset');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        withInset(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: PrimaryButton(
                  key: const ValueKey('buka-dialog-inset'),
                  label: 'Buka',
                  onPressed: () => showConfirmDialog(
                    context,
                    title: 'Tutup?',
                    message: const Text('Isi dialog'),
                    confirmLabel: 'Tutup',
                    destructive: true,
                    confirmKey: const ValueKey('dialog-inset-ya'),
                  ),
                ),
              ),
            ),
          ),
          inset,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('buka-dialog-inset')));
      await tester.pumpAndSettle();
      final dialogButton = tester.getRect(find.byKey(const ValueKey('dialog-inset-ya')));
      expect(dialogButton.bottom, lessThanOrEqualTo(900 - inset + 0.01), reason: 'dialog inset $inset');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('konsistensi: Ubah Lot dan Hapus Lot memakai resep tombol outline bersama dengan umpan balik tekan pointer-down', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tepiHalaman),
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
    );
    await tester.pumpAndSettle();

    Color warnaLatar(String key) {
      final container = tester.widget<AnimatedContainer>(
        find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(AnimatedContainer)),
      );
      final decoration = container.decoration as BoxDecoration;
      return decoration.color!;
    }

    expect(warnaLatar('detail-ubah-lot'), AppColors.kartu);
    expect(warnaLatar('detail-hapus-lot'), AppColors.kartu);

    final gestureUbah = await tester.createGesture();
    await gestureUbah.down(tester.getCenter(find.byKey(const ValueKey('detail-ubah-lot'))));
    await tester.pump();
    expect(warnaLatar('detail-ubah-lot'), AppColors.biruMuda, reason: 'Ubah Lot harus merespons pada pointer-down');
    await gestureUbah.up();
    await tester.pumpAndSettle();

    final gestureHapus = await tester.createGesture();
    await gestureHapus.down(tester.getCenter(find.byKey(const ValueKey('detail-hapus-lot'))));
    await tester.pump();
    expect(warnaLatar('detail-hapus-lot'), const Color(0x14FF3B30), reason: 'Hapus Lot harus merespons pada pointer-down');
    await gestureHapus.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('konsistensi: OutlineBlueButton pada lebar sempit dan skala teks 200 persen tidak overflow', (tester) async {
    tester.view.physicalSize = const Size(200, 400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2.0)),
          child: child!,
        ),
        home: const Scaffold(
          body: Center(
            child: SizedBox(
              width: 120,
              child: OutlineBlueButton(label: 'Lihat Hasil dan Bayar', onPressed: _noop),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('Lihat Hasil dan Bayar'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('konsistensi: kotak cari lot memakai batas field token saat belum fokus dan batas fokus saat fokus', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [lotListProvider.overrideWith(() => _FakeLotListNotifier([sampleLot()]))],
        child: MaterialApp(theme: AppTheme.build(), home: const LotListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    Border batasKotakCari() {
      final container = tester.widget<AnimatedContainer>(
        find.ancestor(of: find.byKey(const ValueKey('lot-cari')), matching: find.byType(AnimatedContainer)).first,
      );
      return (container.foregroundDecoration as BoxDecoration).border as Border;
    }

    expect(batasKotakCari().top.color, AppColors.garisField, reason: 'Batas kotak cari yang belum fokus harus memakai token batas field');
    expect(batasKotakCari().top.width, 1);
    await tester.tap(find.byKey(const ValueKey('lot-cari')));
    await tester.pumpAndSettle();
    expect(batasKotakCari().top.color, AppColors.fokus);
    expect(batasKotakCari().top.width, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('konsistensi: pil Periode laporan memakai batas field token', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    final data = LaporanData(
      periode: PeriodeLaporan.semua,
      baris: const [],
      totalDiterimaBersih: 0,
      totalLotLunas: 0,
      totalLotMenunggu: 0,
    );
    final router = GoRouter(
      initialLocation: '/report',
      routes: [
        GoRoute(path: '/report', builder: (_, _) => const ReportScreen()),
        GoRoute(path: '/lot-list', builder: (_, _) => const Scaffold(body: Text('lot'))),
        GoRoute(path: '/master-data', builder: (_, _) => const Scaffold(body: Text('data'))),
        GoRoute(path: '/lot-detail/:id', builder: (_, _) => const Scaffold(body: Text('detail'))),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [laporanProvider.overrideWith(() => _FakeLaporanNotifier(data))],
        child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    final material = tester.widget<Material>(
      find.ancestor(of: find.byKey(const ValueKey('report-periode')), matching: find.byType(Material)).first,
    );
    final shape = material.shape as RoundedRectangleBorder?;
    expect(shape, isNotNull, reason: 'Pil Periode harus memakai shape berbatas, bukan warna polos tanpa batas');
    expect(shape!.side.color, AppColors.garisField, reason: 'Pil Periode harus berbatas field yang terlihat di atas latar surface');
    expect(shape.side.width, 1);
    expect(shape.borderRadius, BorderRadius.circular(AppSizes.radiusPil));
    expect(tester.takeException(), isNull);
    expect(now.isUtc, isFalse);
  });

  testWidgets('konsistensi: pilihan metode yang tidak terpilih tetap berbatas field yang terlihat', (tester) async {
    final now = DateTime.now();
    final lot = sampleLot(id: 1, status: LotStatus.menungguBayar);
    final bids = [
      Penawaran(id: 1, lotId: 1, namaPembeli: 'Budi Santoso', hargaPerKg: 21000, createdAt: now),
    ];
    final hasil = [
      HasilLelang(
        id: 1,
        lotId: 1,
        penawaranMenangId: 1,
        namaPemenang: 'Budi Santoso',
        hargaMenangPerKg: 21000,
        beratKgSnapshot: 100,
        nilaiLelang: 2100000,
        retribusiNelayan: 52500,
        retribusiPembeli: 52500,
        diterimaNelayan: 2047500,
        dibayarPembeli: 2152500,
        closedAt: now,
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          lotListProvider.overrideWith(() => _FakeLotListNotifier([lot])),
          penawaranProvider.overrideWith(() => _FakePenawaranNotifier(bids)),
          hasilLelangProvider.overrideWith(() => _FakeHasilLelangNotifier(hasil)),
        ],
        child: MaterialApp(
          theme: AppTheme.build(),
          home: const MediaQuery(
            data: MediaQueryData(size: Size(390, 844)),
            child: LotResultScreen(rawId: '1'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Border batasMetode(String key) {
      final candidates = tester
          .widgetList<AnimatedContainer>(
            find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(AnimatedContainer)),
          )
          .where((c) => c.constraints?.minHeight == AppSizes.sentuhMin)
          .toList();
      expect(candidates, hasLength(1), reason: 'Kotak pilihan metode harus satu permukaan AnimatedContainer');
      return (candidates.single.decoration as BoxDecoration).border as Border;
    }

    expect(batasMetode('metode-transfer').top.color, AppColors.garisField, reason: 'Pilihan metode yang tidak terpilih harus tetap berbatas field yang terlihat');
    expect(batasMetode('metode-transfer').top.width, 2);
    expect(batasMetode('metode-tunai').top.color, AppColors.biruUtama);
    expect(batasMetode('metode-tunai').top.width, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('v4: laporan pada 320dp skala teks 200 persen tidak overflow dan nominal ringkasan utuh di dalam kartu', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    final data = LaporanData(
      periode: PeriodeLaporan.semua,
      baris: [
        BarisLaporan(
          nelayan: Nelayan(id: 1, nama: 'Budi Santoso', createdAt: now),
          diterimaBersih: 1900000,
          nilaiLelang: 1950000,
          retribusiNelayan: 50000,
          lotLunas: 1,
          lotMenunggu: 1,
          belumDibayar: 2255000,
          menungguLotId: 7,
        ),
      ],
      totalDiterimaBersih: 2145000,
      totalLotLunas: 1,
      totalLotMenunggu: 1,
    );
    final router = GoRouter(
      initialLocation: '/report',
      routes: [
        GoRoute(
          path: '/report',
          builder: (_, _) => const MediaQuery(
            data: MediaQueryData(size: Size(320, 900)),
            child: _SkalaDua(ReportScreen()),
          ),
        ),
        GoRoute(path: '/lot-list', builder: (_, _) => const Scaffold(body: Text('lot'))),
        GoRoute(path: '/master-data', builder: (_, _) => const Scaffold(body: Text('data'))),
        GoRoute(path: '/lot-detail/:id', builder: (_, _) => const Scaffold(body: Text('detail'))),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [laporanProvider.overrideWith(() => _FakeLaporanNotifier(data))],
        child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Ringkasan'), findsOneWidget);
    expect(find.text('Rp2.145.000'), findsOneWidget, reason: 'Nominal hero ringkasan harus utuh tanpa ellipsis');
    expect(find.text('Rp1.900.000'), findsOneWidget, reason: 'Nominal baris nelayan harus utuh tanpa ellipsis');
    expect(find.text('Rp2.255.000'), findsOneWidget, reason: 'Nominal belum dibayar harus utuh tanpa ellipsis');

    final kartuHero = tester.getRect(
      find.ancestor(of: find.byKey(const ValueKey('report-hero-11')), matching: find.byType(AppCard)).first,
    );
    final hero = tester.getRect(find.byKey(const ValueKey('report-hero-11')));
    expect(hero.left, greaterThanOrEqualTo(kartuHero.left - 0.01));
    expect(hero.right, lessThanOrEqualTo(kartuHero.right + 0.01), reason: 'Nominal hero harus berada di dalam kartu');
    final bersih = tester.getRect(find.byKey(const ValueKey('report-bersih-1')));
    final kartuBaris = tester.getRect(
      find.ancestor(of: find.byKey(const ValueKey('report-bersih-1')), matching: find.byType(AppCard)).first,
    );
    expect(bersih.right, lessThanOrEqualTo(kartuBaris.right + 0.01), reason: 'Nominal baris harus berada di dalam kartu');
  });

  testWidgets('v4: hasil pada 320dp skala teks 200 persen tidak overflow dan semua baris nilai utuh di dalam kartu', (tester) async {
    await _pumpHasilSkala200(tester, width: 320);
    _assertHasilUtuh(tester);
  });

  testWidgets('v4: hasil pada 390dp skala teks 200 persen tidak overflow dan semua baris nilai utuh di dalam kartu', (tester) async {
    await _pumpHasilSkala200(tester, width: 390);
    _assertHasilUtuh(tester);
  });

}
