// ============================================================================
// ASPIRA — Shell navigasi adaptif 3 bentuk (RANCANGAN §3.4 & §7)
// ----------------------------------------------------------------------------
//   compact  (< 600 px)  → Floating Glass Dock (Warga & Admin)
//   medium   (600–840)   → NavigationRail kiri
//   expanded (>= 840)    → Sidebar kaca permanen (240 px)
// ============================================================================

import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/breakpoints.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../features/auth/data/auth_repository.dart';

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
    super.key,
  });

  final bool isAdmin;
  final String currentLocation;
  final Widget child;

  int _selectedIndex(List<_NavItem> items) {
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = isAdmin ? _adminItems : _wargaItems;
    final selectedIndex = _selectedIndex(items);
    final tokens = AspiraThemeTokens.of(context);
    final profile = isAdmin ? ref.watch(currentProfileProvider) : null;

    return ResponsiveBuilder(
      builder: (context, size) {
        if (size.isCompact) {
          if (!isAdmin) {
            final hideDock = currentLocation.startsWith('/laporan/');
            return Scaffold(
              extendBody: !hideDock,
              body: child,
              bottomNavigationBar: hideDock
                  ? null
                  : _WargaGlassDock(items: items, selectedIndex: selectedIndex),
            );
          }

          return Scaffold(
            extendBody: true,
            body: child,
            bottomNavigationBar: _AdminGlassDock(
              items: items,
              selectedIndex: selectedIndex,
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
                      GoRouter.maybeOf(context)?.go(items[i].route),
                  leading: Padding(
                    padding: const EdgeInsets.only(top: 16, bottom: 12),
                    child: _BrandLogoBox(tokens: tokens, size: 40),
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
                          child: Row(
                            children: [
                              _BrandLogoBox(tokens: tokens, size: 40),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'ASPIRA',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.3,
                                        color: tokens.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      isAdmin ? 'Desa Cantilan' : 'Lapor Warga',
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
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 3,
                            ),
                            child: Material(
                              color: i == selectedIndex
                                  ? tokens.sidebarActiveBg
                                  : Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(
                                  color: i == selectedIndex
                                      ? tokens.glassBorder
                                      : Colors.transparent,
                                ),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => GoRouter.maybeOf(
                                  context,
                                )?.go(items[i].route),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 48,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          i == selectedIndex
                                              ? items[i].selectedIcon
                                              : items[i].icon,
                                          size: 20,
                                          color: i == selectedIndex
                                              ? tokens.sidebarActiveFg
                                              : tokens.sidebarInactiveFg,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            items[i].label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: i == selectedIndex
                                                  ? tokens.sidebarActiveFg
                                                  : tokens.sidebarInactiveFg,
                                              fontWeight: i == selectedIndex
                                                  ? FontWeight.w600
                                                  : FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (isAdmin) ...[
                          const Spacer(),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                            child: _AdminSidebarFooterCard(
                              name: profile?.nama ?? 'Admin',
                              onTap: () => GoRouter.maybeOf(
                                context,
                              )?.go(Routes.adminPengaturan),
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

class _BrandLogoBox extends StatelessWidget {
  const _BrandLogoBox({required this.tokens, required this.size});

  final AspiraThemeTokens tokens;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tokens.accent,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: tokens.accent.withValues(alpha: tokens.isDark ? 0.35 : 0.22),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        Icons.campaign_rounded,
        size: size * 0.52,
        color: tokens.onAccent,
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
  const _AdminGlassDock({required this.items, required this.selectedIndex});

  final List<_NavItem> items;
  final int selectedIndex;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);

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
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: tokens.dockBg,
                  borderRadius: BorderRadius.circular(34),
                  border: Border.all(color: tokens.dockBorder),
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Expanded(
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(26),
                            onTap: () =>
                                GoRouter.maybeOf(context)?.go(items[i].route),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              height: 52,
                              decoration: BoxDecoration(
                                color: i == selectedIndex
                                    ? tokens.dockActiveBg
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(
                                  color: i == selectedIndex
                                      ? tokens.dockActiveBorder
                                      : Colors.transparent,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    i == selectedIndex
                                        ? items[i].selectedIcon
                                        : items[i].icon,
                                    size: 22,
                                    color: i == selectedIndex
                                        ? tokens.dockActiveFg
                                        : tokens.dockInactiveFg,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    items[i].shortLabel,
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
            ),
          ),
        ),
      ),
    );
  }
}

class _WargaGlassDock extends StatelessWidget {
  const _WargaGlassDock({required this.items, required this.selectedIndex});

  final List<_NavItem> items;
  final int selectedIndex;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);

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
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: tokens.dockBg,
                  borderRadius: BorderRadius.circular(34),
                  border: Border.all(color: tokens.dockBorder),
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      if (items[i].route == Routes.lapor)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Tooltip(
                            message: 'Buat laporan baru',
                            child: Material(
                              color: tokens.accent,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => GoRouter.maybeOf(
                                  context,
                                )?.go(items[i].route),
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
                        )
                      else
                        Expanded(
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(26),
                              onTap: () => GoRouter.maybeOf(
                                context,
                              )?.go(items[i].route),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 240),
                                curve: Curves.easeOutCubic,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: i == selectedIndex
                                      ? tokens.dockActiveBg
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(26),
                                  border: Border.all(
                                    color: i == selectedIndex
                                        ? tokens.dockActiveBorder
                                        : Colors.transparent,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      i == selectedIndex
                                          ? items[i].selectedIcon
                                          : items[i].icon,
                                      size: 22,
                                      color: i == selectedIndex
                                          ? tokens.dockActiveFg
                                          : tokens.dockInactiveFg,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      items[i].shortLabel,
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
            ),
          ),
        ),
      ),
    );
  }
}
