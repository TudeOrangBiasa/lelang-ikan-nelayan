import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/models.dart';
import '../providers/providers.dart';
import '../theme/tokens.dart';
import '../utils/formatters.dart';
import '../widgets/lelang_countdown.dart';
import '../widgets/ui.dart';

class LotListScreen extends ConsumerStatefulWidget {
  const LotListScreen({super.key, this.pesan});

  /// Pesan keberhasilan singkat sesudah ubah atau hapus lot.
  final String? pesan;

  @override
  ConsumerState<LotListScreen> createState() => _LotListScreenState();
}

class _LotListScreenState extends ConsumerState<LotListScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  LotStatus? _filter;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (_query != _searchController.text) setState(() => _query = _searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lotAsync = ref.watch(lotListProvider);
    final now = DateTime.now();
    return Scaffold(
      backgroundColor: AppColors.latar,
      body: SafeArea(
        bottom: false,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.tepiHalaman,
                    0,
                    AppSpacing.tepiHalaman,
                    AppSpacing.sp1,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Lelang Ikan TPI', style: AppTextStyles.judulBesar),
                      const SizedBox(height: 2),
                      Text(
                        formatTanggalPanjang(now),
                        key: const ValueKey('lot-list-tanggal'),
                        style: const TextStyle(
                          fontSize: AppFontSizes.keterangan,
                          fontWeight: FontWeight.w500,
                          color: AppColors.teksSekunder,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.pesan != null && widget.pesan!.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.tepiHalaman,
                      0,
                      AppSpacing.tepiHalaman,
                      AppSpacing.sp2,
                    ),
                    child: _PesanSukses(text: widget.pesan!.trim()),
                  ),
                Expanded(
                  child: lotAsync.when(
                    loading: () => const LoadingView(label: 'Memuat daftar lot...'),
                    error: (error, _) => SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.tepiHalaman),
                      child: ErrorView(
                        error: error,
                        onRetry: () => ref.invalidate(lotListProvider),
                      ),
                    ),
                    data: (lots) => _LotListContent(
                      lots: lots,
                      query: _query,
                      filter: _filter,
                      searchController: _searchController,
                      onFilterChanged: (value) => setState(() => _filter = value),
                      onKedaluwarsa: () => ref.read(dataRevisionProvider.notifier).bump(),
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              right: AppSpacing.tepiHalaman,
              bottom: _CatatLotFab.jarakBawah,
              child: _CatatLotFab(onTap: () => context.push('/lot-form')),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(active: AppTab.lot),
    );
  }
}

class _LotListContent extends StatelessWidget {
  const _LotListContent({
    required this.lots,
    required this.query,
    required this.filter,
    required this.searchController,
    required this.onFilterChanged,
    required this.onKedaluwarsa,
  });

  final List<LotView> lots;
  final String query;
  final LotStatus? filter;
  final TextEditingController searchController;
  final ValueChanged<LotStatus?> onFilterChanged;
  final VoidCallback onKedaluwarsa;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final q = query.trim().toLowerCase();
    final terfilter = lots.where((v) {
      if (filter != null && v.lot.status != filter) return false;
      if (q.isEmpty) return true;
      return v.jenis.nama.toLowerCase().contains(q) ||
          v.nelayan.nama.toLowerCase().contains(q) ||
          (v.kapal?.nama.toLowerCase().contains(q) ?? false);
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.tepiHalaman,
        0,
        AppSpacing.tepiHalaman,
        _CatatLotFab.tinggiZonaMelayang,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SelectionArea(
            child: _SummaryRingCard(lots: lots, now: now),
          ),
          const SizedBox(height: AppSpacing.sp3),
          if (lots.isNotEmpty) ...[
            _SearchBox(controller: searchController),
            const SizedBox(height: AppSpacing.sp3),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                children: [
                  FilterChipButton(
                    key: const ValueKey('filter-semua'),
                    label: 'Semua',
                    selected: filter == null,
                    onTap: () => onFilterChanged(null),
                  ),
                  for (final status in LotStatus.values) ...[
                    const SizedBox(width: AppSpacing.sp2),
                    FilterChipButton(
                      key: ValueKey('filter-${status.dbValue}'),
                      label: statusVisual(status).label,
                      selected: filter == status,
                      onTap: () => onFilterChanged(status),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sp3),
          ],
          if (terfilter.isEmpty)
            EmptyState(
              key: const ValueKey('lot-list-kosong'),
              icon: lots.isEmpty ? Icons.inbox_outlined : Icons.search_off_rounded,
              title: lots.isEmpty
                  ? 'Belum ada lot'
                  : (q.isNotEmpty ? 'Tidak ada lot yang cocok' : 'Tidak ada lot pada filter ini'),
              message: lots.isEmpty
                  ? 'Lot adalah satu hasil tangkapan nelayan yang siap dilelang di TPI. Catat lot pertama lewat tombol Catat Lot Baru di kanan bawah.'
                  : q.isNotEmpty
                      ? 'Tidak ada lot untuk pencarian "${query.trim()}". Hapus pencarian untuk melihat semua lot.'
                      : 'Tidak ada lot berstatus ${filter!.label}. Tampilkan semua lot untuk melihat lot lain.',
              actionLabel: lots.isEmpty
                  ? null
                  : (q.isNotEmpty ? 'Hapus Pencarian' : 'Tampilkan Semua Lot'),
              onAction: lots.isEmpty
                  ? null
                  : (q.isNotEmpty ? searchController.clear : () => onFilterChanged(null)),
            )
          else
            for (var i = 0; i < terfilter.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.sp3),
              _LotCard(item: terfilter[i], onKedaluwarsa: onKedaluwarsa),
            ],
        ],
      ),
    );
  }
}

class _SummaryRingCard extends StatelessWidget {
  const _SummaryRingCard({required this.lots, required this.now});

  final List<LotView> lots;
  final DateTime now;

  static const _urutanStatus = [
    LotStatus.lelangBerlangsung,
    LotStatus.siapLelang,
    LotStatus.menungguBayar,
    LotStatus.lunas,
    LotStatus.tidakTerjual,
  ];

  @override
  Widget build(BuildContext context) {
    final counts = {for (final status in LotStatus.values) status: 0};
    var total = 0;
    for (final view in lots) {
      if (!DateUtils.isSameDay(view.lot.createdAt, now)) continue;
      total += 1;
      counts[view.lot.status] = counts[view.lot.status]! + 1;
    }
    final statusTampil = [
      LotStatus.lelangBerlangsung,
      LotStatus.siapLelang,
      for (final status in _urutanStatus.skip(2))
        if (counts[status]! > 0) status,
    ];
    final slices = [
      for (final status in _urutanStatus)
        StatusRingSlice(
          status: status,
          count: counts[status]!,
          color: _warnaStatus(status),
        ),
    ];
    final label =
        'Ringkasan lot hari ini: total $total lot, ${statusTampil.map((status) => '${status.label} ${counts[status]}').join(', ')}';

    return AppCard(
      key: const ValueKey('ringkasan-kartu'),
      clip: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp4, vertical: AppSpacing.sp3),
        child: Semantics(
          container: true,
          label: label,
          child: ExcludeSemantics(
            child: Row(
              children: [
                StatusRing(
                  key: const ValueKey('ringkasan-ring'),
                  slices: slices,
                  total: total,
                ),
                const SizedBox(width: AppSpacing.sp4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < statusTampil.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.sp1),
                        _RingLegendRow(
                          key: ValueKey('ringkasan-baris-${statusTampil[i].dbValue}'),
                          label: statusTampil[i].label,
                          count: counts[statusTampil[i]]!,
                          color: _warnaStatus(statusTampil[i]),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class StatusRingSlice {
  const StatusRingSlice({
    required this.status,
    required this.count,
    required this.color,
  });

  final LotStatus status;
  final int count;
  final Color color;
}

class StatusRing extends StatelessWidget {
  const StatusRing({
    super.key,
    required this.slices,
    required this.total,
  });

  final List<StatusRingSlice> slices;
  final int total;

  static const double diameter = 108;
  static const double strokeWidth = 9;
  static const double radius = 48;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: diameter,
      height: diameter,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            key: const ValueKey('ringkasan-ring-paint'),
            size: const Size.square(diameter),
            painter: _StatusRingPainter(slices: slices, total: total),
          ),
          MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$total',
                    key: const ValueKey('ringkasan-total'),
                    style: const TextStyle(
                      fontSize: AppFontSizes.heroKecil,
                      fontWeight: FontWeight.w600,
                      height: 1,
                      letterSpacing: -0.7,
                      color: AppColors.teksUtama,
                      fontFeatures: AppTextStyles.tabular,
                    ),
                  ),
                  const Text(
                    'Lot hari ini',
                    style: TextStyle(
                      fontSize: AppFontSizes.keterangan,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                      color: AppColors.teksSekunder,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusRingPainter extends CustomPainter {
  const _StatusRingPainter({required this.slices, required this.total});

  final List<StatusRingSlice> slices;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = StatusRing.strokeWidth
      ..color = AppColors.permukaanRaised;
    canvas.drawCircle(center, StatusRing.radius, track);
    if (total <= 0) return;

    final aktif = slices.where((slice) => slice.count > 0).length;
    final gapAngle = aktif > 1 ? 3 / StatusRing.radius : 0.0;
    final rect = Rect.fromCircle(center: center, radius: StatusRing.radius);
    var start = -math.pi / 2;
    for (final slice in slices) {
      if (slice.count <= 0) continue;
      final sweep = slice.count / total * 2 * math.pi;
      final drawSweep = math.max(0.0, sweep - gapAngle);
      if (drawSweep > 0) {
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = StatusRing.strokeWidth
          ..strokeCap = StrokeCap.butt
          ..color = slice.color;
        canvas.drawArc(rect, start, drawSweep, false, paint);
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _StatusRingPainter oldDelegate) {
    if (oldDelegate.total != total || oldDelegate.slices.length != slices.length) return true;
    for (var i = 0; i < slices.length; i++) {
      if (oldDelegate.slices[i].count != slices[i].count || oldDelegate.slices[i].color != slices[i].color) {
        return true;
      }
    }
    return false;
  }
}

Color _warnaStatus(LotStatus status) => switch (status) {
      LotStatus.lelangBerlangsung => AppColors.statusBerlangsungTeks,
      LotStatus.siapLelang => AppColors.biruUtama,
      LotStatus.menungguBayar => AppColors.statusMenungguTeks,
      LotStatus.lunas => AppColors.statusLunasTeks,
      LotStatus.tidakTerjual => AppColors.statusTidakTeks,
    };

class _RingLegendRow extends StatelessWidget {
  const _RingLegendRow({
    super.key,
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 20),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.sp2),
          Expanded(
            child: Text(
              label,
              softWrap: true,
              style: const TextStyle(
                fontSize: AppFontSizes.label,
                fontWeight: FontWeight.w500,
                height: 1.2,
                color: AppColors.teksIsi,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sp2),
          Text(
            '$count',
            style: const TextStyle(
              fontSize: AppFontSizes.label,
              fontWeight: FontWeight.w600,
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

class _SearchBox extends StatefulWidget {
  const _SearchBox({required this.controller});

  final TextEditingController controller;

  @override
  State<_SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<_SearchBox> {
  final _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (_focused != _focusNode.hasFocus) setState(() => _focused = _focusNode.hasFocus);
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: AppSpacing.sp1),
          child: Text(
            'Cari lot',
            key: ValueKey('lot-cari-label'),
            style: AppTextStyles.keteranganTebal,
          ),
        ),
        AnimatedContainer(
          duration: motion(context, AppMotion.fokusField),
          curve: AppMotion.easeOutStrong,
          height: AppSizes.sentuhMin,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp4),
          decoration: BoxDecoration(
            color: AppColors.kartu,
            borderRadius: BorderRadius.circular(AppSizes.radiusPil),
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusPil),
            border: Border.all(
              color: _focused ? AppColors.fokus : AppColors.garisField,
              width: _focused ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, size: 18, color: AppColors.teksTersier),
              const SizedBox(width: AppSpacing.sp2),
              Expanded(
                child: Semantics(
                  label: 'Cari lot berdasarkan jenis ikan, nelayan, atau kapal',
                  textField: true,
                  child: TextField(
                    key: const ValueKey('lot-cari'),
                    controller: widget.controller,
                    focusNode: _focusNode,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(
                      fontSize: AppFontSizes.label,
                      fontWeight: FontWeight.w500,
                      letterSpacing: AppFontSizes.trackingLabel,
                      color: AppColors.teksIsi,
                      height: 1.3,
                    ),
                    decoration: const InputDecoration.collapsed(
                      hintText: 'Contoh: Tongkol',
                      hintStyle: TextStyle(
                        fontSize: AppFontSizes.label,
                        fontWeight: FontWeight.w400,
                        letterSpacing: AppFontSizes.trackingLabel,
                        color: AppColors.teksPlaceholder,
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.controller.text.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.sp2),
                  child: PressableScale(
                    semanticLabel: 'Hapus Pencarian',
                    pressedScale: 0.94,
                    onTap: widget.controller.clear,
                    child: const SizedBox(
                      width: AppSizes.sentuhMin,
                      height: AppSizes.sentuhMin,
                      child: Center(
                        child: Icon(Icons.close_rounded, size: 19, color: AppColors.teksSekunder),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}


/// Tombol Catat Lot melayang bebas di atas daftar tanpa permukaan latar penuh.
/// Bayangan satu arah dari sumber cahaya atas memisahkannya dari kartu yang lewat.
class _CatatLotFab extends StatelessWidget {
  const _CatatLotFab({required this.onTap});

  static const double diameter = 56;
  static const double jarakBawah = AppSpacing.sp3;
  static const double tinggiZonaMelayang = diameter + jarakBawah;
  static const BoxShadow bayangan = BoxShadow(
    color: Color(0x1F000000),
    blurRadius: 8,
    offset: Offset(0, 3),
  );

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      semanticLabel: 'Catat Lot Baru',
      pressedScale: 0.96,
      onTap: onTap,
      child: SizedBox(
        key: const ValueKey('lot-catat'),
        width: diameter,
        height: diameter,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.kartu,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.garisField, width: 1),
            boxShadow: const [bayangan],
          ),
          child: const Center(
            child: Icon(Icons.add_rounded, size: 24, color: AppColors.biruTeks),
          ),
        ),
      ),
    );
  }
}

class _PesanSukses extends StatelessWidget {
  const _PesanSukses({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('lot-list-pesan'),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp3, vertical: AppSpacing.sp2),
      decoration: BoxDecoration(
        color: AppColors.hijauMuda,
        borderRadius: BorderRadius.circular(AppSizes.radiusFieldDalam),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(Icons.check_circle_outline_rounded, size: 16, color: AppColors.hijauTeks),
          ),
          const SizedBox(width: AppSpacing.sp2),
          Expanded(
            child: Text(
              text,
              key: const ValueKey('lot-list-pesan-teks'),
              softWrap: true,
              style: const TextStyle(
                fontSize: AppFontSizes.keterangan,
                fontWeight: FontWeight.w600,
                color: AppColors.hijauTeks,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LotCard extends StatelessWidget {
  const _LotCard({required this.item, required this.onKedaluwarsa});

  final LotView item;
  final VoidCallback onKedaluwarsa;

  @override
  Widget build(BuildContext context) {
    final lot = item.lot;
    final status = lot.status;
    final terakhir = item.latestBidAt ?? lot.closedAt ?? lot.createdAt;
    final selesai = status == LotStatus.menungguBayar || status == LotStatus.lunas;
    final kananAtas = selesai
        ? 'Harga menang'
        : status == LotStatus.lelangBerlangsung
            ? 'Tertinggi'
            : null;
    final hargaKanan = selesai || status == LotStatus.lelangBerlangsung ? item.highestBid : null;
    final teksKosong = status == LotStatus.tidakTerjual
        ? 'Ditutup tanpa penawaran'
        : status == LotStatus.siapLelang
            ? 'Belum ada penawaran'
            : null;
    void buka() => context.push('/lot-detail/${lot.id}');

    return AppCard(
      key: ValueKey('lot-card-${lot.id}'),
      onTap: buka,
      semanticLabel: 'Buka detail lot ${item.jenis.nama}, nelayan ${item.nelayan.nama}, status ${statusVisual(status).label}',
      clip: true,
      padding: const EdgeInsets.fromLTRB(AppSpacing.insetKartu, AppSpacing.sp4, AppSpacing.insetKartu, AppSpacing.sp4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: AppSpacing.sp1,
                  runSpacing: 2,
                  children: [
                    SelectableText(
                      item.jenis.nama,
                      onTap: buka,
                      style: const TextStyle(
                        fontSize: AppFontSizes.judulKartu,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                        height: 1.15,
                        color: AppColors.teksUtama,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 1),
                      child: SelectableText(
                        formatBeratKg(lot.beratKg),
                        onTap: buka,
                        style: const TextStyle(
                          fontSize: AppFontSizes.keterangan,
                          fontWeight: FontWeight.w600,
                          color: AppColors.teksSekunder,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sp2),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    StatusHeadline(status: status, onTap: buka),
                    if (status == LotStatus.lelangBerlangsung && lot.berakhirPada != null) ...[
                      const SizedBox(height: 2),
                      LelangCountdown(
                        key: ValueKey('lot-countdown-${lot.id}'),
                        berakhirPada: lot.berakhirPada,
                        variant: LelangCountdownVariant.compact,
                        onExpired: onKedaluwarsa,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sp2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      item.nelayan.nama,
                      onTap: buka,
                      style: const TextStyle(
                        fontSize: AppFontSizes.keterangan,
                        height: 1.25,
                        color: AppColors.teksSekunder,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sp1),
                    SelectableText(
                      item.kapal?.nama ?? 'Tanpa kapal terdaftar',
                      onTap: buka,
                      style: const TextStyle(
                        fontSize: AppFontSizes.keterangan,
                        height: 1.25,
                        color: AppColors.teksSekunder,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sp2),
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SelectableText(
                      formatJam(terakhir),
                      onTap: buka,
                      style: const TextStyle(
                        fontSize: AppFontSizes.keterangan,
                        fontWeight: FontWeight.w500,
                        color: AppColors.teksSekunder,
                        height: 1.15,
                        fontFeatures: AppTextStyles.tabular,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.teksTersier),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sp3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _PriceBlock(
                  label: 'Harga awal',
                  value: formatRupiah(lot.hargaAwalPerKgSnapshot),
                  onTap: buka,
                ),
              ),
              const SizedBox(width: AppSpacing.sp2),
              Expanded(
                child: hargaKanan != null && kananAtas != null
                    ? _PriceBlock(
                        label: kananAtas,
                        value: formatRupiah(hargaKanan),
                        alignEnd: true,
                        onTap: buka,
                      )
                    : Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sp4, bottom: 1),
                        child: SelectableText(
                          teksKosong ?? '',
                          onTap: buka,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: AppFontSizes.keterangan,
                            fontWeight: FontWeight.w400,
                            letterSpacing: -0.15,
                            color: AppColors.teksSekunder,
                            height: 1.2,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PriceBlock extends StatelessWidget {
  const _PriceBlock({required this.label, required this.value, required this.onTap, this.alignEnd = false});

  final String label;
  final String value;
  final VoidCallback onTap;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        SelectableText(
          label,
          onTap: onTap,
          style: const TextStyle(
            fontSize: AppFontSizes.keterangan,
            fontWeight: FontWeight.w500,
            color: AppColors.teksSekunder,
            height: 1.1,
          ),
        ),
        const SizedBox(height: AppSpacing.sp2),
        Wrap(
          alignment: alignEnd ? WrapAlignment.end : WrapAlignment.start,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: AppSpacing.sp1,
          children: [
            SelectableText(
              value,
              onTap: onTap,
              style: const TextStyle(
                fontSize: AppFontSizes.nominalBesar,
                fontWeight: FontWeight.w600,
                height: 1.05,
                letterSpacing: -0.2,
                color: AppColors.teksUtama,
                fontFeatures: AppTextStyles.tabular,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 1),
              child: SelectableText(
                'per kg',
                onTap: onTap,
                style: const TextStyle(
                  fontSize: AppFontSizes.keterangan,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                  color: AppColors.teksSekunder,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
