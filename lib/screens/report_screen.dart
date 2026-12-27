import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/models.dart';
import '../providers/providers.dart';
import '../theme/tokens.dart';
import '../utils/formatters.dart';
import '../widgets/overlays.dart';
import '../widgets/ui.dart';

class ReportScreen extends ConsumerWidget {
  const ReportScreen({super.key});

  Future<void> _pilihPeriode(BuildContext context, WidgetRef ref, PeriodeLaporan saatIni) async {
    final dipilih = await showAppSheet<PeriodeLaporan>(
      context,
      builder: (sheetContext) => AppSheetShell(
        title: 'Pilih Periode',
        subtitle: 'Lot Lunas mengikuti tanggal bayar. Lot Menunggu Bayar mengikuti waktu tutup lelang.',
        child: PickerOptionList(
          children: [
            for (final p in PeriodeLaporan.values)
              PickerOptionTile(
                key: ValueKey('periode-${p.name}'),
                title: p.label,
                subtitle: switch (p) {
                  PeriodeLaporan.semua => 'Semua lot Lunas dan Menunggu Bayar.',
                  PeriodeLaporan.bulanIni => 'Tanggal bayar atau tutup lelang pada bulan berjalan.',
                  PeriodeLaporan.tigaPuluhHari => '29 hari terakhir sampai hari ini.',
                },
                selected: p == saatIni,
                onTap: () => Navigator.of(sheetContext).pop(p),
              ),
          ],
        ),
      ),
    );
    if (dipilih == null || dipilih == saatIni) return;
    await ref.read(laporanProvider.notifier).gantiPeriode(dipilih);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final laporanAsync = ref.watch(laporanProvider);
    return Scaffold(
      backgroundColor: AppColors.latar,
      body: SafeArea(
        bottom: false,
        child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.tepiHalaman,
                    0,
                    AppSpacing.tepiHalaman,
                    AppSpacing.sp2,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Laporan Penerimaan',
                          key: const ValueKey('report-judul'),
                          maxLines: 1,
                          style: AppTextStyles.judulPanjang,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Per nelayan',
                        style: TextStyle(
                          fontSize: AppFontSizes.label,
                          fontWeight: FontWeight.w500,
                          color: AppColors.teksSekunder,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: laporanAsync.when(
                    loading: () => const LoadingView(label: 'Memuat laporan penerimaan...'),
                    error: (error, _) => SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.tepiHalaman),
                      child: ErrorView(
                        error: error,
                        onRetry: () => ref.invalidate(laporanProvider),
                      ),
                    ),
                    data: (laporan) => _ReportContent(
                      laporan: laporan,
                      onPilihPeriode: () => _pilihPeriode(context, ref, laporan.periode),
                    ),
                  ),
                ),
              ],
            ),
          ),
      bottomNavigationBar: const AppBottomNav(active: AppTab.laporan),
    );
  }
}

class _ReportContent extends StatelessWidget {
  const _ReportContent({required this.laporan, required this.onPilihPeriode});

  final LaporanData laporan;
  final VoidCallback onPilihPeriode;

  @override
  Widget build(BuildContext context) {
    final heroText = formatRupiah(laporan.totalDiterimaBersih);
    final heroFont = HeroLadder.reportFontSize(heroText);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.tepiHalaman,
        AppSpacing.sp1,
        AppSpacing.tepiHalaman,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PeriodPill(periode: laporan.periode, onTap: onPilihPeriode),
          const SizedBox(height: AppSpacing.sp3),
          SelectionArea(
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.insetKartu, vertical: AppSpacing.sp3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.bar_chart_rounded, size: 15, color: AppColors.unguTeks),
                    SizedBox(width: AppSpacing.sp1),
                    Flexible(
                      child: Text(
                        'Ringkasan',
                        style: TextStyle(
                          fontSize: AppFontSizes.label,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                          color: AppColors.unguTeks,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sp1),
                const Text(
                  'Diterima bersih semua nelayan',
                  style: TextStyle(
                    fontSize: AppFontSizes.label,
                    fontWeight: FontWeight.w500,
                    color: AppColors.teksSekunder,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: AppSpacing.sp1),
                Semantics(
                  label: 'Diterima bersih semua nelayan $heroText',
                  child: Text(
                    heroText,
                    key: ValueKey('report-hero-${heroText.length}'),
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: heroFont,
                      fontWeight: FontWeight.w600,
                      height: 1,
                      letterSpacing: -heroFont * AppFontSizes.trackingHeroEm,
                      color: AppColors.teksUtama,
                      fontFeatures: AppTextStyles.tabular,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sp1),
                  Text(
                    '${laporan.totalLotLunas} lot lunas dan ${laporan.totalLotMenunggu} lot menunggu bayar',
                    key: const ValueKey('report-total-ket'),
                    style: const TextStyle(
                      fontSize: AppFontSizes.keterangan,
                      fontWeight: FontWeight.w400,
                      color: AppColors.teksSekunder,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sp3),
          const Text(
            'Diterima bersih adalah nilai lelang dikurangi retribusi nelayan 2,5 persen. Lot yang belum dibayar belum masuk hitungan ini.',
            style: TextStyle(
              fontSize: AppFontSizes.keterangan,
              fontWeight: FontWeight.w400,
              color: AppColors.teksSekunder,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSpacing.sp3),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.insetKartu, vertical: AppSpacing.sp1),
            child: laporan.baris.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sp5),
                    child: Text(
                      laporan.periode == PeriodeLaporan.semua
                          ? 'Belum ada penerimaan untuk semua periode. Penerimaan akan muncul di sini setelah ada lot Lunas yang tercatat.'
                          : 'Belum ada penerimaan pada periode ${laporan.periode.label}. Pilih Semua Periode pada pil Periode di atas untuk melihat penerimaan periode lain.',
                      key: ValueKey('report-kosong'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppFontSizes.keterangan,
                        color: AppColors.teksSekunder,
                        height: 1.4,
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < laporan.baris.length; i++) ...[
                        if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.pemisah),
                        _NelayanReportBlock(baris: laporan.baris[i]),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _PeriodPill extends StatelessWidget {
  const _PeriodPill({required this.periode, required this.onTap});

  final PeriodeLaporan periode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Periode laporan ${periode.label}',
      child: AppFocusRing(
        enabled: true,
        onActivate: onTap,
        child: Material(
          color: AppColors.kartu,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusPil),
            side: const BorderSide(color: AppColors.garisField, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const ValueKey('report-periode'),
            canRequestFocus: false,
            onTap: onTap,
            splashColor: AppColors.biruUtama.withValues(alpha: 0.08),
            highlightColor: Colors.black.withValues(alpha: 0.035),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.sentuhMin),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.insetKartu),
              child: Row(
                children: [
                  const Text(
                    'Periode',
                    style: TextStyle(
                      fontSize: AppFontSizes.label,
                      fontWeight: FontWeight.w500,
                      color: AppColors.teksSekunder,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sp2),
                  Expanded(
                    child: ExcludeSemantics(
                      child: Text(
                        periode.label,
                        key: const ValueKey('report-periode-nilai'),
                        style: const TextStyle(
                          fontSize: AppFontSizes.isi,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                          color: AppColors.teksUtama,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sp2),
                  const Icon(Icons.expand_more_rounded, size: 19, color: AppColors.teksTersier),
                ],
              ),
            ),
          ),
          ),
        ),
      ),
    );
  }
}

class _NelayanReportBlock extends StatelessWidget {
  const _NelayanReportBlock({required this.baris});

  final BarisLaporan baris;

  @override
  Widget build(BuildContext context) {
    final n = baris.nelayan;
    final id = n.id ?? 0;
    final punyaLunas = baris.lotLunas > 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sp4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InitialAvatar(nama: n.nama, index: id - 1, size: 40),
              const SizedBox(width: AppSpacing.sp3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      n.nama,
                      key: ValueKey('report-nama-$id'),
                      softWrap: true,
                      style: const TextStyle(
                        fontSize: AppFontSizes.judulKartu,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                        color: AppColors.teksUtama,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${baris.lotLunas} lot lunas',
                      style: const TextStyle(
                        fontSize: AppFontSizes.keterangan,
                        fontWeight: FontWeight.w400,
                        color: AppColors.teksSekunder,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sp2),
          LayoutBuilder(
            builder: (context, constraints) {
              const labelStyle = TextStyle(
                fontSize: AppFontSizes.keterangan,
                fontWeight: FontWeight.w500,
                color: AppColors.teksSekunder,
                height: 1.25,
              );
              const valueStyle = TextStyle(
                fontSize: AppFontSizes.nominalBesar,
                fontWeight: FontWeight.w600,
                height: 1.1,
                letterSpacing: -0.2,
                color: AppColors.teksUtama,
                fontFeatures: AppTextStyles.tabular,
              );
              final valueText = formatRupiah(baris.diterimaBersih);
              final muatSejajar = !constraints.hasBoundedWidth ||
                  lebarTeksTerukur(context, 'Diterima bersih', labelStyle) +
                          AppSpacing.sp2 +
                          lebarTeksTerukur(context, valueText, valueStyle) <=
                      constraints.maxWidth;
              if (muatSejajar) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    const Expanded(child: Text('Diterima bersih', style: labelStyle)),
                    const SizedBox(width: AppSpacing.sp2),
                    Text(valueText, key: ValueKey('report-bersih-$id'), style: valueStyle),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Diterima bersih', style: labelStyle),
                  const SizedBox(height: AppSpacing.sp1),
                  Text(valueText, key: ValueKey('report-bersih-$id'), textAlign: TextAlign.right, style: valueStyle),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.sp1),
          Text(
            punyaLunas
                ? 'Nilai lelang ${formatRupiah(baris.nilaiLelang)}, retribusi nelayan ${formatRupiah(baris.retribusiNelayan)}.'
                : 'Nilai lelang dan retribusi nelayan muncul setelah pembayaran lunas tercatat.',
            style: const TextStyle(
              fontSize: AppFontSizes.keterangan,
              fontWeight: FontWeight.w400,
              color: AppColors.teksSekunder,
              height: 1.35,
            ),
          ),
              ],
            ),
          ),
          if (baris.lotMenunggu > 0) ...[
            const SizedBox(height: AppSpacing.sp3),
            Semantics(
              button: baris.menungguLotId != null,
              enabled: baris.menungguLotId != null,
              excludeSemantics: true,
              label: baris.menungguLotId == null
                  ? 'Belum dibayar ${baris.lotMenunggu} lot, ${formatRupiah(baris.belumDibayar)}.'
                  : 'Belum dibayar ${baris.lotMenunggu} lot, ${formatRupiah(baris.belumDibayar)}. Buka detail lot Menunggu Bayar id ${baris.menungguLotId}.',
              child: AppFocusRing(
                enabled: baris.menungguLotId != null,
                onActivate: baris.menungguLotId == null
                    ? null
                    : () => context.push('/lot-detail/${baris.menungguLotId}'),
                radius: AppSizes.radiusFieldDalam,
                child: Material(
                  color: AppColors.belumBg,
                  borderRadius: BorderRadius.circular(AppSizes.radiusFieldDalam),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('report-belum-dibayar-$id'),
                    canRequestFocus: false,
                    onTap: baris.menungguLotId == null
                        ? null
                        : () => context.push('/lot-detail/${baris.menungguLotId}'),
                    splashColor: AppColors.belumTeks.withValues(alpha: 0.10),
                    highlightColor: AppColors.belumTeks.withValues(alpha: 0.06),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: AppSizes.sentuhMin),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp4, vertical: AppSpacing.sp2),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          const labelStyle = TextStyle(
                            fontSize: AppFontSizes.keterangan,
                            fontWeight: FontWeight.w600,
                            color: AppColors.belumTeks,
                            height: 1.3,
                          );
                          const valueStyle = TextStyle(
                            fontSize: AppFontSizes.isi,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                            color: AppColors.belumTeks,
                            height: 1.2,
                            fontFeatures: AppTextStyles.tabular,
                          );
                          final labelText = 'Belum dibayar, ${baris.lotMenunggu} lot';
                          final valueText = formatRupiah(baris.belumDibayar);
                          final muatSejajar = !constraints.hasBoundedWidth ||
                              lebarTeksTerukur(context, labelText, labelStyle) +
                                      AppSpacing.sp2 +
                                      lebarTeksTerukur(context, valueText, valueStyle) <=
                                  constraints.maxWidth;
                          final label = ExcludeSemantics(
                            child: Text(labelText, softWrap: true, style: labelStyle),
                          );
                          if (muatSejajar) {
                            return Row(
                              children: [
                                Expanded(child: label),
                                const SizedBox(width: AppSpacing.sp2),
                                Text(valueText, style: valueStyle),
                              ],
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              label,
                              const SizedBox(height: AppSpacing.sp1),
                              Text(valueText, textAlign: TextAlign.right, style: valueStyle),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
