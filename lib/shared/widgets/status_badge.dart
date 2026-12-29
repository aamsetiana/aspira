// ============================================================================
// ASPIRA — Lencana status (WAJIB: titik warna + label teks, RANCANGAN §7.3)
// ============================================================================

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../models/enums.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.status, super.key});

  final ReportStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = AspiraThemeTokens.of(context).statusForReport(status);
    return _BadgePill(label: status.label, colors: colors);
  }
}

class AspirationStatusBadge extends StatelessWidget {
  const AspirationStatusBadge({required this.status, super.key});

  final AspirationStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = AspiraThemeTokens.of(context).statusForAspiration(status);
    return _BadgePill(label: status.label, colors: colors);
  }
}

class _BadgePill extends StatelessWidget {
  const _BadgePill({required this.label, required this.colors});

  final String label;
  final StatusPillColors colors;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Status: $label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: colors.bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: colors.fg,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.fg,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
