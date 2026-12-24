// ============================================================================
// ASPIRA — Model Aspiration (tabel `aspirations`)
// ============================================================================

import 'package:freezed_annotation/freezed_annotation.dart';

import 'enums.dart';

part 'aspiration.freezed.dart';
part 'aspiration.g.dart';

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
