// ============================================================================
// ASPIRA — Kelola Aspirasi Admin (Pemilik: @lesmanafadel, Issue #11)
// ----------------------------------------------------------------------------
// Adaptif sesuai RANCANGAN.md §7.2:
//   - Layar lebar (>= 840 px): daftar usulan di kiri + panel tanggapan di kanan.
//   - Layar < 840 px: daftar kartu usulan + modal formulir tanggapan.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../core/result.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../aspirations/data/aspiration_repository.dart';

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
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Aspirasi'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang aspirasi',
            onPressed: () =>
                ref.invalidate(aspirationsListProvider(AspirationSort.terbaru)),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: aspirationsAsync.when(
        loading: () => const LoadingView(message: 'Memuat daftar aspirasi...'),
        error: (e, _) => ErrorRetryView(
          message: 'Gagal memuat aspirasi: $e',
          onRetry: () =>
              ref.invalidate(aspirationsListProvider(AspirationSort.terbaru)),
        ),
        data: (all) {
          final filtered = _filter(all);
          final selected = _resolveSelected(filtered);

          return ResponsiveBuilder(
            builder: (context, size) {
              final filterBar = SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    FilterChip(
                      label: Text('Semua (${all.length})'),
                      selected: _filterStatus == null,
                      onSelected: (_) => setState(() => _filterStatus = null),
                    ),
                    const SizedBox(width: 8),
                    for (final s in AspirationStatus.values) ...[
                      FilterChip(
                        label: Text(
                          '${s.label} (${all.where((a) => a.status == s).length})',
                        ),
                        selected: _filterStatus == s,
                        onSelected: (_) => setState(
                          () => _filterStatus = _filterStatus == s ? null : s,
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
                    filterBar,
                    const Divider(height: 1),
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
                    filterBar,
                    const Divider(height: 1),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, i) {
                                final item = filtered[i];
                                final isSelected = selected?.id == item.id;
                                return _AspirationCard(
                                  aspiration: item,
                                  isSelected: isSelected,
                                  onTap: () =>
                                      setState(() => _selectedId = item.id),
                                );
                              },
                            ),
                          ),
                          const VerticalDivider(width: 1),
                          Expanded(
                            flex: 4,
                            child: selected == null
                                ? const EmptyStateView(
                                    title: 'Pilih aspirasi',
                                    message:
                                        'Pilih usulan di kiri untuk memberi tanggapan.',
                                  )
                                : SingleChildScrollView(
                                    padding: const EdgeInsets.all(20),
                                    child: _RespondFormPanel(
                                      key: ValueKey(selected.id),
                                      aspiration: selected,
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
                  filterBar,
                  const Divider(height: 1),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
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
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: isSelected ? 2 : 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isSelected ? scheme.primary : scheme.outlineVariant,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      aspiration.judul,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AspirationStatusBadge(status: aspiration.status),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                aspiration.isi,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    'Oleh ${aspiration.pembuatDisamarkan ?? 'Warga'} · ${aspiration.jumlahDukungan} dukungan',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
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
                    color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Tanggapan Desa: ${aspiration.tanggapan}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ],
          ),
        ),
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
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.aspiration.judul,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            AspirationStatusBadge(status: widget.aspiration.status),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Pengusul: ${widget.aspiration.pembuatDisamarkan ?? 'Warga'} · '
          '${widget.aspiration.jumlahDukungan} dukungan',
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        Text(
          widget.aspiration.isi,
          style: const TextStyle(fontSize: 14),
        ),
        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 12),
        const Text(
          'Status Tanggapan',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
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
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _submitting ? null : _submit,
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
