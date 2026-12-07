// ============================================================================
// ASPIRA — Breakpoint tata letak adaptif
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §3.4
//
// Tiga bentuk, mengikuti kelas jendela Material 3:
//   compact  (< 600 px)  → NavigationBar bawah + FAB Lapor
//   medium   (600–840)   → NavigationRail kiri
//   expanded (>= 840)    → Sidebar permanen
//
// Satu kerangka, bukan tiga aplikasi. Yang membedakan perilaku adalah PERAN,
// bukan platform.
// ============================================================================

import 'package:flutter/widgets.dart';

enum WindowSize { compact, medium, expanded }

const double kBreakpointMedium = 600;
const double kBreakpointExpanded = 840;

WindowSize windowSizeOf(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  if (width < kBreakpointMedium) return WindowSize.compact;
  if (width < kBreakpointExpanded) return WindowSize.medium;
  return WindowSize.expanded;
}

extension WindowSizeX on WindowSize {
  bool get isCompact => this == WindowSize.compact;
  bool get isMedium => this == WindowSize.medium;
  bool get isExpanded => this == WindowSize.expanded;

  /// Layar lebar: panel admin memakai tata letak tabel, warga memakai
  /// dua kolom. Di bawah ini, semuanya menjadi satu kolom.
  bool get useWideLayout => this != WindowSize.compact;
}

/// Pembungkus praktis agar widget tidak perlu memanggil MediaQuery berulang.
class ResponsiveBuilder extends StatelessWidget {
  const ResponsiveBuilder({required this.builder, super.key});

  final Widget Function(BuildContext context, WindowSize size) builder;

  @override
  Widget build(BuildContext context) => builder(context, windowSizeOf(context));
}
