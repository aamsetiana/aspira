// ============================================================================
// ASPIRA — Model Report (tabel `reports` + hasil RPC `aspira_reports_nearby`)
// ============================================================================

import 'package:freezed_annotation/freezed_annotation.dart';

import 'enums.dart';
import 'report_photo.dart';
import 'status_history_entry.dart';

part 'report.freezed.dart';
part 'report.g.dart';

@freezed
abstract class Report with _$Report {
  const factory Report({
    required String id,
    @JsonKey(name: 'pelapor_id') required String pelaporId,
    required ReportCategory kategori,
    required String deskripsi,
    required double latitude,
    required double longitude,
    String? alamat,
    @Default(ReportStatus.menunggu) ReportStatus status,
    @JsonKey(name: 'dibuat_pada') required DateTime dibuatPada,
    @JsonKey(name: 'diperbarui_pada') required DateTime diperbaruiPada,
    String? kode,
    String? pelaporDisamarkan,
    @Default(0) int jumlahDukungan,
    @Default(false) bool didukungOlehSaya,
    @Default(<ReportPhoto>[]) List<ReportPhoto> fotos,
    @Default(<StatusHistoryEntry>[]) List<StatusHistoryEntry> riwayatStatus,
  }) = _Report;

  factory Report.fromJson(Map<String, Object?> json) => _$ReportFromJson(json);
}

/// Hasil RPC `aspira_reports_nearby` untuk saran laporan serupa radius 50 m.
@freezed
abstract class NearbyReport with _$NearbyReport {
  const factory NearbyReport({
    required String id,
    required ReportCategory kategori,
    required String deskripsi,
    required ReportStatus status,
    required double latitude,
    required double longitude,
    @JsonKey(name: 'jarak_m') required double jarakM,
    @JsonKey(name: 'jumlah_dukungan') @Default(0) int jumlahDukungan,
  }) = _NearbyReport;

  factory NearbyReport.fromJson(Map<String, Object?> json) =>
      _$NearbyReportFromJson(json);
}

/// Menyusun teks deskripsi laporan lengkap secara seragam di klien & repositori.
String formatReportDescription({
  required String deskripsi,
  String? kategoriLainnya,
  String? patokan,
}) {
  final desc = deskripsi.trim();
  final custom = kategoriLainnya?.trim() ?? '';
  final pat = patokan?.trim() ?? '';

  final parts = <String>[
    if (custom.isNotEmpty) 'Jenis masalah: $custom',
    desc,
    if (pat.isNotEmpty) 'Patokan: $pat',
  ];
  return parts.where((p) => p.isNotEmpty).join('\n');
}

/// Payload pembuatan laporan baru dari formulir 5 langkah.
class CreateReportInput {
  const CreateReportInput({
    required this.kategori,
    required this.deskripsi,
    required this.latitude,
    required this.longitude,
    this.kategoriLainnya,
    this.alamat,
    this.patokan,
    this.fotoPaths = const [],
  });

  final ReportCategory kategori;
  final String deskripsi;
  final double latitude;
  final double longitude;
  final String? kategoriLainnya;
  final String? alamat;
  final String? patokan;
  final List<String> fotoPaths;
}
