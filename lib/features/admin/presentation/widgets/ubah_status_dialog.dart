// ============================================================================
// ASPIRA — Modal Transaksi Ubah Status Laporan (selaras FigCraft 04 · Admin)
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §6.1, §10.1, §13
// Menegakkan aturan transaksi:
// - Status Selesai bersifat final dan tidak dapat diubah lagi.
// - Ditolak wajib menyertakan alasan penolakan.
// - Selesai wajib menyertakan 1–2 foto hasil penanganan (`Image.memory`).
// ============================================================================

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../services/camera_service.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../reports/data/report_repository.dart';
import '../../../reports/presentation/widgets/map_style.dart';
import 'admin_report_review_sections.dart';
import 'admin_ui.dart';

Object? _activeUbahStatusToken;
WeakReference<NavigatorState>? _activeUbahStatusNavigator;

bool _hasActiveUbahStatusDialog() {
  if (_activeUbahStatusToken == null) return false;
  final nav = _activeUbahStatusNavigator?.target;
  if (nav == null || !nav.mounted) {
    _activeUbahStatusToken = null;
    _activeUbahStatusNavigator = null;
    return false;
  }
  return true;
}

Future<bool?> showUbahStatusDialog(
  BuildContext context, {
  required Report report,
  TileProvider? tileProvider,
}) async {
  if (_hasActiveUbahStatusDialog()) return null;
  final token = Object();
  _activeUbahStatusToken = token;
  _activeUbahStatusNavigator = WeakReference(
    Navigator.of(context, rootNavigator: true),
  );
  try {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _UbahStatusDialog(
        report: report,
        tileProvider: tileProvider,
        instanceToken: token,
      ),
    );
  } finally {
    if (identical(_activeUbahStatusToken, token)) {
      _activeUbahStatusToken = null;
      _activeUbahStatusNavigator = null;
    }
  }
}

class _InlinePhotoTarget {
  const _InlinePhotoTarget({
    required this.photos,
    required this.title,
    required this.initialIndex,
  });

  final List<ReportPhoto> photos;
  final String title;
  final int initialIndex;
}

class _UbahStatusDialog extends ConsumerStatefulWidget {
  const _UbahStatusDialog({
    required this.report,
    required this.instanceToken,
    this.tileProvider,
  });

  final Report report;
  final Object instanceToken;
  final TileProvider? tileProvider;

  @override
  ConsumerState<_UbahStatusDialog> createState() => _UbahStatusDialogState();
}

class _UbahStatusDialogState extends ConsumerState<_UbahStatusDialog> {
  final _noteController = TextEditingController();
  final List<PickedPhoto> _hasilPhotos = [];

  late ReportStatus? _selectedStatus;
  bool _submitting = false;
  bool _pickingPhoto = false;
  bool _showOpenSettings = false;
  String? _errorMessage;
  _InlinePhotoTarget? _inlinePhoto;
  bool _showInlineMap = false;
  AspiraMapLayer _mapLayer = AspiraMapLayer.satellite;

  bool get _hasSubView => _inlinePhoto != null || _showInlineMap;

  void _clearSubView() {
    _inlinePhoto = null;
    _showInlineMap = false;
  }

  @override
  void initState() {
    super.initState();
    final allowed = widget.report.status.allowedNextTransitions;
    _selectedStatus = allowed.isEmpty ? null : allowed.first;
  }

  @override
  void dispose() {
    if (identical(_activeUbahStatusToken, widget.instanceToken)) {
      _activeUbahStatusToken = null;
      _activeUbahStatusNavigator = null;
    }
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _takePhoto() async {
    if (_hasilPhotos.length >= 2 || _pickingPhoto || _submitting) return;
    setState(() {
      _pickingPhoto = true;
      _errorMessage = null;
      _showOpenSettings = false;
    });

    final result = await ref.read(cameraServiceProvider).takePhoto();
    if (!mounted) return;
    setState(() => _pickingPhoto = false);

    result.when(
      success: (photo) {
        if (photo == null) return;
        setState(() {
          if (_hasilPhotos.length < 2) {
            _hasilPhotos.add(photo);
          }
        });
      },
      failure: (error) => setState(() {
        _errorMessage = error.message;
        _showOpenSettings =
            error.code == 'permission_denied' ||
            error.code == 'permission_permanently_denied';
      }),
    );
  }

  Future<void> _pickFromGallery() async {
    final remaining = 2 - _hasilPhotos.length;
    if (remaining <= 0 || _pickingPhoto || _submitting) return;
    setState(() {
      _pickingPhoto = true;
      _errorMessage = null;
      _showOpenSettings = false;
    });

    final result = await ref
        .read(cameraServiceProvider)
        .pickFromGallery(maxCount: remaining);
    if (!mounted) return;
    setState(() => _pickingPhoto = false);

    result.when(
      success: (photos) {
        if (photos.isEmpty) return;
        setState(() {
          for (final photo in photos) {
            if (_hasilPhotos.length >= 2) break;
            _hasilPhotos.add(photo);
          }
        });
      },
      failure: (error) => setState(() {
        _errorMessage = error.message;
        _showOpenSettings =
            error.code == 'permission_denied' ||
            error.code == 'permission_permanently_denied';
      }),
    );
  }

  Future<void> _submit() async {
    final liveReport =
        ref.read(reportDetailProvider(widget.report.id)).value ?? widget.report;
    final allowed = liveReport.status.allowedNextTransitions;
    final nextStatus = allowed.contains(_selectedStatus)
        ? _selectedStatus
        : (allowed.isEmpty ? null : allowed.first);
    if (nextStatus == null || _submitting) return;

    final note = _noteController.text.trim();
    if (nextStatus == ReportStatus.ditolak && note.isEmpty) {
      setState(() {
        _errorMessage = 'Alasan penolakan wajib diisi.';
        _showOpenSettings = false;
      });
      return;
    }

    if (nextStatus == ReportStatus.selesai && _hasilPhotos.isEmpty) {
      setState(() {
        _errorMessage =
            'Unggah minimal 1 foto hasil untuk menyelesaikan laporan.';
        _showOpenSettings = false;
      });
      return;
    }

    final admin = ref.read(currentProfileProvider);
    if (admin == null) {
      setState(() {
        _errorMessage = 'Sesi admin tidak ditemukan. Silakan masuk kembali.';
        _showOpenSettings = false;
      });
      return;
    }

    final uploadItems = <PhotoUploadItem>[
      for (final photo in _hasilPhotos)
        if (photo.bytes != null)
          PhotoUploadItem(
            bytes: photo.bytes!,
            localPath: photo.localPath,
            exifStripped: photo.exifStripped,
          ),
    ];

    setState(() {
      _submitting = true;
      _errorMessage = null;
      _showOpenSettings = false;
    });

    final result = await ref
        .read(reportRepositoryProvider)
        .changeStatus(
          reportId: widget.report.id,
          nextStatus: nextStatus,
          adminId: admin.id,
          catatan: note.isEmpty ? null : note,
          hasilPhotos: uploadItems,
        );

    if (!mounted) return;
    setState(() => _submitting = false);

    result.when(
      success: (_) {
        ref.invalidate(reportsListProvider);
        ref.invalidate(reportDetailProvider(widget.report.id));
        ref.invalidate(myReportsProvider);
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Status laporan diperbarui menjadi ${nextStatus.label}.',
            ),
          ),
        );
      },
      failure: (error) => setState(() => _errorMessage = error.message),
    );
  }

  Widget _buildStatusActionSection({
    required AspiraThemeTokens tokens,
    required ColorScheme scheme,
    required CameraService camera,
    required ReportStatus currentStatus,
    required List<ReportStatus> allowed,
    required ReportStatus? effectiveSelected,
    required bool isFinal,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.glass,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tokens.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Ubah status laporan',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          StatusStageStepper.report(
            currentStatus: currentStatus,
            targetStatus: effectiveSelected,
          ),
          if (isFinal) ...[
            const SizedBox(height: 12),
            Text(
              'Status Selesai bersifat final dan tidak dapat diubah lagi.',
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: tokens.textMuted,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              style: FilledButton.styleFrom(
                shape: const StadiumBorder(),
                minimumSize: const Size(0, 52),
              ),
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Tutup'),
            ),
          ] else ...[
            const SizedBox(height: 14),
            const AdminSectionLabel('Pilih status baru'),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final tileWidth = (constraints.maxWidth - 10) / 2;
                final fullWidth = allowed.length == 1 || tileWidth < 140;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final status in allowed)
                      SizedBox(
                        width: fullWidth ? constraints.maxWidth : tileWidth,
                        child: _StatusOptionTile(
                          status: status,
                          selected: effectiveSelected == status,
                          enabled: !_submitting,
                          onTap: () => setState(() {
                            _selectedStatus = status;
                            _errorMessage = null;
                            _showOpenSettings = false;
                          }),
                        ),
                      ),
                  ],
                );
              },
            ),
            if (effectiveSelected == ReportStatus.selesai) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.glassStrong,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _hasilPhotos.isNotEmpty
                        ? tokens.statusSelesai.border
                        : tokens.glassBorder,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _hasilPhotos.isNotEmpty
                              ? Icons.check_circle_rounded
                              : Icons.cloud_upload_outlined,
                          size: 18,
                          color: _hasilPhotos.isNotEmpty
                              ? tokens.statusSelesai.fg
                              : tokens.textMuted,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Foto hasil penanganan (wajib 1–2 foto)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (camera.supportsDirectCamera)
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              shape: const StadiumBorder(),
                            ),
                            onPressed:
                                (_hasilPhotos.length >= 2 ||
                                    _pickingPhoto ||
                                    _submitting)
                                ? null
                                : _takePhoto,
                            icon: const Icon(
                              Icons.photo_camera_outlined,
                              size: 18,
                            ),
                            label: const Text('Ambil foto'),
                          ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            shape: const StadiumBorder(),
                          ),
                          onPressed:
                              (_hasilPhotos.length >= 2 ||
                                  _pickingPhoto ||
                                  _submitting)
                              ? null
                              : _pickFromGallery,
                          icon: const Icon(
                            Icons.photo_library_outlined,
                            size: 18,
                          ),
                          label: const Text('Pilih foto hasil'),
                        ),
                      ],
                    ),
                    if (_hasilPhotos.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (var i = 0; i < _hasilPhotos.length; i++)
                            _PhotoPreviewTile(
                              photo: _hasilPhotos[i],
                              onRemove: _submitting
                                  ? null
                                  : () => setState(
                                      () => _hasilPhotos.removeAt(i),
                                    ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              switch (effectiveSelected) {
                ReportStatus.ditolak => 'Alasan penolakan (wajib)',
                ReportStatus.selesai => 'Catatan penyelesaian (opsional)',
                _ => 'Catatan petugas (opsional)',
              },
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: tokens.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _noteController,
              enabled: !_submitting,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: switch (effectiveSelected) {
                  ReportStatus.ditolak =>
                    'Tuliskan alasan penolakan laporan ini',
                  ReportStatus.selesai =>
                    'Tuliskan ringkasan penanganan yang dilakukan',
                  _ => 'Tambahkan catatan tindak lanjut untuk warga',
                },
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          size: 18,
                          color: scheme.onErrorContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_showOpenSettings) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => camera.openPermissionSettings(),
                        child: const Text('Buka Pengaturan'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    shape: const StadiumBorder(),
                    minimumSize: const Size(84, 52),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onPressed: _submitting
                      ? null
                      : () => Navigator.of(context).pop(false),
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0, 52),
                    ),
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: tokens.onAccent,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Simpan status'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final report =
        ref.watch(reportDetailProvider(widget.report.id)).value ??
        widget.report;
    final effectiveTileProvider =
        widget.tileProvider ?? ref.watch(mapTileProviderProvider);
    final allowed = report.status.allowedNextTransitions;
    final effectiveSelected = allowed.contains(_selectedStatus)
        ? _selectedStatus
        : (allowed.isEmpty ? null : allowed.first);
    final camera = ref.read(cameraServiceProvider);
    final isFinal = report.status.isFinal || allowed.isEmpty;

    final buktiFotos = report.fotos
        .where((f) => f.jenis == PhotoKind.bukti)
        .toList();
    final existingHasilFotos = report.fotos
        .where((f) => f.jenis == PhotoKind.hasil)
        .toList();

    final mediaSize = MediaQuery.sizeOf(context);
    final isCompactScreen = mediaSize.width < 600;
    final dialogMaxWidth = mediaSize.width >= 840 ? 980.0 : 560.0;
    final dialogMaxHeight = mediaSize.height * (isCompactScreen ? 0.92 : 0.90);

    final locationPhotoSection = AdminReportPhotoGallery(
      report: report,
      photos: buktiFotos,
      sectionTitle: 'Foto di lokasi',
      emptyTitle: 'Belum ada foto lokasi',
      emptySubtitle: 'Pelapor tidak melampirkan foto pada aduan ini.',
      photoBadgeLabel: 'Foto lokasi',
      onExpandPhoto: (index) => setState(() {
        _showInlineMap = false;
        _inlinePhoto = _InlinePhotoTarget(
          photos: buktiFotos,
          title: 'Foto di lokasi',
          initialIndex: index,
        );
      }),
    );
    final resolutionPhotoSection = existingHasilFotos.isEmpty
        ? null
        : AdminReportPhotoGallery(
            report: report,
            photos: existingHasilFotos,
            sectionTitle: 'Foto hasil penanganan',
            emptyTitle: 'Belum ada foto hasil',
            emptySubtitle: '',
            photoBadgeLabel: 'Foto hasil',
            onExpandPhoto: (index) => setState(() {
              _showInlineMap = false;
              _inlinePhoto = _InlinePhotoTarget(
                photos: existingHasilFotos,
                title: 'Foto hasil penanganan',
                initialIndex: index,
              );
            }),
          );
    final locationMapSection = AdminReportLocationSection(
      report: report,
      tileProvider: effectiveTileProvider,
      initialLayer: _mapLayer,
      onExpandMap: (currentLayer) => setState(() {
        _inlinePhoto = null;
        _mapLayer = currentLayer;
        _showInlineMap = true;
      }),
    );
    final detailsCard = AdminReportDetailsCard(report: report);
    final statusActionSection = _buildStatusActionSection(
      tokens: tokens,
      scheme: scheme,
      camera: camera,
      currentStatus: report.status,
      allowed: allowed,
      effectiveSelected: effectiveSelected,
      isFinal: isFinal,
    );
    final timelineSection = AdminReportTimelineSection(
      entries: report.riwayatStatus,
    );

    void closeDialog() {
      if (!_submitting) Navigator.of(context).pop(false);
    }

    return PopScope(
      canPop: !_hasSubView && !_submitting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _hasSubView) {
          setState(_clearSubView);
        }
      },
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.symmetric(
          horizontal: isCompactScreen ? 12 : 24,
          vertical: isCompactScreen ? 16 : 24,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: dialogMaxWidth,
            minHeight: _hasSubView ? dialogMaxHeight : 0,
            maxHeight: dialogMaxHeight,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: tokens.surfaceCard,
              borderRadius: BorderRadius.circular(isCompactScreen ? 26 : 32),
              border: Border.all(color: tokens.glassBorder),
              boxShadow: [
                BoxShadow(
                  color: tokens.cardShadow,
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: _inlinePhoto != null
                ? AdminInlinePhotoViewer(
                    key: const ValueKey('admin-inline-photo'),
                    report: report,
                    photos: _inlinePhoto!.photos,
                    title: _inlinePhoto!.title,
                    initialIndex: _inlinePhoto!.initialIndex,
                    onBack: () => setState(_clearSubView),
                    onClose: closeDialog,
                  )
                : _showInlineMap
                ? AdminInlineFullscreenMap(
                    key: const ValueKey('admin-inline-map'),
                    report: report,
                    initialLayer: _mapLayer,
                    tileProvider: effectiveTileProvider,
                    onLayerChanged: (layer) => _mapLayer = layer,
                    onBack: () => setState(_clearSubView),
                    onClose: closeDialog,
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          isCompactScreen ? 16 : 24,
                          isCompactScreen ? 14 : 18,
                          isCompactScreen ? 12 : 18,
                          isCompactScreen ? 12 : 14,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Tinjau aduan',
                                    style: TextStyle(
                                      fontSize: isCompactScreen ? 18 : 20,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.3,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        '${report.kode ?? report.id} · ${report.kategori.label}'
                                        '${report.fotos.isNotEmpty ? ' · ${report.fotos.length} foto' : ''}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: tokens.textMuted,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      StatusBadge(status: report.status),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            AdminGlassIconButton(
                              icon: Icons.close_rounded,
                              tooltip: 'Tutup modal',
                              onPressed: closeDialog,
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: tokens.glassBorder),
                      Flexible(
                        child: LayoutBuilder(
                          builder: (context, bodyConstraints) {
                            final hPad = isCompactScreen ? 16.0 : 22.0;
                            if (bodyConstraints.maxWidth >= 700) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 11,
                                    child: SingleChildScrollView(
                                      padding: EdgeInsets.fromLTRB(
                                        hPad,
                                        16,
                                        8,
                                        22,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          locationPhotoSection,
                                          const SizedBox(height: 16),
                                          locationMapSection,
                                          const SizedBox(height: 16),
                                          detailsCard,
                                          if (resolutionPhotoSection !=
                                              null) ...[
                                            const SizedBox(height: 16),
                                            resolutionPhotoSection,
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 9,
                                    child: SingleChildScrollView(
                                      padding: EdgeInsets.fromLTRB(
                                        0,
                                        16,
                                        hPad,
                                        22,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          statusActionSection,
                                          const SizedBox(height: 16),
                                          timelineSection,
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }

                            return SingleChildScrollView(
                              padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 22),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  locationPhotoSection,
                                  const SizedBox(height: 16),
                                  locationMapSection,
                                  const SizedBox(height: 16),
                                  detailsCard,
                                  if (resolutionPhotoSection != null) ...[
                                    const SizedBox(height: 16),
                                    resolutionPhotoSection,
                                  ],
                                  const SizedBox(height: 16),
                                  statusActionSection,
                                  const SizedBox(height: 16),
                                  timelineSection,
                                ],
                              ),
                            );
                          },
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

class _StatusOptionTile extends StatelessWidget {
  const _StatusOptionTile({
    required this.status,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final ReportStatus status;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final colors = tokens.statusForReport(status);
    final stageBadge = status.stageIndex >= 0
        ? 'Tahap ${status.stageIndex + 1}'
        : 'Cabang';

    return Material(
      color: selected ? tokens.glassRose : tokens.glass,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? tokens.accent : tokens.glassBorder,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: enabled ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: colors.fg,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        status.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: selected ? tokens.textPrimary : colors.fg,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? tokens.accentContainer : colors.bg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: selected ? tokens.accent : colors.border,
                        ),
                      ),
                      child: Text(
                        stageBadge,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? tokens.onAccentContainer
                              : colors.fg,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.check_rounded, size: 16, color: tokens.accent),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  status.nextStageGuidance,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    color: tokens.textMuted,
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

class _PhotoPreviewTile extends StatelessWidget {
  const _PhotoPreviewTile({
    required this.photo,
    required this.onRemove,
  });

  final PickedPhoto photo;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);

    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox.expand(
              child: photo.bytes != null
                  ? Image.memory(photo.bytes!, fit: BoxFit.cover)
                  : ColoredBox(
                      color: tokens.glass,
                      child: Icon(
                        Icons.image_outlined,
                        color: tokens.textMuted,
                      ),
                    ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: Tooltip(
              message: 'Hapus foto hasil',
              child: Material(
                color: const Color(0x99000000),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onRemove,
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
