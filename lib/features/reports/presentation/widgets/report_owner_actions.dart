// ============================================================================
// ASPIRA — Aksi Edit & Hapus Laporan Milik Warga (Sebelum Diterima Admin)
// ----------------------------------------------------------------------------
// Edit mencakup seluruh elemen laporan: kategori, foto bukti (hapus & tambah
// hingga 3 foto), lokasi & peta (GPS + pin interaktif), alamat, dan deskripsi.
// Penegakan akhir tetap berada di RLS PostgreSQL (`0002`, `0003`, & `0009`).
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../services/services.dart';
import '../../../../shared/models/models.dart';
import '../../data/report_repository.dart';
import 'location_picker_map.dart';
import 'map_style.dart';
import 'warga_glass_ui.dart';

/// Warga boleh mengedit laporan sendiri hanya selama status masih `Menunggu`.
bool canCitizenEditReport(Report report, String? currentUserId) {
  return currentUserId != null &&
      report.pelaporId == currentUserId &&
      report.status == ReportStatus.menunggu;
}

/// Warga boleh menghapus laporan sendiri hanya selama belum diterima/diproses admin.
bool canCitizenDeleteReport(Report report, String? currentUserId) {
  return canCitizenEditReport(report, currentUserId) &&
      !report.riwayatStatus.any((e) => e.status != ReportStatus.menunggu);
}

/// Menampilkan dialog edit lengkap laporan milik sendiri.
Future<Report?> showEditReportDialog(
  BuildContext context,
  WidgetRef ref, {
  required Report report,
}) {
  return showDialog<Report>(
    context: context,
    builder: (_) => _EditReportDialog(report: report),
  );
}

/// Menampilkan dialog konfirmasi hapus laporan milik sendiri yang masih `Menunggu`.
Future<bool> showDeleteReportDialog(
  BuildContext context,
  WidgetRef ref, {
  required Report report,
}) async {
  final deleted = await showDialog<bool>(
    context: context,
    builder: (_) => _DeleteReportDialog(report: report),
  );
  return deleted == true;
}

/// Baris aksi `Edit` & `Hapus` 48dp untuk pemilik laporan sebelum diterima admin.
class ReportOwnerActionRow extends StatelessWidget {
  const ReportOwnerActionRow({
    required this.canEdit,
    required this.canDelete,
    required this.onEdit,
    required this.onDelete,
    this.compact = false,
    super.key,
  });

  final bool canEdit;
  final bool canDelete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (!canEdit && !canDelete) return const SizedBox.shrink();
    final p = WargaPalette.of(context);
    final destructiveColor = Theme.of(context).colorScheme.error;

    return Row(
      children: [
        if (canEdit)
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: p.textPrimary,
                backgroundColor: p.glass,
                side: BorderSide(color: p.glassBorder),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                textStyle: TextStyle(
                  fontSize: compact ? 13 : 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(compact ? 'Edit' : 'Edit laporan'),
            ),
          ),
        if (canEdit && canDelete) const SizedBox(width: 10),
        if (canDelete)
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: destructiveColor,
                backgroundColor: p.glass,
                side: BorderSide(
                  color: destructiveColor.withValues(alpha: 0.42),
                ),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                textStyle: TextStyle(
                  fontSize: compact ? 13 : 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: const Text('Hapus'),
            ),
          ),
      ],
    );
  }
}

class _EditReportDialog extends ConsumerStatefulWidget {
  const _EditReportDialog({required this.report});

  final Report report;

  @override
  ConsumerState<_EditReportDialog> createState() => _EditReportDialogState();
}

class _EditReportDialogState extends ConsumerState<_EditReportDialog> {
  late ReportCategory _kategori;
  late double _latitude;
  late double _longitude;
  late final TextEditingController _deskripsiCtrl;
  late final TextEditingController _alamatCtrl;

  late final List<ReportPhoto> _existingBukti;
  final Set<String> _removedPhotoIds = {};
  final List<PickedPhoto> _addedPhotos = [];

  bool _showMap = false;
  bool _fetchingGps = false;
  bool _pickingPhoto = false;
  bool _saving = false;
  String? _error;

  bool get _busy => _saving || _pickingPhoto || _fetchingGps;

  List<ReportPhoto> get _keptExistingPhotos => [
    for (final photo in _existingBukti)
      if (!_removedPhotoIds.contains(photo.id)) photo,
  ];

  int get _totalPhotoCount =>
      _keptExistingPhotos.length + _addedPhotos.length;

  @override
  void initState() {
    super.initState();
    _kategori = widget.report.kategori;
    _latitude = widget.report.latitude;
    _longitude = widget.report.longitude;
    _deskripsiCtrl = TextEditingController(text: widget.report.deskripsi);
    _alamatCtrl = TextEditingController(text: widget.report.alamat ?? '');
    _existingBukti = widget.report.fotos
        .where((f) => f.jenis == PhotoKind.bukti)
        .toList();
  }

  @override
  void dispose() {
    _deskripsiCtrl.dispose();
    _alamatCtrl.dispose();
    super.dispose();
  }

  Future<void> _takePhoto() async {
    if (_busy || _totalPhotoCount >= PickedPhoto.maxPhotoCount) return;
    setState(() {
      _pickingPhoto = true;
      _error = null;
    });

    final result = await ref.read(cameraServiceProvider).takePhoto();
    if (!mounted) return;
    setState(() => _pickingPhoto = false);

    result.when(
      success: (photo) {
        if (photo == null) return;
        if (_totalPhotoCount >= PickedPhoto.maxPhotoCount) return;
        setState(() => _addedPhotos.add(photo));
      },
      failure: (err) => setState(() => _error = err.message),
    );
  }

  Future<void> _pickGallery() async {
    final remaining = PickedPhoto.maxPhotoCount - _totalPhotoCount;
    if (_busy || remaining <= 0) return;
    setState(() {
      _pickingPhoto = true;
      _error = null;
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
            if (_totalPhotoCount >= PickedPhoto.maxPhotoCount) break;
            _addedPhotos.add(photo);
          }
        });
      },
      failure: (err) => setState(() => _error = err.message),
    );
  }

  Future<void> _fetchGps() async {
    if (_busy) return;
    setState(() {
      _fetchingGps = true;
      _error = null;
    });

    final result = await ref.read(locationServiceProvider).getCurrentLocation();
    if (!mounted) return;

    await result.when(
      success: (point) async {
        setState(() {
          _latitude = point.latitude;
          _longitude = point.longitude;
        });
        await _reverseGeocode(point.latitude, point.longitude);
      },
      failure: (err) async {
        setState(() => _error = err.message);
      },
    );

    if (mounted) {
      setState(() => _fetchingGps = false);
    }
  }

  Future<void> _reverseGeocode(double lat, double lng) async {
    try {
      final address = await ref
          .read(geocodingServiceProvider)
          .reverseGeocode(latitude: lat, longitude: lng);
      if (!mounted || address == null || address.trim().isEmpty) return;
      _alamatCtrl.value = TextEditingValue(
        text: address.trim(),
        selection: TextSelection.collapsed(offset: address.trim().length),
      );
    } catch (_) {
      // Geocoding bersifat opsional.
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final repo = ref.read(reportRepositoryProvider);

    // 1. Perbarui data laporan & validasi status Menunggu di RLS lebih dulu.
    final updateResult = await repo.updateMyReport(
      reportId: widget.report.id,
      kategori: _kategori,
      deskripsi: _deskripsiCtrl.text,
      alamat: _alamatCtrl.text,
      latitude: _latitude,
      longitude: _longitude,
    );
    if (!mounted) return;

    Report? latest = updateResult.when(
      success: (updated) => updated,
      failure: (err) {
        setState(() {
          _saving = false;
          _error = err.message;
        });
        return null;
      },
    );
    if (latest == null) return;

    // 2. Hapus foto lama yang ditandai sebelum unggah foto baru agar slot bebas.
    for (final photoId in _removedPhotoIds.toList()) {
      final delRes = await repo.deleteReportPhoto(
        reportId: widget.report.id,
        photoId: photoId,
      );
      if (!mounted) return;
      final nextReport = delRes.when(
        success: (updated) => updated,
        failure: (err) {
          setState(() {
            _saving = false;
            _error = err.message;
          });
          return null;
        },
      );
      if (nextReport == null) return;
      latest = nextReport;
      _removedPhotoIds.remove(photoId);
    }

    // 3. Unggah foto baru yang ditambahkan.
    final uploadItems = [
      for (final p in _addedPhotos)
        if (p.bytes != null)
          PhotoUploadItem(
            bytes: p.bytes!,
            localPath: p.localPath,
            exifStripped: p.exifStripped,
          ),
    ];
    if (uploadItems.isNotEmpty) {
      final upRes = await repo.uploadReportPhotos(
        reportId: widget.report.id,
        photos: uploadItems,
        kind: PhotoKind.bukti,
      );
      if (!mounted) return;
      final nextReport = upRes.when(
        success: (updated) => updated,
        failure: (err) {
          setState(() {
            _saving = false;
            _error = err.message;
          });
          return null;
        },
      );
      if (nextReport == null) return;
      latest = nextReport;
      _addedPhotos.clear();
    }

    if (!mounted) return;
    Navigator.of(context).pop(latest);
  }

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final supportsDirectCamera =
        ref.watch(cameraServiceProvider).supportsDirectCamera;
    final tileProvider = ref.watch(mapTileProviderProvider);
    final keptPhotos = _keptExistingPhotos;
    final canAddPhoto = _totalPhotoCount < PickedPhoto.maxPhotoCount;

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: p.glassBorder),
    );

    return Dialog(
      backgroundColor: p.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: p.glassBorder),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Edit laporan',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Material(
                      color: p.glass,
                      shape: CircleBorder(side: BorderSide(color: p.glassBorder)),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _saving ? null : () => Navigator.of(context).pop(),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(
                            Icons.close_rounded,
                            color: p.textPrimary,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Ubah kategori, foto bukti, lokasi, alamat, atau deskripsi selama status masih Menunggu.',
                  style: TextStyle(color: p.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 16),

                // ── Kategori ───────────────────────────────────────────────
                DropdownButtonFormField<ReportCategory>(
                  initialValue: _kategori,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Kategori',
                    filled: true,
                    fillColor: p.glass,
                    enabledBorder: inputBorder,
                    focusedBorder: inputBorder.copyWith(
                      borderSide: BorderSide(color: p.accent, width: 1.5),
                    ),
                  ),
                  items: [
                    for (final c in ReportCategory.values)
                      DropdownMenuItem(
                        value: c,
                        child: Text(
                          c.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _busy
                      ? null
                      : (val) {
                          if (val != null) setState(() => _kategori = val);
                        },
                ),
                const SizedBox(height: 16),

                // ── Foto Bukti (maks. 3 foto) ──────────────────────────────
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Foto bukti ($_totalPhotoCount / ${PickedPhoto.maxPhotoCount})',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (_pickingPhoto)
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: p.accent,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (keptPhotos.isNotEmpty || _addedPhotos.isNotEmpty) ...[
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final photo in keptPhotos)
                        _EditablePhotoTile(
                          tooltip: 'Hapus foto',
                          onRemove: _busy
                              ? null
                              : () => setState(
                                    () => _removedPhotoIds.add(photo.id),
                                  ),
                          child: ReportPhotoImage(
                            report: widget.report,
                            photo: photo,
                            width: 82,
                            height: 82,
                          ),
                        ),
                      for (var i = 0; i < _addedPhotos.length; i++)
                        _EditablePhotoTile(
                          tooltip: 'Hapus foto baru',
                          onRemove: _busy
                              ? null
                              : () => setState(() => _addedPhotos.removeAt(i)),
                          child: _addedPhotos[i].bytes != null
                              ? Image.memory(
                                  _addedPhotos[i].bytes!,
                                  width: 82,
                                  height: 82,
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  width: 82,
                                  height: 82,
                                  color: p.accentContainer,
                                  child: Icon(
                                    Icons.image_outlined,
                                    color: p.onAccentContainer,
                                  ),
                                ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ] else ...[
                  Text(
                    'Belum ada foto bukti terlampir.',
                    style: TextStyle(color: p.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                ],
                if (canAddPhoto)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (supportsDirectCamera)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            foregroundColor: p.textPrimary,
                            side: BorderSide(color: p.glassBorder),
                            shape: const StadiumBorder(),
                          ),
                          onPressed: _busy ? null : _takePhoto,
                          icon: const Icon(Icons.photo_camera_outlined, size: 18),
                          label: const Text('Ambil Foto'),
                        ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          foregroundColor: p.textPrimary,
                          side: BorderSide(color: p.glassBorder),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _busy ? null : _pickGallery,
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: Text(
                          supportsDirectCamera ? 'Pilih Galeri' : 'Pilih Berkas',
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 16),

                // ── Lokasi & Peta ──────────────────────────────────────────
                Text(
                  'Lokasi (${_latitude.toStringAsFixed(5)}, ${_longitude.toStringAsFixed(5)})',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        foregroundColor: p.textPrimary,
                        side: BorderSide(color: p.glassBorder),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: _busy ? null : _fetchGps,
                      icon: _fetchingGps
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: p.accent,
                              ),
                            )
                          : const Icon(Icons.my_location_rounded, size: 18),
                      label: const Text('Ambil GPS'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        foregroundColor: p.textPrimary,
                        side: BorderSide(color: p.glassBorder),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: _busy
                          ? null
                          : () => setState(() => _showMap = !_showMap),
                      icon: Icon(
                        _showMap ? Icons.map_rounded : Icons.edit_location_alt_outlined,
                        size: 18,
                      ),
                      label: Text(_showMap ? 'Tutup peta' : 'Ubah di peta'),
                    ),
                  ],
                ),
                if (_showMap) ...[
                  const SizedBox(height: 10),
                  LocationPickerMap(
                    initialLatitude: _latitude,
                    initialLongitude: _longitude,
                    userLocation: LatLng(_latitude, _longitude),
                    tileProvider: tileProvider,
                    onLocateMe: _fetchGps,
                    onChanged: (lat, lng) {
                      setState(() {
                        _latitude = lat;
                        _longitude = lng;
                      });
                      _reverseGeocode(lat, lng);
                    },
                  ),
                ],
                const SizedBox(height: 14),

                // ── Alamat ─────────────────────────────────────────────────
                TextField(
                  controller: _alamatCtrl,
                  enabled: !_busy,
                  maxLength: 250,
                  decoration: InputDecoration(
                    labelText: 'Alamat (opsional)',
                    hintText: 'Masukkan alamat atau patokan lokasi',
                    filled: true,
                    fillColor: p.glass,
                    enabledBorder: inputBorder,
                    focusedBorder: inputBorder.copyWith(
                      borderSide: BorderSide(color: p.accent, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // ── Deskripsi ──────────────────────────────────────────────
                TextField(
                  controller: _deskripsiCtrl,
                  enabled: !_busy,
                  maxLines: 4,
                  maxLength: 1000,
                  decoration: InputDecoration(
                    labelText: 'Deskripsi',
                    hintText:
                        'Jelaskan kondisi kerusakan secara ringkas (minimal 10 karakter).',
                    alignLabelWithHint: true,
                    filled: true,
                    fillColor: p.glass,
                    enabledBorder: inputBorder,
                    focusedBorder: inputBorder.copyWith(
                      borderSide: BorderSide(color: p.accent, width: 1.5),
                    ),
                  ),
                ),

                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: const StadiumBorder(),
                          side: BorderSide(color: p.glassBorder),
                          foregroundColor: p.textPrimary,
                        ),
                        onPressed:
                            _saving ? null : () => Navigator.of(context).pop(),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: const StadiumBorder(),
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                        ),
                        onPressed: _busy ? null : _save,
                        child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditablePhotoTile extends StatelessWidget {
  const _EditablePhotoTile({
    required this.child,
    required this.tooltip,
    required this.onRemove,
  });

  final Widget child;
  final String tooltip;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 82,
      height: 82,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: child,
          ),
          Positioned(
            top: -4,
            right: -4,
            child: Tooltip(
              message: tooltip,
              child: Material(
                color: Colors.black.withValues(alpha: 0.72),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onRemove,
                  child: const SizedBox(
                    width: 28,
                    height: 28,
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
        ],
      ),
    );
  }
}

class _DeleteReportDialog extends ConsumerStatefulWidget {
  const _DeleteReportDialog({required this.report});

  final Report report;

  @override
  ConsumerState<_DeleteReportDialog> createState() =>
      _DeleteReportDialogState();
}

class _DeleteReportDialogState extends ConsumerState<_DeleteReportDialog> {
  bool _deleting = false;
  String? _error;

  Future<void> _confirm() async {
    if (_deleting) return;
    setState(() {
      _deleting = true;
      _error = null;
    });

    final result = await ref
        .read(reportRepositoryProvider)
        .deleteReport(widget.report.id);

    if (!mounted) return;
    result.when(
      success: (_) => Navigator.of(context).pop(true),
      failure: (err) => setState(() {
        _deleting = false;
        _error = err.message;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final destructiveColor = Theme.of(context).colorScheme.error;

    return AlertDialog(
      backgroundColor: p.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: p.glassBorder),
      ),
      title: const Text('Hapus laporan ini?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Laporan yang masih menunggu dapat dihapus permanen. Tindakan ini tidak dapat dibatalkan.',
            style: TextStyle(color: p.textMuted, fontSize: 14, height: 1.45),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(
                color: destructiveColor,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _deleting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: destructiveColor,
            foregroundColor: Colors.white,
            minimumSize: const Size(88, 48),
            shape: const StadiumBorder(),
          ),
          onPressed: _deleting ? null : _confirm,
          child: Text(_deleting ? 'Menghapus...' : 'Hapus'),
        ),
      ],
    );
  }
}
