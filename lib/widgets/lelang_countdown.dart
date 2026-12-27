import 'dart:async';

import 'package:flutter/material.dart';

import '../services/lelang_rules.dart';
import '../theme/tokens.dart';
import '../utils/formatters.dart';

enum LelangCountdownVariant { detail, compact }

/// Hitung mundur lelang untuk tampilan saja. Timer berhenti saat widget dibuang
/// dan tidak pernah menulis database. Saat mencapai batas, [onExpired] dipanggil
/// satu kali agar pemanggil menyegarkan provider dan repository menutup lelang.
class LelangCountdown extends StatefulWidget {
  const LelangCountdown({
    super.key,
    required this.berakhirPada,
    this.variant = LelangCountdownVariant.detail,
    this.onExpired,
    this.clock,
  });

  final DateTime? berakhirPada;
  final LelangCountdownVariant variant;
  final VoidCallback? onExpired;
  final DateTime Function()? clock;

  @override
  State<LelangCountdown> createState() => _LelangCountdownState();
}

class _LelangCountdownState extends State<LelangCountdown> {
  Timer? _timer;
  Duration _sisa = Duration.zero;
  bool _notified = false;

  DateTime _now() => widget.clock?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  @override
  void didUpdateWidget(covariant LelangCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.berakhirPada != widget.berakhirPada) {
      _mulai();
    }
  }

  void _mulai() {
    _timer?.cancel();
    _timer = null;
    _notified = false;
    final batas = widget.berakhirPada;
    if (batas == null) {
      _sisa = Duration.zero;
      return;
    }
    final now = _now();
    _sisa = LelangRules.sisaWaktu(berakhirPada: batas, now: now);
    if (LelangRules.sudahBerakhir(berakhirPada: batas, now: now)) {
      _sisa = Duration.zero;
      _notifyExpired();
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final batas = widget.berakhirPada;
    if (batas == null) return;
    final now = _now();
    final selesai = LelangRules.sudahBerakhir(berakhirPada: batas, now: now);
    final sisa = LelangRules.sisaWaktu(berakhirPada: batas, now: now);
    if (mounted) setState(() => _sisa = sisa);
    if (selesai) {
      _timer?.cancel();
      _timer = null;
      _notifyExpired();
    }
  }

  void _notifyExpired() {
    if (_notified) return;
    _notified = true;
    final callback = widget.onExpired;
    if (callback == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) callback();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  int get _menit => _sisa.inMinutes;

  /// Label semantik sengaja hanya berubah pada ambang bermakna: pergantian
  /// menit, masuk 60 detik terakhir, dan berakhir. Teks visual tetap berdetak.
  String _semantik({required bool selesai, required bool peringatan}) {
    if (selesai) return 'Lelang berakhir';
    if (peringatan) return 'Hampir berakhir. Sisa waktu lelang satu menit atau kurang';
    return 'Sisa waktu lelang $_menit menit';
  }

  IconData _ikon({required bool selesai, required bool peringatan}) {
    if (selesai) return Icons.timer_off_outlined;
    return peringatan ? Icons.warning_amber_rounded : Icons.timer_outlined;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.berakhirPada == null) return const SizedBox.shrink();
    final selesai = _sisa <= Duration.zero;
    final peringatan = !selesai && _sisa <= LelangRules.ambangPeringatan;
    if (widget.variant == LelangCountdownVariant.compact) {
      return _buildCompact(selesai: selesai, peringatan: peringatan);
    }
    return _buildDetail(selesai: selesai, peringatan: peringatan);
  }

  Widget _buildDetail({required bool selesai, required bool peringatan}) {
    final bg = selesai
        ? AppColors.permukaanRaised
        : peringatan
            ? AppColors.statusTidakBg
            : AppColors.statusBerlangsungBg;
    final fg = selesai
        ? AppColors.teksDiAtasRaised
        : peringatan
            ? AppColors.statusTidakTeks
            : AppColors.statusBerlangsungTeks;
    final label = selesai ? 'Lelang berakhir' : (peringatan ? 'Hampir berakhir' : 'Sisa waktu');
    final teksWaktu = selesai ? null : formatSisaWaktu(_sisa);
    final labelStyle = TextStyle(
      fontSize: AppFontSizes.keterangan,
      fontWeight: FontWeight.w600,
      color: fg,
      height: 1.2,
    );
    final timeStyle = TextStyle(
      fontSize: AppFontSizes.label,
      fontWeight: FontWeight.w600,
      color: fg,
      height: 1.2,
      fontFeatures: AppTextStyles.tabular,
    );
    final icon = Icon(_ikon(selesai: selesai, peringatan: peringatan), size: 15, color: fg);

    Widget teksWaktuWidget() => Text(
          teksWaktu!,
          key: const ValueKey('countdown-teks'),
          maxLines: 1,
          softWrap: false,
          style: timeStyle,
        );

    return Semantics(
      container: true,
      label: _semantik(selesai: selesai, peringatan: peringatan),
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scaler = MediaQuery.textScalerOf(context);
            double lebarTeks(String text, TextStyle style) {
              final painter = TextPainter(
                text: TextSpan(text: text, style: style),
                textDirection: Directionality.of(context),
                textScaler: scaler,
                maxLines: 1,
              )..layout();
              return painter.width;
            }

            final lebarSejajar = 15 +
                AppSpacing.sp1 +
                lebarTeks(label, labelStyle) +
                (teksWaktu == null ? 0 : AppSpacing.sp2 + lebarTeks(teksWaktu, timeStyle));
            final muatSejajar =
                !constraints.hasBoundedWidth || lebarSejajar + AppSpacing.sp3 * 2 <= constraints.maxWidth;

            final Widget isi;
            if (muatSejajar) {
              isi = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icon,
                  const SizedBox(width: AppSpacing.sp1),
                  Text(label, style: labelStyle),
                  if (teksWaktu != null) ...[
                    const SizedBox(width: AppSpacing.sp2),
                    teksWaktuWidget(),
                  ],
                ],
              );
            } else {
              // Pada skala teks besar label dan angka turun menjadi dua baris
              // di dalam pil; angka waktu tetap satu baris penuh tanpa ellipsis.
              isi = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      icon,
                      const SizedBox(width: AppSpacing.sp1),
                      Flexible(child: Text(label, softWrap: true, style: labelStyle)),
                    ],
                  ),
                  if (teksWaktu != null) ...[
                    const SizedBox(height: AppSpacing.sp1),
                    Padding(
                      padding: const EdgeInsets.only(left: 15 + AppSpacing.sp1),
                      child: teksWaktuWidget(),
                    ),
                  ],
                ],
              );
            }

            return DecoratedBox(
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(AppSizes.radiusPil),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp3, vertical: AppSpacing.sp1),
                child: isi,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCompact({required bool selesai, required bool peringatan}) {
    final fg = selesai
        ? AppColors.teksDiAtasRaised
        : peringatan
            ? AppColors.statusTidakTeks
            : AppColors.statusBerlangsungTeks;
    final teks = selesai ? 'Lelang berakhir' : 'Sisa ${formatSisaWaktu(_sisa)}';
    return Semantics(
      container: true,
      label: _semantik(selesai: selesai, peringatan: peringatan),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_ikon(selesai: selesai, peringatan: peringatan), size: 12, color: fg),
            const SizedBox(width: 3),
            Text(
              teks,
              key: const ValueKey('countdown-teks'),
              style: TextStyle(
                fontSize: AppFontSizes.keterangan,
                fontWeight: FontWeight.w600,
                color: fg,
                height: 1.15,
                fontFeatures: AppTextStyles.tabular,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
