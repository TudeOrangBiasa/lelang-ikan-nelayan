import 'dart:math' show pow;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lelang_ikan_nelayan/theme/app_theme.dart';
import 'package:lelang_ikan_nelayan/theme/tokens.dart';
import 'package:lelang_ikan_nelayan/widgets/lelang_countdown.dart';

Widget _host(Widget child) => MaterialApp(
      theme: AppTheme.build(),
      home: Scaffold(body: Center(child: child)),
    );

double _luminance(Color color) {
  final argb = color.toARGB32();
  double channel(int shift) {
    final c = ((argb >> shift) & 0xFF) / 255.0;
    return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4).toDouble();
  }
  return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final terang = la > lb ? la : lb;
  final gelap = la > lb ? lb : la;
  return (terang + 0.05) / (gelap + 0.05);
}

void main() {
  test('kontras teks pil countdown minimal 4.5 pada normal, peringatan, dan selesai', () {
    expect(
      _contrast(AppColors.statusBerlangsungTeks, AppColors.statusBerlangsungBg),
      closeTo(5.04, 0.02),
    );
    expect(
      _contrast(AppColors.statusTidakTeks, AppColors.statusTidakBg),
      closeTo(6.29, 0.02),
    );
    expect(
      _contrast(AppColors.teksDiAtasRaised, AppColors.permukaanRaised),
      closeTo(5.33, 0.02),
    );
    expect(_contrast(AppColors.statusBerlangsungTeks, AppColors.statusBerlangsungBg), greaterThanOrEqualTo(4.5));
    expect(_contrast(AppColors.statusTidakTeks, AppColors.statusTidakBg), greaterThanOrEqualTo(4.5));
    expect(_contrast(AppColors.teksDiAtasRaised, AppColors.permukaanRaised), greaterThanOrEqualTo(4.5));
  });

  testWidgets('countdown detail tampil, berkurang tiap detik, lebar stabil, dan berhenti saat dibuang', (tester) async {
    var now = DateTime(2026, 12, 27, 10);
    final berakhir = now.add(const Duration(minutes: 2, seconds: 5));
    final semantics = tester.ensureSemantics();
    var expired = 0;
    await tester.pumpWidget(
      _host(
        LelangCountdown(
          key: const ValueKey('countdown'),
          berakhirPada: berakhir,
          clock: () => now,
          onExpired: () => expired++,
        ),
      ),
    );

    expect(find.text('02:05'), findsOneWidget);
    expect(find.text('Sisa waktu'), findsOneWidget);
    expect(find.bySemanticsLabel('Sisa waktu lelang 2 menit'), findsOneWidget);
    final textFinder = find.byKey(const ValueKey('countdown-teks'));
    final widthAwal = tester.getSize(textFinder).width;
    expect(tester.widget<Text>(textFinder).style?.fontFeatures, AppTextStyles.tabular);

    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('02:04'), findsOneWidget);
    expect(find.bySemanticsLabel('Sisa waktu lelang 2 menit'), findsOneWidget);
    expect(tester.getSize(textFinder).width, closeTo(widthAwal, 0.01));

    now = now.add(const Duration(seconds: 59));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('01:05'), findsOneWidget);
    expect(find.bySemanticsLabel('Sisa waktu lelang 1 menit'), findsOneWidget);
    expect(tester.getSize(textFinder).width, closeTo(widthAwal, 0.01));
    expect(expired, 0);

    await tester.pumpWidget(const SizedBox.shrink());
    now = now.add(const Duration(minutes: 10));
    await tester.pump(const Duration(seconds: 2));
    expect(expired, 0);
    semantics.dispose();
  });

  testWidgets('countdown memakai warna status normal lalu peringatan 60 detik terakhir', (tester) async {
    var now = DateTime(2026, 12, 27, 10);
    final key = const ValueKey('countdown');
    await tester.pumpWidget(
      _host(
        LelangCountdown(
          key: key,
          berakhirPada: now.add(const Duration(seconds: 61)),
          clock: () => now,
        ),
      ),
    );

    Text teks() => tester.widget<Text>(find.byKey(const ValueKey('countdown-teks')));
    BoxDecoration dekorasi() {
      final box = tester.widget<DecoratedBox>(
        find.descendant(of: find.byKey(key), matching: find.byType(DecoratedBox)).first,
      );
      return box.decoration as BoxDecoration;
    }

    expect(teks().data, '01:01');
    expect(teks().style?.color, AppColors.statusBerlangsungTeks);
    expect(dekorasi().color, AppColors.statusBerlangsungBg);
    expect(find.text('Sisa waktu'), findsOneWidget);
    expect(find.byIcon(Icons.timer_outlined), findsOneWidget);

    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(teks().data, '01:00');
    expect(teks().style?.color, AppColors.statusTidakTeks);
    expect(dekorasi().color, AppColors.statusTidakBg);
    expect(find.text('Hampir berakhir'), findsOneWidget);
    expect(find.text('Sisa waktu'), findsNothing);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    expect(
      find.bySemanticsLabel('Hampir berakhir. Sisa waktu lelang satu menit atau kurang'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('label semantik countdown hanya berubah pada ambang menit, peringatan, dan berakhir', (tester) async {
    var now = DateTime(2026, 12, 27, 10);
    final berakhir = now.add(const Duration(minutes: 2, seconds: 5));
    final semantics = tester.ensureSemantics();
    var expired = 0;
    await tester.pumpWidget(
      _host(
        LelangCountdown(
          key: const ValueKey('countdown-ambang'),
          berakhirPada: berakhir,
          clock: () => now,
          onExpired: () => expired++,
        ),
      ),
    );
    expect(find.bySemanticsLabel('Sisa waktu lelang 2 menit'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'detik')), findsNothing);

    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('02:04'), findsOneWidget);
    expect(find.bySemanticsLabel('Sisa waktu lelang 2 menit'), findsOneWidget);

    now = now.add(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('01:59'), findsOneWidget);
    expect(find.bySemanticsLabel('Sisa waktu lelang 1 menit'), findsOneWidget);

    now = now.add(const Duration(seconds: 59));
    await tester.pump(const Duration(seconds: 59));
    expect(find.text('01:00'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Hampir berakhir. Sisa waktu lelang satu menit atau kurang'),
      findsOneWidget,
    );

    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:59'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Hampir berakhir. Sisa waktu lelang satu menit atau kurang'),
      findsOneWidget,
    );

    now = now.add(const Duration(seconds: 59));
    await tester.pump(const Duration(seconds: 59));
    await tester.pump();
    expect(find.text('Lelang berakhir'), findsOneWidget);
    expect(find.bySemanticsLabel('Lelang berakhir'), findsOneWidget);
    expect(expired, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    semantics.dispose();
  });

  testWidgets('lebar digit countdown detail dan ringkas sama pada 09:59 dan 09:58', (tester) async {
    var now = DateTime(2026, 12, 27, 10);
    final berakhir = now.add(const Duration(minutes: 9, seconds: 59));
    await tester.pumpWidget(
      _host(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LelangCountdown(
              key: const ValueKey('detail-lebar'),
              berakhirPada: berakhir,
              clock: () => now,
            ),
            const SizedBox(height: 12),
            LelangCountdown(
              key: const ValueKey('ringkas-lebar'),
              berakhirPada: berakhir,
              variant: LelangCountdownVariant.compact,
              clock: () => now,
            ),
          ],
        ),
      ),
    );
    expect(find.text('09:59'), findsOneWidget);
    expect(find.text('Sisa 09:59'), findsOneWidget);
    final detailFinder = find.descendant(
      of: find.byKey(const ValueKey('detail-lebar')),
      matching: find.byKey(const ValueKey('countdown-teks')),
    );
    final ringkasFinder = find.descendant(
      of: find.byKey(const ValueKey('ringkas-lebar')),
      matching: find.byKey(const ValueKey('countdown-teks')),
    );
    expect(tester.widget<Text>(detailFinder).style?.fontFeatures, contains(const FontFeature.tabularFigures()));
    expect(tester.widget<Text>(ringkasFinder).style?.fontFeatures, contains(const FontFeature.tabularFigures()));
    final lebarDetail = tester.getSize(detailFinder).width;
    final lebarRingkas = tester.getSize(ringkasFinder).width;

    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('09:58'), findsOneWidget);
    expect(find.text('Sisa 09:58'), findsOneWidget);
    expect(tester.getSize(detailFinder).width, closeTo(lebarDetail, 0.01));
    expect(tester.getSize(ringkasFinder).width, closeTo(lebarRingkas, 0.01));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('countdown berakhir tanpa angka negatif dan memanggil onExpired satu kali', (tester) async {
    var now = DateTime(2026, 12, 27, 10);
    final berakhir = now.add(const Duration(seconds: 1));
    final semantics = tester.ensureSemantics();
    var expired = 0;
    await tester.pumpWidget(
      _host(
        LelangCountdown(
          key: const ValueKey('countdown'),
          berakhirPada: berakhir,
          clock: () => now,
          onExpired: () => expired++,
        ),
      ),
    );
    expect(find.text('00:01'), findsOneWidget);

    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Lelang berakhir'), findsOneWidget);
    expect(find.byKey(const ValueKey('countdown-teks')), findsNothing);
    expect(find.bySemanticsLabel('Lelang berakhir'), findsOneWidget);
    expect(find.byIcon(Icons.timer_off_outlined), findsOneWidget);
    final teksSelesai = tester.widget<Text>(find.text('Lelang berakhir'));
    expect(teksSelesai.style?.color, AppColors.teksDiAtasRaised);
    final selesaiBox = tester.widget<DecoratedBox>(
      find.descendant(of: find.byKey(const ValueKey('countdown')), matching: find.byType(DecoratedBox)).first,
    );
    expect((selesaiBox.decoration as BoxDecoration).color, AppColors.permukaanRaised);
    expect(expired, 1);
    expect(find.textContaining('-'), findsNothing);

    now = now.add(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 2));
    expect(expired, 1);
    expect(find.text('Lelang berakhir'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    semantics.dispose();
  });

  testWidgets('countdown ringkas menampilkan Sisa MM:SS dan berubah merah pada peringatan', (tester) async {
    var now = DateTime(2026, 12, 27, 10);
    await tester.pumpWidget(
      _host(
        LelangCountdown(
          key: const ValueKey('countdown-ringkas'),
          berakhirPada: now.add(const Duration(minutes: 8)),
          variant: LelangCountdownVariant.compact,
          clock: () => now,
        ),
      ),
    );
    expect(find.text('Sisa 08:00'), findsOneWidget);

    now = now.add(const Duration(minutes: 7, seconds: 5));
    await tester.pumpWidget(
      _host(
        LelangCountdown(
          key: const ValueKey('countdown-ringkas-merah'),
          berakhirPada: now.add(const Duration(seconds: 55)),
          variant: LelangCountdownVariant.compact,
          clock: () => now,
        ),
      ),
    );
    expect(find.text('Sisa 00:55'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('countdown-teks'))).style?.color,
      AppColors.statusTidakTeks,
    );
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    expect(
      find.bySemanticsLabel('Hampir berakhir. Sisa waktu lelang satu menit atau kurang'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('pil countdown detail 320dp dan 390dp skala teks 200 persen tidak overflow pada sisa 90 detik dan peringatan', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final lebar in [320.0, 390.0]) {
      for (final sisaDetik in [90, 45]) {
        tester.view.physicalSize = Size(lebar, 900);
        tester.view.devicePixelRatio = 1.0;
        final now = DateTime(2026, 12, 27, 10);
        final key = ValueKey('detail-$lebar-$sisaDetik');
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
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Wrap(
                      children: [
                        LelangCountdown(
                          key: key,
                          berakhirPada: now.add(Duration(seconds: sisaDetik)),
                          clock: () => now,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        final alasan = 'lebar $lebar, sisa $sisaDetik detik, skala teks 2.0';
        expect(tester.takeException(), isNull, reason: alasan);

        final pill = find.byKey(key);
        final timeFinder = find.descendant(
          of: pill,
          matching: find.byKey(const ValueKey('countdown-teks')),
        );
        expect(timeFinder, findsOneWidget, reason: alasan);
        final teksWaktu = tester.widget<Text>(timeFinder);
        expect(teksWaktu.data, sisaDetik == 90 ? '01:30' : '00:45', reason: alasan);
        expect(teksWaktu.overflow, isNot(TextOverflow.ellipsis), reason: alasan);
        expect(
          find.descendant(of: pill, matching: find.text(sisaDetik == 90 ? 'Sisa waktu' : 'Hampir berakhir')),
          findsOneWidget,
          reason: alasan,
        );
        final pillRect = tester.getRect(pill);
        final timeRect = tester.getRect(timeFinder);
        expect(timeRect.left, greaterThanOrEqualTo(pillRect.left - 0.01), reason: alasan);
        expect(timeRect.right, lessThanOrEqualTo(pillRect.right + 0.01), reason: alasan);
        expect(timeRect.top, greaterThanOrEqualTo(pillRect.top - 0.01), reason: alasan);
        expect(timeRect.bottom, lessThanOrEqualTo(pillRect.bottom + 0.01), reason: alasan);
        final paragraph = tester.renderObject<RenderParagraph>(timeFinder);
        expect(paragraph.didExceedMaxLines, isFalse, reason: alasan);
        expect(
          find.bySemanticsLabel(
            sisaDetik == 90
                ? 'Sisa waktu lelang 1 menit'
                : 'Hampir berakhir. Sisa waktu lelang satu menit atau kurang',
          ),
          findsOneWidget,
          reason: alasan,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      }
    }
  });
}
