import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lelang_ikan_nelayan/models/models.dart';
import 'package:lelang_ikan_nelayan/providers/providers.dart';
import 'package:lelang_ikan_nelayan/screens/lot_list_screen.dart';
import 'package:lelang_ikan_nelayan/screens/master_data_screen.dart';
import 'package:lelang_ikan_nelayan/theme/app_theme.dart';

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
    expect(find.text('Ketuk tombol Catat Lot di kanan bawah untuk mulai mencatat lot pertama.'), findsOneWidget);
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
}
