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

  void _openDetailSheet(Aspiration item) {
    final p = WargaPalette.of(context);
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
              if (item.tanggapan != null &&
                  item.tanggapan!.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                Divider(height: 1, color: p.glassBorder),
                const SizedBox(height: 14),
                Text(
                  'TANGGAPAN DESA CANTILAN',
                  style: TextStyle(
                    color: p.accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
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
            ],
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
                                onToggleSupport: () => _onToggleSupport(item),
                                onOpenDetail: () => _openDetailSheet(item),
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
                            onToggleSupport: () => _onToggleSupport(item),
                            onOpenDetail: () => _openDetailSheet(item),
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
      allItems.where((a) => a.status != AspirationStatus.ditinjau).length,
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
    required this.onToggleSupport,
    required this.onOpenDetail,
  });

  final Aspiration item;
  final VoidCallback onToggleSupport;
  final VoidCallback onOpenDetail;

  IconData get _icon => switch (item.status) {
    AspirationStatus.diterima => Icons.edit_road_rounded,
    AspirationStatus.ditinjau => Icons.lightbulb_outline_rounded,
    AspirationStatus.belumDapatDilaksanakan => Icons.description_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    final highlighted =
        item.didukungOlehSaya || item.status == AspirationStatus.diterima;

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
