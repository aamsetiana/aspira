-- ============================================================================
-- ASPIRA — Izinkan Lokasi GPS Real-Time di Mana Pun (WGS-84)
-- ----------------------------------------------------------------------------
-- Migrasi: 0006_allow_realtime_gps_location
-- Memperbarui `aspira_area_bounds()` agar menerima koordinat GPS rill yang
-- sah di seluruh bumi (-90..90, -180..180) tanpa mengunci laporan pada kotak
-- simulasi Desa Cantilan, sambil tetap menolak koordinat tidak valid / NaN.
-- ============================================================================

create or replace function aspira_area_bounds()
returns table (
  min_lat double precision,
  max_lat double precision,
  min_lng double precision,
  max_lng double precision
)
language sql
immutable
as $$
  select -90.0::double precision,
         90.0::double precision,
         -180.0::double precision,
         180.0::double precision;
$$;

comment on function aspira_area_bounds() is
  'Batas koordinat bumi WGS-84 yang sah untuk mendukung lokasi GPS real-time.';
