// ============================================================================
// ASPIRA — Gaya & Widget Peta Bersama (Google Maps Satelit Hybrid / Standar)
// ----------------------------------------------------------------------------
// Dipakai oleh `PetaPage` (#9) dan `LocationPickerMap` (Langkah 3 Lapor).
// Selaras desain FigCraft `03 · Layar Warga — Peta` dan RANCANGAN.md §7, §13, §15.
// ============================================================================

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';

/// Provider opsional [TileProvider] agar uji widget dapat mengganti tile jaringan
/// tanpa mengubah perilaku produksi (`null` memakai bawaan `flutter_map`).
final mapTileProviderProvider = Provider<TileProvider?>((ref) => null);

/// Identitas aplikasi resmi sesuai `applicationId` / `PRODUCT_BUNDLE_IDENTIFIER`.
const String kAspiraMapUserAgent = 'id.ac.aspira.aspira';

/// Pilihan lapisan peta: Satelit Hybrid (default, gaya Google Maps) atau Standar OSM.
enum AspiraMapLayer {
  satellite,
  standard,
}

extension AspiraMapLayerX on AspiraMapLayer {
  String get label => switch (this) {
    AspiraMapLayer.satellite => 'Satelit',
    AspiraMapLayer.standard => 'Standar',
  };

  String get attribution => switch (this) {
    AspiraMapLayer.satellite => 'Citra © Esri, Maxar, Earthstar',
    AspiraMapLayer.standard => '© OpenStreetMap contributors',
  };

  AspiraMapLayer get toggled => switch (this) {
    AspiraMapLayer.satellite => AspiraMapLayer.standard,
    AspiraMapLayer.standard => AspiraMapLayer.satellite,
  };
}

/// Menyusun daftar `TileLayer` sesuai lapisan peta yang aktif.
///
/// Penting: ArcGIS MapServer memakai urutan `{z}/{y}/{x}`, bukan `{z}/{x}/{y}`.
List<Widget> buildAspiraMapTileLayers({
  required AspiraMapLayer layer,
  TileProvider? tileProvider,
}) {
  if (layer == AspiraMapLayer.satellite) {
    return [
      TileLayer(
        key: const ValueKey('tile-esri-imagery'),
        urlTemplate:
            'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
        userAgentPackageName: kAspiraMapUserAgent,
        tileProvider: tileProvider,
        maxNativeZoom: 18,
        evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
      ),
      TileLayer(
        key: const ValueKey('tile-esri-transportation'),
        urlTemplate:
            'https://services.arcgisonline.com/ArcGIS/rest/services/Reference/World_Transportation/MapServer/tile/{z}/{y}/{x}',
        userAgentPackageName: kAspiraMapUserAgent,
        tileProvider: tileProvider,
        maxNativeZoom: 18,
        evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
      ),
      TileLayer(
        key: const ValueKey('tile-esri-boundaries'),
        urlTemplate:
            'https://services.arcgisonline.com/ArcGIS/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}',
        userAgentPackageName: kAspiraMapUserAgent,
        tileProvider: tileProvider,
        maxNativeZoom: 18,
        evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
      ),
    ];
  }

  return [
    TileLayer(
      key: const ValueKey('tile-osm-standard'),
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: kAspiraMapUserAgent,
      tileProvider: tileProvider,
      maxNativeZoom: 19,
      evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
    ),
  ];
}

/// Pil atribusi gelap tipis khas Google Maps agar selalu terbaca di atas citra.
class MapAttributionPill extends StatelessWidget {
  const MapAttributionPill({required this.layer, super.key});

  final AspiraMapLayer layer;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xB30C0B10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          layer.attribution,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Color(0xFFF6F3F8),
          ),
        ),
      ),
    );
  }
}

/// Pin tetes air bergaya Google Maps dengan bingkai putih, warna status,
/// ikon kategori di tengah, dan area sentuh minimal 48×48 dp.
class GoogleMapsTeardropPin extends StatelessWidget {
  const GoogleMapsTeardropPin({
    required this.color,
    required this.icon,
    required this.selected,
    this.highlightBorder,
    super.key,
  });

  final Color color;
  final IconData icon;
  final bool selected;
  final Color? highlightBorder;

  @override
  Widget build(BuildContext context) {
    final borderColor = selected ? (highlightBorder ?? Colors.white) : Colors.white;
    final pinWidth = selected ? 38.0 : 32.0;
    final pinHeight = selected ? 48.0 : 40.0;

    return AnimatedScale(
      scale: selected ? 1.08 : 1.0,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        width: 48,
        height: 52,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: pinWidth,
            height: pinHeight,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                CustomPaint(
                  size: Size(pinWidth, pinHeight),
                  painter: _TeardropPinPainter(
                    fillColor: color,
                    borderColor: borderColor,
                    borderWidth: selected ? 2.6 : 2.0,
                    shadowAlpha: selected ? 0.45 : 0.30,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(top: selected ? 7 : 6),
                  child: Icon(
                    icon,
                    size: selected ? 19 : 16,
                    color: Colors.white,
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

class _TeardropPinPainter extends CustomPainter {
  const _TeardropPinPainter({
    required this.fillColor,
    required this.borderColor,
    required this.borderWidth,
    required this.shadowAlpha,
  });

  final Color fillColor;
  final Color borderColor;
  final double borderWidth;
  final double shadowAlpha;

  Path _buildPinPath(Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final r = w * 0.46;
    final cy = r + 1.5;

    final path = Path()
      ..moveTo(cx, h - 1.5)
      ..cubicTo(
        cx - w * 0.14,
        h * 0.72,
        cx - r,
        cy + r * 0.52,
        cx - r,
        cy,
      )
      ..arcToPoint(
        Offset(cx + r, cy),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..cubicTo(
        cx + r,
        cy + r * 0.52,
        cx + w * 0.14,
        h * 0.72,
        cx,
        h - 1.5,
      )
      ..close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildPinPath(size);
    canvas.drawShadow(
      path,
      Color.fromRGBO(0, 0, 0, shadowAlpha),
      selectedShadowElevation(shadowAlpha),
      true,
    );

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(path, fillPaint);

    final strokePaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    canvas.drawPath(path, strokePaint);
  }

  double selectedShadowElevation(double alpha) => alpha > 0.35 ? 6.0 : 4.0;

  @override
  bool shouldRepaint(covariant _TeardropPinPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.borderWidth != borderWidth ||
        oldDelegate.shadowAlpha != shadowAlpha;
  }
}

/// Tombol kontrol bulat mengapung minimal 48×48 dp di atas peta.
class MapFloatingControlButton extends StatelessWidget {
  const MapFloatingControlButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.active = false,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Tooltip(
      message: tooltip,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.20),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: active
              ? tokens.accent
              : tokens.surfaceCard.withValues(alpha: 0.94),
          shape: CircleBorder(
            side: BorderSide(
              color: active ? tokens.accent : tokens.glassBorder,
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(
                icon,
                size: 21,
                color: active ? tokens.onAccent : tokens.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Titik lokasi saya bergaya Google Maps (biru + halo radial lembut + cincin putih).
class MapUserLocationDot extends StatelessWidget {
  const MapUserLocationDot({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        width: 56,
        height: 56,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Color(0x4D4285F4),
                    Color(0x144285F4),
                    Color(0x004285F4),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
            ),
            Container(
              width: 16,
              height: 16,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Container(
                width: 11,
                height: 11,
                decoration: const BoxDecoration(
                  color: Color(0xFF4285F4),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
