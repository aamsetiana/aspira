-- ============================================================================
-- ASPIRA — Foto Profil & Waktu Pembaruan Akun Warga (`avatars`)
-- ----------------------------------------------------------------------------
-- Migrasi: 0011_warga_profile_fields
-- Menambahkan kolom `avatar_url` dan `diperbarui_pada` pada `public.profiles`
-- agar warga dapat memperbarui identitas login/akun dasar (nama, email lewat
-- Supabase Auth, dan foto profil) tanpa pernah menyentuh kolom `peran` yang
-- tetap dijaga oleh trigger `aspira_profiles_guard_role`.
--
-- Juga menyiapkan bucket Storage `avatars` beserta kebijakan RLS bila schema
-- `storage` tersedia (dilewati dengan aman pada PostgreSQL uji lokal).
-- ============================================================================

alter table public.profiles
  add column if not exists avatar_url text,
  add column if not exists diperbarui_pada timestamptz not null default now();

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'profiles_avatar_url_check'
  ) then
    alter table public.profiles
      add constraint profiles_avatar_url_check
      check (avatar_url is null or char_length(btrim(avatar_url)) <= 500);
  end if;
end;
$$;

create or replace function public.aspira_profiles_touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.diperbarui_pada := now();
  return new;
end;
$$;

drop trigger if exists aspira_profiles_touch_updated_at on public.profiles;
create trigger aspira_profiles_touch_updated_at
  before update on public.profiles
  for each row execute function public.aspira_profiles_touch_updated_at();

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    if not exists (
      select 1
      from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = 'profiles'
    ) then
      alter publication supabase_realtime add table public.profiles;
    end if;
  end if;
end;
$$;

do $$
begin
  if exists (
    select 1
    from information_schema.tables
    where table_schema = 'storage'
      and table_name = 'buckets'
  ) then
    insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
    values (
      'avatars',
      'avatars',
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

    drop policy if exists avatars_storage_select_public on storage.objects;
    create policy avatars_storage_select_public on storage.objects
      for select to anon, authenticated
      using (bucket_id = 'avatars');

    drop policy if exists avatars_storage_insert_owner_or_admin on storage.objects;
    create policy avatars_storage_insert_owner_or_admin on storage.objects
      for insert to authenticated
      with check (
        bucket_id = 'avatars'
        and (
          public.aspira_is_admin()
          or auth.uid()::text = (storage.foldername(name))[1]
        )
      );

    drop policy if exists avatars_storage_update_owner_or_admin on storage.objects;
    create policy avatars_storage_update_owner_or_admin on storage.objects
      for update to authenticated
      using (
        bucket_id = 'avatars'
        and (
          public.aspira_is_admin()
          or auth.uid()::text = (storage.foldername(name))[1]
        )
      )
      with check (
        bucket_id = 'avatars'
        and (
          public.aspira_is_admin()
          or auth.uid()::text = (storage.foldername(name))[1]
        )
      );

    drop policy if exists avatars_storage_delete_owner_or_admin on storage.objects;
    create policy avatars_storage_delete_owner_or_admin on storage.objects
      for delete to authenticated
      using (
        bucket_id = 'avatars'
        and (
          public.aspira_is_admin()
          or auth.uid()::text = (storage.foldername(name))[1]
        )
      );
  end if;
end;
$$;
