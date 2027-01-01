// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'aspiration.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AspirationStatusHistoryEntry {

 String get id;@JsonKey(name: 'aspiration_id') String get aspirationId; AspirationStatus get status; String? get catatan;@JsonKey(name: 'admin_id') String? get adminId;@JsonKey(name: 'dibuat_pada') DateTime get dibuatPada;
/// Create a copy of AspirationStatusHistoryEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AspirationStatusHistoryEntryCopyWith<AspirationStatusHistoryEntry> get copyWith => _$AspirationStatusHistoryEntryCopyWithImpl<AspirationStatusHistoryEntry>(this as AspirationStatusHistoryEntry, _$identity);

  /// Serializes this AspirationStatusHistoryEntry to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AspirationStatusHistoryEntry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AspirationStatusHistoryEntry&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.aspirationId, _this.aspirationId) || other.aspirationId == _this.aspirationId)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.catatan, _this.catatan) || other.catatan == _this.catatan)&&(identical(other.adminId, _this.adminId) || other.adminId == _this.adminId)&&(identical(other.dibuatPada, _this.dibuatPada) || other.dibuatPada == _this.dibuatPada));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AspirationStatusHistoryEntry;
  return Object.hash(runtimeType,_this.id,_this.aspirationId,_this.status,_this.catatan,_this.adminId,_this.dibuatPada);
}

@override
String toString() {
  final _this = this as AspirationStatusHistoryEntry;
  return 'AspirationStatusHistoryEntry(id: ${_this.id}, aspirationId: ${_this.aspirationId}, status: ${_this.status}, catatan: ${_this.catatan}, adminId: ${_this.adminId}, dibuatPada: ${_this.dibuatPada})';
}


}

/// @nodoc
abstract mixin class $AspirationStatusHistoryEntryCopyWith<$Res>  {
  factory $AspirationStatusHistoryEntryCopyWith(AspirationStatusHistoryEntry value, $Res Function(AspirationStatusHistoryEntry) _then) = _$AspirationStatusHistoryEntryCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'aspiration_id') String aspirationId, AspirationStatus status, String? catatan,@JsonKey(name: 'admin_id') String? adminId,@JsonKey(name: 'dibuat_pada') DateTime dibuatPada
});




}
/// @nodoc
class _$AspirationStatusHistoryEntryCopyWithImpl<$Res>
    implements $AspirationStatusHistoryEntryCopyWith<$Res> {
  _$AspirationStatusHistoryEntryCopyWithImpl(this._self, this._then);

  final AspirationStatusHistoryEntry _self;
  final $Res Function(AspirationStatusHistoryEntry) _then;

/// Create a copy of AspirationStatusHistoryEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? aspirationId = null,Object? status = null,Object? catatan = freezed,Object? adminId = freezed,Object? dibuatPada = null,}) {
  return _then(AspirationStatusHistoryEntry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,aspirationId: null == aspirationId ? _self.aspirationId : aspirationId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AspirationStatus,catatan: freezed == catatan ? _self.catatan : catatan // ignore: cast_nullable_to_non_nullable
as String?,adminId: freezed == adminId ? _self.adminId : adminId // ignore: cast_nullable_to_non_nullable
as String?,dibuatPada: null == dibuatPada ? _self.dibuatPada : dibuatPada // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [AspirationStatusHistoryEntry].
extension AspirationStatusHistoryEntryPatterns on AspirationStatusHistoryEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AspirationStatusHistoryEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AspirationStatusHistoryEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AspirationStatusHistoryEntry value)  $default,){
final _that = this;
switch (_that) {
case _AspirationStatusHistoryEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AspirationStatusHistoryEntry value)?  $default,){
final _that = this;
switch (_that) {
case _AspirationStatusHistoryEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'aspiration_id')  String aspirationId,  AspirationStatus status,  String? catatan, @JsonKey(name: 'admin_id')  String? adminId, @JsonKey(name: 'dibuat_pada')  DateTime dibuatPada)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AspirationStatusHistoryEntry() when $default != null:
return $default(_that.id,_that.aspirationId,_that.status,_that.catatan,_that.adminId,_that.dibuatPada);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'aspiration_id')  String aspirationId,  AspirationStatus status,  String? catatan, @JsonKey(name: 'admin_id')  String? adminId, @JsonKey(name: 'dibuat_pada')  DateTime dibuatPada)  $default,) {final _that = this;
switch (_that) {
case _AspirationStatusHistoryEntry():
return $default(_that.id,_that.aspirationId,_that.status,_that.catatan,_that.adminId,_that.dibuatPada);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'aspiration_id')  String aspirationId,  AspirationStatus status,  String? catatan, @JsonKey(name: 'admin_id')  String? adminId, @JsonKey(name: 'dibuat_pada')  DateTime dibuatPada)?  $default,) {final _that = this;
switch (_that) {
case _AspirationStatusHistoryEntry() when $default != null:
return $default(_that.id,_that.aspirationId,_that.status,_that.catatan,_that.adminId,_that.dibuatPada);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AspirationStatusHistoryEntry implements AspirationStatusHistoryEntry {
  const _AspirationStatusHistoryEntry({required this.id, @JsonKey(name: 'aspiration_id') required this.aspirationId, required this.status, this.catatan, @JsonKey(name: 'admin_id') this.adminId, @JsonKey(name: 'dibuat_pada') required this.dibuatPada});
  factory _AspirationStatusHistoryEntry.fromJson(Map<String, dynamic> json) => _$AspirationStatusHistoryEntryFromJson(json);

@override final  String id;
@override@JsonKey(name: 'aspiration_id') final  String aspirationId;
@override final  AspirationStatus status;
@override final  String? catatan;
@override@JsonKey(name: 'admin_id') final  String? adminId;
@override@JsonKey(name: 'dibuat_pada') final  DateTime dibuatPada;

/// Create a copy of AspirationStatusHistoryEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AspirationStatusHistoryEntryCopyWith<_AspirationStatusHistoryEntry> get copyWith => __$AspirationStatusHistoryEntryCopyWithImpl<_AspirationStatusHistoryEntry>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AspirationStatusHistoryEntryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AspirationStatusHistoryEntry&&(identical(other.id, id) || other.id == id)&&(identical(other.aspirationId, aspirationId) || other.aspirationId == aspirationId)&&(identical(other.status, status) || other.status == status)&&(identical(other.catatan, catatan) || other.catatan == catatan)&&(identical(other.adminId, adminId) || other.adminId == adminId)&&(identical(other.dibuatPada, dibuatPada) || other.dibuatPada == dibuatPada));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,aspirationId,status,catatan,adminId,dibuatPada);
}

@override
String toString() {
    return 'AspirationStatusHistoryEntry(id: $id, aspirationId: $aspirationId, status: $status, catatan: $catatan, adminId: $adminId, dibuatPada: $dibuatPada)';
}


}

/// @nodoc
abstract mixin class _$AspirationStatusHistoryEntryCopyWith<$Res> implements $AspirationStatusHistoryEntryCopyWith<$Res> {
  factory _$AspirationStatusHistoryEntryCopyWith(_AspirationStatusHistoryEntry value, $Res Function(_AspirationStatusHistoryEntry) _then) = __$AspirationStatusHistoryEntryCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'aspiration_id') String aspirationId, AspirationStatus status, String? catatan,@JsonKey(name: 'admin_id') String? adminId,@JsonKey(name: 'dibuat_pada') DateTime dibuatPada
});




}
/// @nodoc
class __$AspirationStatusHistoryEntryCopyWithImpl<$Res>
    implements _$AspirationStatusHistoryEntryCopyWith<$Res> {
  __$AspirationStatusHistoryEntryCopyWithImpl(this._self, this._then);

  final _AspirationStatusHistoryEntry _self;
  final $Res Function(_AspirationStatusHistoryEntry) _then;

/// Create a copy of AspirationStatusHistoryEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? aspirationId = null,Object? status = null,Object? catatan = freezed,Object? adminId = freezed,Object? dibuatPada = null,}) {
  return _then(_AspirationStatusHistoryEntry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,aspirationId: null == aspirationId ? _self.aspirationId : aspirationId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AspirationStatus,catatan: freezed == catatan ? _self.catatan : catatan // ignore: cast_nullable_to_non_nullable
as String?,adminId: freezed == adminId ? _self.adminId : adminId // ignore: cast_nullable_to_non_nullable
as String?,dibuatPada: null == dibuatPada ? _self.dibuatPada : dibuatPada // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$Aspiration {

 String get id;@JsonKey(name: 'pembuat_id') String get pembuatId; String get judul; String get isi; AspirationStatus get status; String? get tanggapan;@JsonKey(name: 'dibuat_pada') DateTime get dibuatPada;@JsonKey(name: 'diperbarui_pada') DateTime get diperbaruiPada; String? get pembuatDisamarkan; int get jumlahDukungan; bool get didukungOlehSaya; List<AspirationStatusHistoryEntry> get riwayatStatus;
/// Create a copy of Aspiration
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AspirationCopyWith<Aspiration> get copyWith => _$AspirationCopyWithImpl<Aspiration>(this as Aspiration, _$identity);

  /// Serializes this Aspiration to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Aspiration;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Aspiration&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.pembuatId, _this.pembuatId) || other.pembuatId == _this.pembuatId)&&(identical(other.judul, _this.judul) || other.judul == _this.judul)&&(identical(other.isi, _this.isi) || other.isi == _this.isi)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.tanggapan, _this.tanggapan) || other.tanggapan == _this.tanggapan)&&(identical(other.dibuatPada, _this.dibuatPada) || other.dibuatPada == _this.dibuatPada)&&(identical(other.diperbaruiPada, _this.diperbaruiPada) || other.diperbaruiPada == _this.diperbaruiPada)&&(identical(other.pembuatDisamarkan, _this.pembuatDisamarkan) || other.pembuatDisamarkan == _this.pembuatDisamarkan)&&(identical(other.jumlahDukungan, _this.jumlahDukungan) || other.jumlahDukungan == _this.jumlahDukungan)&&(identical(other.didukungOlehSaya, _this.didukungOlehSaya) || other.didukungOlehSaya == _this.didukungOlehSaya)&&const DeepCollectionEquality().equals(other.riwayatStatus, _this.riwayatStatus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Aspiration;
  return Object.hash(runtimeType,_this.id,_this.pembuatId,_this.judul,_this.isi,_this.status,_this.tanggapan,_this.dibuatPada,_this.diperbaruiPada,_this.pembuatDisamarkan,_this.jumlahDukungan,_this.didukungOlehSaya,const DeepCollectionEquality().hash(_this.riwayatStatus));
}

@override
String toString() {
  final _this = this as Aspiration;
  return 'Aspiration(id: ${_this.id}, pembuatId: ${_this.pembuatId}, judul: ${_this.judul}, isi: ${_this.isi}, status: ${_this.status}, tanggapan: ${_this.tanggapan}, dibuatPada: ${_this.dibuatPada}, diperbaruiPada: ${_this.diperbaruiPada}, pembuatDisamarkan: ${_this.pembuatDisamarkan}, jumlahDukungan: ${_this.jumlahDukungan}, didukungOlehSaya: ${_this.didukungOlehSaya}, riwayatStatus: ${_this.riwayatStatus})';
}


}

/// @nodoc
abstract mixin class $AspirationCopyWith<$Res>  {
  factory $AspirationCopyWith(Aspiration value, $Res Function(Aspiration) _then) = _$AspirationCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'pembuat_id') String pembuatId, String judul, String isi, AspirationStatus status, String? tanggapan,@JsonKey(name: 'dibuat_pada') DateTime dibuatPada,@JsonKey(name: 'diperbarui_pada') DateTime diperbaruiPada, String? pembuatDisamarkan, int jumlahDukungan, bool didukungOlehSaya, List<AspirationStatusHistoryEntry> riwayatStatus
});




}
/// @nodoc
class _$AspirationCopyWithImpl<$Res>
    implements $AspirationCopyWith<$Res> {
  _$AspirationCopyWithImpl(this._self, this._then);

  final Aspiration _self;
  final $Res Function(Aspiration) _then;

/// Create a copy of Aspiration
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? pembuatId = null,Object? judul = null,Object? isi = null,Object? status = null,Object? tanggapan = freezed,Object? dibuatPada = null,Object? diperbaruiPada = null,Object? pembuatDisamarkan = freezed,Object? jumlahDukungan = null,Object? didukungOlehSaya = null,Object? riwayatStatus = null,}) {
  return _then(Aspiration(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,pembuatId: null == pembuatId ? _self.pembuatId : pembuatId // ignore: cast_nullable_to_non_nullable
as String,judul: null == judul ? _self.judul : judul // ignore: cast_nullable_to_non_nullable
as String,isi: null == isi ? _self.isi : isi // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AspirationStatus,tanggapan: freezed == tanggapan ? _self.tanggapan : tanggapan // ignore: cast_nullable_to_non_nullable
as String?,dibuatPada: null == dibuatPada ? _self.dibuatPada : dibuatPada // ignore: cast_nullable_to_non_nullable
as DateTime,diperbaruiPada: null == diperbaruiPada ? _self.diperbaruiPada : diperbaruiPada // ignore: cast_nullable_to_non_nullable
as DateTime,pembuatDisamarkan: freezed == pembuatDisamarkan ? _self.pembuatDisamarkan : pembuatDisamarkan // ignore: cast_nullable_to_non_nullable
as String?,jumlahDukungan: null == jumlahDukungan ? _self.jumlahDukungan : jumlahDukungan // ignore: cast_nullable_to_non_nullable
as int,didukungOlehSaya: null == didukungOlehSaya ? _self.didukungOlehSaya : didukungOlehSaya // ignore: cast_nullable_to_non_nullable
as bool,riwayatStatus: null == riwayatStatus ? _self.riwayatStatus : riwayatStatus // ignore: cast_nullable_to_non_nullable
as List<AspirationStatusHistoryEntry>,
  ));
}

}


/// Adds pattern-matching-related methods to [Aspiration].
extension AspirationPatterns on Aspiration {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Aspiration value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Aspiration() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Aspiration value)  $default,){
final _that = this;
switch (_that) {
case _Aspiration():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Aspiration value)?  $default,){
final _that = this;
switch (_that) {
case _Aspiration() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'pembuat_id')  String pembuatId,  String judul,  String isi,  AspirationStatus status,  String? tanggapan, @JsonKey(name: 'dibuat_pada')  DateTime dibuatPada, @JsonKey(name: 'diperbarui_pada')  DateTime diperbaruiPada,  String? pembuatDisamarkan,  int jumlahDukungan,  bool didukungOlehSaya,  List<AspirationStatusHistoryEntry> riwayatStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Aspiration() when $default != null:
return $default(_that.id,_that.pembuatId,_that.judul,_that.isi,_that.status,_that.tanggapan,_that.dibuatPada,_that.diperbaruiPada,_that.pembuatDisamarkan,_that.jumlahDukungan,_that.didukungOlehSaya,_that.riwayatStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'pembuat_id')  String pembuatId,  String judul,  String isi,  AspirationStatus status,  String? tanggapan, @JsonKey(name: 'dibuat_pada')  DateTime dibuatPada, @JsonKey(name: 'diperbarui_pada')  DateTime diperbaruiPada,  String? pembuatDisamarkan,  int jumlahDukungan,  bool didukungOlehSaya,  List<AspirationStatusHistoryEntry> riwayatStatus)  $default,) {final _that = this;
switch (_that) {
case _Aspiration():
return $default(_that.id,_that.pembuatId,_that.judul,_that.isi,_that.status,_that.tanggapan,_that.dibuatPada,_that.diperbaruiPada,_that.pembuatDisamarkan,_that.jumlahDukungan,_that.didukungOlehSaya,_that.riwayatStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'pembuat_id')  String pembuatId,  String judul,  String isi,  AspirationStatus status,  String? tanggapan, @JsonKey(name: 'dibuat_pada')  DateTime dibuatPada, @JsonKey(name: 'diperbarui_pada')  DateTime diperbaruiPada,  String? pembuatDisamarkan,  int jumlahDukungan,  bool didukungOlehSaya,  List<AspirationStatusHistoryEntry> riwayatStatus)?  $default,) {final _that = this;
switch (_that) {
case _Aspiration() when $default != null:
return $default(_that.id,_that.pembuatId,_that.judul,_that.isi,_that.status,_that.tanggapan,_that.dibuatPada,_that.diperbaruiPada,_that.pembuatDisamarkan,_that.jumlahDukungan,_that.didukungOlehSaya,_that.riwayatStatus);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Aspiration implements Aspiration {
  const _Aspiration({required this.id, @JsonKey(name: 'pembuat_id') required this.pembuatId, required this.judul, required this.isi, this.status = AspirationStatus.ditinjau, this.tanggapan, @JsonKey(name: 'dibuat_pada') required this.dibuatPada, @JsonKey(name: 'diperbarui_pada') required this.diperbaruiPada, this.pembuatDisamarkan, this.jumlahDukungan = 0, this.didukungOlehSaya = false,  List<AspirationStatusHistoryEntry> riwayatStatus = const <AspirationStatusHistoryEntry>[]}): _riwayatStatus = riwayatStatus;
  factory _Aspiration.fromJson(Map<String, dynamic> json) => _$AspirationFromJson(json);

@override final  String id;
@override@JsonKey(name: 'pembuat_id') final  String pembuatId;
@override final  String judul;
@override final  String isi;
@override@JsonKey() final  AspirationStatus status;
@override final  String? tanggapan;
@override@JsonKey(name: 'dibuat_pada') final  DateTime dibuatPada;
@override@JsonKey(name: 'diperbarui_pada') final  DateTime diperbaruiPada;
@override final  String? pembuatDisamarkan;
@override@JsonKey() final  int jumlahDukungan;
@override@JsonKey() final  bool didukungOlehSaya;
 final  List<AspirationStatusHistoryEntry> _riwayatStatus;
@override@JsonKey() List<AspirationStatusHistoryEntry> get riwayatStatus {
  if (_riwayatStatus is EqualUnmodifiableListView) return _riwayatStatus;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_riwayatStatus);
}


/// Create a copy of Aspiration
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AspirationCopyWith<_Aspiration> get copyWith => __$AspirationCopyWithImpl<_Aspiration>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AspirationToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Aspiration&&(identical(other.id, id) || other.id == id)&&(identical(other.pembuatId, pembuatId) || other.pembuatId == pembuatId)&&(identical(other.judul, judul) || other.judul == judul)&&(identical(other.isi, isi) || other.isi == isi)&&(identical(other.status, status) || other.status == status)&&(identical(other.tanggapan, tanggapan) || other.tanggapan == tanggapan)&&(identical(other.dibuatPada, dibuatPada) || other.dibuatPada == dibuatPada)&&(identical(other.diperbaruiPada, diperbaruiPada) || other.diperbaruiPada == diperbaruiPada)&&(identical(other.pembuatDisamarkan, pembuatDisamarkan) || other.pembuatDisamarkan == pembuatDisamarkan)&&(identical(other.jumlahDukungan, jumlahDukungan) || other.jumlahDukungan == jumlahDukungan)&&(identical(other.didukungOlehSaya, didukungOlehSaya) || other.didukungOlehSaya == didukungOlehSaya)&&const DeepCollectionEquality().equals(other.riwayatStatus, _riwayatStatus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,pembuatId,judul,isi,status,tanggapan,dibuatPada,diperbaruiPada,pembuatDisamarkan,jumlahDukungan,didukungOlehSaya,const DeepCollectionEquality().hash(_riwayatStatus));
}

@override
String toString() {
    return 'Aspiration(id: $id, pembuatId: $pembuatId, judul: $judul, isi: $isi, status: $status, tanggapan: $tanggapan, dibuatPada: $dibuatPada, diperbaruiPada: $diperbaruiPada, pembuatDisamarkan: $pembuatDisamarkan, jumlahDukungan: $jumlahDukungan, didukungOlehSaya: $didukungOlehSaya, riwayatStatus: $riwayatStatus)';
}


}

/// @nodoc
abstract mixin class _$AspirationCopyWith<$Res> implements $AspirationCopyWith<$Res> {
  factory _$AspirationCopyWith(_Aspiration value, $Res Function(_Aspiration) _then) = __$AspirationCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'pembuat_id') String pembuatId, String judul, String isi, AspirationStatus status, String? tanggapan,@JsonKey(name: 'dibuat_pada') DateTime dibuatPada,@JsonKey(name: 'diperbarui_pada') DateTime diperbaruiPada, String? pembuatDisamarkan, int jumlahDukungan, bool didukungOlehSaya, List<AspirationStatusHistoryEntry> riwayatStatus
});




}
/// @nodoc
class __$AspirationCopyWithImpl<$Res>
    implements _$AspirationCopyWith<$Res> {
  __$AspirationCopyWithImpl(this._self, this._then);

  final _Aspiration _self;
  final $Res Function(_Aspiration) _then;

/// Create a copy of Aspiration
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? pembuatId = null,Object? judul = null,Object? isi = null,Object? status = null,Object? tanggapan = freezed,Object? dibuatPada = null,Object? diperbaruiPada = null,Object? pembuatDisamarkan = freezed,Object? jumlahDukungan = null,Object? didukungOlehSaya = null,Object? riwayatStatus = null,}) {
  return _then(_Aspiration(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,pembuatId: null == pembuatId ? _self.pembuatId : pembuatId // ignore: cast_nullable_to_non_nullable
as String,judul: null == judul ? _self.judul : judul // ignore: cast_nullable_to_non_nullable
as String,isi: null == isi ? _self.isi : isi // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AspirationStatus,tanggapan: freezed == tanggapan ? _self.tanggapan : tanggapan // ignore: cast_nullable_to_non_nullable
as String?,dibuatPada: null == dibuatPada ? _self.dibuatPada : dibuatPada // ignore: cast_nullable_to_non_nullable
as DateTime,diperbaruiPada: null == diperbaruiPada ? _self.diperbaruiPada : diperbaruiPada // ignore: cast_nullable_to_non_nullable
as DateTime,pembuatDisamarkan: freezed == pembuatDisamarkan ? _self.pembuatDisamarkan : pembuatDisamarkan // ignore: cast_nullable_to_non_nullable
as String?,jumlahDukungan: null == jumlahDukungan ? _self.jumlahDukungan : jumlahDukungan // ignore: cast_nullable_to_non_nullable
as int,didukungOlehSaya: null == didukungOlehSaya ? _self.didukungOlehSaya : didukungOlehSaya // ignore: cast_nullable_to_non_nullable
as bool,riwayatStatus: null == riwayatStatus ? _self._riwayatStatus : riwayatStatus // ignore: cast_nullable_to_non_nullable
as List<AspirationStatusHistoryEntry>,
  ));
}


}

// dart format on
