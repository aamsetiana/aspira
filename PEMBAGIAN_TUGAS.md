# Pembagian Tugas Tim — ASPIRA

Dokumen acuan pembagian kerja tim untuk repository [`aamsetiana/aspira`](https://github.com/aamsetiana/aspira).
Disusun dengan prinsip **jalur kritis (critical path) sepenuhnya dipegang Tech Lead**, sehingga semua komponen yang menentukan aplikasi berjalan, aman secara RLS, dan lulus **batas aman Minggu 4** dikendalikan langsung oleh Lead, sementara modul UI dan layanan pendukung dipecah terisolasi agar tidak memblokir demo.

Rancangan teknis utama: [RANCANGAN.md](RANCANGAN.md) · Desain UI/UX: [desain/README.md](desain/README.md) · Panduan setup: [README.md](README.md)

---

## 1. Struktur Tim & Kepemilikan Platform Uji

| Collaborator | Peran | Fokus Utama | Branch Prefix | Platform Uji |
|---|---|---|---|---|
| **[@aamsetiana](https://github.com/aamsetiana)** | **Tech Lead & Core Engineer** | Backend live Supabase, kontrak model/widget, autentikasi & router peran, layanan inti kamera/GPS, repository data, form lapor 5 langkah, transaksi ubah status admin, integrasi E2E, review PR & CI | `feat/core-*`, `feat/auth-*`, `feat/warga-lapor-*`, `feat/admin-status-*` | **macOS & iOS** |
| **[@BadotBae](https://github.com/BadotBae)** | **Warga UI Engineer** | Beranda Warga, Laporan Saya (Riwayat), Detail Laporan (garis waktu & dukungan), Profil Warga, dan Aspirasi Warga | `feat/warga-*` | **Android** |
| **[@lesmanafadel](https://github.com/lesmanafadel)** | **Peta & Panel Admin UI Engineer** | Layar Peta (`flutter_map` 8), mini-map geser pin reusable, Dasbor grafik Admin, Tabel Kelola Laporan, Kelola Aspirasi Admin, Pengaturan Panel | `feat/peta-*`, `feat/admin-*` | **Web & Windows** |
| **[@Ers8](https://github.com/Ers8)** | **Services, Offline Draft & QA/Security** | Geocoding Service, Edge Function `reverse-geocode`, Connectivity Service, Draf Offline, unit test, 10 skenario uji §14.2, audit RLS/keamanan §18 | `feat/services-*`, `feat/drafts-*`, `test/*` | **Linux** |

---

## 2. Daftar Lengkap GitHub Issues (14 Issue)

### Jalur Kritis / P0 — `@aamsetiana` (Tech Lead)

| Issue | Judul | Prioritas / Label | Milestone |
|---|---|---|---|
| [#1](https://github.com/aamsetiana/aspira/issues/1) | [P0] Setup Supabase live, Storage bucket, seed demo & kontrak model/widget tim | `P0-critical`, `lead-core` | Minggu 2 — Pondasi & Kontrak |
| [#2](https://github.com/aamsetiana/aspira/issues/2) | [P0] Autentikasi (Pembuka, Masuk, Daftar) & redirect peran Warga/Admin | `P0-critical`, `lead-core` | Minggu 2 — Pondasi & Kontrak |
| [#3](https://github.com/aamsetiana/aspira/issues/3) | [P0] Layanan inti kamera (kompresi + hapus EXIF), GPS & repository data Supabase | `P0-critical`, `lead-core` | Minggu 3 — Input Laporan & Peta |
| [#4](https://github.com/aamsetiana/aspira/issues/4) | [P0] Formulir Buat Laporan 5 langkah (Warga) dengan foto, lokasi & deteksi 50 m | `P0-critical`, `lead-core` | Minggu 3 — Input Laporan & Peta |
| [#5](https://github.com/aamsetiana/aspira/issues/5) | [P0] Logika & modal Ubah Status Admin + integrasi E2E alur status utuh | `P0-critical`, `lead-core` | Minggu 4 — Alur Status Utuh (Batas Aman) |

### Modul Antarmuka Warga — `@BadotBae`

| Issue | Judul | Prioritas / Label | Milestone |
|---|---|---|---|
| [#6](https://github.com/aamsetiana/aspira/issues/6) | [Warga UI] Beranda Warga (ringkasan status, laporan sekitar, filter & adaptif) | `P1-core`, `warga-ui` | Minggu 2 — Pondasi & Kontrak |
| [#7](https://github.com/aamsetiana/aspira/issues/7) | [Warga UI] Laporan Saya (Riwayat), Detail Laporan (timeline & dukung) & Profil | `P1-core`, `warga-ui` | Minggu 4 — Alur Status Utuh (Batas Aman) |
| [#8](https://github.com/aamsetiana/aspira/issues/8) | [Warga UI] Halaman Aspirasi Warga (daftar, usulan baru, dukung & tanggapan desa) | `P1-core`, `warga-ui` | Minggu 5 — Aspirasi, Dasbor & Tambahan |

### Modul Peta & Panel Admin — `@lesmanafadel`

| Issue | Judul | Prioritas / Label | Milestone |
|---|---|---|---|
| [#9](https://github.com/aamsetiana/aspira/issues/9) | [Peta] Layar Peta Laporan (flutter_map) + komponen mini-map pemilih lokasi | `P1-core`, `peta-admin` | Minggu 3 — Input Laporan & Peta |
| [#10](https://github.com/aamsetiana/aspira/issues/10) | [Admin UI] Tampilan Tabel Kelola Laporan & Pengaturan Panel (adaptif desktop/mobile) | `P1-core`, `peta-admin` | Minggu 4 — Alur Status Utuh (Batas Aman) |
| [#11](https://github.com/aamsetiana/aspira/issues/11) | [Admin UI] Dasbor Ringkasan Grafik & Kelola Aspirasi Admin | `P1-core`, `P2-enhancement`, `peta-admin` | Minggu 5 — Aspirasi, Dasbor & Tambahan |

### Modul Services, Draf Offline & QA/Keamanan — `@Ers8`

| Issue | Judul | Prioritas / Label | Milestone |
|---|---|---|---|
| [#12](https://github.com/aamsetiana/aspira/issues/12) | [Services] Geocoding Service, Edge Function reverse-geocode & Connectivity Service | `P1-core`, `services-qa` | Minggu 3 — Input Laporan & Peta |
| [#13](https://github.com/aamsetiana/aspira/issues/13) | [Tambahan] Draf Offline Laporan (simpan lokal saat offline & kirim ulang) | `P2-enhancement`, `services-qa` | Minggu 5 — Aspirasi, Dasbor & Tambahan |
| [#14](https://github.com/aamsetiana/aspira/issues/14) | [QA & Keamanan] Unit test repository, 10 skenario uji (§14.2), checklist RLS & uji 6 platform | `P1-core`, `services-qa` | Minggu 6 — QA 6 Platform & Demo |

---

## 3. Kepemilikan Folder (Anti Konflik Merge)

Mengacu pada struktur [RANCANGAN.md Lampiran B](RANCANGAN.md#lampiran-b--struktur-folder):

| Folder / Berkas | Pemilik Utama | Catatan |
|---|---|---|
| `supabase/migrations/`, `supabase/seed.sql` | `@aamsetiana` | Perubahan skema wajib lewat migrasi baru; dilarang edit migrasi lama |
| `lib/app/`, `lib/core/`, `lib/shared/` | `@aamsetiana` | Kontrak model, tema, breakpoint, router peran, dan widget bersama |
| `lib/features/auth/` *(logika & layar Masuk/Daftar/Pembuka)* | `@aamsetiana` | Tampilan Profil Warga dikerjakan `@BadotBae` |
| `lib/services/camera_service.dart`, `location_service.dart` | `@aamsetiana` | Kompresi ~300 KB & wajib hapus EXIF |
| `lib/features/reports/` *(repository & form lapor 5 langkah)* | `@aamsetiana` | Jalur kritis input laporan |
| `lib/features/reports/` *(Beranda, Riwayat, Detail)* | `@BadotBae` | Memakai `ReportRepository` & `shared/widgets/` |
| `lib/features/reports/` *(Peta & widget mini-map)* | `@lesmanafadel` | Mini-map dipakai ulang oleh form lapor langkah 3 |
| `lib/features/aspirations/` *(repository)* | `@aamsetiana` | Satu sumber akses Supabase |
| `lib/features/aspirations/` *(UI Warga)* | `@BadotBae` | Tab Terbaru/Terpopuler/Selesai, dukungan anonim |
| `lib/features/admin/` *(modal & logika ubah status)* | `@aamsetiana` | Transaksi status + `status_history` |
| `lib/features/admin/` *(tabel, dasbor, kelola aspirasi, pengaturan)* | `@lesmanafadel` | Memanggil modal ubah status dari Lead |
| `lib/services/geocoding_service.dart`, `connectivity_service.dart`, `supabase/functions/reverse-geocode/` | `@Ers8` | Alamat nullable + fallback input manual |
| `lib/features/drafts/` | `@Ers8` | Fitur Tambahan (setelah batas aman Minggu 4) |
| `test/`, `supabase/tests/` | `@Ers8` + semua anggota | Tiap PR fitur wajib menyertakan uji dasar |

---

## 4. Jadwal & Batas Aman (Minggu 2–6)

| Minggu | Milestone | `@aamsetiana` | `@BadotBae` | `@lesmanafadel` | `@Ers8` |
|---|---|---|---|---|---|
| **2** | Pondasi & Kontrak | [#1](https://github.com/aamsetiana/aspira/issues/1), [#2](https://github.com/aamsetiana/aspira/issues/2) | [#6](https://github.com/aamsetiana/aspira/issues/6) *(kerangka → sambung data)* | Mulai kerangka [#9](https://github.com/aamsetiana/aspira/issues/9) & [#10](https://github.com/aamsetiana/aspira/issues/10) | Mulai [#12](https://github.com/aamsetiana/aspira/issues/12) *(Edge Function & service)* |
| **3** | Input Laporan & Peta | [#3](https://github.com/aamsetiana/aspira/issues/3), [#4](https://github.com/aamsetiana/aspira/issues/4) | Finalisasi [#6](https://github.com/aamsetiana/aspira/issues/6), mulai [#7](https://github.com/aamsetiana/aspira/issues/7) | Selesaikan [#9](https://github.com/aamsetiana/aspira/issues/9) *(serahkan mini-map)* | Selesaikan [#12](https://github.com/aamsetiana/aspira/issues/12) |
| **4** | **Alur Status Utuh (Batas Aman)** | [#5](https://github.com/aamsetiana/aspira/issues/5) *(E2E Warga ↔ Admin)* | Selesaikan [#7](https://github.com/aamsetiana/aspira/issues/7) | Selesaikan [#10](https://github.com/aamsetiana/aspira/issues/10) | Uji RLS & regresi alur inti |
| **5** | Aspirasi, Dasbor & Tambahan | Review PR, poles UI & aksesibilitas | [#8](https://github.com/aamsetiana/aspira/issues/8) | [#11](https://github.com/aamsetiana/aspira/issues/11) | [#13](https://github.com/aamsetiana/aspira/issues/13) |
| **6** | QA 6 Platform & Demo | Uji macOS/iOS, cek Supabase H-1, latihan demo | Uji Android & 360 px | Uji Web & Windows | [#14](https://github.com/aamsetiana/aspira/issues/14) *(Linux + rekap 6 platform)* |

> **Aturan Batas Aman (Minggu 4):** Jika pada akhir Minggu 4 alur `Menunggu → Diverifikasi → Diproses → Selesai` (dan `Ditolak` dengan alasan) belum berjalan utuh dari ujung ke ujung, **hentikan seluruh fitur Tambahan** ([#13](https://github.com/aamsetiana/aspira/issues/13), grafik tambahan di [#11](https://github.com/aamsetiana/aspira/issues/11)) sampai alur inti tuntas.

---

## 5. Aturan Kerja Git & Pull Request

1. **Jangan push langsung ke `main`.** Buat branch per issue dari `main` terbaru.
2. **Tulis nomor issue di deskripsi PR** (mis. `Closes #6`) agar issue otomatis tertutup saat PR di-merge.
3. **CI wajib hijau** sebelum merge: `flutter analyze --fatal-infos`, `flutter test`, dan `./scripts/test-sql.sh` (34 uji RLS).
4. **Dilarang impor `supabase_flutter` di dalam UI (`features/*`).** Selalu lewat `core/` dan repository.
5. **Dilarang commit rahasia** (kunci Supabase, `.env`, `dart_define.json`).
6. **Aturan tampilan wajib (§7.3 & §13):** warna status selalu berlabel teks + titik warna, area sentuh tombol ≥ 48×48 dp, peringatan *"Bukan untuk darurat · Hubungi 112"* terlihat di Beranda & Formulir Lapor, dan atribusi peta selalu tampil.
7. **Review PR:** semua PR menuju `main` direview oleh `@aamsetiana`.

> **Catatan UX Peta:** Pada layar Peta interaktif ([#9](https://github.com/aamsetiana/aspira/issues/9)), mengetuk pin lokasi A/B cukup memperbarui kartu ringkas laporan yang tampil — **kamera peta tidak melompat/berpindah lokasi otomatis** agar pengguna tidak bingung. (Perubahan visual peta satelit pada berkas desain FigCraft `desain/` ditunda sesuai keputusan Lead karena hanya untuk gambaran UI/UX.)
