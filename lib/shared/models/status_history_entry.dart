// ============================================================================
// ASPIRA — Model StatusHistoryEntry (tabel `status_history`, append-only)
// ============================================================================

import 'package:freezed_annotation/freezed_annotation.dart';

import 'enums.dart';

part 'status_history_entry.freezed.dart';
part 'status_history_entry.g.dart';

@freezed
abstract class StatusHistoryEntry with _$StatusHistoryEntry {
  const factory StatusHistoryEntry({
    required String id,
    @JsonKey(name: 'report_id') required String reportId,
    required ReportStatus status,
    String? catatan,
    @JsonKey(name: 'admin_id') String? adminId,
    @JsonKey(name: 'dibuat_pada') required DateTime dibuatPada,
    String? adminNama,
  }) = _StatusHistoryEntry;

  factory StatusHistoryEntry.fromJson(Map<String, Object?> json) =>
      _$StatusHistoryEntryFromJson(json);
}
