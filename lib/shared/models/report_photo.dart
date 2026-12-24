// ============================================================================
// ASPIRA — Model ReportPhoto (tabel `report_photos`)
// ============================================================================

import 'package:freezed_annotation/freezed_annotation.dart';

import 'enums.dart';

part 'report_photo.freezed.dart';
part 'report_photo.g.dart';

@freezed
abstract class ReportPhoto with _$ReportPhoto {
  const factory ReportPhoto({
    required String id,
    @JsonKey(name: 'report_id') required String reportId,
    @JsonKey(name: 'jalur_file') required String jalurFile,
    required PhotoKind jenis,
    @Default(0) int urutan,
    @JsonKey(name: 'dibuat_pada') required DateTime dibuatPada,
    String? publicUrl,
  }) = _ReportPhoto;

  factory ReportPhoto.fromJson(Map<String, Object?> json) =>
      _$ReportPhotoFromJson(json);
}
