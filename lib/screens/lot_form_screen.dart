import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/models.dart';
import '../providers/providers.dart';
import '../theme/tokens.dart';
import '../utils/formatters.dart';
import '../utils/input_formatters.dart';
import '../widgets/overlays.dart';
import '../widgets/ui.dart';
import 'route_error_screen.dart';

class LotFormScreen extends ConsumerWidget {
  const LotFormScreen({super.key, this.rawId});

  /// Query parameter `id` untuk mode ubah; null berarti tambah lot baru.
  final String? rawId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editId = rawId == null ? null : int.tryParse(rawId!);
    if (rawId != null && editId == null) {
      return RouteErrorScreen(
        title: 'Form Lot',
        message: 'Lot "$rawId" tidak ditemukan. Kembali ke Daftar Lot lalu pilih lot dari daftar.',
        onBack: () => context.go('/lot-list'),
      );
    }
    final lotAsync = ref.watch(lotListProvider);
    final nelayanAsync = ref.watch(nelayanProvider);
    final kapalAsync = ref.watch(kapalProvider);
    final jenisAsync = ref.watch(jenisIkanProvider);

    final errors = [lotAsync, nelayanAsync, kapalAsync, jenisAsync];
    for (final a in errors) {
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
                      Expanded(child: Text(editId == null ? 'Catat Lot Baru' : 'Ubah Lot', style: AppTextStyles.judulBesar)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sp6),
                  ErrorView(
                    error: a.error!,
                    onRetry: () {
                      ref.invalidate(lotListProvider);
                      ref.invalidate(nelayanProvider);
                      ref.invalidate(kapalProvider);
                      ref.invalidate(jenisIkanProvider);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      }
    }
    if (!lotAsync.hasValue || !nelayanAsync.hasValue || !kapalAsync.hasValue || !jenisAsync.hasValue) {
      return const Scaffold(
        backgroundColor: AppColors.latar,
        body: SafeArea(child: LoadingView(label: 'Menyiapkan formulir lot...')),
      );
    }

    LotView? existing;
    if (editId != null) {
      for (final v in lotAsync.requireValue) {
        if (v.lot.id == editId) {
          existing = v;
          break;
        }
      }
    }
    if (editId != null && existing == null) {
      return RouteErrorScreen(
        title: 'Ubah Lot',
        message: 'Lot dengan id $editId tidak ditemukan. Kembali ke Daftar Lot lalu pilih lot dari daftar.',
        onBack: () => context.go('/lot-list'),
      );
    }
    if (existing != null && existing.lot.status != LotStatus.siapLelang) {
      final statusSaatIni = statusVisual(existing.lot.status).label;
      final lotId = existing.lot.id;
      return RouteErrorScreen(
        title: 'Ubah Lot',
        message: 'Lot belum dapat diubah karena statusnya $statusSaatIni. Ubah lot hanya untuk lot berstatus Siap Lelang.',
        onBack: () => context.go('/lot-detail/$lotId'),
        backLabel: 'Kembali ke Detail Lot',
      );
    }

    return _LotFormBody(
      key: ValueKey('lot-form-${existing?.lot.id ?? 'baru'}'),
      existing: existing,
      nelayanList: nelayanAsync.requireValue,
      kapalList: kapalAsync.requireValue,
      jenisList: jenisAsync.requireValue,
    );
  }
}

class _LotFormBody extends ConsumerStatefulWidget {
  const _LotFormBody({
    super.key,
    required this.existing,
    required this.nelayanList,
    required this.kapalList,
    required this.jenisList,
  });

  final LotView? existing;
  final List<Nelayan> nelayanList;
  final List<Kapal> kapalList;
  final List<JenisIkan> jenisList;

  @override
  ConsumerState<_LotFormBody> createState() => _LotFormBodyState();
}

class _LotFormBodyState extends ConsumerState<_LotFormBody> {
  late final TextEditingController _berat;
  late final TextEditingController _catatan;
  int? _nelayanId;
  int? _kapalId;
  int? _jenisId;
  late DateTime _tanggalTangkap;

  String? _errNelayan;
  String? _errJenis;
  String? _errBerat;
  String? _errTanggal;
  String? _errCatatan;
  bool _dirty = false;
  bool _saving = false;
  bool _kapalDikosongkan = false;

  bool get _modeUbah => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final lot = widget.existing?.lot;
    _berat = TextEditingController(
      text: lot == null ? '' : formatDecimal(lot.beratKg, maxDecimals: 3, grouping: false),
    );
    _catatan = TextEditingController(text: lot?.catatan ?? '');
    _nelayanId = lot?.nelayanId;
    _kapalId = lot?.kapalId;
    _jenisId = lot?.jenisIkanId;
    _tanggalTangkap = lot == null ? dateOnly(DateTime.now()) : dateOnly(lot.tanggalTangkap);
    _catatan.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _berat.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Nelayan? _nelayanById(int? id) {
    if (id == null) return null;
    for (final n in widget.nelayanList) {
      if (n.id == id) return n;
    }
    return null;
  }

  Kapal? _kapalById(int? id) {
    if (id == null) return null;
    for (final k in widget.kapalList) {
      if (k.id == id) return k;
    }
    return null;
  }

  JenisIkan? _jenisById(int? id) {
    if (id == null) return null;
    for (final j in widget.jenisList) {
      if (j.id == id) return j;
    }
    return null;
  }

  List<Kapal> get _kapalMilikNelayan {
    if (_nelayanId == null) return const [];
    return widget.kapalList.where((k) => k.nelayanId == _nelayanId).toList();
  }

  int get _hargaAwalTampil {
    final jenis = _jenisById(_jenisId);
    if (jenis == null) return 0;
    final existing = widget.existing;
    if (existing != null && existing.lot.jenisIkanId == jenis.id) {
      return existing.lot.hargaAwalPerKgSnapshot;
    }
    return jenis.hargaAwalPerKg;
  }

  void _tandaiKotor() {
    if (!_dirty) _dirty = true;
  }

  Future<void> _pilihNelayan() async {
    if (widget.nelayanList.isEmpty) {
      await showInfoDialog(
        context,
        title: 'Belum ada nelayan',
        message: dialogText('Tambahkan nelayan di tab Data terlebih dahulu, lalu kembali ke formulir lot.'),
      );
      return;
    }
    final current = _nelayanId;
    final dipilih = await showAppSheet<int>(
      context,
      builder: (sheetContext) => AppSheetShell(
        title: 'Pilih Nelayan',
        subtitle: 'Kapal yang dapat dipilih mengikuti nelayan pemiliknya.',
        child: PickerOptionList(
          children: [
            for (final n in widget.nelayanList)
              PickerOptionTile(
                key: ValueKey('pick-nelayan-${n.id}'),
                title: n.nama,
                subtitle: [n.alamat, n.telepon].whereType<String>().where((s) => s.isNotEmpty).join(', ').ifEmptyNull,
                selected: n.id == current,
                onTap: () => Navigator.of(sheetContext).pop(n.id),
              ),
          ],
        ),
      ),
    );
    if (dipilih == null || !mounted) return;
    setState(() {
      final berubah = _nelayanId != dipilih;
      _nelayanId = dipilih;
      _errNelayan = null;
      if (berubah) {
        final kapal = _kapalById(_kapalId);
        if (kapal != null && kapal.nelayanId != dipilih) {
          _kapalId = null;
          _kapalDikosongkan = true;
        } else if (kapal == null) {
          _kapalDikosongkan = false;
        }
      }
      _tandaiKotor();
    });
  }

  Future<void> _pilihKapal() async {
    if (_nelayanId == null) {
      await showInfoDialog(
        context,
        title: 'Pilih nelayan dulu',
        message: dialogText('Daftar kapal mengikuti nelayan pemiliknya. Pilih nelayan terlebih dahulu.'),
      );
      return;
    }
    final daftar = _kapalMilikNelayan;
    final current = _kapalId;
    final dipilih = await showAppSheet<int>(
      context,
      builder: (sheetContext) => AppSheetShell(
        title: 'Pilih Kapal',
        subtitle: 'Hanya kapal milik ${_nelayanById(_nelayanId)?.nama ?? 'nelayan terpilih'}.',
        child: PickerOptionList(
          children: [
            PickerOptionTile(
              key: const ValueKey('pick-kapal-null'),
              title: 'Tanpa kapal terdaftar',
              subtitle: 'Lot tetap tercatat tanpa kapal.',
              selected: current == null,
              onTap: () => Navigator.of(sheetContext).pop(-1),
            ),
            for (final k in daftar)
              PickerOptionTile(
                key: ValueKey('pick-kapal-${k.id}'),
                title: k.nama,
                subtitle: k.nomorLambung,
                selected: k.id == current,
                onTap: () => Navigator.of(sheetContext).pop(k.id),
              ),
          ],
        ),
      ),
    );
    if (dipilih == null || !mounted) return;
    setState(() {
      _kapalId = dipilih == -1 ? null : dipilih;
      _kapalDikosongkan = false;
      _tandaiKotor();
    });
  }

  Future<void> _pilihJenis() async {
    if (widget.jenisList.isEmpty) {
      await showInfoDialog(
        context,
        title: 'Belum ada jenis ikan',
        message: dialogText('Tambahkan jenis ikan beserta harga awal di tab Data terlebih dahulu.'),
      );
      return;
    }
    final current = _jenisId;
    final dipilih = await showAppSheet<int>(
      context,
      builder: (sheetContext) => AppSheetShell(
        title: 'Pilih Jenis Ikan',
        subtitle: 'Harga awal per kg muncul otomatis dari data master.',
        child: PickerOptionList(
          children: [
            for (final j in widget.jenisList)
              PickerOptionTile(
                key: ValueKey('pick-jenis-${j.id}'),
                title: j.nama,
                subtitle: 'Harga awal ${formatRupiah(j.hargaAwalPerKg)} per kg',
                selected: j.id == current,
                onTap: () => Navigator.of(sheetContext).pop(j.id),
              ),
          ],
        ),
      ),
    );
    if (dipilih == null || !mounted) return;
    setState(() {
      _jenisId = dipilih;
      _errJenis = null;
      _tandaiKotor();
    });
  }

  Future<void> _pilihTanggal() async {
    final dipilih = await showDatePicker(
      context: context,
      initialDate: _tanggalTangkap,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Pilih Tanggal Tangkap',
      cancelText: 'Batal',
      confirmText: 'Pilih Tanggal Tangkap',
    );
    if (dipilih == null || !mounted) return;
    setState(() {
      _tanggalTangkap = dateOnly(dipilih);
      _errTanggal = null;
      _tandaiKotor();
    });
  }

  bool _validasi() {
    final errNelayan = _nelayanId == null ? 'Nelayan belum dipilih. Pilih nelayan pada formulir lot terlebih dahulu.' : null;
    final errJenis = _jenisId == null ? 'Jenis ikan belum dipilih. Pilih jenis ikan pada formulir lot terlebih dahulu.' : null;
    final beratTeks = _berat.text.trim();
    final berat = parseBerat(beratTeks);
    String? errBerat;
    if (beratTeks.isEmpty) {
      errBerat = 'Berat masih kosong. Isi berat lot, contoh: 100.';
    } else if (berat == null || berat <= 0) {
      errBerat = 'Berat lot masih kosong atau nol. Isi berat di atas 0 kg, contoh: 100.';
    }
    final catatan = _catatan.text.trim();
    final errCatatan = catatan.length > 120 ? 'Catatan terlalu panjang. Gunakan maksimal 120 karakter.' : null;
    setState(() {
      _errNelayan = errNelayan;
      _errJenis = errJenis;
      _errBerat = errBerat;
      _errTanggal = null;
      _errCatatan = errCatatan;
    });
    return errNelayan == null && errJenis == null && errBerat == null && errCatatan == null;
  }

  Future<void> _simpan() async {
    if (_saving) return;
    if (!_validasi()) return;
    setState(() => _saving = true);
    final data = LotFormData(
      nelayanId: _nelayanId!,
      kapalId: _kapalId,
      jenisIkanId: _jenisId!,
      beratKg: parseBerat(_berat.text)!,
      tanggalTangkap: _tanggalTangkap,
      catatan: _catatan.text.trim().isEmpty ? null : _catatan.text.trim(),
    );
    try {
      final repo = ref.read(repositoryProvider);
      final int id;
      if (_modeUbah) {
        id = widget.existing!.lot.id!;
        await repo.ubahLot(id, data);
      } else {
        id = await repo.tambahLot(data);
      }
      ref.read(dataRevisionProvider.notifier).bump();
      if (!mounted) return;
      _dirty = false;
      if (_modeUbah) {
        final namaJenis = _jenisById(data.jenisIkanId)?.nama ?? 'Lot';
        final tujuan = Uri(
          path: '/lot-list',
          queryParameters: {'pesan': 'Lot $namaJenis ${formatBeratKg(data.beratKg)} berhasil diubah.'},
        ).toString();
        context.go(tujuan);
      } else {
        context.go('/lot-detail/$id');
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      await showErrorDialog(context, error);
    }
  }

  Future<void> _kembali() async {
    if (_saving) return;
    if (_dirty) {
      final buang = await showConfirmDialog(
        context,
        title: 'Buang Perubahan?',
        message: dialogText('Isian formulir lot yang belum disimpan akan hilang.'),
        confirmLabel: 'Buang Perubahan',
        cancelLabel: 'Tetap Mengisi',
        destructive: true,
        confirmKey: const ValueKey('dialog-buang-perubahan'),
      );
      if (!buang || !mounted) return;
    }
    _dirty = false;
    if (_modeUbah) {
      context.go('/lot-detail/${widget.existing!.lot.id}');
    } else {
      context.go('/lot-list');
    }
  }

  @override
  Widget build(BuildContext context) {
    final nelayan = _nelayanById(_nelayanId);
    final kapal = _kapalById(_kapalId);
    final jenis = _jenisById(_jenisId);
    final harga = _hargaAwalTampil;
    final infoHarga = jenis == null
        ? 'Harga awal muncul setelah jenis ikan dipilih.'
        : _modeUbah && widget.existing!.lot.jenisIkanId == jenis.id
            ? 'Harga awal ${jenis.nama}: ${formatRupiah(harga)} per kg (snapshot lot)'
            : 'Harga awal ${jenis.nama}: ${formatRupiah(harga)} per kg';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _kembali();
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
                      key: const ValueKey('lot-form-kembali'),
                      onPressed: _kembali,
                    ),
                    const SizedBox(width: AppSpacing.sp3),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sp2),
                        child: Text(
                          _modeUbah ? 'Ubah Lot' : 'Catat Lot Baru',
                          style: AppTextStyles.judulBesar.copyWith(height: 1),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.tepiHalaman,
                    0,
                    AppSpacing.tepiHalaman,
                    AppSpacing.sp3,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SelectionArea(
                        child: Text(
                          'Satu lot adalah satu hasil tangkapan yang akan dilelang.',
                          style: TextStyle(
                            fontSize: AppFontSizes.label,
                            fontWeight: FontWeight.w500,
                            color: AppColors.teksSekunder,
                            height: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sp3),
                      AppCard(
                        padding: const EdgeInsets.only(top: AppSpacing.sp1, bottom: AppSpacing.sp3),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PickerRow(
                              key: const ValueKey('lot-form-nelayan'),
                              label: 'Nelayan',
                              value: nelayan?.nama ?? 'Pilih nelayan',
                              onTap: _pilihNelayan,
                              errorText: _errNelayan,
                              semanticLabel: 'Nelayan: ${nelayan?.nama ?? 'belum dipilih'}',
                            ),
                            PickerRow(
                              key: const ValueKey('lot-form-kapal'),
                              label: 'Kapal',
                              value: kapal?.nama ?? 'Tanpa kapal terdaftar',
                              helper: _kapalDikosongkan
                                  ? 'Kapal dikosongkan karena nelayan berubah.'
                                  : 'Hanya kapal milik nelayan terpilih.',
                              showDivider: true,
                              onTap: _pilihKapal,
                              semanticLabel:
                                  'Kapal: ${kapal?.nama ?? 'Tanpa kapal terdaftar'}${_kapalDikosongkan ? '. Kapal dikosongkan karena nelayan berubah.' : ''}',
                            ),
                            PickerRow(
                              key: const ValueKey('lot-form-jenis'),
                              label: 'Jenis ikan',
                              value: jenis?.nama ?? 'Pilih jenis ikan',
                              showDivider: true,
                              onTap: _pilihJenis,
                              errorText: _errJenis,
                              semanticLabel: 'Jenis ikan: ${jenis?.nama ?? 'belum dipilih'}',
                            ),
                            Container(
                              key: const ValueKey('lot-form-info-harga'),
                              constraints: const BoxConstraints(minHeight: 44),
                              margin: const EdgeInsets.fromLTRB(
                                AppSpacing.sp4,
                                AppSpacing.sp1,
                                AppSpacing.sp4,
                                0,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sp4,
                                vertical: AppSpacing.sp2,
                              ),
                              decoration: BoxDecoration(
                                color: jenis == null ? AppColors.biruMuda.withValues(alpha: 0.6) : AppColors.biruMuda,
                                borderRadius: BorderRadius.circular(AppSizes.radiusField),
                              ),
                              alignment: Alignment.centerLeft,
                              child: SelectionArea(
                                child: Text(
                                  infoHarga,
                                  style: TextStyle(
                                    fontSize: AppFontSizes.keterangan,
                                    fontWeight: FontWeight.w600,
                                    color: jenis == null ? AppColors.teksSekunder : AppColors.biruDiWash,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sp3),
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.sp4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppFormField(
                              key: const ValueKey('lot-form-berat'),
                              label: 'Berat (kg)',
                              controller: _berat,
                              hintText: 'Contoh: 100',
                              helperText: 'Berat dipakai untuk estimasi harga awal lot.',
                              errorText: _errBerat,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              textInputAction: TextInputAction.next,
                              inputFormatters: const [BeratInputFormatter()],
                              suffix: const Padding(
                                padding: EdgeInsets.only(right: AppSpacing.sp4),
                                child: Text(
                                  'kg',
                                  style: TextStyle(
                                    fontSize: AppFontSizes.keterangan,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.teksSekunder,
                                  ),
                                ),
                              ),
                              contentPadding: const EdgeInsets.fromLTRB(
                                AppSpacing.sp4,
                                12,
                                AppSpacing.sp2,
                                12,
                              ),
                              onChanged: (_) {
                                _tandaiKotor();
                                if (_errBerat != null) setState(() => _errBerat = null);
                              },
                              semanticLabel: 'Berat dalam kilogram',
                            ),
                            const SizedBox(height: AppSpacing.sp3),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Tanggal tangkap',
                                  style: TextStyle(
                                    fontSize: AppFontSizes.label,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.teksSekunder,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sp1),
                                TapFieldBox(
                                  key: const ValueKey('lot-form-tanggal'),
                                  value: formatTanggalField(_tanggalTangkap),
                                  icon: Icons.calendar_month_outlined,
                                  onTap: _pilihTanggal,
                                  semanticLabel: 'Tanggal tangkap ${formatTanggalField(_tanggalTangkap)}',
                                ),
                                if (_errTanggal != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: AppSpacing.sp1),
                                    child: SelectionArea(
                                      child: Text(
                                        _errTanggal!,
                                        style: const TextStyle(
                                          fontSize: AppFontSizes.keterangan,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.merahTeks,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sp3),
                            AppFormField(
                              key: const ValueKey('lot-form-catatan'),
                              label: 'Catatan (opsional)',
                              labelTrailing: Text(
                                '${_catatan.text.length}/120',
                                key: const ValueKey('lot-form-catatan-hitung'),
                                style: const TextStyle(
                                  fontSize: AppFontSizes.keterangan,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.teksSekunder,
                                  fontFeatures: AppTextStyles.tabular,
                                ),
                              ),
                              controller: _catatan,
                              hintText: 'Contoh: Hasil tangkapan pagi',
                              errorText: _errCatatan,
                              minLines: 1,
                              maxLines: null,
                              minHeight: 56,
                              maxHeight: AppSizes.tinggiCatatanMaks,
                              contentPadding: const EdgeInsets.all(AppSpacing.sp4),
                              inputFormatters: const [BatasKarakterFormatter(120)],
                              style: const TextStyle(
                                fontSize: AppFontSizes.isi,
                                fontWeight: FontWeight.w400,
                                letterSpacing: AppFontSizes.trackingBodyMd,
                                color: AppColors.teksIsi,
                                height: 1.35,
                              ),
                              onChanged: (_) {
                                _tandaiKotor();
                                if (_errCatatan != null) setState(() => _errCatatan = null);
                              },
                              semanticLabel: 'Catatan opsional maksimal 120 karakter',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
                    child: Row(
                      children: [
                        SecondaryButton(
                          key: const ValueKey('lot-form-batal'),
                          label: 'Batal',
                          onPressed: _saving ? null : _kembali,
                        ),
                        const SizedBox(width: AppSpacing.sp2),
                        Expanded(
                          child: PrimaryButton(
                            key: const ValueKey('lot-form-simpan'),
                            label: _modeUbah ? 'Simpan Perubahan' : 'Simpan Lot',
                            busy: _saving,
                            onPressed: _saving ? null : _simpan,
                          ),
                        ),
                      ],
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

extension _IfEmptyNull on String {
  String? get ifEmptyNull => isEmpty ? null : this;
}
