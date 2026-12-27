import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/tokens.dart';
import 'ui.dart';

class _AppSheetRoute<T> extends PopupRoute<T> {
  _AppSheetRoute({required this.builder});

  final WidgetBuilder builder;

  @override
  Duration get transitionDuration => AppMotion.lembarMasuk;

  @override
  Duration get reverseTransitionDuration => AppMotion.lembarKeluar;

  @override
  Color? get barrierColor => AppColors.scrim;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Tutup lembar';

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    return builder(context);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reducedMotion(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: AppMotion.drawer,
      reverseCurve: AppMotion.easeOutStrong,
    );
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(curved),
      child: child,
    );
  }
}

class _AppDialogRoute<T> extends PopupRoute<T> {
  _AppDialogRoute({required this.builder});

  final WidgetBuilder builder;

  @override
  Duration get transitionDuration => AppMotion.dialogMasuk;

  @override
  Duration get reverseTransitionDuration => AppMotion.dialogKeluar;

  @override
  Color? get barrierColor => AppColors.scrim;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Tutup dialog';

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    return builder(context);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reducedMotion(context)) return child;
    final scale = Tween<double>(begin: 0.96, end: 1.0).animate(
      CurvedAnimation(parent: animation, curve: AppMotion.easeOutStrong, reverseCurve: AppMotion.easeOutStrong),
    );
    final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut, reverseCurve: Curves.easeOut);
    return FadeTransition(
      opacity: fade,
      child: ScaleTransition(scale: scale, child: child),
    );
  }
}

/// Lembar bawah dengan kurva drawer 260ms, keluar 200ms, scrim redup.
Future<T?> showAppSheet<T>(BuildContext context, {required WidgetBuilder builder}) {
  return Navigator.of(context, rootNavigator: true).push<T>(_AppSheetRoute<T>(builder: builder));
}

/// Kerangka lembar bawah: judul, isi yang dapat menggulir, footer opsional.
/// Kepala lembar dapat diseret satu banding satu; lepas dengan kecepatan atau
/// jarak 25 persen menutup lembar, selain itu kembali dengan kurva ease-out kuat.
class AppSheetShell extends StatefulWidget {
  const AppSheetShell({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.titleTrailing,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;
  final Widget? titleTrailing;

  @override
  State<AppSheetShell> createState() => _AppSheetShellState();
}

class _AppSheetShellState extends State<AppSheetShell> {
  double _dragOffset = 0;
  bool _dragging = false;

  double _maxHeight(BuildContext context) => MediaQuery.sizeOf(context).height * 0.9;

  void _onDragStart(DragStartDetails details) {
    setState(() => _dragging = true);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final next = (_dragOffset + details.delta.dy).clamp(0.0, _maxHeight(context));
    if (next != _dragOffset) setState(() => _dragOffset = next);
  }

  void _onDragEnd(DragEndDetails details) {
    final height = _maxHeight(context);
    final velocity = details.velocity.pixelsPerSecond.dy;
    if (_dragOffset > height * 0.25 || velocity > 700) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _dragging = false;
      _dragOffset = 0;
    });
  }

  void _onDragCancel() {
    setState(() {
      _dragging = false;
      _dragOffset = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = _maxHeight(context);
    final snapDuration = _dragging ? Duration.zero : motion(context, AppMotion.dialogMasuk);
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: AnimatedContainer(
          duration: snapDuration,
          curve: AppMotion.easeOutStrong,
          transform: Matrix4.translationValues(0, _dragOffset, 0),
          constraints: BoxConstraints(maxHeight: maxHeight),
          decoration: const BoxDecoration(
            color: AppColors.kartu,
            borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusKartu)),
            border: Border.fromBorderSide(BorderSide(color: AppColors.pemisah, width: 1)),
          ),
          child: Material(
            color: Colors.transparent,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GestureDetector(
                    key: const ValueKey('sheet-drag-handle'),
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragStart: _onDragStart,
                    onVerticalDragUpdate: _onDragUpdate,
                    onVerticalDragEnd: _onDragEnd,
                    onVerticalDragCancel: _onDragCancel,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.sp5,
                        AppSpacing.sp3,
                        AppSpacing.sp5,
                        AppSpacing.sp3,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: ExcludeSemantics(
                              child: Container(
                                width: 36,
                                height: 4,
                                margin: const EdgeInsets.only(bottom: AppSpacing.sp3),
                                decoration: BoxDecoration(
                                  color: AppColors.teksTersier.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(AppSizes.radiusPil),
                                ),
                              ),
                            ),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(widget.title, style: AppTextStyles.judulBagian),
                                    if (widget.subtitle != null) ...[
                                      const SizedBox(height: AppSpacing.sp1),
                                      Text(widget.subtitle!, style: AppTextStyles.keterangan),
                                    ],
                                  ],
                                ),
                              ),
                              ?widget.titleTrailing,
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 1, thickness: 1, color: AppColors.pemisah),
                  Flexible(child: widget.child),
                  ?widget.footer,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Baris pilihan pada lembar pemilih.
class PickerOptionTile extends StatelessWidget {
  const PickerOptionTile({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.selected = false,
    this.trailingText,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;
  final String? trailingText;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: AppFocusRing(
        enabled: true,
        onActivate: onTap,
        radius: AppSizes.radiusFieldDalam,
        outset: -2,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            canRequestFocus: false,
            onTap: onTap,
            splashColor: AppColors.biruUtama.withValues(alpha: 0.08),
            highlightColor: Colors.black.withValues(alpha: 0.035),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp5, vertical: AppSpacing.sp3),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: AppFontSizes.isi,
                            fontWeight: FontWeight.w400,
                            letterSpacing: AppFontSizes.trackingBodyMd,
                            color: AppColors.teksIsi,
                            height: 1.35,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: const TextStyle(
                              fontSize: AppFontSizes.keterangan,
                              fontWeight: FontWeight.w400,
                              color: AppColors.teksSekunder,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (trailingText != null) ...[
                    const SizedBox(width: AppSpacing.sp2),
                    Text(
                      trailingText!,
                      style: const TextStyle(
                        fontSize: AppFontSizes.isi,
                        fontWeight: FontWeight.w600,
                        color: AppColors.teksUtama,
                        fontFeatures: AppTextStyles.tabular,
                      ),
                    ),
                  ],
                  if (selected) ...[
                    const SizedBox(width: AppSpacing.sp2),
                    const Icon(Icons.check_rounded, size: 20, color: AppColors.biruUtama),
                  ],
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

/// Daftar pilihan dengan pemisah tipis; tinggi mengikuti isi dan dapat menggulir.
class PickerOptionList extends StatelessWidget {
  const PickerOptionList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      itemCount: children.length,
      separatorBuilder: (_, _) => const Divider(height: 1, thickness: 1, color: AppColors.pemisah),
      itemBuilder: (_, index) => children[index],
    );
  }
}

String? errorMessage(Object error) {
  if (error is AppException) return error.message;
  return null;
}

Widget dialogText(String text, {TextAlign align = TextAlign.start}) {
  return Text(
    text,
    textAlign: align,
    style: const TextStyle(
      fontSize: 15,
      height: 1.45,
      fontWeight: FontWeight.w400,
      color: AppColors.teksSekunder,
    ),
  );
}

/// Baris label dan nilai di dalam dialog ringkasan (tanpa animasi angka).
class DialogSummaryRow extends StatelessWidget {
  const DialogSummaryRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDialogSpacing.summaryRowGap),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                height: 1.35,
                fontWeight: emphasized ? FontWeight.w600 : FontWeight.w400,
                color: emphasized ? AppColors.teksUtama : AppColors.teksSekunder,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sp3),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: emphasized ? 17 : 14,
                height: 1.3,
                fontWeight: emphasized ? FontWeight.w600 : FontWeight.w600,
                color: AppColors.teksUtama,
                fontFeatures: AppTextStyles.tabular,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DialogFrame extends StatelessWidget {
  const _DialogFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp5),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 340, maxHeight: MediaQuery.sizeOf(context).height * 0.82),
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.all(AppDialogSpacing.padding),
                decoration: BoxDecoration(
                  color: AppColors.kartu,
                  borderRadius: BorderRadius.circular(AppSizes.radiusKartu),
                  border: Border.all(color: AppColors.pemisah, width: 1),
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required Widget message,
  required String confirmLabel,
  String cancelLabel = 'Batal',
  bool destructive = false,
  Key? confirmKey,
  Key? cancelKey,
}) async {
  final result = await Navigator.of(context, rootNavigator: true).push<bool>(
    _AppDialogRoute<bool>(
      builder: (dialogContext) {
        return _DialogFrame(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: AppTextStyles.judulKartu.copyWith(fontSize: 19, fontWeight: FontWeight.w600)),
              const SizedBox(height: AppDialogSpacing.titleGap),
              Flexible(child: SingleChildScrollView(child: message)),
              const SizedBox(height: AppDialogSpacing.actionsGap),
              if (confirmLabel.length > 12) ...[
                PrimaryButton(
                  key: confirmKey,
                  label: confirmLabel,
                  height: 48,
                  background: destructive ? AppColors.merahDestruktif : AppColors.biruUtama,
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                ),
                const SizedBox(height: AppDialogSpacing.stackedButtonGap),
                Center(
                  child: TextActionButton(
                    key: cancelKey,
                    label: cancelLabel,
                    color: AppColors.biruTeks,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp4),
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                  ),
                ),
              ] else
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextActionButton(
                        key: cancelKey,
                        label: cancelLabel,
                        color: AppColors.biruTeks,
                        padding: EdgeInsets.zero,
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                      ),
                    ),
                    const SizedBox(width: AppDialogSpacing.buttonGap),
                    Expanded(
                      flex: 3,
                      child: PrimaryButton(
                        key: confirmKey,
                        label: confirmLabel,
                        height: 48,
                        background: destructive ? AppColors.merahDestruktif : AppColors.biruUtama,
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    ),
  );
  return result ?? false;
}

Future<void> showInfoDialog(
  BuildContext context, {
  required String title,
  required Widget message,
  String buttonLabel = 'Mengerti',
}) async {
  await Navigator.of(context, rootNavigator: true).push<void>(
    _AppDialogRoute<void>(
      builder: (dialogContext) {
        return _DialogFrame(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: AppTextStyles.judulKartu.copyWith(fontSize: 19, fontWeight: FontWeight.w600)),
              const SizedBox(height: AppDialogSpacing.titleGap),
              Flexible(child: SingleChildScrollView(child: message)),
              const SizedBox(height: AppDialogSpacing.actionsGap),
              Align(
                alignment: Alignment.centerRight,
                child: TextActionButton(
                  key: const ValueKey('dialog-mengerti'),
                  label: buttonLabel,
                  color: AppColors.biruTeks,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sp3),
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

Future<void> showErrorDialog(BuildContext context, Object error, {String title = 'Belum dapat disimpan'}) {
  return showInfoDialog(
    context,
    title: title,
    message: dialogText(errorMessage(error) ?? 'Aksi belum berhasil. Periksa kembali lalu coba lagi.'),
  );
}
