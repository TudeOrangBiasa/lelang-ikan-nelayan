import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../models/models.dart';
import '../theme/tokens.dart';
import '../utils/formatters.dart';

/// Pemetaan visual lima status lot. Label selalu tampil bersama warna.
AppStatusVisual statusVisual(LotStatus status) {
  switch (status) {
    case LotStatus.siapLelang:
      return const AppStatusVisual(
        label: 'Siap Lelang',
        bg: AppColors.statusSiapBg,
        fg: AppColors.statusSiapTeks,
        accent: AppColors.biruTeks,
        icon: Icons.flag_outlined,
      );
    case LotStatus.lelangBerlangsung:
      return const AppStatusVisual(
        label: 'Lelang Berlangsung',
        bg: AppColors.statusBerlangsungBg,
        fg: AppColors.statusBerlangsungTeks,
        accent: AppColors.oranyeTeks,
        icon: Icons.local_fire_department_outlined,
      );
    case LotStatus.menungguBayar:
      return const AppStatusVisual(
        label: 'Menunggu Bayar',
        bg: AppColors.statusMenungguBg,
        fg: AppColors.statusMenungguTeks,
        accent: AppColors.unguTeks,
        icon: Icons.payments_outlined,
      );
    case LotStatus.lunas:
      return const AppStatusVisual(
        label: 'Lunas',
        bg: AppColors.statusLunasBg,
        fg: AppColors.statusLunasTeks,
        accent: AppColors.hijauTeks,
        icon: Icons.check_circle_outline,
      );
    case LotStatus.tidakTerjual:
      return const AppStatusVisual(
        label: 'Tidak Terjual',
        bg: AppColors.statusTidakBg,
        fg: AppColors.statusTidakTeks,
        accent: AppColors.statusTidakTeks,
        icon: Icons.cancel_outlined,
      );
  }
}

class AvatarPalette {
  const AvatarPalette(this.bg, this.fg);
  final Color bg;
  final Color fg;
}

const List<AvatarPalette> avatarPalettes = [
  AvatarPalette(AppColors.oranyeMuda, AppColors.oranyeTeks),
  AvatarPalette(AppColors.unguMuda, AppColors.unguTeks),
  AvatarPalette(AppColors.biruMuda, AppColors.biruDiWash),
  AvatarPalette(AppColors.tealMuda, AppColors.tealTeks),
];

AvatarPalette avatarPalette(int index) => avatarPalettes[index.abs() % avatarPalettes.length];

/// Token spacing bersama untuk dialog konfirmasi dan informasi.
class AppDialogSpacing {
  AppDialogSpacing._();
  static const double padding = AppSpacing.sp6;
  static const double titleGap = AppSpacing.sp3;
  static const double actionsGap = AppSpacing.sp5;
  static const double buttonGap = AppSpacing.sp3;
  static const double stackedButtonGap = AppSpacing.sp2;
  static const double summaryRowGap = AppSpacing.sp1;
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.margin,
    this.onTap,
    this.semanticLabel,
    this.color = AppColors.kartu,
    this.borderRadius = AppSizes.radiusKartu,
    this.clip = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final Color color;
  final double borderRadius;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = AppFocusRing(
        enabled: true,
        onActivate: onTap,
        radius: borderRadius,
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: clip ? Clip.antiAlias : Clip.none,
          child: InkWell(
            canRequestFocus: false,
            onTap: onTap,
            borderRadius: radius,
            splashColor: AppColors.biruUtama.withValues(alpha: 0.08),
            highlightColor: Colors.black.withValues(alpha: 0.035),
            child: content,
          ),
        ),
      );
    } else if (clip) {
      content = ClipRRect(borderRadius: radius, child: content);
    }
    final container = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color,
        borderRadius: radius,
      ),
      child: content,
    );
    if (onTap == null && semanticLabel == null) return container;
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      child: container,
    );
  }
}

/// Cincin fokus keyboard 2px primary tanpa menggeser layout. Hanya tampil
/// saat fokus keyboard (bukan sentuhan) dan aktivasi Enter atau Spasi.
/// [outset] positif menggambar cincin di luar bounds, nilai negatif di dalam
/// bounds agar tidak terpotong wadah ber-clip.
class AppFocusRing extends StatefulWidget {
  const AppFocusRing({
    super.key,
    required this.child,
    required this.onActivate,
    required this.enabled,
    this.radius = AppSizes.radiusPil,
    this.outset = 3,
    this.focusNode,
  });

  final Widget child;
  final VoidCallback? onActivate;
  final bool enabled;
  final double radius;
  final double outset;
  final FocusNode? focusNode;

  @override
  State<AppFocusRing> createState() => _AppFocusRingState();
}

class _AppFocusRingState extends State<AppFocusRing> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final ringRadius = widget.radius + widget.outset;
    return FocusableActionDetector(
      enabled: widget.enabled,
      focusNode: widget.focusNode,
      onFocusChange: (value) {
        if (_focused != value) setState(() => _focused = value);
      },
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            if (widget.enabled) widget.onActivate?.call();
            return null;
          },
        ),
      },
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          widget.child,
          if (_focused && widget.enabled)
            Positioned(
              left: -widget.outset,
              right: -widget.outset,
              top: -widget.outset,
              bottom: -widget.outset,
              child: IgnorePointer(
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(ringRadius < 0 ? 0 : ringRadius),
                    border: Border.all(color: AppColors.fokus, width: 2),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Skala tekan 0,96-0,97 untuk kontrol kecil mandiri (tombol kembali) dengan
/// durasi 160ms ease-out kuat; bukan untuk kartu, baris, atau tombol penuh.
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.96,
    this.semanticLabel,
    this.semanticHint,
    this.enabled = true,
    this.selected,
    this.focusNode,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final String? semanticLabel;
  final String? semanticHint;
  final bool enabled;
  final bool? selected;
  final FocusNode? focusNode;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled && widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: widget.selected,
      label: widget.semanticLabel,
      hint: widget.semanticHint,
      onTap: enabled ? widget.onTap : null,
      child: AppFocusRing(
        enabled: enabled,
        focusNode: widget.focusNode,
        onActivate: widget.onTap,
        radius: AppSizes.radiusPil,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? widget.onTap : null,
          onTapDown: enabled ? (_) => _set(true) : null,
          onTapUp: enabled ? (_) => _set(false) : null,
          onTapCancel: enabled ? () => _set(false) : null,
          child: AnimatedScale(
            scale: _pressed ? widget.pressedScale : 1,
            duration: motion(context, AppMotion.tekanKecil),
            curve: AppMotion.easeOutStrong,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, required this.onPressed, this.semanticLabel = 'Kembali'});

  final VoidCallback onPressed;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onPressed,
      semanticLabel: semanticLabel,
      child: SizedBox(
        width: AppSizes.sentuhMin,
        height: AppSizes.sentuhMin,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.kartu,
            shape: BoxShape.circle,
            border: Border.fromBorderSide(BorderSide(color: AppColors.teksTersier, width: 1)),
          ),
          child: const Center(
            child: Icon(Icons.arrow_back_ios_new_rounded, size: 21, color: AppColors.teksUtama),
          ),
        ),
      ),
    );
  }
}

/// Tombol pil penuh 52dp (token final --tinggi-tombol: 52px). Tanpa skala;
/// umpan balik tekan hanya penggelapan warna 100-120ms ease-out kuat.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.background = AppColors.biruUtama,
    this.foreground = AppColors.teksDiAtasBiru,
    this.icon,
    this.height = AppSizes.tinggiTombol,
    this.busy = false,
    this.semanticLabel,
    this.expand = true,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.sp5),
  });

  final String label;
  final VoidCallback? onPressed;
  final Color background;
  final Color foreground;
  final IconData? icon;
  final double height;
  final bool busy;
  final String? semanticLabel;
  final bool expand;
  final EdgeInsetsGeometry padding;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.busy;
    final disabled = widget.onPressed == null && !widget.busy;
    final pressedColor = widget.background == AppColors.biruUtama
        ? AppColors.biruTekan
        : Color.alphaBlend(Colors.black.withValues(alpha: 0.14), widget.background);
    final bg = disabled ? AppColors.permukaanRaised : (_pressed ? pressedColor : widget.background);
    final fg = disabled ? AppColors.teksDiAtasRaised : widget.foreground;
    final child = AnimatedContainer(
      duration: motion(context, AppMotion.tekanTombolPenuh),
      curve: AppMotion.easeOutStrong,
      height: widget.height,
      width: widget.expand ? double.infinity : null,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSizes.radiusPil),
      ),
      padding: widget.padding,
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.busy)
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: fg,
                value: reducedMotion(context) ? 0.75 : null,
              ),
            )
          else if (widget.icon != null)
            Icon(widget.icon, size: 18, color: fg),
          if (widget.busy || widget.icon != null) const SizedBox(width: 8),
          Flexible(
            child: Text(
              widget.label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: AppFontSizes.nominal,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
                color: fg,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel ?? widget.label,
      onTap: enabled ? widget.onPressed : null,
      child: ExcludeSemantics(
        child: AppFocusRing(
          enabled: enabled,
          onActivate: widget.onPressed,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? widget.onPressed : null,
            onTapDown: enabled ? (_) => _set(true) : null,
            onTapUp: enabled ? (_) => _set(false) : null,
            onTapCancel: enabled ? () => _set(false) : null,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Tombol outline karang untuk aksi penutup lelang, tinggi penuh 52dp.
class DangerOutlineButton extends StatefulWidget {
  const DangerOutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = AppSizes.tinggiTombol,
    this.semanticLabel,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.sp5),
    this.fontSize = AppFontSizes.nominal,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final String? semanticLabel;
  final EdgeInsetsGeometry padding;
  final double fontSize;

  @override
  State<DangerOutlineButton> createState() => _DangerOutlineButtonState();
}

class _DangerOutlineButtonState extends State<DangerOutlineButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final fg = enabled ? AppColors.merahTeks : AppColors.teksDiAtasRaised;
    final border = enabled ? AppColors.garisBahaya : AppColors.pemisah;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel ?? widget.label,
      onTap: enabled ? widget.onPressed : null,
      child: ExcludeSemantics(
        child: AppFocusRing(
          enabled: enabled,
          onActivate: widget.onPressed,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? widget.onPressed : null,
            onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
            onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
            onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
            child: AnimatedContainer(
              duration: motion(context, AppMotion.tekanTombolPenuh),
              curve: AppMotion.easeOutStrong,
              height: widget.height,
              width: double.infinity,
              decoration: BoxDecoration(
                color: _pressed && enabled ? const Color(0x14FF3B30) : AppColors.kartu,
                borderRadius: BorderRadius.circular(AppSizes.radiusPil),
                border: Border.all(color: border, width: 1.5),
              ),
              padding: widget.padding,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, size: 17, color: fg),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: widget.fontSize,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                        color: fg,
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

/// Tombol sekunder pill dengan latar kartu dan hairline, tinggi 52dp.
class SecondaryButton extends StatefulWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = AppSizes.tinggiTombol,
    this.minWidth = 96,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final double minWidth;
  final String? semanticLabel;

  @override
  State<SecondaryButton> createState() => _SecondaryButtonState();
}

class _SecondaryButtonState extends State<SecondaryButton> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final fg = enabled ? AppColors.teksUtama : AppColors.teksDiAtasRaised;
    final bg = _pressed && enabled ? AppColors.permukaanRaised : AppColors.kartu;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel ?? widget.label,
      onTap: enabled ? widget.onPressed : null,
      child: ExcludeSemantics(
        child: AppFocusRing(
          enabled: enabled,
          onActivate: widget.onPressed,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? widget.onPressed : null,
            onTapDown: enabled ? (_) => _set(true) : null,
            onTapUp: enabled ? (_) => _set(false) : null,
            onTapCancel: enabled ? () => _set(false) : null,
            child: AnimatedContainer(
              duration: motion(context, AppMotion.tekanTombolPenuh),
              curve: AppMotion.easeOutStrong,
              height: widget.height,
              constraints: BoxConstraints(minWidth: widget.minWidth),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp5),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(AppSizes.radiusPil),
                border: Border.all(color: AppColors.pemisah, width: 1),
              ),
              alignment: Alignment.center,
              child: Text(
                widget.label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppFontSizes.nominal,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  color: fg,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol outline biru untuk aksi sekunder seperti Ubah Lot dan Lihat Hasil.
/// Labelnya fleksibel dengan ellipsis seperti keluarga tombol pill lain, dan
/// [fontSize] memungkinkan aksi sekunder di bawah aksi utama memakai bobot
/// label yang lebih kecil tanpa resep tombol baru.
class OutlineBlueButton extends StatefulWidget {
  const OutlineBlueButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = AppSizes.tinggiTombol,
    this.fontSize = AppFontSizes.nominal,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.sp5),
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  @override
  State<OutlineBlueButton> createState() => _OutlineBlueButtonState();
}

class _OutlineBlueButtonState extends State<OutlineBlueButton> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final fg = enabled ? AppColors.biruUtama : AppColors.teksDiAtasRaised;
    final border = enabled ? AppColors.biruUtama : AppColors.pemisah;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      onTap: enabled ? widget.onPressed : null,
      child: ExcludeSemantics(
        child: AppFocusRing(
          enabled: enabled,
          onActivate: widget.onPressed,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? widget.onPressed : null,
            onTapDown: enabled ? (_) => _set(true) : null,
            onTapUp: enabled ? (_) => _set(false) : null,
            onTapCancel: enabled ? () => _set(false) : null,
            child: AnimatedContainer(
              duration: motion(context, AppMotion.tekanTombolPenuh),
              curve: AppMotion.easeOutStrong,
              height: widget.height,
              width: double.infinity,
              decoration: BoxDecoration(
                color: _pressed && enabled ? AppColors.biruMuda : AppColors.kartu,
                borderRadius: BorderRadius.circular(AppSizes.radiusPil),
                border: Border.all(color: border, width: 1.5),
              ),
              padding: widget.padding,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, size: 18, color: fg),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: widget.fontSize,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                        color: fg,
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

/// Aksi teks (misalnya Batal) dengan tinggi sentuh minimum 48dp.
class TextActionButton extends StatelessWidget {
  const TextActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = AppColors.merahTeks,
    this.alignment = Alignment.center,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.sp4),
    this.fontSize = AppFontSizes.isi,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Alignment alignment;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final fg = enabled ? color : AppColors.teksDiAtasRaised;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel ?? label,
      onTap: enabled ? onPressed : null,
      child: ExcludeSemantics(
        child: AppFocusRing(
          enabled: enabled,
          onActivate: onPressed,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppSizes.radiusPil),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              canRequestFocus: false,
              onTap: onPressed,
              splashColor: fg.withValues(alpha: 0.10),
              highlightColor: fg.withValues(alpha: 0.06),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSizes.sentuhMin, minWidth: AppSizes.sentuhMin),
                child: Padding(
                  padding: padding,
                  child: Align(
                    alignment: alignment,
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: fontSize,
                        fontWeight: FontWeight.w600,
                        color: fg,
                        height: 1.2,
                      ),
                    ),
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

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.compact = false});

  final LotStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final v = statusVisual(status);
    return Semantics(
      label: 'Status ${v.label}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 28),
        padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12),
        decoration: BoxDecoration(color: v.bg, borderRadius: BorderRadius.circular(AppSizes.radiusPil)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(v.icon, size: 13, color: v.fg),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                v.label,
                softWrap: true,
                style: TextStyle(
                  fontSize: AppFontSizes.keterangan,
                  fontWeight: FontWeight.w600,
                  color: v.fg,
                  height: 1.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StatusHeadline extends StatelessWidget {
  const StatusHeadline({super.key, required this.status, this.onTap});

  final LotStatus status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final v = statusVisual(status);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(v.icon, size: 15, color: v.accent),
        const SizedBox(width: 4),
        Flexible(
          child: SelectableText(
            v.label,
            onTap: onTap,
            style: TextStyle(
              fontSize: AppFontSizes.label,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
              color: v.accent,
              height: 1.15,
            ),
          ),
        ),
      ],
    );
  }
}

class InitialAvatar extends StatelessWidget {
  const InitialAvatar({
    super.key,
    required this.nama,
    required this.index,
    this.size = 44,
    this.icon,
  });

  final String nama;
  final int index;
  final double size;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final pal = avatarPalette(index);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: pal.bg, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: icon != null
          ? Icon(icon, size: size * 0.5, color: pal.fg)
          : Text(
              initialsOf(nama),
              maxLines: 1,
              style: TextStyle(
                fontSize: AppFontSizes.label,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.15,
                color: pal.fg,
              ),
            ),
    );
  }
}

/// Field isian dengan label di atas, latar inset, radius 16, dan garis 1px tetap.
class AppFormField extends StatelessWidget {
  const AppFormField({
    super.key,
    this.label,
    this.labelTrailing,
    this.controller,
    this.hintText,
    this.helperText,
    this.errorText,
    this.minLines,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.suffix,
    this.prefixIcon,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.minHeight,
    this.maxHeight,
    this.contentPadding,
    this.semanticLabel,
    this.textAlign = TextAlign.start,
    this.style,
    this.enabled = true,
    this.autofocus = false,
    this.labelSpacing = AppSpacing.sp1,
  });

  final String? label;
  final Widget? labelTrailing;
  final TextEditingController? controller;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final int? minLines;
  final int? maxLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? suffix;
  final Widget? prefixIcon;
  final bool readOnly;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final double? minHeight;
  final double? maxHeight;
  final EdgeInsetsGeometry? contentPadding;
  final String? semanticLabel;
  final TextAlign textAlign;
  final TextStyle? style;
  final bool enabled;
  final bool autofocus;
  final double labelSpacing;

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      readOnly: readOnly,
      onTap: onTap,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      autofocus: autofocus,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      minLines: minLines,
      maxLines: maxLines,
      textAlign: textAlign,
      style: style ??
          const TextStyle(
            fontSize: AppFontSizes.isi,
            fontWeight: FontWeight.w400,
            letterSpacing: AppFontSizes.trackingBodyMd,
            color: AppColors.teksIsi,
            height: 1.35,
          ),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: AppColors.permukaanInset,
        hintText: hintText,
        hintStyle: const TextStyle(
          fontSize: AppFontSizes.isi,
          fontWeight: FontWeight.w400,
          letterSpacing: AppFontSizes.trackingBodyMd,
          color: AppColors.teksPlaceholder,
          height: 1.35,
        ),
        constraints: BoxConstraints(
          minHeight: minHeight ?? AppSizes.sentuhMin,
          maxHeight: maxHeight ?? double.infinity,
        ),
        contentPadding: contentPadding ??
            const EdgeInsets.symmetric(horizontal: AppSpacing.sp4, vertical: 12),
        prefixIcon: prefixIcon,
        suffixIcon: suffix,
        suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusField),
          borderSide: const BorderSide(color: AppColors.garisField, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusField),
          borderSide: const BorderSide(color: AppColors.garisField, width: 1),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusField),
          borderSide: const BorderSide(color: AppColors.garisField, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusField),
          borderSide: const BorderSide(color: AppColors.biruUtama, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusField),
          borderSide: const BorderSide(color: AppColors.merahTeks, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusField),
          borderSide: const BorderSide(color: AppColors.merahTeks, width: 2),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  label!,
                  style: const TextStyle(
                    fontSize: AppFontSizes.label,
                    fontWeight: FontWeight.w600,
                    letterSpacing: AppFontSizes.trackingLabel,
                    color: AppColors.teksSekunder,
                    height: 1.25,
                  ),
                ),
              ),
              ?labelTrailing,
            ],
          ),
          SizedBox(height: labelSpacing),
        ],
        if (semanticLabel != null) Semantics(label: semanticLabel, textField: true, child: field) else field,
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sp1),
            child: SelectionArea(
              child: Text(
                errorText!,
                style: const TextStyle(
                  fontSize: AppFontSizes.keterangan,
                  fontWeight: FontWeight.w600,
                  color: AppColors.merahTeks,
                  height: 1.3,
                ),
              ),
            ),
          )
        else if (helperText != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sp1),
            child: SelectionArea(
              child: Text(
                helperText!,
                style: const TextStyle(
                  fontSize: AppFontSizes.keterangan,
                  fontWeight: FontWeight.w400,
                  color: AppColors.teksSekunder,
                  height: 1.3,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Baris pemilih pada Form Lot: label, nilai, bantuan opsional, chevron sejajar
/// baris pertama, dan target sentuh minimum 64.
class PickerRow extends StatelessWidget {
  const PickerRow({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.helper,
    this.errorText,
    this.showDivider = false,
    this.semanticLabel,
  });

  final String label;
  final String value;
  final String? helper;
  final String? errorText;
  final VoidCallback onTap;
  final bool showDivider;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp4, vertical: AppSpacing.sp3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(
                    label,
                    onTap: onTap,
                    style: const TextStyle(
                      fontSize: AppFontSizes.label,
                      fontWeight: FontWeight.w600,
                      letterSpacing: AppFontSizes.trackingLabel,
                      color: AppColors.teksSekunder,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sp1),
                  SelectableText(
                    value,
                    onTap: onTap,
                    style: const TextStyle(
                      fontSize: AppFontSizes.isi,
                      fontWeight: FontWeight.w400,
                      letterSpacing: AppFontSizes.trackingBodyMd,
                      color: AppColors.teksIsi,
                      height: 1.35,
                    ),
                  ),
                  if (helper != null) ...[
                    const SizedBox(height: AppSpacing.sp1),
                    SelectableText(
                      helper!,
                      onTap: onTap,
                      style: const TextStyle(
                        fontSize: AppFontSizes.keterangan,
                        fontWeight: FontWeight.w400,
                        color: AppColors.teksSekunder,
                        height: 1.3,
                      ),
                    ),
                  ],
                  if (errorText != null) ...[
                    const SizedBox(height: AppSpacing.sp1),
                    SelectableText(
                      errorText!,
                      onTap: onTap,
                      style: const TextStyle(
                        fontSize: AppFontSizes.keterangan,
                        fontWeight: FontWeight.w600,
                        color: AppColors.merahTeks,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sp2),
            const Padding(
              padding: EdgeInsets.only(top: 14),
              child: Icon(Icons.expand_more_rounded, size: 19, color: AppColors.teksTersier),
            ),
          ],
        ),
      ),
    );
    return Column(
      children: [
        if (showDivider) const Divider(height: 1, thickness: 1, color: AppColors.pemisah),
        Semantics(
          button: true,
          label: semanticLabel ?? '$label: $value',
          child: AppFocusRing(
            enabled: true,
            onActivate: onTap,
            radius: AppSizes.radiusField,
            outset: -2,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                canRequestFocus: false,
                onTap: onTap,
                splashColor: AppColors.biruUtama.withValues(alpha: 0.07),
                highlightColor: Colors.black.withValues(alpha: 0.035),
                child: content,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Kotak field statis yang dapat diketuk, misalnya tanggal tangkap dan tanggal bayar.
class TapFieldBox extends StatelessWidget {
  const TapFieldBox({
    super.key,
    required this.value,
    this.onTap,
    this.icon,
    this.semanticLabel,
    this.minHeight = AppSizes.sentuhMin,
  });

  final String value;
  final VoidCallback? onTap;
  final IconData? icon;
  final String? semanticLabel;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final box = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp4, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.permukaanInset,
          borderRadius: BorderRadius.circular(AppSizes.radiusField),
          border: Border.all(color: AppColors.garisField, width: 1),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: AppFontSizes.isi,
                  fontWeight: FontWeight.w400,
                  letterSpacing: AppFontSizes.trackingBodyMd,
                  color: AppColors.teksIsi,
                  height: 1.35,
                ),
              ),
            ),
            if (icon != null) ...[
              const SizedBox(width: AppSpacing.sp2),
              Icon(icon, size: 19, color: AppColors.teksSekunder),
            ],
          ],
        ),
      ),
    );
    final enabled = onTap != null;
    return Semantics(
      button: enabled,
      enabled: enabled,
      label: semanticLabel ?? value,
      child: AppFocusRing(
        enabled: enabled,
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
            highlightColor: Colors.black.withValues(alpha: 0.035),
            child: box,
          ),
        ),
      ),
    );
  }
}

/// Baris aksi diegetic di dalam kartu (misalnya Catat Lot, Tambah Nelayan).
class CardActionRow extends StatelessWidget {
  const CardActionRow({
    super.key,
    required this.label,
    required this.onTap,
    this.icon = Icons.add_rounded,
    this.minHeight = AppSizes.sentuhMin,
    this.semanticLabel,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.sp4),
  });

  final String label;
  final VoidCallback onTap;
  final IconData icon;
  final double minHeight;
  final String? semanticLabel;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel ?? label,
      child: AppFocusRing(
        enabled: true,
        onActivate: onTap,
        radius: AppSizes.radiusField,
        outset: -2,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            canRequestFocus: false,
            onTap: onTap,
            splashColor: AppColors.biruUtama.withValues(alpha: 0.08),
            highlightColor: Colors.black.withValues(alpha: 0.035),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Padding(
                padding: padding,
                child: Row(
                  children: [
                    Icon(icon, size: 19, color: AppColors.biruTeks),
                    const SizedBox(width: AppSpacing.sp2),
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: AppFontSizes.isi,
                          fontWeight: FontWeight.w600,
                          color: AppColors.biruTeks,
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
    );
  }
}

/// Kontrol segmen tiga pilihan dengan target sentuh 48dp dan transisi warna 120ms.
class AppSegmentControl<T> extends StatelessWidget {
  const AppSegmentControl({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    required this.keyFor,
    required this.labelFor,
    required this.semanticLabel,
  });

  final List<T> items;
  final T selected;
  final ValueChanged<T> onChanged;
  final Key Function(T) keyFor;
  final String Function(T) labelFor;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sp1),
        decoration: BoxDecoration(
          color: AppColors.netralSegmen,
          borderRadius: BorderRadius.circular(AppSizes.radiusPil),
        ),
        child: Row(
          children: [
            for (final (index, item) in items.indexed) ...[
              if (index > 0) const SizedBox(width: AppSpacing.sp2),
              Expanded(
                child: Semantics(
                  button: true,
                  selected: item == selected,
                  label: labelFor(item),
                  child: AppFocusRing(
                    enabled: true,
                    onActivate: () => onChanged(item),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(AppSizes.radiusPil),
                      child: InkWell(
                        key: keyFor(item),
                        canRequestFocus: false,
                        borderRadius: BorderRadius.circular(AppSizes.radiusPil),
                        onTap: () => onChanged(item),
                        splashColor: Colors.black.withValues(alpha: 0.04),
                        highlightColor: Colors.black.withValues(alpha: 0.03),
                        child: AnimatedContainer(
                          duration: motion(context, AppMotion.ubahWarna),
                          curve: AppMotion.easeOutStrong,
                          constraints: const BoxConstraints(minHeight: AppSizes.tinggiSegmen),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: item == selected ? AppColors.kartu : Colors.transparent,
                            borderRadius: BorderRadius.circular(AppSizes.radiusPil),
                            border: Border.all(
                              color: item == selected ? AppColors.teksTersier : Colors.transparent,
                              width: 1,
                            ),
                          ),
                          child: ExcludeSemantics(
                            child: Text(
                              labelFor(item),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: AppFontSizes.label,
                                fontWeight: item == selected ? FontWeight.w600 : FontWeight.w500,
                                letterSpacing: AppFontSizes.trackingLabel,
                                color: item == selected ? AppColors.teksUtama : AppColors.teksDiAtasRaised,
                                height: 1.25,
                              ),
                            ),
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
      ),
    );
  }
}

/// Chip filter status; 48dp, satu baris gulir horizontal, warna saja saat aktif.
class FilterChipButton extends StatelessWidget {
  const FilterChipButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Filter $label',
      child: AppFocusRing(
        enabled: true,
        onActivate: onTap,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppSizes.radiusPil),
          child: InkWell(
            canRequestFocus: false,
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppSizes.radiusPil),
            splashColor: Colors.black.withValues(alpha: 0.04),
            highlightColor: Colors.black.withValues(alpha: 0.03),
            child: AnimatedContainer(
              duration: motion(context, AppMotion.ubahWarna),
              curve: AppMotion.easeOutStrong,
              constraints: const BoxConstraints(minHeight: AppSizes.tinggiChip),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.kartu : AppColors.netralIsi,
                borderRadius: BorderRadius.circular(AppSizes.radiusPil),
                border: Border.all(
                  color: selected ? AppColors.teksTersier : Colors.transparent,
                  width: 1,
                ),
              ),
              child: ExcludeSemantics(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: AppFontSizes.label,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    letterSpacing: AppFontSizes.trackingLabel,
                    color: selected ? AppColors.teksUtama : AppColors.teksDiAtasRaised,
                    height: 1.25,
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

enum AppTab { lot, data, laporan }

/// Navigasi bawah diegetic: baris datar penuh dengan hairline atas, tanpa bayangan,
/// tiga tab 48dp, perpindahan tab seketika tanpa animasi.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.active});

  final AppTab active;

  @override
  Widget build(BuildContext context) {
    final items = <(AppTab, String, IconData, String, String)>[
      (AppTab.lot, 'Lot', Icons.waves_rounded, 'nav-lot', '/lot-list'),
      (AppTab.data, 'Data', Icons.group_outlined, 'nav-data', '/master-data'),
      (AppTab.laporan, 'Laporan', Icons.receipt_long_outlined, 'nav-laporan', '/report'),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.kartu,
        border: Border(top: BorderSide(color: AppColors.pemisah, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.tepiHalaman,
            AppSpacing.sp1,
            AppSpacing.tepiHalaman,
            AppSpacing.sp2,
          ),
          child: Row(
            children: [
              for (final (index, item) in items.indexed) ...[
                if (index > 0) const SizedBox(width: AppSpacing.sp2),
                Expanded(
                  child: _BottomTab(
                    key: ValueKey(item.$4),
                    label: item.$2,
                    icon: item.$3,
                    active: active == item.$1,
                    onTap: () {
                      if (active == item.$1) return;
                      context.go(item.$5);
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomTab extends StatelessWidget {
  const _BottomTab({
    super.key,
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: 'Tab $label',
      child: AppFocusRing(
        enabled: true,
        onActivate: onTap,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppSizes.radiusPil),
          child: InkWell(
            canRequestFocus: false,
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppSizes.radiusPil),
            splashColor: AppColors.biruUtama.withValues(alpha: 0.08),
            highlightColor: Colors.black.withValues(alpha: 0.03),
            child: AnimatedContainer(
              duration: motion(context, AppMotion.ubahWarna),
              curve: AppMotion.easeOutStrong,
              constraints: const BoxConstraints(minHeight: AppSizes.sentuhMin),
              decoration: BoxDecoration(
                color: active ? AppColors.biruMuda : Colors.transparent,
                borderRadius: BorderRadius.circular(AppSizes.radiusPil),
              ),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp2),
              child: ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 19, color: active ? AppColors.biruDiWash : AppColors.teksSekunder),
                    const SizedBox(width: AppSpacing.sp2),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: AppFontSizes.keterangan,
                          fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                          color: active ? AppColors.biruDiWash : AppColors.teksSekunder,
                          height: 1.25,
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

/// Keadaan kosong bersama.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.section),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(color: AppColors.permukaanInset, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Icon(icon, size: 26, color: AppColors.teksTersier),
          ),
          const SizedBox(height: AppSpacing.sp2),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: AppFontSizes.judulKartu,
              fontWeight: FontWeight.w600,
              letterSpacing: AppFontSizes.trackingHeadingSm,
              color: AppColors.teksUtama,
            ),
          ),
          const SizedBox(height: AppSpacing.sp2),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: AppFontSizes.keterangan,
              color: AppColors.teksSekunder,
              height: 1.4,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.sp4),
            PrimaryButton(label: actionLabel!, onPressed: onAction, expand: false),
          ],
        ],
      ),
    );
  }
}

/// Keadaan error dengan pesan yang dapat dibaca petugas.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.onRetry, this.title = 'Data belum dapat dimuat'});

  final Object error;
  final VoidCallback? onRetry;
  final String title;

  @override
  Widget build(BuildContext context) {
    final pesan = error is AppException ? (error as AppException).message : 'Muatan data belum berhasil. Ketuk Coba Lagi untuk memuat ulang data.';
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sp4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(color: AppColors.statusTidakBg, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: const Icon(Icons.error_outline_rounded, size: 26, color: AppColors.merahTeks),
          ),
          const SizedBox(height: AppSpacing.sp2),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: AppFontSizes.judulKartu,
              fontWeight: FontWeight.w600,
              color: AppColors.teksIsi,
            ),
          ),
          const SizedBox(height: AppSpacing.sp2),
          Text(
            pesan,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: AppFontSizes.keterangan,
              color: AppColors.teksSekunder,
              height: 1.45,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.sp4),
            PrimaryButton(label: 'Coba Lagi', onPressed: onRetry, expand: false),
          ],
        ],
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label = 'Memuat data...'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sp6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.6,
                color: AppColors.biruUtama,
                value: reducedMotion(context) ? 0.75 : null,
              ),
            ),
            const SizedBox(height: AppSpacing.sp3),
            Text(
              label,
              style: const TextStyle(fontSize: AppFontSizes.keterangan, color: AppColors.teksSekunder),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kerangka error halaman penuh untuk id yang tidak valid.
class RouteErrorPage extends StatelessWidget {
  const RouteErrorPage({
    super.key,
    required this.title,
    required this.message,
    required this.onBack,
    this.backLabel = 'Kembali ke Daftar Lot',
  });

  final String title;
  final String message;
  final VoidCallback onBack;
  final String backLabel;

  @override
  Widget build(BuildContext context) {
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
                  AppBackButton(key: const ValueKey('route-error-kembali'), onPressed: onBack),
                  const SizedBox(width: AppSpacing.sp3),
                  Expanded(child: Text(title, style: AppTextStyles.judulBesar)),
                ],
              ),
              const SizedBox(height: AppSpacing.sp6),
              ErrorView(error: AppException(message)),
              const SizedBox(height: AppSpacing.sp4),
              PrimaryButton(label: backLabel, onPressed: onBack),
            ],
          ),
        ),
      ),
    );
  }
}

/// Format angka rupiah dengan tabular figures untuk nominal yang diam.
TextStyle tabularStyle(TextStyle base) => base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

/// Mengukur lebar satu baris teks pada skala teks berjalan. Dipakai pola
/// adaptif baris label dan nilai: susunan sejajar dipertahankan bila label
/// dan nilai terukur muat, selain itu label membungkus dan nilai turun ke
/// baris sendiri rata kanan tanpa ellipsis, sama seperti pola pil countdown.
double lebarTeksTerukur(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  return painter.width;
}
