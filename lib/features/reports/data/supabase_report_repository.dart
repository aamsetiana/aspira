// ============================================================================
// ASPIRA — Implementasi ReportRepository berbasis Supabase
// ----------------------------------------------------------------------------
// Pemilik: @aamsetiana (Issue #3)
// Rujukan: RANCANGAN.md §6.1, §6.2, §9.3, §10.1, §10.2
//
// Menegakkan:
// - Berbasis Uint8List / XFile tanpa impor I/O native (aman di Web & desktop).
// - Penghapusan EXIF JPEG sebelum unggah ke bucket `report-photos`.
// - Kegagalan unggah foto tidak menggandakan atau menghapus laporan.
// - Pemeriksaan jumlah baris terpengaruh pada UPDATE/DELETE (blokir senyap RLS).
// - Transisi status lewat RPC atomik `aspira_change_report_status` dengan foto
//   `hasil` diunggah lebih dulu.
// ============================================================================

import 'dart:async';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart' show XFile;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/area_bounds.dart';
import '../../../core/errors.dart';
import '../../../core/result.dart';
import '../../../services/camera_service.dart' show PickedPhoto;
import '../../../services/jpeg_exif_stripper.dart';
import '../../../shared/models/models.dart';
import 'report_repository.dart';

typedef ReadFileBytesFn = Future<Uint8List> Function(String path);

/// Menurunkan kode tampilan singkat `#A-XXXX` dari ID laporan.
String deriveReportCode(String id) {
  final cleaned = id.replaceAll('-', '').toUpperCase();
  if (cleaned.length <= 4) return '#A-$cleaned';
  return '#A-${cleaned.substring(cleaned.length - 4)}';
}

/// Menyamarkan nama pelapor untuk tampilan publik (RANCANGAN.md §10.2).
String maskDisplayName(String? rawName) {
  final trimmed = rawName?.trim() ?? '';
  if (trimmed.isEmpty) return 'Warga';
  final parts = trimmed.split(RegExp(r'\s+'));
  if (parts.length == 1) return parts.first;
  return '${parts.first} ${parts[1][0].toUpperCase()}.';
}

abstract interface class ReportRemoteDataSource {
  String? get currentUserId;

  Future<List<Map<String, Object?>>> fetchReports({
    ReportCategory? category,
    ReportStatus? status,
    String? pelaporId,
  });

  Future<Map<String, Object?>?> fetchReportById(String reportId);

  Future<List<Map<String, Object?>>> callNearbyReports({
    required double latitude,
    required double longitude,
    required int radiusMeters,
    ReportCategory? category,
  });

  Future<Map<String, Object?>> insertReportRow(Map<String, Object?> values);

  /// Wajib mengembalikan baris terpilih (`.select('id')`) untuk mendeteksi
  /// blokir senyap RLS (0 baris terpengaruh).
  Future<List<Map<String, Object?>>> updateReportRow(
    String reportId,
    Map<String, Object?> values,
  );

  /// Wajib mengembalikan baris terpilih (`.select('id')`) untuk mendeteksi
  /// blokir senyap RLS (0 baris terpengaruh).
  Future<List<Map<String, Object?>>> deleteReportRow(String reportId);

  Future<void> uploadPhotoBytes(String storagePath, Uint8List bytes);

  String getPublicPhotoUrl(String storagePath);

  Future<void> insertReportPhotoRow({
    required String reportId,
    required String jalurFile,
    required PhotoKind jenis,
    required int urutan,
  });

  /// Wajib mengembalikan baris terpilih (`.select('id, jalur_file')`) untuk
  /// mendeteksi blokir senyap RLS sekaligus membersihkan file di Storage.
  Future<List<Map<String, Object?>>> deleteReportPhotoRow(String photoId);

  Future<void> removeStorageObjects(List<String> paths);

  Future<bool> hasUserSupportedReport({
    required String reportId,
    required String wargaId,
  });

  Future<void> callSupportReportRpc(String reportId);

  /// Wajib mengembalikan baris terpilih (`.select('id')`) untuk mendeteksi
  /// blokir senyap RLS.
  Future<List<Map<String, Object?>>> deleteReportSupport({
    required String reportId,
    required String wargaId,
  });

  Future<void> callChangeStatusRpc({
    required String reportId,
    required ReportStatus nextStatus,
    String? catatan,
  });

  Stream<void> watchChanges();
}

class SupabaseReportRemoteDataSource implements ReportRemoteDataSource {
  SupabaseReportRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const String _reportSelect = '''
    id, pelapor_id, kategori, deskripsi, latitude, longitude, alamat, status, dibuat_pada, diperbarui_pada,
    pelapor:profiles!reports_pelapor_id_fkey(nama),
    report_photos(id, report_id, jalur_file, jenis, urutan, dibuat_pada),
    report_supports(warga_id),
    status_history(id, report_id, status, catatan, admin_id, dibuat_pada, admin:profiles!status_history_admin_id_fkey(nama))
  ''';

  @override
  String? get currentUserId => _client.auth.currentUser?.id;

  @override
  Future<List<Map<String, Object?>>> fetchReports({
    ReportCategory? category,
    ReportStatus? status,
    String? pelaporId,
  }) async {
    var query = _client.from('reports').select(_reportSelect);
    if (category != null) {
      query = query.eq('kategori', category.dbValue);
    }
    if (status != null) {
      query = query.eq('status', status.dbValue);
    }
    if (pelaporId != null) {
      query = query.eq('pelapor_id', pelaporId);
    }
    final rows = await query.order('dibuat_pada', ascending: false);
    return [for (final row in rows) Map<String, Object?>.from(row)];
  }

  @override
  Future<Map<String, Object?>?> fetchReportById(String reportId) async {
    final row = await _client
        .from('reports')
        .select(_reportSelect)
        .eq('id', reportId)
        .maybeSingle();
    if (row == null) return null;
    return Map<String, Object?>.from(row);
  }

  @override
  Future<List<Map<String, Object?>>> callNearbyReports({
    required double latitude,
    required double longitude,
    required int radiusMeters,
    ReportCategory? category,
  }) async {
    final params = <String, Object?>{
      'p_lat': latitude,
      'p_lng': longitude,
      'p_radius_m': radiusMeters,
      'p_kategori': category?.dbValue,
    };
    final result = await _client.rpc('aspira_reports_nearby', params: params);
    if (result is! List) return const [];
    return [
      for (final row in result)
        if (row is Map) Map<String, Object?>.from(row),
    ];
  }

  @override
  Future<Map<String, Object?>> insertReportRow(
    Map<String, Object?> values,
  ) async {
    final row = await _client
        .from('reports')
        .insert(values)
        .select('id')
        .single();
    return Map<String, Object?>.from(row);
  }

  @override
  Future<List<Map<String, Object?>>> updateReportRow(
    String reportId,
    Map<String, Object?> values,
  ) async {
    final rows = await _client
        .from('reports')
        .update(values)
        .eq('id', reportId)
        .select('id');
    return [for (final row in rows) Map<String, Object?>.from(row)];
  }

  @override
  Future<List<Map<String, Object?>>> deleteReportRow(String reportId) async {
    final rows = await _client
        .from('reports')
        .delete()
        .eq('id', reportId)
        .select('id');
    return [for (final row in rows) Map<String, Object?>.from(row)];
  }

  @override
  Future<void> uploadPhotoBytes(String storagePath, Uint8List bytes) async {
    await _client.storage
        .from(SupabaseReportRepository.photoBucket)
        .uploadBinary(
          storagePath,
          bytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: false,
          ),
        );
  }

  @override
  String getPublicPhotoUrl(String storagePath) {
    return _client.storage
        .from(SupabaseReportRepository.photoBucket)
        .getPublicUrl(storagePath);
  }

  @override
  Future<void> insertReportPhotoRow({
    required String reportId,
    required String jalurFile,
    required PhotoKind jenis,
    required int urutan,
  }) async {
    await _client.from('report_photos').insert({
      'report_id': reportId,
      'jalur_file': jalurFile,
      'jenis': jenis.dbValue,
      'urutan': urutan,
    });
  }

  @override
  Future<List<Map<String, Object?>>> deleteReportPhotoRow(
    String photoId,
  ) async {
    final rows = await _client
        .from('report_photos')
        .delete()
        .eq('id', photoId)
        .select('id, jalur_file');
    return [for (final row in rows) Map<String, Object?>.from(row)];
  }

  @override
  Future<void> removeStorageObjects(List<String> paths) async {
    if (paths.isEmpty) return;
    await _client.storage
        .from(SupabaseReportRepository.photoBucket)
        .remove(paths);
  }

  @override
  Future<bool> hasUserSupportedReport({
    required String reportId,
    required String wargaId,
  }) async {
    final row = await _client
        .from('report_supports')
        .select('id')
        .eq('report_id', reportId)
        .eq('warga_id', wargaId)
        .maybeSingle();
    return row != null;
  }

  @override
  Future<void> callSupportReportRpc(String reportId) async {
    await _client.rpc(
      'aspira_support_report',
      params: {'p_report_id': reportId},
    );
  }

  @override
  Future<List<Map<String, Object?>>> deleteReportSupport({
    required String reportId,
    required String wargaId,
  }) async {
    final rows = await _client
        .from('report_supports')
        .delete()
        .eq('report_id', reportId)
        .eq('warga_id', wargaId)
        .select('id');
    return [for (final row in rows) Map<String, Object?>.from(row)];
  }

  @override
  Future<void> callChangeStatusRpc({
    required String reportId,
    required ReportStatus nextStatus,
    String? catatan,
  }) async {
    await _client.rpc(
      'aspira_change_report_status',
      params: {
        'p_report_id': reportId,
        'p_status': nextStatus.dbValue,
        'p_catatan': catatan,
      },
    );
  }

  @override
  Stream<void> watchChanges() {
    late StreamController<void> controller;
    RealtimeChannel? channel;
    controller = StreamController<void>.broadcast(
      onListen: () {
        try {
          void notify(PostgresChangePayload _) {
            if (!controller.isClosed) controller.add(null);
          }

          channel = _client
              .channel('aspira-reports-${const Uuid().v4()}')
              .onPostgresChanges(
                event: PostgresChangeEvent.all,
                schema: 'public',
                table: 'reports',
                callback: notify,
              )
              .onPostgresChanges(
                event: PostgresChangeEvent.all,
                schema: 'public',
                table: 'report_photos',
                callback: notify,
              )
              .onPostgresChanges(
                event: PostgresChangeEvent.all,
                schema: 'public',
                table: 'report_supports',
                callback: notify,
              )
              .onPostgresChanges(
                event: PostgresChangeEvent.all,
                schema: 'public',
                table: 'status_history',
                callback: notify,
              )
              .subscribe();
        } catch (_) {
          // Realtime bersifat best-effort; refresh lokal tetap berjalan.
        }
      },
      onCancel: () {
        final active = channel;
        channel = null;
        if (active != null) {
          unawaited(_client.removeChannel(active));
        }
      },
    );
    return controller.stream;
  }
}

class SupabaseReportRepository implements ReportRepository {
  SupabaseReportRepository(
    this._remote, {
    ReadFileBytesFn? readFileBytes,
    Uuid? uuid,
  })  : _readFileBytes = readFileBytes ?? ((path) => XFile(path).readAsBytes()),
        _uuid = uuid ?? const Uuid() {
    _refreshController = StreamController<void>.broadcast();
    try {
      _remoteSub = _remote.watchChanges().listen(
        (_) {
          if (!_refreshController.isClosed) _refreshController.add(null);
        },
        onError: (_) {},
      );
    } catch (_) {
      _remoteSub = null;
    }
  }

  factory SupabaseReportRepository.fromClient(SupabaseClient client) {
    return SupabaseReportRepository(SupabaseReportRemoteDataSource(client));
  }

  static const String photoBucket = 'report-photos';

  final ReportRemoteDataSource _remote;
  final ReadFileBytesFn _readFileBytes;
  final Uuid _uuid;
  late final StreamController<void> _refreshController;
  StreamSubscription<void>? _remoteSub;

  void _notifyChanged() {
    if (!_refreshController.isClosed) _refreshController.add(null);
  }

  Report _mapReportRow(Map<String, Object?> row) {
    final id = row['id'] as String;
    final pelaporObj = row['pelapor'];
    final pelaporNama =
        pelaporObj is Map ? pelaporObj['nama'] as String? : null;

    final rawPhotos = row['report_photos'];
    final fotos = <ReportPhoto>[];
    if (rawPhotos is List) {
      for (final item in rawPhotos) {
        if (item is! Map) continue;
        final photoMap = Map<String, Object?>.from(item);
        final jalurFile = photoMap['jalur_file'] as String? ?? '';
        fotos.add(
          ReportPhoto.fromJson({
            ...photoMap,
            'publicUrl':
                jalurFile.isEmpty ? null : _remote.getPublicPhotoUrl(jalurFile),
          }),
        );
      }
      fotos.sort((a, b) {
        final byKind = a.jenis.index.compareTo(b.jenis.index);
        if (byKind != 0) return byKind;
        return a.urutan.compareTo(b.urutan);
      });
    }

    final currentUid = _remote.currentUserId;
    final rawSupports = row['report_supports'];
    var jumlahDukungan = 0;
    var didukungOlehSaya = false;
    if (rawSupports is List) {
      jumlahDukungan = rawSupports.length;
      if (currentUid != null) {
        didukungOlehSaya = rawSupports.any(
          (item) => item is Map && item['warga_id'] == currentUid,
        );
      }
    }

    final dibuatPada = DateTime.parse(row['dibuat_pada'] as String);
    final rawHistory = row['status_history'];
    final riwayat = <StatusHistoryEntry>[];
    if (rawHistory is List) {
      for (final item in rawHistory) {
        if (item is! Map) continue;
        final entryMap = Map<String, Object?>.from(item);
        final adminObj = entryMap['admin'];
        final adminNama = adminObj is Map ? adminObj['nama'] as String? : null;
        riwayat.add(
          StatusHistoryEntry.fromJson({
            ...entryMap,
            'adminNama': adminNama,
          }),
        );
      }
      riwayat.sort((a, b) => a.dibuatPada.compareTo(b.dibuatPada));
    }

    if (riwayat.isEmpty || riwayat.first.status != ReportStatus.menunggu) {
      riwayat.insert(
        0,
        StatusHistoryEntry(
          id: '$id-initial',
          reportId: id,
          status: ReportStatus.menunggu,
          catatan: 'Laporan diterima sistem.',
          dibuatPada: dibuatPada,
        ),
      );
    }

    return Report.fromJson({
      'id': id,
      'pelapor_id': row['pelapor_id'],
      'kategori': row['kategori'],
      'deskripsi': row['deskripsi'],
      'latitude': row['latitude'],
      'longitude': row['longitude'],
      'alamat': row['alamat'],
      'status': row['status'],
      'dibuat_pada': row['dibuat_pada'],
      'diperbarui_pada': row['diperbarui_pada'],
      'kode': deriveReportCode(id),
      'pelaporDisamarkan': maskDisplayName(pelaporNama),
      'jumlahDukungan': jumlahDukungan,
      'didukungOlehSaya': didukungOlehSaya,
      'fotos': [for (final f in fotos) f.toJson()],
      'riwayatStatus': [for (final h in riwayat) h.toJson()],
    });
  }

  Future<List<Report>> _fetchFiltered({
    ReportCategory? category,
    ReportStatus? status,
    String? pelaporId,
  }) async {
    final rows = await _remote.fetchReports(
      category: category,
      status: status,
      pelaporId: pelaporId,
    );
    return [for (final row in rows) _mapReportRow(row)];
  }

  Uint8List _preparePhotoBytes(PhotoUploadItem item) {
    if (item.bytes.isEmpty) {
      throw const AppError(
        kind: ErrorKind.validation,
        code: 'empty_photo',
        message: 'Berkas foto kosong atau tidak dapat dibaca.',
      );
    }
    if (!isJpegBytes(item.bytes)) {
      throw const AppError(
        kind: ErrorKind.validation,
        code: 'unsupported_image_format',
        message:
            'Format foto harus JPEG (.jpg/.jpeg) agar bebas metadata EXIF.',
      );
    }

    final Uint8List cleaned;
    try {
      cleaned = stripJpegExif(item.bytes);
    } on FormatException catch (error) {
      throw AppError(
        kind: ErrorKind.validation,
        code: 'invalid_jpeg',
        message: 'Berkas foto JPEG rusak atau tidak dapat diproses.',
        cause: error,
      );
    }

    if (hasExifOrMetadata(cleaned)) {
      throw const AppError(
        kind: ErrorKind.validation,
        code: 'exif_strip_failed',
        message: 'Metadata EXIF gagal dihapus dari foto. Pilih foto lain.',
      );
    }

    if (cleaned.length > PickedPhoto.hardMaxBytes) {
      throw const AppError(
        kind: ErrorKind.validation,
        code: 'photo_too_large',
        message:
            'Ukuran foto masih melebihi batas 500 KB setelah dikompresi. Pilih foto lain.',
      );
    }
    return cleaned;
  }

  List<int> _availableUrutanSlots({
    required List<ReportPhoto> existingOfKind,
    required int count,
  }) {
    final used = {for (final p in existingOfKind) p.urutan};
    final slots = <int>[];
    for (var slot = 0; slot <= 4 && slots.length < count; slot++) {
      if (!used.contains(slot)) slots.add(slot);
    }
    return slots;
  }

  Future<List<PhotoUploadItem>> _resolvePhotoItems(
    List<PhotoUploadItem> items,
    List<String> fallbackPaths,
  ) async {
    if (items.isNotEmpty) return items;
    final resolved = <PhotoUploadItem>[];
    for (final path in fallbackPaths) {
      final bytes = await _readFileBytes(path);
      resolved.add(PhotoUploadItem(bytes: bytes, localPath: path));
    }
    return resolved;
  }

  @override
  Stream<List<Report>> watchReports({
    ReportCategory? category,
    ReportStatus? status,
  }) async* {
    yield await _fetchFiltered(category: category, status: status);
    await for (final _ in _refreshController.stream) {
      try {
        yield await _fetchFiltered(category: category, status: status);
      } catch (_) {
        // Pertahankan stream tetap hidup saat kegagalan refresh sementara.
      }
    }
  }

  @override
  Stream<List<Report>> watchMyReports(String pelaporId) async* {
    yield await _fetchFiltered(pelaporId: pelaporId);
    await for (final _ in _refreshController.stream) {
      try {
        yield await _fetchFiltered(pelaporId: pelaporId);
      } catch (_) {
        // Pertahankan stream tetap hidup saat kegagalan refresh sementara.
      }
    }
  }

  @override
  Stream<Report> watchReportDetail(String reportId) async* {
    final initial = await getReportDetail(reportId);
    yield initial.when(
      success: (report) => report,
      failure: (error) => throw error,
    );
    await for (final _ in _refreshController.stream) {
      try {
        final next = await getReportDetail(reportId);
        final report = next.dataOrNull;
        if (report != null) yield report;
      } catch (_) {
        // Pertahankan stream tetap hidup saat kegagalan refresh sementara.
      }
    }
  }

  @override
  Future<Result<List<Report>>> getMyReports(String pelaporId) async {
    try {
      final reports = await _fetchFiltered(pelaporId: pelaporId);
      return Success(reports);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Future<Result<Report>> getReportDetail(String reportId) async {
    try {
      final row = await _remote.fetchReportById(reportId);
      if (row == null) {
        return const Failure(
          AppError(
            kind: ErrorKind.notFound,
            message: 'Laporan tidak ditemukan.',
            code: 'P0002',
          ),
        );
      }
      return Success(_mapReportRow(row));
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Future<Result<List<NearbyReport>>> findNearbyReports({
    required double latitude,
    required double longitude,
    int radiusMeters = 50,
    ReportCategory? category,
  }) async {
    try {
      final rows = await _remote.callNearbyReports(
        latitude: latitude,
        longitude: longitude,
        radiusMeters: radiusMeters,
        category: category,
      );
      final parsed = [for (final row in rows) NearbyReport.fromJson(row)];
      return Success(parsed);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Future<Result<Report>> createReport(
    CreateReportInput input, {
    required String pelaporId,
  }) async {
    final result = await createReportWithPhotos(input, pelaporId: pelaporId);
    return result.when(
      success: (created) => Success(created.report),
      failure: Failure.new,
    );
  }

  @override
  Future<Result<ReportCreationResult>> createReportWithPhotos(
    CreateReportInput input, {
    required String pelaporId,
    List<PhotoUploadItem> photos = const [],
  }) async {
    final cleanDesc = input.deskripsi.trim();
    final fullDesc = formatReportDescription(
      deskripsi: cleanDesc,
      kategoriLainnya: input.kategori == ReportCategory.lainnya
          ? input.kategoriLainnya
          : null,
      patokan: input.patokan,
    );

    if (cleanDesc.length < 10) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Deskripsi laporan minimal 10 karakter.',
          code: '23514',
        ),
      );
    }
    if (fullDesc.length > 1000) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Deskripsi laporan maksimal 1000 karakter.',
          code: '23514',
        ),
      );
    }
    if (!isInsideSimulationArea(input.latitude, input.longitude)) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Titik lokasi berada di luar batas wilayah layanan.',
          code: '23514',
        ),
      );
    }

    final totalPhotos =
        photos.isNotEmpty ? photos.length : input.fotoPaths.length;
    if (totalPhotos > PickedPhoto.maxPhotoCount) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Maksimal 3 foto bukti per laporan.',
          code: '23514',
        ),
      );
    }

    final String reportId;
    try {
      final cleanAlamat = input.alamat?.trim() ?? '';
      final inserted = await _remote.insertReportRow({
        'pelapor_id': pelaporId,
        'kategori': input.kategori.dbValue,
        'deskripsi': fullDesc,
        'latitude': input.latitude,
        'longitude': input.longitude,
        'alamat': cleanAlamat.isEmpty ? null : cleanAlamat,
      });
      reportId = inserted['id'] as String;
    } catch (error) {
      return Failure(mapError(error));
    }

    final failedIndices = <int>[];
    String? lastPhotoError;
    var uploadedCount = 0;

    for (var i = 0; i < totalPhotos; i++) {
      try {
        final item = photos.isNotEmpty
            ? photos[i]
            : PhotoUploadItem(
                bytes: await _readFileBytes(input.fotoPaths[i]),
                localPath: input.fotoPaths[i],
              );
        final cleaned = _preparePhotoBytes(item);
        final storagePath = '$reportId/${_uuid.v4()}.jpg';
        await _remote.uploadPhotoBytes(storagePath, cleaned);
        await _remote.insertReportPhotoRow(
          reportId: reportId,
          jalurFile: storagePath,
          jenis: PhotoKind.bukti,
          urutan: uploadedCount,
        );
        uploadedCount++;
      } catch (error) {
        failedIndices.add(i);
        lastPhotoError = mapError(error).message;
      }
    }

    _notifyChanged();
    final savedResult = await getReportDetail(reportId);
    return savedResult.when(
      success: (report) => Success(
        ReportCreationResult(
          report: report,
          failedPhotoIndices: failedIndices,
          photoErrorMessage: lastPhotoError,
        ),
      ),
      failure: Failure.new,
    );
  }

  @override
  Future<Result<Report>> uploadReportPhotos({
    required String reportId,
    required List<PhotoUploadItem> photos,
    PhotoKind kind = PhotoKind.bukti,
  }) async {
    if (photos.isEmpty) {
      return getReportDetail(reportId);
    }

    final detailResult = await getReportDetail(reportId);
    final current = detailResult.when(
      success: (report) => report,
      failure: (_) => null,
    );
    if (current == null) {
      return detailResult;
    }

    final existingOfKind =
        current.fotos.where((p) => p.jenis == kind).toList();
    final maxAllowed = kind == PhotoKind.bukti ? 3 : 2;
    if (existingOfKind.length + photos.length > maxAllowed) {
      return Failure(
        AppError(
          kind: ErrorKind.validation,
          message:
              'Maksimal $maxAllowed foto berjenis ${kind.dbValue} per laporan.',
          code: '23514',
        ),
      );
    }

    final slots = _availableUrutanSlots(
      existingOfKind: existingOfKind,
      count: photos.length,
    );
    if (slots.length < photos.length) {
      return Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Slot foto ${kind.dbValue} pada laporan ini sudah penuh.',
          code: '23514',
        ),
      );
    }

    try {
      final cleanedList = [for (final item in photos) _preparePhotoBytes(item)];
      for (var i = 0; i < cleanedList.length; i++) {
        final storagePath = '$reportId/${_uuid.v4()}.jpg';
        await _remote.uploadPhotoBytes(storagePath, cleanedList[i]);
        await _remote.insertReportPhotoRow(
          reportId: reportId,
          jalurFile: storagePath,
          jenis: kind,
          urutan: slots[i],
        );
      }
      _notifyChanged();
      return await getReportDetail(reportId);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Future<Result<Report>> updateMyReport({
    required String reportId,
    ReportCategory? kategori,
    required String deskripsi,
    String? alamat,
    double? latitude,
    double? longitude,
  }) async {
    final cleanDesc = deskripsi.trim();
    if (cleanDesc.length < 10) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Deskripsi laporan minimal 10 karakter.',
          code: '23514',
        ),
      );
    }
    if (cleanDesc.length > 1000) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Deskripsi laporan maksimal 1000 karakter.',
          code: '23514',
        ),
      );
    }
    if ((latitude != null || longitude != null) &&
        (latitude == null ||
            longitude == null ||
            !isInsideSimulationArea(latitude, longitude))) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Titik lokasi berada di luar batas wilayah layanan.',
          code: '23514',
        ),
      );
    }

    try {
      final values = <String, Object?>{
        if (kategori != null) 'kategori': kategori.dbValue,
        'deskripsi': cleanDesc,
        if (alamat != null) 'alamat': alamat.trim().isEmpty ? null : alamat.trim(),
        'latitude': ?latitude,
        'longitude': ?longitude,
      };
      final updatedRows = await _remote.updateReportRow(reportId, values);
      if (updatedRows.isEmpty) {
        return const Failure(
          AppError(
            kind: ErrorKind.forbidden,
            code: 'rls_blocked',
            message:
                'Laporan tidak dapat diubah karena bukan milik Anda atau statusnya sudah bukan Menunggu.',
          ),
        );
      }
      _notifyChanged();
      return await getReportDetail(reportId);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Future<Result<Report>> deleteReportPhoto({
    required String reportId,
    required String photoId,
  }) async {
    try {
      final deletedRows = await _remote.deleteReportPhotoRow(photoId);
      if (deletedRows.isEmpty) {
        return const Failure(
          AppError(
            kind: ErrorKind.forbidden,
            code: 'rls_blocked',
            message:
                'Foto tidak dapat dihapus karena bukan milik Anda atau laporan sudah diterima admin.',
          ),
        );
      }
      final jalurPaths = [
        for (final row in deletedRows)
          if (row['jalur_file'] is String &&
              (row['jalur_file'] as String).isNotEmpty)
            row['jalur_file'] as String,
      ];
      if (jalurPaths.isNotEmpty) {
        try {
          await _remote.removeStorageObjects(jalurPaths);
        } catch (_) {
          // Pembersihan objek Storage bersifat best-effort setelah baris DB terhapus.
        }
      }
      _notifyChanged();
      return await getReportDetail(reportId);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Future<Result<void>> deleteReport(String reportId) async {
    try {
      List<String> storagePaths = const [];
      try {
        final detail = await _remote.fetchReportById(reportId);
        final rawPhotos = detail?['report_photos'];
        if (rawPhotos is List) {
          storagePaths = [
            for (final item in rawPhotos)
              if (item is Map &&
                  item['jalur_file'] is String &&
                  (item['jalur_file'] as String).isNotEmpty)
                item['jalur_file'] as String,
          ];
        }
      } catch (_) {
        storagePaths = const [];
      }

      final deletedRows = await _remote.deleteReportRow(reportId);
      if (deletedRows.isEmpty) {
        return const Failure(
          AppError(
            kind: ErrorKind.forbidden,
            code: 'rls_blocked',
            message:
                'Laporan tidak dapat dihapus karena bukan milik Anda atau sudah diterima admin.',
          ),
        );
      }
      if (storagePaths.isNotEmpty) {
        try {
          await _remote.removeStorageObjects(storagePaths);
        } catch (_) {
          // Pembersihan file Storage bersifat best-effort.
        }
      }
      _notifyChanged();
      return const Success(null);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Future<Result<Report>> toggleSupport({
    required String reportId,
    required String wargaId,
  }) async {
    try {
      final alreadySupported = await _remote.hasUserSupportedReport(
        reportId: reportId,
        wargaId: wargaId,
      );
      if (alreadySupported) {
        final deleted = await _remote.deleteReportSupport(
          reportId: reportId,
          wargaId: wargaId,
        );
        if (deleted.isEmpty) {
          return const Failure(
            AppError(
              kind: ErrorKind.forbidden,
              code: 'rls_blocked',
              message: 'Gagal membatalkan dukungan karena izin tidak sesuai.',
            ),
          );
        }
      } else {
        await _remote.callSupportReportRpc(reportId);
      }
      _notifyChanged();
      return await getReportDetail(reportId);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Future<Result<Report>> changeStatus({
    required String reportId,
    required ReportStatus nextStatus,
    required String adminId,
    String? catatan,
    List<String> hasilFotoPaths = const [],
    List<PhotoUploadItem> hasilPhotos = const [],
  }) async {
    final detailResult = await getReportDetail(reportId);
    final current = detailResult.when(
      success: (report) => report,
      failure: (_) => null,
    );
    if (current == null) return detailResult;

    if (current.status.isFinal) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          code: '23514',
          message: 'Laporan yang sudah Selesai bersifat final dan tidak dapat diubah.',
        ),
      );
    }
    if (!current.status.allowedNextTransitions.contains(nextStatus)) {
      return Failure(
        AppError(
          kind: ErrorKind.validation,
          code: '23514',
          message:
              'Transisi status tidak sah: ${current.status.label} → ${nextStatus.label}.',
        ),
      );
    }

    final cleanNote = catatan?.trim() ?? '';
    if (nextStatus == ReportStatus.ditolak && cleanNote.isEmpty) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          code: '23514',
          message: 'Penolakan wajib menyertakan alasan.',
        ),
      );
    }

    final existingHasil =
        current.fotos.where((p) => p.jenis == PhotoKind.hasil).toList();
    final incomingCount =
        hasilPhotos.isNotEmpty ? hasilPhotos.length : hasilFotoPaths.length;
    if (nextStatus == ReportStatus.selesai &&
        existingHasil.length + incomingCount == 0) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          code: '23514',
          message: 'Status Selesai wajib memiliki minimal 1 foto hasil.',
        ),
      );
    }

    try {
      if (incomingCount > 0) {
        final items = await _resolvePhotoItems(hasilPhotos, hasilFotoPaths);
        final uploadRes = await uploadReportPhotos(
          reportId: reportId,
          photos: items,
          kind: PhotoKind.hasil,
        );
        final uploadFailure = uploadRes.when(
          success: (_) => null,
          failure: (error) => error,
        );
        if (uploadFailure != null) {
          return Failure(uploadFailure);
        }
      }

      await _remote.callChangeStatusRpc(
        reportId: reportId,
        nextStatus: nextStatus,
        catatan: cleanNote.isEmpty ? null : cleanNote,
      );
      _notifyChanged();
      return await getReportDetail(reportId);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  void dispose() {
    final sub = _remoteSub;
    _remoteSub = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }
    _refreshController.close();
  }
}
