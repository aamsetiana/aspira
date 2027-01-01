-- ============================================================================
-- ASPIRA — Pengelolaan Status Aspirasi Bertahap hingga Selesai
-- ----------------------------------------------------------------------------
-- Migrasi: 0010_staged_aspiration_status
-- Menambahkan alur bertahap 4 langkah pada aspirasi warga:
--   1. ditinjau -> diterima | belum_dapat_dilaksanakan
--   2. diterima -> diproses
--   3. diproses -> selesai (final)
--   cabang: belum_dapat_dilaksanakan -> ditinjau (buka kembali)
--
-- Catatan: JANGAN bungkus file ini dalam BEGIN/COMMIT karena memuat
-- ALTER TYPE ... ADD VALUE. Perbandingan di fungsi trigger memakai ::text
-- agar aman dijalankan sekaligus di Supabase SQL Editor.
-- ============================================================================

alter type aspiration_status add value if not exists 'diproses';
alter type aspiration_status add value if not exists 'selesai';

-- ============================================================================
-- Tabel riwayat status aspirasi (append-only)
-- ============================================================================

create table if not exists aspiration_status_history (
  id             uuid primary key default gen_random_uuid(),
  aspiration_id  uuid not null references aspirations(id) on delete cascade,
  status         aspiration_status not null,
  catatan        text,
  admin_id       uuid references profiles(id) on delete set null,
  dibuat_pada    timestamptz not null default now()
);

create index if not exists idx_aspiration_status_history_aspiration
  on aspiration_status_history (aspiration_id, dibuat_pada desc);

create or replace function aspira_aspiration_history_append_only()
returns trigger
language plpgsql
as $$
begin
  raise exception 'aspiration_status_history bersifat append-only: % tidak diizinkan', tg_op
    using errcode = '42501';
end;
$$;

drop trigger if exists aspira_aspiration_history_no_update on aspiration_status_history;
create trigger aspira_aspiration_history_no_update
  before update on aspiration_status_history
  for each row execute function aspira_aspiration_history_append_only();

drop trigger if exists aspira_aspiration_history_no_delete on aspiration_status_history;
create trigger aspira_aspiration_history_no_delete
  before delete on aspiration_status_history
  for each row execute function aspira_aspiration_history_append_only();

alter table aspiration_status_history enable row level security;

drop policy if exists aspiration_status_history_select_all on aspiration_status_history;
create policy aspiration_status_history_select_all on aspiration_status_history
  for select to authenticated
  using (true);

drop policy if exists aspiration_status_history_insert_admin on aspiration_status_history;
create policy aspiration_status_history_insert_admin on aspiration_status_history
  for insert to authenticated
  with check (aspira_is_admin());

revoke all on aspiration_status_history from anon;
grant select, insert, update, delete on aspiration_status_history to authenticated;

-- Daftarkan ke publication supabase_realtime jika tersedia.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    if not exists (
      select 1
      from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = 'aspiration_status_history'
    ) then
      execute 'alter publication supabase_realtime add table public.aspiration_status_history';
    end if;
  end if;
end;
$$;

-- ============================================================================
-- Perketat hapus aspirasi milik warga: hanya bila ditinjau & belum ber-riwayat
-- ============================================================================

drop policy if exists aspirations_delete_own_pending on aspirations;
create policy aspirations_delete_own_pending on aspirations
  for delete to authenticated
  using (
    pembuat_id = auth.uid()
    and status = 'ditinjau'
    and not exists (
      select 1 from public.aspiration_status_history ash
      where ash.aspiration_id = aspirations.id
    )
  );

-- ============================================================================
-- Trigger penjaga transisi status aspirasi bertahap
-- ============================================================================

create or replace function aspira_guard_aspiration_status()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old text := old.status::text;
  v_new text := new.status::text;
begin
  if v_new is not distinct from v_old then
    if v_old = 'selesai' and new.tanggapan is distinct from old.tanggapan then
      raise exception 'Status selesai bersifat final dan tidak dapat diubah lagi'
        using errcode = '23514';
    end if;
    return new;
  end if;

  if not aspira_is_admin() then
    raise exception 'Hanya admin yang boleh mengubah status aspirasi'
      using errcode = '42501';
  end if;

  if not (
       (v_old = 'ditinjau'                 and v_new in ('diterima', 'belum_dapat_dilaksanakan'))
    or (v_old = 'diterima'                 and v_new = 'diproses')
    or (v_old = 'diproses'                 and v_new = 'selesai')
    or (v_old = 'belum_dapat_dilaksanakan' and v_new = 'ditinjau')
  ) then
    raise exception 'Transisi status aspirasi tidak sah: % -> %', v_old, v_new
      using errcode = '23514';
  end if;

  if v_new <> 'ditinjau'
     and (new.tanggapan is null or char_length(btrim(new.tanggapan)) = 0) then
    raise exception 'Tanggapan resmi wajib diisi untuk status %', v_new
      using errcode = '23514';
  end if;

  new.diperbarui_pada := now();
  return new;
end;
$$;

drop trigger if exists aspira_aspirations_guard_status on aspirations;
create trigger aspira_aspirations_guard_status
  before update on aspirations
  for each row execute function aspira_guard_aspiration_status();

-- ============================================================================
-- Trigger pencatat riwayat perubahan status aspirasi
-- ============================================================================

create or replace function aspira_log_aspiration_status_history()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.status is distinct from old.status then
    insert into public.aspiration_status_history (
      aspiration_id,
      status,
      catatan,
      admin_id
    )
    values (
      new.id,
      new.status,
      nullif(btrim(coalesce(new.tanggapan, '')), ''),
      auth.uid()
    );
  end if;
  return new;
end;
$$;

drop trigger if exists aspira_aspirations_log_status_history on aspirations;
create trigger aspira_aspirations_log_status_history
  after update of status on aspirations
  for each row execute function aspira_log_aspiration_status_history();
