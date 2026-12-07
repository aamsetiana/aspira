-- ============================================================================
-- ASPIRA — Keamanan: RLS, trigger, dan penjagaan integritas
-- ----------------------------------------------------------------------------
-- Migrasi: 0002_rls_and_guards
-- Rujukan: RANCANGAN.md §10 (Keamanan)
--
-- PRINSIP
-- UI hanya menyembunyikan tombol. Database yang menolak. Setiap aturan di
-- sini harus tetap benar walau aplikasi Flutter dimanipulasi sepenuhnya.
--
-- TIGA ATURAN YANG PALING MUDAH SALAH (RANCANGAN §10.1)
--   1. Warga tidak boleh menulis status_history sama sekali.
--   2. Warga tidak boleh mengubah profiles.peran.
--   3. Perubahan status wajib menulis status_history dalam transaksi yang sama.
-- ============================================================================

-- ============================================================================
-- Fungsi bantu: apakah pengguna saat ini admin?
-- ----------------------------------------------------------------------------
-- security definer agar bisa membaca profiles tanpa terperangkap RLS
-- (kalau tidak, kebijakan pada profiles akan rekursif).
-- ============================================================================

create or replace function aspira_is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from profiles p
    where p.id = auth.uid() and p.peran = 'admin'
  );
$$;

revoke all on function aspira_is_admin() from public;
grant execute on function aspira_is_admin() to authenticated;

comment on function aspira_is_admin() is
  'True bila auth.uid() berperan admin. security definer untuk menghindari rekursi RLS.';

-- ============================================================================
-- Trigger: buat profil otomatis saat pengguna mendaftar
-- ----------------------------------------------------------------------------
-- Peran SELALU 'warga'. Tidak ada jalur bagi pengguna untuk memilih peran
-- saat mendaftar (RANCANGAN §4, §10.2).
-- ============================================================================

create or replace function aspira_handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_nama text;
begin
  -- Urutan sumber nama: metadata 'nama' → bagian lokal email → fallback.
  -- Hasilnya WAJIB memenuhi constraint 2..80 karakter. Email seperti
  -- "x@y.com" menghasilkan bagian lokal 1 karakter, jadi harus di-fallback
  -- agar pendaftaran tidak gagal hanya karena email pendek.
  v_nama := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'nama', '')), '');

  if v_nama is null or char_length(v_nama) < 2 then
    v_nama := nullif(btrim(split_part(coalesce(new.email, ''), '@', 1)), '');
  end if;

  if v_nama is null or char_length(v_nama) < 2 then
    v_nama := 'Warga';
  end if;

  -- Jaga batas atas agar tidak melanggar constraint.
  v_nama := left(v_nama, 80);

  insert into public.profiles (id, nama, peran)
  values (new.id, v_nama, 'warga')   -- peran tidak pernah dari input pengguna
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists aspira_on_auth_user_created on auth.users;
create trigger aspira_on_auth_user_created
  after insert on auth.users
  for each row execute function aspira_handle_new_user();

-- ============================================================================
-- Trigger: jaga profiles.peran tidak diubah oleh non-admin
-- ----------------------------------------------------------------------------
-- RLS pada UPDATE hanya membatasi baris, bukan kolom. Tanpa trigger ini,
-- warga bisa mengubah perannya sendiri menjadi 'admin' lewat UPDATE profiles
-- yang lolos kebijakan "boleh ubah profil sendiri".
-- ============================================================================

create or replace function aspira_guard_profile_role()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.peran is distinct from old.peran then
    -- Hanya admin yang boleh mengubah peran.
    if not exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.peran = 'admin'
    ) then
      raise exception 'Peran tidak boleh diubah sendiri'
        using errcode = '42501';  -- insufficient_privilege
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists aspira_profiles_guard_role on profiles;
create trigger aspira_profiles_guard_role
  before update on profiles
  for each row execute function aspira_guard_profile_role();

-- ============================================================================
-- Trigger: status_history append-only
-- ----------------------------------------------------------------------------
-- Warga tidak punya INSERT policy (lihat bawah), tetapi ini lapisan kedua
-- agar UPDATE/DELETE ditolak untuk siapa pun, termasuk bila ada kebijakan
-- keliru di masa depan.
-- ============================================================================

create or replace function aspira_status_history_append_only()
returns trigger
language plpgsql
as $$
begin
  raise exception 'status_history bersifat append-only: % tidak diizinkan', tg_op
    using errcode = '42501';
end;
$$;

drop trigger if exists aspira_status_history_no_update on status_history;
create trigger aspira_status_history_no_update
  before update on status_history
  for each row execute function aspira_status_history_append_only();

drop trigger if exists aspira_status_history_no_delete on status_history;
create trigger aspira_status_history_no_delete
  before delete on status_history
  for each row execute function aspira_status_history_append_only();

-- ============================================================================
-- Trigger: batas jumlah foto
-- ----------------------------------------------------------------------------
-- Maks. 3 foto bukti + 2 foto hasil per laporan (RANCANGAN §9.3).
-- ============================================================================

create or replace function aspira_limit_photos()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_count integer;
  v_max   integer;
begin
  v_max := case when new.jenis = 'bukti' then 3 else 2 end;

  select count(*) into v_count
  from public.report_photos
  where report_id = new.report_id and jenis = new.jenis;

  if v_count >= v_max then
    raise exception 'Maksimal % foto berjenis % per laporan', v_max, new.jenis
      using errcode = '23514';  -- check_violation
  end if;

  return new;
end;
$$;

drop trigger if exists aspira_report_photos_limit on report_photos;
create trigger aspira_report_photos_limit
  before insert on report_photos
  for each row execute function aspira_limit_photos();

-- ============================================================================
-- Trigger: transisi status yang sah + wajib catatan/foto
-- ----------------------------------------------------------------------------
-- Menegakkan tabel transisi RANCANGAN §6.1 dan aturan:
--   - Ditolak wajib beralasan
--   - Selesai wajib punya minimal 1 foto hasil
--   - Setiap perubahan status menulis status_history (dilakukan fungsi RPC)
-- ============================================================================

create or replace function aspira_guard_report_status()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_foto_hasil integer;
begin
  if new.status is not distinct from old.status then
    -- Bukan perubahan status: hanya perbarui timestamp.
    new.diperbarui_pada := now();
    return new;
  end if;

  -- Transisi yang diizinkan
  if not (
       (old.status = 'menunggu'      and new.status in ('diverifikasi', 'ditolak'))
    or (old.status = 'diverifikasi' and new.status = 'diproses')
    or (old.status = 'diproses'     and new.status = 'selesai')
    or (old.status = 'ditolak'      and new.status = 'menunggu')
  ) then
    raise exception 'Transisi status tidak sah: % -> %', old.status, new.status
      using errcode = '23514';
  end if;

  -- Selesai wajib punya foto hasil
  if new.status = 'selesai' then
    select count(*) into v_foto_hasil
    from public.report_photos
    where report_id = new.id and jenis = 'hasil';

    if v_foto_hasil = 0 then
      raise exception 'Status selesai wajib memiliki minimal 1 foto hasil'
        using errcode = '23514';
    end if;
  end if;

  new.diperbarui_pada := now();
  return new;
end;
$$;

drop trigger if exists aspira_reports_guard_status on reports;
create trigger aspira_reports_guard_status
  before update on reports
  for each row execute function aspira_guard_report_status();

-- ============================================================================
-- RPC: ubah status laporan + tulis riwayat dalam SATU transaksi
-- ----------------------------------------------------------------------------
-- Ini mencegah status berubah tanpa jejak audit (RANCANGAN §10.1 aturan 3).
-- Aplikasi WAJIB memanggil fungsi ini, bukan UPDATE reports langsung.
-- ============================================================================

create or replace function aspira_change_report_status(
  p_report_id uuid,
  p_status    report_status,
  p_catatan   text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old report_status;
begin
  if not aspira_is_admin() then
    raise exception 'Hanya admin yang boleh mengubah status'
      using errcode = '42501';
  end if;

  -- Kunci baris agar dua admin tidak bertabrakan
  select status into v_old from reports where id = p_report_id for update;
  if not found then
    raise exception 'Laporan tidak ditemukan' using errcode = 'P0002';
  end if;

  -- Ditolak wajib beralasan
  if p_status = 'ditolak'
     and (p_catatan is null or char_length(btrim(p_catatan)) = 0) then
    raise exception 'Penolakan wajib menyertakan alasan'
      using errcode = '23514';
  end if;

  -- Trigger aspira_guard_report_status memvalidasi transisi & foto hasil
  update reports set status = p_status where id = p_report_id;

  insert into status_history (report_id, status, catatan, admin_id)
  values (p_report_id, p_status, nullif(btrim(coalesce(p_catatan, '')), ''), auth.uid());
end;
$$;

revoke all on function aspira_change_report_status(uuid, report_status, text) from public;
grant execute on function aspira_change_report_status(uuid, report_status, text) to authenticated;

comment on function aspira_change_report_status is
  'Satu-satunya jalur sah mengubah status laporan. Menulis status_history dalam transaksi yang sama.';

-- ============================================================================
-- RPC: dukung laporan (idempoten)
-- ============================================================================

create or replace function aspira_support_report(p_report_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Harus masuk terlebih dahulu' using errcode = '42501';
  end if;

  insert into report_supports (warga_id, report_id)
  values (auth.uid(), p_report_id)
  on conflict (warga_id, report_id) do nothing;
end;
$$;

grant execute on function aspira_support_report(uuid) to authenticated;

-- ============================================================================
-- AKTIFKAN RLS
-- ============================================================================

alter table profiles            enable row level security;
alter table reports             enable row level security;
alter table report_photos       enable row level security;
alter table status_history      enable row level security;
alter table report_supports     enable row level security;
alter table aspirations         enable row level security;
alter table aspiration_supports enable row level security;

-- ============================================================================
-- KEBIJAKAN: profiles
-- ----------------------------------------------------------------------------
-- Warga: baca profil sendiri + profil publik terbatas; ubah nama sendiri.
-- Admin: semua.
-- Peran dijaga trigger, bukan kebijakan (RLS membatasi baris, bukan kolom).
-- ============================================================================

create policy profiles_select_self on profiles
  for select to authenticated
  using (id = auth.uid() or aspira_is_admin());

create policy profiles_update_self on profiles
  for update to authenticated
  using (id = auth.uid() or aspira_is_admin())
  with check (id = auth.uid() or aspira_is_admin());

-- ============================================================================
-- KEBIJAKAN: reports
-- ----------------------------------------------------------------------------
-- Baca: semua pengguna masuk (laporan bersifat publik).
-- Insert: hanya atas nama sendiri.
-- Update: warga hanya boleh mengubah deskripsi selama status menunggu.
--         Admin bebas (tetapi status tetap dijaga trigger & RPC).
-- ============================================================================

create policy reports_select_all on reports
  for select to authenticated
  using (true);

create policy reports_insert_own on reports
  for insert to authenticated
  with check (pelapor_id = auth.uid());

create policy reports_update_own_pending on reports
  for update to authenticated
  using (
    aspira_is_admin()
    or (pelapor_id = auth.uid() and status = 'menunggu')
  )
  with check (
    aspira_is_admin()
    or (pelapor_id = auth.uid() and status = 'menunggu')
  );

-- ============================================================================
-- KEBIJAKAN: report_photos
-- ----------------------------------------------------------------------------
-- Baca: semua (foto laporan publik).
-- Insert: pemilik laporan untuk jenis 'bukti'; admin untuk jenis apa pun.
-- ============================================================================

create policy report_photos_select_all on report_photos
  for select to authenticated
  using (true);

create policy report_photos_insert on report_photos
  for insert to authenticated
  with check (
    aspira_is_admin()
    or (
      jenis = 'bukti'
      and exists (
        select 1 from reports r
        where r.id = report_photos.report_id and r.pelapor_id = auth.uid()
      )
    )
  );

-- ============================================================================
-- KEBIJAKAN: status_history
-- ----------------------------------------------------------------------------
-- Baca: semua (transparansi).
-- INSERT: HANYA admin. Warga tidak punya kebijakan insert sama sekali.
--         Inilah aturan yang paling penting di seluruh file ini.
-- ============================================================================

create policy status_history_select_all on status_history
  for select to authenticated
  using (true);

create policy status_history_insert_admin on status_history
  for insert to authenticated
  with check (aspira_is_admin());

-- ============================================================================
-- KEBIJAKAN: report_supports
-- ----------------------------------------------------------------------------

create policy report_supports_select_all on report_supports
  for select to authenticated
  using (true);

create policy report_supports_insert_own on report_supports
  for insert to authenticated
  with check (warga_id = auth.uid());

create policy report_supports_delete_own on report_supports
  for delete to authenticated
  using (warga_id = auth.uid() or aspira_is_admin());

-- ============================================================================
-- KEBIJAKAN: aspirations
-- ----------------------------------------------------------------------------

create policy aspirations_select_all on aspirations
  for select to authenticated
  using (true);

create policy aspirations_insert_own on aspirations
  for insert to authenticated
  with check (pembuat_id = auth.uid());

create policy aspirations_update on aspirations
  for update to authenticated
  using (
    aspira_is_admin()
    or (pembuat_id = auth.uid() and status = 'ditinjau')
  )
  with check (
    aspira_is_admin()
    or (pembuat_id = auth.uid() and status = 'ditinjau')
  );

-- ============================================================================
-- KEBIJAKAN: aspiration_supports
-- ============================================================================

create policy aspiration_supports_select_all on aspiration_supports
  for select to authenticated
  using (true);

create policy aspiration_supports_insert_own on aspiration_supports
  for insert to authenticated
  with check (warga_id = auth.uid());

create policy aspiration_supports_delete_own on aspiration_supports
  for delete to authenticated
  using (warga_id = auth.uid() or aspira_is_admin());

-- ============================================================================
-- Hak akses tabel
-- ----------------------------------------------------------------------------
-- Supabase memberi grant default, tetapi dinyatakan eksplisit agar jelas.
-- Tidak ada grant ke anon: seluruh data hanya untuk pengguna terautentikasi.
-- ============================================================================

revoke all on profiles, reports, report_photos, status_history,
              report_supports, aspirations, aspiration_supports from anon;

grant select, insert, update, delete on profiles, reports, report_photos,
      status_history, report_supports, aspirations, aspiration_supports
  to authenticated;

-- status_history: meski grant di atas menyertakan update/delete,
-- trigger append-only menolaknya. Grant dibiarkan agar konsisten dengan
-- tabel lain; pertahanan sebenarnya ada di trigger.
