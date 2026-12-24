// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'status_history_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$StatusHistoryEntry {

 String get id;@JsonKey(name: 'report_id') String get reportId; ReportStatus get status; String? get catatan;@JsonKey(name: 'admin_id') String? get adminId;@JsonKey(name: 'dibuat_pada') DateTime get dibuatPada; String? get adminNama;
/// Create a copy of StatusHistoryEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StatusHistoryEntryCopyWith<StatusHistoryEntry> get copyWith => _$StatusHistoryEntryCopyWithImpl<StatusHistoryEntry>(this as StatusHistoryEntry, _$identity);

  /// Serializes this StatusHistoryEntry to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as StatusHistoryEntry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StatusHistoryEntry&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.reportId, _this.reportId) || other.reportId == _this.reportId)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.catatan, _this.catatan) || other.catatan == _this.catatan)&&(identical(other.adminId, _this.adminId) || other.adminId == _this.adminId)&&(identical(other.dibuatPada, _this.dibuatPada) || other.dibuatPada == _this.dibuatPada)&&(identical(other.adminNama, _this.adminNama) || other.adminNama == _this.adminNama));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as StatusHistoryEntry;
  return Object.hash(runtimeType,_this.id,_this.reportId,_this.status,_this.catatan,_this.adminId,_this.dibuatPada,_this.adminNama);
}

@override
String toString() {
  final _this = this as StatusHistoryEntry;
  return 'StatusHistoryEntry(id: ${_this.id}, reportId: ${_this.reportId}, status: ${_this.status}, catatan: ${_this.catatan}, adminId: ${_this.adminId}, dibuatPada: ${_this.dibuatPada}, adminNama: ${_this.adminNama})';
}


}

/// @nodoc
abstract mixin class $StatusHistoryEntryCopyWith<$Res>  {
  factory $StatusHistoryEntryCopyWith(StatusHistoryEntry value, $Res Function(StatusHistoryEntry) _then) = _$StatusHistoryEntryCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'report_id') String reportId, ReportStatus status, String? catatan,@JsonKey(name: 'admin_id') String? adminId,@JsonKey(name: 'dibuat_pada') DateTime dibuatPada, String? adminNama
});




}
/// @nodoc
class _$StatusHistoryEntryCopyWithImpl<$Res>
    implements $StatusHistoryEntryCopyWith<$Res> {
  _$StatusHistoryEntryCopyWithImpl(this._self, this._then);

  final StatusHistoryEntry _self;
  final $Res Function(StatusHistoryEntry) _then;

/// Create a copy of StatusHistoryEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? reportId = null,Object? status = null,Object? catatan = freezed,Object? adminId = freezed,Object? dibuatPada = null,Object? adminNama = freezed,}) {
  return _then(StatusHistoryEntry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,reportId: null == reportId ? _self.reportId : reportId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ReportStatus,catatan: freezed == catatan ? _self.catatan : catatan // ignore: cast_nullable_to_non_nullable
as String?,adminId: freezed == adminId ? _self.adminId : adminId // ignore: cast_nullable_to_non_nullable
as String?,dibuatPada: null == dibuatPada ? _self.dibuatPada : dibuatPada // ignore: cast_nullable_to_non_nullable
as DateTime,adminNama: freezed == adminNama ? _self.adminNama : adminNama // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [StatusHistoryEntry].
extension StatusHistoryEntryPatterns on StatusHistoryEntry {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StatusHistoryEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StatusHistoryEntry() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StatusHistoryEntry value)  $default,){
final _that = this;
switch (_that) {
case _StatusHistoryEntry():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StatusHistoryEntry value)?  $default,){
final _that = this;
switch (_that) {
case _StatusHistoryEntry() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'report_id')  String reportId,  ReportStatus status,  String? catatan, @JsonKey(name: 'admin_id')  String? adminId, @JsonKey(name: 'dibuat_pada')  DateTime dibuatPada,  String? adminNama)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StatusHistoryEntry() when $default != null:
return $default(_that.id,_that.reportId,_that.status,_that.catatan,_that.adminId,_that.dibuatPada,_that.adminNama);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'report_id')  String reportId,  ReportStatus status,  String? catatan, @JsonKey(name: 'admin_id')  String? adminId, @JsonKey(name: 'dibuat_pada')  DateTime dibuatPada,  String? adminNama)  $default,) {final _that = this;
switch (_that) {
case _StatusHistoryEntry():
return $default(_that.id,_that.reportId,_that.status,_that.catatan,_that.adminId,_that.dibuatPada,_that.adminNama);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'report_id')  String reportId,  ReportStatus status,  String? catatan, @JsonKey(name: 'admin_id')  String? adminId, @JsonKey(name: 'dibuat_pada')  DateTime dibuatPada,  String? adminNama)?  $default,) {final _that = this;
switch (_that) {
case _StatusHistoryEntry() when $default != null:
return $default(_that.id,_that.reportId,_that.status,_that.catatan,_that.adminId,_that.dibuatPada,_that.adminNama);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _StatusHistoryEntry implements StatusHistoryEntry {
  const _StatusHistoryEntry({required this.id, @JsonKey(name: 'report_id') required this.reportId, required this.status, this.catatan, @JsonKey(name: 'admin_id') this.adminId, @JsonKey(name: 'dibuat_pada') required this.dibuatPada, this.adminNama});
  factory _StatusHistoryEntry.fromJson(Map<String, dynamic> json) => _$StatusHistoryEntryFromJson(json);

@override final  String id;
@override@JsonKey(name: 'report_id') final  String reportId;
@override final  ReportStatus status;
@override final  String? catatan;
@override@JsonKey(name: 'admin_id') final  String? adminId;
@override@JsonKey(name: 'dibuat_pada') final  DateTime dibuatPada;
@override final  String? adminNama;

/// Create a copy of StatusHistoryEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StatusHistoryEntryCopyWith<_StatusHistoryEntry> get copyWith => __$StatusHistoryEntryCopyWithImpl<_StatusHistoryEntry>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StatusHistoryEntryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StatusHistoryEntry&&(identical(other.id, id) || other.id == id)&&(identical(other.reportId, reportId) || other.reportId == reportId)&&(identical(other.status, status) || other.status == status)&&(identical(other.catatan, catatan) || other.catatan == catatan)&&(identical(other.adminId, adminId) || other.adminId == adminId)&&(identical(other.dibuatPada, dibuatPada) || other.dibuatPada == dibuatPada)&&(identical(other.adminNama, adminNama) || other.adminNama == adminNama));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,reportId,status,catatan,adminId,dibuatPada,adminNama);
}

@override
String toString() {
    return 'StatusHistoryEntry(id: $id, reportId: $reportId, status: $status, catatan: $catatan, adminId: $adminId, dibuatPada: $dibuatPada, adminNama: $adminNama)';
}


}

/// @nodoc
abstract mixin class _$StatusHistoryEntryCopyWith<$Res> implements $StatusHistoryEntryCopyWith<$Res> {
  factory _$StatusHistoryEntryCopyWith(_StatusHistoryEntry value, $Res Function(_StatusHistoryEntry) _then) = __$StatusHistoryEntryCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'report_id') String reportId, ReportStatus status, String? catatan,@JsonKey(name: 'admin_id') String? adminId,@JsonKey(name: 'dibuat_pada') DateTime dibuatPada, String? adminNama
});




}
/// @nodoc
class __$StatusHistoryEntryCopyWithImpl<$Res>
    implements _$StatusHistoryEntryCopyWith<$Res> {
  __$StatusHistoryEntryCopyWithImpl(this._self, this._then);

  final _StatusHistoryEntry _self;
  final $Res Function(_StatusHistoryEntry) _then;

/// Create a copy of StatusHistoryEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? reportId = null,Object? status = null,Object? catatan = freezed,Object? adminId = freezed,Object? dibuatPada = null,Object? adminNama = freezed,}) {
  return _then(_StatusHistoryEntry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,reportId: null == reportId ? _self.reportId : reportId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ReportStatus,catatan: freezed == catatan ? _self.catatan : catatan // ignore: cast_nullable_to_non_nullable
as String?,adminId: freezed == adminId ? _self.adminId : adminId // ignore: cast_nullable_to_non_nullable
as String?,dibuatPada: null == dibuatPada ? _self.dibuatPada : dibuatPada // ignore: cast_nullable_to_non_nullable
as DateTime,adminNama: freezed == adminNama ? _self.adminNama : adminNama // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
