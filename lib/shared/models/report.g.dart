// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Report _$ReportFromJson(Map<String, dynamic> json) => _Report(
  id: json['id'] as String,
  pelaporId: json['pelapor_id'] as String,
  kategori: $enumDecode(_$ReportCategoryEnumMap, json['kategori']),
  deskripsi: json['deskripsi'] as String,
  latitude: (json['latitude'] as num).toDouble(),
  longitude: (json['longitude'] as num).toDouble(),
  alamat: json['alamat'] as String?,
  status:
      $enumDecodeNullable(_$ReportStatusEnumMap, json['status']) ??
      ReportStatus.menunggu,
  dibuatPada: DateTime.parse(json['dibuat_pada'] as String),
  diperbaruiPada: DateTime.parse(json['diperbarui_pada'] as String),
  kode: json['kode'] as String?,
  pelaporDisamarkan: json['pelaporDisamarkan'] as String?,
  jumlahDukungan: (json['jumlahDukungan'] as num?)?.toInt() ?? 0,
  didukungOlehSaya: json['didukungOlehSaya'] as bool? ?? false,
  fotos:
      (json['fotos'] as List<dynamic>?)
          ?.map((e) => ReportPhoto.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <ReportPhoto>[],
  riwayatStatus:
      (json['riwayatStatus'] as List<dynamic>?)
          ?.map((e) => StatusHistoryEntry.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <StatusHistoryEntry>[],
);

Map<String, dynamic> _$ReportToJson(_Report instance) => <String, dynamic>{
  'id': instance.id,
  'pelapor_id': instance.pelaporId,
  'kategori': _$ReportCategoryEnumMap[instance.kategori]!,
  'deskripsi': instance.deskripsi,
  'latitude': instance.latitude,
  'longitude': instance.longitude,
  'alamat': instance.alamat,
  'status': _$ReportStatusEnumMap[instance.status]!,
  'dibuat_pada': instance.dibuatPada.toIso8601String(),
  'diperbarui_pada': instance.diperbaruiPada.toIso8601String(),
  'kode': instance.kode,
  'pelaporDisamarkan': instance.pelaporDisamarkan,
  'jumlahDukungan': instance.jumlahDukungan,
  'didukungOlehSaya': instance.didukungOlehSaya,
  'fotos': instance.fotos,
  'riwayatStatus': instance.riwayatStatus,
};

const _$ReportCategoryEnumMap = {
  ReportCategory.jalanRusak: 'jalan_rusak',
  ReportCategory.lampuMati: 'lampu_mati',
  ReportCategory.sampah: 'sampah',
  ReportCategory.drainase: 'drainase',
  ReportCategory.fasilitasUmum: 'fasilitas_umum',
  ReportCategory.lainnya: 'lainnya',
};

const _$ReportStatusEnumMap = {
  ReportStatus.menunggu: 'menunggu',
  ReportStatus.diverifikasi: 'diverifikasi',
  ReportStatus.diproses: 'diproses',
  ReportStatus.selesai: 'selesai',
  ReportStatus.ditolak: 'ditolak',
};

_NearbyReport _$NearbyReportFromJson(Map<String, dynamic> json) =>
    _NearbyReport(
      id: json['id'] as String,
      kategori: $enumDecode(_$ReportCategoryEnumMap, json['kategori']),
      deskripsi: json['deskripsi'] as String,
      status: $enumDecode(_$ReportStatusEnumMap, json['status']),
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      jarakM: (json['jarak_m'] as num).toDouble(),
      jumlahDukungan: (json['jumlah_dukungan'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$NearbyReportToJson(_NearbyReport instance) =>
    <String, dynamic>{
      'id': instance.id,
      'kategori': _$ReportCategoryEnumMap[instance.kategori]!,
      'deskripsi': instance.deskripsi,
      'status': _$ReportStatusEnumMap[instance.status]!,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'jarak_m': instance.jarakM,
      'jumlah_dukungan': instance.jumlahDukungan,
    };
