-- ============================================================================
-- ASPIRA — Dukung Nama Profil dari Metadata OAuth Google
-- ----------------------------------------------------------------------------
-- Migrasi: 0004_oauth_profile_name
-- Rujukan: RANCANGAN.md §4, §10.2
--
-- Trigger pendaftaran otomatis kini memeriksa metadata `nama` (email/sandi),
-- lalu `full_name` dan `name` (Google OAuth), lalu bagian lokal email, lalu
-- fallback `'Warga'`. Peran tetap SELALU `'warga'`.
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

  insert into public.profiles (id, nama, peran)
  values (new.id, v_nama, 'warga')
  on conflict (id) do nothing;

  return new;
end;
$$;
