-- ============================================================================
-- ASPIRA — Data Demo (Seed)
-- ----------------------------------------------------------------------------
-- Jalankan di Supabase SQL Editor SETELAH:
--   1. supabase/migrations/0001_initial_schema.sql
--   2. supabase/migrations/0002_rls_and_guards.sql
--   3. Membuat minimal 1 akun warga & (opsional) 1 akun admin lewat Auth
--      (agar tabel `profiles` sudah terisi otomatis oleh trigger).
--
-- Semua data di bawah bersifat fiktif dan berada di dalam kotak batas
-- aspira_area_bounds() (-6.9400..-6.9150, 107.7100..107.7350).
-- Aman dijalankan berulang kali (idempoten).
-- ============================================================================

do $$
declare
  v_warga_id uuid;
  v_admin_id uuid;
  v_rep_1 uuid := '11111111-1111-4111-8111-111111110142';
  v_rep_2 uuid := '11111111-1111-4111-8111-111111110145';
  v_rep_3 uuid := '11111111-1111-4111-8111-111111110148';
  v_asp_1 uuid := '22222222-2222-4222-8222-222222220001';
  v_asp_2 uuid := '22222222-2222-4222-8222-222222220002';
begin
  select id into v_warga_id from public.profiles where peran = 'warga' order by dibuat_pada limit 1;
  select id into v_admin_id from public.profiles where peran = 'admin' order by dibuat_pada limit 1;

  if v_warga_id is null then
    raise notice 'Seed dilewati: buat minimal 1 akun warga terlebih dahulu agar tabel profiles terisi.';
    return;
  end if;

  -- Laporan 1: Diproses (lampu mati)
  insert into public.reports (id, pelapor_id, kategori, deskripsi, latitude, longitude, alamat, status)
  values (
    v_rep_1,
    v_warga_id,
    'lampu_mati',
    'Lampu penerangan jalan di depan gang RW 04 mati sejak Senin malam sehingga rawan.',
    -6.9275, 107.7215,
    'Jl. Merdeka 12, Desa Cantilan',
    'diproses'
  ) on conflict (id) do nothing;

  -- Laporan 2: Diverifikasi (jalan rusak)
  insert into public.reports (id, pelapor_id, kategori, deskripsi, latitude, longitude, alamat, status)
  values (
    v_rep_2,
    v_warga_id,
    'jalan_rusak',
    'Aspal berlubang sekitar 40 cm di lajur kanan, berbahaya bagi pengendara saat hujan.',
    -6.9262, 107.7238,
    'Jl. Cihampelas 8, Desa Cantilan',
    'diverifikasi'
  ) on conflict (id) do nothing;

  -- Laporan 3: Menunggu (sampah)
  insert into public.reports (id, pelapor_id, kategori, deskripsi, latitude, longitude, alamat, status)
  values (
    v_rep_3,
    v_warga_id,
    'sampah',
    'Sampah rumah tangga menumpuk di dekat pos ronda RW 04 selama dua hari.',
    -6.9290, 107.7192,
    'Depan Balai RW 04, Desa Cantilan',
    'menunggu'
  ) on conflict (id) do nothing;

  -- Riwayat awal (append-only, hanya diisi bila belum ada)
  if not exists (select 1 from public.status_history where report_id = v_rep_1) then
    insert into public.status_history (report_id, status, catatan, admin_id)
    values
      (v_rep_1, 'menunggu', 'Laporan diterima sistem.', null),
      (v_rep_1, 'diverifikasi', 'Lokasi telah diperiksa petugas desa.', v_admin_id),
      (v_rep_1, 'diproses', 'Perbaikan lampu dijadwalkan minggu ini.', v_admin_id);
  end if;

  if not exists (select 1 from public.status_history where report_id = v_rep_2) then
    insert into public.status_history (report_id, status, catatan, admin_id)
    values
      (v_rep_2, 'menunggu', 'Laporan diterima sistem.', null),
      (v_rep_2, 'diverifikasi', 'Masuk antrean perbaikan jalan desa.', v_admin_id);
  end if;

  if not exists (select 1 from public.status_history where report_id = v_rep_3) then
    insert into public.status_history (report_id, status, catatan, admin_id)
    values (v_rep_3, 'menunggu', 'Laporan diterima sistem.', null);
  end if;

  -- Aspirasi demo
  insert into public.aspirations (id, pembuat_id, judul, isi, status, tanggapan)
  values (
    v_asp_1,
    v_warga_id,
    'Perbaikan trotoar depan SDN',
    'Trotoar sepanjang 120 m di depan sekolah berlubang saat hujan sehingga berisiko bagi siswa.',
    'diterima',
    'Sudah masuk jadwal perbaikan bersama tim teknis desa minggu depan.'
  ) on conflict (id) do nothing;

  insert into public.aspirations (id, pembuat_id, judul, isi, status, tanggapan)
  values (
    v_asp_2,
    v_warga_id,
    'Pengadaan tempat sampah pilah RW 04',
    'Usulan penyediaan 3 titik tempat sampah organik dan anorganik di jalan utama RW 04.',
    'ditinjau',
    null
  ) on conflict (id) do nothing;
end $$;
