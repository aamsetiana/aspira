// ============================================================================
// ASPIRA — Kontrak ReportRepository & Stub Demo In-Memory
// ----------------------------------------------------------------------------
// Implementasi Supabase live: `supabase_report_repository.dart` (@aamsetiana, Issue #3)
// Dipakai oleh: Beranda (#6), Riwayat/Detail (#7), Peta (#9),
//               Form Lapor (#4), Kelola Laporan (#10), Modal Status (#5),
//               Dasbor (#11).
// ============================================================================

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/area_bounds.dart';
import '../../../core/errors.dart';
import '../../../core/result.dart';
import '../../../core/supabase.dart';
import '../../../shared/models/models.dart';
import '../../auth/data/auth_repository.dart';
import 'supabase_report_repository.dart';

/// Byte foto siap unggah (EXIF wajib dibersihkan sebelum dikirim ke Storage).
class PhotoUploadItem {
  const PhotoUploadItem({
    required this.bytes,
    this.localPath,
    this.exifStripped = false,
  });

  final Uint8List bytes;
  final String? localPath;
  final bool exifStripped;
}

/// Hasil pembuatan laporan beserta status unggah foto agar retry tidak
/// membuat laporan duplikat (RANCANGAN.md §6.2).
class ReportCreationResult {
  const ReportCreationResult({
    required this.report,
    this.failedPhotoIndices = const [],
    this.photoErrorMessage,
  });

  final Report report;
  final List<int> failedPhotoIndices;
  final String? photoErrorMessage;

  bool get hasFailedPhotos => failedPhotoIndices.isNotEmpty;
}

abstract interface class ReportRepository {
  Stream<List<Report>> watchReports({
    ReportCategory? category,
    ReportStatus? status,
  });

  Stream<List<Report>> watchMyReports(String pelaporId);

  Stream<Report> watchReportDetail(String reportId);

  Future<Result<List<Report>>> getMyReports(String pelaporId);

  Future<Result<Report>> getReportDetail(String reportId);

  Future<Result<List<NearbyReport>>> findNearbyReports({
    required double latitude,
    required double longitude,
    int radiusMeters = 50,
    ReportCategory? category,
  });

  Future<Result<Report>> createReport(
    CreateReportInput input, {
    required String pelaporId,
  });

  Future<Result<ReportCreationResult>> createReportWithPhotos(
    CreateReportInput input, {
    required String pelaporId,
    List<PhotoUploadItem> photos = const [],
  });

  /// Mengunggah foto tambahan atau mengulang foto gagal tanpa membuat ulang laporan.
  Future<Result<Report>> uploadReportPhotos({
    required String reportId,
    required List<PhotoUploadItem> photos,
    PhotoKind kind = PhotoKind.bukti,
  });

  /// Memperbarui kategori/deskripsi/alamat/lokasi laporan milik sendiri (hanya saat status `Menunggu`).
  Future<Result<Report>> updateMyReport({
    required String reportId,
    ReportCategory? kategori,
    required String deskripsi,
    String? alamat,
    double? latitude,
    double? longitude,
  });

  /// Menghapus satu foto bukti milik sendiri (hanya saat status `Menunggu`).
  Future<Result<Report>> deleteReportPhoto({
    required String reportId,
    required String photoId,
  });

  Future<Result<void>> deleteReport(String reportId);

  Future<Result<Report>> toggleSupport({
    required String reportId,
    required String wargaId,
  });

  /// Satu-satunya jalur sah mengubah status laporan (RANCANGAN §6.1 & §10.1).
  /// Pada Supabase live wajib memanggil RPC `aspira_change_report_status`.
  Future<Result<Report>> changeStatus({
    required String reportId,
    required ReportStatus nextStatus,
    required String adminId,
    String? catatan,
    List<String> hasilFotoPaths = const [],
    List<PhotoUploadItem> hasilPhotos = const [],
  });
}

class InMemoryReportRepository implements ReportRepository {
  InMemoryReportRepository() : _items = _seedReports() {
    _controller = StreamController<List<Report>>.broadcast(
      onListen: () => _controller.add(List.unmodifiable(_items)),
    );
  }

  late final StreamController<List<Report>> _controller;
  final List<Report> _items;
  int _nextId = 5;

  static List<Report> _seedReports() {
    final now = DateTime(2026, 12, 20, 10, 0);
    return [
      Report(
        id: 'rep-0142',
        kode: '#A-0142',
        pelaporId: InMemoryAuthRepository.demoWarga.id,
        pelaporDisamarkan: 'Sari W.',
        kategori: ReportCategory.lampuMati,
        deskripsi:
            'Lampu penerangan jalan di depan gang RW 04 mati sejak Senin malam sehingga jalan gelap.',
        latitude: -6.9275,
        longitude: 107.7215,
        alamat: 'Jl. Merdeka 12, Desa Cantilan',
        status: ReportStatus.diproses,
        dibuatPada: now.subtract(const Duration(days: 2)),
        diperbaruiPada: now.subtract(const Duration(hours: 6)),
        jumlahDukungan: 24,
        fotos: [
          ReportPhoto(
            id: 'ph-1',
            reportId: 'rep-0142',
            jalurFile: 'demo/lampu-1.jpg',
            jenis: PhotoKind.bukti,
            dibuatPada: now.subtract(const Duration(days: 2)),
          ),
        ],
        riwayatStatus: [
          StatusHistoryEntry(
            id: 'sh-1',
            reportId: 'rep-0142',
            status: ReportStatus.menunggu,
            catatan: 'Laporan diterima sistem.',
            dibuatPada: now.subtract(const Duration(days: 2)),
          ),
          StatusHistoryEntry(
            id: 'sh-2',
            reportId: 'rep-0142',
            status: ReportStatus.diverifikasi,
            catatan: 'Petugas telah mengecek lokasi.',
            adminId: InMemoryAuthRepository.demoAdmin.id,
            adminNama: 'Admin Desa Cantilan',
            dibuatPada: now.subtract(const Duration(days: 1, hours: 18)),
          ),
          StatusHistoryEntry(
            id: 'sh-3',
            reportId: 'rep-0142',
            status: ReportStatus.diproses,
            catatan: 'Pergantian lampu dijadwalkan minggu ini.',
            adminId: InMemoryAuthRepository.demoAdmin.id,
            adminNama: 'Admin Desa Cantilan',
            dibuatPada: now.subtract(const Duration(hours: 6)),
          ),
        ],
      ),
      Report(
        id: 'rep-0145',
        kode: '#A-0145',
        pelaporId: 'demo-warga-2',
        pelaporDisamarkan: 'Budi P.',
        kategori: ReportCategory.jalanRusak,
        deskripsi:
            'Aspal berlubang sekitar 40 cm di lajur kanan dan membahayakan pengendara motor saat hujan.',
        latitude: -6.9262,
        longitude: 107.7238,
        alamat: 'Jl. Cihampelas 8, Desa Cantilan',
        status: ReportStatus.diverifikasi,
        dibuatPada: now.subtract(const Duration(days: 3)),
        diperbaruiPada: now.subtract(const Duration(days: 1)),
        jumlahDukungan: 18,
        riwayatStatus: [
          StatusHistoryEntry(
            id: 'sh-4',
            reportId: 'rep-0145',
            status: ReportStatus.menunggu,
            dibuatPada: now.subtract(const Duration(days: 3)),
          ),
          StatusHistoryEntry(
            id: 'sh-5',
            reportId: 'rep-0145',
            status: ReportStatus.diverifikasi,
            catatan: 'Masuk antrean perbaikan jalan desa.',
            adminId: InMemoryAuthRepository.demoAdmin.id,
            adminNama: 'Admin Desa Cantilan',
            dibuatPada: now.subtract(const Duration(days: 1)),
          ),
        ],
      ),
      Report(
        id: 'rep-0148',
        kode: '#A-0148',
        pelaporId: InMemoryAuthRepository.demoWarga.id,
        pelaporDisamarkan: 'Sari W.',
        kategori: ReportCategory.sampah,
        deskripsi:
            'Sampah rumah tangga menumpuk di dekat pos ronda RW 04 sejak dua hari belum terangkut.',
        latitude: -6.9290,
        longitude: 107.7192,
        alamat: 'Depan Balai RW 04, Desa Cantilan',
        status: ReportStatus.menunggu,
        dibuatPada: now.subtract(const Duration(hours: 4)),
        diperbaruiPada: now.subtract(const Duration(hours: 4)),
        jumlahDukungan: 3,
        riwayatStatus: [
          StatusHistoryEntry(
            id: 'sh-6',
            reportId: 'rep-0148',
            status: ReportStatus.menunggu,
            dibuatPada: now.subtract(const Duration(hours: 4)),
          ),
        ],
      ),
      Report(
        id: 'rep-0118',
        kode: '#A-0118',
        pelaporId: InMemoryAuthRepository.demoWarga.id,
        pelaporDisamarkan: 'Sari W.',
        kategori: ReportCategory.sampah,
        deskripsi:
            'Tumpukan sampah pasar di tikungan jalan utama menghambat pejalan kaki dan berbau.',
        latitude: -6.9248,
        longitude: 107.7260,
        alamat: 'Jl. Dago 44, Desa Cantilan',
        status: ReportStatus.selesai,
        dibuatPada: now.subtract(const Duration(days: 7)),
        diperbaruiPada: now.subtract(const Duration(days: 2)),
        jumlahDukungan: 31,
        fotos: [
          ReportPhoto(
            id: 'ph-2',
            reportId: 'rep-0118',
            jalurFile: 'demo/sampah-bukti.jpg',
            jenis: PhotoKind.bukti,
            dibuatPada: now.subtract(const Duration(days: 7)),
          ),
          ReportPhoto(
            id: 'ph-3',
            reportId: 'rep-0118',
            jalurFile: 'demo/sampah-hasil.jpg',
            jenis: PhotoKind.hasil,
            dibuatPada: now.subtract(const Duration(days: 2)),
          ),
        ],
        riwayatStatus: [
          StatusHistoryEntry(
            id: 'sh-7',
            reportId: 'rep-0118',
            status: ReportStatus.menunggu,
            dibuatPada: now.subtract(const Duration(days: 7)),
          ),
          StatusHistoryEntry(
            id: 'sh-8',
            reportId: 'rep-0118',
            status: ReportStatus.diverifikasi,
            adminId: InMemoryAuthRepository.demoAdmin.id,
            adminNama: 'Admin Desa Cantilan',
            dibuatPada: now.subtract(const Duration(days: 6)),
          ),
          StatusHistoryEntry(
            id: 'sh-9',
            reportId: 'rep-0118',
            status: ReportStatus.diproses,
            adminId: InMemoryAuthRepository.demoAdmin.id,
            adminNama: 'Admin Desa Cantilan',
            dibuatPada: now.subtract(const Duration(days: 4)),
          ),
          StatusHistoryEntry(
            id: 'sh-10',
            reportId: 'rep-0118',
            status: ReportStatus.selesai,
            catatan: 'Seluruh sampah telah diangkut dan area dibersihkan.',
            adminId: InMemoryAuthRepository.demoAdmin.id,
            adminNama: 'Admin Desa Cantilan',
            dibuatPada: now.subtract(const Duration(days: 2)),
          ),
        ],
      ),
    ];
  }

  void _emit() => _controller.add(List.unmodifiable(_items));

  List<Report> _filter({ReportCategory? category, ReportStatus? status}) {
    return _items.where((r) {
      if (category != null && r.kategori != category) return false;
      if (status != null && r.status != status) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.dibuatPada.compareTo(a.dibuatPada));
  }

  @override
  Stream<List<Report>> watchReports({
    ReportCategory? category,
    ReportStatus? status,
  }) async* {
    yield _filter(category: category, status: status);
    yield* _controller.stream.map(
      (_) => _filter(category: category, status: status),
    );
  }

  @override
  Stream<List<Report>> watchMyReports(String pelaporId) async* {
    List<Report> selectMine() =>
        _items.where((r) => r.pelaporId == pelaporId).toList()
          ..sort((a, b) => b.dibuatPada.compareTo(a.dibuatPada));

    yield selectMine();
    yield* _controller.stream.map((_) => selectMine());
  }

  @override
  Stream<Report> watchReportDetail(String reportId) async* {
    final initial = await getReportDetail(reportId);
    yield initial.when(
      success: (report) => report,
      failure: (error) => throw error,
    );
    await for (final _ in _controller.stream) {
      final idx = _items.indexWhere((r) => r.id == reportId);
      if (idx >= 0) yield _items[idx];
    }
  }

  @override
  Future<Result<List<Report>>> getMyReports(String pelaporId) async {
    final mine = _items.where((r) => r.pelaporId == pelaporId).toList()
      ..sort((a, b) => b.dibuatPada.compareTo(a.dibuatPada));
    return Success(mine);
  }

  @override
  Future<Result<Report>> getReportDetail(String reportId) async {
    final idx = _items.indexWhere((r) => r.id == reportId);
    if (idx < 0) {
      return const Failure(
        AppError(
          kind: ErrorKind.notFound,
          message: 'Laporan tidak ditemukan.',
          code: 'P0002',
        ),
      );
    }
    return Success(_items[idx]);
  }

  @override
  Future<Result<List<NearbyReport>>> findNearbyReports({
    required double latitude,
    required double longitude,
    int radiusMeters = 50,
    ReportCategory? category,
  }) async {
    final results = <NearbyReport>[];
    for (final r in _items) {
      if (r.status == ReportStatus.ditolak) continue;
      if (category != null && r.kategori != category) continue;
      final dist = _haversineMeters(latitude, longitude, r.latitude, r.longitude);
      if (dist <= radiusMeters) {
        results.add(
          NearbyReport(
            id: r.id,
            kategori: r.kategori,
            deskripsi: r.deskripsi,
            status: r.status,
            latitude: r.latitude,
            longitude: r.longitude,
            jarakM: dist,
            jumlahDukungan: r.jumlahDukungan,
          ),
        );
      }
    }
    results.sort((a, b) => a.jarakM.compareTo(b.jarakM));
    return Success(results.take(10).toList());
  }

  @override
  Future<Result<Report>> createReport(
    CreateReportInput input, {
    required String pelaporId,
  }) async {
    final desc = input.deskripsi.trim();
    if (desc.length < 10) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Deskripsi laporan minimal 10 karakter.',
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
    if (input.fotoPaths.length > 3) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Maksimal 3 foto bukti per laporan.',
          code: '23514',
        ),
      );
    }

    final now = DateTime.now();
    final id = 'rep-0${150 + _nextId}';
    final kode = '#A-0${150 + _nextId}';
    _nextId++;

    final created = Report(
      id: id,
      kode: kode,
      pelaporId: pelaporId,
      pelaporDisamarkan: 'Warga',
      kategori: input.kategori,
      deskripsi: formatReportDescription(
        deskripsi: desc,
        kategoriLainnya: input.kategori == ReportCategory.lainnya
            ? input.kategoriLainnya
            : null,
        patokan: input.patokan,
      ),
      latitude: input.latitude,
      longitude: input.longitude,
      alamat: input.alamat,
      status: ReportStatus.menunggu,
      dibuatPada: now,
      diperbaruiPada: now,
      fotos: [
        for (var i = 0; i < input.fotoPaths.length; i++)
          ReportPhoto(
            id: '$id-bukti-$i',
            reportId: id,
            jalurFile: input.fotoPaths[i],
            jenis: PhotoKind.bukti,
            urutan: i,
            dibuatPada: now,
          ),
      ],
      riwayatStatus: [
        StatusHistoryEntry(
          id: '$id-sh-0',
          reportId: id,
          status: ReportStatus.menunggu,
          dibuatPada: now,
        ),
      ],
    );
    _items.insert(0, created);
    _emit();
    return Success(created);
  }

  @override
  Future<Result<ReportCreationResult>> createReportWithPhotos(
    CreateReportInput input, {
    required String pelaporId,
    List<PhotoUploadItem> photos = const [],
  }) async {
    final effectivePaths = photos.isNotEmpty
        ? [
            for (var i = 0; i < photos.length; i++)
              photos[i].localPath ?? 'demo/upload-$i.jpg',
          ]
        : input.fotoPaths;

    final created = await createReport(
      CreateReportInput(
        kategori: input.kategori,
        deskripsi: input.deskripsi,
        latitude: input.latitude,
        longitude: input.longitude,
        kategoriLainnya: input.kategoriLainnya,
        alamat: input.alamat,
        patokan: input.patokan,
        fotoPaths: effectivePaths,
      ),
      pelaporId: pelaporId,
    );
    return created.when(
      success: (report) => Success(ReportCreationResult(report: report)),
      failure: Failure.new,
    );
  }

  @override
  Future<Result<Report>> uploadReportPhotos({
    required String reportId,
    required List<PhotoUploadItem> photos,
    PhotoKind kind = PhotoKind.bukti,
  }) async {
    final idx = _items.indexWhere((r) => r.id == reportId);
    if (idx < 0) {
      return const Failure(
        AppError(
          kind: ErrorKind.notFound,
          message: 'Laporan tidak ditemukan.',
          code: 'P0002',
        ),
      );
    }
    final current = _items[idx];
    final existing = current.fotos.where((p) => p.jenis == kind).toList();
    final maxAllowed = kind == PhotoKind.bukti ? 3 : 2;
    if (existing.length + photos.length > maxAllowed) {
      return Failure(
        AppError(
          kind: ErrorKind.validation,
          message:
              'Maksimal $maxAllowed foto berjenis ${kind.dbValue} per laporan.',
          code: '23514',
        ),
      );
    }
    final now = DateTime.now();
    final startUrutan = existing.isEmpty
        ? 0
        : existing.map((p) => p.urutan).reduce(math.max) + 1;
    final added = [
      for (var i = 0; i < photos.length; i++)
        ReportPhoto(
          id: '$reportId-${kind.dbValue}-${startUrutan + i}',
          reportId: reportId,
          jalurFile:
              photos[i].localPath ?? 'demo/${kind.dbValue}-${startUrutan + i}.jpg',
          jenis: kind,
          urutan: startUrutan + i,
          dibuatPada: now,
        ),
    ];
    final updated = current.copyWith(
      fotos: [...current.fotos, ...added],
      diperbaruiPada: now,
    );
    _items[idx] = updated;
    _emit();
    return Success(updated);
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
    final idx = _items.indexWhere((r) => r.id == reportId);
    if (idx < 0) {
      return const Failure(
        AppError(
          kind: ErrorKind.notFound,
          message: 'Laporan tidak ditemukan.',
          code: 'P0002',
        ),
      );
    }
    final current = _items[idx];
    if (current.status != ReportStatus.menunggu) {
      return const Failure(
        AppError(
          kind: ErrorKind.forbidden,
          code: 'rls_blocked',
          message:
              'Laporan tidak dapat diubah karena statusnya sudah bukan Menunggu.',
        ),
      );
    }
    final nextLat = latitude ?? current.latitude;
    final nextLng = longitude ?? current.longitude;
    if ((latitude != null || longitude != null) &&
        !isInsideSimulationArea(nextLat, nextLng)) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Titik lokasi berada di luar batas wilayah layanan.',
          code: '23514',
        ),
      );
    }
    final updated = current.copyWith(
      kategori: kategori ?? current.kategori,
      deskripsi: cleanDesc,
      alamat: alamat == null
          ? current.alamat
          : alamat.trim().isEmpty
              ? null
              : alamat.trim(),
      latitude: nextLat,
      longitude: nextLng,
      diperbaruiPada: DateTime.now(),
    );
    _items[idx] = updated;
    _emit();
    return Success(updated);
  }

  @override
  Future<Result<Report>> deleteReportPhoto({
    required String reportId,
    required String photoId,
  }) async {
    final idx = _items.indexWhere((r) => r.id == reportId);
    if (idx < 0) {
      return const Failure(
        AppError(
          kind: ErrorKind.notFound,
          message: 'Laporan tidak ditemukan.',
          code: 'P0002',
        ),
      );
    }
    final current = _items[idx];
    if (current.status != ReportStatus.menunggu) {
      return const Failure(
        AppError(
          kind: ErrorKind.forbidden,
          code: 'rls_blocked',
          message:
              'Foto tidak dapat dihapus karena laporan sudah diterima atau ditangani admin.',
        ),
      );
    }
    final photoIdx = current.fotos.indexWhere((p) => p.id == photoId);
    if (photoIdx < 0 || current.fotos[photoIdx].jenis != PhotoKind.bukti) {
      return const Failure(
        AppError(
          kind: ErrorKind.forbidden,
          code: 'rls_blocked',
          message: 'Foto bukti tidak ditemukan atau tidak dapat dihapus.',
        ),
      );
    }
    final updated = current.copyWith(
      fotos: [
        for (final p in current.fotos)
          if (p.id != photoId) p,
      ],
      diperbaruiPada: DateTime.now(),
    );
    _items[idx] = updated;
    _emit();
    return Success(updated);
  }

  @override
  Future<Result<void>> deleteReport(String reportId) async {
    final idx = _items.indexWhere((r) => r.id == reportId);
    if (idx < 0) {
      return const Failure(
        AppError(
          kind: ErrorKind.forbidden,
          code: 'rls_blocked',
          message:
              'Anda tidak memiliki izin untuk menghapus laporan ini atau data tidak ditemukan.',
        ),
      );
    }
    final current = _items[idx];
    if (current.status != ReportStatus.menunggu ||
        current.riwayatStatus.any((e) => e.status != ReportStatus.menunggu)) {
      return const Failure(
        AppError(
          kind: ErrorKind.forbidden,
          code: 'rls_blocked',
          message:
              'Laporan tidak dapat dihapus karena sudah diterima atau ditangani admin.',
        ),
      );
    }
    _items.removeAt(idx);
    _emit();
    return const Success(null);
  }

  @override
  Future<Result<Report>> toggleSupport({
    required String reportId,
    required String wargaId,
  }) async {
    final idx = _items.indexWhere((r) => r.id == reportId);
    if (idx < 0) {
      return const Failure(
        AppError(
          kind: ErrorKind.notFound,
          message: 'Laporan tidak ditemukan.',
          code: 'P0002',
        ),
      );
    }
    final current = _items[idx];
    final nextSupported = !current.didukungOlehSaya;
    final updated = current.copyWith(
      didukungOlehSaya: nextSupported,
      jumlahDukungan: math.max(
        0,
        current.jumlahDukungan + (nextSupported ? 1 : -1),
      ),
    );
    _items[idx] = updated;
    _emit();
    return Success(updated);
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
    final idx = _items.indexWhere((r) => r.id == reportId);
    if (idx < 0) {
      return const Failure(
        AppError(
          kind: ErrorKind.notFound,
          message: 'Laporan tidak ditemukan.',
          code: 'P0002',
        ),
      );
    }

    final current = _items[idx];
    if (!current.status.allowedNextTransitions.contains(nextStatus)) {
      return Failure(
        AppError(
          kind: ErrorKind.validation,
          message:
              'Transisi status tidak sah: ${current.status.label} → ${nextStatus.label}.',
          code: '23514',
        ),
      );
    }

    final cleanNote = catatan?.trim() ?? '';
    if (nextStatus == ReportStatus.ditolak && cleanNote.isEmpty) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Penolakan wajib menyertakan alasan.',
          code: '23514',
        ),
      );
    }

    final effectiveHasilPaths = hasilPhotos.isNotEmpty
        ? [
            for (var i = 0; i < hasilPhotos.length; i++)
              hasilPhotos[i].localPath ?? 'demo/hasil-$i.jpg',
          ]
        : hasilFotoPaths;

    final existingHasilCount =
        current.fotos.where((p) => p.jenis == PhotoKind.hasil).length;
    if (nextStatus == ReportStatus.selesai &&
        existingHasilCount + effectiveHasilPaths.length == 0) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Status Selesai wajib memiliki minimal 1 foto hasil.',
          code: '23514',
        ),
      );
    }

    final now = DateTime.now();
    final updatedPhotos = [
      ...current.fotos,
      for (var i = 0; i < effectiveHasilPaths.length; i++)
        ReportPhoto(
          id: '$reportId-hasil-${existingHasilCount + i}',
          reportId: reportId,
          jalurFile: effectiveHasilPaths[i],
          jenis: PhotoKind.hasil,
          urutan: existingHasilCount + i,
          dibuatPada: now,
        ),
    ];

    final entry = StatusHistoryEntry(
      id: '$reportId-sh-${current.riwayatStatus.length}',
      reportId: reportId,
      status: nextStatus,
      catatan: cleanNote.isEmpty ? null : cleanNote,
      adminId: adminId,
      adminNama: 'Admin Desa Cantilan',
      dibuatPada: now,
    );

    final updated = current.copyWith(
      status: nextStatus,
      diperbaruiPada: now,
      fotos: updatedPhotos,
      riwayatStatus: [...current.riwayatStatus, entry],
    );
    _items[idx] = updated;
    _emit();
    return Success(updated);
  }

  static double _haversineMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadiusM = 6371000.0;
    final dLat = _toRad(lat2 - lat1);
    final dLng = _toRad(lng2 - lng1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_toRad(lat1)) *
            math.cos(_toRad(lat2)) *
            math.pow(math.sin(dLng / 2), 2);
    return earthRadiusM * 2 * math.asin(math.sqrt(a));
  }

  static double _toRad(double deg) => deg * math.pi / 180.0;

  void dispose() => _controller.close();
}

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  if (kDemoMode || !isSupabaseConfigured) {
    final repo = InMemoryReportRepository();
    ref.onDispose(repo.dispose);
    return repo;
  }
  final repo = SupabaseReportRepository.fromClient(supabase);
  ref.onDispose(repo.dispose);
  return repo;
});

final reportsListProvider = StreamProvider<List<Report>>((ref) {
  ref.watch(currentProfileProvider.select((p) => p?.id));
  return ref.watch(reportRepositoryProvider).watchReports();
});

final myReportsProvider = StreamProvider<List<Report>>((ref) {
  final userId = ref.watch(currentProfileProvider.select((p) => p?.id));
  if (userId == null) return Stream.value(const <Report>[]);
  return ref.watch(reportRepositoryProvider).watchMyReports(userId);
});

final reportDetailProvider = StreamProvider.family<Report, String>((ref, id) {
  ref.watch(currentProfileProvider.select((p) => p?.id));
  return ref.watch(reportRepositoryProvider).watchReportDetail(id);
});
