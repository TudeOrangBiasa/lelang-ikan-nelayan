import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lelang_ikan_nelayan/models/models.dart';
import 'package:lelang_ikan_nelayan/providers/providers.dart';
import 'package:lelang_ikan_nelayan/screens/lot_detail_screen.dart';
import 'package:lelang_ikan_nelayan/screens/lot_list_screen.dart';
import 'package:lelang_ikan_nelayan/screens/master_data_screen.dart';
import 'package:lelang_ikan_nelayan/screens/report_screen.dart';
import 'package:lelang_ikan_nelayan/services/app_database.dart';
import 'package:lelang_ikan_nelayan/services/lelang_repository.dart';
import 'package:lelang_ikan_nelayan/services/lelang_rules.dart';
import 'package:lelang_ikan_nelayan/theme/app_theme.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

LotView _lotView({LotStatus status = LotStatus.siapLelang, DateTime? berakhirPada}) {
  final now = DateTime(2026, 12, 27, 10);
  return LotView(
    lot: Lot(
      id: 1,
      nelayanId: 1,
      kapalId: 1,
      jenisIkanId: 1,
      beratKg: 100,
      tanggalTangkap: DateTime(2026, 12, 26),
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

class _FakeDemoModeNotifier extends DemoModeNotifier {
  _FakeDemoModeNotifier(this.initial);
  final bool initial;
  @override
  Future<bool> build() async => initial;
}

class _FakeLaporanNotifier extends LaporanNotifier {
  _FakeLaporanNotifier(this.data);
  final LaporanData data;
  @override
  Future<LaporanData> build() async => data;
}

void _setView(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('ux-writing: pesan error repository dan layanan aturan', () {
    test('validasi pembayaran menyebut keadaan dan cara memperbaikinya', () {
      final now = DateTime(2026, 12, 27, 10);
      expect(
        LelangRules.validasiPembayaran(metode: null, nomorReferensi: null, tanggalBayar: now, now: now),
        'Metode pembayaran belum dipilih. Pilih Tunai atau Transfer untuk mencatat pembayaran lunas.',
      );
      expect(
        LelangRules.validasiPembayaran(
          metode: MetodePembayaran.transfer,
          nomorReferensi: 'X' * 41,
          tanggalBayar: now,
          now: now,
        ),
        'Nomor referensi terlalu panjang. Gunakan maksimal 40 karakter.',
      );
      expect(
        LelangRules.validasiPembayaran(
          metode: MetodePembayaran.tunai,
          nomorReferensi: null,
          tanggalBayar: null,
          now: now,
        ),
        'Tanggal bayar belum dipilih. Pilih tanggal bayar pada formulir pembayaran.',
      );
      expect(
        LelangRules.validasiPembayaran(
          metode: MetodePembayaran.tunai,
          nomorReferensi: null,
          tanggalBayar: now.add(const Duration(days: 1)),
          now: now,
        ),
        'Tanggal bayar melewati hari ini. Pilih tanggal bayar hari ini atau sebelumnya.',
      );
    });

    test('repository menolak nama kosong dan harga nol dengan contoh isian', () async {
      final dbName = 'uxwriting_test_${DateTime.now().microsecondsSinceEpoch}.db';
      final dir = await getDatabasesPath();
      await deleteDatabase(p.join(dir, dbName));
      final app = AppDatabase(databaseName: dbName);
      addTearDown(() async {
        await app.close();
        await deleteDatabase(p.join(dir, dbName));
      });
      final repo = LelangRepository(app);

      await expectLater(
        repo.tambahNelayan(nama: '   '),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            'Nama nelayan masih kosong. Isi nama nelayan, contoh: Budi Santoso.',
          ),
        ),
      );
      await expectLater(
        repo.tambahJenisIkan(nama: 'Tongkol', hargaAwalPerKg: 0),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            'Harga awal per kg masih kosong atau nol. Isi harga di atas 0, contoh: 20.000.',
          ),
        ),
      );
    });
  });

  testWidgets('ux-writing: segmen master kosong menyebut kegunaan dan aksi Tambah yang dapat diketuk', (tester) async {
    _setView(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWith(() => _FakeDemoModeNotifier(false)),
          nelayanProvider.overrideWith(() => _FakeNelayanNotifier([])),
          kapalProvider.overrideWith(() => _FakeKapalNotifier([])),
          jenisIkanProvider.overrideWith(() => _FakeJenisIkanNotifier([])),
          lotListProvider.overrideWith(() => _FakeLotListNotifier([])),
        ],
        child: MaterialApp(theme: AppTheme.build(), home: const MasterDataScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final kosong = tester.widget<Text>(find.byKey(const ValueKey('master-kosong')));
    expect(
      kosong.data,
      'Belum ada nelayan. Nelayan dipakai sebagai pemilik lot dan kapal pada formulir. Tambahkan nelayan pertama lewat Tambah Nelayan di bawah.',
    );
    expect(find.text('Tambah Nelayan'), findsWidgets);

    await tester.tap(find.text('Kapal').first);
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('master-kosong'))).data,
      'Belum ada kapal. Kapal terdaftar dapat dipilih pada formulir lot sesuai pemiliknya. Tambahkan kapal pertama lewat Tambah Kapal di bawah.',
    );

    await tester.tap(find.text('Jenis Ikan').first);
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('master-kosong'))).data,
      'Belum ada jenis ikan. Jenis ikan menentukan nama dan harga awal per kg pada lot baru. Tambahkan jenis ikan pertama lewat Tambah Jenis Ikan di bawah.',
    );

    await tester.tap(find.text('Tambah Jenis Ikan').first);
    await tester.pumpAndSettle();
    expect(find.text('Simpan Jenis Ikan'), findsOneWidget, reason: 'Tombol simpan master baru menyebut aksi dan bendanya');
    expect(tester.takeException(), isNull);
  });

  testWidgets('ux-writing: laporan periode kosong menyebut periode aktif dan pil Periode dapat dibuka', (tester) async {
    _setView(tester);
    final data = LaporanData(
      periode: PeriodeLaporan.bulanIni,
      baris: const [],
      totalDiterimaBersih: 0,
      totalLotLunas: 0,
      totalLotMenunggu: 0,
    );
    final router = GoRouter(
      initialLocation: '/report',
      routes: [GoRoute(path: '/report', builder: (_, _) => const ReportScreen())],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [laporanProvider.overrideWith(() => _FakeLaporanNotifier(data))],
        child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    final kosong = tester.widget<Text>(find.byKey(const ValueKey('report-kosong')));
    expect(
      kosong.data,
      'Belum ada penerimaan pada periode Bulan Ini. Pilih Semua Periode pada pil Periode di atas untuk melihat penerimaan periode lain.',
    );

    await tester.tap(find.byKey(const ValueKey('report-periode')));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Periode'), findsOneWidget);
    expect(find.text('Semua Periode'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('ux-writing: pencarian tanpa hasil menyebut kueri dan Hapus Pencarian mengembalikan daftar', (tester) async {
    _setView(tester);
    final router = GoRouter(
      initialLocation: '/lot-list',
      routes: [
        GoRoute(path: '/lot-list', builder: (_, _) => const LotListScreen()),
        GoRoute(path: '/lot-form', builder: (_, _) => const Scaffold(body: Text('form-route'))),
        GoRoute(path: '/lot-detail/:id', builder: (_, _) => const Scaffold(body: Text('detail-route'))),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [lotListProvider.overrideWith(() => _FakeLotListNotifier([_lotView()]))],
        child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lot-card-1')), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('lot-cari')), 'Zzzxq');
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada lot yang cocok'), findsOneWidget);
    expect(
      find.text('Tidak ada lot untuk pencarian "Zzzxq". Hapus pencarian untuk melihat semua lot.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('lot-card-1')), findsNothing);

    await tester.tap(find.text('Hapus Pencarian'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lot-list-kosong')), findsNothing);
    expect(find.byKey(const ValueKey('lot-card-1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ux-writing: detail Berlangsung tanpa tawaran memisahkan hero dan riwayat lalu validasi menyebut contoh', (tester) async {
    _setView(tester);
    final now = DateTime.now();
    final router = GoRouter(
      initialLocation: '/lot-detail/1',
      routes: [
        GoRoute(path: '/lot-detail/:id', builder: (_, state) => LotDetailScreen(rawId: state.pathParameters['id'])),
        GoRoute(path: '/lot-list', builder: (_, _) => const Scaffold(body: Text('list-route'))),
        GoRoute(path: '/lot-result/:id', builder: (_, _) => const Scaffold(body: Text('result-route'))),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          lotListProvider.overrideWith(
            () => _FakeLotListNotifier([
              _lotView(status: LotStatus.lelangBerlangsung, berakhirPada: now.add(const Duration(minutes: 5))),
            ]),
          ),
          penawaranProvider.overrideWith(() => _FakePenawaranNotifier([])),
          hasilLelangProvider.overrideWith(() => _FakeHasilLelangNotifier([])),
        ],
        child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada'), findsOneWidget, reason: 'Hero tetap menjadi penanda nilai tertinggi yang belum ada');
    expect(find.text('Belum ada penawaran masuk.'), findsOneWidget, reason: 'Keterangan hero dipertahankan sebagai penanda keadaan hero');
    expect(
      find.text('Daftar ini terisi dari penawaran yang dicatat selama lelang berlangsung.'),
      findsOneWidget,
      reason: 'Baris riwayat menjadi informasi daftar yang akan terisi, bukan pengulangan kalimat hero',
    );
    expect(find.text('Belum ada penawaran.'), findsNothing);
    expect(find.text('Masukkan Penawaran'), findsOneWidget);

    final nama = tester.widget<TextField>(
      find.descendant(of: find.byKey(const ValueKey('bid-nama')), matching: find.byType(TextField)),
    );
    expect(nama.decoration?.hintText, 'Contoh: Pak Ridwan');
    final harga = tester.widget<TextField>(
      find.descendant(of: find.byKey(const ValueKey('bid-harga')), matching: find.byType(TextField)),
    );
    expect(harga.decoration?.hintText, '25.000');

    await tester.tap(find.text('Catat Penawaran'));
    await tester.pumpAndSettle();
    expect(
      find.text('Nama penawar masih kosong. Isi nama penawar, contoh: Pak Ridwan.'),
      findsOneWidget,
      reason: 'Validasi penawaran menyebut keadaan dan contoh isian',
    );
    expect(find.byKey(const ValueKey('bid-error')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
