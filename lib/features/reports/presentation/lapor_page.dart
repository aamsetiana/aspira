// ============================================================================
// ASPIRA — Formulir Buat Laporan 5 Langkah (Pemilik: @aamsetiana, Issue #4)
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §3.2, §5.1, §5.2, §6.2, §7.1, §12, §13
//
// Adaptif:
// - compact / medium (< 840 px): progres horizontal + kartu langkah tunggal
// - expanded (>= 840 px): panel langkah vertikal di kiri + formulir di kanan
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../services/services.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/widgets.dart';
import 'lapor_controller.dart';
import 'widgets/location_picker_map.dart';

const List<({String title, String subtitle})> _stepMeta = [
  (title: 'Kategori', subtitle: 'Pilih jenis masalah'),
  (title: 'Foto Bukti', subtitle: 'Maksimal 3 foto'),
  (title: 'Lokasi & 50 m', subtitle: 'Titik & cek serupa'),
  (title: 'Deskripsi', subtitle: 'Rincian & patokan'),
  (title: 'Ringkasan', subtitle: 'Periksa lalu kirim'),
];

String _formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  return '${(bytes / 1024).round()} KB';
}

IconData _categoryIcon(ReportCategory category) => switch (category) {
  ReportCategory.jalanRusak => Icons.route_rounded,
  ReportCategory.lampuMati => Icons.lightbulb_outline_rounded,
  ReportCategory.sampah => Icons.delete_outline_rounded,
  ReportCategory.drainase => Icons.water_drop_outlined,
  ReportCategory.fasilitasUmum => Icons.domain_rounded,
  ReportCategory.lainnya => Icons.category_outlined,
};

String _categoryHint(ReportCategory category) => switch (category) {
  ReportCategory.jalanRusak => 'Aspal berlubang, retak, atau mengganggu lalu lintas.',
  ReportCategory.lampuMati => 'Lampu penerangan jalan umum padam atau berkedip.',
  ReportCategory.sampah => 'Tumpukan sampah belum terangkut di fasilitas umum.',
  ReportCategory.drainase => 'Selokan tersumbat, genangan air, atau gorong-gorong rusak.',
  ReportCategory.fasilitasUmum => 'Jembatan kecil, taman, halte, pos ronda, atau sarana warga rusak.',
  ReportCategory.lainnya => 'Masalah lingkungan atau layanan umum lain yang belum tercantum.',
};

class LaporPage extends ConsumerStatefulWidget {
  const LaporPage({super.key});

  @override
  ConsumerState<LaporPage> createState() => _LaporPageState();
}

class _LaporPageState extends ConsumerState<LaporPage> {
  final _kategoriLainnyaCtrl = TextEditingController();
  final _alamatCtrl = TextEditingController();
  final _deskripsiCtrl = TextEditingController();
  final _patokanCtrl = TextEditingController();
  int _syncedAlamatVersion = 0;

  @override
  void dispose() {
    _kategoriLainnyaCtrl.dispose();
    _alamatCtrl.dispose();
    _deskripsiCtrl.dispose();
    _patokanCtrl.dispose();
    super.dispose();
  }

  void _syncControllers(LaporFormState? prev, LaporFormState next) {
    if (next.alamatVersion != _syncedAlamatVersion) {
      _syncedAlamatVersion = next.alamatVersion;
      if (_alamatCtrl.text != next.alamat) {
        _alamatCtrl.value = TextEditingValue(
          text: next.alamat,
          selection: TextSelection.collapsed(offset: next.alamat.length),
        );
      }
    }
    if (next.kategori != ReportCategory.lainnya &&
        _kategoriLainnyaCtrl.text.isNotEmpty) {
      _kategoriLainnyaCtrl.clear();
    }
    if (prev != null &&
        prev.savedReport != null &&
        next.savedReport == null &&
        next.currentStep == 0) {
      _kategoriLainnyaCtrl.clear();
      _alamatCtrl.clear();
      _deskripsiCtrl.clear();
      _patokanCtrl.clear();
      _syncedAlamatVersion = next.alamatVersion;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<LaporFormState>(laporControllerProvider, _syncControllers);

    final state = ref.watch(laporControllerProvider);
    final controller = ref.read(laporControllerProvider.notifier);
    final supportsDirectCamera =
        ref.watch(cameraServiceProvider).supportsDirectCamera;
    final tokens = AspiraThemeTokens.of(context);

    final content = state.hasFailedPhotos
        ? _PartialPhotoRecoveryCard(
            state: state,
            onRetry: controller.retryFailedPhotos,
            onOpenDetail: () =>
                context.go(Routes.detailLaporan(state.savedReport!.id)),
          )
        : state.isFullySubmitted
            ? _SubmissionSuccessCard(
                report: state.savedReport!,
                onOpenDetail: () =>
                    context.go(Routes.detailLaporan(state.savedReport!.id)),
                onCreateAnother: controller.reset,
              )
            : _ActiveStepCard(
                state: state,
                controller: controller,
                supportsDirectCamera: supportsDirectCamera,
                kategoriLainnyaController: _kategoriLainnyaCtrl,
                alamatController: _alamatCtrl,
                deskripsiController: _deskripsiCtrl,
                patokanController: _patokanCtrl,
              );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AspiraAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: ResponsiveBuilder(
            builder: (context, size) {
              if (size.isExpanded) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 280,
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Buat Laporan',
                                style: TextStyle(
                                  color: tokens.textPrimary,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                state.isFullySubmitted
                                    ? 'Laporan berhasil dikirim'
                                    : 'Langkah ${state.currentStep + 1} dari $kLaporTotalSteps',
                                style: TextStyle(
                                  color: tokens.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 16),
                              _VerticalStepperPanel(
                                state: state,
                                onSelectStep: controller.goToStep,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(bottom: 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              content,
                              if (state.savedReport == null) ...[
                                const SizedBox(height: 16),
                                _StepActionBar(
                                  state: state,
                                  controller: controller,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              final hPad = size.isMedium ? 32.0 : 16.0;
              final bPad = size.isCompact ? 116.0 : 32.0;

              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(hPad, 12, hPad, bPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Buat Laporan',
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (state.savedReport == null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.accentContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Langkah ${state.currentStep + 1} / $kLaporTotalSteps',
                              style: TextStyle(
                                color: tokens.onAccentContainer,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _HorizontalStepBar(
                      state: state,
                      onSelectStep: controller.goToStep,
                    ),
                    const SizedBox(height: 16),
                    content,
                    if (state.savedReport == null) ...[
                      const SizedBox(height: 16),
                      _StepActionBar(state: state, controller: controller),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _HorizontalStepBar extends StatelessWidget {
  const _HorizontalStepBar({
    required this.state,
    required this.onSelectStep,
  });

  final LaporFormState state;
  final void Function(int step) onSelectStep;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final progress =
        state.isFullySubmitted ? 1.0 : (state.currentStep + 1) / kLaporTotalSteps;

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: progress),
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 6,
              backgroundColor: tokens.glassStrong,
              valueColor: AlwaysStoppedAnimation<Color>(tokens.accent),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < kLaporTotalSteps; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: _StepMiniChip(
                  index: i,
                  label: _stepMeta[i].title,
                  isActive: i == state.currentStep && !state.isFullySubmitted,
                  isDone: state.isStepCompleted(i),
                  onTap: () => onSelectStep(i),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _StepMiniChip extends StatelessWidget {
  const _StepMiniChip({
    required this.index,
    required this.label,
    required this.isActive,
    required this.isDone,
    required this.onTap,
  });

  final int index;
  final String label;
  final bool isActive;
  final bool isDone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final bg = isActive
        ? tokens.accent
        : isDone
            ? tokens.accentContainer
            : tokens.glass;
    final fg = isActive
        ? tokens.onAccent
        : isDone
            ? tokens.onAccentContainer
            : tokens.textMuted;

    return Semantics(
      button: true,
      label: 'Langkah ${index + 1}: $label',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive ? Colors.transparent : tokens.glassBorder,
            ),
          ),
          child: isDone && !isActive
              ? Icon(Icons.check_rounded, size: 16, color: fg)
              : Text(
                  '${index + 1}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
        ),
      ),
    );
  }
}

class _VerticalStepperPanel extends StatelessWidget {
  const _VerticalStepperPanel({
    required this.state,
    required this.onSelectStep,
  });

  final LaporFormState state;
  final void Function(int step) onSelectStep;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return AspiraGlassCard(
      padding: const EdgeInsets.all(12),
      borderRadius: 24,
      child: Column(
        children: [
          for (var i = 0; i < kLaporTotalSteps; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            _VerticalStepItem(
              index: i,
              title: _stepMeta[i].title,
              subtitle: _stepMeta[i].subtitle,
              isActive: i == state.currentStep && !state.isFullySubmitted,
              isDone: state.isStepCompleted(i),
              onTap: () => onSelectStep(i),
              tokens: tokens,
            ),
          ],
        ],
      ),
    );
  }
}

class _VerticalStepItem extends StatelessWidget {
  const _VerticalStepItem({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.isActive,
    required this.isDone,
    required this.onTap,
    required this.tokens,
  });

  final int index;
  final String title;
  final String subtitle;
  final bool isActive;
  final bool isDone;
  final VoidCallback onTap;
  final AspiraThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final badgeBg = isActive
        ? tokens.accent
        : isDone
            ? tokens.accentContainer
            : tokens.glassStrong;
    final badgeFg = isActive
        ? tokens.onAccent
        : isDone
            ? tokens.onAccentContainer
            : tokens.textMuted;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? tokens.glassRose : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive
                ? tokens.accent.withValues(alpha: 0.35)
                : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: badgeBg,
                shape: BoxShape.circle,
              ),
              child: isDone && !isActive
                  ? Icon(Icons.check_rounded, size: 16, color: badgeFg)
                  : Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: badgeFg,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 14,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: tokens.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveStepCard extends StatelessWidget {
  const _ActiveStepCard({
    required this.state,
    required this.controller,
    required this.supportsDirectCamera,
    required this.kategoriLainnyaController,
    required this.alamatController,
    required this.deskripsiController,
    required this.patokanController,
  });

  final LaporFormState state;
  final LaporController controller;
  final bool supportsDirectCamera;
  final TextEditingController kategoriLainnyaController;
  final TextEditingController alamatController;
  final TextEditingController deskripsiController;
  final TextEditingController patokanController;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final meta = _stepMeta[state.currentStep];

    return AspiraGlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            meta.title,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            meta.subtitle,
            style: TextStyle(color: tokens.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 18),
          switch (state.currentStep) {
            0 => _StepKategori(
                selected: state.kategori,
                onSelect: controller.selectCategory,
                kategoriLainnyaController: kategoriLainnyaController,
                onKategoriLainnyaChanged: controller.updateKategoriLainnya,
              ),
            1 => _StepFoto(
                state: state,
                controller: controller,
                supportsDirectCamera: supportsDirectCamera,
              ),
            2 => _StepLokasi(
                state: state,
                controller: controller,
                alamatController: alamatController,
              ),
            3 => _StepDeskripsi(
                state: state,
                controller: controller,
                deskripsiController: deskripsiController,
                patokanController: patokanController,
              ),
            _ => _StepRingkasan(
                state: state,
                controller: controller,
              ),
          },
        ],
      ),
    );
  }
}

class _StepKategori extends StatelessWidget {
  const _StepKategori({
    required this.selected,
    required this.onSelect,
    required this.kategoriLainnyaController,
    required this.onKategoriLainnyaChanged,
  });

  final ReportCategory? selected;
  final void Function(ReportCategory) onSelect;
  final TextEditingController kategoriLainnyaController;
  final ValueChanged<String> onKategoriLainnyaChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final category in ReportCategory.values) ...[
          if (category != ReportCategory.values.first)
            const SizedBox(height: 12),
          AspiraGlassCard(
            roseTint: selected == category,
            strong: selected != category,
            borderRadius: 20,
            padding: const EdgeInsets.all(16),
            onTap: () => onSelect(category),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: selected == category
                          ? tokens.accent
                          : tokens.accentContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      _categoryIcon(category),
                      color: selected == category
                          ? tokens.onAccent
                          : tokens.onAccentContainer,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.label,
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _categoryHint(category),
                          style: TextStyle(
                            color: tokens.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selected == category) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.check_circle_rounded, color: tokens.accent),
                  ],
                ],
              ),
            ),
          ),
          if (category == ReportCategory.lainnya &&
              selected == ReportCategory.lainnya) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: kategoriLainnyaController,
              onChanged: onKategoriLainnyaChanged,
              maxLength: 80,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Jenis masalah lainnya (opsional)',
                hintText: 'Tuliskan jenis masalah yang ingin diadukan',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _StepFoto extends StatelessWidget {
  const _StepFoto({
    required this.state,
    required this.controller,
    required this.supportsDirectCamera,
  });

  final LaporFormState state;
  final LaporController controller;
  final bool supportsDirectCamera;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final canAddMore = state.photos.length < PickedPhoto.maxPhotoCount;
    final permError = state.photoPermissionError;
    final isPermissionCode =
        permError?.code?.startsWith('camera_permission_') ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tambahkan hingga 3 foto bukti (opsional). Foto otomatis dikompresi ~300 KB dan metadata GPS/EXIF dihapus demi privasi.',
          style: TextStyle(color: tokens.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (supportsDirectCamera) ...[
              FilledButton.icon(
                onPressed: canAddMore && !state.isPickingPhoto
                    ? controller.takePhoto
                    : null,
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Ambil Foto'),
              ),
              OutlinedButton.icon(
                onPressed: canAddMore && !state.isPickingPhoto
                    ? controller.pickFromGallery
                    : null,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Pilih dari Galeri'),
              ),
            ] else
              FilledButton.icon(
                onPressed: canAddMore && !state.isPickingPhoto
                    ? controller.pickFromGallery
                    : null,
                icon: const Icon(Icons.upload_file_rounded),
                label: const Text('Pilih Foto dari Berkas'),
              ),
          ],
        ),
        if (state.isPickingPhoto) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
        if (permError != null) ...[
          const SizedBox(height: 14),
          _InlineCallout(
            icon: Icons.no_photography_outlined,
            message: permError.message,
            isError: true,
            actions: [
              if (isPermissionCode)
                TextButton(
                  onPressed: controller.openCameraSettings,
                  child: const Text('Buka Pengaturan'),
                ),
              TextButton(
                onPressed: state.isPickingPhoto
                    ? null
                    : controller.pickFromGallery,
                child: const Text('Pilih dari Berkas'),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        if (state.photos.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            decoration: BoxDecoration(
              color: tokens.glassStrong,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tokens.glassBorder),
            ),
            child: Column(
              children: [
                Icon(Icons.add_a_photo_outlined,
                    size: 32, color: tokens.textMuted),
                const SizedBox(height: 8),
                Text(
                  'Belum ada foto ditambahkan',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Anda tetap bisa lanjut tanpa foto, namun foto membantu verifikasi petugas.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: tokens.textMuted, fontSize: 12),
                ),
              ],
            ),
          )
        else
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var i = 0; i < state.photos.length; i++)
                _PhotoPreviewTile(
                  photo: state.photos[i],
                  index: i,
                  onRemove: () => controller.removePhotoAt(i),
                ),
            ],
          ),
      ],
    );
  }
}

class _PhotoPreviewTile extends StatelessWidget {
  const _PhotoPreviewTile({
    required this.photo,
    required this.index,
    required this.onRemove,
  });

  final PickedPhoto photo;
  final int index;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Container(
      width: 146,
      decoration: BoxDecoration(
        color: tokens.glassStrong,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.glassBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              SizedBox(
                height: 108,
                width: double.infinity,
                child: photo.bytes != null
                    ? Image.memory(photo.bytes!, fit: BoxFit.cover)
                    : ColoredBox(
                        color: tokens.accentContainer,
                        child: Icon(
                          Icons.image_outlined,
                          color: tokens.onAccentContainer,
                        ),
                      ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: Material(
                  color: tokens.surfaceCard.withValues(alpha: 0.88),
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: 'Hapus foto ${index + 1}',
                    onPressed: onRemove,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: tokens.destructive,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              '${_formatBytes(photo.sizeBytes)} · ${photo.exifStripped ? 'EXIF bersih' : 'Foto'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: tokens.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepLokasi extends StatelessWidget {
  const _StepLokasi({
    required this.state,
    required this.controller,
    required this.alamatController,
  });

  final LaporFormState state;
  final LaporController controller;
  final TextEditingController alamatController;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final locErr = state.locationError;
    final isServiceOff = locErr?.code == 'location_service_disabled';
    final isPermDenied = locErr?.code?.startsWith('location_permission_') ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.tonalIcon(
              onPressed: state.isFetchingLocation
                  ? null
                  : controller.fetchGpsLocation,
              icon: state.isFetchingLocation
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_rounded),
              label: const Text('Ambil Lokasi GPS'),
            ),
            if (state.accuracyMeters != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: state.isLowAccuracy
                      ? tokens.statusDiproses.bg
                      : tokens.statusSelesai.bg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: state.isLowAccuracy
                        ? tokens.statusDiproses.border
                        : tokens.statusSelesai.border,
                  ),
                ),
                child: Text(
                  'Akurasi ±${state.accuracyMeters!.round()} m',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: state.isLowAccuracy
                        ? tokens.statusDiproses.fg
                        : tokens.statusSelesai.fg,
                  ),
                ),
              ),
          ],
        ),
        if (state.isLowAccuracy) ...[
          const SizedBox(height: 12),
          _InlineCallout(
            icon: Icons.gps_not_fixed_rounded,
            message:
                'Akurasi GPS rendah (±${state.accuracyMeters!.round()} m > 50 m). Anda tetap bisa lanjut, namun mohon periksa atau geser pin secara manual.',
            isWarning: true,
          ),
        ],
        if (locErr != null) ...[
          const SizedBox(height: 12),
          _InlineCallout(
            icon: Icons.location_off_outlined,
            message: locErr.message,
            isError: true,
            actions: [
              if (isServiceOff)
                TextButton(
                  onPressed: controller.openLocationSettings,
                  child: const Text('Buka Pengaturan GPS'),
                ),
              if (isPermDenied)
                TextButton(
                  onPressed: controller.openLocationAppSettings,
                  child: const Text('Buka Pengaturan'),
                ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        LocationPickerMap(
          initialLatitude: state.latitude,
          initialLongitude: state.longitude,
          userLocation: (state.userLatitude != null &&
                  state.userLongitude != null)
              ? LatLng(state.userLatitude!, state.userLongitude!)
              : null,
          onLocateMe: controller.fetchGpsLocation,
          onChanged: controller.updateLocation,
        ),
        const SizedBox(height: 8),
        Text(
          'Koordinat: ${state.latitude.toStringAsFixed(5)}, ${state.longitude.toStringAsFixed(5)}',
          style: TextStyle(color: tokens.textMuted, fontSize: 12),
        ),
        if (!state.isInsideArea) ...[
          const SizedBox(height: 10),
          const _InlineCallout(
            icon: Icons.wrong_location_outlined,
            message:
                'Koordinat lokasi tidak valid. Aktifkan GPS atau pilih titik lokasi di peta.',
            isError: true,
          ),
        ],
        const SizedBox(height: 14),
        TextFormField(
          controller: alamatController,
          onChanged: controller.updateAlamat,
          decoration: InputDecoration(
            labelText: 'Alamat / nama jalan (opsional)',
            hintText: 'Masukkan nama jalan, desa, atau kelurahan',
            prefixIcon: const Icon(Icons.edit_location_alt_outlined),
            suffixIcon: state.isGeocoding
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 16),
        if (state.isCheckingNearby)
          Row(
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Memeriksa laporan serupa dalam radius 50 m...',
                  style: TextStyle(color: tokens.textMuted, fontSize: 12),
                ),
              ),
            ],
          )
        else if (state.nearbyReports.isNotEmpty)
          AspiraGlassCard(
            roseTint: true,
            borderRadius: 20,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.radar_rounded, size: 18, color: tokens.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Laporan serupa di sekitar (radius 50 m)',
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Dukung laporan yang sudah ada agar cepat diprioritaskan, atau tekan Lanjut untuk tetap membuat laporan baru.',
                  style: TextStyle(color: tokens.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < state.nearbyReports.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _NearbyReportItem(
                    report: state.nearbyReports[i],
                    isSupported: state.supportedNearbyReportIds
                        .contains(state.nearbyReports[i].id),
                    isBusy:
                        state.supportingNearbyId == state.nearbyReports[i].id,
                    onSupport: () => controller
                        .supportNearbyReport(state.nearbyReports[i].id),
                    onOpenDetail: () => context.go(
                      Routes.detailLaporan(state.nearbyReports[i].id),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _NearbyReportItem extends StatelessWidget {
  const _NearbyReportItem({
    required this.report,
    required this.isSupported,
    required this.isBusy,
    required this.onSupport,
    required this.onOpenDetail,
  });

  final NearbyReport report;
  final bool isSupported;
  final bool isBusy;
  final VoidCallback onSupport;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.glassStrong,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(status: report.status),
              Text(
                '${report.kategori.label} · ${report.jarakM.round()} m',
                style: TextStyle(
                  color: tokens.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            report.deskripsi,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: tokens.textPrimary, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${report.jumlahDukungan} dukungan',
                style: TextStyle(
                  color: tokens.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (isSupported)
                OutlinedButton.icon(
                  onPressed: onOpenDetail,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Sudah Didukung · Lihat Detail'),
                )
              else
                FilledButton.tonalIcon(
                  onPressed: isBusy ? null : onSupport,
                  icon: const Icon(Icons.favorite_outline_rounded, size: 18),
                  label: const Text('Dukung Laporan Ini'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepDeskripsi extends StatelessWidget {
  const _StepDeskripsi({
    required this.state,
    required this.controller,
    required this.deskripsiController,
    required this.patokanController,
  });

  final LaporFormState state;
  final LaporController controller;
  final TextEditingController deskripsiController;
  final TextEditingController patokanController;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final combinedLen = state.combinedDeskripsiLength;
    final tooShort =
        state.deskripsi.isNotEmpty && state.deskripsi.trim().length < 10;
    final tooLong = combinedLen > 1000;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: deskripsiController,
          onChanged: controller.updateDeskripsi,
          maxLines: 5,
          decoration: InputDecoration(
            labelText: 'Deskripsi singkat masalah',
            hintText: state.kategori == ReportCategory.lainnya
                ? 'Jelaskan jenis masalah dan kondisi di lapangan secara ringkas (minimal 10 karakter).'
                : 'Jelaskan kondisi kerusakan secara ringkas (minimal 10 karakter).',
            alignLabelWithHint: true,
            errorText: tooShort
                ? 'Deskripsi minimal 10 karakter.'
                : tooLong
                    ? 'Deskripsi dan patokan maksimal 1000 karakter.'
                    : null,
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            '$combinedLen / 1000 karakter',
            style: TextStyle(
              fontSize: 12,
              color: tooLong ? tokens.destructive : tokens.textMuted,
            ),
          ),
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: patokanController,
          onChanged: controller.updatePatokan,
          decoration: const InputDecoration(
            labelText: 'Patokan tambahan (opsional)',
            hintText: 'Tuliskan patokan terdekat agar lokasi mudah ditemukan',
            prefixIcon: Icon(Icons.signpost_outlined),
          ),
        ),
      ],
    );
  }
}

class _StepRingkasan extends StatelessWidget {
  const _StepRingkasan({required this.state, required this.controller});

  final LaporFormState state;
  final LaporController controller;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SummaryRow(
          label: 'Kategori',
          value: state.kategori == ReportCategory.lainnya &&
                  state.kategoriLainnya.trim().isNotEmpty
              ? 'Lainnya — ${state.kategoriLainnya.trim()}'
              : state.kategori?.label ?? '-',
        ),
        const SizedBox(height: 10),
        _SummaryRow(
          label: 'Foto bukti',
          value: state.photos.isEmpty
              ? 'Tanpa foto'
              : '${state.photos.length} foto (EXIF bersih)',
        ),
        if (state.photos.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in state.photos)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: p.bytes != null
                        ? Image.memory(p.bytes!, fit: BoxFit.cover)
                        : ColoredBox(
                            color: tokens.accentContainer,
                            child: Icon(
                              Icons.image_outlined,
                              color: tokens.onAccentContainer,
                            ),
                          ),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        _SummaryRow(
          label: 'Lokasi',
          value: state.alamat.trim().isNotEmpty
              ? '${state.alamat.trim()}\n(${state.latitude.toStringAsFixed(5)}, ${state.longitude.toStringAsFixed(5)})'
              : '${state.latitude.toStringAsFixed(5)}, ${state.longitude.toStringAsFixed(5)}',
        ),
        const SizedBox(height: 10),
        _SummaryRow(
          label: 'Deskripsi',
          value: state.deskripsi.trim().isEmpty ? '-' : state.deskripsi.trim(),
        ),
        if (state.patokan.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          _SummaryRow(
            label: 'Patokan',
            value: state.patokan.trim(),
          ),
        ],
        if (state.savedAsDraft) ...[
          const SizedBox(height: 14),
          _InlineCallout(
            icon: Icons.cloud_off_rounded,
            message: state.submitError ??
                'Tersimpan di Draf Offline. Isian tetap aman dan dapat dikirim kembali saat terhubung.',
            isWarning: true,
            actions: [
              TextButton(
                onPressed: state.isSubmitting ? null : controller.submitReport,
                child: const Text('Coba Kirim Lagi'),
              ),
            ],
          ),
        ] else if (state.submitError != null) ...[
          const SizedBox(height: 14),
          _InlineCallout(
            icon: Icons.error_outline_rounded,
            message: state.submitError!,
            isError: true,
          ),
        ],
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.glassStrong,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: tokens.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(color: tokens.textPrimary, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _StepActionBar extends StatelessWidget {
  const _StepActionBar({required this.state, required this.controller});

  final LaporFormState state;
  final LaporController controller;

  @override
  Widget build(BuildContext context) {
    final isLast = state.currentStep == kLaporTotalSteps - 1;
    final canProceed = state.canAdvanceFrom(state.currentStep);

    return Row(
      children: [
        if (state.currentStep > 0) ...[
          Expanded(
            child: OutlinedButton(
              onPressed: state.isSubmitting ? null : controller.prevStep,
              child: const Text('Kembali'),
            ),
          ),
          const SizedBox(width: 10),
        ] else if (isLast) ...[
          const SizedBox.shrink(),
        ],
        if (isLast) ...[
          Expanded(
            child: OutlinedButton(
              onPressed: state.isSubmitting
                  ? null
                  : () => controller.saveAsDraft(
                        reasonMessage:
                            'Laporan disimpan sebagai draf offline di perangkat Anda.',
                      ),
              child: const Text('Simpan Draf'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: FilledButton(
              onPressed: state.isSubmitting || !canProceed
                  ? null
                  : controller.submitReport,
              child: state.isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Kirim Laporan'),
            ),
          ),
        ] else
          Expanded(
            flex: 2,
            child: FilledButton(
              onPressed: canProceed ? controller.nextStep : null,
              child: const Text('Lanjut'),
            ),
          ),
      ],
    );
  }
}

class _PartialPhotoRecoveryCard extends StatelessWidget {
  const _PartialPhotoRecoveryCard({
    required this.state,
    required this.onRetry,
    required this.onOpenDetail,
  });

  final LaporFormState state;
  final VoidCallback onRetry;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final saved = state.savedReport!;
    return AspiraGlassCard(
      roseTint: true,
      borderRadius: 24,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.cloud_upload_outlined,
            size: 40,
            color: tokens.statusDiproses.fg,
          ),
          const SizedBox(height: 12),
          Text(
            'Laporan Tersimpan (${saved.kode ?? saved.id})',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${state.failedPhotoIndices.length} foto gagal diunggah. Laporan tidak perlu dibuat ulang — Anda dapat mengulang unggah foto sekarang.',
            textAlign: TextAlign.center,
            style: TextStyle(color: tokens.textMuted, fontSize: 13),
          ),
          if (state.failedPhotoMessage != null) ...[
            const SizedBox(height: 10),
            _InlineCallout(
              icon: Icons.error_outline_rounded,
              message: state.failedPhotoMessage!,
              isError: true,
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: state.isRetryingPhotos ? null : onRetry,
            icon: state.isRetryingPhotos
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
            label: const Text('Coba Ulang Unggah Foto'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onOpenDetail,
            child: const Text('Lihat Detail Laporan'),
          ),
        ],
      ),
    );
  }
}

class _SubmissionSuccessCard extends StatelessWidget {
  const _SubmissionSuccessCard({
    required this.report,
    required this.onOpenDetail,
    required this.onCreateAnother,
  });

  final Report report;
  final VoidCallback onOpenDetail;
  final VoidCallback onCreateAnother;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return AspiraGlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: tokens.statusSelesai.bg,
                shape: BoxShape.circle,
                border: Border.all(color: tokens.statusSelesai.border),
              ),
              child: Icon(
                Icons.check_rounded,
                size: 34,
                color: tokens.statusSelesai.fg,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Laporan Terkirim',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Nomor laporan ${report.kode ?? report.id} berhasil masuk antrean verifikasi.',
            textAlign: TextAlign.center,
            style: TextStyle(color: tokens.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          Center(child: StatusBadge(status: report.status)),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: onOpenDetail,
            child: const Text('Lihat Detail Laporan'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onCreateAnother,
            child: const Text('Buat Laporan Baru'),
          ),
        ],
      ),
    );
  }
}

class _InlineCallout extends StatelessWidget {
  const _InlineCallout({
    required this.icon,
    required this.message,
    this.isError = false,
    this.isWarning = false,
    this.actions = const [],
  });

  final IconData icon;
  final String message;
  final bool isError;
  final bool isWarning;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final bg = isError
        ? tokens.statusDitolak.bg
        : isWarning
            ? tokens.statusDiproses.bg
            : tokens.glassStrong;
    final border = isError
        ? tokens.statusDitolak.border
        : isWarning
            ? tokens.statusDiproses.border
            : tokens.glassBorder;
    final fg = isError
        ? tokens.statusDitolak.fg
        : isWarning
            ? tokens.statusDiproses.fg
            : tokens.textPrimary;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(color: fg, fontSize: 12),
                ),
              ),
            ],
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 4, children: actions),
          ],
        ],
      ),
    );
  }
}
