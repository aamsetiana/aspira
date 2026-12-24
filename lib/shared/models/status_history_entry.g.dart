// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'status_history_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_StatusHistoryEntry _$StatusHistoryEntryFromJson(Map<String, dynamic> json) =>
    _StatusHistoryEntry(
      id: json['id'] as String,
      reportId: json['report_id'] as String,
      status: $enumDecode(_$ReportStatusEnumMap, json['status']),
      catatan: json['catatan'] as String?,
      adminId: json['admin_id'] as String?,
      dibuatPada: DateTime.parse(json['dibuat_pada'] as String),
      adminNama: json['adminNama'] as String?,
    );

Map<String, dynamic> _$StatusHistoryEntryToJson(_StatusHistoryEntry instance) =>
    <String, dynamic>{
      'id': instance.id,
      'report_id': instance.reportId,
      'status': _$ReportStatusEnumMap[instance.status]!,
      'catatan': instance.catatan,
      'admin_id': instance.adminId,
      'dibuat_pada': instance.dibuatPada.toIso8601String(),
      'adminNama': instance.adminNama,
    };

const _$ReportStatusEnumMap = {
  ReportStatus.menunggu: 'menunggu',
  ReportStatus.diverifikasi: 'diverifikasi',
  ReportStatus.diproses: 'diproses',
  ReportStatus.selesai: 'selesai',
  ReportStatus.ditolak: 'ditolak',
};
