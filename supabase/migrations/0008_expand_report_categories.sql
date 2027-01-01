-- ============================================================================
-- ASPIRA — Perluas Kategori Pengaduan Warga
-- ----------------------------------------------------------------------------
-- Migrasi: 0008_expand_report_categories
-- Menambahkan kategori `drainase`, `fasilitas_umum`, dan `lainnya` pada enum
-- `report_category` agar pengaduan tidak terbatas pada jalan rusak, lampu mati,
-- dan sampah.
--
-- Catatan: ALTER TYPE ... ADD VALUE dijalankan terpisah tanpa blok transaksi.
-- ============================================================================

alter type report_category add value if not exists 'drainase';
alter type report_category add value if not exists 'fasilitas_umum';
alter type report_category add value if not exists 'lainnya';
