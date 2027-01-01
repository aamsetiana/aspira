// ============================================================================
// ASPIRA — Model Aspiration (tabel `aspirations`)
// ============================================================================

import 'package:freezed_annotation/freezed_annotation.dart';

import 'enums.dart';

part 'aspiration.freezed.dart';
part 'aspiration.g.dart';

@freezed
abstract class AspirationStatusHistoryEntry
    with _$AspirationStatusHistoryEntry {
  const factory AspirationStatusHistoryEntry({
    required String id,
    @JsonKey(name: 'aspiration_id') required String aspirationId,
    required AspirationStatus status,
    String? catatan,
    @JsonKey(name: 'admin_id') String? adminId,
    @JsonKey(name: 'dibuat_pada') required DateTime dibuatPada,
  }) = _AspirationStatusHistoryEntry;

  factory AspirationStatusHistoryEntry.fromJson(Map<String, Object?> json) =>
      _$AspirationStatusHistoryEntryFromJson(json);
}

@freezed
abstract class Aspiration with _$Aspiration {
  const factory Aspiration({
    required String id,
    @JsonKey(name: 'pembuat_id') required String pembuatId,
    required String judul,
    required String isi,
    @Default(AspirationStatus.ditinjau) AspirationStatus status,
    String? tanggapan,
    @JsonKey(name: 'dibuat_pada') required DateTime dibuatPada,
    @JsonKey(name: 'diperbarui_pada') required DateTime diperbaruiPada,
    String? pembuatDisamarkan,
    @Default(0) int jumlahDukungan,
    @Default(false) bool didukungOlehSaya,
    @Default(<AspirationStatusHistoryEntry>[])
    List<AspirationStatusHistoryEntry> riwayatStatus,
  }) = _Aspiration;

  factory Aspiration.fromJson(Map<String, Object?> json) =>
      _$AspirationFromJson(json);
}

class CreateAspirationInput {
  const CreateAspirationInput({
    required this.judul,
    required this.isi,
  });

  final String judul;
  final String isi;
}
