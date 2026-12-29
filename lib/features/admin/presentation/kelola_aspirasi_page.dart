// ============================================================================
// ASPIRA — Kelola Aspirasi Admin (Pemilik: @lesmanafadel, Issue #11)
// ----------------------------------------------------------------------------
// Selaras dengan desain FigCraft `04 · Layar Admin — 3 · Kelola aspirasi` &
// RANCANGAN.md §7.2:
//   - Layar lebar (>= 840 px): daftar usulan kaca di kiri + panel tanggapan
//     resmi petugas di kanan.
//   - Layar < 840 px: daftar kartu kaca usulan + modal formulir tanggapan.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../core/result.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/theme_provider.dart';
import '../../../shared/widgets/widgets.dart';
import '../../aspirations/data/aspiration_repository.dart';
import '../../reports/presentation/widgets/warga_glass_ui.dart';

class KelolaAspirasiPage extends ConsumerStatefulWidget {
  const KelolaAspirasiPage({super.key});

  @override
  ConsumerState<KelolaAspirasiPage> createState() =>
      _KelolaAspirasiPageState();
}

class _KelolaAspirasiPageState extends ConsumerState<KelolaAspirasiPage> {
  AspirationStatus? _filterStatus;
  String? _selectedId;

  List<Aspiration> _filter(List<Aspiration> all) {
    if (_filterStatus == null) return all;
    return all.where((a) => a.status == _filterStatus).toList();
  }

  Aspiration? _resolveSelected(List<Aspiration> filtered) {
    if (filtered.isEmpty) return null;
    if (_selectedId != null) {
      for (final a in filtered) {
        if (a.id == _selectedId) return a;
      }
    }
    return filtered.first;
  }

  Future<void> _openRespondDialog(Aspiration aspiration) async {
    final p = WargaPalette.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: p.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: p.glassBorder),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: _RespondFormPanel(
                aspiration: aspiration,
                onSaved: () => Navigator.of(dialogContext).pop(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final aspirationsAsync = ref.watch(
      aspirationsListProvider(AspirationSort.terbaru),
    );
    final p = WargaPalette.of(context);

    return Scaffold(
      backgroundColor: p.background,
      body: WargaAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: aspirationsAsync.when(
            loading: () =>
                const LoadingView(message: 'Memuat daftar aspirasi...'),
            error: (e, _) => ErrorRetryView(
              message: 'Gagal memuat aspirasi: $e',
              onRetry: () => ref.invalidate(
                aspirationsListProvider(AspirationSort.terbaru),
              ),
            ),
            data: (all) {
              final filtered = _filter(all);
              final selected = _resolveSelected(filtered);
              final ditinjauCount = all
                  .where((a) => a.status == AspirationStatus.ditinjau)
                  .length;

              return ResponsiveBuilder(
                builder: (context, size) {
                  final header = Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kelola Aspirasi',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${all.length} usulan warga · $ditinjauCount belum ditanggapi',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: p.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        WargaGlassIconButton(
                          icon: p.isDark
                              ? Icons.light_mode_outlined
                              : Icons.dark_mode_outlined,
                          tooltip: 'Ganti mode tema',
                          onPressed: () => ref
                              .read(themeModeProvider.notifier)
                              .toggleLightDark(),
                        ),
                        const SizedBox(width: 8),
                        WargaGlassIconButton(
                          icon: Icons.refresh_rounded,
                          tooltip: 'Muat ulang aspirasi',
                          onPressed: () => ref.invalidate(
                            aspirationsListProvider(AspirationSort.terbaru),
                          ),
                        ),
                      ],
                    ),
                  );

                  final filterBar = SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        _AspirationFilterPill(
                          label: 'Semua (${all.length})',
                          selected: _filterStatus == null,
                          onTap: () => setState(() => _filterStatus = null),
                        ),
                        const SizedBox(width: 8),
                        for (final s in AspirationStatus.values) ...[
                          _AspirationFilterPill(
                            label:
                                '${s.label} (${all.where((a) => a.status == s).length})',
                            selected: _filterStatus == s,
                            onTap: () => setState(
                              () =>
                                  _filterStatus = _filterStatus == s ? null : s,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  );

                  if (filtered.isEmpty) {
                    return Column(
                      children: [
                        header,
                        filterBar,
                        const Expanded(
                          child: EmptyStateView(
                            icon: Icons.forum_outlined,
                            title: 'Belum ada aspirasi',
                            message: 'Tidak ada usulan warga pada filter ini.',
                          ),
                        ),
                      ],
                    );
                  }

                  if (size.isExpanded) {
                    return Column(
                      children: [
                        header,
                        filterBar,
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 5,
                                child: ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    8,
                                    10,
                                    20,
                                  ),
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (context, i) {
                                    final item = filtered[i];
                                    final isSelected = selected?.id == item.id;
                                    return _AspirationCard(
                                      aspiration: item,
                                      isSelected: isSelected,
                                      onTap: () => setState(
                                        () => _selectedId = item.id,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              Expanded(
                                flex: 4,
                                child: selected == null
                                    ? const EmptyStateView(
                                        title: 'Pilih aspirasi',
                                        message:
                                            'Pilih usulan di kiri untuk memberi tanggapan.',
                                      )
                                    : SingleChildScrollView(
                                        padding: const EdgeInsets.fromLTRB(
                                          10,
                                          8,
                                          20,
                                          20,
                                        ),
                                        child: WargaGlassCard(
                                          strong: true,
                                          borderRadius: 24,
                                          padding: const EdgeInsets.all(20),
                                          child: _RespondFormPanel(
                                            key: ValueKey(selected.id),
                                            aspiration: selected,
                                          ),
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }

                  return Column(
                    children: [
                      header,
                      filterBar,
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final item = filtered[i];
                            return _AspirationCard(
                              aspiration: item,
                              isSelected: false,
                              onTap: () => _openRespondDialog(item),
                              actionLabel: 'Beri Tanggapan',
                            );
                          },
                        ),
                      ),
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

class _AspirationFilterPill extends StatelessWidget {
  const _AspirationFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return Material(
      color: selected ? p.accent : p.glass,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(color: selected ? p.accent : p.glassBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? p.onAccent : p.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AspirationCard extends StatelessWidget {
  const _AspirationCard({
    required this.aspiration,
    required this.isSelected,
    required this.onTap,
    this.actionLabel,
  });

  final Aspiration aspiration;
  final bool isSelected;
  final VoidCallback onTap;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return WargaGlassCard(
      roseTint: isSelected,
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: AspirationStatusBadge(status: aspiration.status),
              ),
              const SizedBox(width: 8),
              Text(
                '${aspiration.jumlahDukungan} dukungan',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            aspiration.judul,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            aspiration.isi,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: p.textMuted),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'Oleh ${aspiration.pembuatDisamarkan ?? 'Warga'}',
                style: TextStyle(fontSize: 12, color: p.textMuted),
              ),
              const Spacer(),
              if (actionLabel != null)
                TextButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.reply_rounded, size: 18),
                  label: Text(actionLabel!),
                ),
            ],
          ),
          if (aspiration.tanggapan != null &&
              aspiration.tanggapan!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.glassStrong,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.glassBorder),
              ),
              child: Text(
                'Tanggapan Desa: ${aspiration.tanggapan}',
                style: TextStyle(fontSize: 12, color: p.textPrimary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RespondFormPanel extends ConsumerStatefulWidget {
  const _RespondFormPanel({
    required this.aspiration,
    this.onSaved,
    super.key,
  });

  final Aspiration aspiration;
  final VoidCallback? onSaved;

  @override
  ConsumerState<_RespondFormPanel> createState() => _RespondFormPanelState();
}

class _RespondFormPanelState extends ConsumerState<_RespondFormPanel> {
  late AspirationStatus _status;
  late TextEditingController _controller;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _status = widget.aspiration.status;
    _controller = TextEditingController(text: widget.aspiration.tanggapan ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (_status != AspirationStatus.ditinjau && text.length < 5) {
      setState(() {
        _errorMessage =
            'Tuliskan tanggapan resmi desa minimal 5 karakter.';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    final result = await ref.read(aspirationRepositoryProvider).respondAspiration(
          aspirationId: widget.aspiration.id,
          status: _status,
          tanggapan: text,
        );

    if (!mounted) return;
    setState(() => _submitting = false);

    switch (result) {
      case Success():
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tanggapan aspirasi berhasil disimpan.')),
        );
        widget.onSaved?.call();
      case Failure(:final error):
        setState(() => _errorMessage = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = WargaPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'TANGGAPAN RESMI PETUGAS',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: p.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                widget.aspiration.judul,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            AspirationStatusBadge(status: widget.aspiration.status),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Diusulkan ${widget.aspiration.pembuatDisamarkan ?? 'Warga'} · '
          '${widget.aspiration.jumlahDukungan} dukungan warga',
          style: TextStyle(fontSize: 12, color: p.textMuted),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: p.glass,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.glassBorder),
          ),
          child: Text(
            widget.aspiration.isi,
            style: TextStyle(fontSize: 13, color: p.textPrimary),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Status Tanggapan',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: p.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in AspirationStatus.values)
              ChoiceChip(
                label: Text(s.label),
                selected: _status == s,
                onSelected: (_) => setState(() => _status = s),
              ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _controller,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: 'Tanggapan Resmi Desa',
            hintText: 'Jelaskan tindak lanjut atau alasan keputusan desa...',
            errorText: _errorMessage,
            filled: true,
            fillColor: p.glass,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _submitting ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: p.accent,
              foregroundColor: p.onAccent,
              shape: const StadiumBorder(),
            ),
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_rounded),
            label: Text(_submitting ? 'Menyimpan...' : 'Simpan Tanggapan'),
          ),
        ),
      ],
    );
  }
}
