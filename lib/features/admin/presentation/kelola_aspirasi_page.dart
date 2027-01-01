// ============================================================================
// ASPIRA — Kelola Aspirasi Admin (Alur Bertahap 4 Langkah hingga Selesai)
// ----------------------------------------------------------------------------
// Layar lebar menampilkan tata letak 2 kolom master-detail dengan stepper
// tahap, pilihan transisi sah, & riwayat status inline; layar kompak memakai
// dialog kaca terpadu dengan alur yang sama.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/breakpoints.dart';
import '../../../app/theme.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../reports/presentation/widgets/warga_glass_ui.dart'
    show formatShortDateTimeId;
import '../../aspirations/data/aspiration_repository.dart';
import 'widgets/admin_ui.dart';

String _responseFieldLabel(AspirationStatus? target) => switch (target) {
  AspirationStatus.diterima => 'Tanggapan persetujuan (wajib)',
  AspirationStatus.diproses => 'Catatan pelaksanaan (wajib)',
  AspirationStatus.selesai => 'Catatan penyelesaian (wajib)',
  AspirationStatus.belumDapatDilaksanakan =>
    'Alasan belum dapat dilaksanakan (wajib)',
  AspirationStatus.ditinjau || null => 'Catatan pembukaan kembali (opsional)',
};

String _responseFieldHint(AspirationStatus? target) => switch (target) {
  AspirationStatus.diterima =>
    'Jelaskan alasan persetujuan & rencana jadwal tindak lanjut',
  AspirationStatus.diproses =>
    'Tuliskan progres pelaksanaan usulan yang sedang berjalan',
  AspirationStatus.selesai =>
    'Tuliskan ringkasan hasil akhir setelah usulan selesai dilaksanakan',
  AspirationStatus.belumDapatDilaksanakan =>
    'Jelaskan kendala atau alasan mengapa usulan belum dapat dijalankan',
  AspirationStatus.ditinjau || null =>
    'Tambahkan catatan singkat saat membuka kembali evaluasi usulan',
};

class KelolaAspirasiPage extends ConsumerStatefulWidget {
  const KelolaAspirasiPage({super.key});

  @override
  ConsumerState<KelolaAspirasiPage> createState() => _KelolaAspirasiPageState();
}

class _KelolaAspirasiPageState extends ConsumerState<KelolaAspirasiPage> {
  final _responseController = TextEditingController();
  AspirationStatus? _statusFilter;
  String? _selectedId;
  AspirationStatus? _selectedKnownStatus;
  AspirationStatus? _draftStatus;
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
        _selectedKnownStatus = null;
        _draftStatus = null;
        _inlineError = null;
        _responseController.clear();
      }
      return null;
    }
    final match = items.where((a) => a.id == _selectedId).firstOrNull;
    final selected = match ?? items.first;
    final allowed = selected.status.allowedNextTransitions;
    if (_selectedId != selected.id || _selectedKnownStatus != selected.status) {
      _selectedId = selected.id;
      _selectedKnownStatus = selected.status;
      _draftStatus = allowed.isEmpty ? null : allowed.first;
      _responseController.clear();
      _inlineError = null;
    }
    return selected;
  }

  void _selectAspiration(Aspiration item) {
    final allowed = item.status.allowedNextTransitions;
    setState(() {
      _selectedId = item.id;
      _selectedKnownStatus = item.status;
      _draftStatus = allowed.isEmpty ? null : allowed.first;
      _responseController.clear();
      _inlineError = null;
    });
  }

  Future<void> _submitInline(Aspiration item) async {
    final allowed = item.status.allowedNextTransitions;
    final effectiveNext = allowed.contains(_draftStatus)
        ? _draftStatus
        : allowed.firstOrNull;
    if (effectiveNext == null || _submitting) return;

    final text = _responseController.text.trim();
    if (effectiveNext != AspirationStatus.ditinjau && text.isEmpty) {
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
          status: effectiveNext,
          tanggapan: text,
        );

    if (!mounted) return;
    setState(() => _submitting = false);

    result.when(
      success: (updated) {
        final nextAllowed = updated.status.allowedNextTransitions;
        setState(() {
          _selectedKnownStatus = updated.status;
          _draftStatus = nextAllowed.isEmpty ? null : nextAllowed.first;
          _responseController.clear();
          _inlineError = null;
        });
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
              final inProgress = allItems
                  .where(
                    (a) =>
                        a.status == AspirationStatus.diterima ||
                        a.status == AspirationStatus.diproses,
                  )
                  .length;
              final doneCount = allItems
                  .where((a) => a.status == AspirationStatus.selesai)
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
                                  '${allItems.length} usulan · $inProgress berjalan · $doneCount selesai',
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
                                      selectedTarget: _draftStatus,
                                      controller: _responseController,
                                      submitting: _submitting,
                                      errorText: _inlineError,
                                      onTargetChanged: (s) => setState(() {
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
    final stageHint = item.status.stageIndex >= 0
        ? 'Tahap ${item.status.stageIndex + 1}/4'
        : 'Ditunda';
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
                '$stageHint · ${item.jumlahDukungan} dukungan',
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

class _AspirationStageOptionTile extends StatelessWidget {
  const _AspirationStageOptionTile({
    required this.status,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final AspirationStatus status;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final colors = tokens.statusForAspiration(status);
    final stageBadge = status.stageIndex >= 0
        ? 'Tahap ${status.stageIndex + 1}'
        : 'Cabang';

    return Material(
      color: selected ? tokens.glassRose : tokens.glass,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? tokens.accent : tokens.glassBorder,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: enabled ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: colors.fg,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        status.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: selected ? tokens.textPrimary : colors.fg,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? tokens.accentContainer : colors.bg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: selected ? tokens.accent : colors.border,
                        ),
                      ),
                      child: Text(
                        stageBadge,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? tokens.onAccentContainer
                              : colors.fg,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.check_rounded, size: 16, color: tokens.accent),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  status.nextStageGuidance,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    color: tokens.textMuted,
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

class _AspirationTimelineSection extends StatelessWidget {
  const _AspirationTimelineSection({required this.item});

  final Aspiration item;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final entries = item.riwayatStatus;
    final legacyReply = item.tanggapan?.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminSectionLabel(
          entries.isEmpty
              ? 'Riwayat tahap'
              : 'Riwayat tahap (${entries.length})',
        ),
        const SizedBox(height: 10),
        if (entries.isEmpty && (legacyReply == null || legacyReply.isEmpty))
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.glass,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: tokens.glassBorder),
            ),
            child: Text(
              'Belum ada riwayat perubahan tahap untuk usulan ini.',
              style: TextStyle(fontSize: 13, color: tokens.textMuted),
            ),
          )
        else if (entries.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.glass,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: tokens.glassBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspirationStatusBadge(status: item.status),
                const SizedBox(height: 6),
                Text(
                  legacyReply!,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: tokens.textPrimary,
                  ),
                ),
              ],
            ),
          )
        else
          for (var i = 0; i < entries.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == entries.length - 1 ? 0 : 8),
              child: Builder(
                builder: (context) {
                  final entry = entries[i];
                  final isLatest = i == entries.length - 1;
                  final note = entry.catatan?.trim();
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isLatest ? tokens.glassRose : tokens.glass,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isLatest
                            ? tokens.accent.withValues(alpha: 0.4)
                            : tokens.glassBorder,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            AspirationStatusBadge(status: entry.status),
                            Text(
                              formatShortDateTimeId(entry.dibuatPada),
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.textMuted,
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
                              fontSize: 13,
                              height: 1.4,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
      ],
    );
  }
}

class _InlineResponsePanel extends StatelessWidget {
  const _InlineResponsePanel({
    required this.item,
    required this.selectedTarget,
    required this.controller,
    required this.submitting,
    required this.errorText,
    required this.onTargetChanged,
    required this.onSubmit,
  });

  final Aspiration item;
  final AspirationStatus? selectedTarget;
  final TextEditingController controller;
  final bool submitting;
  final String? errorText;
  final ValueChanged<AspirationStatus> onTargetChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final allowed = item.status.allowedNextTransitions;
    final effectiveNext = allowed.contains(selectedTarget)
        ? selectedTarget
        : allowed.firstOrNull;
    final isFinal = item.status.isFinal || allowed.isEmpty;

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
          StatusStageStepper.aspiration(
            currentStatus: item.status,
            targetStatus: effectiveNext,
          ),
          if (isFinal) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: tokens.statusSelesai.bg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: tokens.statusSelesai.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.verified_rounded,
                    size: 18,
                    color: tokens.statusSelesai.fg,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Status Selesai bersifat final dan tidak dapat diubah lagi.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: tokens.statusSelesai.fg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 16),
            const AdminSectionLabel('Tahap berikutnya'),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final tileWidth = (constraints.maxWidth - 10) / 2;
                final fullWidth = allowed.length == 1 || tileWidth < 180;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final s in allowed)
                      SizedBox(
                        width: fullWidth ? constraints.maxWidth : tileWidth,
                        child: _AspirationStageOptionTile(
                          status: s,
                          selected: effectiveNext == s,
                          enabled: !submitting,
                          onTap: () => onTargetChanged(s),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            Text(
              _responseFieldLabel(effectiveNext),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: tokens.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: controller,
              enabled: !submitting,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: _responseFieldHint(effectiveNext),
              ),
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
                Text(
                  effectiveNext == AspirationStatus.selesai
                      ? 'Tahap akhir menuju Selesai'
                      : 'Lanjut ke tahap berikutnya',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: tokens.textMuted,
                  ),
                ),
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
          const SizedBox(height: 20),
          Divider(height: 1, color: tokens.glassBorder),
          const SizedBox(height: 16),
          _AspirationTimelineSection(item: item),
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
    final stageHint = item.status.stageIndex >= 0
        ? 'Tahap ${item.status.stageIndex + 1}/4'
        : 'Ditunda';
    final buttonLabel = item.status.isFinal
        ? 'Lihat riwayat'
        : (item.status == AspirationStatus.ditinjau && !hasReply
              ? 'Tulis tanggapan'
              : 'Lanjutkan tahap');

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
                '$stageHint · ${item.jumlahDukungan} dukungan',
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
                    'Tanggapan resmi terakhir',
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
                    buttonLabel,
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
  final _responseController = TextEditingController();
  late AspirationStatus? _selectedTarget;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final allowed = widget.aspiration.status.allowedNextTransitions;
    _selectedTarget = allowed.isEmpty ? null : allowed.first;
  }

  @override
  void dispose() {
    _responseController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final allowed = widget.aspiration.status.allowedNextTransitions;
    final effectiveNext = allowed.contains(_selectedTarget)
        ? _selectedTarget
        : allowed.firstOrNull;
    if (effectiveNext == null || _submitting) return;

    final text = _responseController.text.trim();
    if (effectiveNext != AspirationStatus.ditinjau && text.isEmpty) {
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
          status: effectiveNext,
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
    final allowed = widget.aspiration.status.allowedNextTransitions;
    final effectiveNext = allowed.contains(_selectedTarget)
        ? _selectedTarget
        : allowed.firstOrNull;
    final isFinal = widget.aspiration.status.isFinal || allowed.isEmpty;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: tokens.surfaceCard,
            borderRadius: BorderRadius.circular(28),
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
                const SizedBox(height: 14),
                StatusStageStepper.aspiration(
                  currentStatus: widget.aspiration.status,
                  targetStatus: effectiveNext,
                  compact: true,
                ),
                if (isFinal) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: tokens.statusSelesai.bg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: tokens.statusSelesai.border),
                    ),
                    child: Text(
                      'Status Selesai bersifat final dan tidak dapat diubah lagi.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: tokens.statusSelesai.fg,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _AspirationTimelineSection(item: widget.aspiration),
                  const SizedBox(height: 18),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0, 52),
                    ),
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Tutup'),
                  ),
                ] else ...[
                  const SizedBox(height: 16),
                  const AdminSectionLabel('Tahap berikutnya'),
                  const SizedBox(height: 10),
                  for (var i = 0; i < allowed.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _AspirationStageOptionTile(
                      status: allowed[i],
                      selected: effectiveNext == allowed[i],
                      enabled: !_submitting,
                      onTap: () => setState(() {
                        _selectedTarget = allowed[i];
                        _error = null;
                      }),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    _responseFieldLabel(effectiveNext),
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
                    decoration: InputDecoration(
                      hintText: _responseFieldHint(effectiveNext),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      style: TextStyle(fontSize: 13, color: scheme.error),
                    ),
                  ],
                  const SizedBox(height: 18),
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
                  const SizedBox(height: 18),
                  Divider(height: 1, color: tokens.glassBorder),
                  const SizedBox(height: 14),
                  _AspirationTimelineSection(item: widget.aspiration),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
