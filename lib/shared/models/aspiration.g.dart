// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'aspiration.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AspirationStatusHistoryEntry _$AspirationStatusHistoryEntryFromJson(
  Map<String, dynamic> json,
) => _AspirationStatusHistoryEntry(
  id: json['id'] as String,
  aspirationId: json['aspiration_id'] as String,
  status: $enumDecode(_$AspirationStatusEnumMap, json['status']),
  catatan: json['catatan'] as String?,
  adminId: json['admin_id'] as String?,
  dibuatPada: DateTime.parse(json['dibuat_pada'] as String),
);

Map<String, dynamic> _$AspirationStatusHistoryEntryToJson(
  _AspirationStatusHistoryEntry instance,
) => <String, dynamic>{
  'id': instance.id,
  'aspiration_id': instance.aspirationId,
  'status': _$AspirationStatusEnumMap[instance.status]!,
  'catatan': instance.catatan,
  'admin_id': instance.adminId,
  'dibuat_pada': instance.dibuatPada.toIso8601String(),
};

const _$AspirationStatusEnumMap = {
  AspirationStatus.ditinjau: 'ditinjau',
  AspirationStatus.diterima: 'diterima',
  AspirationStatus.diproses: 'diproses',
  AspirationStatus.selesai: 'selesai',
  AspirationStatus.belumDapatDilaksanakan: 'belum_dapat_dilaksanakan',
};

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
  riwayatStatus:
      (json['riwayatStatus'] as List<dynamic>?)
          ?.map(
            (e) => AspirationStatusHistoryEntry.fromJson(
              e as Map<String, dynamic>,
            ),
          )
          .toList() ??
      const <AspirationStatusHistoryEntry>[],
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
      'riwayatStatus': instance.riwayatStatus,
    };
