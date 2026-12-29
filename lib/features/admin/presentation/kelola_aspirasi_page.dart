// ============================================================================
// ASPIRA — Kelola Aspirasi Admin (Terhubung Penuh ke Repository Rill)
// ----------------------------------------------------------------------------
// Memungkinkan admin memfilter usulan warga dan memberi tanggapan resmi.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../aspirations/data/aspiration_repository.dart';

class KelolaAspirasiPage extends ConsumerStatefulWidget {
  const KelolaAspirasiPage({super.key});

  @override
  ConsumerState<KelolaAspirasiPage> createState() => _KelolaAspirasiPageState();
}

class _KelolaAspirasiPageState extends ConsumerState<KelolaAspirasiPage> {
  AspirationStatus? _statusFilter;

  Future<void> _openRespondDialog(Aspiration item) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _TanggapiAspirasiDialog(aspiration: item),
    );
    if (saved == true && mounted) {
      ref.invalidate(aspirationsListProvider(AspirationSort.terbaru));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tanggapan aspirasi berhasil disimpan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final aspirationsAsync =
        ref.watch(aspirationsListProvider(AspirationSort.terbaru));

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Kelola Aspirasi')),
      body: AspiraAmbientBackdrop(
        child: SafeArea(
          child: aspirationsAsync.when(
            loading: () => const LoadingView(message: 'Memuat daftar aspirasi...'),
            error: (e, _) => ErrorRetryView(
              message: 'Gagal memuat aspirasi: $e',
              onRetry: () =>
                  ref.invalidate(aspirationsListProvider(AspirationSort.terbaru)),
            ),
            data: (allItems) {
              final items = _statusFilter == null
                  ? allItems
                  : allItems.where((a) => a.status == _statusFilter).toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _AspirationFilterPill(
                                label: 'Semua',
                                selected: _statusFilter == null,
                                onTap: () =>
                                    setState(() => _statusFilter = null),
                              ),
                              for (final status in AspirationStatus.values)
                                Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: _AspirationFilterPill(
                                    label: status.label,
                                    selected: _statusFilter == status,
                                    dotColor:
                                        tokens.statusForAspiration(status).fg,
                                    onTap: () => setState(
                                      () => _statusFilter = status,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: items.isEmpty
                        ? EmptyStateView(
                            icon: Icons.forum_outlined,
                            title: allItems.isEmpty
                                ? 'Belum ada aspirasi masuk'
                                : 'Tidak ada aspirasi pada status ini',
                            message: allItems.isEmpty
                                ? 'Usulan baru dari warga akan tampil di halaman ini untuk ditindaklanjuti.'
                                : 'Pilih filter status lain untuk melihat aspirasi lainnya.',
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                            itemCount: items.length,
                            itemBuilder: (context, i) {
                              final item = items[i];
                              return Center(
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 1120),
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: AspiraGlassCard(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  item.judul,
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w700,
                                                    color: tokens.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              AspirationStatusBadge(
                                                status: item.status,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            item.isi,
                                            style: TextStyle(
                                              fontSize: 14,
                                              height: 1.45,
                                              color: tokens.textPrimary,
                                            ),
                                          ),
                                          if (item.tanggapan != null &&
                                              item.tanggapan!
                                                  .trim()
                                                  .isNotEmpty) ...[
                                            const SizedBox(height: 12),
                                            Container(
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: tokens.surfaceVariant,
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Tanggapan resmi',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: tokens.accent,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    item.tanggapan!,
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      height: 1.4,
                                                      color: tokens.textPrimary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 12),
                                          Wrap(
                                            spacing: 12,
                                            runSpacing: 8,
                                            alignment:
                                                WrapAlignment.spaceBetween,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.favorite_outline_rounded,
                                                    size: 16,
                                                    color: tokens.textMuted,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    '${item.jumlahDukungan} dukungan',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: tokens.textMuted,
                                                      fontFeatures: const [
                                                        FontFeature
                                                            .tabularFigures(),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              FilledButton.tonalIcon(
                                                onPressed: () =>
                                                    _openRespondDialog(item),
                                                icon: const Icon(
                                                  Icons.reply_rounded,
                                                  size: 18,
                                                ),
                                                label: Text(
                                                  item.tanggapan == null ||
                                                          item.tanggapan!
                                                              .trim()
                                                              .isEmpty
                                                      ? 'Tanggapi'
                                                      : 'Ubah Tanggapan',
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
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TanggapiAspirasiDialog extends ConsumerStatefulWidget {
  const _TanggapiAspirasiDialog({required this.aspiration});

  final Aspiration aspiration;

  @override
  ConsumerState<_TanggapiAspirasiDialog> createState() =>
      _TanggapiAspirasiDialogState();
}

class _TanggapiAspirasiDialogState
    extends ConsumerState<_TanggapiAspirasiDialog> {
  late final TextEditingController _responseController;
  late AspirationStatus _status;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _status = widget.aspiration.status;
    _responseController = TextEditingController(
      text: widget.aspiration.tanggapan ?? '',
    );
  }

  @override
  void dispose() {
    _responseController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _responseController.text.trim();
    if (_status != AspirationStatus.ditinjau && text.isEmpty) {
      setState(() => _error = 'Tanggapan resmi wajib diisi untuk status ini.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final result = await ref
        .read(aspirationRepositoryProvider)
        .respondAspiration(
          aspirationId: widget.aspiration.id,
          status: _status,
          tanggapan: text,
        );

    if (!mounted) return;
    setState(() => _submitting = false);

    result.when(
      success: (_) => Navigator.of(context).pop(true),
      failure: (err) => setState(() => _error = err.message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final scheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: const Text('Tanggapi Aspirasi'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.aspiration.judul,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Pilih status aspirasi',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: tokens.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final status in AspirationStatus.values)
                    _AspirationFilterPill(
                      label: status.label,
                      selected: _status == status,
                      dotColor: tokens.statusForAspiration(status).fg,
                      onTap: () => setState(() {
                        _status = status;
                        _error = null;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                _status == AspirationStatus.ditinjau
                    ? 'Tanggapan resmi (opsional)'
                    : 'Tanggapan resmi (wajib)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: tokens.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _responseController,
                enabled: !_submitting,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Tuliskan tanggapan resmi untuk usulan warga ini',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: TextStyle(fontSize: 13, color: scheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: tokens.onAccent,
                  ),
                )
              : const Text('Simpan Tanggapan'),
        ),
      ],
    );
  }
}

class _AspirationFilterPill extends StatelessWidget {
  const _AspirationFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.dotColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return Material(
      color: selected ? tokens.accent : tokens.glass,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? tokens.accent : tokens.glassBorder,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dotColor != null) ...[
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: selected ? tokens.onAccent : dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected ? tokens.onAccent : tokens.textPrimary,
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
