-- ============================================================================
-- UJI PERILAKU RLS & INTEGRITAS
-- ----------------------------------------------------------------------------
-- Menguji aturan RANCANGAN.md §10 secara langsung ke database, bukan lewat UI.
-- Setiap uji mencetak PASS atau GAGAL. Diakhiri dengan ringkasan.
-- ============================================================================

\set ON_ERROR_STOP off
\set QUIET on

create schema if not exists test;

-- Helper: catat hasil
create or replace function test.assert(p_nama text, p_lulus boolean, p_detail text default '')
returns void language plpgsql as $$
begin
  if p_lulus then
    raise notice 'PASS  %', p_nama;
  else
    raise notice 'GAGAL % %', p_nama, p_detail;
  end if;
end $$;

-- Helper: jalankan pernyataan, kembalikan true bila GAGAL (exception)
-- SECURITY DEFINER agar pernyataan dijalankan dengan hak pemilik fungsi
-- (superuser) — TIDAK BOLEH. Kita butuh pernyataan berjalan sebagai
-- role pemanggil agar RLS benar-benar diuji.
-- Karena itu fungsi ini hanya membungkus percobaan, dan pemanggilnya
-- harus sudah berada di role yang diuji.
create or replace function test.expect_error(p_sql text)
returns boolean language plpgsql as $$
begin
  execute p_sql;
  return false;   -- tidak error = tidak sesuai harapan
exception when others then
  return true;
end $$;

-- Helper: jalankan pernyataan, kembalikan jumlah baris terpengaruh.
-- PENTING: RLS memblokir UPDATE/DELETE secara SENYAP (0 baris), bukan
-- dengan melempar error. Karena itu uji keamanan harus memeriksa jumlah
-- baris, bukan hanya menangkap exception.
create or replace function test.affected_rows(p_sql text)
returns integer language plpgsql as $$
declare n integer;
begin
  execute p_sql;
  get diagnostics n = row_count;
  return n;
end $$;

-- Beri akses ke peran yang diuji
grant usage on schema test to anon, authenticated;
grant execute on all functions in schema test to anon, authenticated;

-- ============================================================================
-- PERSIAPAN: buat tiga pengguna (2 warga, 1 admin)
-- ============================================================================

insert into auth.users (id, email, raw_user_meta_data) values
  ('11111111-1111-1111-1111-111111111111', 'budi@example.com',  '{"nama":"Budi"}'),
  ('22222222-2222-2222-2222-222222222222', 'sari@example.com',  '{"nama":"Sari"}'),
  ('33333333-3333-3333-3333-333333333333', 'admin@example.com', '{"nama":"Admin"}');

-- Trigger seharusnya sudah membuat profil otomatis dengan peran 'warga'
select test.assert('trigger membuat profil otomatis',
  (select count(*) from profiles) = 3);

select test.assert('peran awal selalu warga',
  (select bool_and(peran = 'warga') from profiles));

-- Regresi: email dengan bagian lokal 1 karakter ("x@y.com") tidak boleh
-- menggagalkan pendaftaran. Trigger harus jatuh ke nama fallback.
insert into auth.users (id, email) values
  ('44444444-4444-4444-4444-444444444444', 'x@y.com'),
  ('55555555-5555-5555-5555-555555555555', 'ab@y.com');

select test.assert('email pendek tetap menghasilkan profil yang sah',
  (select count(*) from profiles
    where id in ('44444444-4444-4444-4444-444444444444',
                 '55555555-5555-5555-5555-555555555555')) = 2);

select test.assert('nama fallback memenuhi minimal 2 karakter',
  (select bool_and(char_length(nama) >= 2) from profiles));

-- Jadikan satu admin (seperti dilakukan dari dasbor Supabase / service role)
-- Catatan: auth.uid() masih null di sini, dan trigger penjaga peran
-- memerlukan admin. Untuk seed awal, matikan trigger sementara.
alter table profiles disable trigger aspira_profiles_guard_role;
update profiles set peran = 'admin'
  where id = '33333333-3333-3333-3333-333333333333';
alter table profiles enable trigger aspira_profiles_guard_role;

select test.assert('admin berhasil ditetapkan',
  (select peran = 'admin' from profiles where id = '33333333-3333-3333-3333-333333333333'));

-- ============================================================================
-- UJI 1: Warga tidak bisa mengubah perannya sendiri
-- ============================================================================

set role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', false);

select test.assert('warga TIDAK bisa menaikkan peran sendiri',
  test.expect_error($$
    update profiles set peran = 'admin'
    where id = '11111111-1111-1111-1111-111111111111'
  $$));

select test.assert('warga TIDAK bisa mengubah nama orang lain (0 baris)',
  test.affected_rows($$
    update profiles set nama = 'Diretas'
    where id = '22222222-2222-2222-2222-222222222222'
  $$) = 0);

select test.assert('warga BISA mengubah namanya sendiri (1 baris)',
  test.affected_rows($$
    update profiles set nama = 'Budi Santoso'
    where id = '11111111-1111-1111-1111-111111111111'
  $$) = 1);

-- ============================================================================
-- UJI 2: Warga membuat laporan
-- ============================================================================

insert into reports (id, pelapor_id, kategori, deskripsi, latitude, longitude)
values ('aaaaaaaa-0000-0000-0000-000000000001',
        '11111111-1111-1111-1111-111111111111',
        'jalan_rusak', 'Jalan berlubang besar di depan pasar', -6.9250, 107.7200);

select test.assert('warga bisa membuat laporan di dalam wilayah',
  (select count(*) from reports) = 1);

select test.assert('warga TIDAK bisa membuat laporan atas nama orang lain',
  test.expect_error($$
    insert into reports (pelapor_id, kategori, deskripsi, latitude, longitude)
    values ('22222222-2222-2222-2222-222222222222',
            'sampah', 'Laporan palsu atas nama orang lain', -6.9250, 107.7200)
  $$));

select test.assert('laporan dengan koordinat tidak valid ditolak',
  test.expect_error($$
    insert into reports (pelapor_id, kategori, deskripsi, latitude, longitude)
    values ('11111111-1111-1111-1111-111111111111',
            'sampah', 'Laporan dengan koordinat tidak valid', -95.0, 200.0)
  $$));

insert into reports (id, pelapor_id, kategori, deskripsi, latitude, longitude)
values ('aaaaaaaa-0000-0000-0000-000000000099',
        '11111111-1111-1111-1111-111111111111',
        'sampah', 'Laporan GPS rill di luar kotak lama', -6.2088, 106.8456);

select test.assert('laporan GPS rill di luar kotak lama diterima',
  (select count(*) from reports where id = 'aaaaaaaa-0000-0000-0000-000000000099') = 1);

delete from reports where id = 'aaaaaaaa-0000-0000-0000-000000000099';

-- ============================================================================
-- UJI 3: Warga TIDAK bisa menulis status_history (aturan terpenting)
-- ============================================================================

select test.assert('warga TIDAK bisa menulis status_history',
  test.expect_error($$
    insert into status_history (report_id, status, catatan)
    values ('aaaaaaaa-0000-0000-0000-000000000001', 'selesai', 'Palsu')
  $$));

-- ============================================================================
-- UJI 4: Warga tidak bisa mengubah status laporan
-- ============================================================================

select test.assert('warga TIDAK bisa mengubah status laporan',
  test.expect_error($$
    update reports set status = 'selesai'
    where id = 'aaaaaaaa-0000-0000-0000-000000000001'
  $$));

select test.assert('warga TIDAK bisa memanggil RPC ubah status',
  test.expect_error($$
    select aspira_change_report_status(
      'aaaaaaaa-0000-0000-0000-000000000001', 'diverifikasi', null)
  $$));

-- ============================================================================
-- UJI 5: Warga bisa mendukung, tapi hanya sekali
-- ============================================================================

select aspira_support_report('aaaaaaaa-0000-0000-0000-000000000001');
select aspira_support_report('aaaaaaaa-0000-0000-0000-000000000001');  -- idempoten

select test.assert('dukungan ganda tidak menghasilkan baris ganda',
  (select count(*) from report_supports
    where warga_id = '11111111-1111-1111-1111-111111111111') = 1);

reset role;

-- ============================================================================
-- UJI 6: Admin mengubah status
-- ============================================================================

set role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', false);

select test.assert('admin bisa memverifikasi laporan',
  not test.expect_error($$
    select aspira_change_report_status(
      'aaaaaaaa-0000-0000-0000-000000000001', 'diverifikasi', 'Sudah dicek')
  $$));

select test.assert('riwayat status tercatat otomatis',
  (select count(*) from status_history
    where report_id = 'aaaaaaaa-0000-0000-0000-000000000001') = 1);

select test.assert('transisi tidak sah ditolak (diverifikasi -> selesai)',
  test.expect_error($$
    select aspira_change_report_status(
      'aaaaaaaa-0000-0000-0000-000000000001', 'selesai', 'Lompat')
  $$));

select test.assert('admin bisa memproses laporan',
  not test.expect_error($$
    select aspira_change_report_status(
      'aaaaaaaa-0000-0000-0000-000000000001', 'diproses', 'Petugas turun')
  $$));

select test.assert('selesai tanpa foto hasil DITOLAK',
  test.expect_error($$
    select aspira_change_report_status(
      'aaaaaaaa-0000-0000-0000-000000000001', 'selesai', 'Selesai')
  $$));

-- Unggah foto hasil, lalu coba lagi
insert into report_photos (report_id, jalur_file, jenis, urutan)
values ('aaaaaaaa-0000-0000-0000-000000000001',
        'aaaaaaaa-0000-0000-0000-000000000001/hasil1.jpg', 'hasil', 0);

select test.assert('selesai DENGAN foto hasil diterima',
  not test.expect_error($$
    select aspira_change_report_status(
      'aaaaaaaa-0000-0000-0000-000000000001', 'selesai', 'Sudah diperbaiki')
  $$));

select test.assert('riwayat status berisi 3 entri',
  (select count(*) from status_history
    where report_id = 'aaaaaaaa-0000-0000-0000-000000000001') = 3);

-- ============================================================================
-- UJI 7: status_history append-only
-- ============================================================================

select test.assert('status_history TIDAK bisa diubah (0 baris)',
  test.affected_rows($$
    update status_history set catatan = 'Dimanipulasi'
  $$) = 0);

select test.assert('status_history TIDAK bisa dihapus (0 baris)',
  test.affected_rows($$
    delete from status_history
  $$) = 0);

-- Verifikasi tambahan: isi riwayat tidak berubah
reset role;
select test.assert('isi riwayat tetap utuh setelah percobaan manipulasi',
  (select count(*) from status_history
    where catatan = 'Dimanipulasi') = 0);
set role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', false);

-- ============================================================================
-- UJI 8: Batas jumlah foto
-- ============================================================================

insert into report_photos (report_id, jalur_file, jenis, urutan)
values ('aaaaaaaa-0000-0000-0000-000000000001', 'x/2.jpg', 'hasil', 1);

select test.assert('foto hasil ke-3 DITOLAK (maks 2)',
  test.expect_error($$
    insert into report_photos (report_id, jalur_file, jenis, urutan)
    values ('aaaaaaaa-0000-0000-0000-000000000001', 'x/3.jpg', 'hasil', 2)
  $$));

-- ============================================================================
-- UJI 9: Penolakan wajib beralasan
-- ----------------------------------------------------------------------------
-- CATATAN: laporan uji ini HARUS dibuat oleh pemiliknya sendiri. Admin tidak
-- boleh membuat laporan atas nama warga (RLS), jadi kita ganti peran dulu.
-- ============================================================================

reset role;
set role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', false);

insert into reports (id, pelapor_id, kategori, deskripsi, latitude, longitude)
values ('bbbbbbbb-0000-0000-0000-000000000002',
        '22222222-2222-2222-2222-222222222222',
        'sampah', 'Tumpukan sampah di pinggir kali', -6.9260, 107.7210);

-- Kembali sebagai admin untuk menolak
reset role;
set role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', false);

select test.assert('menolak TANPA alasan ditolak',
  test.expect_error($$
    select aspira_change_report_status(
      'bbbbbbbb-0000-0000-0000-000000000002', 'ditolak', null)
  $$));

select test.assert('menolak DENGAN alasan diterima',
  not test.expect_error($$
    select aspira_change_report_status(
      'bbbbbbbb-0000-0000-0000-000000000002', 'ditolak', 'Bukan wilayah kita')
  $$));

-- ============================================================================
-- UJI 10: Deteksi laporan serupa (radius 50 m)
-- ============================================================================

reset role;
set role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', false);

-- Laporan di ~11 m dari titik acuan
insert into reports (pelapor_id, kategori, deskripsi, latitude, longitude)
values ('11111111-1111-1111-1111-111111111111',
        'jalan_rusak', 'Lubang kedua dekat pasar', -6.9251, 107.7200);

select test.assert('laporan serupa dalam 50 m terdeteksi',
  (select count(*) from aspira_reports_nearby(-6.9250, 107.7200, 50, 'jalan_rusak')) >= 2);

-- Titik acuan itu sendiri berjarak 0 m, jadi radius 5 m tetap memuatnya.
-- Yang diuji: laporan 11 m TIDAK masuk radius 5 m.
select test.assert('laporan 11 m tidak masuk radius 5 m',
  not exists (
    select 1 from aspira_reports_nearby(-6.9250, 107.7200, 5, 'jalan_rusak') n
    where n.jarak_m > 5
  ));

select test.assert('radius 5 m hanya memuat laporan di titik acuan',
  (select count(*) from aspira_reports_nearby(-6.9250, 107.7200, 5, 'jalan_rusak')) = 1);

reset role;

-- ============================================================================
-- UJI 11: Aspirasi
-- ============================================================================

set role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', false);

insert into aspirations (pembuat_id, judul, isi)
values ('11111111-1111-1111-1111-111111111111',
        'Tambah lampu penerangan', 'Mohon tambah lampu di gang RT 3');

insert into aspiration_supports (warga_id, aspiration_id)
select '11111111-1111-1111-1111-111111111111', id from aspirations limit 1;

select test.assert('dukungan aspirasi ganda ditolak',
  test.expect_error($$
    insert into aspiration_supports (warga_id, aspiration_id)
    select '11111111-1111-1111-1111-111111111111', id from aspirations limit 1
  $$));

select test.assert('warga TIDAK bisa mengubah status aspirasi',
  test.expect_error($$
    update aspirations set status = 'diterima'
  $$));

reset role;
set role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', false);

select test.assert('admin bisa menanggapi aspirasi',
  not test.expect_error($$
    update aspirations set status = 'diterima', tanggapan = 'Akan diusulkan'
  $$));

reset role;

-- ── 35 · Trigger profil OAuth Google mengambil full_name & tetap peran warga ─
insert into auth.users (id, email, raw_user_meta_data)
values (
  '99999999-9999-9999-9999-999999999999',
  'budi.google@gmail.com',
  '{"full_name": "Budi Google", "role": "admin"}'::jsonb
);

select test.assert('OAuth Google memakai full_name dan tetap berperan warga',
  exists (
    select 1 from profiles
    where id = '99999999-9999-9999-9999-999999999999'
      and nama = 'Budi Google'
      and peran = 'warga'
  ));

-- ── 36..38 · Email admin resmi aamsetiana27@gmail.com ─────────────────────
insert into auth.users (id, email, email_confirmed_at, raw_user_meta_data)
values (
  'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
  'aamsetiana27@gmail.com',
  null,
  '{"nama": "Aam Setiana"}'::jsonb
);

select test.assert('aamsetiana27@gmail.com belum terverifikasi mulai sebagai warga',
  exists (
    select 1 from profiles
    where id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'
      and peran = 'warga'
  ));

update auth.users
   set email_confirmed_at = now()
 where id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';

select test.assert('aamsetiana27@gmail.com otomatis menjadi admin setelah email terverifikasi',
  exists (
    select 1 from profiles
    where id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'
      and peran = 'admin'
  ));

delete from auth.users where id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';

insert into auth.users (id, email, email_confirmed_at, raw_user_meta_data)
values (
  'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
  'aamsetiana27@gmail.com',
  now(),
  '{"full_name": "Aam Setiana"}'::jsonb
);

select test.assert('Google OAuth aamsetiana27@gmail.com langsung mendapat nama dan peran admin',
  exists (
    select 1 from profiles
    where id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'
      and nama = 'Aam Setiana'
      and peran = 'admin'
  ));

-- ── Kategori laporan baru (drainase, fasilitas_umum, lainnya) ───────────────
set role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', false);

insert into reports (id, pelapor_id, kategori, deskripsi, latitude, longitude)
values
  ('33333333-3333-3333-3333-333333333301', '11111111-1111-1111-1111-111111111111',
   'drainase', 'Saluran air tersumbat menyebabkan genangan saat hujan.', -6.9255, 107.7205),
  ('33333333-3333-3333-3333-333333333302', '11111111-1111-1111-1111-111111111111',
   'fasilitas_umum', 'Bangku taman dan atap halte rusak di jalur utama.', -6.9256, 107.7206),
  ('33333333-3333-3333-3333-333333333303', '11111111-1111-1111-1111-111111111111',
   'lainnya', 'Jenis masalah: Pohon tumbang\nDahan besar menghalangi akses gang.', -6.9257, 107.7207);

select test.assert('Warga dapat membuat laporan kategori drainase, fasilitas_umum, dan lainnya',
  (select count(*) from reports where id in (
    '33333333-3333-3333-3333-333333333301',
    '33333333-3333-3333-3333-333333333302',
    '33333333-3333-3333-3333-333333333303'
  )) = 3);

select test.assert('aspira_reports_nearby menyaring kategori lainnya dengan benar',
  (select count(*) from aspira_reports_nearby(-6.9257, 107.7207, 50, 'lainnya')) = 1
  and not exists (
    select 1 from aspira_reports_nearby(-6.9257, 107.7207, 50, 'lainnya')
    where kategori <> 'lainnya'
  ));

reset role;

-- ── Hak warga edit/hapus laporan & aspirasi sebelum diterima admin ──────────
set role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', false);

insert into reports (id, pelapor_id, kategori, deskripsi, latitude, longitude)
values
  ('44444444-4444-4444-4444-444444444401', '11111111-1111-1111-1111-111111111111',
   'sampah', 'Laporan sementara yang masih menunggu verifikasi.', -6.9261, 107.7211),
  ('44444444-4444-4444-4444-444444444402', '11111111-1111-1111-1111-111111111111',
   'lampu_mati', 'Laporan yang akan segera diverifikasi admin.', -6.9262, 107.7212);

select test.assert('warga bisa mengedit laporan sendiri selama status menunggu',
  test.affected_rows($$
    update reports
    set kategori = 'fasilitas_umum',
        deskripsi = 'Deskripsi diperbarui sebelum diterima admin.',
        alamat = 'Jl. Baru No. 5'
    where id = '44444444-4444-4444-4444-444444444401'
  $$) = 1);

select test.assert('warga bisa menghapus laporan sendiri selama status menunggu',
  test.affected_rows($$
    delete from reports where id = '44444444-4444-4444-4444-444444444401'
  $$) = 1);

-- Admin memverifikasi laporan kedua.
reset role;
set role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', false);
select aspira_change_report_status('44444444-4444-4444-4444-444444444402', 'diverifikasi', 'Sudah diterima admin.');

-- Warga tidak bisa mengedit maupun menghapus laporan yang sudah diverifikasi.
reset role;
set role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', false);

select test.assert('warga TIDAK bisa edit/hapus laporan setelah diverifikasi admin',
  test.affected_rows($$
    update reports set deskripsi = 'Coba ubah setelah diterima'
    where id = '44444444-4444-4444-4444-444444444402'
  $$) = 0
  and test.affected_rows($$
    delete from reports where id = '44444444-4444-4444-4444-444444444402'
  $$) = 0);

-- Warga kedua tidak bisa menghapus laporan milik warga pertama walau menunggu.
reset role;
set role authenticated;
select set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', false);

select test.assert('warga lain TIDAK bisa menghapus laporan menunggu milik warga pertama',
  test.affected_rows($$
    delete from reports where id = '33333333-3333-3333-3333-333333333301'
  $$) = 0);

-- Aspirasi: warga boleh edit judul/isi & hapus saat ditinjau, tetapi ditolak setelah diterima atau jika palsukan tanggapan.
reset role;
set role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', false);

insert into aspirations (id, pembuat_id, judul, isi)
values
  ('55555555-5555-5555-5555-555555555501', '11111111-1111-1111-1111-111111111111',
   'Usulan bangku taman awal', 'Rincian awal usulan bangku taman yang akan diubah dan dihapus.'),
  ('55555555-5555-5555-5555-555555555502', '11111111-1111-1111-1111-111111111111',
   'Usulan cermin tikungan', 'Usulan ini akan segera diterima oleh admin desa.');

select test.assert('warga bisa edit dan hapus aspirasi sendiri selama ditinjau',
  test.affected_rows($$
    update aspirations
    set judul = 'Usulan bangku taman revisi',
        isi = 'Rincian usulan yang telah diperbarui oleh warga.'
    where id = '55555555-5555-5555-5555-555555555501'
  $$) = 1
  and test.affected_rows($$
    delete from aspirations where id = '55555555-5555-5555-5555-555555555501'
  $$) = 1);

select test.assert('warga TIDAK bisa memalsukan tanggapan aspirasi saat ditinjau',
  test.expect_error($$
    update aspirations set tanggapan = 'Tanggapan palsu warga'
    where id = '55555555-5555-5555-5555-555555555502'
  $$));

reset role;
set role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', false);
update aspirations set status = 'diterima', tanggapan = 'Diterima untuk dikerjakan.'
where id = '55555555-5555-5555-5555-555555555502';

reset role;
set role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', false);

select test.assert('warga TIDAK bisa edit/hapus aspirasi setelah diterima admin',
  test.affected_rows($$
    update aspirations set judul = 'Coba ubah setelah diterima'
    where id = '55555555-5555-5555-5555-555555555502'
  $$) = 0
  and test.affected_rows($$
    delete from aspirations where id = '55555555-5555-5555-5555-555555555502'
  $$) = 0);

-- Foto bukti: warga boleh tambah/hapus saat laporan masih menunggu, ditolak setelah diverifikasi.
insert into report_photos (id, report_id, jalur_file, jenis, urutan)
values ('66666666-6666-6666-6666-666666666601', '33333333-3333-3333-3333-333333333301',
        '33333333-3333-3333-3333-333333333301/bukti-awal.jpg', 'bukti', 0);

select test.assert('warga bisa menambah dan menghapus foto bukti saat status menunggu',
  exists (
    select 1 from report_photos
    where id = '66666666-6666-6666-6666-666666666601'
  )
  and test.affected_rows($$
    delete from report_photos where id = '66666666-6666-6666-6666-666666666601'
  $$) = 1);

select test.assert('warga TIDAK bisa menambah atau menghapus foto bukti setelah diverifikasi admin',
  test.expect_error($$
    insert into report_photos (report_id, jalur_file, jenis, urutan)
    values ('44444444-4444-4444-4444-444444444402',
            '44444444-4444-4444-4444-444444444402/telat.jpg', 'bukti', 0)
  $$)
  and test.affected_rows($$
    delete from report_photos where report_id = 'aaaaaaaa-0000-0000-0000-000000000001'
  $$) = 0);

reset role;

-- ── 51..58 · Status aspirasi bertahap & riwayat append-only (0010) ──────────
set role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', false);

insert into aspirations (id, pembuat_id, judul, isi)
values
  ('77777777-7777-7777-7777-777777777701', '11111111-1111-1111-1111-111111111111',
   'Perbaikan gazebo taman warga', 'Gazebo di area taman perlu pengecatan dan perbaikan atap.'),
  ('77777777-7777-7777-7777-777777777702', '11111111-1111-1111-1111-111111111111',
   'Pengadaan papan informasi RT', 'Usulan pemasangan papan informasi di poskamling RT 01.');

select test.assert('warga TIDAK bisa menulis aspiration_status_history',
  test.expect_error($$
    insert into aspiration_status_history (aspiration_id, status, catatan)
    values ('77777777-7777-7777-7777-777777777701', 'selesai', 'Palsu')
  $$));

reset role;
set role authenticated;
select set_config('request.jwt.claim.sub', '33333333-3333-3333-3333-333333333333', false);

select test.assert('lompat status aspirasi ditinjau -> selesai ditolak',
  test.expect_error($$
    update aspirations set status = 'selesai', tanggapan = 'Lompat langsung selesai.'
    where id = '77777777-7777-7777-7777-777777777701'
  $$));

select test.assert('lompat status aspirasi ditinjau -> diproses ditolak',
  test.expect_error($$
    update aspirations set status = 'diproses', tanggapan = 'Lompat langsung proses.'
    where id = '77777777-7777-7777-7777-777777777701'
  $$));

select test.assert('transisi aspirasi tanpa tanggapan ditolak (ditinjau -> diterima)',
  test.expect_error($$
    update aspirations set status = 'diterima', tanggapan = ''
    where id = '77777777-7777-7777-7777-777777777701'
  $$));

update aspirations set status = 'diterima', tanggapan = 'Usulan diterima untuk dijadwalkan.'
where id = '77777777-7777-7777-7777-777777777701';

update aspirations set status = 'diproses', tanggapan = 'Tim sedang memperbaiki atap gazebo.'
where id = '77777777-7777-7777-7777-777777777701';

update aspirations set status = 'selesai', tanggapan = 'Perbaikan gazebo selesai dilakukan.'
where id = '77777777-7777-7777-7777-777777777701';

select test.assert('alur bertahap penuh ditinjau -> diterima -> diproses -> selesai dan mencatat 3 riwayat',
  (select status::text from aspirations
    where id = '77777777-7777-7777-7777-777777777701') = 'selesai'
  and (
    select count(*) from aspiration_status_history
    where aspiration_id = '77777777-7777-7777-7777-777777777701'
  ) = 3);

select test.assert('status selesai aspirasi bersifat final',
  test.expect_error($$
    update aspirations set status = 'ditinjau', tanggapan = 'Buka lagi.'
    where id = '77777777-7777-7777-7777-777777777701'
  $$));

update aspirations set status = 'belum_dapat_dilaksanakan', tanggapan = 'Menunggu anggaran.'
where id = '77777777-7777-7777-7777-777777777702';

update aspirations set status = 'ditinjau', tanggapan = 'Dibuka kembali untuk evaluasi.'
where id = '77777777-7777-7777-7777-777777777702';

select test.assert('aspiration_status_history bersifat append-only',
  test.affected_rows($$
    update aspiration_status_history set catatan = 'Dimanipulasi'
    where aspiration_id = '77777777-7777-7777-7777-777777777701'
  $$) = 0
  and test.affected_rows($$
    delete from aspiration_status_history
    where aspiration_id = '77777777-7777-7777-7777-777777777701'
  $$) = 0);

reset role;
set role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', false);

select test.assert('cabang belum_dapat_dilaksanakan -> ditinjau mencatat riwayat dan memblokir hapus warga',
  (select count(*) from aspiration_status_history
    where aspiration_id = '77777777-7777-7777-7777-777777777702') = 2
  and test.affected_rows($$
    delete from aspirations where id = '77777777-7777-7777-7777-777777777702'
  $$) = 0);

reset role;

-- ============================================================================
-- UJI 0011: Edit profil akun warga (nama & avatar) dan proteksi kolom peran
-- ============================================================================

set role authenticated;
select set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', false);

update profiles
set nama = 'Budi Warga',
    avatar_url = 'https://example.supabase.co/storage/v1/object/public/avatars/11111111-1111-1111-1111-111111111111/avatar.jpg'
where id = '11111111-1111-1111-1111-111111111111';

select test.assert('warga BISA memperbarui nama dan avatar_url sendiri',
  (
    select nama = 'Budi Warga' and avatar_url is not null
    from profiles
    where id = '11111111-1111-1111-1111-111111111111'
  ));

select test.assert('warga TIDAK bisa mengubah peran saat mengedit nama dan avatar',
  test.expect_error($$
    update profiles
    set nama = 'Budi Admin',
        avatar_url = null,
        peran = 'admin'
    where id = '11111111-1111-1111-1111-111111111111'
  $$));

select test.assert('warga TIDAK bisa mengubah atau membaca profil warga lain',
  test.affected_rows($$
    update profiles
    set nama = 'Diubah orang lain',
        avatar_url = null
    where id = '22222222-2222-2222-2222-222222222222'
  $$) = 0
  and (
    select count(*) from profiles
    where id = '22222222-2222-2222-2222-222222222222'
  ) = 0);

select test.assert('avatar_url > 500 karakter ditolak dan warga bisa mengosongkan avatar_url',
  test.expect_error($$
    update profiles set avatar_url = repeat('a', 501)
    where id = '11111111-1111-1111-1111-111111111111'
  $$)
  and test.affected_rows($$
    update profiles set avatar_url = null
    where id = '11111111-1111-1111-1111-111111111111'
  $$) = 1);

reset role;
