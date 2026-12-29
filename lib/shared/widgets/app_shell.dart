// ============================================================================
// ASPIRA — Shell navigasi adaptif 3 bentuk (RANCANGAN §3.4 & §7)
// ----------------------------------------------------------------------------
//   compact  (< 600 px)  → Floating Glass Dock (Warga) / NavigationBar (Admin)
//   medium   (600–840)   → NavigationRail kiri
//   expanded (>= 840)    → Sidebar permanen (240 px)
// ============================================================================

import 'dart:ui' show ImageFilter;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/breakpoints.dart';
import '../../app/router.dart';
import '../../app/theme.dart';

class _NavItem {
  const _NavItem({
    required this.label,
    required this.route,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final String route;
  final IconData icon;
  final IconData selectedIcon;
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
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard_rounded,
  ),
  _NavItem(
    label: 'Laporan',
    route: Routes.adminLaporan,
    icon: Icons.assignment_outlined,
    selectedIcon: Icons.assignment_rounded,
  ),
  _NavItem(
    label: 'Aspirasi',
    route: Routes.adminAspirasi,
    icon: Icons.forum_outlined,
    selectedIcon: Icons.forum_rounded,
  ),
  _NavItem(
    label: 'Pengaturan',
    route: Routes.adminPengaturan,
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings_rounded,
  ),
];

class AppShell extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final items = isAdmin ? _adminItems : _wargaItems;
    final selectedIndex = _selectedIndex(items);
    final tokens = AspiraThemeTokens.of(context);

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
            body: child,
            bottomNavigationBar: NavigationBar(
              selectedIndex: selectedIndex,
              onDestinationSelected: (i) => context.go(items[i].route),
              destinations: [
                for (final item in items)
                  NavigationDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selectedIcon),
                    label: item.label,
                  ),
              ],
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
                  onDestinationSelected: (i) => context.go(items[i].route),
                  leading: Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 8),
                    child: Text(
                      'ASPIRA',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: tokens.accent,
                      ),
                    ),
                  ),
                  destinations: [
                    for (final item in items)
                      NavigationRailDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selectedIcon),
                        label: Text(item.label),
                      ),
                  ],
                ),
                VerticalDivider(width: 1, color: tokens.glassBorder),
                Expanded(child: child),
              ],
            ),
          );
        }

        // Expanded (>= 840 px): sidebar permanen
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
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ASPIRA',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.accent,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isAdmin
                                    ? 'Panel Admin Desa'
                                    : 'Lapor Warga & Aspirasi',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: tokens.sidebarInactiveFg,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Divider(height: 1, color: tokens.glassBorder),
                        const SizedBox(height: 8),
                        for (var i = 0; i < items.length; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 2,
                            ),
                            child: ListTile(
                              selected: i == selectedIndex,
                              minVerticalPadding: 12,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              selectedTileColor: tokens.sidebarActiveBg,
                              iconColor: tokens.sidebarInactiveFg,
                              selectedColor: tokens.sidebarActiveFg,
                              leading: Icon(
                                i == selectedIndex
                                    ? items[i].selectedIcon
                                    : items[i].icon,
                              ),
                              title: Text(
                                items[i].label,
                                style: TextStyle(
                                  color: i == selectedIndex
                                      ? tokens.sidebarActiveFg
                                      : tokens.sidebarInactiveFg,
                                  fontWeight: i == selectedIndex
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                              onTap: () => context.go(items[i].route),
                            ),
                          ),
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
                                onTap: () => context.go(items[i].route),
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
                              onTap: () => context.go(items[i].route),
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
                                      items[i].label,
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
