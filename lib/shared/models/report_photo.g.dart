// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'report_photo.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ReportPhoto _$ReportPhotoFromJson(Map<String, dynamic> json) => _ReportPhoto(
  id: json['id'] as String,
  reportId: json['report_id'] as String,
  jalurFile: json['jalur_file'] as String,
  jenis: $enumDecode(_$PhotoKindEnumMap, json['jenis']),
  urutan: (json['urutan'] as num?)?.toInt() ?? 0,
  dibuatPada: DateTime.parse(json['dibuat_pada'] as String),
  publicUrl: json['publicUrl'] as String?,
);

Map<String, dynamic> _$ReportPhotoToJson(_ReportPhoto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'report_id': instance.reportId,
      'jalur_file': instance.jalurFile,
      'jenis': _$PhotoKindEnumMap[instance.jenis]!,
      'urutan': instance.urutan,
      'dibuat_pada': instance.dibuatPada.toIso8601String(),
      'publicUrl': instance.publicUrl,
    };

const _$PhotoKindEnumMap = {PhotoKind.bukti: 'bukti', PhotoKind.hasil: 'hasil'};
