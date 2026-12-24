// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'report.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Report {

 String get id;@JsonKey(name: 'pelapor_id') String get pelaporId; ReportCategory get kategori; String get deskripsi; double get latitude; double get longitude; String? get alamat; ReportStatus get status;@JsonKey(name: 'dibuat_pada') DateTime get dibuatPada;@JsonKey(name: 'diperbarui_pada') DateTime get diperbaruiPada; String? get kode; String? get pelaporDisamarkan; int get jumlahDukungan; bool get didukungOlehSaya; List<ReportPhoto> get fotos; List<StatusHistoryEntry> get riwayatStatus;
/// Create a copy of Report
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReportCopyWith<Report> get copyWith => _$ReportCopyWithImpl<Report>(this as Report, _$identity);

  /// Serializes this Report to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Report;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Report&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.pelaporId, _this.pelaporId) || other.pelaporId == _this.pelaporId)&&(identical(other.kategori, _this.kategori) || other.kategori == _this.kategori)&&(identical(other.deskripsi, _this.deskripsi) || other.deskripsi == _this.deskripsi)&&(identical(other.latitude, _this.latitude) || other.latitude == _this.latitude)&&(identical(other.longitude, _this.longitude) || other.longitude == _this.longitude)&&(identical(other.alamat, _this.alamat) || other.alamat == _this.alamat)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.dibuatPada, _this.dibuatPada) || other.dibuatPada == _this.dibuatPada)&&(identical(other.diperbaruiPada, _this.diperbaruiPada) || other.diperbaruiPada == _this.diperbaruiPada)&&(identical(other.kode, _this.kode) || other.kode == _this.kode)&&(identical(other.pelaporDisamarkan, _this.pelaporDisamarkan) || other.pelaporDisamarkan == _this.pelaporDisamarkan)&&(identical(other.jumlahDukungan, _this.jumlahDukungan) || other.jumlahDukungan == _this.jumlahDukungan)&&(identical(other.didukungOlehSaya, _this.didukungOlehSaya) || other.didukungOlehSaya == _this.didukungOlehSaya)&&const DeepCollectionEquality().equals(other.fotos, _this.fotos)&&const DeepCollectionEquality().equals(other.riwayatStatus, _this.riwayatStatus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Report;
  return Object.hash(runtimeType,_this.id,_this.pelaporId,_this.kategori,_this.deskripsi,_this.latitude,_this.longitude,_this.alamat,_this.status,_this.dibuatPada,_this.diperbaruiPada,_this.kode,_this.pelaporDisamarkan,_this.jumlahDukungan,_this.didukungOlehSaya,const DeepCollectionEquality().hash(_this.fotos),const DeepCollectionEquality().hash(_this.riwayatStatus));
}

@override
String toString() {
  final _this = this as Report;
  return 'Report(id: ${_this.id}, pelaporId: ${_this.pelaporId}, kategori: ${_this.kategori}, deskripsi: ${_this.deskripsi}, latitude: ${_this.latitude}, longitude: ${_this.longitude}, alamat: ${_this.alamat}, status: ${_this.status}, dibuatPada: ${_this.dibuatPada}, diperbaruiPada: ${_this.diperbaruiPada}, kode: ${_this.kode}, pelaporDisamarkan: ${_this.pelaporDisamarkan}, jumlahDukungan: ${_this.jumlahDukungan}, didukungOlehSaya: ${_this.didukungOlehSaya}, fotos: ${_this.fotos}, riwayatStatus: ${_this.riwayatStatus})';
}


}

/// @nodoc
abstract mixin class $ReportCopyWith<$Res>  {
  factory $ReportCopyWith(Report value, $Res Function(Report) _then) = _$ReportCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'pelapor_id') String pelaporId, ReportCategory kategori, String deskripsi, double latitude, double longitude, String? alamat, ReportStatus status,@JsonKey(name: 'dibuat_pada') DateTime dibuatPada,@JsonKey(name: 'diperbarui_pada') DateTime diperbaruiPada, String? kode, String? pelaporDisamarkan, int jumlahDukungan, bool didukungOlehSaya, List<ReportPhoto> fotos, List<StatusHistoryEntry> riwayatStatus
});




}
/// @nodoc
class _$ReportCopyWithImpl<$Res>
    implements $ReportCopyWith<$Res> {
  _$ReportCopyWithImpl(this._self, this._then);

  final Report _self;
  final $Res Function(Report) _then;

/// Create a copy of Report
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? pelaporId = null,Object? kategori = null,Object? deskripsi = null,Object? latitude = null,Object? longitude = null,Object? alamat = freezed,Object? status = null,Object? dibuatPada = null,Object? diperbaruiPada = null,Object? kode = freezed,Object? pelaporDisamarkan = freezed,Object? jumlahDukungan = null,Object? didukungOlehSaya = null,Object? fotos = null,Object? riwayatStatus = null,}) {
  return _then(Report(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,pelaporId: null == pelaporId ? _self.pelaporId : pelaporId // ignore: cast_nullable_to_non_nullable
as String,kategori: null == kategori ? _self.kategori : kategori // ignore: cast_nullable_to_non_nullable
as ReportCategory,deskripsi: null == deskripsi ? _self.deskripsi : deskripsi // ignore: cast_nullable_to_non_nullable
as String,latitude: null == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double,longitude: null == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double,alamat: freezed == alamat ? _self.alamat : alamat // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ReportStatus,dibuatPada: null == dibuatPada ? _self.dibuatPada : dibuatPada // ignore: cast_nullable_to_non_nullable
as DateTime,diperbaruiPada: null == diperbaruiPada ? _self.diperbaruiPada : diperbaruiPada // ignore: cast_nullable_to_non_nullable
as DateTime,kode: freezed == kode ? _self.kode : kode // ignore: cast_nullable_to_non_nullable
as String?,pelaporDisamarkan: freezed == pelaporDisamarkan ? _self.pelaporDisamarkan : pelaporDisamarkan // ignore: cast_nullable_to_non_nullable
as String?,jumlahDukungan: null == jumlahDukungan ? _self.jumlahDukungan : jumlahDukungan // ignore: cast_nullable_to_non_nullable
as int,didukungOlehSaya: null == didukungOlehSaya ? _self.didukungOlehSaya : didukungOlehSaya // ignore: cast_nullable_to_non_nullable
as bool,fotos: null == fotos ? _self.fotos : fotos // ignore: cast_nullable_to_non_nullable
as List<ReportPhoto>,riwayatStatus: null == riwayatStatus ? _self.riwayatStatus : riwayatStatus // ignore: cast_nullable_to_non_nullable
as List<StatusHistoryEntry>,
  ));
}

}


/// Adds pattern-matching-related methods to [Report].
extension ReportPatterns on Report {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Report value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Report() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Report value)  $default,){
final _that = this;
switch (_that) {
case _Report():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Report value)?  $default,){
final _that = this;
switch (_that) {
case _Report() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'pelapor_id')  String pelaporId,  ReportCategory kategori,  String deskripsi,  double latitude,  double longitude,  String? alamat,  ReportStatus status, @JsonKey(name: 'dibuat_pada')  DateTime dibuatPada, @JsonKey(name: 'diperbarui_pada')  DateTime diperbaruiPada,  String? kode,  String? pelaporDisamarkan,  int jumlahDukungan,  bool didukungOlehSaya,  List<ReportPhoto> fotos,  List<StatusHistoryEntry> riwayatStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Report() when $default != null:
return $default(_that.id,_that.pelaporId,_that.kategori,_that.deskripsi,_that.latitude,_that.longitude,_that.alamat,_that.status,_that.dibuatPada,_that.diperbaruiPada,_that.kode,_that.pelaporDisamarkan,_that.jumlahDukungan,_that.didukungOlehSaya,_that.fotos,_that.riwayatStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'pelapor_id')  String pelaporId,  ReportCategory kategori,  String deskripsi,  double latitude,  double longitude,  String? alamat,  ReportStatus status, @JsonKey(name: 'dibuat_pada')  DateTime dibuatPada, @JsonKey(name: 'diperbarui_pada')  DateTime diperbaruiPada,  String? kode,  String? pelaporDisamarkan,  int jumlahDukungan,  bool didukungOlehSaya,  List<ReportPhoto> fotos,  List<StatusHistoryEntry> riwayatStatus)  $default,) {final _that = this;
switch (_that) {
case _Report():
return $default(_that.id,_that.pelaporId,_that.kategori,_that.deskripsi,_that.latitude,_that.longitude,_that.alamat,_that.status,_that.dibuatPada,_that.diperbaruiPada,_that.kode,_that.pelaporDisamarkan,_that.jumlahDukungan,_that.didukungOlehSaya,_that.fotos,_that.riwayatStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'pelapor_id')  String pelaporId,  ReportCategory kategori,  String deskripsi,  double latitude,  double longitude,  String? alamat,  ReportStatus status, @JsonKey(name: 'dibuat_pada')  DateTime dibuatPada, @JsonKey(name: 'diperbarui_pada')  DateTime diperbaruiPada,  String? kode,  String? pelaporDisamarkan,  int jumlahDukungan,  bool didukungOlehSaya,  List<ReportPhoto> fotos,  List<StatusHistoryEntry> riwayatStatus)?  $default,) {final _that = this;
switch (_that) {
case _Report() when $default != null:
return $default(_that.id,_that.pelaporId,_that.kategori,_that.deskripsi,_that.latitude,_that.longitude,_that.alamat,_that.status,_that.dibuatPada,_that.diperbaruiPada,_that.kode,_that.pelaporDisamarkan,_that.jumlahDukungan,_that.didukungOlehSaya,_that.fotos,_that.riwayatStatus);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Report implements Report {
  const _Report({required this.id, @JsonKey(name: 'pelapor_id') required this.pelaporId, required this.kategori, required this.deskripsi, required this.latitude, required this.longitude, this.alamat, this.status = ReportStatus.menunggu, @JsonKey(name: 'dibuat_pada') required this.dibuatPada, @JsonKey(name: 'diperbarui_pada') required this.diperbaruiPada, this.kode, this.pelaporDisamarkan, this.jumlahDukungan = 0, this.didukungOlehSaya = false,  List<ReportPhoto> fotos = const <ReportPhoto>[],  List<StatusHistoryEntry> riwayatStatus = const <StatusHistoryEntry>[]}): _fotos = fotos,_riwayatStatus = riwayatStatus;
  factory _Report.fromJson(Map<String, dynamic> json) => _$ReportFromJson(json);

@override final  String id;
@override@JsonKey(name: 'pelapor_id') final  String pelaporId;
@override final  ReportCategory kategori;
@override final  String deskripsi;
@override final  double latitude;
@override final  double longitude;
@override final  String? alamat;
@override@JsonKey() final  ReportStatus status;
@override@JsonKey(name: 'dibuat_pada') final  DateTime dibuatPada;
@override@JsonKey(name: 'diperbarui_pada') final  DateTime diperbaruiPada;
@override final  String? kode;
@override final  String? pelaporDisamarkan;
@override@JsonKey() final  int jumlahDukungan;
@override@JsonKey() final  bool didukungOlehSaya;
 final  List<ReportPhoto> _fotos;
@override@JsonKey() List<ReportPhoto> get fotos {
  if (_fotos is EqualUnmodifiableListView) return _fotos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_fotos);
}

 final  List<StatusHistoryEntry> _riwayatStatus;
@override@JsonKey() List<StatusHistoryEntry> get riwayatStatus {
  if (_riwayatStatus is EqualUnmodifiableListView) return _riwayatStatus;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_riwayatStatus);
}


/// Create a copy of Report
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReportCopyWith<_Report> get copyWith => __$ReportCopyWithImpl<_Report>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ReportToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Report&&(identical(other.id, id) || other.id == id)&&(identical(other.pelaporId, pelaporId) || other.pelaporId == pelaporId)&&(identical(other.kategori, kategori) || other.kategori == kategori)&&(identical(other.deskripsi, deskripsi) || other.deskripsi == deskripsi)&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude)&&(identical(other.alamat, alamat) || other.alamat == alamat)&&(identical(other.status, status) || other.status == status)&&(identical(other.dibuatPada, dibuatPada) || other.dibuatPada == dibuatPada)&&(identical(other.diperbaruiPada, diperbaruiPada) || other.diperbaruiPada == diperbaruiPada)&&(identical(other.kode, kode) || other.kode == kode)&&(identical(other.pelaporDisamarkan, pelaporDisamarkan) || other.pelaporDisamarkan == pelaporDisamarkan)&&(identical(other.jumlahDukungan, jumlahDukungan) || other.jumlahDukungan == jumlahDukungan)&&(identical(other.didukungOlehSaya, didukungOlehSaya) || other.didukungOlehSaya == didukungOlehSaya)&&const DeepCollectionEquality().equals(other.fotos, _fotos)&&const DeepCollectionEquality().equals(other.riwayatStatus, _riwayatStatus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,pelaporId,kategori,deskripsi,latitude,longitude,alamat,status,dibuatPada,diperbaruiPada,kode,pelaporDisamarkan,jumlahDukungan,didukungOlehSaya,const DeepCollectionEquality().hash(_fotos),const DeepCollectionEquality().hash(_riwayatStatus));
}

@override
String toString() {
    return 'Report(id: $id, pelaporId: $pelaporId, kategori: $kategori, deskripsi: $deskripsi, latitude: $latitude, longitude: $longitude, alamat: $alamat, status: $status, dibuatPada: $dibuatPada, diperbaruiPada: $diperbaruiPada, kode: $kode, pelaporDisamarkan: $pelaporDisamarkan, jumlahDukungan: $jumlahDukungan, didukungOlehSaya: $didukungOlehSaya, fotos: $fotos, riwayatStatus: $riwayatStatus)';
}


}

/// @nodoc
abstract mixin class _$ReportCopyWith<$Res> implements $ReportCopyWith<$Res> {
  factory _$ReportCopyWith(_Report value, $Res Function(_Report) _then) = __$ReportCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'pelapor_id') String pelaporId, ReportCategory kategori, String deskripsi, double latitude, double longitude, String? alamat, ReportStatus status,@JsonKey(name: 'dibuat_pada') DateTime dibuatPada,@JsonKey(name: 'diperbarui_pada') DateTime diperbaruiPada, String? kode, String? pelaporDisamarkan, int jumlahDukungan, bool didukungOlehSaya, List<ReportPhoto> fotos, List<StatusHistoryEntry> riwayatStatus
});




}
/// @nodoc
class __$ReportCopyWithImpl<$Res>
    implements _$ReportCopyWith<$Res> {
  __$ReportCopyWithImpl(this._self, this._then);

  final _Report _self;
  final $Res Function(_Report) _then;

/// Create a copy of Report
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? pelaporId = null,Object? kategori = null,Object? deskripsi = null,Object? latitude = null,Object? longitude = null,Object? alamat = freezed,Object? status = null,Object? dibuatPada = null,Object? diperbaruiPada = null,Object? kode = freezed,Object? pelaporDisamarkan = freezed,Object? jumlahDukungan = null,Object? didukungOlehSaya = null,Object? fotos = null,Object? riwayatStatus = null,}) {
  return _then(_Report(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,pelaporId: null == pelaporId ? _self.pelaporId : pelaporId // ignore: cast_nullable_to_non_nullable
as String,kategori: null == kategori ? _self.kategori : kategori // ignore: cast_nullable_to_non_nullable
as ReportCategory,deskripsi: null == deskripsi ? _self.deskripsi : deskripsi // ignore: cast_nullable_to_non_nullable
as String,latitude: null == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double,longitude: null == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double,alamat: freezed == alamat ? _self.alamat : alamat // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ReportStatus,dibuatPada: null == dibuatPada ? _self.dibuatPada : dibuatPada // ignore: cast_nullable_to_non_nullable
as DateTime,diperbaruiPada: null == diperbaruiPada ? _self.diperbaruiPada : diperbaruiPada // ignore: cast_nullable_to_non_nullable
as DateTime,kode: freezed == kode ? _self.kode : kode // ignore: cast_nullable_to_non_nullable
as String?,pelaporDisamarkan: freezed == pelaporDisamarkan ? _self.pelaporDisamarkan : pelaporDisamarkan // ignore: cast_nullable_to_non_nullable
as String?,jumlahDukungan: null == jumlahDukungan ? _self.jumlahDukungan : jumlahDukungan // ignore: cast_nullable_to_non_nullable
as int,didukungOlehSaya: null == didukungOlehSaya ? _self.didukungOlehSaya : didukungOlehSaya // ignore: cast_nullable_to_non_nullable
as bool,fotos: null == fotos ? _self._fotos : fotos // ignore: cast_nullable_to_non_nullable
as List<ReportPhoto>,riwayatStatus: null == riwayatStatus ? _self._riwayatStatus : riwayatStatus // ignore: cast_nullable_to_non_nullable
as List<StatusHistoryEntry>,
  ));
}


}


/// @nodoc
mixin _$NearbyReport {

 String get id; ReportCategory get kategori; String get deskripsi; ReportStatus get status; double get latitude; double get longitude;@JsonKey(name: 'jarak_m') double get jarakM;@JsonKey(name: 'jumlah_dukungan') int get jumlahDukungan;
/// Create a copy of NearbyReport
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NearbyReportCopyWith<NearbyReport> get copyWith => _$NearbyReportCopyWithImpl<NearbyReport>(this as NearbyReport, _$identity);

  /// Serializes this NearbyReport to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as NearbyReport;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NearbyReport&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.kategori, _this.kategori) || other.kategori == _this.kategori)&&(identical(other.deskripsi, _this.deskripsi) || other.deskripsi == _this.deskripsi)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.latitude, _this.latitude) || other.latitude == _this.latitude)&&(identical(other.longitude, _this.longitude) || other.longitude == _this.longitude)&&(identical(other.jarakM, _this.jarakM) || other.jarakM == _this.jarakM)&&(identical(other.jumlahDukungan, _this.jumlahDukungan) || other.jumlahDukungan == _this.jumlahDukungan));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as NearbyReport;
  return Object.hash(runtimeType,_this.id,_this.kategori,_this.deskripsi,_this.status,_this.latitude,_this.longitude,_this.jarakM,_this.jumlahDukungan);
}

@override
String toString() {
  final _this = this as NearbyReport;
  return 'NearbyReport(id: ${_this.id}, kategori: ${_this.kategori}, deskripsi: ${_this.deskripsi}, status: ${_this.status}, latitude: ${_this.latitude}, longitude: ${_this.longitude}, jarakM: ${_this.jarakM}, jumlahDukungan: ${_this.jumlahDukungan})';
}


}

/// @nodoc
abstract mixin class $NearbyReportCopyWith<$Res>  {
  factory $NearbyReportCopyWith(NearbyReport value, $Res Function(NearbyReport) _then) = _$NearbyReportCopyWithImpl;
@useResult
$Res call({
 String id, ReportCategory kategori, String deskripsi, ReportStatus status, double latitude, double longitude,@JsonKey(name: 'jarak_m') double jarakM,@JsonKey(name: 'jumlah_dukungan') int jumlahDukungan
});




}
/// @nodoc
class _$NearbyReportCopyWithImpl<$Res>
    implements $NearbyReportCopyWith<$Res> {
  _$NearbyReportCopyWithImpl(this._self, this._then);

  final NearbyReport _self;
  final $Res Function(NearbyReport) _then;

/// Create a copy of NearbyReport
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? kategori = null,Object? deskripsi = null,Object? status = null,Object? latitude = null,Object? longitude = null,Object? jarakM = null,Object? jumlahDukungan = null,}) {
  return _then(NearbyReport(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,kategori: null == kategori ? _self.kategori : kategori // ignore: cast_nullable_to_non_nullable
as ReportCategory,deskripsi: null == deskripsi ? _self.deskripsi : deskripsi // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ReportStatus,latitude: null == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double,longitude: null == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double,jarakM: null == jarakM ? _self.jarakM : jarakM // ignore: cast_nullable_to_non_nullable
as double,jumlahDukungan: null == jumlahDukungan ? _self.jumlahDukungan : jumlahDukungan // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [NearbyReport].
extension NearbyReportPatterns on NearbyReport {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NearbyReport value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NearbyReport() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NearbyReport value)  $default,){
final _that = this;
switch (_that) {
case _NearbyReport():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NearbyReport value)?  $default,){
final _that = this;
switch (_that) {
case _NearbyReport() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  ReportCategory kategori,  String deskripsi,  ReportStatus status,  double latitude,  double longitude, @JsonKey(name: 'jarak_m')  double jarakM, @JsonKey(name: 'jumlah_dukungan')  int jumlahDukungan)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NearbyReport() when $default != null:
return $default(_that.id,_that.kategori,_that.deskripsi,_that.status,_that.latitude,_that.longitude,_that.jarakM,_that.jumlahDukungan);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  ReportCategory kategori,  String deskripsi,  ReportStatus status,  double latitude,  double longitude, @JsonKey(name: 'jarak_m')  double jarakM, @JsonKey(name: 'jumlah_dukungan')  int jumlahDukungan)  $default,) {final _that = this;
switch (_that) {
case _NearbyReport():
return $default(_that.id,_that.kategori,_that.deskripsi,_that.status,_that.latitude,_that.longitude,_that.jarakM,_that.jumlahDukungan);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  ReportCategory kategori,  String deskripsi,  ReportStatus status,  double latitude,  double longitude, @JsonKey(name: 'jarak_m')  double jarakM, @JsonKey(name: 'jumlah_dukungan')  int jumlahDukungan)?  $default,) {final _that = this;
switch (_that) {
case _NearbyReport() when $default != null:
return $default(_that.id,_that.kategori,_that.deskripsi,_that.status,_that.latitude,_that.longitude,_that.jarakM,_that.jumlahDukungan);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _NearbyReport implements NearbyReport {
  const _NearbyReport({required this.id, required this.kategori, required this.deskripsi, required this.status, required this.latitude, required this.longitude, @JsonKey(name: 'jarak_m') required this.jarakM, @JsonKey(name: 'jumlah_dukungan') this.jumlahDukungan = 0});
  factory _NearbyReport.fromJson(Map<String, dynamic> json) => _$NearbyReportFromJson(json);

@override final  String id;
@override final  ReportCategory kategori;
@override final  String deskripsi;
@override final  ReportStatus status;
@override final  double latitude;
@override final  double longitude;
@override@JsonKey(name: 'jarak_m') final  double jarakM;
@override@JsonKey(name: 'jumlah_dukungan') final  int jumlahDukungan;

/// Create a copy of NearbyReport
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NearbyReportCopyWith<_NearbyReport> get copyWith => __$NearbyReportCopyWithImpl<_NearbyReport>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$NearbyReportToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NearbyReport&&(identical(other.id, id) || other.id == id)&&(identical(other.kategori, kategori) || other.kategori == kategori)&&(identical(other.deskripsi, deskripsi) || other.deskripsi == deskripsi)&&(identical(other.status, status) || other.status == status)&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude)&&(identical(other.jarakM, jarakM) || other.jarakM == jarakM)&&(identical(other.jumlahDukungan, jumlahDukungan) || other.jumlahDukungan == jumlahDukungan));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,kategori,deskripsi,status,latitude,longitude,jarakM,jumlahDukungan);
}

@override
String toString() {
    return 'NearbyReport(id: $id, kategori: $kategori, deskripsi: $deskripsi, status: $status, latitude: $latitude, longitude: $longitude, jarakM: $jarakM, jumlahDukungan: $jumlahDukungan)';
}


}

/// @nodoc
abstract mixin class _$NearbyReportCopyWith<$Res> implements $NearbyReportCopyWith<$Res> {
  factory _$NearbyReportCopyWith(_NearbyReport value, $Res Function(_NearbyReport) _then) = __$NearbyReportCopyWithImpl;
@override @useResult
$Res call({
 String id, ReportCategory kategori, String deskripsi, ReportStatus status, double latitude, double longitude,@JsonKey(name: 'jarak_m') double jarakM,@JsonKey(name: 'jumlah_dukungan') int jumlahDukungan
});




}
/// @nodoc
class __$NearbyReportCopyWithImpl<$Res>
    implements _$NearbyReportCopyWith<$Res> {
  __$NearbyReportCopyWithImpl(this._self, this._then);

  final _NearbyReport _self;
  final $Res Function(_NearbyReport) _then;

/// Create a copy of NearbyReport
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? kategori = null,Object? deskripsi = null,Object? status = null,Object? latitude = null,Object? longitude = null,Object? jarakM = null,Object? jumlahDukungan = null,}) {
  return _then(_NearbyReport(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,kategori: null == kategori ? _self.kategori : kategori // ignore: cast_nullable_to_non_nullable
as ReportCategory,deskripsi: null == deskripsi ? _self.deskripsi : deskripsi // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ReportStatus,latitude: null == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double,longitude: null == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double,jarakM: null == jarakM ? _self.jarakM : jarakM // ignore: cast_nullable_to_non_nullable
as double,jumlahDukungan: null == jumlahDukungan ? _self.jumlahDukungan : jumlahDukungan // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
