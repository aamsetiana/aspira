-- ============================================================================
-- ASPIRA — Aktifkan Supabase Realtime untuk Laporan & Aspirasi
-- ----------------------------------------------------------------------------
-- Migrasi: 0005_enable_realtime
-- Menambahkan tabel inti ke publication `supabase_realtime` secara idempoten
-- sehingga perubahan dari satu perangkat langsung disiarkan ke perangkat lain
-- tanpa perlu refresh atau muat ulang aplikasi.
--
-- Aman dijalankan di PostgreSQL lokal / CI yang tidak memiliki publication
-- `supabase_realtime`.
-- ============================================================================

do $$
declare
  v_table text;
  v_tables constant text[] := array[
    'reports',
    'report_photos',
    'report_supports',
    'status_history',
    'aspirations',
    'aspiration_supports'
  ];
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    foreach v_table in array v_tables loop
      if not exists (
        select 1
        from pg_publication_tables
        where pubname = 'supabase_realtime'
          and schemaname = 'public'
          and tablename = v_table
      ) then
        execute format(
          'alter publication supabase_realtime add table public.%I',
          v_table
        );
      end if;
    end loop;
  end if;
end;
$$;
