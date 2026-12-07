-- ============================================================================
-- ASPIRA — Skema Awal
-- Aplikasi Lapor Warga dan Aspirasi
-- ----------------------------------------------------------------------------
-- Migrasi: 0001_initial_schema
-- Rujukan: RANCANGAN.md §9 (Rancangan data), §10 (Keamanan)
--
-- CATATAN KEAMANAN
-- Migrasi ini membuat skema + RLS. Migrasi 0002 memasang kebijakan RLS.
-- Antara 0001 dan 0002, tabel BELUM terlindungi. Jangan pernah membuka akses
-- anon ke database sebelum 0002 dijalankan.
-- ============================================================================

-- Extensions ----------------------------------------------------------------
-- pgcrypto: gen_random_uuid()
create extension if not exists pgcrypto;

-- Tipe enumerasi -------------------------------------------------------------
-- Dipakai sebagai tipe, bukan varchar + CHECK, agar nilai tidak valid ditolak
-- di tingkat database dan tidak bisa "salah ketik" dari aplikasi.

create type report_status as enum (
  'menunggu',
  'diverifikasi',
  'diproses',
  'selesai',
  'ditolak'
);

create type report_category as enum (
  'jalan_rusak',
  'lampu_mati',
  'sampah'
);

create type photo_kind as enum (
  'bukti',
  'hasil'
);

create type aspiration_status as enum (
  'ditinjau',
  'diterima',
  'belum_dapat_dilaksanakan'
);

create type user_role as enum (
  'warga',
  'admin'
);

-- ============================================================================
-- Batas wilayah simulasi
-- ----------------------------------------------------------------------------
-- Satu desa simulasi di Bandung. Ubah keempat nilai ini untuk memindahkan
-- wilayah. Validasi pin memakai fungsi di bawah, sehingga cukup diubah di
-- satu tempat.
-- ============================================================================

create or replace function aspira_area_bounds()
returns table (min_lat double precision, max_lat double precision,
               min_lng double precision, max_lng double precision)
language sql
immutable
as $$
  -- Contoh: sekitar Cibiru, Bandung. ±2 km x 2 km.
  select -6.9400::double precision,
         -6.9150::double precision,
         107.7100::double precision,
         107.7350::double precision;
$$;

comment on function aspira_area_bounds() is
  'Kotak batas wilayah simulasi. Ubah nilai di sini untuk memindahkan wilayah.';

-- Mengembalikan true bila koordinat berada di dalam wilayah simulasi.
create or replace function aspira_in_area(p_lat double precision, p_lng double precision)
returns boolean
language sql
immutable
as $$
  select exists (
    select 1 from aspira_area_bounds() b
    where p_lat between b.min_lat and b.max_lat
      and p_lng between b.min_lng and b.max_lng
  );
$$;

-- ============================================================================
-- profiles
-- ----------------------------------------------------------------------------
-- Satu baris per akun auth.users. Peran hidup di sini, BUKAN di metadata auth,
-- karena metadata auth dapat diubah sendiri oleh pengguna.
-- ============================================================================

create table profiles (
  id          uuid primary key references auth.users (id) on delete cascade,
  nama        text not null check (char_length(btrim(nama)) between 2 and 80),
  peran       user_role not null default 'warga',
  dibuat_pada timestamptz not null default now()
);

comment on table profiles is 'Profil publik + peran. Peran hanya boleh diubah admin.';
comment on column profiles.peran is
  'Default warga. Pendaftaran tidak boleh memilih peran (lihat trigger 0002).';

-- ============================================================================
-- reports
-- ============================================================================

create table reports (
  id             uuid primary key default gen_random_uuid(),
  pelapor_id     uuid not null references profiles (id) on delete cascade,
  kategori       report_category not null,
  deskripsi      text not null check (char_length(btrim(deskripsi)) between 10 and 1000),
  latitude       double precision not null check (latitude between -90 and 90),
  longitude      double precision not null check (longitude between -180 and 180),
  -- alamat boleh kosong: geocoding tidak tersedia di semua platform (RANCANGAN §3.3)
  alamat         text check (alamat is null or char_length(alamat) <= 250),
  status         report_status not null default 'menunggu',
  dibuat_pada    timestamptz not null default now(),
  diperbarui_pada timestamptz not null default now(),

  -- Pin wajib di dalam wilayah simulasi.
  constraint reports_dalam_wilayah
    check (aspira_in_area(latitude, longitude))
);

comment on column reports.alamat is
  'Nullable: Web/Windows/Linux tidak punya geocoding native (RANCANGAN §3.3).';

-- ============================================================================
-- report_photos
-- ============================================================================

create table report_photos (
  id         uuid primary key default gen_random_uuid(),
  report_id  uuid not null references reports (id) on delete cascade,
  jalur_file text not null check (char_length(jalur_file) between 1 and 400),
  jenis      photo_kind not null,
  urutan     smallint not null default 0 check (urutan between 0 and 4),
  dibuat_pada timestamptz not null default now(),

  unique (report_id, jenis, urutan)
);

comment on table report_photos is
  'Maks. 3 foto bukti + 2 foto hasil per laporan (ditegakkan trigger 0002).';

-- ============================================================================
-- status_history — append only
-- ----------------------------------------------------------------------------
-- Tidak ada UPDATE/DELETE. Ini yang membuat prinsip "Transparan" dapat
-- dipertanggungjawabkan (RANCANGAN §1, §6.1).
-- ============================================================================

create table status_history (
  id         uuid primary key default gen_random_uuid(),
  report_id  uuid not null references reports (id) on delete cascade,
  status     report_status not null,
  catatan    text check (catatan is null or char_length(catatan) <= 500),
  admin_id   uuid references profiles (id) on delete set null,
  dibuat_pada timestamptz not null default now()
);

comment on table status_history is
  'Jejak audit append-only. Warga tidak boleh menulis ke tabel ini.';

-- ============================================================================
-- report_supports
-- ============================================================================

create table report_supports (
  id         uuid primary key default gen_random_uuid(),
  warga_id   uuid not null references profiles (id) on delete cascade,
  report_id  uuid not null references reports (id) on delete cascade,
  dibuat_pada timestamptz not null default now(),

  -- Satu akun satu dukungan (RANCANGAN §9.2)
  unique (warga_id, report_id)
);

-- ============================================================================
-- aspirations
-- ============================================================================

create table aspirations (
  id          uuid primary key default gen_random_uuid(),
  pembuat_id  uuid not null references profiles (id) on delete cascade,
  judul       text not null check (char_length(btrim(judul)) between 5 and 150),
  isi         text not null check (char_length(btrim(isi)) between 10 and 2000),
  status      aspiration_status not null default 'ditinjau',
  tanggapan   text check (tanggapan is null or char_length(tanggapan) <= 2000),
  dibuat_pada timestamptz not null default now(),
  diperbarui_pada timestamptz not null default now()
);

-- ============================================================================
-- aspiration_supports
-- ============================================================================

create table aspiration_supports (
  id            uuid primary key default gen_random_uuid(),
  warga_id      uuid not null references profiles (id) on delete cascade,
  aspiration_id uuid not null references aspirations (id) on delete cascade,
  dibuat_pada   timestamptz not null default now(),

  unique (warga_id, aspiration_id)
);

-- ============================================================================
-- Indeks — RANCANGAN §9.2
-- Tanpa indeks ini, query peta, riwayat, dan deteksi radius 50 m akan lambat.
-- ============================================================================

-- Filter peta & daftar admin
create index reports_status_kategori_idx on reports (status, kategori);

-- Riwayat laporan warga (terbaru dulu)
create index reports_pelapor_dibuat_idx on reports (pelapor_id, dibuat_pada desc);

-- Deteksi laporan serupa radius 50 m.
-- B-tree pada lat/lng membantu penyaringan kotak pembatas; perhitungan jarak
-- presisi dilakukan di query (lihat fungsi aspira_reports_nearby).
create index reports_lokasi_idx on reports (latitude, longitude);

-- Garis waktu
create index status_history_report_dibuat_idx on status_history (report_id, dibuat_pada);

-- Aspirasi: daftar terbaru & terpopuler
create index aspirations_dibuat_idx on aspirations (dibuat_pada desc);
create index aspiration_supports_aspiration_idx on aspiration_supports (aspiration_id);
create index report_supports_report_idx on report_supports (report_id);
create index report_photos_report_idx on report_photos (report_id);

-- ============================================================================
-- Fungsi bantu: laporan serupa dalam radius tertentu
-- ----------------------------------------------------------------------------
-- Dipakai fitur "dukung laporan serupa" (RANCANGAN §6.2 langkah 4).
-- Memakai haversine sederhana; cukup untuk radius kecil dan dataset kecil.
-- ============================================================================

create or replace function aspira_reports_nearby(
  p_lat double precision,
  p_lng double precision,
  p_radius_m integer default 50,
  p_kategori report_category default null
)
returns table (
  id uuid,
  kategori report_category,
  deskripsi text,
  status report_status,
  latitude double precision,
  longitude double precision,
  jarak_m double precision,
  jumlah_dukungan bigint
)
language sql
stable
as $$
  with kandidat as (
    select r.*,
           6371000 * 2 * asin(sqrt(
             power(sin(radians(r.latitude - p_lat) / 2), 2) +
             cos(radians(p_lat)) * cos(radians(r.latitude)) *
             power(sin(radians(r.longitude - p_lng) / 2), 2)
           )) as jarak_m
    from reports r
    where r.status <> 'ditolak'
      and (p_kategori is null or r.kategori = p_kategori)
      and r.latitude between p_lat - 0.001 and p_lat + 0.001
      and r.longitude between p_lng - 0.001 and p_lng + 0.001
  )
  select k.id, k.kategori, k.deskripsi, k.status, k.latitude, k.longitude,
         k.jarak_m,
         (select count(*) from report_supports s where s.report_id = k.id) as jumlah_dukungan
  from kandidat k
  where k.jarak_m <= p_radius_m
  order by k.jarak_m asc
  limit 10;
$$;

comment on function aspira_reports_nearby is
  'Laporan dalam radius meter tertentu, untuk saran laporan serupa (RANCANGAN §6.2).';
