// ============================================================================
// ASPIRA — Uji Unit SupabaseReportRepository & SupabaseAspirationRepository
// (Issue #3)
// ============================================================================

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:aspira/core/area_bounds.dart';
import 'package:aspira/core/errors.dart';
import 'package:aspira/features/aspirations/data/supabase_aspiration_repository.dart';
import 'package:aspira/features/reports/data/report_repository.dart';
import 'package:aspira/features/reports/data/supabase_report_repository.dart';
import 'package:aspira/services/jpeg_exif_stripper.dart';
import 'package:aspira/shared/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

Uint8List _jpegWithExif({String tag = 'EXIF_GPS_SECRET'}) {
  final exifPayload = [...ascii.encode('Exif\x00\x00'), ...ascii.encode(tag)];
  final len = exifPayload.length + 2;
  return Uint8List.fromList([
    0xFF,
    0xD8,
    0xFF,
    0xE1,
    (len >> 8) & 0xFF,
    len & 0xFF,
    ...exifPayload,
    0xFF,
    0xDA,
    0x00,
    0x08,
    0x01,
    0x01,
    0x00,
    0x00,
    0x3F,
    0x00,
    0x11,
    0x22,
    0xFF,
    0xD9,
  ]);
}

class _FakeReportRemoteDataSource implements ReportRemoteDataSource {
  @override
  String? currentUserId = 'warga-1';

  final Map<String, Map<String, Object?>> reports = {};
  final List<String> callLog = [];
  final Map<String, Uint8List> uploadedFiles = {};
  final Set<int> failUploadOnCalls = {};
  int uploadCallCount = 0;
  bool blockUpdatesSilently = false;
  bool blockDeletesSilently = false;
  bool blockSupportDeleteSilently = false;
  int insertReportCalls = 0;
  int _nextPhotoId = 1;
  int _nextHistoryId = 1;
  final _changes = StreamController<void>.broadcast();
  List<Map<String, Object?>> nearbyRows = [];
  int? lastNearbyRadius;

  void seedReport({
    required String id,
    String pelaporId = 'warga-1',
    String pelaporNama = 'Sari Wulandari',
    String kategori = 'lampu_mati',
    String status = 'menunggu',
    String deskripsi = 'Lampu jalan mati di gang RW 04 sejak kemarin malam.',
    List<Map<String, Object?>> photos = const [],
    List<Map<String, Object?>> supports = const [],
    List<Map<String, Object?>> history = const [],
  }) {
    final nowIso = DateTime(2026, 12, 20, 10, 0).toUtc().toIso8601String();
    reports[id] = {
      'id': id,
      'pelapor_id': pelaporId,
      'kategori': kategori,
      'deskripsi': deskripsi,
      'latitude': SimulationAreaBounds.centerLat,
      'longitude': SimulationAreaBounds.centerLng,
      'alamat': 'Jl. Merdeka 12',
      'status': status,
      'dibuat_pada': nowIso,
      'diperbarui_pada': nowIso,
      'pelapor': {'nama': pelaporNama},
      'report_photos': List<Map<String, Object?>>.from(photos),
      'report_supports': List<Map<String, Object?>>.from(supports),
      'status_history': List<Map<String, Object?>>.from(history),
    };
  }

  @override
  Future<List<Map<String, Object?>>> fetchReports({
    ReportCategory? category,
    ReportStatus? status,
    String? pelaporId,
  }) async {
    return reports.values.where((r) {
      if (category != null && r['kategori'] != category.dbValue) return false;
      if (status != null && r['status'] != status.dbValue) return false;
      if (pelaporId != null && r['pelapor_id'] != pelaporId) return false;
      return true;
    }).toList();
  }

  @override
  Future<Map<String, Object?>?> fetchReportById(String reportId) async {
    return reports[reportId];
  }

  @override
  Future<List<Map<String, Object?>>> callNearbyReports({
    required double latitude,
    required double longitude,
    required int radiusMeters,
    ReportCategory? category,
  }) async {
    lastNearbyRadius = radiusMeters;
    return nearbyRows;
  }

  @override
  Future<Map<String, Object?>> insertReportRow(Map<String, Object?> values) async {
    insertReportCalls++;
    callLog.add('insert_report');
    final id = '00000000-0000-4000-8000-00000000abcd';
    final nowIso = DateTime.now().toUtc().toIso8601String();
    reports[id] = {
      'id': id,
      'pelapor_id': values['pelapor_id'],
      'kategori': values['kategori'],
      'deskripsi': values['deskripsi'],
      'latitude': values['latitude'],
      'longitude': values['longitude'],
      'alamat': values['alamat'],
      'status': 'menunggu',
      'dibuat_pada': nowIso,
      'diperbarui_pada': nowIso,
      'pelapor': {'nama': 'Sari Wulandari'},
      'report_photos': <Map<String, Object?>>[],
      'report_supports': <Map<String, Object?>>[],
      'status_history': <Map<String, Object?>>[],
    };
    return {'id': id};
  }

  @override
  Future<List<Map<String, Object?>>> updateReportRow(
    String reportId,
    Map<String, Object?> values,
  ) async {
    if (blockUpdatesSilently || !reports.containsKey(reportId)) return const [];
    final row = reports[reportId]!;
    row.addAll(values);
    return [
      {'id': reportId},
    ];
  }

  @override
  Future<List<Map<String, Object?>>> deleteReportRow(String reportId) async {
    if (blockDeletesSilently || !reports.containsKey(reportId)) return const [];
    reports.remove(reportId);
    return [
      {'id': reportId},
    ];
  }

  @override
  Future<void> uploadPhotoBytes(String storagePath, Uint8List bytes) async {
    uploadCallCount++;
    callLog.add('upload_photo');
    if (failUploadOnCalls.contains(uploadCallCount)) {
      throw Exception('network error saat unggah');
    }
    uploadedFiles[storagePath] = bytes;
  }

  @override
  String getPublicPhotoUrl(String storagePath) =>
      'https://cdn.aspira.test/report-photos/$storagePath';

  @override
  Future<void> insertReportPhotoRow({
    required String reportId,
    required String jalurFile,
    required PhotoKind jenis,
    required int urutan,
  }) async {
    callLog.add('insert_photo_${jenis.dbValue}');
    final photos = reports[reportId]!['report_photos']! as List<Map<String, Object?>>;
    photos.add({
      'id': 'ph-${_nextPhotoId++}',
      'report_id': reportId,
      'jalur_file': jalurFile,
      'jenis': jenis.dbValue,
      'urutan': urutan,
      'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<bool> hasUserSupportedReport({
    required String reportId,
    required String wargaId,
  }) async {
    final supports = reports[reportId]!['report_supports']! as List<Map<String, Object?>>;
    return supports.any((s) => s['warga_id'] == wargaId);
  }

  @override
  Future<void> callSupportReportRpc(String reportId) async {
    final supports = reports[reportId]!['report_supports']! as List<Map<String, Object?>>;
    if (!supports.any((s) => s['warga_id'] == currentUserId)) {
      supports.add({'warga_id': currentUserId});
    }
  }

  @override
  Future<List<Map<String, Object?>>> deleteReportSupport({
    required String reportId,
    required String wargaId,
  }) async {
    if (blockSupportDeleteSilently) return const [];
    final supports = reports[reportId]!['report_supports']! as List<Map<String, Object?>>;
    final before = supports.length;
    supports.removeWhere((s) => s['warga_id'] == wargaId);
    if (supports.length == before) return const [];
    return [
      {'id': 'sup-1'},
    ];
  }

  @override
  Future<void> callChangeStatusRpc({
    required String reportId,
    required ReportStatus nextStatus,
    String? catatan,
  }) async {
    callLog.add('rpc_status_${nextStatus.dbValue}');
    reports[reportId]!['status'] = nextStatus.dbValue;
    final history = reports[reportId]!['status_history']! as List<Map<String, Object?>>;
    history.add({
      'id': 'sh-${_nextHistoryId++}',
      'report_id': reportId,
      'status': nextStatus.dbValue,
      'catatan': catatan,
      'admin_id': 'admin-1',
      'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
      'admin': {'nama': 'Admin Desa'},
    });
  }

  @override
  Stream<void> watchChanges() => _changes.stream;

  Future<void> dispose() => _changes.close();
}

class _FakeAspirationRemoteDataSource implements AspirationRemoteDataSource {
  @override
  String? currentUserId = 'warga-1';

  final Map<String, Map<String, Object?>> rows = {};
  bool blockUpdatesSilently = false;
  bool blockSupportDeleteSilently = false;
  bool throwDuplicateOnSupportInsert = false;
  final _changes = StreamController<void>.broadcast();
  int _nextId = 1;

  void seed({
    required String id,
    required String judul,
    String status = 'ditinjau',
    int voteCount = 0,
    required DateTime dibuatPada,
    DateTime? diperbaruiPada,
    String? tanggapan,
  }) {
    rows[id] = {
      'id': id,
      'pembuat_id': 'warga-1',
      'judul': judul,
      'isi': 'Rincian aspirasi yang cukup panjang untuk warga.',
      'status': status,
      'tanggapan': tanggapan,
      'dibuat_pada': dibuatPada.toUtc().toIso8601String(),
      'diperbarui_pada': (diperbaruiPada ?? dibuatPada).toUtc().toIso8601String(),
      'pembuat': {'nama': 'Rina Kartika'},
      'aspiration_supports': [
        for (var i = 0; i < voteCount; i++) {'warga_id': 'voter-$i'},
      ],
    };
  }

  @override
  Future<List<Map<String, Object?>>> fetchAspirations() async =>
      rows.values.toList();

  @override
  Future<Map<String, Object?>?> fetchAspirationById(String aspirationId) async =>
      rows[aspirationId];

  @override
  Future<Map<String, Object?>> insertAspirationRow(
    Map<String, Object?> values,
  ) async {
    final id = 'asp-${_nextId++}';
    final nowIso = DateTime.now().toUtc().toIso8601String();
    rows[id] = {
      'id': id,
      'pembuat_id': values['pembuat_id'],
      'judul': values['judul'],
      'isi': values['isi'],
      'status': 'ditinjau',
      'tanggapan': null,
      'dibuat_pada': nowIso,
      'diperbarui_pada': nowIso,
      'pembuat': {'nama': 'Sari Wulandari'},
      'aspiration_supports': <Map<String, Object?>>[],
    };
    return {'id': id};
  }

  @override
  Future<List<Map<String, Object?>>> updateAspirationRow(
    String aspirationId,
    Map<String, Object?> values,
  ) async {
    if (blockUpdatesSilently || !rows.containsKey(aspirationId)) return const [];
    rows[aspirationId]!.addAll(values);
    return [
      {'id': aspirationId},
    ];
  }

  @override
  Future<bool> hasUserSupportedAspiration({
    required String aspirationId,
    required String wargaId,
  }) async {
    final supports = rows[aspirationId]!['aspiration_supports']! as List<Map<String, Object?>>;
    return supports.any((s) => s['warga_id'] == wargaId);
  }

  @override
  Future<void> insertAspirationSupport({
    required String aspirationId,
    required String wargaId,
  }) async {
    if (throwDuplicateOnSupportInsert) {
      throw const PostgrestException(message: 'duplicate', code: '23505');
    }
    final supports = rows[aspirationId]!['aspiration_supports']! as List<Map<String, Object?>>;
    supports.add({'warga_id': wargaId});
  }

  @override
  Future<List<Map<String, Object?>>> deleteAspirationSupport({
    required String aspirationId,
    required String wargaId,
  }) async {
    if (blockSupportDeleteSilently) return const [];
    final supports = rows[aspirationId]!['aspiration_supports']! as List<Map<String, Object?>>;
    final before = supports.length;
    supports.removeWhere((s) => s['warga_id'] == wargaId);
    if (supports.length == before) return const [];
    return [
      {'id': 'as-1'},
    ];
  }

  @override
  Stream<void> watchChanges() => _changes.stream;

  Future<void> dispose() => _changes.close();
}

void main() {
  group('Helper SupabaseReportRepository', () {
    test('deriveReportCode dan maskDisplayName memformat identitas secara aman', () {
      expect(
        deriveReportCode('11111111-1111-4111-8111-111111110142'),
        '#A-0142',
      );
      expect(maskDisplayName('Sari Wulandari'), 'Sari W.');
      expect(maskDisplayName('Budi'), 'Budi');
      expect(maskDisplayName('   '), 'Warga');
      expect(maskDisplayName(null), 'Warga');
    });
  });

  group('SupabaseReportRepository', () {
    late _FakeReportRemoteDataSource remote;
    late SupabaseReportRepository repo;

    setUp(() {
      remote = _FakeReportRemoteDataSource();
      repo = SupabaseReportRepository(remote);
    });

    tearDown(() async {
      repo.dispose();
      await remote.dispose();
    });

    test('memfilter stream, menyamarkan pelapor, menghidrasi publicUrl, dan menambah entri Menunggu awal', () async {
      remote.seedReport(
        id: 'rep-1111',
        kategori: 'lampu_mati',
        status: 'diproses',
        photos: [
          {
            'id': 'p1',
            'report_id': 'rep-1111',
            'jalur_file': 'rep-1111/a.jpg',
            'jenis': 'bukti',
            'urutan': 0,
            'dibuat_pada': DateTime(2026, 12, 20).toUtc().toIso8601String(),
          },
        ],
        supports: [
          {'warga_id': 'warga-1'},
          {'warga_id': 'warga-2'},
        ],
        history: [
          {
            'id': 'h1',
            'report_id': 'rep-1111',
            'status': 'diverifikasi',
            'catatan': 'Sudah dicek',
            'admin_id': 'admin-1',
            'dibuat_pada': DateTime(2026, 12, 20, 12).toUtc().toIso8601String(),
            'admin': {'nama': 'Admin Desa'},
          },
        ],
      );
      remote.seedReport(
        id: 'rep-2222',
        pelaporId: 'warga-2',
        kategori: 'sampah',
        status: 'menunggu',
      );

      final filtered = await repo
          .watchReports(
            category: ReportCategory.lampuMati,
            status: ReportStatus.diproses,
          )
          .first;

      expect(filtered, hasLength(1));
      final r = filtered.first;
      expect(r.kode, '#A-1111');
      expect(r.pelaporDisamarkan, 'Sari W.');
      expect(r.jumlahDukungan, 2);
      expect(r.didukungOlehSaya, isTrue);
      expect(r.fotos.first.publicUrl, contains('cdn.aspira.test/report-photos/rep-1111/a.jpg'));
      expect(r.riwayatStatus.first.status, ReportStatus.menunggu);
      expect(r.riwayatStatus, hasLength(2));

      final mine = (await repo.getMyReports('warga-1')).when(
        success: (d) => d,
        failure: (e) => fail('$e'),
      );
      expect(mine, hasLength(1));
    });

    test('createReportWithPhotos tidak menggandakan laporan saat unggah foto #2 gagal lalu retry berhasil & EXIF terhapus', () async {
      remote.failUploadOnCalls.add(2);
      final dirty1 = _jpegWithExif(tag: 'GPS_1');
      final dirty2 = _jpegWithExif(tag: 'GPS_2');

      final createRes = (await repo.createReportWithPhotos(
        const CreateReportInput(
          kategori: ReportCategory.jalanRusak,
          deskripsi: 'Jalan berlubang cukup dalam di depan SDN.',
          latitude: SimulationAreaBounds.centerLat,
          longitude: SimulationAreaBounds.centerLng,
          alamat: 'Jl. Merdeka 12',
        ),
        pelaporId: 'warga-1',
        photos: [
          PhotoUploadItem(bytes: dirty1),
          PhotoUploadItem(bytes: dirty2),
        ],
      ))
          .when(success: (d) => d, failure: (e) => fail('$e'));

      expect(remote.insertReportCalls, 1);
      expect(createRes.hasFailedPhotos, isTrue);
      expect(createRes.failedPhotoIndices, [1]);
      expect(createRes.report.fotos, hasLength(1));
      expect(remote.uploadedFiles.values.every((b) => !hasExifOrMetadata(b)), isTrue);

      // Retry foto #2 ke reportId yang sama tanpa insert laporan baru.
      final retried = (await repo.uploadReportPhotos(
        reportId: createRes.report.id,
        photos: [PhotoUploadItem(bytes: dirty2)],
      ))
          .when(success: (d) => d, failure: (e) => fail('$e'));

      expect(remote.insertReportCalls, 1);
      expect(retried.fotos, hasLength(2));
      expect(retried.fotos.map((f) => f.urutan), [0, 1]);
      expect(remote.uploadedFiles.values.every((b) => !hasExifOrMetadata(b)), isTrue);
    });

    test('uploadReportPhotos menolak melebihi batas 3 bukti / 2 hasil', () async {
      remote.seedReport(
        id: 'rep-limit',
        photos: [
          for (var i = 0; i < 3; i++)
            {
              'id': 'b-$i',
              'report_id': 'rep-limit',
              'jalur_file': 'rep-limit/$i.jpg',
              'jenis': 'bukti',
              'urutan': i,
              'dibuat_pada': DateTime(2026, 12, 20).toUtc().toIso8601String(),
            },
        ],
      );

      final res = await repo.uploadReportPhotos(
        reportId: 'rep-limit',
        photos: [PhotoUploadItem(bytes: _jpegWithExif())],
      );
      expect(
        res.when(success: (_) => fail('Seharusnya gagal'), failure: (e) => e.kind),
        ErrorKind.validation,
      );
    });

    test('updateMyReport dan deleteReport mendeteksi blokir senyap RLS (0 baris)', () async {
      remote.seedReport(id: 'rep-rls');
      remote.blockUpdatesSilently = true;
      remote.blockDeletesSilently = true;

      final updateErr = (await repo.updateMyReport(
        reportId: 'rep-rls',
        deskripsi: 'Deskripsi baru yang sudah cukup panjang.',
      ))
          .when(success: (_) => fail('Seharusnya rls_blocked'), failure: (e) => e);
      expect(updateErr.kind, ErrorKind.forbidden);
      expect(updateErr.code, 'rls_blocked');

      final deleteErr = (await repo.deleteReport('rep-rls'))
          .when(success: (_) => fail('Seharusnya rls_blocked'), failure: (e) => e);
      expect(deleteErr.kind, ErrorKind.forbidden);
      expect(deleteErr.code, 'rls_blocked');
    });

    test('findNearbyReports memanggil RPC radius 50 m dan mem-parsing NearbyReport', () async {
      remote.nearbyRows = [
        {
          'id': 'rep-near',
          'kategori': 'jalan_rusak',
          'deskripsi': 'Lubang dekat tikungan',
          'status': 'menunggu',
          'latitude': SimulationAreaBounds.centerLat,
          'longitude': SimulationAreaBounds.centerLng,
          'jarak_m': 18.5,
          'jumlah_dukungan': 7,
        },
      ];

      final list = (await repo.findNearbyReports(
        latitude: SimulationAreaBounds.centerLat,
        longitude: SimulationAreaBounds.centerLng,
      ))
          .when(success: (d) => d, failure: (e) => fail('$e'));

      expect(remote.lastNearbyRadius, 50);
      expect(list.single.jarakM, 18.5);
      expect(list.single.jumlahDukungan, 7);
    });

    test('toggleSupport menjaga 1 akun 1 dukungan dan mendeteksi blokir senyap saat hapus', () async {
      remote.seedReport(id: 'rep-sup');

      final supported = (await repo.toggleSupport(reportId: 'rep-sup', wargaId: 'warga-1'))
          .when(success: (d) => d, failure: (e) => fail('$e'));
      expect(supported.jumlahDukungan, 1);
      expect(supported.didukungOlehSaya, isTrue);

      remote.blockSupportDeleteSilently = true;
      final blocked = (await repo.toggleSupport(reportId: 'rep-sup', wargaId: 'warga-1'))
          .when(success: (_) => fail('Seharusnya rls_blocked'), failure: (e) => e);
      expect(blocked.code, 'rls_blocked');

      remote.blockSupportDeleteSilently = false;
      final unsupported = (await repo.toggleSupport(reportId: 'rep-sup', wargaId: 'warga-1'))
          .when(success: (d) => d, failure: (e) => fail('$e'));
      expect(unsupported.jumlahDukungan, 0);
      expect(unsupported.didukungOlehSaya, isFalse);
    });

    test('changeStatus menegakkan aturan transisi dan mengunggah foto hasil SEBELUM RPC', () async {
      remote.seedReport(id: 'rep-st', status: 'menunggu');

      // Ditolak tanpa alasan.
      final rejectNoNote = await repo.changeStatus(
        reportId: 'rep-st',
        nextStatus: ReportStatus.ditolak,
        adminId: 'admin-1',
      );
      expect(
        rejectNoNote.when(success: (_) => fail('gagal'), failure: (e) => e.kind),
        ErrorKind.validation,
      );

      // Lompat ilegal menunggu -> selesai.
      final jump = await repo.changeStatus(
        reportId: 'rep-st',
        nextStatus: ReportStatus.selesai,
        adminId: 'admin-1',
        hasilPhotos: [PhotoUploadItem(bytes: _jpegWithExif())],
      );
      expect(
        jump.when(success: (_) => fail('gagal'), failure: (e) => e.kind),
        ErrorKind.validation,
      );

      // Validasi berurutan sampai diproses.
      await repo.changeStatus(
        reportId: 'rep-st',
        nextStatus: ReportStatus.diverifikasi,
        adminId: 'admin-1',
      );
      await repo.changeStatus(
        reportId: 'rep-st',
        nextStatus: ReportStatus.diproses,
        adminId: 'admin-1',
      );

      // Selesai tanpa foto hasil ditolak.
      final selesaiNoPhoto = await repo.changeStatus(
        reportId: 'rep-st',
        nextStatus: ReportStatus.selesai,
        adminId: 'admin-1',
      );
      expect(
        selesaiNoPhoto.when(success: (_) => fail('gagal'), failure: (e) => e.kind),
        ErrorKind.validation,
      );

      remote.callLog.clear();
      final done = (await repo.changeStatus(
        reportId: 'rep-st',
        nextStatus: ReportStatus.selesai,
        adminId: 'admin-1',
        catatan: 'Lampu sudah diganti baru.',
        hasilPhotos: [PhotoUploadItem(bytes: _jpegWithExif())],
      ))
          .when(success: (d) => d, failure: (e) => fail('$e'));

      expect(done.status, ReportStatus.selesai);
      expect(remote.callLog, ['upload_photo', 'insert_photo_hasil', 'rpc_status_selesai']);

      // Status Selesai bersifat final.
      final reopen = await repo.changeStatus(
        reportId: 'rep-st',
        nextStatus: ReportStatus.menunggu,
        adminId: 'admin-1',
      );
      expect(
        reopen.when(success: (_) => fail('gagal'), failure: (e) => e.kind),
        ErrorKind.validation,
      );
    });
  });

  group('SupabaseAspirationRepository', () {
    late _FakeAspirationRemoteDataSource remote;
    late SupabaseAspirationRepository repo;

    setUp(() {
      remote = _FakeAspirationRemoteDataSource();
      repo = SupabaseAspirationRepository(remote);
    });

    tearDown(() async {
      repo.dispose();
      await remote.dispose();
    });

    test('mengurutkan terbaru, terpopuler, dan memfilter selesai', () async {
      remote.seed(
        id: 'a1',
        judul: 'Aspirasi Lama Populer',
        voteCount: 15,
        status: 'diterima',
        tanggapan: 'Dijadwalkan.',
        dibuatPada: DateTime(2026, 12, 10),
        diperbaruiPada: DateTime(2026, 12, 18),
      );
      remote.seed(
        id: 'a2',
        judul: 'Aspirasi Baru',
        voteCount: 3,
        status: 'ditinjau',
        dibuatPada: DateTime(2026, 12, 20),
      );
      remote.seed(
        id: 'a3',
        judul: 'Aspirasi Selesai Terbaru',
        voteCount: 15,
        status: 'belum_dapat_dilaksanakan',
        tanggapan: 'Menunggu anggaran.',
        dibuatPada: DateTime(2026, 12, 15),
        diperbaruiPada: DateTime(2026, 12, 22),
      );

      final terbaru = await repo.watchAspirations(sort: AspirationSort.terbaru).first;
      expect(terbaru.map((e) => e.id).toList(), ['a2', 'a3', 'a1']);

      final terpopuler =
          await repo.watchAspirations(sort: AspirationSort.terpopuler).first;
      expect(terpopuler.map((e) => e.id).toList(), ['a3', 'a1', 'a2']);

      final selesai = await repo.watchAspirations(sort: AspirationSort.selesai).first;
      expect(selesai.map((e) => e.id).toList(), ['a3', 'a1']);
    });

    test('createAspiration memvalidasi panjang dan toggleSupport idempoten pada 23505', () async {
      final invalid = await repo.createAspiration(
        const CreateAspirationInput(judul: 'Hi', isi: 'Pendek'),
        pembuatId: 'warga-1',
      );
      expect(
        invalid.when(success: (_) => fail('gagal'), failure: (e) => e.kind),
        ErrorKind.validation,
      );

      final created = (await repo.createAspiration(
        const CreateAspirationInput(
          judul: 'Pemasangan Wi-Fi Balai Desa',
          isi: 'Agar warga dan pelajar mudah mengakses layanan daring.',
        ),
        pembuatId: 'warga-1',
      ))
          .when(success: (d) => d, failure: (e) => fail('$e'));
      expect(created.status, AspirationStatus.ditinjau);

      remote.throwDuplicateOnSupportInsert = true;
      final afterRace = (await repo.toggleSupport(
        aspirationId: created.id,
        wargaId: 'warga-1',
      ))
          .when(success: (d) => d, failure: (e) => fail('$e'));
      expect(afterRace.jumlahDukungan, 0);

      remote.throwDuplicateOnSupportInsert = false;
      final voted = (await repo.toggleSupport(
        aspirationId: created.id,
        wargaId: 'warga-1',
      ))
          .when(success: (d) => d, failure: (e) => fail('$e'));
      expect(voted.jumlahDukungan, 1);

      remote.blockSupportDeleteSilently = true;
      final blocked = (await repo.toggleSupport(
        aspirationId: created.id,
        wargaId: 'warga-1',
      ))
          .when(success: (_) => fail('gagal'), failure: (e) => e);
      expect(blocked.code, 'rls_blocked');
    });

    test('respondAspiration & updateMyAspiration memvalidasi isi dan mendeteksi blokir senyap RLS', () async {
      remote.seed(
        id: 'a-resp',
        judul: 'Pengadaan tempat sampah pilah',
        dibuatPada: DateTime(2026, 12, 20),
      );

      final emptyResp = await repo.respondAspiration(
        aspirationId: 'a-resp',
        status: AspirationStatus.diterima,
        tanggapan: '   ',
      );
      expect(
        emptyResp.when(success: (_) => fail('gagal'), failure: (e) => e.code),
        'empty_response',
      );

      remote.blockUpdatesSilently = true;
      final blockedResp = await repo.respondAspiration(
        aspirationId: 'a-resp',
        status: AspirationStatus.diterima,
        tanggapan: 'Disetujui bulan depan.',
      );
      expect(
        blockedResp.when(success: (_) => fail('gagal'), failure: (e) => e.code),
        'rls_blocked',
      );

      final blockedEdit = await repo.updateMyAspiration(
        aspirationId: 'a-resp',
        judul: 'Judul baru warga',
        isi: 'Isi aspirasi baru yang sudah cukup panjang.',
      );
      expect(
        blockedEdit.when(success: (_) => fail('gagal'), failure: (e) => e.code),
        'rls_blocked',
      );

      remote.blockUpdatesSilently = false;
      final okResp = (await repo.respondAspiration(
        aspirationId: 'a-resp',
        status: AspirationStatus.diterima,
        tanggapan: 'Sudah masuk jadwal minggu depan.',
      ))
          .when(success: (d) => d, failure: (e) => fail('$e'));
      expect(okResp.status, AspirationStatus.diterima);
      expect(okResp.tanggapan, 'Sudah masuk jadwal minggu depan.');
    });
  });

  group('Stream real-time laporan (watchMyReports & watchReportDetail)', () {
    test('SupabaseReportRepository.watchMyReports memancarkan perubahan dari event realtime remote', () async {
      final remote = _FakeReportRemoteDataSource();
      remote.seedReport(id: 'rep-rt-1', pelaporId: 'warga-1');
      final repo = SupabaseReportRepository(remote);

      final events = <List<Report>>[];
      final sub = repo.watchMyReports('warga-1').listen(events.add);
      addTearDown(() async {
        repo.dispose();
        await remote._changes.close();
        await sub.cancel();
      });

      await pumpEventQueue();
      expect(events, hasLength(1));
      expect(events.last.map((r) => r.id), ['rep-rt-1']);

      // Simulasi perangkat lain mengirim laporan baru untuk warga-1 & perubahan status.
      remote.seedReport(
        id: 'rep-rt-2',
        pelaporId: 'warga-1',
        status: 'diverifikasi',
      );
      remote.seedReport(id: 'rep-other', pelaporId: 'warga-2');
      remote._changes.add(null);
      await pumpEventQueue();

      expect(events.length, greaterThanOrEqualTo(2));
      expect(
        events.last.map((r) => r.id).toSet(),
        {'rep-rt-1', 'rep-rt-2'},
      );
    });

    test('SupabaseReportRepository.watchReportDetail memancarkan status & riwayat terbaru dari remote', () async {
      final remote = _FakeReportRemoteDataSource();
      remote.seedReport(id: 'rep-dt-1', status: 'menunggu');
      final repo = SupabaseReportRepository(remote);

      final events = <Report>[];
      final sub = repo.watchReportDetail('rep-dt-1').listen(events.add);
      addTearDown(() async {
        repo.dispose();
        await remote._changes.close();
        await sub.cancel();
      });

      await pumpEventQueue();
      expect(events, hasLength(1));
      expect(events.last.status, ReportStatus.menunggu);

      final row = remote.reports['rep-dt-1']!;
      row['status'] = 'diproses';
      row['status_history'] = [
        {
          'id': 'hist-1',
          'report_id': 'rep-dt-1',
          'status': 'diproses',
          'catatan': 'Tim lapangan menuju lokasi.',
          'dibuat_pada': DateTime(2026, 12, 30, 8, 0).toUtc().toIso8601String(),
          'admin': {'nama': 'Admin'},
        },
      ];
      remote._changes.add(null);
      await pumpEventQueue();

      expect(events.length, greaterThanOrEqualTo(2));
      expect(events.last.status, ReportStatus.diproses);
      expect(
        events.last.riwayatStatus.any((h) => h.status == ReportStatus.diproses),
        isTrue,
      );
    });

    test('InMemoryReportRepository.watchMyReports & watchReportDetail memancarkan pembaruan otomatis', () async {
      final repo = InMemoryReportRepository();

      final mineEvents = <List<Report>>[];
      final mineSub = repo.watchMyReports('demo-warga-1').listen(mineEvents.add);

      final detailEvents = <Report>[];
      final detailSub = repo.watchReportDetail('rep-0148').listen(detailEvents.add);
      addTearDown(() async {
        repo.dispose();
        await mineSub.cancel();
        await detailSub.cancel();
      });

      await pumpEventQueue();
      final initialCount = mineEvents.last.length;
      expect(detailEvents.last.status, ReportStatus.menunggu);

      final created = await repo.createReport(
        const CreateReportInput(
          kategori: ReportCategory.lampuMati,
          deskripsi: 'Lampu taman mati total sejak malam minggu.',
          latitude: SimulationAreaBounds.centerLat,
          longitude: SimulationAreaBounds.centerLng,
        ),
        pelaporId: 'demo-warga-1',
      );
      expect(created.dataOrNull, isNotNull);

      final changed = await repo.changeStatus(
        reportId: 'rep-0148',
        nextStatus: ReportStatus.diverifikasi,
        adminId: 'demo-admin-1',
      );
      expect(changed.dataOrNull, isNotNull);
      await pumpEventQueue();

      expect(mineEvents.last.length, initialCount + 1);
      expect(detailEvents.last.status, ReportStatus.diverifikasi);
    });
  });
}
