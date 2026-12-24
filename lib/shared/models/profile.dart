// ============================================================================
// ASPIRA — Model Profile (tabel `profiles`)
// ============================================================================

import 'package:freezed_annotation/freezed_annotation.dart';

import 'enums.dart';

part 'profile.freezed.dart';
part 'profile.g.dart';

@freezed
abstract class Profile with _$Profile {
  const factory Profile({
    required String id,
    required String nama,
    @Default(UserRole.warga) UserRole peran,
    @JsonKey(name: 'dibuat_pada') required DateTime dibuatPada,
    String? email,
  }) = _Profile;

  factory Profile.fromJson(Map<String, Object?> json) => _$ProfileFromJson(json);
}
