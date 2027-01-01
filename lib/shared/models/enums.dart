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

  /// Urutan tahap pada alur 4 langkah (`-1` untuk cabang `Ditolak`).
  int get stageIndex => switch (this) {
    ReportStatus.menunggu => 0,
    ReportStatus.diverifikasi => 1,
    ReportStatus.diproses => 2,
    ReportStatus.selesai => 3,
    ReportStatus.ditolak => -1,
  };

  /// Panduan singkat aksi ketika petugas memilih status ini.
  String get nextStageGuidance => switch (this) {
    ReportStatus.menunggu => 'Buka kembali untuk ditinjau ulang',
    ReportStatus.diverifikasi => 'Terima & jadwalkan penanganan',
    ReportStatus.diproses => 'Tandai sedang dikerjakan petugas',
    ReportStatus.selesai => 'Tuntaskan dengan foto hasil',
    ReportStatus.ditolak => 'Tolak laporan disertai alasan',
  };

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
  @JsonValue('drainase')
  drainase,
  @JsonValue('fasilitas_umum')
  fasilitasUmum,
  @JsonValue('lainnya')
  lainnya,
}

extension ReportCategoryX on ReportCategory {
  String get dbValue => switch (this) {
    ReportCategory.jalanRusak => 'jalan_rusak',
    ReportCategory.lampuMati => 'lampu_mati',
    ReportCategory.sampah => 'sampah',
    ReportCategory.drainase => 'drainase',
    ReportCategory.fasilitasUmum => 'fasilitas_umum',
    ReportCategory.lainnya => 'lainnya',
  };

  String get label => switch (this) {
    ReportCategory.jalanRusak => 'Jalan Rusak',
    ReportCategory.lampuMati => 'Lampu Mati',
    ReportCategory.sampah => 'Sampah',
    ReportCategory.drainase => 'Saluran & Drainase',
    ReportCategory.fasilitasUmum => 'Fasilitas Umum',
    ReportCategory.lainnya => 'Lainnya',
  };

  String get shortLabel => switch (this) {
    ReportCategory.jalanRusak => 'Jalan',
    ReportCategory.lampuMati => 'Lampu',
    ReportCategory.sampah => 'Sampah',
    ReportCategory.drainase => 'Drainase',
    ReportCategory.fasilitasUmum => 'Fasilitas',
    ReportCategory.lainnya => 'Lainnya',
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
  @JsonValue('diproses')
  diproses,
  @JsonValue('selesai')
  selesai,
  @JsonValue('belum_dapat_dilaksanakan')
  belumDapatDilaksanakan,
}

extension AspirationStatusX on AspirationStatus {
  String get dbValue => switch (this) {
    AspirationStatus.ditinjau => 'ditinjau',
    AspirationStatus.diterima => 'diterima',
    AspirationStatus.diproses => 'diproses',
    AspirationStatus.selesai => 'selesai',
    AspirationStatus.belumDapatDilaksanakan => 'belum_dapat_dilaksanakan',
  };

  String get label => switch (this) {
    AspirationStatus.ditinjau => 'Ditinjau',
    AspirationStatus.diterima => 'Diterima',
    AspirationStatus.diproses => 'Diproses',
    AspirationStatus.selesai => 'Selesai',
    AspirationStatus.belumDapatDilaksanakan => 'Belum Dapat Dilaksanakan',
  };

  /// Status akhir aspirasi tidak dapat diubah lagi (migrasi 0010).
  bool get isFinal => this == AspirationStatus.selesai;

  /// Urutan tahap pada alur 4 langkah (`-1` untuk cabang `Belum Dapat Dilaksanakan`).
  int get stageIndex => switch (this) {
    AspirationStatus.ditinjau => 0,
    AspirationStatus.diterima => 1,
    AspirationStatus.diproses => 2,
    AspirationStatus.selesai => 3,
    AspirationStatus.belumDapatDilaksanakan => -1,
  };

  /// Transisi status bertahap yang sah (cermin `aspira_guard_aspiration_status` di migrasi 0010).
  List<AspirationStatus> get allowedNextTransitions => switch (this) {
    AspirationStatus.ditinjau => const [
      AspirationStatus.diterima,
      AspirationStatus.belumDapatDilaksanakan,
    ],
    AspirationStatus.diterima => const [AspirationStatus.diproses],
    AspirationStatus.diproses => const [AspirationStatus.selesai],
    AspirationStatus.belumDapatDilaksanakan => const [
      AspirationStatus.ditinjau,
    ],
    AspirationStatus.selesai => const [],
  };

  /// Panduan singkat aksi ketika petugas memilih tahap aspirasi ini.
  String get nextStageGuidance => switch (this) {
    AspirationStatus.ditinjau => 'Buka kembali untuk evaluasi ulang',
    AspirationStatus.diterima => 'Setujui usulan & jadwalkan tindak lanjut',
    AspirationStatus.diproses => 'Tandai usulan sedang dilaksanakan',
    AspirationStatus.selesai => 'Tuntaskan usulan dengan ringkasan hasil',
    AspirationStatus.belumDapatDilaksanakan =>
      'Tunda sementara disertai alasan jelas',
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
