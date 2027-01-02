// ============================================================================
// ASPIRA — Shell navigasi adaptif 3 bentuk (RANCANGAN §3.4 & §7)
// ----------------------------------------------------------------------------
//   compact  (< 600 px)  → Floating Glass Dock dengan kapsul geser halus
//   medium   (600–840)   → NavigationRail kiri
//   expanded (>= 840)    → Sidebar kaca permanen (240 px) dengan indikator aktif
// ============================================================================

import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/breakpoints.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../features/auth/data/auth_repository.dart';
import 'aspira_logo.dart';

class _NavItem {
  const _NavItem({
    required this.label,
    this.compactLabel,
    required this.route,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final String? compactLabel;
  final String route;
  final IconData icon;
  final IconData selectedIcon;

  String get shortLabel => compactLabel ?? label;
}

const List<_NavItem> _wargaItems = [
  _NavItem(
    label: 'Beranda',
    route: Routes.beranda,
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
  ),
  _NavItem(
    label: 'Peta',
    route: Routes.peta,
    icon: Icons.map_outlined,
    selectedIcon: Icons.map_rounded,
  ),
  _NavItem(
    label: 'Lapor',
    route: Routes.lapor,
    icon: Icons.add_circle_outline_rounded,
    selectedIcon: Icons.add_circle_rounded,
  ),
  _NavItem(
    label: 'Aspirasi',
    route: Routes.aspirasi,
    icon: Icons.favorite_outline_rounded,
    selectedIcon: Icons.favorite_rounded,
  ),
  _NavItem(
    label: 'Profil',
    route: Routes.profil,
    icon: Icons.person_outline_rounded,
    selectedIcon: Icons.person_rounded,
  ),
];

const List<_NavItem> _adminItems = [
  _NavItem(
    label: 'Dasbor',
    route: Routes.admin,
    icon: Icons.bar_chart_rounded,
    selectedIcon: Icons.bar_chart_rounded,
  ),
  _NavItem(
    label: 'Kelola laporan',
    compactLabel: 'Laporan',
    route: Routes.adminLaporan,
    icon: Icons.description_outlined,
    selectedIcon: Icons.description_rounded,
  ),
  _NavItem(
    label: 'Kelola aspirasi',
    compactLabel: 'Aspirasi',
    route: Routes.adminAspirasi,
    icon: Icons.favorite_outline_rounded,
    selectedIcon: Icons.favorite_rounded,
  ),
  _NavItem(
    label: 'Pengaturan',
    route: Routes.adminPengaturan,
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings_rounded,
  ),
];

String _officerInitials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'AD';
  if (parts.length == 1) {
    final word = parts.first;
    return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
  }
  return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
}

class AppShell extends ConsumerWidget {
  const AppShell({
    required this.isAdmin,
    required this.currentLocation,
    required this.child,
    this.navigationShell,
    super.key,
  });

  final bool isAdmin;
  final String currentLocation;
  final Widget child;
  final StatefulNavigationShell? navigationShell;

  int _selectedIndex(List<_NavItem> items) {
    final shell = navigationShell;
    if (shell != null &&
        shell.currentIndex >= 0 &&
        shell.currentIndex < items.length) {
      return shell.currentIndex;
    }
    for (var i = 0; i < items.length; i++) {
      final route = items[i].route;
      if (currentLocation == route) return i;
      if (route != Routes.admin && currentLocation.startsWith('$route/')) {
        return i;
      }
    }
    if (!isAdmin && currentLocation == Routes.laporanSaya) return 0;
    if (!isAdmin && currentLocation.startsWith('/laporan/')) return 0;
    return 0;
  }

  void _onDestinationTap(
    BuildContext context,
    List<_NavItem> items,
    int index,
  ) {
    HapticFeedback.selectionClick();
    final shell = navigationShell;
    if (shell != null) {
      shell.goBranch(index, initialLocation: index == shell.currentIndex);
      return;
    }
    GoRouter.maybeOf(context)?.go(items[index].route);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = isAdmin ? _adminItems : _wargaItems;
    final selectedIndex = _selectedIndex(items);
    final tokens = AspiraThemeTokens.of(context);
    final profile = isAdmin ? ref.watch(currentProfileProvider) : null;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return ResponsiveBuilder(
      builder: (context, size) {
        if (size.isCompact) {
          if (!isAdmin) {
            final hideDock = currentLocation.startsWith('/laporan/');
            return Scaffold(
              extendBody: true,
              resizeToAvoidBottomInset: false,
              body: child,
              bottomNavigationBar: IgnorePointer(
                ignoring: hideDock,
                child: AnimatedSlide(
                  offset: hideDock ? const Offset(0, 1.35) : Offset.zero,
                  duration: Duration(milliseconds: reduceMotion ? 120 : 240),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: hideDock ? 0.0 : 1.0,
                    duration: Duration(milliseconds: reduceMotion ? 120 : 200),
                    child: _WargaGlassDock(
                      items: items,
                      selectedIndex: selectedIndex,
                      onSelect: (i) => _onDestinationTap(context, items, i),
                    ),
                  ),
                ),
              ),
            );
          }

          return Scaffold(
            extendBody: true,
            resizeToAvoidBottomInset: false,
            body: child,
            bottomNavigationBar: _AdminGlassDock(
              items: items,
              selectedIndex: selectedIndex,
              onSelect: (i) => _onDestinationTap(context, items, i),
            ),
          );
        }

        if (size.isMedium) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  backgroundColor: tokens.sidebarBg,
                  selectedIndex: selectedIndex,
                  labelType: NavigationRailLabelType.all,
                  onDestinationSelected: (i) =>
                      _onDestinationTap(context, items, i),
                  leading: Padding(
                    padding: const EdgeInsets.only(top: 16, bottom: 12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: Image.asset(
                        'assets/images/aspira-ikon.png',
                        width: 40,
                        height: 40,
                        semanticLabel: 'ASPIRA',
                      ),
                    ),
                  ),
                  destinations: [
                    for (final item in items)
                      NavigationRailDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selectedIcon),
                        label: Text(item.shortLabel),
                      ),
                  ],
                ),
                VerticalDivider(width: 1, color: tokens.glassBorder),
                Expanded(child: child),
              ],
            ),
          );
        }

        // Expanded (>= 840 px): sidebar kaca permanen (240 px)
        return Scaffold(
          body: Row(
            children: [
              SizedBox(
                width: 240,
                child: Material(
                  color: tokens.sidebarBg,
                  child: SafeArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AspiraLogo(width: 136),
                              Padding(
                                padding: const EdgeInsets.only(left: 2, top: 4),
                                child: Text(
                                  isAdmin ? 'Desa Cantilan' : 'Lapor Warga',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.sidebarInactiveFg,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                          child: Text(
                            'MENU UTAMA',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.7,
                              color: tokens.sidebarInactiveFg,
                            ),
                          ),
                        ),
                        for (var i = 0; i < items.length; i++)
                          _SidebarNavItem(
                            item: items[i],
                            active: i == selectedIndex,
                            onTap: () => _onDestinationTap(context, items, i),
                          ),
                        if (isAdmin) ...[
                          const Spacer(),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                            child: _AdminSidebarFooterCard(
                              name: profile?.nama ?? 'Admin',
                              onTap: () => _onDestinationTap(context, items, 3),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              VerticalDivider(width: 1, color: tokens.glassBorder),
              Expanded(child: child),
            ],
          ),
        );
      },
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  const _SidebarNavItem({
    required this.item,
    required this.active,
    required this.onTap,
  });

  final _NavItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = Duration(milliseconds: reduceMotion ? 100 : 220);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: active ? tokens.sidebarActiveBg : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: active ? tokens.glassBorder : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                AnimatedScale(
                  scale: active && !reduceMotion ? 1.06 : 1.0,
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    active ? item.selectedIcon : item.icon,
                    size: 20,
                    color: active
                        ? tokens.sidebarActiveFg
                        : tokens.sidebarInactiveFg,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AnimatedDefaultTextStyle(
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: active
                          ? tokens.sidebarActiveFg
                          : tokens.sidebarInactiveFg,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    ),
                    child: Text(item.label),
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

class _AdminSidebarFooterCard extends StatelessWidget {
  const _AdminSidebarFooterCard({
    required this.name,
    required this.onTap,
  });

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Material(
      color: tokens.glass,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: tokens.glassBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: tokens.accentContainer,
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.glassBorder),
                ),
                child: Center(
                  child: Text(
                    _officerInitials(name),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: tokens.onAccentContainer,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Admin · Aktif',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: tokens.sidebarInactiveFg,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminGlassDock extends StatelessWidget {
  const _AdminGlassDock({
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<_NavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final pillDuration = Duration(milliseconds: reduceMotion ? 120 : 280);
    final microDuration = Duration(milliseconds: reduceMotion ? 100 : 220);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(34),
            boxShadow: [
              BoxShadow(
                color: tokens.dockShadow,
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(34),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                height: 68,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                decoration: BoxDecoration(
                  color: tokens.dockBg,
                  borderRadius: BorderRadius.circular(34),
                  border: Border.all(color: tokens.dockBorder),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final slotWidth = constraints.maxWidth / items.length;
                    return Stack(
                      children: [
                        AnimatedPositioned(
                          duration: pillDuration,
                          curve: Curves.easeOutCubic,
                          left: selectedIndex * slotWidth,
                          top: 0,
                          bottom: 0,
                          width: slotWidth,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              key: const ValueKey('admin-dock-pill'),
                              decoration: BoxDecoration(
                                color: tokens.dockActiveBg,
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(
                                  color: tokens.dockActiveBorder,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < items.length; i++)
                                Expanded(
                                  child: Material(
                                    key: ValueKey('admin-dock-item-$i'),
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(26),
                                      onTap: () => onSelect(i),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          AnimatedScale(
                                            scale: i == selectedIndex &&
                                                    !reduceMotion
                                                ? 1.06
                                                : 1.0,
                                            duration: microDuration,
                                            curve: Curves.easeOutCubic,
                                            child: Icon(
                                              i == selectedIndex
                                                  ? items[i].selectedIcon
                                                  : items[i].icon,
                                              size: 22,
                                              color: i == selectedIndex
                                                  ? tokens.dockActiveFg
                                                  : tokens.dockInactiveFg,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          AnimatedDefaultTextStyle(
                                            duration: microDuration,
                                            curve: Curves.easeOutCubic,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: i == selectedIndex
                                                  ? FontWeight.w600
                                                  : FontWeight.w500,
                                              color: i == selectedIndex
                                                  ? tokens.dockActiveFg
                                                  : tokens.dockInactiveFg,
                                            ),
                                            child: Text(items[i].shortLabel),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WargaGlassDock extends StatefulWidget {
  const _WargaGlassDock({
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<_NavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  State<_WargaGlassDock> createState() => _WargaGlassDockState();
}

class _WargaGlassDockState extends State<_WargaGlassDock> {
  int _lastSideIndex = 0;

  @override
  void initState() {
    super.initState();
    if (widget.selectedIndex != 2) {
      _lastSideIndex = widget.selectedIndex;
    }
  }

  @override
  void didUpdateWidget(covariant _WargaGlassDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex != 2) {
      _lastSideIndex = widget.selectedIndex;
    }
  }

  double _pillLeftFor(int index, double sideWidth) {
    return switch (index) {
      0 => 0,
      1 => sideWidth,
      3 => 2 * sideWidth + 64,
      4 => 3 * sideWidth + 64,
      _ => _pillLeftFor(_lastSideIndex, sideWidth),
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final pillDuration = Duration(milliseconds: reduceMotion ? 120 : 280);
    final microDuration = Duration(milliseconds: reduceMotion ? 100 : 220);
    final onLapor = widget.selectedIndex == 2;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(34),
            boxShadow: [
              BoxShadow(
                color: tokens.dockShadow,
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(34),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                height: 68,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                decoration: BoxDecoration(
                  color: tokens.dockBg,
                  borderRadius: BorderRadius.circular(34),
                  border: Border.all(color: tokens.dockBorder),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const centerSlot = 64.0;
                    final sideWidth = (constraints.maxWidth - centerSlot) / 4;
                    final pillLeft = _pillLeftFor(
                      onLapor ? _lastSideIndex : widget.selectedIndex,
                      sideWidth,
                    );

                    return Stack(
                      children: [
                        AnimatedPositioned(
                          duration: pillDuration,
                          curve: Curves.easeOutCubic,
                          left: pillLeft,
                          top: 0,
                          bottom: 0,
                          width: sideWidth,
                          child: IgnorePointer(
                            child: AnimatedOpacity(
                              opacity: onLapor ? 0.0 : 1.0,
                              duration: const Duration(milliseconds: 180),
                              child: DecoratedBox(
                                key: const ValueKey('warga-dock-pill'),
                                decoration: BoxDecoration(
                                  color: tokens.dockActiveBg,
                                  borderRadius: BorderRadius.circular(26),
                                  border: Border.all(
                                    color: tokens.dockActiveBorder,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              for (var i = 0; i < widget.items.length; i++)
                                if (widget.items[i].route == Routes.lapor)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    child: Tooltip(
                                      message: 'Buat laporan baru',
                                      child: AnimatedScale(
                                        scale: onLapor && !reduceMotion
                                            ? 1.06
                                            : 1.0,
                                        duration: microDuration,
                                        curve: Curves.easeOutCubic,
                                        child: AnimatedContainer(
                                          duration: microDuration,
                                          curve: Curves.easeOutCubic,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            boxShadow: onLapor
                                                ? [
                                                    BoxShadow(
                                                      color: tokens.accent
                                                          .withValues(
                                                            alpha: tokens.isDark
                                                                ? 0.34
                                                                : 0.28,
                                                          ),
                                                      blurRadius: 14,
                                                      offset: const Offset(
                                                        0,
                                                        6,
                                                      ),
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                          child: Material(
                                            color: tokens.accent,
                                            shape: CircleBorder(
                                              side: BorderSide(
                                                color: onLapor
                                                    ? Colors.white.withValues(
                                                        alpha: 0.48,
                                                      )
                                                    : Colors.transparent,
                                                width: 1.5,
                                              ),
                                            ),
                                            child: InkWell(
                                              customBorder:
                                                  const CircleBorder(),
                                              onTap: () => widget.onSelect(i),
                                              child: SizedBox(
                                                width: 52,
                                                height: 52,
                                                child: Icon(
                                                  Icons.add_rounded,
                                                  size: 28,
                                                  color: tokens.onAccent,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  Expanded(
                                    child: Material(
                                      key: ValueKey('warga-dock-item-$i'),
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(26),
                                        onTap: () => widget.onSelect(i),
                                        child: SizedBox.expand(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              AnimatedScale(
                                                scale: i == widget.selectedIndex &&
                                                        !reduceMotion
                                                    ? 1.06
                                                    : 1.0,
                                                duration: microDuration,
                                                curve: Curves.easeOutCubic,
                                                child: Icon(
                                                  i == widget.selectedIndex
                                                      ? widget
                                                            .items[i]
                                                            .selectedIcon
                                                      : widget.items[i].icon,
                                                  size: 22,
                                                  color:
                                                      i == widget.selectedIndex
                                                          ? tokens.dockActiveFg
                                                          : tokens
                                                                .dockInactiveFg,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              AnimatedDefaultTextStyle(
                                                duration: microDuration,
                                                curve: Curves.easeOutCubic,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight:
                                                      i == widget.selectedIndex
                                                          ? FontWeight.w600
                                                          : FontWeight.w500,
                                                  color:
                                                      i == widget.selectedIndex
                                                          ? tokens.dockActiveFg
                                                          : tokens
                                                                .dockInactiveFg,
                                                ),
                                                child: Text(
                                                  widget.items[i].shortLabel,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
