// ============================================================================
// ASPIRA — Modal Transaksi Ubah Status Laporan (Issue #5)
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §6.1, §10.1, §13
// Menegakkan aturan transaksi:
// - Status Selesai bersifat final dan tidak dapat diubah lagi.
// - Ditolak wajib menyertakan alasan penolakan.
// - Selesai wajib menyertakan 1–2 foto hasil penanganan (`Image.memory`).
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../services/camera_service.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../reports/data/report_repository.dart';

Future<bool?> showUbahStatusDialog(
  BuildContext context, {
  required Report report,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _UbahStatusDialog(report: report),
  );
}

class _UbahStatusDialog extends ConsumerStatefulWidget {
  const _UbahStatusDialog({required this.report});

  final Report report;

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

  @override
  void initState() {
    super.initState();
    final allowed = widget.report.status.allowedNextTransitions;
    _selectedStatus = allowed.isEmpty ? null : allowed.first;
  }

  @override
  void dispose() {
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
        _showOpenSettings = error.code == 'permission_denied' ||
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
        _showOpenSettings = error.code == 'permission_denied' ||
            error.code == 'permission_permanently_denied';
      }),
    );
  }

  Future<void> _submit() async {
    final nextStatus = _selectedStatus;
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
        _errorMessage =
            'Sesi admin tidak ditemukan. Silakan masuk kembali.';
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

    final result = await ref.read(reportRepositoryProvider).changeStatus(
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

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final report = widget.report;
    final allowed = report.status.allowedNextTransitions;
    final camera = ref.read(cameraServiceProvider);

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Ubah Status ${report.kode ?? report.id}',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                report.kategori.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: tokens.textMuted,
                ),
              ),
              StatusBadge(status: report.status),
            ],
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: report.status.isFinal || allowed.isEmpty
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Status Selesai bersifat final dan tidak dapat diubah lagi.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: tokens.textMuted,
                    ),
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      'Pilih status tujuan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: tokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final status in allowed)
                          _StatusOptionChip(
                            status: status,
                            selected: _selectedStatus == status,
                            enabled: !_submitting,
                            onTap: () => setState(() {
                              _selectedStatus = status;
                              _errorMessage = null;
                              _showOpenSettings = false;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_selectedStatus == ReportStatus.selesai) ...[
                      Text(
                        'Foto hasil penanganan (wajib 1–2 foto)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: tokens.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (camera.supportsDirectCamera)
                            OutlinedButton.icon(
                              onPressed: (_hasilPhotos.length >= 2 ||
                                      _pickingPhoto ||
                                      _submitting)
                                  ? null
                                  : _takePhoto,
                              icon: const Icon(
                                Icons.photo_camera_outlined,
                                size: 18,
                              ),
                              label: const Text('Ambil Foto'),
                            ),
                          OutlinedButton.icon(
                            onPressed: (_hasilPhotos.length >= 2 ||
                                    _pickingPhoto ||
                                    _submitting)
                                ? null
                                : _pickFromGallery,
                            icon: const Icon(
                              Icons.photo_library_outlined,
                              size: 18,
                            ),
                            label: const Text('Pilih Foto Hasil'),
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
                      const SizedBox(height: 16),
                    ],
                    Text(
                      switch (_selectedStatus) {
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
                        hintText: switch (_selectedStatus) {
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
                  ],
                ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: Text(report.status.isFinal || allowed.isEmpty ? 'Tutup' : 'Batal'),
        ),
        if (!report.status.isFinal && allowed.isNotEmpty)
          FilledButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: tokens.onAccent,
                    ),
                  )
                : const Text('Simpan Status'),
          ),
      ],
    );
  }
}

class _StatusOptionChip extends StatelessWidget {
  const _StatusOptionChip({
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

    return Material(
      color: selected ? colors.bg : tokens.glass,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? colors.fg : tokens.glassBorder,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: enabled ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: selected ? colors.fg : tokens.textMuted,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  status.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? colors.fg : tokens.textPrimary,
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
                  ? Image.memory(
                      photo.bytes!,
                      fit: BoxFit.cover,
                    )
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
