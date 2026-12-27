import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lelang_ikan_nelayan/models/models.dart';
import 'package:lelang_ikan_nelayan/providers/providers.dart';
import 'package:lelang_ikan_nelayan/screens/lot_list_screen.dart';
import 'package:lelang_ikan_nelayan/screens/master_data_screen.dart';
import 'package:lelang_ikan_nelayan/theme/app_theme.dart';
import 'package:lelang_ikan_nelayan/theme/tokens.dart';

LotView _lot({int id = 1, LotStatus status = LotStatus.lelangBerlangsung, DateTime? createdAt}) {
  final now = DateTime.now();
  return LotView(
    lot: Lot(
      id: id,
      nelayanId: 1,
      kapalId: 1,
      jenisIkanId: 1,
      beratKg: 100,
      tanggalTangkap: createdAt ?? now,
      hargaAwalPerKgSnapshot: 20000,
      status: status,
      createdAt: createdAt ?? now,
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

class _FakeDemoModeNotifier extends DemoModeNotifier {
  _FakeDemoModeNotifier(this.initial);
  final bool initial;
  final List<bool> calls = [];
  bool current = true;

  @override
  Future<bool> build() async {
    current = initial;
    return initial;
  }

  @override
  Future<void> setEnabled(bool enabled) async {
    calls.add(enabled);
    current = enabled;
    state = AsyncData(enabled);
  }
}

bool _hasFocusRing(WidgetTester tester) {
  return tester.widgetList<DecoratedBox>(find.byType(DecoratedBox)).any((box) {
    if (box.position != DecorationPosition.foreground) return false;
    final decoration = box.decoration;
    if (decoration is! BoxDecoration) return false;
    final border = decoration.border;
    if (border is! Border) return false;
    return border.top.color == AppColors.fokus && border.top.width == 2;
  });
}

Widget _masterApp({
  required _FakeDemoModeNotifier demo,
  required DateTime now,
  double textScale = 1.0,
}) =>
    ProviderScope(
      overrides: [
        demoModeProvider.overrideWith(() => demo),
        nelayanProvider.overrideWith(() => _FakeNelayanNotifier([Nelayan(id: 1, nama: 'Budi Santoso', createdAt: now)])),
        kapalProvider.overrideWith(() => _FakeKapalNotifier([Kapal(id: 1, nelayanId: 1, nama: 'KM Sinar Bahari', createdAt: now)])),
        jenisIkanProvider.overrideWith(() => _FakeJenisIkanNotifier([JenisIkan(id: 1, nama: 'Tongkol', hargaAwalPerKg: 20000, createdAt: now)])),
        lotListProvider.overrideWith(() => _FakeLotListNotifier([_lot()])),
      ],
      child: MaterialApp(
        theme: AppTheme.build(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const MasterDataScreen(),
      ),
    );

void main() {
  testWidgets('lot-list kosong menampilkan keadaan kosong yang disengaja dan tombol Catat Lot', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [lotListProvider.overrideWith(() => _FakeLotListNotifier([]))],
        child: MaterialApp(theme: AppTheme.build(), home: const LotListScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lot-list-kosong')), findsOneWidget);
    expect(find.text('Belum ada lot'), findsOneWidget);
    expect(find.text('Lot adalah satu hasil tangkapan nelayan yang siap dilelang di TPI. Catat lot pertama lewat tombol Catat Lot Baru di kanan bawah.'), findsOneWidget);
    expect(find.byKey(const ValueKey('lot-catat')), findsOneWidget);
    expect(tester.getBottomLeft(find.byKey(const ValueKey('lot-catat'))).dy, lessThan(844));
    expect(find.byKey(const ValueKey('lot-cari')), findsNothing);
    expect(find.descendant(of: find.byKey(const ValueKey('ringkasan-ring')), matching: find.text('0')), findsOneWidget);
  });

  testWidgets('lot-list dengan data lama di luar hari ini tidak tertutup keadaan kosong', (tester) async {
    final kemarin = DateTime.now().subtract(const Duration(days: 1));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [lotListProvider.overrideWith(() => _FakeLotListNotifier([_lot(id: 8, createdAt: kemarin)]))],
        child: MaterialApp(theme: AppTheme.build(), home: const LotListScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lot-list-kosong')), findsNothing);
    expect(find.byKey(const ValueKey('lot-card-8')), findsOneWidget);
    expect(find.byKey(const ValueKey('lot-cari')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('ringkasan-ring')), matching: find.text('0')), findsOneWidget);
  });

  testWidgets('tab Data: sakelar Mode Demo 48dp, konfirmasi mati, dan nyala kembali', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    final demo = _FakeDemoModeNotifier(true);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWith(() => demo),
          nelayanProvider.overrideWith(() => _FakeNelayanNotifier([Nelayan(id: 1, nama: 'Budi Santoso', createdAt: now)])),
          kapalProvider.overrideWith(() => _FakeKapalNotifier([Kapal(id: 1, nelayanId: 1, nama: 'KM Sinar Bahari', createdAt: now)])),
          jenisIkanProvider.overrideWith(() => _FakeJenisIkanNotifier([JenisIkan(id: 1, nama: 'Tongkol', hargaAwalPerKg: 20000, createdAt: now)])),
          lotListProvider.overrideWith(() => _FakeLotListNotifier([_lot()])),
        ],
        child: MaterialApp(theme: AppTheme.build(), home: const MasterDataScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mode-demo-section')), findsOneWidget);
    expect(find.text('Mode Demo'), findsOneWidget);
    expect(find.byKey(const ValueKey('mode-demo-status')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const ValueKey('mode-demo-status'))).data, 'Menyala');
    final switchFinder = find.byKey(const ValueKey('mode-demo-switch'));
    expect(tester.widget<Switch>(switchFinder).value, isTrue);
    final switchSize = tester.getSize(switchFinder);
    expect(switchSize.width, greaterThanOrEqualTo(48));
    expect(switchSize.height, greaterThanOrEqualTo(48));

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(find.text('Matikan Mode Demo?'), findsOneWidget);
    expect(find.textContaining('Data buatan pengguna tetap disimpan.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mode-demo-cancel')));
    await tester.pumpAndSettle();
    expect(demo.calls, isEmpty);
    expect(tester.widget<Text>(find.byKey(const ValueKey('mode-demo-status'))).data, 'Menyala');

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mode-demo-confirm')));
    await tester.pumpAndSettle();
    expect(demo.calls, [false]);
    expect(tester.widget<Text>(find.byKey(const ValueKey('mode-demo-status'))).data, 'Mati');
    expect(tester.widget<Switch>(switchFinder).value, isFalse);

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(find.text('Matikan Mode Demo?'), findsNothing);
    expect(demo.calls, [false, true]);
    expect(tester.widget<Text>(find.byKey(const ValueKey('mode-demo-status'))).data, 'Menyala');
    expect(tester.widget<Switch>(switchFinder).value, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sakelar Mode Demo punya satu nama aksesibel, status, fokus terlihat, dan aktif lewat keyboard', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    final semantics = tester.ensureSemantics();
    final demo = _FakeDemoModeNotifier(true);
    await tester.pumpWidget(_masterApp(demo: demo, now: DateTime.now()));
    await tester.pumpAndSettle();

    final switchFinder = find.byKey(const ValueKey('mode-demo-switch'));
    final wrapperFinder = find.ancestor(
      of: switchFinder,
      matching: find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'Mode Demo'),
    );
    expect(wrapperFinder, findsOneWidget);
    final wrapper = tester.widget<Semantics>(wrapperFinder);
    expect(wrapper.properties.label, 'Mode Demo');
    expect(wrapper.properties.value, 'Menyala');
    expect(wrapper.properties.toggled, isTrue);
    expect(wrapper.properties.enabled, isTrue);
    expect(wrapper.properties.hint, 'Matikan Mode Demo');
    expect(wrapper.properties.onTap, isNotNull);
    final switchSize = tester.getSize(switchFinder);
    expect(switchSize.width, greaterThanOrEqualTo(48));
    expect(switchSize.height, greaterThanOrEqualTo(48));

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(_hasFocusRing(tester), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('Matikan Mode Demo?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mode-demo-cancel')));
    await tester.pumpAndSettle();
    expect(demo.calls, isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Matikan Mode Demo?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mode-demo-cancel')));
    await tester.pumpAndSettle();
    expect(demo.calls, isEmpty);
    semantics.dispose();
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
  });

  testWidgets('kartu Mode Demo pada 320dp dan skala teks 200 persen tidak terpotong', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_masterApp(demo: _FakeDemoModeNotifier(true), now: DateTime.now(), textScale: 2.0));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final card = tester.getRect(find.byKey(const ValueKey('mode-demo-section')));
    for (final key in [
      const ValueKey('mode-demo-title'),
      const ValueKey('mode-demo-status'),
      const ValueKey('mode-demo-desc'),
    ]) {
      final rect = tester.getRect(find.byKey(key));
      expect(rect.left, greaterThanOrEqualTo(card.left));
      expect(rect.right, lessThanOrEqualTo(card.right + 0.01));
      expect(rect.width, greaterThan(0));
    }
    expect(find.text('Menyala'), findsOneWidget);
    expect(find.byKey(const ValueKey('mode-demo-desc')), findsOneWidget);
    final switchSize = tester.getSize(find.byKey(const ValueKey('mode-demo-switch')));
    expect(switchSize.width, greaterThanOrEqualTo(48));
    expect(switchSize.height, greaterThanOrEqualTo(48));
  });

  testWidgets('keadaan kosong Belum ada lot pada 320dp dan skala teks 200 persen tidak overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [lotListProvider.overrideWith(() => _FakeLotListNotifier([]))],
        child: MaterialApp(
          theme: AppTheme.build(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2.0)),
            child: child!,
          ),
          home: const LotListScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('lot-list-kosong')), findsOneWidget);
    expect(find.text('Belum ada lot'), findsOneWidget);
    expect(find.text('Lot adalah satu hasil tangkapan nelayan yang siap dilelang di TPI. Catat lot pertama lewat tombol Catat Lot Baru di kanan bawah.'), findsOneWidget);
    final emptyCard = tester.getRect(find.byKey(const ValueKey('lot-list-kosong')));
    expect(emptyCard.left, greaterThanOrEqualTo(AppSpacing.tepiHalaman));
    expect(emptyCard.right, lessThanOrEqualTo(320 - AppSpacing.tepiHalaman + 0.01));
    final fab = tester.getRect(find.byKey(const ValueKey('lot-catat')));
    expect(fab.right, closeTo(320 - AppSpacing.tepiHalaman, 0.01));
    expect(fab.bottom, lessThan(1000));
    expect(tester.takeException(), isNull);
  });
}
