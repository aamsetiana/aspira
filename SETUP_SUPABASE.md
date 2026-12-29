# Panduan Menyalakan Mode 100% Rill (Supabase Live + Login Admin)

Panduan ini menghubungkan **ASPIRA** ke proyek Supabase sungguhan **tanpa data dummy**.

---

## 1. Buat Proyek Supabase Baru

1. Masuk ke [supabase.com](https://supabase.com) dan buat proyek baru (region terdekat, mis. Singapore).
2. Catat **Project URL** dan **Publishable Key** di *Project Settings → API*.
   > Jangan pernah menaruh `service_role` key di aplikasi Flutter.

## 2. Jalankan Migrasi Database (Tanpa `seed.sql`)

Buka *SQL Editor* di dashboard Supabase lalu jalankan berurutan:

1. `supabase/migrations/0001_initial_schema.sql`
2. `supabase/migrations/0002_rls_and_guards.sql`
3. `supabase/migrations/0003_storage_bucket.sql`
4. `supabase/migrations/0004_oauth_profile_name.sql`

> **Penting:** jangan menjalankan `supabase/seed.sql` jika Anda ingin database bersih 0 data dummy.

## 3. Aktifkan Masuk dengan Google (OAuth PKCE)

1. Buka *Google Cloud Console → APIs & Services → Credentials*.
2. Buat **OAuth 2.0 Client ID** bertipe **Web application**.
3. Isi **Authorized redirect URI**:
   ```
   https://<PROJECT-REF>.supabase.co/auth/v1/callback
   ```
4. Buka *Supabase Dashboard → Authentication → Providers → Google*, aktifkan provider, lalu tempel **Client ID** dan **Client Secret**.
5. Buka *Supabase Dashboard → Authentication → URL Configuration → Redirect URLs*, lalu tambahkan:
   - `id.ac.aspira.aspira://login-callback` (iOS, macOS, Android)
   - URL web aplikasi Anda (jika menjalankan target Web)

## 4. Siapkan Akun Admin Pertama

Pendaftaran baru (Email/Kata sandi maupun Google) selalu otomatis berperan `warga` demi keamanan RLS. Untuk mempromosikan akun admin:

1. Buat akun admin melalui layar **Daftar** / **Lanjutkan dengan Google** di aplikasi (atau lewat *Authentication → Users → Add user* di Supabase Dashboard).
2. Buka `supabase/scripts/setup_admin.sql` di *SQL Editor*.
3. Ganti `'GANTI-DENGAN-EMAIL-ADMIN@CONTOH.COM'` dengan email akun admin Anda lalu klik **Run**.
4. Login kembali di halaman **Masuk** — aplikasi otomatis membuka **Panel Admin** (`/admin`).

## 5. Buat Berkas `dart_define.json` (Lokal, Jangan di-Commit)

Salin template:

```bash
cp dart_define.example.json dart_define.json
```

Lalu isi nilainya:

```json
{
  "SUPABASE_URL": "https://<PROJECT-REF>.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "<PUBLISHABLE-KEY-ANDA>",
  "ASPIRA_OAUTH_REDIRECT_URL": "id.ac.aspira.aspira://login-callback"
}
```

Berkas `dart_define.json` sudah masuk `.gitignore` agar kredensial tidak pernah ikut ter-commit.

## 6. Jalankan Aplikasi dalam Mode Rill

```bash
flutter pub get
flutter run --dart-define-from-file=dart_define.json
```

*(Bila dijalankan tanpa `dart_define.json` dan tanpa `--dart-define=ASPIRA_DEMO_MODE=true`, aplikasi akan menampilkan layar panduan konfigurasi Supabase agar tidak diam-diam memakai data dummy.)*
