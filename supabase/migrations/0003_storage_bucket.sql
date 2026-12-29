-- ============================================================================
-- ASPIRA — Bucket & Kebijakan RLS Supabase Storage (`report-photos`)
-- ----------------------------------------------------------------------------
-- Migrasi: 0003_storage_bucket
-- Rujukan: RANCANGAN.md §9.3, §10.1, §10.2
--
-- Jalankan setelah 0001_initial_schema.sql dan 0002_rls_and_guards.sql.
-- Jalur objek wajib berbentuk: `<report_id>/<uuid>.jpg`
-- Hanya JPEG, ukuran maks. 512 KiB (target kompresi klien ~300 KB).
-- Metadata EXIF/GPS dihapus di klien sebelum unggah.
-- ============================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'report-photos',
  'report-photos',
  true,
  524288,
  array['image/jpeg']
)
on conflict (id) do update
set
  name = excluded.name,
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- 1. Baca publik untuk foto laporan (telah bebas EXIF/GPS).
drop policy if exists report_photos_storage_select_public on storage.objects;
create policy report_photos_storage_select_public on storage.objects
  for select to anon, authenticated
  using (bucket_id = 'report-photos');

-- 2. Unggah hanya oleh pemilik laporan (ke folder `<report_id>/...`) atau admin.
drop policy if exists report_photos_storage_insert_owner_or_admin on storage.objects;
create policy report_photos_storage_insert_owner_or_admin on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'report-photos'
    and (
      public.aspira_is_admin()
      or exists (
        select 1 from public.reports r
        where r.id::text = (storage.foldername(name))[1]
          and r.pelapor_id = auth.uid()
      )
    )
  );

-- 3. Hapus hanya oleh admin, atau pelapor saat status laporan masih `menunggu`.
drop policy if exists report_photos_storage_delete_owner_pending_or_admin on storage.objects;
create policy report_photos_storage_delete_owner_pending_or_admin on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'report-photos'
    and (
      public.aspira_is_admin()
      or exists (
        select 1 from public.reports r
        where r.id::text = (storage.foldername(name))[1]
          and r.pelapor_id = auth.uid()
          and r.status = 'menunggu'
      )
    )
  );
