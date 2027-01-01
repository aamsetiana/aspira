-- ============================================================================
-- HARNESS UJI LOKAL — mensimulasikan bagian Supabase yang dipakai migrasi
-- ----------------------------------------------------------------------------
-- File ini HANYA untuk pengujian lokal. Jangan pernah dijalankan di Supabase.
-- Tujuannya agar migrasi ASPIRA bisa diuji tanpa Docker / Supabase CLI.
-- ============================================================================

create schema if not exists auth;

create table if not exists auth.users (
  id uuid primary key default gen_random_uuid(),
  email text unique,
  email_confirmed_at timestamptz,
  raw_user_meta_data jsonb default '{}'::jsonb
);

-- Supabase menyediakan auth.uid() yang membaca klaim JWT.
-- Di sini disimulasikan lewat variabel sesi.
create or replace function auth.uid()
returns uuid
language sql
stable
as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid;
$$;

-- Peran yang disediakan Supabase
do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then
    create role anon nologin;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then
    create role authenticated nologin;
  end if;
end
$$;

grant usage on schema auth to anon, authenticated;
grant execute on function auth.uid() to anon, authenticated;
grant select on auth.users to authenticated;
