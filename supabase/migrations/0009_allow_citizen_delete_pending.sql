-- ============================================================================
-- ASPIRA — Izinkan Warga Edit/Hapus Laporan & Aspirasi Sebelum Diterima Admin
-- ----------------------------------------------------------------------------
-- Migrasi: 0009_allow_citizen_delete_pending
-- Menegakkan aturan di level database (RLS + trigger):
--   1. Warga hanya boleh menghapus laporan miliknya sendiri selama status
--      masih `menunggu` dan belum memiliki jejak `status_history` dari admin.
--   2. Warga hanya boleh menghapus aspirasi miliknya sendiri selama status
--      masih `ditinjau`.
--   3. Non-admin yang mengedit aspirasi `ditinjau` hanya boleh mengubah judul
--      & isi (tidak boleh memalsukan `status`, `tanggapan`, atau `pembuat_id`).
-- ============================================================================

drop policy if exists reports_delete_own_pending on reports;
create policy reports_delete_own_pending on reports
  for delete to authenticated
  using (
    pelapor_id = auth.uid()
    and status = 'menunggu'
    and not exists (
      select 1 from public.status_history sh
      where sh.report_id = reports.id
    )
  );

drop policy if exists aspirations_delete_own_pending on aspirations;
create policy aspirations_delete_own_pending on aspirations
  for delete to authenticated
  using (
    pembuat_id = auth.uid()
    and status = 'ditinjau'
  );

create or replace function aspira_guard_aspiration_edit()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if not aspira_is_admin() then
    if new.status is distinct from old.status
       or new.tanggapan is distinct from old.tanggapan
       or new.pembuat_id is distinct from old.pembuat_id then
      raise exception 'Hanya admin yang boleh mengubah status, tanggapan, atau pemilik aspirasi'
        using errcode = '42501';
    end if;
  end if;

  new.diperbarui_pada := now();
  return new;
end;
$$;

drop trigger if exists aspira_aspirations_guard_edit on aspirations;
create trigger aspira_aspirations_guard_edit
  before update on aspirations
  for each row execute function aspira_guard_aspiration_edit();

-- Perketat insert & izinkan hapus foto bukti milik sendiri selama laporan menunggu.
drop policy if exists report_photos_insert on report_photos;
create policy report_photos_insert on report_photos
  for insert to authenticated
  with check (
    aspira_is_admin()
    or (
      jenis = 'bukti'
      and exists (
        select 1 from reports r
        where r.id = report_photos.report_id
          and r.pelapor_id = auth.uid()
          and r.status = 'menunggu'
      )
    )
  );

drop policy if exists report_photos_delete_own_pending on report_photos;
create policy report_photos_delete_own_pending on report_photos
  for delete to authenticated
  using (
    aspira_is_admin()
    or (
      jenis = 'bukti'
      and exists (
        select 1 from reports r
        where r.id = report_photos.report_id
          and r.pelapor_id = auth.uid()
          and r.status = 'menunggu'
      )
    )
  );
