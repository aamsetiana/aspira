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
    return _BadgePill(
      label: status.label,
      color: StatusColors.forStatus(status),
    );
  }
}

class AspirationStatusBadge extends StatelessWidget {
  const AspirationStatusBadge({required this.status, super.key});

  final AspirationStatus status;

  @override
  Widget build(BuildContext context) {
    return _BadgePill(
      label: status.label,
      color: AspirationStatusColors.forStatus(status),
    );
  }
}

class _BadgePill extends StatelessWidget {
  const _BadgePill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = color.withValues(alpha: isDark ? 0.22 : 0.12);
    final fg = isDark ? Color.lerp(color, Colors.white, 0.45)! : Color.lerp(color, Colors.black, 0.30)!;

    return Semantics(
      label: 'Status: $label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withValues(alpha: isDark ? 0.38 : 0.22)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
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
