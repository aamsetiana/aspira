# ASPIRA — Lapor Warga dan Aspirasi

[![CI](https://github.com/aamsetiana/aspira/actions/workflows/ci.yml/badge.svg)](https://github.com/aamsetiana/aspira/actions/workflows/ci.yml)
[![Build](https://github.com/aamsetiana/aspira/actions/workflows/build.yml/badge.svg)](https://github.com/aamsetiana/aspira/actions/workflows/build.yml)

Aplikasi Flutter untuk melaporkan jalan rusak, lampu mati, dan sampah, lalu memantau penanganannya.

**Dokumen rancangan lengkap: [RANCANGAN.md](RANCANGAN.md)** · Setup Supabase live & Admin: [SETUP_SUPABASE.md](SETUP_SUPABASE.md) · Pembagian tugas: [PEMBAGIAN_TUGAS.md](PEMBAGIAN_TUGAS.md) · Tooling agent: [TOOLING.md](TOOLING.md) · Desain UI: [desain/README.md](desain/README.md)

---

## Status

| Bagian | Status |
|---|---|
| Rancangan (konsep, arsitektur, multiplatform) | ✅ selesai |
| Skema database + RLS | ✅ selesai, **34 uji lulus** |
| Scaffold 6 platform | ✅ selesai |
| Build 6 platform | ✅ terverifikasi (4 lewat CI, 2 diuji manual) |
| CI (analisis, uji, SQL, build 4 platform) | ✅ lulus, artefak tersedia |
| Fitur aplikasi (UI, alur) | ⬜ belum — mulai minggu 2 |

**Hasil build terakhir** (run [`47863117407`](https://github.com/aamsetiana/aspira/actions/runs/47863117407), commit `8c25f0b`):

| Target | Status | Artefak |
|---|---|---|
| Web | ✅ | 13,5 MB |
| Windows | ✅ | 11,5 MB |
| Linux | ✅ | 9,3 MB |
| macOS | ✅ | 50,0 MB |
| Android | ⬜ diuji manual | butuh SDK + signing |
| iOS | ⬜ diuji manual | butuh CocoaPods + signing |

CI berjalan otomatis di setiap push. Karena Flutter tidak bisa membangun Windows
dari macOS, **CI inilah yang membuktikan Windows dan Linux benar-benar bisa
dibangun**. Artefak hasil build bisa diunduh dari tab *Actions*.

---

## Prasyarat

| Alat | Versi | Catatan |
|---|---|---|
| Flutter | 3.50+ | `flutter --version` |
| Dart | 3.14+ | ikut Flutter |
| PostgreSQL | 16+ | hanya untuk menguji SQL secara lokal |
| Akun Supabase | gratis | untuk backend sungguhan |

**Status toolchain di mesin pengembangan ini** (`flutter doctor`):

| Target | Status | Yang perlu dilakukan |
|---|---|---|
| macOS | ✅ siap | — |
| Web | ❌ | Install Chrome, atau set `CHROME_EXECUTABLE` |
| Android | ❌ | `sdkmanager "cmdline-tools;latest"` lalu `flutter doctor --android-licenses` |
| iOS | ⚠️ | `brew install cocoapods` |
| Windows / Linux | ❌ | **Tidak bisa dibangun dari macOS.** Butuh mesin Windows/Linux atau CI. |

---

## Menjalankan

### 1. Siapkan Supabase

1. Buat proyek di [supabase.com](https://supabase.com).
2. Jalankan migrasi berurutan di SQL Editor:
   - `supabase/migrations/0001_initial_schema.sql`
   - `supabase/migrations/0002_rls_and_guards.sql`
   - `supabase/migrations/0003_storage_bucket.sql`
   - `supabase/migrations/0004_oauth_profile_name.sql`
3. Ambil **Project URL** dan **Publishable key** dari *Project Settings → API*.

> **Penting:** setelah `0001` dan sebelum `0002`, tabel belum terlindungi RLS.
> Jangan membuka akses publik di antara keduanya.

#### Mengaktifkan Masuk dengan Google (opsional untuk Supabase live)

1. Buka *Google Cloud Console → APIs & Services → Credentials* dan buat **OAuth 2.0 Client ID** (Web application) dengan *Authorized redirect URI*: `https://<proyek>.supabase.co/auth/v1/callback`.
2. Di dasbor Supabase, buka *Authentication → Providers → Google*, aktifkan provider, lalu masukkan **Client ID** dan **Client Secret**.
3. Di *Authentication → URL Configuration → Redirect URLs*, tambahkan:
   - `id.ac.aspira.aspira://login-callback` (iOS, macOS, Android)
   - URL origin web Anda (bila menjalankan target Web)
4. Pada mode demo lokal (`--dart-define=ASPIRA_DEMO_MODE=true`), tombol **Lanjutkan dengan Google** otomatis masuk sebagai akun warga demo tanpa konfigurasi OAuth.

### 2. Jadikan diri Anda admin

Pendaftaran selalu menghasilkan peran `warga` (ini disengaja). Untuk admin pertama,
jalankan di SQL Editor:

```sql
update profiles set peran = 'admin'
where id = (select id from auth.users where email = 'email-anda@contoh.com');
```

Setelah itu, peran hanya bisa diubah lewat dasbor Supabase.

### 3. Jalankan aplikasi

```bash
flutter pub get

flutter run \
  --dart-define=SUPABASE_URL=https://<proyek>.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<publishable-key>
```

Per platform:

```bash
flutter run -d chrome     # web
flutter run -d macos      # macOS
flutter run -d android    # Android (butuh emulator/perangkat)
flutter run -d ios        # iOS (butuh simulator + CocoaPods)
```

Untuk Windows dan Linux, jalankan di mesin yang sesuai:

```bash
flutter run -d windows    # di Windows
flutter run -d linux      # di Linux
```

**Jangan commit kunci.** Gunakan `--dart-define`, atau file `dart_define.json`
yang sudah masuk `.gitignore`.

---

## CI dan build multiplatform

Dua workflow berjalan otomatis di setiap push dan pull request:

| Workflow | Isi |
|---|---|
| **CI** (`ci.yml`) | `flutter analyze --fatal-infos`, `flutter test`, dan 34 uji RLS terhadap PostgreSQL 16 |
| **Build** (`build.yml`) | Build Web, macOS, Windows, dan Linux; artefak disimpan 14 hari |

**Kenapa CI penting di proyek ini:** Flutter tidak bisa membangun Windows dari
macOS, atau sebaliknya. CI inilah satu-satunya cara membuktikan keenam target
benar-benar bisa dibangun. Artefak hasil build bisa diunduh dari tab
*Actions → pilih run → Artifacts*.

> **Run berstatus `cancelled` itu normal.** Bila beberapa commit di-push
> beruntun, build lama dibatalkan agar tidak menumpuk di antrean (20–40 menit
> per build). Yang perlu dilihat adalah run untuk **commit terakhir**. Bila
> ingin build dari commit tertentu, jalankan lewat *Actions → Build → Run
> workflow* pada branch yang diinginkan.

Android dan iOS sengaja tidak dibangun di CI karena butuh signing dan SDK
tambahan; keduanya diuji manual (RANCANGAN §14.3).

### Dependensi native Linux

`flutter build linux` butuh paket sistem berikut. Tanpa `libsecret-1-dev`,
build gagal di tahap CMake dengan pesan
`The following required packages were not found: libsecret-1>=0.18.4`.

```bash
sudo apt-get install -y \
  clang cmake ninja-build pkg-config \
  libgtk-3-dev liblzma-dev libsecret-1-dev
```

`libsecret` dibutuhkan oleh `flutter_secure_storage_linux` (penyimpanan token).
Ini satu-satunya paket native tambahan yang dibutuhkan dependensi kita —
sudah diverifikasi dengan memeriksa `pkg_check_modules` di seluruh plugin Linux.

---

## Menguji SQL secara lokal

Tidak perlu Docker atau Supabase CLI. Cukup PostgreSQL:

```bash
./scripts/test-sql.sh
```

Skrip ini membuat database sementara, menjalankan shim Supabase, kedua migrasi,
lalu **34 pengujian perilaku RLS**. Keluar dengan kode ≠ 0 bila ada yang gagal.

Skrip juga memeriksa **jumlah** uji yang lulus, bukan hanya ada/tidaknya
kegagalan. Tanpa pemeriksaan itu, menghapus uji secara rapi (SQL tetap valid)
akan membuat skrip "lulus" dengan lebih sedikit pengujian. Bila Anda sengaja
menambah atau menghapus uji, perbarui `HARAP_LULUS` di skrip.

Yang diuji antara lain:

- Warga tidak bisa menaikkan peran sendiri
- Warga tidak bisa menulis `status_history`
- Warga tidak bisa mengubah status laporan
- Status `selesai` ditolak tanpa foto hasil
- Penolakan ditolak tanpa alasan
- `status_history` tidak bisa diubah/dihapus
- Dukungan ganda ditolak
- Laporan di luar wilayah simulasi ditolak

> **Catatan penting untuk pengembangan:** RLS memblokir UPDATE/DELETE secara
> **senyap** (0 baris terpengaruh), bukan dengan melempar error. Saat menulis
> repository, periksa jumlah baris yang dikembalikan — jangan hanya
> menangkap exception.

---

## Mengubah wilayah simulasi

Wilayah diatur di **satu tempat**: fungsi `aspira_area_bounds()` pada
`supabase/migrations/0001_initial_schema.sql`.

```sql
create or replace function aspira_area_bounds()
returns table (min_lat double precision, max_lat double precision,
               min_lng double precision, max_lng double precision)
...
  select -6.9400, -6.9150, 107.7100, 107.7350;   -- ubah di sini
```

Semua validasi pin memakai fungsi ini, jadi cukup diubah sekali. Untuk proyek
yang sudah berjalan, terapkan perubahan lewat migrasi baru — jangan edit
migrasi yang sudah dijalankan.

---

## Struktur

```
lib/
├── main.dart                 # titik masuk
├── app/
│   ├── app.dart              # widget akar
│   ├── router.dart           # go_router + redirect peran
│   ├── theme.dart            # Material 3 + warna status
│   └── breakpoints.dart      # compact / medium / expanded
├── core/
│   └── supabase.dart         # inisialisasi klien
supabase/
├── migrations/
│   ├── 0001_initial_schema.sql
│   └── 0002_rls_and_guards.sql
└── tests/
    ├── 00_supabase_shim.sql  # simulasi auth.users & auth.uid() (lokal)
    └── 01_rls_behaviour.sql  # 34 pengujian
scripts/
└── test-sql.sh
PEMBAGIAN_TUGAS.md            # pembagian tugas tim & tautan GitHub Issues
desain/                       # berkas FigCraft + skrip pembangunnya
presentasi/                   # presentasi PowerPoint proyek
dokumen/                      # dokumen proyek (PDF) + skrip pembangunnya
```

Struktur lengkap yang dituju (per fitur) ada di [RANCANGAN.md Lampiran B](RANCANGAN.md#lampiran-b--struktur-folder).

Desain antarmuka dibangun dari skrip Python di [`desain/skrip/`](desain/README.md),
bukan digambar tangan, sehingga bisa dibangun ulang dan diaudit. Presentasi
proyeknya ada di [`presentasi/`](presentasi/README.md). Dokumen proyek — ringkasan,
kemitraan pilot, model bisnis, dan diagram alur sistem — ada di
[`dokumen/`](dokumen/README.md) sebagai PDF 12 halaman yang juga dibangun dari skrip.

---

## Langkah berikutnya

| Minggu | Fokus |
|---|---|
| 2 | Autentikasi, profil, navigasi adaptif (3 bentuk), sesi Supabase |
| 3 | Formulir lapor, kamera/pemilih berkas, GPS, kompresi foto |
| 4 | Riwayat, detail, peta, kelola laporan admin — **alur status utuh** |
| 5 | Aspirasi, dasbor, fitur tambahan |
| 6 | Pengujian 6 platform, dokumentasi, latihan demo |

**Batas aman: akhir minggu 4.** Jika alur status belum utuh, hentikan semua
fitur Tambahan.

---

## Lisensi

Proyek tugas kuliah.
