// ============================================================================
// ASPIRA — Kelola Aspirasi Admin (selaras FigCraft 04 · Layar Admin)
// ----------------------------------------------------------------------------
// Layar lebar menampilkan tata letak 2 kolom master-detail dengan panel
// tanggapan resmi inline; layar kompak memakai dialog kaca terpadu.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../app/theme.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../aspirations/data/aspiration_repository.dart';
import 'widgets/admin_ui.dart';

class KelolaAspirasiPage extends ConsumerStatefulWidget {
  const KelolaAspirasiPage({super.key});

  @override
  ConsumerState<KelolaAspirasiPage> createState() => _KelolaAspirasiPageState();
}

class _KelolaAspirasiPageState extends ConsumerState<KelolaAspirasiPage> {
  final _responseController = TextEditingController();
  AspirationStatus? _statusFilter;
  String? _selectedId;
  AspirationStatus _draftStatus = AspirationStatus.ditinjau;
  bool _submitting = false;
  String? _inlineError;

  @override
  void dispose() {
    _responseController.dispose();
    super.dispose();
  }

  Aspiration? _resolveSelected(List<Aspiration> items) {
    if (items.isEmpty) {
      if (_selectedId != null) {
        _selectedId = null;
        _inlineError = null;
        _responseController.clear();
      }
      return null;
    }
    final match = items.where((a) => a.id == _selectedId).firstOrNull;
    final selected = match ?? items.first;
    if (_selectedId != selected.id) {
      _selectedId = selected.id;
      _draftStatus = selected.status;
      _responseController.text = selected.tanggapan ?? '';
      _inlineError = null;
    }
    return selected;
  }

  void _selectAspiration(Aspiration item) {
    setState(() {
      _selectedId = item.id;
      _draftStatus = item.status;
      _responseController.text = item.tanggapan ?? '';
      _inlineError = null;
    });
  }

  Future<void> _submitInline(Aspiration item) async {
    final text = _responseController.text.trim();
    if (_draftStatus != AspirationStatus.ditinjau && text.isEmpty) {
      setState(
        () => _inlineError = 'Tanggapan resmi wajib diisi untuk status ini.',
      );
      return;
    }

    setState(() {
      _submitting = true;
      _inlineError = null;
    });

    final result = await ref
        .read(aspirationRepositoryProvider)
        .respondAspiration(
          aspirationId: item.id,
          status: _draftStatus,
          tanggapan: text,
        );

    if (!mounted) return;
    setState(() => _submitting = false);

    result.when(
      success: (_) {
        ref.invalidate(aspirationsListProvider(AspirationSort.terbaru));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tanggapan aspirasi berhasil disimpan.'),
          ),
        );
      },
      failure: (err) => setState(() => _inlineError = err.message),
    );
  }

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
    final aspirationsAsync = ref.watch(
      aspirationsListProvider(AspirationSort.terbaru),
    );
    final compactWindow = MediaQuery.sizeOf(context).width < kBreakpointMedium;
    final bottomPad = adminBottomPadding(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AspiraAmbientBackdrop(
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
            data: (allItems) {
              final unresponded = allItems
                  .where(
                    (a) => a.tanggapan == null || a.tanggapan!.trim().isEmpty,
                  )
                  .length;
              final items = _statusFilter == null
                  ? allItems
                  : allItems.where((a) => a.status == _statusFilter).toList();
              final selected = _resolveSelected(items);

              return LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 760;
                  final hPad = compactWindow ? 16.0 : 24.0;

                  return SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(hPad, 16, hPad, bottomPad),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AdminPageHeader(
                              title: 'Kelola aspirasi',
                              subtitle:
                                  '${allItems.length} usulan warga · $unresponded belum ditanggapi',
                              compact: compactWindow,
                            ),
                            if (compactWindow) ...[
                              const SizedBox(height: 16),
                              const AdminCompactTabBar(
                                active: AdminCompactTab.aspirasi,
                              ),
                            ],
                            const SizedBox(height: 16),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  AdminFilterPill(
                                    label: 'Semua',
                                    selected: _statusFilter == null,
                                    onTap: () =>
                                        setState(() => _statusFilter = null),
                                  ),
                                  for (final status in AspirationStatus.values)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 8),
                                      child: AdminFilterPill(
                                        label: status.label,
                                        selected: _statusFilter == status,
                                        dotColor: tokens
                                            .statusForAspiration(status)
                                            .fg,
                                        onTap: () => setState(
                                          () => _statusFilter = status,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            if (items.isEmpty)
                              AspiraGlassCard(
                                borderRadius: 28,
                                child: EmptyStateView(
                                  icon: Icons.forum_outlined,
                                  title: allItems.isEmpty
                                      ? 'Belum ada aspirasi masuk'
                                      : 'Tidak ada aspirasi pada status ini',
                                  message: allItems.isEmpty
                                      ? 'Usulan baru dari warga akan tampil di halaman ini untuk ditindaklanjuti.'
                                      : 'Pilih filter status lain untuk melihat aspirasi lainnya.',
                                ),
                              )
                            else if (wide && selected != null)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: Column(
                                      children: [
                                        for (final item in items)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 12,
                                            ),
                                            child: _AspirationSelectableCard(
                                              item: item,
                                              selected: item.id == selected.id,
                                              onTap: () =>
                                                  _selectAspiration(item),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 20),
                                  Expanded(
                                    flex: 6,
                                    child: _InlineResponsePanel(
                                      item: selected,
                                      status: _draftStatus,
                                      controller: _responseController,
                                      submitting: _submitting,
                                      errorText: _inlineError,
                                      onStatusChanged: (s) => setState(() {
                                        _draftStatus = s;
                                        _inlineError = null;
                                      }),
                                      onSubmit: () => _submitInline(selected),
                                    ),
                                  ),
                                ],
                              )
                            else
                              Column(
                                children: [
                                  for (var i = 0; i < items.length; i++)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 12,
                                      ),
                                      child: _AspirationCompactCard(
                                        item: items[i],
                                        highlight: i == 0,
                                        onRespond: () =>
                                            _openRespondDialog(items[i]),
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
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

class _AspirationSelectableCard extends StatelessWidget {
  const _AspirationSelectableCard({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final Aspiration item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    return AspiraGlassCard(
      roseTint: selected,
      borderRadius: 24,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AspirationStatusBadge(status: item.status),
              Text(
                '${item.jumlahDukungan} dukungan',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: tokens.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.judul,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Oleh ${item.pembuatDisamarkan ?? 'Warga'}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: tokens.textMuted),
          ),
        ],
      ),
    );
  }
}

class _InlineResponsePanel extends StatelessWidget {
  const _InlineResponsePanel({
    required this.item,
    required this.status,
    required this.controller,
    required this.submitting,
    required this.errorText,
    required this.onStatusChanged,
    required this.onSubmit,
  });

  final Aspiration item;
  final AspirationStatus status;
  final TextEditingController controller;
  final bool submitting;
  final String? errorText;
  final ValueChanged<AspirationStatus> onStatusChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final scheme = Theme.of(context).colorScheme;

    return AspiraGlassCard(
      borderRadius: 28,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AdminSectionLabel('Tanggapan resmi petugas'),
          const SizedBox(height: 10),
          Text(
            item.judul,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Diusulkan ${item.pembuatDisamarkan ?? 'Warga'} · ${item.jumlahDukungan} dukungan',
            style: TextStyle(
              fontSize: 12,
              color: tokens.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            item.isi,
            style: TextStyle(
              fontSize: 14,
              height: 1.45,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in AspirationStatus.values)
                AdminFilterPill(
                  label: s.label,
                  selected: status == s,
                  dotColor: tokens.statusForAspiration(s).fg,
                  onTap: () {
                    if (!submitting) onStatusChanged(s);
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: controller,
            enabled: !submitting,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: 'Tuliskan tanggapan resmi dan perkiraan tindak lanjut',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: tokens.textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Tanggapan wajib diisi saat status selain Ditinjau.',
                  style: TextStyle(fontSize: 12, color: tokens.textMuted),
                ),
              ),
            ],
          ),
          if (errorText != null) ...[
            const SizedBox(height: 10),
            Text(
              errorText!,
              style: TextStyle(fontSize: 13, color: scheme.error),
            ),
          ],
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AspirationStatusBadge(status: status),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  shape: const StadiumBorder(),
                  minimumSize: const Size(0, 52),
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                ),
                onPressed: submitting ? null : onSubmit,
                icon: submitting
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: tokens.onAccent,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 18),
                label: const Text('Kirim tanggapan'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AspirationCompactCard extends StatelessWidget {
  const _AspirationCompactCard({
    required this.item,
    required this.highlight,
    required this.onRespond,
  });

  final Aspiration item;
  final bool highlight;
  final VoidCallback onRespond;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final hasReply =
        item.tanggapan != null && item.tanggapan!.trim().isNotEmpty;

    return AspiraGlassCard(
      roseTint: highlight,
      borderRadius: 24,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AspirationStatusBadge(status: item.status),
              Text(
                '${item.jumlahDukungan} dukungan',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: tokens.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.judul,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Oleh ${item.pembuatDisamarkan ?? 'Warga'}',
            style: TextStyle(fontSize: 12, color: tokens.textMuted),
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
          if (hasReply) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: tokens.surfaceVariant,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tanggapan resmi',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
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
          const SizedBox(height: 14),
          Material(
            color: tokens.glassStrong,
            shape: StadiumBorder(side: BorderSide(color: tokens.glassBorder)),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: onRespond,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Center(
                  child: Text(
                    hasReply ? 'Ubah tanggapan' : 'Tulis tanggapan',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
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

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: tokens.surfaceCard,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: tokens.glassBorder),
            boxShadow: [
              BoxShadow(
                color: tokens.cardShadow,
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tanggapi aspirasi',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AdminGlassIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Tutup',
                      onPressed: () {
                        if (!_submitting) Navigator.of(context).pop(false);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  widget.aspiration.judul,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: tokens.textMuted,
                  ),
                ),
                const SizedBox(height: 18),
                const AdminSectionLabel('Pilih status aspirasi'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final status in AspirationStatus.values)
                      AdminFilterPill(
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
                const SizedBox(height: 16),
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
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          shape: const StadiumBorder(),
                          minimumSize: const Size(0, 52),
                        ),
                        onPressed: _submitting
                            ? null
                            : () => Navigator.of(context).pop(false),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          shape: const StadiumBorder(),
                          minimumSize: const Size(0, 52),
                        ),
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
                            : const Text('Simpan tanggapan'),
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
