// ============================================================================
// ASPIRA — Implementasi AspirationRepository berbasis Supabase
// ----------------------------------------------------------------------------
// Pemilik: @aamsetiana (Issue #3)
// Rujukan: RANCANGAN.md §6.3, §9.2, §10.1
//
// Menegakkan pemeriksaan jumlah baris terpengaruh pada UPDATE/DELETE agar
// blokir senyap RLS tidak terlihat seolah berhasil.
// ============================================================================

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors.dart';
import '../../../core/result.dart';
import '../../../shared/models/models.dart';
import '../../reports/data/supabase_report_repository.dart'
    show maskDisplayName;
import 'aspiration_repository.dart';

abstract interface class AspirationRemoteDataSource {
  String? get currentUserId;

  Future<List<Map<String, Object?>>> fetchAspirations();

  Future<Map<String, Object?>?> fetchAspirationById(String aspirationId);

  Future<Map<String, Object?>> insertAspirationRow(Map<String, Object?> values);

  /// Wajib memakai `.select('id')` untuk mendeteksi blokir senyap RLS.
  Future<List<Map<String, Object?>>> updateAspirationRow(
    String aspirationId,
    Map<String, Object?> values,
  );

  /// Wajib memakai `.select('id')` untuk mendeteksi blokir senyap RLS.
  Future<List<Map<String, Object?>>> deleteAspirationRow(String aspirationId);

  Future<bool> hasUserSupportedAspiration({
    required String aspirationId,
    required String wargaId,
  });

  Future<void> insertAspirationSupport({
    required String aspirationId,
    required String wargaId,
  });

  /// Wajib memakai `.select('id')` untuk mendeteksi blokir senyap RLS.
  Future<List<Map<String, Object?>>> deleteAspirationSupport({
    required String aspirationId,
    required String wargaId,
  });

  /// Riwayat perubahan status aspirasi (fallback kosong jika migrasi belum aktif).
  Future<List<Map<String, Object?>>> fetchAspirationHistories({
    String? aspirationId,
  });

  Stream<void> watchChanges();
}

class SupabaseAspirationRemoteDataSource
    implements AspirationRemoteDataSource {
  SupabaseAspirationRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const String _aspirationSelect = '''
    id, pembuat_id, judul, isi, status, tanggapan, dibuat_pada, diperbarui_pada,
    pembuat:profiles!aspirations_pembuat_id_fkey(nama),
    aspiration_supports(warga_id)
  ''';

  @override
  String? get currentUserId => _client.auth.currentUser?.id;

  @override
  Future<List<Map<String, Object?>>> fetchAspirations() async {
    final rows = await _client
        .from('aspirations')
        .select(_aspirationSelect)
        .order('dibuat_pada', ascending: false);
    return [for (final row in rows) Map<String, Object?>.from(row)];
  }

  @override
  Future<Map<String, Object?>?> fetchAspirationById(String aspirationId) async {
    final row = await _client
        .from('aspirations')
        .select(_aspirationSelect)
        .eq('id', aspirationId)
        .maybeSingle();
    if (row == null) return null;
    return Map<String, Object?>.from(row);
  }

  @override
  Future<Map<String, Object?>> insertAspirationRow(
    Map<String, Object?> values,
  ) async {
    final row = await _client
        .from('aspirations')
        .insert(values)
        .select('id')
        .single();
    return Map<String, Object?>.from(row);
  }

  @override
  Future<List<Map<String, Object?>>> updateAspirationRow(
    String aspirationId,
    Map<String, Object?> values,
  ) async {
    final rows = await _client
        .from('aspirations')
        .update(values)
        .eq('id', aspirationId)
        .select('id');
    return [for (final row in rows) Map<String, Object?>.from(row)];
  }

  @override
  Future<List<Map<String, Object?>>> deleteAspirationRow(
    String aspirationId,
  ) async {
    final rows = await _client
        .from('aspirations')
        .delete()
        .eq('id', aspirationId)
        .select('id');
    return [for (final row in rows) Map<String, Object?>.from(row)];
  }

  @override
  Future<bool> hasUserSupportedAspiration({
    required String aspirationId,
    required String wargaId,
  }) async {
    final row = await _client
        .from('aspiration_supports')
        .select('id')
        .eq('aspiration_id', aspirationId)
        .eq('warga_id', wargaId)
        .maybeSingle();
    return row != null;
  }

  @override
  Future<void> insertAspirationSupport({
    required String aspirationId,
    required String wargaId,
  }) async {
    await _client.from('aspiration_supports').insert({
      'aspiration_id': aspirationId,
      'warga_id': wargaId,
    });
  }

  @override
  Future<List<Map<String, Object?>>> deleteAspirationSupport({
    required String aspirationId,
    required String wargaId,
  }) async {
    final rows = await _client
        .from('aspiration_supports')
        .delete()
        .eq('aspiration_id', aspirationId)
        .eq('warga_id', wargaId)
        .select('id');
    return [for (final row in rows) Map<String, Object?>.from(row)];
  }

  @override
  Future<List<Map<String, Object?>>> fetchAspirationHistories({
    String? aspirationId,
  }) async {
    try {
      var query = _client
          .from('aspiration_status_history')
          .select('id, aspiration_id, status, catatan, admin_id, dibuat_pada');
      if (aspirationId != null) {
        query = query.eq('aspiration_id', aspirationId);
      }
      final rows = await query.order('dibuat_pada', ascending: true);
      return [for (final row in rows) Map<String, Object?>.from(row)];
    } catch (_) {
      return const [];
    }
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
              .channel('aspira-aspirations-${const Uuid().v4()}')
              .onPostgresChanges(
                event: PostgresChangeEvent.all,
                schema: 'public',
                table: 'aspirations',
                callback: notify,
              )
              .onPostgresChanges(
                event: PostgresChangeEvent.all,
                schema: 'public',
                table: 'aspiration_supports',
                callback: notify,
              )
              .onPostgresChanges(
                event: PostgresChangeEvent.all,
                schema: 'public',
                table: 'aspiration_status_history',
                callback: notify,
              )
              .subscribe();
        } catch (_) {
          // Realtime bersifat best-effort.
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

class SupabaseAspirationRepository implements AspirationRepository {
  SupabaseAspirationRepository(this._remote) {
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

  factory SupabaseAspirationRepository.fromClient(SupabaseClient client) {
    return SupabaseAspirationRepository(
      SupabaseAspirationRemoteDataSource(client),
    );
  }

  final AspirationRemoteDataSource _remote;
  late final StreamController<void> _refreshController;
  StreamSubscription<void>? _remoteSub;

  void _notifyChanged() {
    if (!_refreshController.isClosed) _refreshController.add(null);
  }

  Aspiration _mapAspirationRow(
    Map<String, Object?> row, {
    List<Map<String, Object?>> historyRows = const [],
  }) {
    final pembuatObj = row['pembuat'];
    final pembuatNama =
        pembuatObj is Map ? pembuatObj['nama'] as String? : null;

    final currentUid = _remote.currentUserId;
    final rawSupports = row['aspiration_supports'];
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

    final sortedHistory = [
      for (final h in historyRows) AspirationStatusHistoryEntry.fromJson(h),
    ]..sort((a, b) => a.dibuatPada.compareTo(b.dibuatPada));

    return Aspiration.fromJson({
      'id': row['id'],
      'pembuat_id': row['pembuat_id'],
      'judul': row['judul'],
      'isi': row['isi'],
      'status': row['status'],
      'tanggapan': row['tanggapan'],
      'dibuat_pada': row['dibuat_pada'],
      'diperbarui_pada': row['diperbarui_pada'],
      'pembuatDisamarkan': maskDisplayName(pembuatNama),
      'jumlahDukungan': jumlahDukungan,
      'didukungOlehSaya': didukungOlehSaya,
    }).copyWith(riwayatStatus: sortedHistory);
  }

  List<Aspiration> _sort(List<Aspiration> items, AspirationSort sort) {
    final list = [...items];
    switch (sort) {
      case AspirationSort.terbaru:
        list.sort((a, b) => b.dibuatPada.compareTo(a.dibuatPada));
      case AspirationSort.terpopuler:
        list.sort((a, b) {
          final byVotes = b.jumlahDukungan.compareTo(a.jumlahDukungan);
          if (byVotes != 0) return byVotes;
          return b.dibuatPada.compareTo(a.dibuatPada);
        });
      case AspirationSort.selesai:
        return list
            .where((a) => a.status == AspirationStatus.selesai)
            .toList()
          ..sort((a, b) => b.diperbaruiPada.compareTo(a.diperbaruiPada));
    }
    return list;
  }

  Future<List<Aspiration>> _fetchSorted(AspirationSort sort) async {
    final rows = await _remote.fetchAspirations();
    final histories = await _remote.fetchAspirationHistories();
    final grouped = <String, List<Map<String, Object?>>>{};
    for (final h in histories) {
      final id = h['aspiration_id'] as String?;
      if (id == null) continue;
      (grouped[id] ??= []).add(h);
    }
    final mapped = [
      for (final row in rows)
        _mapAspirationRow(
          row,
          historyRows: grouped[row['id'] as String?] ?? const [],
        ),
    ];
    return _sort(mapped, sort);
  }

  Future<Result<Aspiration>> _fetchOne(String aspirationId) async {
    final row = await _remote.fetchAspirationById(aspirationId);
    if (row == null) {
      return const Failure(
        AppError(
          kind: ErrorKind.notFound,
          message: 'Aspirasi tidak ditemukan.',
          code: 'P0002',
        ),
      );
    }
    final histories = await _remote.fetchAspirationHistories(
      aspirationId: aspirationId,
    );
    return Success(_mapAspirationRow(row, historyRows: histories));
  }

  @override
  Stream<List<Aspiration>> watchAspirations({
    AspirationSort sort = AspirationSort.terbaru,
  }) async* {
    yield await _fetchSorted(sort);
    await for (final _ in _refreshController.stream) {
      try {
        yield await _fetchSorted(sort);
      } catch (_) {
        // Pertahankan stream tetap hidup saat refresh sementara gagal.
      }
    }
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
    if (judul.length > 150) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Judul usulan maksimal 150 karakter.',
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
    if (isi.length > 2000) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Rincian usulan maksimal 2000 karakter.',
          code: '23514',
        ),
      );
    }

    try {
      final inserted = await _remote.insertAspirationRow({
        'pembuat_id': pembuatId,
        'judul': judul,
        'isi': isi,
      });
      _notifyChanged();
      return await _fetchOne(inserted['id'] as String);
    } catch (error) {
      return Failure(mapError(error));
    }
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
    if (cleanJudul.length > 150) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Judul usulan maksimal 150 karakter.',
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
    if (cleanIsi.length > 2000) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Rincian usulan maksimal 2000 karakter.',
          code: '23514',
        ),
      );
    }

    try {
      final updatedRows = await _remote.updateAspirationRow(aspirationId, {
        'judul': cleanJudul,
        'isi': cleanIsi,
        'diperbarui_pada': DateTime.now().toUtc().toIso8601String(),
      });
      if (updatedRows.isEmpty) {
        return const Failure(
          AppError(
            kind: ErrorKind.forbidden,
            code: 'rls_blocked',
            message:
                'Aspirasi tidak dapat diubah karena bukan milik Anda atau sudah ditanggapi admin.',
          ),
        );
      }
      _notifyChanged();
      return await _fetchOne(aspirationId);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Future<Result<void>> deleteAspiration(String aspirationId) async {
    try {
      final deletedRows = await _remote.deleteAspirationRow(aspirationId);
      if (deletedRows.isEmpty) {
        return const Failure(
          AppError(
            kind: ErrorKind.forbidden,
            code: 'rls_blocked',
            message:
                'Aspirasi tidak dapat dihapus karena bukan milik Anda atau sudah ditanggapi admin.',
          ),
        );
      }
      _notifyChanged();
      return const Success(null);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Future<Result<Aspiration>> toggleSupport({
    required String aspirationId,
    required String wargaId,
  }) async {
    try {
      final alreadySupported = await _remote.hasUserSupportedAspiration(
        aspirationId: aspirationId,
        wargaId: wargaId,
      );
      if (alreadySupported) {
        final deleted = await _remote.deleteAspirationSupport(
          aspirationId: aspirationId,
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
        try {
          await _remote.insertAspirationSupport(
            aspirationId: aspirationId,
            wargaId: wargaId,
          );
        } on PostgrestException catch (error) {
          // Idempoten terhadap kondisi balapan dukungan ganda (unique violation).
          if (error.code != '23505') rethrow;
        }
      }
      _notifyChanged();
      return await _fetchOne(aspirationId);
    } catch (error) {
      return Failure(mapError(error));
    }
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

    try {
      final currentRow = await _remote.fetchAspirationById(aspirationId);
      if (currentRow == null) {
        return const Failure(
          AppError(
            kind: ErrorKind.notFound,
            message: 'Aspirasi tidak ditemukan.',
            code: 'P0002',
          ),
        );
      }
      final current = _mapAspirationRow(currentRow);
      if (current.status.isFinal) {
        return const Failure(
          AppError(
            kind: ErrorKind.validation,
            code: '23514',
            message:
                'Status Selesai bersifat final dan tidak dapat diubah lagi.',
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

      final updatedRows = await _remote.updateAspirationRow(aspirationId, {
        'status': status.dbValue,
        'tanggapan': cleanTanggapan.isEmpty ? null : cleanTanggapan,
        'diperbarui_pada': DateTime.now().toUtc().toIso8601String(),
      });
      if (updatedRows.isEmpty) {
        return const Failure(
          AppError(
            kind: ErrorKind.forbidden,
            code: 'rls_blocked',
            message:
                'Anda tidak memiliki izin untuk menanggapi aspirasi ini atau data tidak ditemukan.',
          ),
        );
      }
      _notifyChanged();
      return await _fetchOne(aspirationId);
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
