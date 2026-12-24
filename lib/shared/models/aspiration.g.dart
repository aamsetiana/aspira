// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'aspiration.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Aspiration _$AspirationFromJson(Map<String, dynamic> json) => _Aspiration(
  id: json['id'] as String,
  pembuatId: json['pembuat_id'] as String,
  judul: json['judul'] as String,
  isi: json['isi'] as String,
  status:
      $enumDecodeNullable(_$AspirationStatusEnumMap, json['status']) ??
      AspirationStatus.ditinjau,
  tanggapan: json['tanggapan'] as String?,
  dibuatPada: DateTime.parse(json['dibuat_pada'] as String),
  diperbaruiPada: DateTime.parse(json['diperbarui_pada'] as String),
  pembuatDisamarkan: json['pembuatDisamarkan'] as String?,
  jumlahDukungan: (json['jumlahDukungan'] as num?)?.toInt() ?? 0,
  didukungOlehSaya: json['didukungOlehSaya'] as bool? ?? false,
);

Map<String, dynamic> _$AspirationToJson(_Aspiration instance) =>
    <String, dynamic>{
      'id': instance.id,
      'pembuat_id': instance.pembuatId,
      'judul': instance.judul,
      'isi': instance.isi,
      'status': _$AspirationStatusEnumMap[instance.status]!,
      'tanggapan': instance.tanggapan,
      'dibuat_pada': instance.dibuatPada.toIso8601String(),
      'diperbarui_pada': instance.diperbaruiPada.toIso8601String(),
      'pembuatDisamarkan': instance.pembuatDisamarkan,
      'jumlahDukungan': instance.jumlahDukungan,
      'didukungOlehSaya': instance.didukungOlehSaya,
    };

const _$AspirationStatusEnumMap = {
  AspirationStatus.ditinjau: 'ditinjau',
  AspirationStatus.diterima: 'diterima',
  AspirationStatus.belumDapatDilaksanakan: 'belum_dapat_dilaksanakan',
};
