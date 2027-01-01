-- ============================================================================
-- ASPIRA — Promosi Akun Admin Pertama (Idempoten)
-- ----------------------------------------------------------------------------
-- Jalankan di Supabase SQL Editor SETELAH:
--   1. Migrasi 0001_initial_schema.sql sampai 0004_oauth_profile_name.sql
--   2. Pengguna target sudah mendaftar minimal sekali melalui aplikasi
--      (Email/Kata sandi atau Google OAuth) agar baris di auth.users dan
--      public.profiles sudah tersedia.
--
-- Ganti nilai v_email di bawah dengan email akun Admin Anda sebelum Run.
-- ============================================================================

do $$
declare
  v_email text := 'GANTI-DENGAN-EMAIL-ADMIN@CONTOH.COM';
  v_user_id uuid;
begin
  if v_email = 'GANTI-DENGAN-EMAIL-ADMIN@CONTOH.COM' then
    raise exception 'Ubah nilai v_email terlebih dahulu ke email akun admin Anda.';
  end if;

  select u.id
    into v_user_id
    from auth.users u
   where lower(u.email) = lower(btrim(v_email))
   limit 1;

  if v_user_id is null then
    raise exception 'Akun dengan email % belum ditemukan di auth.users. Daftar dulu melalui aplikasi atau Supabase Auth.', v_email;
  end if;

  alter table public.profiles disable trigger aspira_profiles_guard_role;

  insert into public.profiles (id, nama, peran)
  values (v_user_id, 'Admin', 'admin')
  on conflict (id) do update
    set peran = 'admin';

  alter table public.profiles enable trigger aspira_profiles_guard_role;

  raise notice 'Berhasil: akun % (id=%) kini berperan admin.', v_email, v_user_id;
end $$;

-- Verifikasi daftar admin aktif saat ini
select p.id, p.nama, u.email, p.peran, p.dibuat_pada
  from public.profiles p
  join auth.users u on u.id = p.id
 where p.peran = 'admin'
 order by p.dibuat_pada asc;
