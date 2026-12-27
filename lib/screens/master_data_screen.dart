import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../providers/providers.dart';
import '../theme/tokens.dart';
import '../utils/formatters.dart';
import '../utils/input_formatters.dart';
import '../widgets/overlays.dart';
import '../widgets/ui.dart';

enum MasterSegmen {
  nelayan('Nelayan'),
  kapal('Kapal'),
  jenisIkan('Jenis Ikan');

  const MasterSegmen(this.label);
  final String label;
}

class MasterDataScreen extends ConsumerStatefulWidget {
  const MasterDataScreen({super.key});

  @override
  ConsumerState<MasterDataScreen> createState() => _MasterDataScreenState();
}

class _MasterDataScreenState extends ConsumerState<MasterDataScreen> {
  MasterSegmen _segmen = MasterSegmen.nelayan;
  bool _togglingDemo = false;

  @override
  Widget build(BuildContext context) {
    final nelayanAsync = ref.watch(nelayanProvider);
    final kapalAsync = ref.watch(kapalProvider);
    final jenisAsync = ref.watch(jenisIkanProvider);
    final lotAsync = ref.watch(lotListProvider);
    final demoModeAsync = ref.watch(demoModeProvider);
    final semua = [nelayanAsync, kapalAsync, jenisAsync, lotAsync];

    Widget body;
    Object? error;
    for (final a in semua) {
      if (a.hasError) {
        error = a.error;
        break;
      }
    }
    if (error != null) {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.tepiHalaman),
        child: ErrorView(
          error: error,
          onRetry: () {
            ref.invalidate(nelayanProvider);
            ref.invalidate(kapalProvider);
            ref.invalidate(jenisIkanProvider);
            ref.invalidate(lotListProvider);
          },
        ),
      );
    } else if (!nelayanAsync.hasValue || !kapalAsync.hasValue || !jenisAsync.hasValue || !lotAsync.hasValue) {
      body = const LoadingView(label: 'Memuat data master...');
    } else {
      body = _buildKonten(
        nelayan: nelayanAsync.requireValue,
        kapal: kapalAsync.requireValue,
        jenis: jenisAsync.requireValue,
        lots: lotAsync.requireValue,
        demoModeAsync: demoModeAsync,
      );
    }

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
                  Text('Data Master', style: AppTextStyles.judulBesar),
                  const SizedBox(height: 2),
                  const Text(
                    'Nelayan, kapal, dan harga awal ikan',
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
            Expanded(child: body),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(active: AppTab.data),
    );
  }

  Widget _buildKonten({
    required List<Nelayan> nelayan,
    required List<Kapal> kapal,
    required List<JenisIkan> jenis,
    required List<LotView> lots,
    required AsyncValue<bool> demoModeAsync,
  }) {
    final lotPerNelayan = <int, int>{};
    final kapalDipakai = <int>{};
    final jenisDipakai = <int, int>{};
    for (final v in lots) {
      final nId = v.lot.nelayanId;
      lotPerNelayan[nId] = (lotPerNelayan[nId] ?? 0) + 1;
      if (v.lot.kapalId != null) kapalDipakai.add(v.lot.kapalId!);
      jenisDipakai[v.lot.jenisIkanId] = (jenisDipakai[v.lot.jenisIkanId] ?? 0) + 1;
    }

    final List<Widget> rows;
    final String catatan;
    switch (_segmen) {
      case MasterSegmen.nelayan:
        rows = [
          for (final n in nelayan)
            _MasterRow(
              key: ValueKey('master-row-nelayan-${n.id}'),
              semanticLabel: 'Ubah data nelayan ${n.nama}',
              onTap: () => _bukaForm(segmen: MasterSegmen.nelayan, nelayan: n),
              leading: InitialAvatar(nama: n.nama, index: (n.id ?? 1) - 1, size: 44),
              title: n.nama,
              subtitle: '${(n.alamat ?? '').trim().isEmpty ? 'Alamat belum diisi' : n.alamat!.trim()}, ${lotPerNelayan[n.id] ?? 0} lot',
            ),
        ];
        catatan = 'Ketuk baris nelayan untuk mengubah data. Kapal hanya dapat dipilih untuk nelayan pemiliknya pada formulir lot.';
      case MasterSegmen.kapal:
        final namaNelayan = {for (final n in nelayan) n.id: n.nama};
        rows = [
          for (final k in kapal)
            _MasterRow(
              key: ValueKey('master-row-kapal-${k.id}'),
              semanticLabel: 'Ubah data kapal ${k.nama}',
              onTap: () => _bukaForm(segmen: MasterSegmen.kapal, kapal: k),
              leading: InitialAvatar(
                nama: k.nama,
                index: (k.id ?? 1) - 1,
                size: 44,
                icon: Icons.directions_boat_outlined,
              ),
              title: k.nama,
              subtitle: '${namaNelayan[k.nelayanId] ?? 'Pemilik tidak ditemukan'}${(k.nomorLambung ?? '').trim().isEmpty ? '' : ' \u00B7 ${k.nomorLambung!.trim()}'}',
            ),
        ];
        catatan = 'Ketuk baris kapal untuk mengubah data. Pemilik kapal tidak dapat diubah bila kapal sudah dipakai lot.';
      case MasterSegmen.jenisIkan:
        rows = [
          for (final j in jenis)
            _MasterRow(
              key: ValueKey('master-row-jenis-${j.id}'),
              semanticLabel: 'Ubah jenis ikan ${j.nama}',
              onTap: () => _bukaForm(segmen: MasterSegmen.jenisIkan, jenis: j),
              leading: InitialAvatar(nama: j.nama, index: (j.id ?? 1) - 1, size: 44),
              title: j.nama,
              subtitle: 'Harga awal per kg',
              trailing: Padding(
                padding: const EdgeInsets.only(top: 11),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formatRupiah(j.hargaAwalPerKg),
                      style: const TextStyle(
                        fontSize: AppFontSizes.judulKartu,
                        fontWeight: FontWeight.w600,
                        color: AppColors.teksUtama,
                        height: 1.25,
                        fontFeatures: AppTextStyles.tabular,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.chevron_right_rounded, size: 17, color: AppColors.teksTersier),
                  ],
                ),
              ),
            ),
        ];
        catatan = 'Ketuk baris jenis ikan untuk mengubah nama atau harga awal. Harga baru berlaku untuk lot baru; lot lama tetap memakai snapshot harga awal.';
    }

    final labelTambah = 'Tambah ${_segmen == MasterSegmen.jenisIkan ? 'Jenis Ikan' : _segmen.label}';
    final kosong = switch (_segmen) {
      MasterSegmen.nelayan => 'Belum ada nelayan. Nelayan dipakai sebagai pemilik lot dan kapal pada formulir. Tambahkan nelayan pertama lewat Tambah Nelayan di bawah.',
      MasterSegmen.kapal => 'Belum ada kapal. Kapal terdaftar dapat dipilih pada formulir lot sesuai pemiliknya. Tambahkan kapal pertama lewat Tambah Kapal di bawah.',
      MasterSegmen.jenisIkan => 'Belum ada jenis ikan. Jenis ikan menentukan nama dan harga awal per kg pada lot baru. Tambahkan jenis ikan pertama lewat Tambah Jenis Ikan di bawah.',
    };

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
          _ModeDemoSection(
            enabled: demoModeAsync.value,
            busy: _togglingDemo || demoModeAsync.isLoading,
            hasError: demoModeAsync.hasError,
            onChanged: _onModeDemoChanged,
          ),
          const SizedBox(height: AppSpacing.sp3),
          AppSegmentControl<MasterSegmen>(
            items: MasterSegmen.values,
            selected: _segmen,
            onChanged: (s) => setState(() => _segmen = s),
            keyFor: (s) => ValueKey('master-segmen-${s.name}'),
            labelFor: (s) => s.label,
            semanticLabel: 'Kategori data master',
          ),
          const SizedBox(height: AppSpacing.sp3),
          AppCard(
            clip: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (rows.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.sp4),
                    child: Text(
                      kosong,
                      key: const ValueKey('master-kosong'),
                      style: AppTextStyles.keterangan,
                    ),
                  )
                else
                  for (var i = 0; i < rows.length; i++) ...[
                    if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.pemisah),
                    rows[i],
                  ],
                const Divider(height: 1, thickness: 1, color: AppColors.pemisah),
                CardActionRow(
                  key: const ValueKey('master-tambah'),
                  label: labelTambah,
                  semanticLabel: labelTambah,
                  minHeight: 52,
                  onTap: () => _bukaForm(segmen: _segmen),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sp3),
          Text(
            catatan,
            style: const TextStyle(
              fontSize: AppFontSizes.keterangan,
              fontWeight: FontWeight.w400,
              color: AppColors.teksSekunder,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onModeDemoChanged(bool enabled) async {
    if (_togglingDemo) return;
    if (!enabled) {
      final lanjut = await showConfirmDialog(
        context,
        title: 'Matikan Mode Demo?',
        message: dialogText(
          'Data contoh Mode Demo akan dihapus, termasuk penawaran dan hasilnya; data master contoh yang masih dipakai data pengguna dipertahankan. '
          'Data buatan pengguna tetap disimpan.',
        ),
        confirmLabel: 'Matikan Mode Demo',
        destructive: true,
        confirmKey: const ValueKey('mode-demo-confirm'),
        cancelKey: const ValueKey('mode-demo-cancel'),
      );
      if (!lanjut || !mounted) return;
    }
    setState(() => _togglingDemo = true);
    try {
      await ref.read(demoModeProvider.notifier).setEnabled(enabled);
    } catch (error) {
      if (mounted) {
        await showErrorDialog(
          context,
          error,
          title: enabled ? 'Mode Demo belum dapat dinyalakan' : 'Mode Demo belum dapat dimatikan',
        );
      }
    } finally {
      if (mounted) setState(() => _togglingDemo = false);
    }
  }

  Future<void> _bukaForm({
    required MasterSegmen segmen,
    Nelayan? nelayan,
    Kapal? kapal,
    JenisIkan? jenis,
  }) async {
    final nelayanList = ref.read(nelayanProvider).value ?? const <Nelayan>[];
    final lots = ref.read(lotListProvider).value ?? const <LotView>[];
    final kapalDipakai = kapal == null ? false : lots.any((v) => v.lot.kapalId == kapal.id);
    await showAppSheet<void>(
      context,
      builder: (_) => _MasterFormSheet(
        segmen: segmen,
        nelayan: nelayan,
        kapal: kapal,
        jenis: jenis,
        nelayanList: nelayanList,
        kapalDipakaiLot: kapalDipakai,
      ),
    );
  }
}

class _ModeDemoSection extends StatelessWidget {
  const _ModeDemoSection({
    required this.enabled,
    required this.busy,
    required this.hasError,
    required this.onChanged,
  });

  final bool? enabled;
  final bool busy;
  final bool hasError;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final aktif = enabled == true;
    final status = enabled == null ? (hasError ? 'Tidak tersedia' : 'Memuat...') : (aktif ? 'Menyala' : 'Mati');
    final dapatDiubah = enabled != null && !busy;
    return AppCard(
      key: const ValueKey('mode-demo-section'),
      padding: const EdgeInsets.all(AppSpacing.sp4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Text(
                  'Mode Demo',
                  key: ValueKey('mode-demo-title'),
                  style: TextStyle(
                    fontSize: AppFontSizes.judulKartu,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                    color: AppColors.teksUtama,
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sp2),
              Semantics(
                container: true,
                excludeSemantics: true,
                label: 'Mode Demo',
                value: status,
                toggled: aktif,
                enabled: dapatDiubah,
                hint: aktif ? 'Matikan Mode Demo' : 'Nyalakan Mode Demo',
                onTap: dapatDiubah ? () => onChanged(!aktif) : null,
                child: AppFocusRing(
                  enabled: dapatDiubah,
                  onActivate: () => onChanged(!aktif),
                  radius: AppSizes.radiusPil,
                  child: ExcludeFocus(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: AppSizes.sentuhMin,
                        minHeight: AppSizes.sentuhMin,
                      ),
                      child: SizedBox(
                        height: AppSizes.sentuhMin,
                        child: Switch(
                          key: const ValueKey('mode-demo-switch'),
                          value: aktif,
                          onChanged: dapatDiubah ? onChanged : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sp1),
          Text(
            status,
            key: const ValueKey('mode-demo-status'),
            style: TextStyle(
              fontSize: AppFontSizes.label,
              fontWeight: FontWeight.w600,
              color: aktif ? AppColors.biruTeks : AppColors.teksSekunder,
              height: 1.3,
            ),
          ),
          const SizedBox(height: AppSpacing.sp1),
          const Text(
            'Saat menyala, data contoh dimuat dan masuk statistik. Saat dimatikan, data contoh dihapus dan data buatan pengguna tetap disimpan.',
            key: ValueKey('mode-demo-desc'),
            style: TextStyle(
              fontSize: AppFontSizes.keterangan,
              fontWeight: FontWeight.w400,
              color: AppColors.teksSekunder,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _MasterRow extends StatelessWidget {
  const _MasterRow({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
    this.semanticLabel,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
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
            splashColor: AppColors.biruUtama.withValues(alpha: 0.07),
            highlightColor: Colors.black.withValues(alpha: 0.035),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 76),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.insetKartu, vertical: AppSpacing.sp3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  leading,
                  const SizedBox(width: AppSpacing.sp3),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 11),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SelectableText(
                            title,
                            onTap: onTap,
                            style: const TextStyle(
                              fontSize: AppFontSizes.judulKartu,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                              color: AppColors.teksUtama,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 2),
                          SelectableText(
                            subtitle,
                            onTap: onTap,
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
                  const SizedBox(width: AppSpacing.sp2),
                  trailing ??
                      const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Icon(Icons.chevron_right_rounded, size: 17, color: AppColors.teksTersier),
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

class _MasterFormSheet extends ConsumerStatefulWidget {
  const _MasterFormSheet({
    required this.segmen,
    required this.nelayanList,
    this.nelayan,
    this.kapal,
    this.jenis,
    required this.kapalDipakaiLot,
  });

  final MasterSegmen segmen;
  final Nelayan? nelayan;
  final Kapal? kapal;
  final JenisIkan? jenis;
  final List<Nelayan> nelayanList;
  final bool kapalDipakaiLot;

  @override
  ConsumerState<_MasterFormSheet> createState() => _MasterFormSheetState();
}

class _MasterFormSheetState extends ConsumerState<_MasterFormSheet> {
  late final TextEditingController _nama;
  late final TextEditingController _telepon;
  late final TextEditingController _alamat;
  late final TextEditingController _nomorLambung;
  late final TextEditingController _harga;
  int? _pemilikId;

  String? _errNama;
  String? _errNomor;
  String? _errPemilik;
  String? _errHarga;
  bool _saving = false;
  bool _deleting = false;

  bool get _modeUbah =>
      widget.nelayan != null || widget.kapal != null || widget.jenis != null;

  Nelayan? get _pemilikTerpilih {
    if (_pemilikId == null) return null;
    for (final n in widget.nelayanList) {
      if (n.id == _pemilikId) return n;
    }
    return null;
  }

  String get _judul {
    switch (widget.segmen) {
      case MasterSegmen.nelayan:
        return _modeUbah ? 'Ubah Nelayan' : 'Tambah Nelayan';
      case MasterSegmen.kapal:
        return _modeUbah ? 'Ubah Kapal' : 'Tambah Kapal';
      case MasterSegmen.jenisIkan:
        return _modeUbah ? 'Ubah Jenis Ikan' : 'Tambah Jenis Ikan';
    }
  }

  @override
  void initState() {
    super.initState();
    _nama = TextEditingController(
      text: widget.nelayan?.nama ?? widget.kapal?.nama ?? widget.jenis?.nama ?? '',
    );
    _telepon = TextEditingController(text: widget.nelayan?.telepon ?? '');
    _alamat = TextEditingController(text: widget.nelayan?.alamat ?? '');
    _nomorLambung = TextEditingController(text: widget.kapal?.nomorLambung ?? '');
    _harga = TextEditingController(
      text: widget.jenis == null ? '' : formatAngka(widget.jenis!.hargaAwalPerKg),
    );
    _pemilikId = widget.kapal?.nelayanId;
  }

  @override
  void dispose() {
    _nama.dispose();
    _telepon.dispose();
    _alamat.dispose();
    _nomorLambung.dispose();
    _harga.dispose();
    super.dispose();
  }

  Future<void> _pilihPemilik() async {
    if (widget.nelayanList.isEmpty) {
      await showInfoDialog(
        context,
        title: 'Belum ada nelayan',
        message: dialogText('Tambahkan nelayan terlebih dahulu sebelum mencatat kapal.'),
      );
      return;
    }
    final current = _pemilikId;
    final dipilih = await showAppSheet<int>(
      context,
      builder: (sheetContext) => AppSheetShell(
        title: 'Pilih Nelayan Pemilik',
        subtitle: 'Kapal hanya dapat dimiliki satu nelayan.',
        child: PickerOptionList(
          children: [
            for (final n in widget.nelayanList)
              PickerOptionTile(
                key: ValueKey('pick-pemilik-${n.id}'),
                title: n.nama,
                subtitle: n.alamat,
                selected: n.id == current,
                onTap: () => Navigator.of(sheetContext).pop(n.id),
              ),
          ],
        ),
      ),
    );
    if (dipilih == null || !mounted) return;
    setState(() {
      _pemilikId = dipilih;
      _errPemilik = null;
    });
  }

  bool _validasi() {
    String? errNama;
    String? errNomor;
    String? errPemilik;
    String? errHarga;
    final nama = _nama.text.trim();
    switch (widget.segmen) {
      case MasterSegmen.nelayan:
        if (nama.isEmpty) {
          errNama = 'Nama nelayan masih kosong. Isi nama nelayan, contoh: Budi Santoso.';
        } else if (nama.length > 60) {
          errNama = 'Nama nelayan terlalu panjang. Gunakan maksimal 60 karakter.';
        }
      case MasterSegmen.kapal:
        if (nama.isEmpty) {
          errNama = 'Nama kapal masih kosong. Isi nama kapal, contoh: KM Sinar Bahari.';
        } else if (nama.length > 80) {
          errNama = 'Nama kapal terlalu panjang. Gunakan maksimal 80 karakter.';
        }
        if (_nomorLambung.text.trim().length > 40) {
          errNomor = 'Nomor lambung terlalu panjang. Gunakan maksimal 40 karakter.';
        }
        if (_pemilikId == null) errPemilik = 'Nelayan pemilik belum dipilih. Pilih nelayan pemilik kapal terlebih dahulu.';
      case MasterSegmen.jenisIkan:
        if (nama.isEmpty) {
          errNama = 'Nama jenis ikan masih kosong. Isi nama jenis ikan, contoh: Tongkol.';
        } else if (nama.length > 40) {
          errNama = 'Nama jenis ikan terlalu panjang. Gunakan maksimal 40 karakter.';
        }
        final harga = parseHarga(_harga.text);
        if (harga == null || harga <= 0) errHarga = 'Harga awal per kg masih kosong atau nol. Isi harga di atas 0, contoh: 20.000.';
    }
    setState(() {
      _errNama = errNama;
      _errNomor = errNomor;
      _errPemilik = errPemilik;
      _errHarga = errHarga;
    });
    return errNama == null && errNomor == null && errPemilik == null && errHarga == null;
  }

  Future<void> _simpan() async {
    if (_saving || _deleting) return;
    if (!_validasi()) return;
    setState(() => _saving = true);
    final repo = ref.read(repositoryProvider);
    try {
      switch (widget.segmen) {
        case MasterSegmen.nelayan:
          if (_modeUbah) {
            await repo.ubahNelayan(
              widget.nelayan!.id!,
              nama: _nama.text,
              telepon: _telepon.text,
              alamat: _alamat.text,
            );
          } else {
            await repo.tambahNelayan(
              nama: _nama.text,
              telepon: _telepon.text,
              alamat: _alamat.text,
            );
          }
        case MasterSegmen.kapal:
          if (_modeUbah) {
            await repo.ubahKapal(
              widget.kapal!.id!,
              nelayanId: _pemilikId!,
              nama: _nama.text,
              nomorLambung: _nomorLambung.text,
            );
          } else {
            await repo.tambahKapal(
              nelayanId: _pemilikId!,
              nama: _nama.text,
              nomorLambung: _nomorLambung.text,
            );
          }
        case MasterSegmen.jenisIkan:
          final harga = parseHarga(_harga.text)!;
          if (_modeUbah) {
            await repo.ubahJenisIkan(widget.jenis!.id!, nama: _nama.text, hargaAwalPerKg: harga);
          } else {
            await repo.tambahJenisIkan(nama: _nama.text, hargaAwalPerKg: harga);
          }
      }
      ref.read(dataRevisionProvider.notifier).bump();
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      final msg = errorMessage(error);
      if (msg != null && msg.contains('sudah terdaftar')) {
        setState(() => _errNama = msg);
      } else if (msg != null && msg.contains('tidak dapat diubah')) {
        await showInfoDialog(context, title: 'Perubahan ditolak', message: dialogText(msg));
      } else {
        await showErrorDialog(context, error);
      }
    }
  }

  Future<void> _hapus() async {
    if (_saving || _deleting) return;
    final label = widget.segmen == MasterSegmen.jenisIkan ? 'jenis ikan' : widget.segmen.label.toLowerCase();
    final labelJudul = 'Hapus ${widget.segmen.label}';
    final nama = _nama.text.trim();
    final yakin = await showConfirmDialog(
      context,
      title: '$labelJudul?',
      message: dialogText('Data $label "$nama" akan dihapus permanen dan tidak dapat dikembalikan.'),
      confirmLabel: labelJudul,
      destructive: true,
      confirmKey: const ValueKey('dialog-hapus-master'),
    );
    if (!yakin || !mounted) return;
    setState(() => _deleting = true);
    final repo = ref.read(repositoryProvider);
    try {
      switch (widget.segmen) {
        case MasterSegmen.nelayan:
          await repo.hapusNelayan(widget.nelayan!.id!);
        case MasterSegmen.kapal:
          await repo.hapusKapal(widget.kapal!.id!);
        case MasterSegmen.jenisIkan:
          await repo.hapusJenisIkan(widget.jenis!.id!);
      }
      ref.read(dataRevisionProvider.notifier).bump();
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _deleting = false);
      await showInfoDialog(
        context,
        title: 'Belum dapat dihapus',
        message: dialogText(errorMessage(error) ?? 'Data tidak dapat dihapus karena masih berhubungan dengan data lain.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isi = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.sp5, AppSpacing.sp4, AppSpacing.sp5, AppSpacing.sp4),
      child: _buildFields(context),
    );
    return AppSheetShell(
      title: _judul,
      subtitle: _subtitle,
      footer: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.pemisah, width: 1)),
        ),
        padding: const EdgeInsets.fromLTRB(AppSpacing.sp5, AppSpacing.sp3, AppSpacing.sp5, AppSpacing.sp4),
        child: Row(
          children: [
            if (_modeUbah) ...[
              TextActionButton(
                key: const ValueKey('master-sheet-hapus'),
                label: 'Hapus ${widget.segmen.label}',
                padding: EdgeInsets.zero,
                color: AppColors.merahTeks,
                onPressed: _saving || _deleting ? null : _hapus,
              ),
              const SizedBox(width: AppSpacing.sp3),
            ],
            Expanded(
              flex: _modeUbah ? 1 : 99,
              child: PrimaryButton(
                key: const ValueKey('master-sheet-simpan'),
                label: _modeUbah ? 'Simpan Perubahan' : 'Simpan ${widget.segmen.label}',
                busy: _saving,
                onPressed: _saving || _deleting ? null : _simpan,
              ),
            ),
          ],
        ),
      ),
      child: isi,
    );
  }

  String? get _subtitle {
    switch (widget.segmen) {
      case MasterSegmen.nelayan:
        return 'Nama boleh sama dengan nelayan lain.';
      case MasterSegmen.kapal:
        return 'Kapal dimiliki satu nelayan. Nomor lambung opsional.';
      case MasterSegmen.jenisIkan:
        return 'Nama unik tanpa membedakan huruf besar dan kecil.';
    }
  }

  Widget _buildFields(BuildContext context) {
    switch (widget.segmen) {
      case MasterSegmen.nelayan:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppFormField(
              key: const ValueKey('master-nelayan-nama'),
              label: 'Nama nelayan',
              controller: _nama,
              hintText: 'Contoh: Budi Santoso',
              errorText: _errNama,
              inputFormatters: const [BatasKarakterFormatter(60)],
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_errNama != null) setState(() => _errNama = null);
              },
              semanticLabel: 'Nama nelayan',
            ),
            const SizedBox(height: AppSpacing.sp3),
            AppFormField(
              key: const ValueKey('master-nelayan-telepon'),
              label: 'Nomor telepon (opsional)',
              controller: _telepon,
              hintText: 'Contoh: 0812 3456 7890',
              keyboardType: TextInputType.phone,
              inputFormatters: const [BatasKarakterFormatter(24)],
              textInputAction: TextInputAction.next,
              semanticLabel: 'Nomor telepon nelayan opsional',
            ),
            const SizedBox(height: AppSpacing.sp3),
            AppFormField(
              key: const ValueKey('master-nelayan-alamat'),
              label: 'Alamat (opsional)',
              controller: _alamat,
              hintText: 'Contoh: Kedonganan',
              maxLines: null,
              minLines: 1,
              minHeight: 48,
              maxHeight: 96,
              inputFormatters: const [BatasKarakterFormatter(120)],
              semanticLabel: 'Alamat nelayan opsional',
            ),
          ],
        );
      case MasterSegmen.kapal:
        final pemilik = _pemilikTerpilih;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppFormField(
              key: const ValueKey('master-kapal-nama'),
              label: 'Nama kapal',
              controller: _nama,
              hintText: 'Contoh: KM Sinar Bahari',
              errorText: _errNama,
              inputFormatters: const [BatasKarakterFormatter(80)],
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_errNama != null) setState(() => _errNama = null);
              },
              semanticLabel: 'Nama kapal',
            ),
            const SizedBox(height: AppSpacing.sp3),
            AppFormField(
              key: const ValueKey('master-kapal-nomor'),
              label: 'Nomor lambung (opsional)',
              controller: _nomorLambung,
              hintText: 'Contoh: BL 102',
              errorText: _errNomor,
              inputFormatters: const [BatasKarakterFormatter(40)],
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (_errNomor != null) setState(() => _errNomor = null);
              },
              semanticLabel: 'Nomor lambung kapal opsional',
            ),
            const SizedBox(height: AppSpacing.sp3),
            if (widget.kapalDipakaiLot && widget.kapal != null) ...[
              const Text(
                'Nelayan pemilik',
                style: TextStyle(
                  fontSize: AppFontSizes.label,
                  fontWeight: FontWeight.w600,
                  color: AppColors.teksSekunder,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: AppSpacing.sp1),
              TapFieldBox(
                key: const ValueKey('master-kapal-pemilik-terkunci'),
                value: pemilik?.nama ?? 'Pemilik tidak ditemukan',
                icon: Icons.lock_outline_rounded,
              ),
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.sp1),
                child: Text(
                  'Pemilik tidak dapat diubah karena kapal sudah dipakai lot.',
                  style: TextStyle(
                    fontSize: AppFontSizes.keterangan,
                    fontWeight: FontWeight.w500,
                    color: AppColors.teksSekunder,
                    height: 1.3,
                  ),
                ),
              ),
            ] else
              Container(
                decoration: BoxDecoration(
                  color: AppColors.permukaanInset,
                  borderRadius: BorderRadius.circular(AppSizes.radiusField),
                  border: Border.all(color: AppColors.garisField, width: 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: PickerRow(
                  key: const ValueKey('master-kapal-pemilik'),
                  label: 'Nelayan pemilik',
                  value: pemilik?.nama ?? 'Pilih nelayan',
                  helper: 'Hanya kapal milik nelayan terpilih yang dapat dipakai pada lot.',
                  errorText: _errPemilik,
                  onTap: _pilihPemilik,
                  semanticLabel: 'Nelayan pemilik: ${pemilik?.nama ?? 'belum dipilih'}',
                ),
              ),
          ],
        );
      case MasterSegmen.jenisIkan:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppFormField(
              key: const ValueKey('master-jenis-nama'),
              label: 'Nama jenis ikan',
              controller: _nama,
              hintText: 'Contoh: Tongkol',
              errorText: _errNama,
              inputFormatters: const [BatasKarakterFormatter(40)],
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_errNama != null) setState(() => _errNama = null);
              },
              semanticLabel: 'Nama jenis ikan',
            ),
            const SizedBox(height: AppSpacing.sp3),
            AppFormField(
              key: const ValueKey('master-jenis-harga'),
              label: 'Harga awal per kg (Rp)',
              controller: _harga,
              hintText: 'Contoh: 20.000',
              errorText: _errHarga,
              helperText: 'Harga awal disimpan sebagai rupiah bulat dan menjadi snapshot lot baru.',
              keyboardType: TextInputType.number,
              inputFormatters: const [RibuanInputFormatter(maksDigit: 12)],
              textInputAction: TextInputAction.done,
              suffix: const Padding(
                padding: EdgeInsets.only(right: AppSpacing.sp4),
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
                if (_errHarga != null) setState(() => _errHarga = null);
              },
              semanticLabel: 'Harga awal per kilogram',
            ),
          ],
        );
    }
  }
}
