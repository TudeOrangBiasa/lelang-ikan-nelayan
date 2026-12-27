import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/models.dart';
import '../providers/providers.dart';
import '../services/lelang_rules.dart';
import '../theme/tokens.dart';
import '../utils/formatters.dart';
import '../utils/input_formatters.dart';
import '../widgets/overlays.dart';
import '../widgets/ui.dart';
import 'route_error_screen.dart';

class LotResultScreen extends ConsumerWidget {
  const LotResultScreen({super.key, required this.rawId});

  final String? rawId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = int.tryParse(rawId ?? '');
    if (id == null) {
      return RouteErrorScreen(
        title: 'Hasil dan Pembayaran',
        message: 'Lot "${rawId ?? ''}" tidak ditemukan. Kembali ke Daftar Lot lalu pilih lot dari daftar.',
        onBack: () => context.go('/lot-list'),
      );
    }
    final lotAsync = ref.watch(lotListProvider);
    final bidAsync = ref.watch(penawaranProvider);
    final hasilAsync = ref.watch(hasilLelangProvider);

    for (final a in [lotAsync, bidAsync, hasilAsync]) {
      if (a.hasError) {
        return Scaffold(
          backgroundColor: AppColors.latar,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.tepiHalaman),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AppBackButton(onPressed: () => context.go('/lot-detail/$id')),
                      const SizedBox(width: AppSpacing.sp3),
                      Expanded(child: Text('Hasil Lelang', style: AppTextStyles.judulBesar)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sp6),
                  ErrorView(
                    error: a.error!,
                    onRetry: () {
                      ref.invalidate(lotListProvider);
                      ref.invalidate(penawaranProvider);
                      ref.invalidate(hasilLelangProvider);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      }
    }
    if (!lotAsync.hasValue || !bidAsync.hasValue || !hasilAsync.hasValue) {
      return const Scaffold(
        backgroundColor: AppColors.latar,
        body: SafeArea(child: LoadingView(label: 'Memuat hasil lelang...')),
      );
    }

    LotView? view;
    for (final v in lotAsync.requireValue) {
      if (v.lot.id == id) {
        view = v;
        break;
      }
    }
    if (view == null) {
      return RouteErrorScreen(
        title: 'Hasil dan Pembayaran',
        message: 'Lot dengan id $id tidak ditemukan. Kembali ke Daftar Lot lalu pilih lot dari daftar.',
        onBack: () => context.go('/lot-list'),
      );
    }
    HasilLelang? hasil;
    for (final h in hasilAsync.requireValue) {
      if (h.lotId == id) {
        hasil = h;
        break;
      }
    }
    final status = view.lot.status;
    if (hasil == null || (status != LotStatus.menungguBayar && status != LotStatus.lunas)) {
      return RouteErrorScreen(
        title: 'Hasil dan Pembayaran',
        message: 'Hasil lelang belum tersedia untuk lot ini. Tutup lelang yang sudah memiliki penawaran terlebih dahulu.',
        onBack: () => context.go('/lot-detail/$id'),
        backLabel: 'Kembali ke Detail Lot',
      );
    }
    final bids = bidAsync.requireValue.where((p) => p.lotId == id).toList();
    return _LotResultBody(
      key: ValueKey('result-$id'),
      view: view,
      hasil: hasil,
      penawaran: bids,
    );
  }
}

class _LotResultBody extends ConsumerStatefulWidget {
  const _LotResultBody({
    super.key,
    required this.view,
    required this.hasil,
    required this.penawaran,
  });

  final LotView view;
  final HasilLelang hasil;
  final List<Penawaran> penawaran;

  @override
  ConsumerState<_LotResultBody> createState() => _LotResultBodyState();
}

class _LotResultBodyState extends ConsumerState<_LotResultBody> {
  final _refCtrl = TextEditingController();
  MetodePembayaran? _metode = MetodePembayaran.tunai;
  late DateTime _tanggalBayar;
  bool _submitting = false;
  bool _bannerVisible = false;

  @override
  void initState() {
    super.initState();
    _tanggalBayar = dateOnly(DateTime.now());
    _bannerVisible = widget.view.lot.status == LotStatus.lunas;
    _refCtrl.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _refCtrl.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final hariIni = dateOnly(DateTime.now());
    final dipilih = await showDatePicker(
      context: context,
      initialDate: _tanggalBayar.isAfter(hariIni) ? hariIni : _tanggalBayar,
      firstDate: DateTime(2000),
      lastDate: hariIni,
      helpText: 'Pilih Tanggal Bayar',
      cancelText: 'Batal',
      confirmText: 'Pilih Tanggal Bayar',
    );
    if (dipilih == null || !mounted) return;
    setState(() => _tanggalBayar = dateOnly(dipilih));
  }

  Future<void> _catatLunas() async {
    if (_submitting) return;
    final refTeks = _refCtrl.text.trim();
    final pesan = LelangRules.validasiPembayaran(
      metode: _metode,
      nomorReferensi: refTeks.isEmpty ? null : refTeks,
      tanggalBayar: _tanggalBayar,
      now: DateTime.now(),
    );
    if (pesan != null) {
      await showInfoDialog(context, title: 'Pembayaran belum lengkap', message: dialogText(pesan));
      return;
    }
    final total = formatRupiah(widget.hasil.dibayarPembeli);
    final ya = await showConfirmDialog(
      context,
      title: 'Catat Pembayaran Lunas?',
      message: dialogText(
        'Total bayar pembeli $total akan dicatat lunas penuh dengan metode ${_metode!.label}. Pencatatan ini tidak dapat diubah.',
      ),
      confirmLabel: 'Catat Pembayaran Lunas',
      confirmKey: const ValueKey('dialog-konfirmasi-lunas'),
    );
    if (!ya || !mounted) return;
    setState(() => _submitting = true);
    try {
      await ref.read(repositoryProvider).catatPembayaran(
            lotId: widget.view.lot.id!,
            metode: _metode,
            nomorReferensi: refTeks.isEmpty ? null : refTeks,
            tanggalBayar: _tanggalBayar,
          );
      ref.read(dataRevisionProvider.notifier).bump();
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _bannerVisible = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      await showErrorDialog(context, error, title: 'Pembayaran belum tercatat');
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final lot = view.lot;
    final hasil = widget.hasil;
    final sudahLunas = lot.status == LotStatus.lunas;
    final metodeAktif = sudahLunas ? hasil.metodePembayaran : _metode;
    final tanggalTampil = sudahLunas ? (hasil.tanggalBayar ?? _tanggalBayar) : _tanggalBayar;
    final bannerText =
        'Lunas ${formatTanggalPendek(tanggalTampil)}, ${(metodeAktif ?? MetodePembayaran.tunai).label}.';

    final riwayat = widget.penawaran.take(3).toList();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/lot-detail/${lot.id}');
      },
      child: Scaffold(
        backgroundColor: AppColors.latar,
        resizeToAvoidBottomInset: true,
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
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppBackButton(
                      key: const ValueKey('result-kembali'),
                      onPressed: () => context.go('/lot-detail/${lot.id}'),
                      semanticLabel: 'Kembali ke Detail Lot',
                    ),
                    const SizedBox(width: AppSpacing.sp3),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sp2),
                        child: Text(
                          'Hasil Lelang',
                          style: AppTextStyles.judulBesar.copyWith(height: 1),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (sudahLunas)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.tepiHalaman,
                    0,
                    AppSpacing.tepiHalaman,
                    AppSpacing.sp2,
                  ),
                  child: _PaidBannerSlot(text: bannerText, visible: _bannerVisible),
                ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('result-scroll'),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.tepiHalaman,
                    0,
                    AppSpacing.tepiHalaman,
                    AppSpacing.sp5,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SelectionArea(child: _WinnerCard(view: view, hasil: hasil)),
                      const SizedBox(height: AppSpacing.sp2),
                      SelectionArea(child: _SummaryCard(hasil: hasil)),
                      const SizedBox(height: AppSpacing.sp2),
                      if (sudahLunas)
                        SelectionArea(child: _PaidInfoCard(hasil: hasil))
                      else
                        _PaymentFormCard(
                          metode: _metode,
                          refCtrl: _refCtrl,
                          tanggal: _tanggalBayar,
                          onMetode: (m) => setState(() => _metode = m),
                          onTanggal: _pilihTanggal,
                        ),
                      const SizedBox(height: AppSpacing.sp2),
                      SelectionArea(
                        child: _ShortHistoryCard(
                          penawaran: riwayat,
                          penawaranMenangId: hasil.penawaranMenangId,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (!sudahLunas)
                Container(
                  color: AppColors.latar,
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.tepiHalaman,
                        AppSpacing.sp1,
                        AppSpacing.tepiHalaman,
                        AppSpacing.sp3,
                      ),
                      child: PrimaryButton(
                        key: const ValueKey('bayar-lunas-submit'),
                        label: 'Catat Pembayaran Lunas',
                        busy: _submitting,
                        onPressed: _submitting ? null : _catatLunas,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaidBannerSlot extends StatelessWidget {
  const _PaidBannerSlot({required this.text, required this.visible});

  final String text;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.slotBanner,
      child: IgnorePointer(
        child: AnimatedSlide(
          offset: visible ? Offset.zero : const Offset(0, 6 / AppSizes.slotBanner),
          duration: motion(context, visible ? AppMotion.bannerMasuk : AppMotion.bannerKeluar),
          curve: AppMotion.easeOutStrong,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: motion(context, visible ? AppMotion.bannerMasuk : AppMotion.bannerKeluar),
            curve: AppMotion.easeOutStrong,
            child: Container(
              key: const ValueKey('paid-banner'),
              height: AppSizes.slotBanner,
              decoration: BoxDecoration(
                color: AppColors.hijauMuda,
                borderRadius: BorderRadius.circular(AppSizes.radiusFieldDalam),
              ),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp3),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline_rounded, size: 15, color: AppColors.hijauTeks),
                  const SizedBox(width: AppSpacing.sp2),
                  Expanded(
                    child: Text(
                      text,
                      key: const ValueKey('paid-banner-teks'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: AppFontSizes.keterangan,
                        fontWeight: FontWeight.w600,
                        color: AppColors.hijauTeks,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WinnerCard extends StatelessWidget {
  const _WinnerCard({required this.view, required this.hasil});

  final LotView view;
  final HasilLelang hasil;

  @override
  Widget build(BuildContext context) {
    final kapal = view.kapal?.nama ?? 'Tanpa kapal terdaftar';
    return AppCard(
      padding: const EdgeInsets.fromLTRB(AppSpacing.insetKartu, AppSpacing.sp3, AppSpacing.insetKartu, AppSpacing.sp3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              const labelStyle = TextStyle(
                fontSize: AppFontSizes.label,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.1,
                color: AppColors.biruTeks,
                height: 1.15,
              );
              const ikonKepala = Icon(Icons.emoji_events_outlined, size: 15, color: AppColors.biruTeks);
              final visual = statusVisual(view.lot.status);
              final chipStyle = TextStyle(
                fontSize: AppFontSizes.keterangan,
                fontWeight: FontWeight.w600,
                color: visual.fg,
                height: 1.1,
              );
              // Lebar chip mengikuti rumus StatusChip: padding horizontal 12
              // dua sisi, ikon 13, jarak 4, lalu label status terukur.
              final lebarChip = 12 * 2 +
                  13 +
                  AppSpacing.sp1 +
                  lebarTeksTerukur(context, visual.label, chipStyle);
              final lebarKepala = 15 + AppSpacing.sp1 + lebarTeksTerukur(context, 'Pemenang', labelStyle);
              final muatSejajar =
                  !constraints.hasBoundedWidth || lebarKepala + AppSpacing.sp2 + lebarChip <= constraints.maxWidth;
              if (muatSejajar) {
                return Row(
                  children: [
                    ikonKepala,
                    const SizedBox(width: AppSpacing.sp1),
                    const Expanded(child: Text('Pemenang', style: labelStyle)),
                    const SizedBox(width: AppSpacing.sp2),
                    StatusChip(key: const ValueKey('result-status'), status: view.lot.status),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [ikonKepala, const SizedBox(width: AppSpacing.sp1), const Text('Pemenang', style: labelStyle)],
                  ),
                  const SizedBox(height: AppSpacing.sp1),
                  StatusChip(key: const ValueKey('result-status'), status: view.lot.status),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.sp2),
          LayoutBuilder(
            builder: (context, constraints) {
              const nameStyle = TextStyle(
                fontSize: AppFontSizes.judulBagian,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.4,
                color: AppColors.teksUtama,
                height: 1.12,
              );
              const labelStyle = TextStyle(
                fontSize: AppFontSizes.keterangan,
                fontWeight: FontWeight.w500,
                color: AppColors.teksSekunder,
                height: 1.2,
              );
              const valueStyle = TextStyle(
                fontSize: AppFontSizes.heroKecil,
                fontWeight: FontWeight.w600,
                height: 1,
                letterSpacing: -0.7,
                color: AppColors.teksUtama,
                fontFeatures: AppTextStyles.tabular,
              );
              final valueText = formatRupiah(hasil.hargaMenangPerKg);
              final lebarKanan = lebarTeksTerukur(context, 'Harga menang per kg', labelStyle) >
                      lebarTeksTerukur(context, valueText, valueStyle)
                  ? lebarTeksTerukur(context, 'Harga menang per kg', labelStyle)
                  : lebarTeksTerukur(context, valueText, valueStyle);
              var lebarKataTerpanjang = 0.0;
              for (final kata in hasil.namaPemenang.trim().split(RegExp(r'\s+'))) {
                if (kata.isEmpty) continue;
                final lebarKata = lebarTeksTerukur(context, kata, nameStyle);
                if (lebarKata > lebarKataTerpanjang) lebarKataTerpanjang = lebarKata;
              }
              final muatSejajar = !constraints.hasBoundedWidth ||
                  lebarKanan + AppSpacing.sp3 + lebarKataTerpanjang <= constraints.maxWidth;
              final nama = Text(
                hasil.namaPemenang,
                key: const ValueKey('result-pemenang'),
                softWrap: true,
                style: nameStyle,
              );
              final kolomHarga = Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Harga menang per kg', style: labelStyle),
                  const SizedBox(height: AppSpacing.sp2),
                  Text(valueText, key: const ValueKey('result-harga-menang'), style: valueStyle),
                ],
              );
              if (muatSejajar) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [Expanded(child: nama), const SizedBox(width: AppSpacing.sp3), kolomHarga],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  nama,
                  const SizedBox(height: AppSpacing.sp2),
                  const Text('Harga menang per kg', textAlign: TextAlign.right, style: labelStyle),
                  const SizedBox(height: AppSpacing.sp2),
                  Text(valueText, key: const ValueKey('result-harga-menang'), textAlign: TextAlign.right, style: valueStyle),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.sp2),
          Text(
            '${view.jenis.nama}, ${formatBeratKg(hasil.beratKgSnapshot)} \u00B7 ${view.nelayan.nama}, $kapal',
            key: const ValueKey('result-meta'),
            softWrap: true,
            style: const TextStyle(
              fontSize: AppFontSizes.keterangan,
              fontWeight: FontWeight.w400,
              color: AppColors.teksSekunder,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      fontSize: AppFontSizes.label,
      fontWeight: emphasized ? FontWeight.w600 : FontWeight.w400,
      color: AppColors.teksIsi,
      height: 1.35,
    );
    final valueStyle = emphasized
        ? const TextStyle(
            fontSize: AppFontSizes.nominalBesar,
            fontWeight: FontWeight.w600,
            height: 1.1,
            letterSpacing: -0.2,
            color: AppColors.teksUtama,
            fontFeatures: AppTextStyles.tabular,
          )
        : const TextStyle(
            fontSize: AppFontSizes.label,
            fontWeight: FontWeight.w600,
            height: 1.35,
            color: AppColors.teksIsi,
            fontFeatures: AppTextStyles.tabular,
          );
    return Padding(
      padding: EdgeInsets.symmetric(vertical: emphasized ? AppSpacing.sp3 : AppSpacing.sp1),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final muatSejajar = !constraints.hasBoundedWidth ||
              lebarTeksTerukur(context, label, labelStyle) +
                      AppSpacing.sp3 +
                      lebarTeksTerukur(context, value, valueStyle) <=
                  constraints.maxWidth;
          if (muatSejajar) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(label, softWrap: true, style: labelStyle)),
                const SizedBox(width: AppSpacing.sp3),
                Text(value, softWrap: true, textAlign: TextAlign.right, style: valueStyle),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(label, softWrap: true, style: labelStyle),
              const SizedBox(height: AppSpacing.sp1),
              Text(value, softWrap: true, textAlign: TextAlign.right, style: valueStyle),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.hasil});

  final HasilLelang hasil;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String, bool)>[
      ('Harga menang per kg', formatRupiah(hasil.hargaMenangPerKg), false),
      ('Berat lot', formatBeratKg(hasil.beratKgSnapshot), false),
      ('Nilai lelang', formatRupiah(hasil.nilaiLelang), false),
      ('Retribusi nelayan 2,5 persen', formatRupiah(hasil.retribusiNelayan), false),
      ('Diterima nelayan', formatRupiah(hasil.diterimaNelayan), true),
      ('Retribusi pembeli 2,5 persen', formatRupiah(hasil.retribusiPembeli), false),
      ('Total bayar pembeli', formatRupiah(hasil.dibayarPembeli), true),
    ];
    return AppCard(
      key: const ValueKey('result-ringkasan'),
      padding: const EdgeInsets.fromLTRB(AppSpacing.insetKartu, AppSpacing.sp3, AppSpacing.insetKartu, AppSpacing.sp3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            _ValueRow(label: rows[i].$1, value: rows[i].$2, emphasized: rows[i].$3),
            if (i < rows.length - 1) const Divider(height: 1, thickness: 1, color: AppColors.pemisah),
          ],
        ],
      ),
    );
  }
}

class _ShortHistoryCard extends StatelessWidget {
  const _ShortHistoryCard({required this.penawaran, required this.penawaranMenangId});

  final List<Penawaran> penawaran;
  final int penawaranMenangId;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(AppSpacing.insetKartu, AppSpacing.sp3, AppSpacing.insetKartu, AppSpacing.sp3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Riwayat penawaran terakhir', style: AppTextStyles.judulKartu),
          const SizedBox(height: AppSpacing.sp2),
          if (penawaran.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.sp2),
              child: Text('Belum ada penawaran.', style: AppTextStyles.keterangan),
            )
          else
            for (var i = 0; i < penawaran.length; i++)
              Padding(
                padding: EdgeInsets.only(bottom: i < penawaran.length - 1 ? AppSpacing.sp2 : 0),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '${penawaran[i].namaPembeli}, ${formatRupiah(penawaran[i].hargaPerKg)} per kg, pukul ${formatJam(penawaran[i].createdAt)}.'),
                      if (penawaran[i].id == penawaranMenangId)
                        const TextSpan(
                          text: '\nHarga menang.',
                          style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.teksUtama),
                        ),
                    ],
                  ),
                  style: const TextStyle(
                    fontSize: AppFontSizes.keterangan,
                    fontWeight: FontWeight.w400,
                    color: AppColors.teksIsi,
                    height: 1.4,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _PaymentFormCard extends StatelessWidget {
  const _PaymentFormCard({
    required this.metode,
    required this.refCtrl,
    required this.tanggal,
    required this.onMetode,
    required this.onTanggal,
  });

  final MetodePembayaran? metode;
  final TextEditingController refCtrl;
  final DateTime tanggal;
  final ValueChanged<MetodePembayaran> onMetode;
  final VoidCallback onTanggal;

  @override
  Widget build(BuildContext context) {
    final transfer = metode == MetodePembayaran.transfer;
    return AppCard(
      key: const ValueKey('result-pembayaran'),
      padding: const EdgeInsets.fromLTRB(AppSpacing.insetKartu, AppSpacing.sp3, AppSpacing.insetKartu, AppSpacing.sp3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              const titleStyle = TextStyle(
                fontSize: AppFontSizes.judulKartu,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
                color: AppColors.teksUtama,
                height: 1.25,
              );
              final keteranganStyle = AppTextStyles.label.copyWith(fontWeight: FontWeight.w500);
              final muatSejajar = !constraints.hasBoundedWidth ||
                  lebarTeksTerukur(context, 'Pembayaran', titleStyle) +
                          AppSpacing.sp2 +
                          lebarTeksTerukur(context, 'Metode pembayaran', keteranganStyle) <=
                      constraints.maxWidth;
              if (muatSejajar) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    const Expanded(child: Text('Pembayaran', style: titleStyle)),
                    const SizedBox(width: AppSpacing.sp2),
                    Text('Metode pembayaran', style: keteranganStyle),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Pembayaran', style: titleStyle),
                  const SizedBox(height: AppSpacing.sp1),
                  Text('Metode pembayaran', style: keteranganStyle),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.sp3),
          Row(
            children: [
              Expanded(
                child: _MetodePilihan(
                  key: const ValueKey('metode-tunai'),
                  label: 'Tunai',
                  icon: Icons.payments_outlined,
                  selected: metode == MetodePembayaran.tunai,
                  onTap: () => onMetode(MetodePembayaran.tunai),
                ),
              ),
              const SizedBox(width: AppSpacing.sp2),
              Expanded(
                child: _MetodePilihan(
                  key: const ValueKey('metode-transfer'),
                  label: 'Transfer',
                  icon: Icons.account_balance_outlined,
                  selected: metode == MetodePembayaran.transfer,
                  onTap: () => onMetode(MetodePembayaran.transfer),
                ),
              ),
            ],
          ),
          AnimatedSize(
            duration: motion(context, AppMotion.fieldKondisional),
            curve: AppMotion.easeInOutStrong,
            alignment: Alignment.topCenter,
            child: transfer
                ? AnimatedOpacity(
                    opacity: 1,
                    duration: motion(context, AppMotion.fokusField),
                    child: Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sp3),
                      child: AppFormField(
                        key: const ValueKey('bayar-referensi'),
                        label: 'Nomor referensi (opsional)',
                        labelTrailing: Text(
                          '${refCtrl.text.length}/40',
                          style: const TextStyle(
                            fontSize: AppFontSizes.keterangan,
                            fontWeight: FontWeight.w500,
                            color: AppColors.teksSekunder,
                            fontFeatures: AppTextStyles.tabular,
                          ),
                        ),
                        controller: refCtrl,
                        hintText: 'Contoh: TRF-20261219-001',
                        inputFormatters: const [BatasKarakterFormatter(40)],
                        textInputAction: TextInputAction.next,
                        semanticLabel: 'Nomor referensi transfer opsional maksimal 40 karakter',
                        labelSpacing: AppSpacing.sp2,
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: AppSpacing.sp3),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tanggal bayar',
                style: TextStyle(
                  fontSize: AppFontSizes.label,
                  fontWeight: FontWeight.w600,
                  color: AppColors.teksSekunder,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: AppSpacing.sp2),
              TapFieldBox(
                key: const ValueKey('bayar-tanggal'),
                value: formatTanggalField(tanggal),
                icon: Icons.calendar_month_outlined,
                onTap: onTanggal,
                semanticLabel: 'Tanggal bayar ${formatTanggalField(tanggal)}',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sp3),
          const Text(
            'Pembayaran dicatat lunas penuh.',
            key: ValueKey('bayar-bantuan'),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: AppFontSizes.keterangan,
              fontWeight: FontWeight.w400,
              color: AppColors.teksSekunder,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetodePilihan extends StatelessWidget {
  const _MetodePilihan({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Metode pembayaran $label',
      child: AppFocusRing(
        enabled: true,
        onActivate: onTap,
        radius: AppSizes.radiusField,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppSizes.radiusField),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            canRequestFocus: false,
            onTap: onTap,
            splashColor: AppColors.biruUtama.withValues(alpha: 0.08),
            highlightColor: AppColors.biruUtama.withValues(alpha: 0.05),
            child: AnimatedContainer(
            duration: motion(context, AppMotion.radioTitik),
            curve: AppMotion.easeOutStrong,
            constraints: const BoxConstraints(minHeight: AppSizes.sentuhMin),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp2),
            decoration: BoxDecoration(
              color: selected ? AppColors.kartu : AppColors.permukaanInset,
              borderRadius: BorderRadius.circular(AppSizes.radiusField),
              border: Border.all(
                color: selected ? AppColors.biruUtama : AppColors.garisField,
                width: 2,
              ),
            ),
            child: ExcludeSemantics(
              child: Row(
                children: [
                  _RadioCircle(selected: selected),
                  const SizedBox(width: AppSpacing.sp1),
                  Icon(icon, size: 24, color: selected ? AppColors.biruUtama : AppColors.teksSekunder),
                  const SizedBox(width: AppSpacing.sp1),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppFontSizes.isi,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                        letterSpacing: AppFontSizes.trackingBodyMd,
                        color: selected ? AppColors.teksUtama : AppColors.teksSekunder,
                        height: 1.3,
                      ),
                    ),
                  ),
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

class _RadioCircle extends StatelessWidget {
  const _RadioCircle({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20,
      height: 20,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedContainer(
            duration: motion(context, AppMotion.radioTitik),
            curve: AppMotion.easeOutStrong,
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AppColors.biruUtama : AppColors.teksTersier,
                width: 2,
              ),
            ),
          ),
          AnimatedScale(
            scale: selected ? 1 : 0.5,
            duration: motion(context, AppMotion.radioTitik),
            curve: AppMotion.easeOutStrong,
            child: AnimatedOpacity(
              opacity: selected ? 1 : 0,
              duration: motion(context, AppMotion.radioTitik),
              curve: AppMotion.easeOutStrong,
              child: Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(color: AppColors.biruUtama, shape: BoxShape.circle),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaidInfoCard extends StatelessWidget {
  const _PaidInfoCard({required this.hasil});

  final HasilLelang hasil;

  @override
  Widget build(BuildContext context) {
    final metode = hasil.metodePembayaran?.label ?? '-';
    final tanggal = formatTanggalPendek(hasil.tanggalBayar ?? hasil.closedAt);
    final waktu = formatTanggalJam(hasil.paidAt ?? hasil.tanggalBayar ?? hasil.closedAt);
    return AppCard(
      key: const ValueKey('result-pembayaran-lunas'),
      padding: const EdgeInsets.fromLTRB(AppSpacing.insetKartu, AppSpacing.sp3, AppSpacing.insetKartu, AppSpacing.sp3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(child: Text('Pembayaran', style: AppTextStyles.judulKartu)),
              StatusChip(status: LotStatus.lunas),
            ],
          ),
          const SizedBox(height: AppSpacing.sp3),
          _ValueRow(label: 'Metode pembayaran', value: metode),
          if (hasil.metodePembayaran == MetodePembayaran.transfer && (hasil.nomorReferensi ?? '').isNotEmpty) ...[
            const Divider(height: 1, thickness: 1, color: AppColors.pemisah),
            _ValueRow(label: 'Nomor referensi', value: hasil.nomorReferensi!),
          ],
          const Divider(height: 1, thickness: 1, color: AppColors.pemisah),
          _ValueRow(label: 'Tanggal bayar', value: tanggal),
          const Divider(height: 1, thickness: 1, color: AppColors.pemisah),
          _ValueRow(label: 'Waktu dicatat', value: waktu),
          const SizedBox(height: AppSpacing.sp3),
          const Text(
            'Pembayaran tercatat lunas penuh dan tidak dapat diubah.',
            style: TextStyle(
              fontSize: AppFontSizes.keterangan,
              fontWeight: FontWeight.w400,
              color: AppColors.teksSekunder,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
