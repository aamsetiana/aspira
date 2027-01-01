-- ============================================================================
-- ASPIRA — Tetapkan Email Admin Resmi (aamsetiana27@gmail.com)
-- ----------------------------------------------------------------------------
-- Migrasi: 0007_admin_email_aamsetiana
-- Rujukan: RANCANGAN.md §4, §10.1, §10.2
--
-- Kebijakan:
--   1. Akun biasa tetap SELALU berperan 'warga' dan tidak pernah dapat
--      menaikkan perannya sendiri (42501).
--   2. Email resmi admin `aamsetiana27@gmail.com` otomatis mendapatkan peran
--      'admin' saat email sudah terverifikasi (Google OAuth atau konfirmasi
--      email/sandi). Pendaftaran email tanpa konfirmasi tetap mulai sebagai
--      'warga' sampai `email_confirmed_at` terisi.
--   3. Bila akun `aamsetiana27@gmail.com` sudah ada di `auth.users`,
--      migrasi ini langsung mempromosikannya ke 'admin'.
-- ============================================================================

create or replace function aspira_guard_profile_role()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.peran is distinct from old.peran then
    -- Hanya admin aktif, atau trigger internal konfirmasi email admin resmi,
    -- yang boleh mengubah kolom peran.
    if not (
      exists (
        select 1 from public.profiles p
        where p.id = auth.uid() and p.peran = 'admin'
      )
      or (
        new.peran = 'admin'::user_role
        and auth.uid() is null
        and pg_trigger_depth() > 1
        and current_setting('aspira.allow_bootstrap_admin', true) = 'on'
      )
    ) then
      raise exception 'Peran tidak boleh diubah sendiri'
        using errcode = '42501';  -- insufficient_privilege
    end if;
  end if;
  return new;
end;
$$;

create or replace function aspira_handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_nama  text;
  v_peran user_role := 'warga';
begin
  v_nama := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'nama', '')), '');

  if v_nama is null or char_length(v_nama) < 2 then
    v_nama := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'full_name', '')), '');
  end if;

  if v_nama is null or char_length(v_nama) < 2 then
    v_nama := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'name', '')), '');
  end if;

  if v_nama is null or char_length(v_nama) < 2 then
    v_nama := nullif(btrim(split_part(coalesce(new.email, ''), '@', 1)), '');
  end if;

  if v_nama is null or char_length(v_nama) < 2 then
    v_nama := 'Warga';
  end if;

  v_nama := left(v_nama, 80);

  if lower(btrim(coalesce(new.email, ''))) = 'aamsetiana27@gmail.com'
     and new.email_confirmed_at is not null then
    v_peran := 'admin'::user_role;
  end if;

  insert into public.profiles (id, nama, peran)
  values (new.id, v_nama, v_peran)
  on conflict (id) do nothing;

  return new;
end;
$$;

create or replace function aspira_handle_user_confirmed()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_nama text;
begin
  if old.email_confirmed_at is null
     and new.email_confirmed_at is not null
     and lower(btrim(coalesce(new.email, ''))) = 'aamsetiana27@gmail.com' then
    v_nama := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'nama', '')), '');

    if v_nama is null or char_length(v_nama) < 2 then
      v_nama := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'full_name', '')), '');
    end if;

    if v_nama is null or char_length(v_nama) < 2 then
      v_nama := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'name', '')), '');
    end if;

    if v_nama is null or char_length(v_nama) < 2 then
      v_nama := nullif(btrim(split_part(coalesce(new.email, ''), '@', 1)), '');
    end if;

    if v_nama is null or char_length(v_nama) < 2 then
      v_nama := 'Admin';
    end if;

    v_nama := left(v_nama, 80);

    perform set_config('aspira.allow_bootstrap_admin', 'on', true);

    insert into public.profiles (id, nama, peran)
    values (new.id, v_nama, 'admin'::user_role)
    on conflict (id) do update
      set peran = 'admin'::user_role;

    perform set_config('aspira.allow_bootstrap_admin', 'off', true);
  end if;

  return new;
end;
$$;

revoke all on function aspira_handle_user_confirmed() from public;

drop trigger if exists aspira_on_auth_user_confirmed on auth.users;
create trigger aspira_on_auth_user_confirmed
  after update of email_confirmed_at on auth.users
  for each row execute function aspira_handle_user_confirmed();

-- Promosikan akun aamsetiana27@gmail.com bila sudah terdaftar di auth.users.
alter table public.profiles disable trigger aspira_profiles_guard_role;

insert into public.profiles (id, nama, peran)
select
  u.id,
  left(
    coalesce(
      nullif(btrim(coalesce(u.raw_user_meta_data ->> 'nama', '')), ''),
      nullif(btrim(coalesce(u.raw_user_meta_data ->> 'full_name', '')), ''),
      nullif(btrim(coalesce(u.raw_user_meta_data ->> 'name', '')), ''),
      nullif(btrim(split_part(coalesce(u.email, ''), '@', 1)), ''),
      'Admin'
    ),
    80
  ),
  'admin'::user_role
from auth.users u
where lower(btrim(coalesce(u.email, ''))) = 'aamsetiana27@gmail.com'
on conflict (id) do update
  set peran = 'admin'::user_role;

alter table public.profiles enable trigger aspira_profiles_guard_role;
