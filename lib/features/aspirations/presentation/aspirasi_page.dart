// ============================================================================
// ASPIRA — Halaman Aspirasi Warga (Pemilik: @BadotBae, Issue #8)
// ----------------------------------------------------------------------------
// Adaptif compact (< 600 px) & expanded (>= 600 px) dengan cincin tab
// Terbaru/Terpopuler/Selesai, kartu usulan kaca, & form usulan baru.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/theme_provider.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../../reports/presentation/widgets/warga_glass_ui.dart';
import '../data/aspiration_repository.dart';

enum _AspirationTab {
  terbaru('Terbaru'),
  populer('Populer'),
  ditinjau('Ditinjau'),
  selesai('Selesai');

  const _AspirationTab(this.label);
  final String label;
}

/// Warga boleh mengedit/menghapus aspirasi miliknya sendiri selama masih
/// `Ditinjau` dan belum memiliki riwayat perubahan tahap dari admin.
bool canCitizenManageAspiration(Aspiration item, String? currentUserId) {
  return currentUserId != null &&
      item.pembuatId == currentUserId &&
      item.status == AspirationStatus.ditinjau &&
      item.riwayatStatus.isEmpty;
}

class AspirasiPage extends ConsumerStatefulWidget {
  const AspirasiPage({super.key});

  @override
  ConsumerState<AspirasiPage> createState() => _AspirasiPageState();
}

class _AspirasiPageState extends ConsumerState<AspirasiPage> {
  _AspirationTab _tab = _AspirationTab.terbaru;

  AspirationSort get _repoSort => switch (_tab) {
    _AspirationTab.terbaru || _AspirationTab.ditinjau => AspirationSort.terbaru,
    _AspirationTab.populer => AspirationSort.terpopuler,
    _AspirationTab.selesai => AspirationSort.selesai,
  };

  Future<void> _onToggleSupport(Aspiration item) async {
    final profile = ref.read(currentProfileProvider);
    if (profile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesi masuk tidak ditemukan. Silakan masuk kembali.'),
        ),
      );
      return;
    }
    final result = await ref.read(aspirationRepositoryProvider).toggleSupport(
          aspirationId: item.id,
          wargaId: profile.id,
        );
    if (!mounted) return;
    result.when(
      success: (_) {},
      failure: (err) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err.message)),
        );
      },
    );
  }

  Future<void> _onEditAspiration(Aspiration item) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => _EditAspirationSheet(item: item),
    );
    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aspirasi berhasil diperbarui.')),
      );
    }
  }

  Future<void> _confirmDeleteAspiration(Aspiration item) async {
    final deleted = await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteAspirationDialog(item: item),
    );
    if (deleted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aspirasi berhasil dihapus.')),
      );
    }
  }

  void _openDetailSheet(Aspiration item) {
    final p = WargaPalette.of(context);
    final currentUserId = ref.read(currentProfileProvider)?.id;
    final canManage = canCitizenManageAspiration(item, currentUserId);
    final destructiveColor = Theme.of(context).colorScheme.error;

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: p.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: p.glassBorder),
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(child: AspirationStatusBadge(status: item.status)),
                    const SizedBox(width: 8),
                    Material(
                      color: p.glass,
                      shape: CircleBorder(side: BorderSide(color: p.glassBorder)),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(ctx).pop(),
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
                const SizedBox(height: 14),
                Text(
                  item.judul,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.pembuatDisamarkan ?? 'Warga'} · '
                  '${item.jumlahDukungan} dukungan',
                  style: TextStyle(color: p.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 12),
                Text(
                  item.isi,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                StatusStageStepper.aspiration(
                  currentStatus: item.status,
                  compact: true,
                ),
                if (item.riwayatStatus.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Divider(height: 1, color: p.glassBorder),
                  const SizedBox(height: 14),
                  Text(
                    'Riwayat tindak lanjut',
                    style: TextStyle(
                      color: p.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < item.riwayatStatus.length; i++)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: i == item.riwayatStatus.length - 1 ? 0 : 8,
                      ),
                      child: Builder(
                        builder: (context) {
                          final entry = item.riwayatStatus[i];
                          final note = entry.catatan?.trim();
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: p.glass,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: p.glassBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    AspirationStatusBadge(status: entry.status),
                                    Text(
                                      formatShortDateTimeId(entry.dibuatPada),
                                      style: TextStyle(
                                        color: p.textMuted,
                                        fontSize: 12,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                if (note != null && note.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    note,
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 13,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ] else if (item.tanggapan != null &&
                    item.tanggapan!.trim().isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Divider(height: 1, color: p.glassBorder),
                  const SizedBox(height: 14),
                  Text(
                    'Tanggapan Desa Cantilan',
                    style: TextStyle(
                      color: p.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.tanggapan!,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    minimumSize: const Size.fromHeight(52),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _onToggleSupport(item);
                  },
                  icon: Icon(
                    item.didukungOlehSaya
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                  ),
                  label: Text(
                    item.didukungOlehSaya
                        ? 'Didukung (${item.jumlahDukungan})'
                        : 'Dukung usulan (${item.jumlahDukungan})',
                  ),
                ),
                if (canManage) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            foregroundColor: p.textPrimary,
                            side: BorderSide(color: p.glassBorder),
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _onEditAspiration(item);
                          },
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            foregroundColor: destructiveColor,
                            side: BorderSide(
                              color: destructiveColor.withValues(alpha: 0.42),
                            ),
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _confirmDeleteAspiration(item);
                          },
                          icon: const Icon(Icons.delete_outline_rounded, size: 18),
                          label: const Text('Hapus'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openCreateSheet() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => const _CreateAspirationSheet(),
    );
    if (created == true && mounted) {
      final p = WargaPalette.of(context);
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: p.surfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(color: p.glassBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: Color(0x2816A34A),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Color(0xFF4ADE80),
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Usulan dipublikasikan',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Warga lain kini bisa mendukung usulan Anda di halaman Aspirasi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: p.textMuted,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    minimumSize: const Size.fromHeight(52),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Selesai'),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final listAsync = ref.watch(aspirationsListProvider(_repoSort));
    final allAsync = ref.watch(aspirationsListProvider(AspirationSort.terbaru));
    final currentUserId = ref.watch(currentProfileProvider)?.id;
    final p = WargaPalette.of(context);

    return Scaffold(
      backgroundColor: p.background,
      body: WargaAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: listAsync.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorRetryView(
              message: 'Gagal memuat aspirasi: $e',
              onRetry: () =>
                  ref.invalidate(aspirationsListProvider(_repoSort)),
            ),
            data: (rawItems) {
              final items = _tab == _AspirationTab.ditinjau
                  ? rawItems
                      .where((a) => a.status == AspirationStatus.ditinjau)
                      .toList()
                  : rawItems;
              final allItems = allAsync.value ?? rawItems;
              return ResponsiveBuilder(
              builder: (context, size) {
                final wide = size.useWideLayout;
                return ListView(
                  padding: EdgeInsets.fromLTRB(
                    wide ? 24 : 16,
                    wide ? 18 : 12,
                    wide ? 24 : 16,
                    wide ? 32 : 108,
                  ),
                  children: [
                    Row(
                      children: [
                        WargaGlassIconButton(
                          icon: p.isDark
                              ? Icons.dark_mode_outlined
                              : Icons.light_mode_outlined,
                          tooltip: 'Ganti tema',
                          onPressed: () => ref
                              .read(themeModeProvider.notifier)
                              .toggleLightDark(Theme.of(context).brightness),
                        ),
                        const Spacer(),
                        Material(
                          color: p.glass,
                          shape: StadiumBorder(
                            side: BorderSide(color: p.glassBorder),
                          ),
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: _openCreateSheet,
                            child: Container(
                              height: 48,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 18),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Usulan',
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.add_rounded,
                                    size: 20,
                                    color: p.textPrimary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Aspirasi warga',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Desa Cantilan',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.textMuted, fontSize: 13),
                    ),
                    const SizedBox(height: 18),
                    _SortRingRow(
                      selected: _tab,
                      allItems: allItems,
                      onSelected: (t) => setState(() => _tab = t),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Usulan warga',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _tab.label,
                          style: TextStyle(color: p.textMuted, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (items.isEmpty)
                      EmptyStateView(
                        title: 'Belum ada aspirasi di tab ini',
                        message:
                            'Kirim usulan pertama untuk kemajuan Desa Cantilan.',
                        action: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: p.accent,
                            foregroundColor: p.onAccent,
                          ),
                          onPressed: _openCreateSheet,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Tulis usulan baru'),
                        ),
                      )
                    else if (wide)
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final item in items)
                            SizedBox(
                              width: 390,
                              child: _AspirationCard(
                                item: item,
                                canManage: canCitizenManageAspiration(
                                  item,
                                  currentUserId,
                                ),
                                onToggleSupport: () => _onToggleSupport(item),
                                onOpenDetail: () => _openDetailSheet(item),
                                onEdit: () => _onEditAspiration(item),
                                onDelete: () => _confirmDeleteAspiration(item),
                              ),
                            ),
                        ],
                      )
                    else
                      for (final item in items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _AspirationCard(
                            item: item,
                            canManage: canCitizenManageAspiration(
                              item,
                              currentUserId,
                            ),
                            onToggleSupport: () => _onToggleSupport(item),
                            onOpenDetail: () => _openDetailSheet(item),
                            onEdit: () => _onEditAspiration(item),
                            onDelete: () => _confirmDeleteAspiration(item),
                          ),
                        ),
                    const SizedBox(height: 4),
                    _CreatePromptCard(onTap: _openCreateSheet),
                  ],
                );
              },
            );
            },
          ),
        ),
      ),
    );
  }
}

class _SortRingRow extends StatelessWidget {
  const _SortRingRow({
    required this.selected,
    required this.allItems,
    required this.onSelected,
  });

  final _AspirationTab selected;
  final List<Aspiration> allItems;
  final ValueChanged<_AspirationTab> onSelected;

  int _countFor(_AspirationTab t) => switch (t) {
    _AspirationTab.terbaru => allItems.length,
    _AspirationTab.populer =>
      allItems.where((a) => a.jumlahDukungan >= 50).length,
    _AspirationTab.ditinjau =>
      allItems.where((a) => a.status == AspirationStatus.ditinjau).length,
    _AspirationTab.selesai =>
      allItems.where((a) => a.status == AspirationStatus.selesai).length,
  };

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return Row(
      children: [
        for (final t in _AspirationTab.values)
          Expanded(
            child: Builder(
              builder: (context) {
                final active = selected == t;
                return InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => onSelected(t),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        Text(
                          t.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: active ? p.textPrimary : p.textMuted,
                            fontSize: 12,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: 56,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: active ? p.glassRose : p.glass,
                            border: Border.all(
                              width: active ? 2.5 : 1,
                              color: active ? p.gold : p.glassBorder,
                            ),
                          ),
                          child: Text(
                            '${_countFor(t)}',
                            style: TextStyle(
                              color: active ? p.textPrimary : p.textMuted,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _AspirationCard extends StatelessWidget {
  const _AspirationCard({
    required this.item,
    required this.canManage,
    required this.onToggleSupport,
    required this.onOpenDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final Aspiration item;
  final bool canManage;
  final VoidCallback onToggleSupport;
  final VoidCallback onOpenDetail;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  IconData get _icon => switch (item.status) {
    AspirationStatus.diterima => Icons.edit_road_rounded,
    AspirationStatus.diproses => Icons.sync_rounded,
    AspirationStatus.selesai => Icons.task_alt_rounded,
    AspirationStatus.ditinjau => Icons.lightbulb_outline_rounded,
    AspirationStatus.belumDapatDilaksanakan => Icons.description_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final highlighted =
        item.didukungOlehSaya ||
        item.status == AspirationStatus.diterima ||
        item.status == AspirationStatus.diproses ||
        item.status == AspirationStatus.selesai;

    return WargaGlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 24,
      roseTint: highlighted,
      onTap: onOpenDetail,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: highlighted
                      ? Colors.white.withValues(alpha: p.isDark ? 0.94 : 0.96)
                      : p.glassStrong,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _icon,
                  size: 22,
                  color: highlighted ? const Color(0xFF1A1420) : p.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.pembuatDisamarkan ?? 'Warga',
                      style: TextStyle(color: p.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: item.didukungOlehSaya ? p.accentContainer : p.glass,
                shape: StadiumBorder(
                  side: BorderSide(
                    color: item.didukungOlehSaya ? p.accent : p.glassBorder,
                  ),
                ),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: onToggleSupport,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.didukungOlehSaya
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 16,
                          color: item.didukungOlehSaya
                              ? p.onAccentContainer
                              : p.textPrimary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${item.jumlahDukungan}',
                          style: TextStyle(
                            color: item.didukungOlehSaya
                                ? p.onAccentContainer
                                : p.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Flexible(child: AspirationStatusBadge(status: item.status)),
              const SizedBox(width: 8),
              Text(
                'Detail',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.chevron_right_rounded, color: p.textPrimary, size: 18),
            ],
          ),
          if (canManage) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      foregroundColor: p.textPrimary,
                      backgroundColor: p.glass,
                      side: BorderSide(color: p.glassBorder),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      foregroundColor: Theme.of(context).colorScheme.error,
                      backgroundColor: p.glass,
                      side: BorderSide(
                        color: Theme.of(context)
                            .colorScheme
                            .error
                            .withValues(alpha: 0.42),
                      ),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Hapus'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CreatePromptCard extends StatelessWidget {
  const _CreatePromptCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return WargaGlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      borderRadius: 24,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: p.accentContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.campaign_outlined,
              color: p.onAccentContainer,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Punya usulan untuk desa?',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Sampaikan ide Anda',
                  style: TextStyle(color: p.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: p.glassStrong,
              shape: BoxShape.circle,
              border: Border.all(color: p.glassBorder),
            ),
            child: Icon(
              Icons.arrow_forward_rounded,
              color: p.textPrimary,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateAspirationSheet extends ConsumerStatefulWidget {
  const _CreateAspirationSheet();

  @override
  ConsumerState<_CreateAspirationSheet> createState() =>
      _CreateAspirationSheetState();
}

class _CreateAspirationSheetState
    extends ConsumerState<_CreateAspirationSheet> {
  final _judulCtrl = TextEditingController();
  final _isiCtrl = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _judulCtrl.dispose();
    _isiCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });

    final profile = ref.read(currentProfileProvider);
    if (profile == null) {
      setState(() {
        _submitting = false;
        _error = 'Sesi masuk tidak ditemukan. Silakan masuk kembali.';
      });
      return;
    }
    final result = await ref.read(aspirationRepositoryProvider).createAspiration(
          CreateAspirationInput(
            judul: _judulCtrl.text,
            isi: _isiCtrl.text,
          ),
          pembuatId: profile.id,
        );

    if (!mounted) return;
    result.when(
      success: (_) => Navigator.of(context).pop(true),
      failure: (err) => setState(() {
        _submitting = false;
        _error = err.message;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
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
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.glassBorder,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tulis usulan baru',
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
                      onTap: () => Navigator.of(context).pop(false),
                      child: SizedBox(
                        width: 40,
                        height: 40,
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
              const SizedBox(height: 14),
              TextField(
                controller: _judulCtrl,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  hintText: 'Masukkan judul singkat usulan Anda',
                  filled: true,
                  fillColor: p.glass,
                  enabledBorder: inputBorder,
                  focusedBorder: inputBorder.copyWith(
                    borderSide: BorderSide(color: p.accent),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _isiCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Jelaskan usulan Anda untuk lingkungan sekitar.',
                  filled: true,
                  fillColor: p.glass,
                  enabledBorder: inputBorder,
                  focusedBorder: inputBorder.copyWith(
                    borderSide: BorderSide(color: p.accent),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: p.accent,
                  foregroundColor: p.onAccent,
                  minimumSize: const Size.fromHeight(52),
                  shape: const StadiumBorder(),
                ),
                onPressed: _submitting ? null : _submit,
                icon: const Icon(Icons.send_rounded, size: 18),
                label: Text(_submitting ? 'Mengirim...' : 'Kirim usulan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditAspirationSheet extends ConsumerStatefulWidget {
  const _EditAspirationSheet({required this.item});

  final Aspiration item;

  @override
  ConsumerState<_EditAspirationSheet> createState() =>
      _EditAspirationSheetState();
}

class _EditAspirationSheetState extends ConsumerState<_EditAspirationSheet> {
  late final TextEditingController _judulCtrl;
  late final TextEditingController _isiCtrl;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _judulCtrl = TextEditingController(text: widget.item.judul);
    _isiCtrl = TextEditingController(text: widget.item.isi);
  }

  @override
  void dispose() {
    _judulCtrl.dispose();
    _isiCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final result = await ref
        .read(aspirationRepositoryProvider)
        .updateMyAspiration(
          aspirationId: widget.item.id,
          judul: _judulCtrl.text,
          isi: _isiCtrl.text,
        );

    if (!mounted) return;
    result.when(
      success: (_) => Navigator.of(context).pop(true),
      failure: (err) => setState(() {
        _saving = false;
        _error = err.message;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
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
                        'Edit aspirasi',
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
                        onTap:
                            _saving ? null : () => Navigator.of(context).pop(false),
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
                  'Perubahan dapat dilakukan selama aspirasi masih berstatus Ditinjau.',
                  style: TextStyle(color: p.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _judulCtrl,
                  enabled: !_saving,
                  maxLength: 150,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Judul usulan',
                    filled: true,
                    fillColor: p.glass,
                    enabledBorder: inputBorder,
                    focusedBorder: inputBorder.copyWith(
                      borderSide: BorderSide(color: p.accent, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _isiCtrl,
                  enabled: !_saving,
                  maxLines: 4,
                  maxLength: 2000,
                  decoration: InputDecoration(
                    labelText: 'Rincian usulan',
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
                            _saving ? null : () => Navigator.of(context).pop(false),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                          minimumSize: const Size.fromHeight(48),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _saving ? null : _save,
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

class _DeleteAspirationDialog extends ConsumerStatefulWidget {
  const _DeleteAspirationDialog({required this.item});

  final Aspiration item;

  @override
  ConsumerState<_DeleteAspirationDialog> createState() =>
      _DeleteAspirationDialogState();
}

class _DeleteAspirationDialogState
    extends ConsumerState<_DeleteAspirationDialog> {
  bool _deleting = false;
  String? _error;

  Future<void> _confirm() async {
    if (_deleting) return;
    setState(() {
      _deleting = true;
      _error = null;
    });

    final result = await ref
        .read(aspirationRepositoryProvider)
        .deleteAspiration(widget.item.id);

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
      title: const Text('Hapus aspirasi ini?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Aspirasi yang masih ditinjau dapat dihapus permanen. Tindakan ini tidak dapat dibatalkan.',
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
