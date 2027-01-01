// ============================================================================
// ASPIRA — Stepper Alur Status 4 Tahap (Aduan & Aspirasi)
// ----------------------------------------------------------------------------
// Selalu menyandingkan warna status dengan label teks (RANCANGAN.md §7.3).
// Responsif: rail horizontal di lebar >= 340 px; bilah 4 segmen + kisi 2×2
// di lebar < 340 px / mode kompak agar bebas overflow di 360×800.
// ============================================================================

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../models/enums.dart';

class _StageItem {
  const _StageItem({
    required this.label,
    required this.colors,
  });

  final String label;
  final StatusPillColors colors;
}

class StatusStageStepper extends StatelessWidget {
  const StatusStageStepper._({
    required this.title,
    required this.currentIndex,
    required this.targetIndex,
    required this.isBranch,
    required this.branchMessage,
    required this.branchIcon,
    required this.reportCurrent,
    required this.reportTarget,
    required this.aspirationCurrent,
    required this.aspirationTarget,
    required this.compact,
    super.key,
  });

  factory StatusStageStepper.report({
    required ReportStatus currentStatus,
    ReportStatus? targetStatus,
    bool compact = false,
    Key? key,
  }) {
    return StatusStageStepper._(
      key: key,
      title: 'Alur penanganan',
      currentIndex: currentStatus.stageIndex,
      targetIndex: targetStatus?.stageIndex ?? -1,
      isBranch: currentStatus == ReportStatus.ditolak,
      branchMessage:
          'Laporan saat ini ditolak. Anda dapat membukanya kembali ke tahap Menunggu untuk ditinjau ulang.',
      branchIcon: Icons.cancel_outlined,
      reportCurrent: currentStatus,
      reportTarget: targetStatus,
      aspirationCurrent: null,
      aspirationTarget: null,
      compact: compact,
    );
  }

  factory StatusStageStepper.aspiration({
    required AspirationStatus currentStatus,
    AspirationStatus? targetStatus,
    bool compact = false,
    Key? key,
  }) {
    return StatusStageStepper._(
      key: key,
      title: 'Tahap tindak lanjut',
      currentIndex: currentStatus.stageIndex,
      targetIndex: targetStatus?.stageIndex ?? -1,
      isBranch: currentStatus == AspirationStatus.belumDapatDilaksanakan,
      branchMessage:
          'Usulan belum dapat dilaksanakan saat ini. Anda dapat membukanya kembali ke tahap Ditinjau untuk evaluasi ulang.',
      branchIcon: Icons.pause_circle_outline_rounded,
      reportCurrent: null,
      reportTarget: null,
      aspirationCurrent: currentStatus,
      aspirationTarget: targetStatus,
      compact: compact,
    );
  }

  final String title;
  final int currentIndex;
  final int targetIndex;
  final bool isBranch;
  final String branchMessage;
  final IconData branchIcon;
  final ReportStatus? reportCurrent;
  final ReportStatus? reportTarget;
  final AspirationStatus? aspirationCurrent;
  final AspirationStatus? aspirationTarget;
  final bool compact;

  List<_StageItem> _buildStages(AspiraThemeTokens tokens) {
    if (reportCurrent != null) {
      const order = [
        ReportStatus.menunggu,
        ReportStatus.diverifikasi,
        ReportStatus.diproses,
        ReportStatus.selesai,
      ];
      return [
        for (final s in order)
          _StageItem(
            label: s.label,
            colors: tokens.statusForReport(s),
          ),
      ];
    }
    const order = [
      AspirationStatus.ditinjau,
      AspirationStatus.diterima,
      AspirationStatus.diproses,
      AspirationStatus.selesai,
    ];
    return [
      for (final s in order)
        _StageItem(
          label: s.label,
          colors: tokens.statusForAspiration(s),
        ),
    ];
  }

  String _progressLabel() {
    if (isBranch) return 'Perlu dibuka ulang';
    if (currentIndex >= 3) return 'Tahap 4 / 4 · Tuntas';
    final step = (currentIndex < 0 ? 0 : currentIndex) + 1;
    return 'Tahap $step / 4';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final stages = _buildStages(tokens);
    final counterColors = isBranch
        ? tokens.statusDitolak
        : (currentIndex >= 3
              ? tokens.statusSelesai
              : stages[currentIndex.clamp(0, 3)].colors);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.glassStrong,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: tokens.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: counterColors.bg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: counterColors.border),
                ),
                child: Text(
                  _progressLabel(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: counterColors.fg,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              if (!compact && constraints.maxWidth >= 340) {
                return _HorizontalStageRail(
                  stages: stages,
                  currentIndex: currentIndex,
                  targetIndex: targetIndex,
                  isBranch: isBranch,
                );
              }
              return _CompactStageGrid(
                stages: stages,
                currentIndex: currentIndex,
                targetIndex: targetIndex,
                isBranch: isBranch,
              );
            },
          ),
          if (isBranch) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: tokens.statusDitolak.bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: tokens.statusDitolak.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    branchIcon,
                    size: 16,
                    color: tokens.statusDitolak.fg,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      branchMessage,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: tokens.statusDitolak.fg,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HorizontalStageRail extends StatelessWidget {
  const _HorizontalStageRail({
    required this.stages,
    required this.currentIndex,
    required this.targetIndex,
    required this.isBranch,
  });

  final List<_StageItem> stages;
  final int currentIndex;
  final int targetIndex;
  final bool isBranch;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final checkFg = tokens.isDark ? tokens.surfaceCard : Colors.white;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < stages.length; i++)
          Expanded(
            child: Builder(
              builder: (context) {
                final stage = stages[i];
                final completed =
                    !isBranch &&
                    (i < currentIndex || (currentIndex >= 3 && i == 3));
                final isCurrent =
                    !isBranch && i == currentIndex && currentIndex < 3;
                final isTarget =
                    targetIndex == i && (isBranch || i != currentIndex);

                final circleBg = completed
                    ? stage.colors.fg
                    : (isCurrent
                          ? stage.colors.bg
                          : (isTarget
                                ? tokens.accentContainer
                                : tokens.surfaceVariant));
                final circleBorder = completed
                    ? stage.colors.fg
                    : (isCurrent
                          ? stage.colors.fg
                          : (isTarget ? tokens.accent : tokens.glassBorder));
                final labelColor = completed || isCurrent
                    ? tokens.textPrimary
                    : (isTarget ? tokens.accent : tokens.textMuted);

                final leftFilled = !isBranch && i <= currentIndex;
                final leftTargeted =
                    !isBranch &&
                    targetIndex == i &&
                    targetIndex > currentIndex;
                final rightFilled = !isBranch && i < currentIndex;
                final rightTargeted =
                    !isBranch && targetIndex == i + 1 && i == currentIndex;

                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: i == 0
                              ? const SizedBox.shrink()
                              : AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  height: 3,
                                  decoration: BoxDecoration(
                                    color: leftFilled
                                        ? stage.colors.fg
                                        : (leftTargeted
                                              ? tokens.accent.withValues(
                                                  alpha: 0.45,
                                                )
                                              : tokens.glassBorder),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: circleBg,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: circleBorder,
                              width: isCurrent || isTarget ? 2 : 1,
                            ),
                          ),
                          child: completed
                              ? Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: checkFg,
                                )
                              : Text(
                                  '${i + 1}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isCurrent
                                        ? stage.colors.fg
                                        : (isTarget
                                              ? tokens.onAccentContainer
                                              : tokens.textMuted),
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                        ),
                        Expanded(
                          child: i == stages.length - 1
                              ? const SizedBox.shrink()
                              : AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  height: 3,
                                  decoration: BoxDecoration(
                                    color: rightFilled
                                        ? stages[i + 1].colors.fg
                                        : (rightTargeted
                                              ? tokens.accent.withValues(
                                                  alpha: 0.45,
                                                )
                                              : tokens.glassBorder),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Text(
                        stage.label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isCurrent || isTarget || completed
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: labelColor,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }
}

class _CompactStageGrid extends StatelessWidget {
  const _CompactStageGrid({
    required this.stages,
    required this.currentIndex,
    required this.targetIndex,
    required this.isBranch,
  });

  final List<_StageItem> stages;
  final int currentIndex;
  final int targetIndex;
  final bool isBranch;

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final checkFg = tokens.isDark ? tokens.surfaceCard : Colors.white;

    Widget buildChip(int i) {
      final stage = stages[i];
      final completed =
          !isBranch && (i < currentIndex || (currentIndex >= 3 && i == 3));
      final isCurrent = !isBranch && i == currentIndex && currentIndex < 3;
      final isTarget = targetIndex == i && (isBranch || i != currentIndex);

      final chipBg = isCurrent
          ? stage.colors.bg
          : (isTarget ? tokens.accentContainer : tokens.glass);
      final chipBorder = isCurrent
          ? stage.colors.fg
          : (isTarget
                ? tokens.accent
                : (completed ? stage.colors.border : tokens.glassBorder));

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: chipBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: chipBorder,
            width: isCurrent || isTarget ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: completed
                    ? stage.colors.fg
                    : (isCurrent
                          ? stage.colors.fg
                          : (isTarget
                                ? tokens.accent
                                : tokens.surfaceVariant)),
                shape: BoxShape.circle,
              ),
              child: completed
                  ? Icon(Icons.check_rounded, size: 13, color: checkFg)
                  : Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isCurrent
                            ? checkFg
                            : (isTarget ? tokens.onAccent : tokens.textMuted),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                stage.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isCurrent || isTarget || completed
                      ? FontWeight.w600
                      : FontWeight.w500,
                  color: isCurrent
                      ? stage.colors.fg
                      : (isTarget
                            ? tokens.onAccentContainer
                            : (completed
                                  ? tokens.textPrimary
                                  : tokens.textMuted)),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var i = 0; i < stages.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  height: 6,
                  decoration: BoxDecoration(
                    color: !isBranch && i <= currentIndex
                        ? stages[i].colors.fg
                        : (targetIndex == i
                              ? tokens.accent.withValues(alpha: 0.45)
                              : tokens.surfaceVariant),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: buildChip(0)),
            const SizedBox(width: 8),
            Expanded(child: buildChip(1)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: buildChip(2)),
            const SizedBox(width: 8),
            Expanded(child: buildChip(3)),
          ],
        ),
      ],
    );
  }
}
