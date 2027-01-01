// ============================================================================
// ASPIRA — Kontrak AspirationRepository & Stub Demo In-Memory
// ----------------------------------------------------------------------------
// Implementasi Supabase live: `supabase_aspiration_repository.dart` (@aamsetiana, Issue #3)
// Dipakai oleh: Aspirasi Warga (#8) & Kelola Aspirasi Admin (#11).
// ============================================================================

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../../../core/result.dart';
import '../../../core/supabase.dart';
import '../../../shared/models/models.dart';
import '../../auth/data/auth_repository.dart';
import 'supabase_aspiration_repository.dart';

abstract interface class AspirationRepository {
  Stream<List<Aspiration>> watchAspirations({
    AspirationSort sort = AspirationSort.terbaru,
  });

  Future<Result<Aspiration>> createAspiration(
    CreateAspirationInput input, {
    required String pembuatId,
  });

  /// Memperbarui judul/isi aspirasi milik sendiri (hanya saat status `Ditinjau`).
  Future<Result<Aspiration>> updateMyAspiration({
    required String aspirationId,
    required String judul,
    required String isi,
  });

  /// Menghapus aspirasi milik sendiri (hanya saat status `Ditinjau`).
  Future<Result<void>> deleteAspiration(String aspirationId);

  Future<Result<Aspiration>> toggleSupport({
    required String aspirationId,
    required String wargaId,
  });

  Future<Result<Aspiration>> respondAspiration({
    required String aspirationId,
    required AspirationStatus status,
    required String tanggapan,
  });
}

class InMemoryAspirationRepository implements AspirationRepository {
  InMemoryAspirationRepository() : _items = _seedAspirations() {
    _controller = StreamController<List<Aspiration>>.broadcast(
      onListen: () => _controller.add(List.unmodifiable(_items)),
    );
  }

  late final StreamController<List<Aspiration>> _controller;
  final List<Aspiration> _items;
  int _nextId = 4;

  static List<Aspiration> _seedAspirations() {
    final now = DateTime(2026, 12, 20, 9, 0);
    return [
      Aspiration(
        id: 'asp-1',
        pembuatId: 'demo-warga-2',
        pembuatDisamarkan: 'Rina K.',
        judul: 'Perbaikan trotoar depan SDN',
        isi: 'Trotoar sepanjang 120 m di depan sekolah berlubang saat hujan sehingga berisiko bagi siswa.',
        status: AspirationStatus.diterima,
        tanggapan: 'Sudah masuk jadwal perbaikan bersama tim teknis desa minggu depan.',
        dibuatPada: now.subtract(const Duration(days: 5)),
        diperbaruiPada: now.subtract(const Duration(days: 1)),
        jumlahDukungan: 184,
        riwayatStatus: [
          AspirationStatusHistoryEntry(
            id: 'ash-seed-1',
            aspirationId: 'asp-1',
            status: AspirationStatus.diterima,
            catatan:
                'Sudah masuk jadwal perbaikan bersama tim teknis desa minggu depan.',
            adminId: 'demo-admin-1',
            dibuatPada: now.subtract(const Duration(days: 1)),
          ),
        ],
      ),
      Aspiration(
        id: 'asp-2',
        pembuatId: 'demo-warga-1',
        pembuatDisamarkan: 'Sari W.',
        judul: 'Pengadaan tempat sampah pilah RW 04',
        isi: 'Usulan penyediaan 3 titik tempat sampah organik dan anorganik di jalan utama RW 04.',
        status: AspirationStatus.ditinjau,
        dibuatPada: now.subtract(const Duration(days: 1)),
        diperbaruiPada: now.subtract(const Duration(days: 1)),
        jumlahDukungan: 52,
      ),
      Aspiration(
        id: 'asp-3',
        pembuatId: 'demo-warga-3',
        pembuatDisamarkan: 'Agus S.',
        judul: 'Pemasangan cermin cembung di pertigaan gang',
        isi: 'Pandangan kendaraan dari arah timur tertutup tembok sehingga rawan bersenggolan.',
        status: AspirationStatus.belumDapatDilaksanakan,
        tanggapan: 'Menunggu alokasi anggaran triwulan berikutnya.',
        dibuatPada: now.subtract(const Duration(days: 10)),
        diperbaruiPada: now.subtract(const Duration(days: 4)),
        jumlahDukungan: 19,
        riwayatStatus: [
          AspirationStatusHistoryEntry(
            id: 'ash-seed-2',
            aspirationId: 'asp-3',
            status: AspirationStatus.belumDapatDilaksanakan,
            catatan: 'Menunggu alokasi anggaran triwulan berikutnya.',
            adminId: 'demo-admin-1',
            dibuatPada: now.subtract(const Duration(days: 4)),
          ),
        ],
      ),
      Aspiration(
        id: 'asp-4',
        pembuatId: 'demo-warga-4',
        pembuatDisamarkan: 'Dedi H.',
        judul: 'Pembangunan taman baca RT 02',
        isi: 'Pemanfaatan sudut balai warga untuk rak buku anak dan meja belajar sore.',
        status: AspirationStatus.selesai,
        tanggapan:
            'Taman baca RT 02 resmi dibuka dengan 240 buku sumbangan warga.',
        dibuatPada: now.subtract(const Duration(days: 14)),
        diperbaruiPada: now.subtract(const Duration(days: 2)),
        jumlahDukungan: 96,
        riwayatStatus: [
          AspirationStatusHistoryEntry(
            id: 'ash-seed-3',
            aspirationId: 'asp-4',
            status: AspirationStatus.diterima,
            catatan: 'Disetujui dalam rapat musrenbang desa.',
            adminId: 'demo-admin-1',
            dibuatPada: now.subtract(const Duration(days: 10)),
          ),
          AspirationStatusHistoryEntry(
            id: 'ash-seed-4',
            aspirationId: 'asp-4',
            status: AspirationStatus.diproses,
            catatan: 'Perakitan rak buku dan penataan sudut baca sedang berjalan.',
            adminId: 'demo-admin-1',
            dibuatPada: now.subtract(const Duration(days: 6)),
          ),
          AspirationStatusHistoryEntry(
            id: 'ash-seed-5',
            aspirationId: 'asp-4',
            status: AspirationStatus.selesai,
            catatan:
                'Taman baca RT 02 resmi dibuka dengan 240 buku sumbangan warga.',
            adminId: 'demo-admin-1',
            dibuatPada: now.subtract(const Duration(days: 2)),
          ),
        ],
      ),
    ];
  }

  List<Aspiration> _sorted(AspirationSort sort) {
    final list = [..._items];
    switch (sort) {
      case AspirationSort.terbaru:
        list.sort((a, b) => b.dibuatPada.compareTo(a.dibuatPada));
      case AspirationSort.terpopuler:
        list.sort((a, b) => b.jumlahDukungan.compareTo(a.jumlahDukungan));
      case AspirationSort.selesai:
        return list
            .where((a) => a.status == AspirationStatus.selesai)
            .toList()
          ..sort((a, b) => b.diperbaruiPada.compareTo(a.diperbaruiPada));
    }
    return list;
  }

  void _emit() => _controller.add(List.unmodifiable(_items));

  @override
  Stream<List<Aspiration>> watchAspirations({
    AspirationSort sort = AspirationSort.terbaru,
  }) async* {
    yield _sorted(sort);
    yield* _controller.stream.map((_) => _sorted(sort));
  }

  @override
  Future<Result<Aspiration>> createAspiration(
    CreateAspirationInput input, {
    required String pembuatId,
  }) async {
    final judul = input.judul.trim();
    final isi = input.isi.trim();
    if (judul.length < 5) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Judul usulan minimal 5 karakter.',
          code: '23514',
        ),
      );
    }
    if (isi.length < 10) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Rincian usulan minimal 10 karakter.',
          code: '23514',
        ),
      );
    }
    final now = DateTime.now();
    final created = Aspiration(
      id: 'asp-$_nextId',
      pembuatId: pembuatId,
      pembuatDisamarkan: 'Warga',
      judul: judul,
      isi: isi,
      dibuatPada: now,
      diperbaruiPada: now,
    );
    _nextId++;
    _items.insert(0, created);
    _emit();
    return Success(created);
  }

  @override
  Future<Result<Aspiration>> updateMyAspiration({
    required String aspirationId,
    required String judul,
    required String isi,
  }) async {
    final cleanJudul = judul.trim();
    final cleanIsi = isi.trim();
    if (cleanJudul.length < 5) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Judul usulan minimal 5 karakter.',
          code: '23514',
        ),
      );
    }
    if (cleanIsi.length < 10) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Rincian usulan minimal 10 karakter.',
          code: '23514',
        ),
      );
    }
    final idx = _items.indexWhere((a) => a.id == aspirationId);
    if (idx < 0) {
      return const Failure(
        AppError(
          kind: ErrorKind.notFound,
          message: 'Aspirasi tidak ditemukan.',
          code: 'P0002',
        ),
      );
    }
    final current = _items[idx];
    if (current.status != AspirationStatus.ditinjau) {
      return const Failure(
        AppError(
          kind: ErrorKind.forbidden,
          code: 'rls_blocked',
          message:
              'Aspirasi tidak dapat diubah karena sudah ditanggapi admin.',
        ),
      );
    }
    final updated = current.copyWith(
      judul: cleanJudul,
      isi: cleanIsi,
      diperbaruiPada: DateTime.now(),
    );
    _items[idx] = updated;
    _emit();
    return Success(updated);
  }

  @override
  Future<Result<void>> deleteAspiration(String aspirationId) async {
    final idx = _items.indexWhere((a) => a.id == aspirationId);
    if (idx < 0) {
      return const Failure(
        AppError(
          kind: ErrorKind.forbidden,
          code: 'rls_blocked',
          message:
              'Aspirasi tidak dapat dihapus karena bukan milik Anda atau tidak ditemukan.',
        ),
      );
    }
    final current = _items[idx];
    if (current.status != AspirationStatus.ditinjau ||
        current.riwayatStatus.isNotEmpty) {
      return const Failure(
        AppError(
          kind: ErrorKind.forbidden,
          code: 'rls_blocked',
          message:
              'Aspirasi tidak dapat dihapus karena sudah ditanggapi admin.',
        ),
      );
    }
    _items.removeAt(idx);
    _emit();
    return const Success(null);
  }

  @override
  Future<Result<Aspiration>> toggleSupport({
    required String aspirationId,
    required String wargaId,
  }) async {
    final idx = _items.indexWhere((a) => a.id == aspirationId);
    if (idx < 0) {
      return const Failure(
        AppError(
          kind: ErrorKind.notFound,
          message: 'Aspirasi tidak ditemukan.',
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
  Future<Result<Aspiration>> respondAspiration({
    required String aspirationId,
    required AspirationStatus status,
    required String tanggapan,
  }) async {
    final cleanTanggapan = tanggapan.trim();
    if (cleanTanggapan.length > 2000) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Tanggapan resmi maksimal 2000 karakter.',
          code: '23514',
        ),
      );
    }
    if (status != AspirationStatus.ditinjau && cleanTanggapan.isEmpty) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          code: 'empty_response',
          message: 'Tanggapan resmi admin wajib diisi untuk status ini.',
        ),
      );
    }
    final idx = _items.indexWhere((a) => a.id == aspirationId);
    if (idx < 0) {
      return const Failure(
        AppError(
          kind: ErrorKind.notFound,
          message: 'Aspirasi tidak ditemukan.',
          code: 'P0002',
        ),
      );
    }
    final current = _items[idx];
    if (current.status.isFinal) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          code: '23514',
          message: 'Status Selesai bersifat final dan tidak dapat diubah lagi.',
        ),
      );
    }
    if (status != current.status &&
        !current.status.allowedNextTransitions.contains(status)) {
      final options = current.status.allowedNextTransitions
          .map((s) => s.label)
          .join(' atau ');
      return Failure(
        AppError(
          kind: ErrorKind.validation,
          code: '23514',
          message:
              'Perubahan status aspirasi harus bertahap: '
              '${current.status.label} → $options.',
        ),
      );
    }

    final now = DateTime.now();
    final updatedHistory = status != current.status
        ? [
            ...current.riwayatStatus,
            AspirationStatusHistoryEntry(
              id: 'ash-${now.microsecondsSinceEpoch}-${current.riwayatStatus.length}',
              aspirationId: current.id,
              status: status,
              catatan: cleanTanggapan.isEmpty ? null : cleanTanggapan,
              adminId: 'demo-admin-1',
              dibuatPada: now,
            ),
          ]
        : current.riwayatStatus;

    final updated = current.copyWith(
      status: status,
      tanggapan: cleanTanggapan.isEmpty ? null : cleanTanggapan,
      diperbaruiPada: now,
      riwayatStatus: updatedHistory,
    );
    _items[idx] = updated;
    _emit();
    return Success(updated);
  }

  void dispose() => _controller.close();
}

final aspirationRepositoryProvider = Provider<AspirationRepository>((ref) {
  if (kDemoMode || !isSupabaseConfigured) {
    final repo = InMemoryAspirationRepository();
    ref.onDispose(repo.dispose);
    return repo;
  }
  final repo = SupabaseAspirationRepository.fromClient(supabase);
  ref.onDispose(repo.dispose);
  return repo;
});

final aspirationsListProvider =
    StreamProvider.family<List<Aspiration>, AspirationSort>((ref, sort) {
  ref.watch(currentProfileProvider.select((p) => p?.id));
  return ref.watch(aspirationRepositoryProvider).watchAspirations(sort: sort);
});
