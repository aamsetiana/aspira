// ============================================================================
// ASPIRA — Seksi Detail Peninjauan Aduan Admin (Foto, Peta, Detail, Riwayat)
// ----------------------------------------------------------------------------
// Dipakai oleh modal peninjauan aduan (`ubah_status_dialog.dart`) agar petugas
// dapat melihat foto di lokasi, peta satelit/standar interaktif, koordinat,
// detail lengkap laporan, foto hasil penanganan, serta riwayat status sebelum
// memperbarui status aduan.
// ============================================================================

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/models.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../reports/presentation/widgets/map_style.dart';
import '../../../reports/presentation/widgets/warga_glass_ui.dart';
import 'admin_ui.dart';

String _formatCoords(double lat, double lng) =>
    '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}';

Future<void> _openExternalMaps(
  BuildContext context, {
  required double latitude,
  required double longitude,
}) async {
  final uri = Uri.parse(
    'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
  );
  var launched = false;
  try {
    launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    launched = false;
  }
  if (!launched && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tidak dapat membuka aplikasi peta.')),
    );
  }
}

/// Galeri foto lokasi atau foto hasil penanganan dengan geser & pratinjau penuh.
class AdminReportPhotoGallery extends StatefulWidget {
  const AdminReportPhotoGallery({
    required this.report,
    required this.photos,
    required this.sectionTitle,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.photoBadgeLabel,
    this.onExpandPhoto,
    super.key,
  });

  final Report report;
  final List<ReportPhoto> photos;
  final String sectionTitle;
  final String emptyTitle;
  final String emptySubtitle;
  final String photoBadgeLabel;
  final void Function(int initialIndex)? onExpandPhoto;

  @override
  State<AdminReportPhotoGallery> createState() =>
      _AdminReportPhotoGalleryState();
}

class _AdminReportPhotoGalleryState extends State<AdminReportPhotoGallery> {
  late final PageController _pageController;
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void didUpdateWidget(covariant AdminReportPhotoGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.photos.isEmpty) {
      _activeIndex = 0;
    } else if (_activeIndex >= widget.photos.length) {
      _activeIndex = widget.photos.length - 1;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(_activeIndex);
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectIndex(int index) {
    setState(() => _activeIndex = index);
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final photos = widget.photos;
    final heading = photos.isEmpty
        ? widget.sectionTitle
        : '${widget.sectionTitle} (${photos.length})';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminSectionLabel(heading),
        const SizedBox(height: 10),
        if (photos.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tokens.glass,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: tokens.glassBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tokens.surfaceVariant,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.photo_camera_back_outlined,
                    size: 22,
                    color: tokens.textMuted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.emptyTitle,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.emptySubtitle,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: tokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else ...[
          Builder(
            builder: (context) {
              final safeIndex = _activeIndex.clamp(0, photos.length - 1);
              return Container(
                height: 210,
                decoration: BoxDecoration(
                  color: tokens.surfaceVariant,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: tokens.glassBorder),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PageView.builder(
                      controller: _pageController,
                      itemCount: photos.length,
                      onPageChanged: (index) =>
                          setState(() => _activeIndex = index),
                      itemBuilder: (context, index) => Semantics(
                        button: true,
                        label: '${widget.photoBadgeLabel} ${index + 1}, ketuk untuk perbesar',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (widget.onExpandPhoto != null) {
                              widget.onExpandPhoto!(index);
                              return;
                            }
                            showAdminPhotoLightbox(
                              context,
                              report: widget.report,
                              photos: photos,
                              initialIndex: index,
                              title: widget.sectionTitle,
                            );
                          },
                          child: _AdminReportPhotoView(
                            report: widget.report,
                            photo: photos[index],
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x0009080D),
                              Color(0x0009080D),
                              Color(0x8809080D),
                            ],
                            stops: [0.0, 0.55, 1.0],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xB30C0B10),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            photos.length > 1
                                ? '${safeIndex + 1} / ${photos.length}'
                                : widget.photoBadgeLabel,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: Material(
                        color: const Color(0xB30C0B10),
                        shape: const StadiumBorder(),
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: () {
                            if (widget.onExpandPhoto != null) {
                              widget.onExpandPhoto!(safeIndex);
                              return;
                            }
                            showAdminPhotoLightbox(
                              context,
                              report: widget.report,
                              photos: photos,
                              initialIndex: safeIndex,
                              title: widget.sectionTitle,
                            );
                          },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.zoom_in_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Perbesar',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          if (photos.length > 1) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 60,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final active = index == _activeIndex;
                  return Semantics(
                    button: true,
                    selected: active,
                    label: 'Pilih ${widget.photoBadgeLabel.toLowerCase()} ${index + 1}',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _selectIndex(index),
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: active ? tokens.accent : tokens.glassBorder,
                            width: active ? 2 : 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _AdminReportPhotoView(
                          report: widget.report,
                          photo: photos[index],
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _AdminReportPhotoView extends StatelessWidget {
  const _AdminReportPhotoView({
    required this.report,
    required this.photo,
    required this.fit,
  });

  final Report report;
  final ReportPhoto photo;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final url = photo.publicUrl?.trim();
    final isNetwork =
        url != null && (url.startsWith('http://') || url.startsWith('https://'));

    if (!isNetwork) {
      return ReportPhotoImage(report: report, photo: photo, fit: fit);
    }

    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      placeholder: (_, _) => Container(
        color: tokens.surfaceVariant,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: tokens.accent,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Memuat foto...',
              style: TextStyle(fontSize: 12, color: tokens.textMuted),
            ),
          ],
        ),
      ),
      errorWidget: (_, _, _) => Container(
        color: tokens.surfaceVariant,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.broken_image_outlined,
              size: 28,
              color: tokens.textMuted,
            ),
            const SizedBox(height: 6),
            Text(
              'Gagal memuat foto',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: tokens.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

Object? _activePhotoLightboxToken;
WeakReference<NavigatorState>? _activePhotoLightboxNavigator;

bool _hasActivePhotoLightbox() {
  if (_activePhotoLightboxToken == null) return false;
  final nav = _activePhotoLightboxNavigator?.target;
  if (nav == null || !nav.mounted) {
    _activePhotoLightboxToken = null;
    _activePhotoLightboxNavigator = null;
    return false;
  }
  return true;
}

/// Pratinjau foto layar penuh di dalam jendela peninjauan yang sama
/// (tanpa menumpuk jendela dialog kedua).
class AdminInlinePhotoViewer extends StatefulWidget {
  const AdminInlinePhotoViewer({
    required this.report,
    required this.photos,
    required this.title,
    required this.initialIndex,
    required this.onBack,
    required this.onClose,
    super.key,
  });

  final Report report;
  final List<ReportPhoto> photos;
  final String title;
  final int initialIndex;
  final VoidCallback onBack;
  final VoidCallback onClose;

  @override
  State<AdminInlinePhotoViewer> createState() => _AdminInlinePhotoViewerState();
}

class _AdminInlinePhotoViewerState extends State<AdminInlinePhotoViewer> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.photos.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.photos.length - 1);
    _controller = PageController(initialPage: _index);
  }

  @override
  void didUpdateWidget(covariant AdminInlinePhotoViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.photos.isEmpty) {
      _index = 0;
    } else if (_index >= widget.photos.length) {
      _index = widget.photos.length - 1;
      if (_controller.hasClients) {
        _controller.jumpToPage(_index);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final photos = widget.photos;
    if (photos.isEmpty) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Row(
              children: [
                AdminGlassIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Tutup pratinjau foto',
                  onPressed: widget.onBack,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                AdminGlassIconButton(
                  icon: Icons.close_rounded,
                  tooltip: 'Tutup modal',
                  onPressed: widget.onClose,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: tokens.glassBorder),
          Expanded(
            child: Center(
              child: Text(
                'Foto tidak tersedia.',
                style: TextStyle(fontSize: 14, color: tokens.textMuted),
              ),
            ),
          ),
        ],
      );
    }

    final safeIndex = _index.clamp(0, photos.length - 1);
    final current = photos[safeIndex];
    final hint = photos.length > 1
        ? 'Geser untuk foto lain · Cubit untuk perbesar'
        : 'Cubit untuk perbesar';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              AdminGlassIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Tutup pratinjau foto',
                onPressed: widget.onBack,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.title} · ${safeIndex + 1} / ${photos.length}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatShortDateTimeId(current.dibuatPada),
                      style: TextStyle(
                        fontSize: 12,
                        color: tokens.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AdminGlassIconButton(
                icon: Icons.close_rounded,
                tooltip: 'Tutup modal',
                onPressed: widget.onClose,
              ),
            ],
          ),
        ),
        Divider(height: 1, color: tokens.glassBorder),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: ColoredBox(
                color: const Color(0xFF09080D),
                child: PageView.builder(
                  controller: _controller,
                  itemCount: photos.length,
                  onPageChanged: (index) => setState(() => _index = index),
                  itemBuilder: (context, index) => InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 4.0,
                    child: Center(
                      child: _AdminReportPhotoView(
                        report: widget.report,
                        photo: photos[index],
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          child: Text(
            hint,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: tokens.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

/// Membuka pratinjau foto layar penuh dengan cubit-untuk-perbesar dan geser.
Future<void> showAdminPhotoLightbox(
  BuildContext context, {
  required Report report,
  required List<ReportPhoto> photos,
  required String title,
  int initialIndex = 0,
}) async {
  if (_hasActivePhotoLightbox() || photos.isEmpty) return;
  final token = Object();
  _activePhotoLightboxToken = token;
  _activePhotoLightboxNavigator = WeakReference(
    Navigator.of(context, rootNavigator: true),
  );
  try {
    await showDialog<void>(
      context: context,
      barrierColor: const Color(0xE609080D),
      builder: (_) => _AdminPhotoLightboxDialog(
        report: report,
        photos: photos,
        title: title,
        initialIndex: initialIndex.clamp(0, photos.length - 1),
        instanceToken: token,
      ),
    );
  } finally {
    if (identical(_activePhotoLightboxToken, token)) {
      _activePhotoLightboxToken = null;
      _activePhotoLightboxNavigator = null;
    }
  }
}

class _AdminPhotoLightboxDialog extends StatefulWidget {
  const _AdminPhotoLightboxDialog({
    required this.report,
    required this.photos,
    required this.title,
    required this.initialIndex,
    required this.instanceToken,
  });

  final Report report;
  final List<ReportPhoto> photos;
  final String title;
  final int initialIndex;
  final Object instanceToken;

  @override
  State<_AdminPhotoLightboxDialog> createState() =>
      _AdminPhotoLightboxDialogState();
}

class _AdminPhotoLightboxDialogState extends State<_AdminPhotoLightboxDialog> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    if (identical(_activePhotoLightboxToken, widget.instanceToken)) {
      _activePhotoLightboxToken = null;
      _activePhotoLightboxNavigator = null;
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.photos[_index];
    final hint = widget.photos.length > 1
        ? 'Geser untuk foto lain · Cubit untuk perbesar'
        : 'Cubit untuk perbesar';

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(12),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 1080,
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.title} · ${_index + 1} / ${widget.photos.length}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatShortDateTimeId(current.dibuatPada),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xCCFFFFFF),
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Tutup pratinjau foto',
                  child: Material(
                    color: const Color(0x66FFFFFF),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).pop(),
                      child: const SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(Icons.close_rounded, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: ColoredBox(
                  color: const Color(0xFF09080D),
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: widget.photos.length,
                    onPageChanged: (index) => setState(() => _index = index),
                    itemBuilder: (context, index) => InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 4.0,
                      child: Center(
                        child: _AdminReportPhotoView(
                          report: widget.report,
                          photo: widget.photos[index],
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xCCFFFFFF),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Peta interaktif lokasi aduan dengan pilihan lapisan Satelit/Standar,
/// tombol perbesar peta penuh, salin koordinat, dan navigasi ke aplikasi peta.
class AdminReportLocationSection extends StatefulWidget {
  const AdminReportLocationSection({
    required this.report,
    this.tileProvider,
    this.initialLayer,
    this.onExpandMap,
    super.key,
  });

  final Report report;
  final TileProvider? tileProvider;
  final AspiraMapLayer? initialLayer;
  final void Function(AspiraMapLayer currentLayer)? onExpandMap;

  @override
  State<AdminReportLocationSection> createState() =>
      _AdminReportLocationSectionState();
}

class _AdminReportLocationSectionState
    extends State<AdminReportLocationSection> {
  late final MapController _mapController;
  late AspiraMapLayer _layer;
  double _zoom = 16.5;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _layer = widget.initialLayer ?? AspiraMapLayer.satellite;
  }

  @override
  void didUpdateWidget(covariant AdminReportLocationSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialLayer != null &&
        widget.initialLayer != oldWidget.initialLayer &&
        widget.initialLayer != _layer) {
      _layer = widget.initialLayer!;
    }
    if (oldWidget.report.latitude != widget.report.latitude ||
        oldWidget.report.longitude != widget.report.longitude) {
      _recenter();
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _recenter() {
    if (!_mapReady) return;
    _mapController.move(
      LatLng(widget.report.latitude, widget.report.longitude),
      _zoom,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final report = widget.report;
    final point = LatLng(report.latitude, report.longitude);
    final coords = _formatCoords(report.latitude, report.longitude);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AdminSectionLabel('Lokasi aduan'),
        const SizedBox(height: 10),
        Container(
          height: 230,
          decoration: BoxDecoration(
            color: tokens.surfaceVariant,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: tokens.glassBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: point,
                  initialZoom: _zoom,
                  minZoom: 12,
                  maxZoom: 19,
                  onMapReady: () => _mapReady = true,
                  onPositionChanged: (camera, _) => _zoom = camera.zoom,
                ),
                children: [
                  ...buildAspiraMapTileLayers(
                    layer: _layer,
                    tileProvider: widget.tileProvider,
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: point,
                        width: 48,
                        height: 52,
                        alignment: Alignment.topCenter,
                        child: Semantics(
                          label: 'Titik lokasi aduan',
                          child: GoogleMapsTeardropPin(
                            color: StatusColors.forStatus(report.status),
                            icon: adminCategoryIcon(report.kategori),
                            selected: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Positioned(
                top: 10,
                left: 10,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xB30C0B10),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _layer.label,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MapFloatingControlButton(
                      icon: Icons.layers_rounded,
                      tooltip: 'Ganti lapisan peta (${_layer.label})',
                      active: _layer == AspiraMapLayer.standard,
                      onPressed: () => setState(() => _layer = _layer.toggled),
                    ),
                    const SizedBox(height: 6),
                    MapFloatingControlButton(
                      icon: Icons.open_in_full_rounded,
                      tooltip: 'Perbesar peta lokasi',
                      onPressed: () {
                        if (widget.onExpandMap != null) {
                          widget.onExpandMap!(_layer);
                          return;
                        }
                        showAdminFullscreenMapDialog(
                          context,
                          report: report,
                          initialLayer: _layer,
                          tileProvider: widget.tileProvider,
                        );
                      },
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 10,
                bottom: 10,
                child: MapFloatingControlButton(
                  icon: Icons.my_location_rounded,
                  tooltip: 'Pusatkan ke titik aduan',
                  onPressed: _recenter,
                ),
              ),
              Positioned(
                left: 10,
                right: 68,
                bottom: 10,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: MapAttributionPill(layer: _layer),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: tokens.glass,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: tokens.glassBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.location_on_rounded,
                    size: 20,
                    color: tokens.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          report.alamat ?? 'Alamat belum tersedia',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                            color: tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          coords,
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: coords));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Koordinat lokasi disalin.'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 17),
                    label: const Text('Salin koordinat'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: () => _openExternalMaps(
                      context,
                      latitude: report.latitude,
                      longitude: report.longitude,
                    ),
                    icon: const Icon(Icons.map_outlined, size: 17),
                    label: const Text('Buka di Maps'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Object? _activeFullscreenMapToken;
WeakReference<NavigatorState>? _activeFullscreenMapNavigator;

bool _hasActiveFullscreenMap() {
  if (_activeFullscreenMapToken == null) return false;
  final nav = _activeFullscreenMapNavigator?.target;
  if (nav == null || !nav.mounted) {
    _activeFullscreenMapToken = null;
    _activeFullscreenMapNavigator = null;
    return false;
  }
  return true;
}

/// Peta penuh di dalam jendela peninjauan yang sama
/// (tanpa menumpuk jendela dialog kedua).
class AdminInlineFullscreenMap extends StatefulWidget {
  const AdminInlineFullscreenMap({
    required this.report,
    required this.initialLayer,
    required this.onLayerChanged,
    required this.onBack,
    required this.onClose,
    this.tileProvider,
    super.key,
  });

  final Report report;
  final AspiraMapLayer initialLayer;
  final ValueChanged<AspiraMapLayer> onLayerChanged;
  final VoidCallback onBack;
  final VoidCallback onClose;
  final TileProvider? tileProvider;

  @override
  State<AdminInlineFullscreenMap> createState() =>
      _AdminInlineFullscreenMapState();
}

class _AdminInlineFullscreenMapState extends State<AdminInlineFullscreenMap> {
  late final MapController _mapController;
  late AspiraMapLayer _layer;
  double _zoom = 17.0;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _layer = widget.initialLayer;
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _moveTo(LatLng center, double zoom) {
    if (!_mapReady) return;
    _mapController.move(center, zoom);
    setState(() => _zoom = zoom);
  }

  void _toggleLayer() {
    final next = _layer.toggled;
    setState(() => _layer = next);
    widget.onLayerChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final report = widget.report;
    final point = LatLng(report.latitude, report.longitude);
    final coords = _formatCoords(report.latitude, report.longitude);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              AdminGlassIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Tutup peta',
                onPressed: widget.onBack,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Peta lokasi · ${report.kode ?? report.id}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      report.alamat ?? 'Alamat belum tersedia',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AdminGlassIconButton(
                icon: Icons.close_rounded,
                tooltip: 'Tutup modal',
                onPressed: widget.onClose,
              ),
            ],
          ),
        ),
        Divider(height: 1, color: tokens.glassBorder),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: tokens.glassBorder),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: point,
                      initialZoom: _zoom,
                      minZoom: 12,
                      maxZoom: 19,
                      onMapReady: () => _mapReady = true,
                      onPositionChanged: (camera, _) => _zoom = camera.zoom,
                    ),
                    children: [
                      ...buildAspiraMapTileLayers(
                        layer: _layer,
                        tileProvider: widget.tileProvider,
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: point,
                            width: 48,
                            height: 52,
                            alignment: Alignment.topCenter,
                            child: Semantics(
                              label: 'Titik lokasi aduan',
                              child: GoogleMapsTeardropPin(
                                color: StatusColors.forStatus(report.status),
                                icon: adminCategoryIcon(report.kategori),
                                selected: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        MapFloatingControlButton(
                          icon: Icons.layers_rounded,
                          tooltip: 'Ganti lapisan peta (${_layer.label})',
                          active: _layer == AspiraMapLayer.standard,
                          onPressed: _toggleLayer,
                        ),
                        const SizedBox(height: 8),
                        MapFloatingControlButton(
                          icon: Icons.my_location_rounded,
                          tooltip: 'Pusatkan ke titik aduan',
                          onPressed: () => _moveTo(point, 17.0),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        MapFloatingControlButton(
                          icon: Icons.add_rounded,
                          tooltip: 'Perbesar peta',
                          onPressed: () => _moveTo(
                            point,
                            (_zoom + 1).clamp(12.0, 19.0),
                          ),
                        ),
                        const SizedBox(height: 8),
                        MapFloatingControlButton(
                          icon: Icons.remove_rounded,
                          tooltip: 'Perkecil peta',
                          onPressed: () => _moveTo(
                            point,
                            (_zoom - 1).clamp(12.0, 19.0),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 72,
                    bottom: 12,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: MapAttributionPill(layer: _layer),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                coords,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  shape: const StadiumBorder(),
                  minimumSize: const Size(0, 48),
                ),
                onPressed: () => _openExternalMaps(
                  context,
                  latitude: report.latitude,
                  longitude: report.longitude,
                ),
                icon: const Icon(Icons.map_outlined, size: 18),
                label: const Text('Buka di Maps'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Dialog peta layar penuh untuk memeriksa titik lokasi aduan lebih detail.
Future<void> showAdminFullscreenMapDialog(
  BuildContext context, {
  required Report report,
  AspiraMapLayer initialLayer = AspiraMapLayer.satellite,
  TileProvider? tileProvider,
}) async {
  if (_hasActiveFullscreenMap()) return;
  final token = Object();
  _activeFullscreenMapToken = token;
  _activeFullscreenMapNavigator = WeakReference(
    Navigator.of(context, rootNavigator: true),
  );
  try {
    await showDialog<void>(
      context: context,
      builder: (_) => _AdminFullscreenMapDialog(
        report: report,
        initialLayer: initialLayer,
        tileProvider: tileProvider,
        instanceToken: token,
      ),
    );
  } finally {
    if (identical(_activeFullscreenMapToken, token)) {
      _activeFullscreenMapToken = null;
      _activeFullscreenMapNavigator = null;
    }
  }
}

class _AdminFullscreenMapDialog extends StatefulWidget {
  const _AdminFullscreenMapDialog({
    required this.report,
    required this.initialLayer,
    required this.instanceToken,
    this.tileProvider,
  });

  final Report report;
  final AspiraMapLayer initialLayer;
  final Object instanceToken;
  final TileProvider? tileProvider;

  @override
  State<_AdminFullscreenMapDialog> createState() =>
      _AdminFullscreenMapDialogState();
}

class _AdminFullscreenMapDialogState extends State<_AdminFullscreenMapDialog> {
  late final MapController _mapController;
  late AspiraMapLayer _layer;
  double _zoom = 17.0;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _layer = widget.initialLayer;
  }

  @override
  void dispose() {
    if (identical(_activeFullscreenMapToken, widget.instanceToken)) {
      _activeFullscreenMapToken = null;
      _activeFullscreenMapNavigator = null;
    }
    _mapController.dispose();
    super.dispose();
  }

  void _moveTo(LatLng center, double zoom) {
    if (!_mapReady) return;
    _mapController.move(center, zoom);
    setState(() => _zoom = zoom);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final report = widget.report;
    final point = LatLng(report.latitude, report.longitude);
    final coords = _formatCoords(report.latitude, report.longitude);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 1040,
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: tokens.surfaceCard,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: tokens.glassBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Peta lokasi · ${report.kode ?? report.id}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: tokens.textPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          report.alamat ?? 'Alamat belum tersedia',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AdminGlassIconButton(
                    icon: Icons.close_rounded,
                    tooltip: 'Tutup peta',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: tokens.glassBorder),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: point,
                          initialZoom: _zoom,
                          minZoom: 12,
                          maxZoom: 19,
                          onMapReady: () => _mapReady = true,
                          onPositionChanged: (camera, _) => _zoom = camera.zoom,
                        ),
                        children: [
                          ...buildAspiraMapTileLayers(
                            layer: _layer,
                            tileProvider: widget.tileProvider,
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: point,
                                width: 48,
                                height: 52,
                                alignment: Alignment.topCenter,
                                child: Semantics(
                                  label: 'Titik lokasi aduan',
                                  child: GoogleMapsTeardropPin(
                                    color: StatusColors.forStatus(
                                      report.status,
                                    ),
                                    icon: adminCategoryIcon(report.kategori),
                                    selected: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            MapFloatingControlButton(
                              icon: Icons.layers_rounded,
                              tooltip: 'Ganti lapisan peta (${_layer.label})',
                              active: _layer == AspiraMapLayer.standard,
                              onPressed: () =>
                                  setState(() => _layer = _layer.toggled),
                            ),
                            const SizedBox(height: 8),
                            MapFloatingControlButton(
                              icon: Icons.my_location_rounded,
                              tooltip: 'Pusatkan ke titik aduan',
                              onPressed: () => _moveTo(point, 17.0),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            MapFloatingControlButton(
                              icon: Icons.add_rounded,
                              tooltip: 'Perbesar peta',
                              onPressed: () => _moveTo(
                                point,
                                (_zoom + 1).clamp(12.0, 19.0),
                              ),
                            ),
                            const SizedBox(height: 8),
                            MapFloatingControlButton(
                              icon: Icons.remove_rounded,
                              tooltip: 'Perkecil peta',
                              onPressed: () => _moveTo(
                                point,
                                (_zoom - 1).clamp(12.0, 19.0),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 12,
                        right: 72,
                        bottom: 12,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: MapAttributionPill(layer: _layer),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    coords,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: () => _openExternalMaps(
                      context,
                      latitude: report.latitude,
                      longitude: report.longitude,
                    ),
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: const Text('Buka di Maps'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu ringkasan metadata & deskripsi lengkap aduan untuk petugas.
class AdminReportDetailsCard extends StatelessWidget {
  const AdminReportDetailsCard({required this.report, super.key});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final updatedChanged =
        report.diperbaruiPada.difference(report.dibuatPada).inMinutes.abs() > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AdminSectionLabel('Detail laporan'),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: tokens.glass,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: tokens.glassBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _MetaPill(
                    icon: adminCategoryIcon(report.kategori),
                    label: report.kategori.label,
                  ),
                  _MetaPill(
                    icon: Icons.person_outline_rounded,
                    label: report.pelaporDisamarkan ?? 'Warga',
                  ),
                  _MetaPill(
                    icon: Icons.favorite_border_rounded,
                    label: '${report.jumlahDukungan} dukungan',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                report.deskripsi,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Dilaporkan ${formatShortDateTimeId(report.dibuatPada)}',
                style: TextStyle(
                  fontSize: 12,
                  color: tokens.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (updatedChanged) ...[
                const SizedBox(height: 2),
                Text(
                  'Diperbarui ${formatShortDateTimeId(report.diperbaruiPada)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: tokens.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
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

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: tokens.surfaceVariant,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: tokens.textPrimary),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Riwayat perubahan status beserta nama petugas dan catatan tindak lanjut.
class AdminReportTimelineSection extends StatelessWidget {
  const AdminReportTimelineSection({required this.entries, super.key});

  final List<StatusHistoryEntry> entries;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminSectionLabel('Riwayat status (${entries.length})'),
        const SizedBox(height: 10),
        if (entries.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.glass,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: tokens.glassBorder),
            ),
            child: Text(
              'Belum ada riwayat perubahan status.',
              style: TextStyle(fontSize: 13, color: tokens.textMuted),
            ),
          )
        else
          for (var i = 0; i < entries.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == entries.length - 1 ? 0 : 8),
              child: _TimelineEntryCard(
                entry: entries[i],
                isLatest: i == entries.length - 1,
              ),
            ),
      ],
    );
  }
}

class _TimelineEntryCard extends StatelessWidget {
  const _TimelineEntryCard({required this.entry, required this.isLatest});

  final StatusHistoryEntry entry;
  final bool isLatest;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final note = entry.catatan?.trim();
    final adminName = entry.adminNama?.trim();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isLatest ? tokens.glassRose : tokens.glass,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isLatest ? tokens.accent.withValues(alpha: 0.4) : tokens.glassBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(status: entry.status),
              Text(
                formatShortDateTimeId(entry.dibuatPada),
                style: TextStyle(
                  fontSize: 12,
                  color: tokens.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          if (adminName != null && adminName.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Petugas: $adminName',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary,
              ),
            ),
          ],
          if (note != null && note.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              note,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: tokens.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
