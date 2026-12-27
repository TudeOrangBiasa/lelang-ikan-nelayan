import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/models.dart';
import '../providers/providers.dart';
import '../services/lelang_rules.dart';
import '../theme/tokens.dart';
import '../utils/formatters.dart';
import '../utils/input_formatters.dart';
import '../widgets/lelang_countdown.dart';
import '../widgets/overlays.dart';
import '../widgets/ui.dart';
import 'route_error_screen.dart';

String formatKodeLot(int? id) => 'Lot #${(id ?? 0).toString().padLeft(2, '0')}';

class LotDetailScreen extends ConsumerWidget {
  const LotDetailScreen({super.key, required this.rawId});

  final String? rawId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = int.tryParse(rawId ?? '');
    if (id == null) {
      return RouteErrorScreen(
        title: 'Detail Lot',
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
                      AppBackButton(onPressed: () => context.go('/lot-list')),
                      const SizedBox(width: AppSpacing.sp3),
                      Expanded(child: Text('Detail Lot', style: AppTextStyles.judulBesar)),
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
        body: SafeArea(child: LoadingView(label: 'Memuat detail lot...')),
      );
    }

    final views = lotAsync.requireValue;
    LotView? view;
    for (final v in views) {
      if (v.lot.id == id) {
        view = v;
        break;
      }
    }
    if (view == null) {
      return RouteErrorScreen(
        title: 'Detail Lot',
        message: 'Lot dengan id $id tidak ditemukan. Kembali ke Daftar Lot lalu pilih lot dari daftar.',
        onBack: () => context.go('/lot-list'),
      );
    }
    final bids = bidAsync.requireValue.where((p) => p.lotId == id).toList();
    HasilLelang? hasil;
    for (final h in hasilAsync.requireValue) {
      if (h.lotId == id) {
        hasil = h;
        break;
      }
    }
    return _LotDetailBody(
      key: ValueKey('detail-$id'),
      view: view,
      penawaran: bids,
      hasil: hasil,
    );
  }
}

class _LotDetailBody extends ConsumerStatefulWidget {
  const _LotDetailBody({
    super.key,
    required this.view,
    required this.penawaran,
    required this.hasil,
  });

  final LotView view;
  final List<Penawaran> penawaran;
  final HasilLelang? hasil;

  @override
  ConsumerState<_LotDetailBody> createState() => _LotDetailBodyState();
}

class _LotDetailBodyState extends ConsumerState<_LotDetailBody> {
  final _namaCtrl = TextEditingController();
  final _hargaCtrl = TextEditingController();

  String? _bidError;
  bool _submitting = false;
  bool _closing = false;
  bool _opening = false;
  bool _menghapus = false;
  String _bannerText = '';
  bool _bannerVisible = false;
  Timer? _bannerTimer;

  int? get _lotId => widget.view.lot.id;

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _namaCtrl.dispose();
    _hargaCtrl.dispose();
    super.dispose();
  }

  void _tampilkanBanner(String text) {
    _bannerTimer?.cancel();
    setState(() {
      _bannerText = text;
      _bannerVisible = true;
    });
    _bannerTimer = Timer(const Duration(milliseconds: 3000), () {
      if (mounted) setState(() => _bannerVisible = false);
    });
  }

  int get _hargaTertinggi {
    final winner = LelangRules.pemenangDari(widget.penawaran);
    return winner?.hargaPerKg ?? 0;
  }

  int get _minimumSah {
    return LelangRules.minimumPenawaran(
      hargaAwalPerKg: widget.view.lot.hargaAwalPerKgSnapshot,
      hargaTertinggi: widget.penawaran.isEmpty ? null : _hargaTertinggi,
    );
  }

  Future<void> _buka() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      await ref.read(repositoryProvider).bukaLelang(_lotId!);
      ref.read(dataRevisionProvider.notifier).bump();
      if (mounted) _tampilkanBanner('Lelang dibuka. Penawaran sudah dapat dicatat.');
    } catch (error) {
      if (mounted) await showErrorDialog(context, error, title: 'Lelang belum dapat dibuka');
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _pakaiMinimum() async {
    final teks = formatAngka(_minimumSah);
    _hargaCtrl.value = TextEditingValue(
      text: teks,
      selection: TextSelection.collapsed(offset: teks.length),
    );
    if (_bidError != null) setState(() => _bidError = null);
  }

  Future<void> _catatPenawaran() async {
    if (_submitting) return;
    final nama = _namaCtrl.text;
    final harga = parseHarga(_hargaCtrl.text);
    final pesan = LelangRules.validasiPenawaran(
      status: widget.view.lot.status,
      namaPembeli: nama,
      hargaPerKg: harga,
      hargaAwalPerKg: widget.view.lot.hargaAwalPerKgSnapshot,
      hargaTertinggi: widget.penawaran.isEmpty ? null : _hargaTertinggi,
      berakhirPada: widget.view.lot.berakhirPada,
      now: DateTime.now(),
    );
    if (pesan != null) {
      setState(() => _bidError = pesan);
      return;
    }
    setState(() {
      _bidError = null;
      _submitting = true;
    });
    try {
      await ref.read(repositoryProvider).tambahPenawaran(
            lotId: _lotId!,
            namaPembeli: nama,
            hargaPerKg: harga,
          );
      ref.read(dataRevisionProvider.notifier).bump();
      if (!mounted) return;
      _namaCtrl.clear();
      _hargaCtrl.clear();
      _tampilkanBanner('Penawaran ${formatRupiah(harga!)} tercatat tertinggi.');
    } catch (error) {
      if (!mounted) return;
      if (error is AppException) {
        setState(() => _bidError = error.message);
      } else {
        await showErrorDialog(context, error, title: 'Penawaran belum tercatat');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _tutupLelang() async {
    if (_closing) return;
    final bids = widget.penawaran;
    final winner = LelangRules.pemenangDari(bids);
    if (winner == null) {
      final ya = await showConfirmDialog(
        context,
        title: 'Tutup Lelang Tanpa Penjualan?',
        message: dialogText(
          'Belum ada penawaran untuk lot ini. Lot akan berakhir Tidak Terjual dan tidak dapat dilelang ulang.',
        ),
        confirmLabel: 'Tutup Tanpa Penjualan',
        destructive: true,
        confirmKey: const ValueKey('dialog-tutup-tanpa-penjualan'),
      );
      if (!ya || !mounted) return;
      await _eksekusiTutup(tanpaPenawaran: true);
      return;
    }

    final hitung = LelangRules.hitungHasil(
      hargaMenangPerKg: winner.hargaPerKg,
      beratKg: widget.view.lot.beratKg,
    );
    final ya = await showConfirmDialog(
      context,
      title: 'Tutup Lelang ${formatKodeLot(widget.view.lot.id)}?',
      message: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          dialogText('Setelah ditutup, penawaran baru tidak dapat dicatat. Periksa ringkasan pemenang berikut.'),
          const SizedBox(height: AppSpacing.sp3),
          DialogSummaryRow(label: 'Pemenang', value: winner.namaPembeli),
          DialogSummaryRow(label: 'Harga menang per kg', value: formatRupiah(winner.hargaPerKg)),
          DialogSummaryRow(label: 'Nilai lelang', value: formatRupiah(hitung.nilaiLelang)),
          DialogSummaryRow(label: 'Retribusi nelayan 2,5 persen', value: formatRupiah(hitung.retribusiNelayan)),
          DialogSummaryRow(label: 'Diterima nelayan', value: formatRupiah(hitung.diterimaNelayan), emphasized: true),
          DialogSummaryRow(label: 'Retribusi pembeli 2,5 persen', value: formatRupiah(hitung.retribusiPembeli)),
          DialogSummaryRow(label: 'Total bayar pembeli', value: formatRupiah(hitung.dibayarPembeli), emphasized: true),
        ],
      ),
      confirmLabel: 'Tutup Lelang',
      destructive: true,
      confirmKey: const ValueKey('dialog-tutup-lelang'),
    );
    if (!ya || !mounted) return;
    await _eksekusiTutup(tanpaPenawaran: false);
  }

  Future<void> _eksekusiTutup({required bool tanpaPenawaran}) async {
    setState(() => _closing = true);
    try {
      final hasil = await ref.read(repositoryProvider).tutupLelang(_lotId!);
      ref.read(dataRevisionProvider.notifier).bump();
      if (!mounted) return;
      if (hasil == null) {
        _tampilkanBanner('Lelang ditutup. Lot berstatus Tidak Terjual.');
      } else {
        context.push('/lot-result/${_lotId!}');
      }
    } catch (error) {
      if (mounted) await showErrorDialog(context, error, title: 'Lelang belum dapat ditutup');
    } finally {
      if (mounted) setState(() => _closing = false);
    }
  }

  void _bukaHasil() {
    context.push('/lot-result/${_lotId!}');
  }

  void _ubahLot() {
    context.push('/lot-form?id=${_lotId!}');
  }

  void _refreshKedaluwarsa() {
    if (!mounted) return;
    ref.read(dataRevisionProvider.notifier).bump();
  }

  Future<void> _hapusLot() async {
    if (_menghapus) return;
    final lot = widget.view.lot;
    final namaLot = '${widget.view.jenis.nama} ${formatBeratKg(lot.beratKg)}';
    final yakin = await showConfirmDialog(
      context,
      title: 'Hapus ${formatKodeLot(lot.id)} (${widget.view.jenis.nama}, ${formatBeratKg(lot.beratKg)})',
      message: dialogText(
        'Lot $namaLot berstatus Siap Lelang dan belum memiliki penawaran. '
        'Menghapus lot akan menghilangkan data lot ini secara permanen.',
      ),
      confirmLabel: 'Hapus Lot',
      cancelLabel: 'Batal',
      destructive: true,
      confirmKey: const ValueKey('dialog-hapus-lot'),
      cancelKey: const ValueKey('dialog-hapus-lot-batal'),
    );
    if (!yakin || !mounted) return;
    setState(() => _menghapus = true);
    try {
      await ref.read(repositoryProvider).hapusLot(_lotId!);
      ref.read(dataRevisionProvider.notifier).bump();
      if (!mounted) return;
      final tujuan = Uri(
        path: '/lot-list',
        queryParameters: {'pesan': 'Lot $namaLot berhasil dihapus.'},
      ).toString();
      context.go(tujuan);
    } catch (error) {
      if (mounted) {
        await showErrorDialog(context, error, title: 'Lot belum dapat dihapus');
      }
    } finally {
      if (mounted) setState(() => _menghapus = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final lot = view.lot;
    final status = lot.status;
    final bids = widget.penawaran;
    final hasil = widget.hasil;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final tertinggi = LelangRules.pemenangDari(bids);
    final highestId = tertinggi?.id;

    // Teks hero tertinggi atau harga akhir, tidak pernah dianimasikan.
    String heroText;
    String heroKeterangan;
    bool heroUang = false;
    if (status == LotStatus.lelangBerlangsung && tertinggi != null) {
      heroText = formatRupiah(tertinggi.hargaPerKg);
      heroKeterangan = 'dari ${tertinggi.namaPembeli} pukul ${formatJam(tertinggi.createdAt)}';
      heroUang = true;
    } else if (status == LotStatus.lelangBerlangsung) {
      heroText = 'Belum ada';
      heroKeterangan = 'Belum ada penawaran masuk.';
    } else if (status == LotStatus.menungguBayar || status == LotStatus.lunas) {
      if (hasil != null) {
        Penawaran? pemenangBid;
        for (final bid in bids) {
          if (bid.id == hasil.penawaranMenangId) {
            pemenangBid = bid;
            break;
          }
        }
        heroText = formatRupiah(hasil.hargaMenangPerKg);
        heroKeterangan = pemenangBid != null
            ? 'Harga menang dari ${hasil.namaPemenang} pukul ${formatJam(pemenangBid.createdAt)}'
            : 'Harga menang dari ${hasil.namaPemenang}, ditutup pukul ${formatJam(hasil.closedAt)}';
        heroUang = true;
      } else {
        heroText = 'Belum ada';
        heroKeterangan = 'Hasil lelang belum tersedia.';
      }
    } else if (status == LotStatus.siapLelang) {
      heroText = 'Belum ada';
      heroKeterangan = 'Lelang belum dibuka.';
    } else {
      heroText = 'Tidak terjual';
      heroKeterangan = 'Ditutup tanpa penawaran.';
    }
    final visual = statusVisual(status);
    final heroFontSize = heroUang ? HeroLadder.detailFontSize(heroText) : AppFontSizes.heroEkstrem;
    final tampilLabelHero = (status == LotStatus.lelangBerlangsung && tertinggi != null) ||
        ((status == LotStatus.menungguBayar || status == LotStatus.lunas) && hasil != null);

    final headerNonaktif = _opening || _menghapus;
    final header = Padding(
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
            key: const ValueKey('detail-kembali'),
            onPressed: () => context.go('/lot-list'),
            semanticLabel: 'Kembali ke Daftar Lot',
          ),
          const SizedBox(width: AppSpacing.sp3),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sp2),
              child: Text(
                view.jenis.nama,
                key: const ValueKey('detail-judul'),
                maxLines: status == LotStatus.siapLelang ? 1 : null,
                overflow: status == LotStatus.siapLelang ? TextOverflow.ellipsis : TextOverflow.visible,
                softWrap: status == LotStatus.siapLelang ? false : true,
                style: AppTextStyles.judulBesar.copyWith(height: 1),
              ),
            ),
          ),
          if (status == LotStatus.siapLelang) ...[
            const SizedBox(width: AppSpacing.sp2),
            _HeaderIconButton(
              key: const ValueKey('detail-ubah-lot'),
              semanticLabel: 'Ubah Lot',
              icon: Icons.edit_outlined,
              enabled: !headerNonaktif,
              onTap: _ubahLot,
            ),
            const SizedBox(width: AppSpacing.sp1),
            _HeaderOverflowButton(
              key: const ValueKey('detail-aksi-lainnya'),
              enabled: !headerNonaktif,
              onSelected: (value) {
                if (value == 'hapus') _hapusLot();
              },
            ),
          ],
        ],
      ),
    );

    final ringkasan = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sp2,
          runSpacing: AppSpacing.sp1,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StatusChip(key: const ValueKey('detail-status'), status: status),
            if (status == LotStatus.siapLelang)
              Semantics(
                label: 'Lot nomor ${lot.id ?? 0}',
                child: ExcludeSemantics(
                  child: Container(
                    key: const ValueKey('detail-kode-lot'),
                    constraints: const BoxConstraints(minHeight: 28),
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp3),
                    decoration: BoxDecoration(
                      color: AppColors.permukaanRaised,
                      borderRadius: BorderRadius.circular(AppSizes.radiusPil),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          formatKodeLot(lot.id),
                          style: const TextStyle(
                            fontSize: AppFontSizes.keterangan,
                            fontWeight: FontWeight.w600,
                            color: AppColors.teksIsi,
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (status == LotStatus.lelangBerlangsung && lot.berakhirPada != null)
              LelangCountdown(
                key: const ValueKey('detail-countdown'),
                berakhirPada: lot.berakhirPada,
                onExpired: _refreshKedaluwarsa,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sp2),
        AppCard(
          padding: const EdgeInsets.fromLTRB(AppSpacing.insetKartu, AppSpacing.sp3, AppSpacing.insetKartu, AppSpacing.sp3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  const metaStyle = TextStyle(
                    fontSize: AppFontSizes.keterangan,
                    fontWeight: FontWeight.w600,
                    color: AppColors.teksIsi,
                    height: 1.25,
                  );
                  const beratStyle = TextStyle(
                    fontSize: AppFontSizes.heroKecil,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.7,
                    height: 1,
                    color: AppColors.teksUtama,
                    fontFeatures: AppTextStyles.tabular,
                  );
                  const kgStyle = TextStyle(
                    fontSize: AppFontSizes.label,
                    fontWeight: FontWeight.w600,
                    color: AppColors.teksSekunder,
                    height: 1.2,
                  );
                  const hargaLabelStyle = TextStyle(
                    fontSize: AppFontSizes.keterangan,
                    fontWeight: FontWeight.w500,
                    color: AppColors.teksSekunder,
                    height: 1.2,
                  );
                  const hargaValueStyle = TextStyle(
                    fontSize: AppFontSizes.label,
                    fontWeight: FontWeight.w600,
                    color: AppColors.teksIsi,
                    height: 1.25,
                    fontFeatures: AppTextStyles.tabular,
                  );
                  final hargaText = '${formatRupiah(lot.hargaAwalPerKgSnapshot)} per kg';
                  var lebarKanan = lebarTeksTerukur(context, 'Harga awal', hargaLabelStyle);
                  final lebarBerat = lebarTeksTerukur(context, formatBerat(lot.beratKg), beratStyle) +
                      AppSpacing.sp1 +
                      lebarTeksTerukur(context, 'kg', kgStyle);
                  if (lebarBerat > lebarKanan) lebarKanan = lebarBerat;
                  final lebarHarga = lebarTeksTerukur(context, hargaText, hargaValueStyle);
                  if (lebarHarga > lebarKanan) lebarKanan = lebarHarga;
                  var lebarKiriMin = 0.0;
                  for (final nama in [view.nelayan.nama, view.kapal?.nama ?? 'Tanpa kapal terdaftar']) {
                    for (final kata in nama.trim().split(RegExp(r'\s+'))) {
                      if (kata.isEmpty) continue;
                      final lebarKata = lebarTeksTerukur(context, kata, metaStyle);
                      if (lebarKata > lebarKiriMin) lebarKiriMin = lebarKata;
                    }
                  }
                  final muatSejajar =
                      !constraints.hasBoundedWidth || lebarKiriMin + AppSpacing.sp2 + lebarKanan <= constraints.maxWidth;
                  final metaKiri = Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sp1),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _MetaLine(icon: Icons.person_outline_rounded, text: view.nelayan.nama, strong: true),
                        const SizedBox(height: AppSpacing.sp1),
                        _MetaLine(
                          icon: Icons.directions_boat_outlined,
                          text: view.kapal?.nama ?? 'Tanpa kapal terdaftar',
                          strong: true,
                        ),
                      ],
                    ),
                  );
                  final kolomKanan = Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(formatBerat(lot.beratKg), style: beratStyle),
                          const SizedBox(width: AppSpacing.sp1),
                          const Text('kg', style: kgStyle),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sp1),
                      const Text('Harga awal', style: hargaLabelStyle),
                      Text(hargaText, style: hargaValueStyle),
                    ],
                  );
                  if (muatSejajar) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [Expanded(child: metaKiri), const SizedBox(width: AppSpacing.sp2), kolomKanan],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      metaKiri,
                      const SizedBox(height: AppSpacing.sp2),
                      Align(alignment: Alignment.centerRight, child: kolomKanan),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.sp2),
              _MetaLine(
                icon: Icons.calendar_month_outlined,
                text: 'Tanggal tangkap ${formatTanggalPendek(lot.tanggalTangkap)}',
                strong: false,
              ),
              if (status == LotStatus.siapLelang) ...[
                const SizedBox(height: AppSpacing.sp3),
                const Divider(height: 1, thickness: 1, color: AppColors.pemisah),
                const SizedBox(height: AppSpacing.sp3),
                LayoutBuilder(
                  builder: (context, constraints) {
                    const labelStyle = TextStyle(
                      fontSize: AppFontSizes.label,
                      fontWeight: FontWeight.w500,
                      color: AppColors.teksSekunder,
                      height: 1.3,
                    );
                    final valueStyle = AppTextStyles.nominal.copyWith(color: AppColors.biruTeks);
                    final estimasi = LelangRules.nilaiDariBeratDanHargaPerKg(
                      beratKg: lot.beratKg,
                      hargaPerKg: lot.hargaAwalPerKgSnapshot,
                    );
                    final valueText = formatRupiah(estimasi);
                    final muatSejajar = !constraints.hasBoundedWidth ||
                        lebarTeksTerukur(context, 'Estimasi harga awal', labelStyle) +
                                AppSpacing.sp2 +
                                lebarTeksTerukur(context, valueText, valueStyle) <=
                            constraints.maxWidth;
                    if (muatSejajar) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          const Expanded(child: Text('Estimasi harga awal', style: labelStyle)),
                          const SizedBox(width: AppSpacing.sp2),
                          Text(valueText, key: const ValueKey('detail-estimasi-nilai'), style: valueStyle),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Estimasi harga awal', style: labelStyle),
                        const SizedBox(height: AppSpacing.sp1),
                        Text(
                          valueText,
                          key: const ValueKey('detail-estimasi-nilai'),
                          textAlign: TextAlign.right,
                          style: valueStyle,
                        ),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );

    final kartuSiap = AppCard(
      key: const ValueKey('detail-kartu-siap'),
      color: AppColors.statusSiapBg,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.insetKartu, vertical: AppSpacing.sp4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lelang belum dibuka',
            style: AppTextStyles.judulKartu.copyWith(color: AppColors.statusSiapTeks),
          ),
          const SizedBox(height: AppSpacing.sp1),
          const Text(
            'Periksa berat dan harga awal.',
            style: TextStyle(
              fontSize: AppFontSizes.keterangan,
              fontWeight: FontWeight.w500,
              color: AppColors.teksIsi,
              height: 1.3,
            ),
          ),
          const Text(
            'Riwayat muncul setelah dibuka.',
            style: TextStyle(
              fontSize: AppFontSizes.keterangan,
              fontWeight: FontWeight.w500,
              color: AppColors.teksIsi,
              height: 1.3,
            ),
          ),
        ],
      ),
    );

    final heroCard = AppCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.insetKartu, vertical: AppSpacing.sp4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tampilLabelHero) ...[
            Row(
              children: [
                Icon(visual.icon, size: 15, color: visual.accent),
                const SizedBox(width: AppSpacing.sp1),
                Text(
                  'TERTINGGI',
                  style: TextStyle(
                    fontSize: AppFontSizes.label,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                    color: visual.accent,
                    height: 1.15,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sp1),
          ],
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: AppSpacing.sp1,
            runSpacing: 2,
            children: [
              Text(
                heroText,
                key: ValueKey('detail-hero-${heroText.length}'),
                style: TextStyle(
                  fontSize: heroFontSize,
                  fontWeight: FontWeight.w600,
                  height: 1,
                  letterSpacing: -heroFontSize * AppFontSizes.trackingHeroEm,
                  color: heroUang ? AppColors.teksUtama : AppColors.teksSekunder,
                  fontFeatures: AppTextStyles.tabular,
                ),
              ),
              if (heroUang)
                const Padding(
                  padding: EdgeInsets.only(bottom: 2),
                  child: Text(
                    'per kg',
                    style: TextStyle(
                      fontSize: AppFontSizes.label,
                      fontWeight: FontWeight.w600,
                      color: AppColors.teksSekunder,
                      height: 1.2,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sp2),
          Text(
            heroKeterangan,
            key: const ValueKey('detail-hero-keterangan'),
            softWrap: true,
            style: const TextStyle(
              fontSize: AppFontSizes.keterangan,
              fontWeight: FontWeight.w500,
              color: AppColors.teksSekunder,
              height: 1.3,
            ),
          ),
        ],
      ),
    );

    final topZone = SelectionArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tepiHalaman),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!keyboardOpen) ...[ringkasan, const SizedBox(height: AppSpacing.sp3)],
            if (status == LotStatus.siapLelang) kartuSiap else heroCard,
          ],
        ),
      ),
    );

    final middleZone = Expanded(
      child: SingleChildScrollView(
        key: const ValueKey('detail-riwayat-scroll'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.tepiHalaman,
          AppSpacing.sp1,
          AppSpacing.tepiHalaman,
          AppSpacing.sp1,
        ),
        child: status == LotStatus.siapLelang
            ? const SizedBox.shrink()
            : SelectionArea(
                child: _HistoryCard(
                  penawaran: bids,
                  highestId: highestId,
                ),
              ),
      ),
    );

    final bottomZone = Container(
      decoration: const BoxDecoration(
        color: AppColors.kartu,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusKartu)),
        border: Border.fromBorderSide(BorderSide(color: AppColors.pemisah, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.tepiHalaman,
            AppSpacing.sp2,
            AppSpacing.tepiHalaman,
            AppSpacing.sp2,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SuccessBannerSlot(
                text: _bannerText,
                visible: _bannerVisible,
              ),
              const SizedBox(height: AppSpacing.sp1),
              if (status == LotStatus.lelangBerlangsung)
                _buildFormPenawaran(context, keyboardOpen: keyboardOpen)
              else if (status == LotStatus.siapLelang)
                _buildAksiSiap(context)
              else if (status == LotStatus.menungguBayar)
                _buildAksiMenungguBayar(context)
              else if (status == LotStatus.lunas)
                _buildAksiLunas(context)
              else
                _buildAksiTidakTerjual(context),
            ],
          ),
        ),
      ),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/lot-list');
      },
      child: Scaffold(
        backgroundColor: AppColors.latar,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!keyboardOpen) header else const SizedBox(height: AppSpacing.sp1),
              topZone,
              middleZone,
              bottomZone,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormPenawaran(BuildContext context, {required bool keyboardOpen}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!keyboardOpen) ...[
          const Text(
            'Masukkan Penawaran',
            style: TextStyle(
              fontSize: AppFontSizes.isi,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
              color: AppColors.teksUtama,
              height: 1.25,
            ),
          ),
          const SizedBox(height: AppSpacing.sp1),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppFormField(
                key: const ValueKey('bid-nama'),
                label: 'Nama penawar',
                controller: _namaCtrl,
                hintText: 'Contoh: Pak Ridwan',
                minLines: 1,
                maxLines: null,
                minHeight: AppSizes.sentuhMin,
                maxHeight: AppSizes.tinggiNamaMaks,
                contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp4, vertical: 11),
                textInputAction: TextInputAction.next,
                inputFormatters: const [BatasKarakterFormatter(60)],
                onChanged: (_) {
                  if (_bidError != null) setState(() => _bidError = null);
                },
                semanticLabel: 'Nama penawar',
                labelSpacing: AppSpacing.sp2,
              ),
            ),
            const SizedBox(width: AppSpacing.sp3),
            SizedBox(
              width: 144,
              child: AppFormField(
                key: const ValueKey('bid-harga'),
                label: 'Harga per kg (Rp)',
                controller: _hargaCtrl,
                hintText: '25.000',
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: const [RibuanInputFormatter(maksDigit: 12)],
                minHeight: AppSizes.sentuhMin,
                contentPadding: const EdgeInsets.fromLTRB(AppSpacing.sp3, 11, AppSpacing.sp1, 11),
                suffix: const Padding(
                  padding: EdgeInsets.only(right: AppSpacing.sp2),
                  child: Text(
                    'per kg',
                    style: TextStyle(
                      fontSize: AppFontSizes.keterangan,
                      fontWeight: FontWeight.w500,
                      color: AppColors.teksSekunder,
                    ),
                  ),
                ),
                onChanged: (_) {
                  if (_bidError != null) setState(() => _bidError = null);
                },
                onSubmitted: (_) => _catatPenawaran(),
                semanticLabel: 'Harga penawaran per kg',
                labelSpacing: AppSpacing.sp2,
              ),
            ),
          ],
        ),
        if (_bidError != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sp1, bottom: AppSpacing.sp2),
            child: Text(
              _bidError!,
              key: const ValueKey('bid-error'),
              softWrap: true,
              style: const TextStyle(
                fontSize: AppFontSizes.keterangan,
                fontWeight: FontWeight.w600,
                color: AppColors.merahTeks,
                height: 1.3,
              ),
            ),
          )
        else
          const SizedBox(height: AppSpacing.sp3),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Minimal sah',
                    style: TextStyle(
                      fontSize: AppFontSizes.keterangan,
                      fontWeight: FontWeight.w400,
                      color: AppColors.teksSekunder,
                      height: 1.2,
                    ),
                  ),
                  Text(
                    '${formatRupiah(_minimumSah)} per kg',
                    key: const ValueKey('bid-minimal'),
                    style: const TextStyle(
                      fontSize: AppFontSizes.label,
                      fontWeight: FontWeight.w600,
                      color: AppColors.teksUtama,
                      height: 1.25,
                      fontFeatures: AppTextStyles.tabular,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sp2),
            Semantics(
              button: true,
              label: 'Pakai harga minimum ${formatRupiah(_minimumSah)}',
              child: AppFocusRing(
                enabled: true,
                onActivate: _pakaiMinimum,
                child: Material(
                  color: AppColors.biruMuda,
                  borderRadius: BorderRadius.circular(AppSizes.radiusPil),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: const ValueKey('bid-pakai-minimum'),
                    canRequestFocus: false,
                    onTap: _pakaiMinimum,
                    splashColor: AppColors.biruUtama.withValues(alpha: 0.12),
                    highlightColor: AppColors.biruUtama.withValues(alpha: 0.06),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSizes.tinggiChip,
                        minWidth: AppSizes.sentuhMin,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ExcludeSemantics(
                              child: Text(
                                'Pakai ${formatRupiah(_minimumSah)}',
                                style: const TextStyle(
                                  fontSize: AppFontSizes.label,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.biruDiWash,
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
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sp2),
        Row(
          children: [
            Expanded(
              flex: 5,
              child: DangerOutlineButton(
                key: const ValueKey('tutup-lelang'),
                label: 'Tutup Lelang',
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp2),
                fontSize: AppFontSizes.label,
                onPressed: _submitting || _closing ? null : _tutupLelang,
              ),
            ),
            const SizedBox(width: AppSpacing.sp3),
            Expanded(
              flex: 7,
              child: PrimaryButton(
                key: const ValueKey('bid-submit'),
                label: 'Catat Penawaran',
                busy: _submitting,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp4),
                onPressed: _submitting || _closing ? null : _catatPenawaran,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAksiSiap(BuildContext context) {
    // Fase Siap hanya punya satu aksi bawah: membuka lelang. Ubah dan hapus
    // tinggal di header sebagai aksi data lot.
    return PrimaryButton(
      key: const ValueKey('detail-buka-lelang'),
      label: 'Buka Lelang',
      busy: _opening,
      onPressed: (_opening || _menghapus) ? null : _buka,
    );
  }

  Widget _buildAksiMenungguBayar(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Lelang sudah ditutup. Lanjutkan ke hasil untuk mencatat pembayaran lunas.',
          style: TextStyle(
            fontSize: AppFontSizes.keterangan,
            fontWeight: FontWeight.w400,
            color: AppColors.teksSekunder,
            height: 1.35,
          ),
        ),
        const SizedBox(height: AppSpacing.sp3),
        PrimaryButton(
          key: const ValueKey('detail-lihat-hasil'),
          label: 'Lihat Hasil dan Bayar',
          onPressed: _bukaHasil,
        ),
      ],
    );
  }

  Widget _buildAksiLunas(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Lot sudah lunas. Pembayaran tercatat penuh dan tidak dapat diubah.',
          style: TextStyle(
            fontSize: AppFontSizes.keterangan,
            fontWeight: FontWeight.w400,
            color: AppColors.teksSekunder,
            height: 1.35,
          ),
        ),
        const SizedBox(height: AppSpacing.sp3),
        OutlineBlueButton(
          key: const ValueKey('detail-lihat-hasil'),
          label: 'Lihat Hasil',
          icon: Icons.receipt_long_outlined,
          onPressed: _bukaHasil,
        ),
      ],
    );
  }

  Widget _buildAksiTidakTerjual(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.sp2),
      child: Text(
        'Lot ditutup tanpa penawaran. Catat lot baru bila hasil tangkapan yang sama ingin dilelang ulang.',
        style: TextStyle(
          fontSize: AppFontSizes.keterangan,
          fontWeight: FontWeight.w400,
          color: AppColors.teksSekunder,
          height: 1.4,
        ),
      ),
    );
  }
}

/// Tombol ikon lingkaran header dengan resep yang sama seperti tombol
/// kembali: permukaan putih, batas hairline, target 48dp, umpan balik tekan
/// dan cincin fokus dari PressableScale.
class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    super.key,
    required this.semanticLabel,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final String semanticLabel;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      semanticLabel: semanticLabel,
      pressedScale: 0.96,
      enabled: enabled,
      onTap: enabled ? onTap : null,
      child: SizedBox(
        width: AppSizes.sentuhMin,
        height: AppSizes.sentuhMin,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.kartu,
            shape: BoxShape.circle,
            border: Border.fromBorderSide(
              BorderSide(color: enabled ? AppColors.teksTersier : AppColors.pemisah, width: 1),
            ),
          ),
          child: Center(
            child: Icon(icon, size: 20, color: enabled ? AppColors.teksUtama : AppColors.teksSekunder),
          ),
        ),
      ),
    );
  }
}

/// Tombol overflow vertikal header. Pemicunya memakai PressableScale yang
/// sama seperti tombol edit, lalu membuka menu popup platform lewat
/// showMenu. Fokus dikembalikan ke pemicu sesudah menu ditutup.
class _HeaderOverflowButton extends StatefulWidget {
  const _HeaderOverflowButton({
    super.key,
    required this.enabled,
    required this.onSelected,
  });

  final bool enabled;
  final ValueChanged<String> onSelected;

  @override
  State<_HeaderOverflowButton> createState() => _HeaderOverflowButtonState();
}

class _HeaderOverflowButtonState extends State<_HeaderOverflowButton> {
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _openMenu() async {
    if (!widget.enabled) return;
    final box = context.findRenderObject() as RenderBox;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    // showMenu menaruh tepi atas menu di tepi atas rect jangkar, jadi rect
    // digeser ke bawah tombol pemicu ditambah celah 6dp.
    const celahMenu = 6.0;
    final jangkar = Rect.fromPoints(
      box.localToGlobal(Offset.zero),
      box.localToGlobal(box.size.bottomRight(Offset.zero)),
    ).shift(Offset(0, box.size.height + celahMenu));
    final position = RelativeRect.fromRect(jangkar, Offset.zero & overlay.size);
    final selected = await showMenu<String>(
      context: context,
      position: position,
      color: AppColors.kartu,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusField),
        side: const BorderSide(color: AppColors.pemisah, width: 1),
      ),
      items: [
        PopupMenuItem<String>(
          value: 'hapus',
          key: const ValueKey('detail-hapus-lot'),
          child: Row(
            children: [
              const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.statusTidakTeks),
              const SizedBox(width: AppSpacing.sp2),
              Text(
                'Hapus Lot',
                style: TextStyle(
                  fontSize: AppFontSizes.label,
                  fontWeight: FontWeight.w600,
                  color: AppColors.statusTidakTeks,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    if (!mounted) return;
    _focusNode.requestFocus();
    if (selected != null) widget.onSelected(selected);
  }

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      semanticLabel: 'Aksi lot lainnya',
      pressedScale: 0.96,
      enabled: widget.enabled,
      focusNode: _focusNode,
      onTap: widget.enabled ? _openMenu : null,
      child: SizedBox(
        width: AppSizes.sentuhMin,
        height: AppSizes.sentuhMin,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.kartu,
            shape: BoxShape.circle,
            border: Border.fromBorderSide(
              BorderSide(color: widget.enabled ? AppColors.teksTersier : AppColors.pemisah, width: 1),
            ),
          ),
          child: Center(
            child: Icon(
              Icons.more_vert_rounded,
              size: 20,
              color: widget.enabled ? AppColors.teksUtama : AppColors.teksSekunder,
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.icon, required this.text, required this.strong});

  final IconData icon;
  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 14, color: strong ? AppColors.teksSekunder : AppColors.teksSekunder),
        ),
        const SizedBox(width: AppSpacing.sp1),
        Expanded(
          child: Text(
            text,
            softWrap: true,
            style: TextStyle(
              fontSize: AppFontSizes.keterangan,
              fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
              color: strong ? AppColors.teksIsi : AppColors.teksSekunder,
              height: strong ? 1.25 : 1.3,
            ),
          ),
        ),
      ],
    );
  }
}

class _SuccessBannerSlot extends StatelessWidget {
  const _SuccessBannerSlot({required this.text, required this.visible});

  final String text;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: motion(context, visible ? AppMotion.bannerMasuk : AppMotion.bannerKeluar),
      curve: AppMotion.easeOutStrong,
      alignment: Alignment.topCenter,
      child: SizedBox(
        height: visible ? AppSizes.slotBanner : 0,
        child: ClipRect(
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
              key: const ValueKey('detail-banner'),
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
                      key: const ValueKey('detail-banner-teks'),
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
        ),
      ),
    );
  }
}

class _HistoryCard extends StatefulWidget {
  const _HistoryCard({required this.penawaran, required this.highestId});

  final List<Penawaran> penawaran;
  final int? highestId;

  @override
  State<_HistoryCard> createState() => _HistoryCardState();
}

class _HistoryCardState extends State<_HistoryCard> {
  late Set<int> _terlihat;
  Set<int> _baru = {};
  Timer? _bersihTimer;

  @override
  void initState() {
    super.initState();
    _terlihat = widget.penawaran.map((p) => p.id!).toSet();
  }

  @override
  void didUpdateWidget(covariant _HistoryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final sekarang = widget.penawaran.map((p) => p.id!).toSet();
    final fresh = sekarang.difference(_terlihat);
    _terlihat.addAll(sekarang);
    if (fresh.isNotEmpty) {
      _baru = fresh;
      _bersihTimer?.cancel();
      _bersihTimer = Timer(const Duration(milliseconds: 260), () {
        if (mounted) setState(() => _baru = {});
      });
    }
  }

  @override
  void dispose() {
    _bersihTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bids = widget.penawaran;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(AppSpacing.insetKartu, AppSpacing.sp4, AppSpacing.insetKartu, AppSpacing.sp4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sp2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(child: Text('Riwayat penawaran', style: AppTextStyles.judulKartu)),
                const SizedBox(width: AppSpacing.sp2),
                Text(
                  '${bids.length} penawaran',
                  key: const ValueKey('detail-jumlah-penawaran'),
                  style: const TextStyle(
                    fontSize: AppFontSizes.keterangan,
                    fontWeight: FontWeight.w500,
                    color: AppColors.teksSekunder,
                    height: 1.2,
                    fontFeatures: AppTextStyles.tabular,
                  ),
                ),
              ],
            ),
          ),
          if (bids.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.sp2, bottom: AppSpacing.sp3),
              child: Text(
                'Daftar ini terisi dari penawaran yang dicatat selama lelang berlangsung.',
                key: ValueKey('detail-riwayat-kosong'),
                style: TextStyle(
                  fontSize: AppFontSizes.keterangan,
                  color: AppColors.teksSekunder,
                  height: 1.35,
                ),
              ),
            )
          else
            for (var i = 0; i < bids.length; i++)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.pemisah),
                  _AnimatedBidRow(
                    key: ValueKey('bid-row-${bids[i].id}'),
                    bid: bids[i],
                    isHighest: bids[i].id == widget.highestId,
                    animate: _baru.contains(bids[i].id),
                  ),
                ],
              ),
        ],
      ),
    );
  }
}

class _AnimatedBidRow extends StatelessWidget {
  const _AnimatedBidRow({
    super.key,
    required this.bid,
    required this.isHighest,
    required this.animate,
  });

  final Penawaran bid;
  final bool isHighest;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final row = _BidRowContent(bid: bid, isHighest: isHighest);
    if (!animate) return row;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: motion(context, AppMotion.barisBaru),
      curve: AppMotion.easeOutStrong,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, 6 * (1 - t)), child: child),
        );
      },
      child: row,
    );
  }
}

class _BidRowContent extends StatelessWidget {
  const _BidRowContent({required this.bid, required this.isHighest});

  final Penawaran bid;
  final bool isHighest;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sp3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        bid.namaPembeli,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: AppFontSizes.isi,
                          fontWeight: FontWeight.w600,
                          letterSpacing: AppFontSizes.trackingBodyMd,
                          color: AppColors.teksUtama,
                          height: 1.35,
                        ),
                      ),
                    ),
                    if (isHighest) ...[
                      const SizedBox(width: AppSpacing.sp1),
                      AnimatedContainer(
                        duration: motion(context, AppMotion.radioTitik),
                        curve: AppMotion.easeOutStrong,
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp2, vertical: AppSpacing.sp1),
                        decoration: BoxDecoration(
                          color: AppColors.oranyeMuda,
                          borderRadius: BorderRadius.circular(AppSizes.radiusPil),
                        ),
                        child: const Text(
                          'Tertinggi',
                          style: TextStyle(
                            fontSize: AppFontSizes.keterangan,
                            fontWeight: FontWeight.w600,
                            color: AppColors.oranyeTeks,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.sp1),
                Text(
                  'Pukul ${formatJam(bid.createdAt)}',
                  style: const TextStyle(
                    fontSize: AppFontSizes.keterangan,
                    color: AppColors.teksSekunder,
                    height: 1.2,
                    fontFeatures: AppTextStyles.tabular,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sp2),
          Text(
            formatRupiah(bid.hargaPerKg),
            style: const TextStyle(
              fontSize: AppFontSizes.nominal,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
              height: 1.2,
              color: AppColors.teksUtama,
              fontFeatures: AppTextStyles.tabular,
            ),
          ),
        ],
      ),
    );
  }
}
