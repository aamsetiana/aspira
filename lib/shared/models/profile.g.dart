// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Profile _$ProfileFromJson(Map<String, dynamic> json) => _Profile(
  id: json['id'] as String,
  nama: json['nama'] as String,
  peran:
      $enumDecodeNullable(_$UserRoleEnumMap, json['peran']) ?? UserRole.warga,
  dibuatPada: DateTime.parse(json['dibuat_pada'] as String),
  email: json['email'] as String?,
  avatarUrl: json['avatar_url'] as String?,
  diperbaruiPada: json['diperbarui_pada'] == null
      ? null
      : DateTime.parse(json['diperbarui_pada'] as String),
);

Map<String, dynamic> _$ProfileToJson(_Profile instance) => <String, dynamic>{
  'id': instance.id,
  'nama': instance.nama,
  'peran': _$UserRoleEnumMap[instance.peran]!,
  'dibuat_pada': instance.dibuatPada.toIso8601String(),
  'email': instance.email,
  'avatar_url': instance.avatarUrl,
  'diperbarui_pada': instance.diperbaruiPada?.toIso8601String(),
};

const _$UserRoleEnumMap = {UserRole.warga: 'warga', UserRole.admin: 'admin'};
