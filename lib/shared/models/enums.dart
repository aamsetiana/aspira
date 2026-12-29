// ============================================================================
// ASPIRA — Enum domain (selaras 1:1 dengan enum PostgreSQL 0001_initial_schema)
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §4, §6.1, §6.3, §7.3
// ============================================================================

import 'package:freezed_annotation/freezed_annotation.dart';

enum UserRole {
  @JsonValue('warga')
  warga,
  @JsonValue('admin')
  admin,
}

extension UserRoleX on UserRole {
  String get dbValue => switch (this) {
    UserRole.warga => 'warga',
    UserRole.admin => 'admin',
  };

  String get label => switch (this) {
    UserRole.warga => 'Warga',
    UserRole.admin => 'Admin',
  };
}

enum ReportStatus {
  @JsonValue('menunggu')
  menunggu,
  @JsonValue('diverifikasi')
  diverifikasi,
  @JsonValue('diproses')
  diproses,
  @JsonValue('selesai')
  selesai,
  @JsonValue('ditolak')
  ditolak,
}

extension ReportStatusX on ReportStatus {
  String get dbValue => switch (this) {
    ReportStatus.menunggu => 'menunggu',
    ReportStatus.diverifikasi => 'diverifikasi',
    ReportStatus.diproses => 'diproses',
    ReportStatus.selesai => 'selesai',
    ReportStatus.ditolak => 'ditolak',
  };

  String get label => switch (this) {
    ReportStatus.menunggu => 'Menunggu',
    ReportStatus.diverifikasi => 'Diverifikasi',
    ReportStatus.diproses => 'Diproses',
    ReportStatus.selesai => 'Selesai',
    ReportStatus.ditolak => 'Ditolak',
  };

  /// Status akhir tidak bisa diubah lagi (RANCANGAN §6.1).
  bool get isFinal => this == ReportStatus.selesai;

  /// Transisi status yang sah (cermin `aspira_guard_report_status` di migrasi 0002).
  List<ReportStatus> get allowedNextTransitions => switch (this) {
    ReportStatus.menunggu => const [
      ReportStatus.diverifikasi,
      ReportStatus.ditolak,
    ],
    ReportStatus.diverifikasi => const [ReportStatus.diproses],
    ReportStatus.diproses => const [ReportStatus.selesai],
    ReportStatus.ditolak => const [ReportStatus.menunggu],
    ReportStatus.selesai => const [],
  };
}

enum ReportCategory {
  @JsonValue('jalan_rusak')
  jalanRusak,
  @JsonValue('lampu_mati')
  lampuMati,
  @JsonValue('sampah')
  sampah,
}

extension ReportCategoryX on ReportCategory {
  String get dbValue => switch (this) {
    ReportCategory.jalanRusak => 'jalan_rusak',
    ReportCategory.lampuMati => 'lampu_mati',
    ReportCategory.sampah => 'sampah',
  };

  String get label => switch (this) {
    ReportCategory.jalanRusak => 'Jalan Rusak',
    ReportCategory.lampuMati => 'Lampu Mati',
    ReportCategory.sampah => 'Sampah',
  };

  String get shortLabel => switch (this) {
    ReportCategory.jalanRusak => 'Jalan',
    ReportCategory.lampuMati => 'Lampu',
    ReportCategory.sampah => 'Sampah',
  };
}

enum PhotoKind {
  @JsonValue('bukti')
  bukti,
  @JsonValue('hasil')
  hasil,
}

extension PhotoKindX on PhotoKind {
  String get dbValue => switch (this) {
    PhotoKind.bukti => 'bukti',
    PhotoKind.hasil => 'hasil',
  };
}

enum AspirationStatus {
  @JsonValue('ditinjau')
  ditinjau,
  @JsonValue('diterima')
  diterima,
  @JsonValue('belum_dapat_dilaksanakan')
  belumDapatDilaksanakan,
}

extension AspirationStatusX on AspirationStatus {
  String get dbValue => switch (this) {
    AspirationStatus.ditinjau => 'ditinjau',
    AspirationStatus.diterima => 'diterima',
    AspirationStatus.belumDapatDilaksanakan => 'belum_dapat_dilaksanakan',
  };

  String get label => switch (this) {
    AspirationStatus.ditinjau => 'Ditinjau',
    AspirationStatus.diterima => 'Diterima',
    AspirationStatus.belumDapatDilaksanakan => 'Belum Dapat Dilaksanakan',
  };
}

enum AspirationSort { terbaru, terpopuler, selesai }

extension AspirationSortX on AspirationSort {
  String get label => switch (this) {
    AspirationSort.terbaru => 'Terbaru',
    AspirationSort.terpopuler => 'Terpopuler',
    AspirationSort.selesai => 'Selesai',
  };
}
