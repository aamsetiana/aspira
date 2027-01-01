// ============================================================================
// ASPIRA — Kontrak Draf Offline (siap dikerjakan @Ers8, Issue #13)
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §5.2, §12
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/enums.dart';

class ReportDraft {
  const ReportDraft({
    required this.id,
    required this.kategori,
    required this.deskripsi,
    required this.latitude,
    required this.longitude,
    required this.dibuatPada,
    this.kategoriLainnya,
    this.alamat,
    this.patokan,
    this.fotoPaths = const [],
  });

  final String id;
  final ReportCategory kategori;
  final String deskripsi;
  final double latitude;
  final double longitude;
  final DateTime dibuatPada;
  final String? kategoriLainnya;
  final String? alamat;
  final String? patokan;
  final List<String> fotoPaths;
}

abstract interface class DraftRepository {
  Future<List<ReportDraft>> listDrafts();
  Future<void> saveDraft(ReportDraft draft);
  Future<void> deleteDraft(String id);
}

class InMemoryDraftRepository implements DraftRepository {
  final List<ReportDraft> _drafts = [];

  @override
  Future<List<ReportDraft>> listDrafts() async => List.unmodifiable(_drafts);

  @override
  Future<void> saveDraft(ReportDraft draft) async {
    _drafts.removeWhere((d) => d.id == draft.id);
    _drafts.insert(0, draft);
  }

  @override
  Future<void> deleteDraft(String id) async {
    _drafts.removeWhere((d) => d.id == id);
  }
}

final draftRepositoryProvider = Provider<DraftRepository>(
  (ref) => InMemoryDraftRepository(),
);
