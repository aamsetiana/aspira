// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'report_photo.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ReportPhoto {

 String get id;@JsonKey(name: 'report_id') String get reportId;@JsonKey(name: 'jalur_file') String get jalurFile; PhotoKind get jenis; int get urutan;@JsonKey(name: 'dibuat_pada') DateTime get dibuatPada; String? get publicUrl;
/// Create a copy of ReportPhoto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReportPhotoCopyWith<ReportPhoto> get copyWith => _$ReportPhotoCopyWithImpl<ReportPhoto>(this as ReportPhoto, _$identity);

  /// Serializes this ReportPhoto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ReportPhoto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReportPhoto&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.reportId, _this.reportId) || other.reportId == _this.reportId)&&(identical(other.jalurFile, _this.jalurFile) || other.jalurFile == _this.jalurFile)&&(identical(other.jenis, _this.jenis) || other.jenis == _this.jenis)&&(identical(other.urutan, _this.urutan) || other.urutan == _this.urutan)&&(identical(other.dibuatPada, _this.dibuatPada) || other.dibuatPada == _this.dibuatPada)&&(identical(other.publicUrl, _this.publicUrl) || other.publicUrl == _this.publicUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ReportPhoto;
  return Object.hash(runtimeType,_this.id,_this.reportId,_this.jalurFile,_this.jenis,_this.urutan,_this.dibuatPada,_this.publicUrl);
}

@override
String toString() {
  final _this = this as ReportPhoto;
  return 'ReportPhoto(id: ${_this.id}, reportId: ${_this.reportId}, jalurFile: ${_this.jalurFile}, jenis: ${_this.jenis}, urutan: ${_this.urutan}, dibuatPada: ${_this.dibuatPada}, publicUrl: ${_this.publicUrl})';
}


}

/// @nodoc
abstract mixin class $ReportPhotoCopyWith<$Res>  {
  factory $ReportPhotoCopyWith(ReportPhoto value, $Res Function(ReportPhoto) _then) = _$ReportPhotoCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'report_id') String reportId,@JsonKey(name: 'jalur_file') String jalurFile, PhotoKind jenis, int urutan,@JsonKey(name: 'dibuat_pada') DateTime dibuatPada, String? publicUrl
});




}
/// @nodoc
class _$ReportPhotoCopyWithImpl<$Res>
    implements $ReportPhotoCopyWith<$Res> {
  _$ReportPhotoCopyWithImpl(this._self, this._then);

  final ReportPhoto _self;
  final $Res Function(ReportPhoto) _then;

/// Create a copy of ReportPhoto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? reportId = null,Object? jalurFile = null,Object? jenis = null,Object? urutan = null,Object? dibuatPada = null,Object? publicUrl = freezed,}) {
  return _then(ReportPhoto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,reportId: null == reportId ? _self.reportId : reportId // ignore: cast_nullable_to_non_nullable
as String,jalurFile: null == jalurFile ? _self.jalurFile : jalurFile // ignore: cast_nullable_to_non_nullable
as String,jenis: null == jenis ? _self.jenis : jenis // ignore: cast_nullable_to_non_nullable
as PhotoKind,urutan: null == urutan ? _self.urutan : urutan // ignore: cast_nullable_to_non_nullable
as int,dibuatPada: null == dibuatPada ? _self.dibuatPada : dibuatPada // ignore: cast_nullable_to_non_nullable
as DateTime,publicUrl: freezed == publicUrl ? _self.publicUrl : publicUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ReportPhoto].
extension ReportPhotoPatterns on ReportPhoto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReportPhoto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReportPhoto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReportPhoto value)  $default,){
final _that = this;
switch (_that) {
case _ReportPhoto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReportPhoto value)?  $default,){
final _that = this;
switch (_that) {
case _ReportPhoto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'report_id')  String reportId, @JsonKey(name: 'jalur_file')  String jalurFile,  PhotoKind jenis,  int urutan, @JsonKey(name: 'dibuat_pada')  DateTime dibuatPada,  String? publicUrl)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReportPhoto() when $default != null:
return $default(_that.id,_that.reportId,_that.jalurFile,_that.jenis,_that.urutan,_that.dibuatPada,_that.publicUrl);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'report_id')  String reportId, @JsonKey(name: 'jalur_file')  String jalurFile,  PhotoKind jenis,  int urutan, @JsonKey(name: 'dibuat_pada')  DateTime dibuatPada,  String? publicUrl)  $default,) {final _that = this;
switch (_that) {
case _ReportPhoto():
return $default(_that.id,_that.reportId,_that.jalurFile,_that.jenis,_that.urutan,_that.dibuatPada,_that.publicUrl);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'report_id')  String reportId, @JsonKey(name: 'jalur_file')  String jalurFile,  PhotoKind jenis,  int urutan, @JsonKey(name: 'dibuat_pada')  DateTime dibuatPada,  String? publicUrl)?  $default,) {final _that = this;
switch (_that) {
case _ReportPhoto() when $default != null:
return $default(_that.id,_that.reportId,_that.jalurFile,_that.jenis,_that.urutan,_that.dibuatPada,_that.publicUrl);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ReportPhoto implements ReportPhoto {
  const _ReportPhoto({required this.id, @JsonKey(name: 'report_id') required this.reportId, @JsonKey(name: 'jalur_file') required this.jalurFile, required this.jenis, this.urutan = 0, @JsonKey(name: 'dibuat_pada') required this.dibuatPada, this.publicUrl});
  factory _ReportPhoto.fromJson(Map<String, dynamic> json) => _$ReportPhotoFromJson(json);

@override final  String id;
@override@JsonKey(name: 'report_id') final  String reportId;
@override@JsonKey(name: 'jalur_file') final  String jalurFile;
@override final  PhotoKind jenis;
@override@JsonKey() final  int urutan;
@override@JsonKey(name: 'dibuat_pada') final  DateTime dibuatPada;
@override final  String? publicUrl;

/// Create a copy of ReportPhoto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReportPhotoCopyWith<_ReportPhoto> get copyWith => __$ReportPhotoCopyWithImpl<_ReportPhoto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ReportPhotoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReportPhoto&&(identical(other.id, id) || other.id == id)&&(identical(other.reportId, reportId) || other.reportId == reportId)&&(identical(other.jalurFile, jalurFile) || other.jalurFile == jalurFile)&&(identical(other.jenis, jenis) || other.jenis == jenis)&&(identical(other.urutan, urutan) || other.urutan == urutan)&&(identical(other.dibuatPada, dibuatPada) || other.dibuatPada == dibuatPada)&&(identical(other.publicUrl, publicUrl) || other.publicUrl == publicUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,reportId,jalurFile,jenis,urutan,dibuatPada,publicUrl);
}

@override
String toString() {
    return 'ReportPhoto(id: $id, reportId: $reportId, jalurFile: $jalurFile, jenis: $jenis, urutan: $urutan, dibuatPada: $dibuatPada, publicUrl: $publicUrl)';
}


}

/// @nodoc
abstract mixin class _$ReportPhotoCopyWith<$Res> implements $ReportPhotoCopyWith<$Res> {
  factory _$ReportPhotoCopyWith(_ReportPhoto value, $Res Function(_ReportPhoto) _then) = __$ReportPhotoCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'report_id') String reportId,@JsonKey(name: 'jalur_file') String jalurFile, PhotoKind jenis, int urutan,@JsonKey(name: 'dibuat_pada') DateTime dibuatPada, String? publicUrl
});




}
/// @nodoc
class __$ReportPhotoCopyWithImpl<$Res>
    implements _$ReportPhotoCopyWith<$Res> {
  __$ReportPhotoCopyWithImpl(this._self, this._then);

  final _ReportPhoto _self;
  final $Res Function(_ReportPhoto) _then;

/// Create a copy of ReportPhoto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? reportId = null,Object? jalurFile = null,Object? jenis = null,Object? urutan = null,Object? dibuatPada = null,Object? publicUrl = freezed,}) {
  return _then(_ReportPhoto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,reportId: null == reportId ? _self.reportId : reportId // ignore: cast_nullable_to_non_nullable
as String,jalurFile: null == jalurFile ? _self.jalurFile : jalurFile // ignore: cast_nullable_to_non_nullable
as String,jenis: null == jenis ? _self.jenis : jenis // ignore: cast_nullable_to_non_nullable
as PhotoKind,urutan: null == urutan ? _self.urutan : urutan // ignore: cast_nullable_to_non_nullable
as int,dibuatPada: null == dibuatPada ? _self.dibuatPada : dibuatPada // ignore: cast_nullable_to_non_nullable
as DateTime,publicUrl: freezed == publicUrl ? _self.publicUrl : publicUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
