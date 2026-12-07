# Rancangan Aplikasi Lapor Warga dan Aspirasi

> **Dokumen ini menggantikan/melengkapi** `Rancangan Aplikasi Lapor Warga dan Aspirasi.pdf` (Dec 1, 2026 · Aam Setiana).
> Perbedaan utama: cakupan platform diperluas dari **Android + Web** menjadi **enam platform Flutter**, dan seluruh keputusan teknis sudah diverifikasi terhadap versi paket yang berlaku saat ini.
> Lihat [Lampiran A](#lampiran-a--daftar-penyimpangan-dari-pdf-asli) untuk daftar penyimpangan beserta alasannya.

**Versi dokumen:** 1.0 · **Status:** rancangan, belum ada kode

---

## Daftar isi

1. [Konsep aplikasi](#1-konsep-aplikasi)
2. [Ruang lingkup dan batasan](#2-ruang-lingkup-dan-batasan)
3. [Matriks multiplatform](#3-matriks-multiplatform)
4. [Pengguna dan peran](#4-pengguna-dan-peran)
5. [Fitur](#5-fitur)
6. [Alur kerja](#6-alur-kerja)
7. [Rancangan layar](#7-rancangan-layar)
8. [Arsitektur dan teknologi](#8-arsitektur-dan-teknologi)
9. [Rancangan data](#9-rancangan-data)
10. [Keamanan](#10-keamanan)
11. [Notifikasi](#11-notifikasi)
12. [Draf offline](#12-draf-offline)
13. [Aksesibilitas dan lokalisasi](#13-aksesibilitas-dan-lokalisasi)
14. [Pengujian](#14-pengujian)
15. [Tahapan pengerjaan](#15-tahapan-pengerjaan)
16. [Risiko dan penanganan](#16-risiko-dan-penanganan)
17. [Biaya](#17-biaya)
18. [Kriteria selesai](#18-kriteria-selesai)
19. [Lampiran A — Daftar penyimpangan dari PDF asli](#lampiran-a--daftar-penyimpangan-dari-pdf-asli)
20. [Lampiran B — Struktur folder](#lampiran-b--struktur-folder)

---

## 1. Konsep aplikasi

**Lapor Warga dan Aspirasi** adalah aplikasi Flutter tempat warga melaporkan jalan rusak, lampu mati, dan sampah dengan foto dan lokasi GPS, lalu memantau penanganannya. Warga juga dapat menyampaikan aspirasi (usulan) dan mendukung usulan warga lain.

**Masalah yang dijawab:** laporan lewat obrolan atau lisan mudah tercecer, lokasinya kurang jelas, dan pelapor tidak tahu tindak lanjutnya.

**Tiga prinsip rancangan:**

| Prinsip | Arti | Konsekuensi desain |
|---|---|---|
| **Cepat** | Satu laporan selesai dalam alur singkat: foto → lokasi otomatis → kategori → kirim | Formulir bertahap, maksimal 4 langkah, tidak ada field wajib yang bisa diisi otomatis |
| **Transparan** | Setiap laporan punya status, riwayat, dan bukti penyelesaian | Tabel `status_history` bersifat *append-only*, foto hasil wajib saat status Selesai |
| **Partisipatif** | Warga mendukung laporan yang sama agar prioritas terlihat dan duplikat berkurang | Deteksi laporan serupa radius 50 m sebelum kirim; dukungan unik per akun |

**Nilai tambah dibanding laporan konvensional:** status tidak pernah "hilang" — setiap transisi tercatat dengan waktu, pelaku, dan catatan. Warga melihat garis waktu yang sama dengan yang dilihat admin.

---

## 2. Ruang lingkup dan batasan

**Termasuk:**

- Aplikasi Flutter satu basis kode untuk enam platform (lihat [§3](#3-matriks-multiplatform)).
- Autentikasi email + kata sandi, dua peran (Warga, Admin).
- Laporan: kategori, maksimal 3 foto, GPS dengan pin yang bisa digeser, deskripsi, status, riwayat.
- Peta laporan dengan penanda berwarna menurut status dan filter kategori.
- Aspirasi: usulan, dukungan, tanggapan resmi admin.
- Panel admin: verifikasi, tolak, ubah status, unggah foto hasil, kelola aspirasi.

**Tidak termasuk (batasan tugas kuliah):**

- Cakupan satu wilayah simulasi (misalnya satu desa), bukan seluruh Indonesia.
- Tidak terhubung ke sistem pemerintah mana pun — tidak ada integrasi API eksternal.
- **Bukan untuk keadaan darurat.** Teks ini wajib muncul di layar Beranda dan di formulir lapor.
- Tidak ada fitur chat, tidak ada pelaporan anonim, tidak ada moderasi komentar.

**Asumsi yang harus dikonfirmasi sebelum minggu 1:**

- Satu wilayah simulasi ditentukan (batas koordinat untuk validasi pin).
- Domain/URL web untuk demo (bisa `*.vercel.app` atau `*.pages.dev`).
- Akun Supabase dan akun Firebase (jika notifikasi push jadi dikerjakan).

---

## 3. Matriks multiplatform

Satu basis kode, enam target. **Klaim "multiplatform" hanya jujur kalau keterbatasan platform ditangani secara eksplisit** — karena itu tabel ini adalah bagian rancangan, bukan catatan teknis belaka.

### 3.1 Target platform

| Platform | Peran utama | Alasan disertakan |
|---|---|---|
| **Android** | Warga | Platform utama sesuai PDF; kamera + GPS native paling lengkap |
| **iOS** | Warga | Gratis dari sisi kode; melengkapi cakupan mobile |
| **Web** | Admin + Warga | Admin butuh layar lebar; sesuai PDF |
| **Windows** | Admin | Panel admin desktop; pengganti web saat demo offline |
| **macOS** | Admin | Panel admin desktop |
| **Linux** | Admin | Panel admin desktop |

### 3.2 Matriks dukungan fitur

Tanda ✅ = didukung penuh · ⚠️ = didukung dengan penanganan khusus · ❌ = tidak didukung, ada jalur alternatif

| Fitur | Android | iOS | Web | Windows | macOS | Linux |
|---|---|---|---|---|---|---|
| Autentikasi Supabase | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Kamera langsung | ✅ | ✅ | ⚠️ | ⚠️ | ⚠️ | ⚠️ |
| Pilih foto dari galeri/berkas | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| GPS perangkat | ✅ | ✅ | ✅ | ⚠️ | ⚠️ | ⚠️ |
| Peta (flutter_map) | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Geocoding (koordinat → alamat) | ✅ | ✅ | ❌ | ❌ | ✅ | ❌ |
| Notifikasi push | ✅ | ✅ | ⚠️ | ❌ | ✅ | ❌ |
| Draf offline | ✅ | ✅ | ⚠️ | ✅ | ✅ | ✅ |
| Deep link / URL langsung | ✅ | ✅ | ✅ | ⚠️ | ⚠️ | ⚠️ |
| Penyimpanan token aman | ✅ | ✅ | ⚠️ | ✅ | ✅ | ✅ |

### 3.3 Penanganan khusus per keterbatasan

**Kamera di desktop dan web.** `image_picker` di Windows/macOS/Linux hanya membuka pemilih berkas, bukan kamera. Desain menetapkan: **di desktop, tombol "Ambil Foto" berubah menjadi "Pilih Foto"**, dan alur tetap sah karena laporan bisa dibuat dari foto yang sudah ada. Kamera langsung di desktop hanya jika ada waktu lebih (butuh paket `camera` sebagai `cameraDelegate`).

**Geocoding tidak ada di Web/Windows/Linux.** `geocoding` hanya mendukung Android, iOS, dan macOS. Solusi berlapis:

1. **Utama — simpan koordinat, jangan bergantung pada alamat.** Kolom `alamat` bersifat *nullable*; aplikasi tetap berfungsi tanpanya.
2. **Cadangan — Edge Function `reverse-geocode`** di Supabase yang memanggil layanan geocoding pihak ketiga. Aplikasi memanggil fungsi ini, bukan SDK, sehingga semua platform dapat alamat.
3. **Terakhir — isian manual.** Warga mengetik patokan ("depan Balai Desa"). Ini juga jalur untuk kondisi sinyal buruk.

Aturan: alamat **tidak pernah** menjadi penghalang pengiriman laporan. Yang wajib hanya koordinat.

**GPS di desktop.** `geolocator` mendukung Linux/Windows/macOS, tetapi akurasi bergantung perangkat dan sering hanya berbasis IP. Karena itu **di desktop, pin peta adalah cara utama menentukan lokasi**, bukan GPS. Tombol "Gunakan lokasi saya" tetap ada sebagai kemudahan.

**Notifikasi push di Windows/Linux.** `firebase_messaging` tidak mendukung keduanya. Admin di desktop menerima pembaruan lewat **Supabase Realtime** selama aplikasi terbuka. Notifikasi push adalah fitur Tambahan, jadi ini tidak menghalangi fitur Wajib.

### 3.4 Strategi tata letak adaptif

Satu kerangka navigasi, tiga bentuk, mengikuti breakpoint Material 3:

| Lebar layar | Kelas | Navigasi | Dipakai di |
|---|---|---|---|
| < 600 px | Compact | `NavigationBar` bawah + FAB "Lapor" di tengah | Android, iOS, jendela kecil |
| 600–840 px | Medium | `NavigationRail` kiri | Tablet, jendela desktop sempit |
| ≥ 840 px | Expanded | Sidebar permanen (drawer tetap) | Web, Windows, macOS, Linux |

**Perbedaan per peran, bukan per platform.** Warga mendapat empat menu (Beranda, Peta, Aspirasi, Profil) + tombol Lapor. Admin mendapat sidebar dengan Dasbor, Laporan, Aspirasi. Pembeda perilaku adalah **peran**, sehingga aplikasi yang sama di layar lebar otomatis terasa seperti panel admin, dan di ponsel terasa seperti aplikasi warga.

---

## 4. Pengguna dan peran

| Peran | Platform utama | Hak akses |
|---|---|---|
| **Warga** | Android, iOS (mobile); Web (opsional) | Membuat laporan & aspirasi, melihat laporan publik, mendukung, melihat laporan sendiri, mengubah profil sendiri |
| **Admin/Petugas** | Web, Windows, macOS, Linux | Semua yang dilihat warga, plus verifikasi/tolak laporan, ubah status, unggah foto hasil, menanggapi aspirasi, melihat dasbor ringkasan |

**Aturan penting:** peran **tidak bisa dipilih saat mendaftar**. Peran ditetapkan admin dari dasbor Supabase. Pendaftaran selalu menghasilkan peran `warga`.

**Peran disimpan di mana?** Di tabel `profiles` (bukan di metadata auth yang bisa diubah pengguna), dan dibaca oleh kebijakan Row Level Security. Lihat [§10](#10-keamanan).

---

## 5. Fitur

### 5.1 Fitur Wajib

| Fitur | Peran | Isi | Catatan multiplatform |
|---|---|---|---|
| Daftar dan masuk | Semua | Email + kata sandi; peran menentukan menu | Sama di semua platform |
| Buat laporan | Warga | Kategori, foto (maks. 3), GPS, deskripsi | Kamera: mobile. Pilih berkas: desktop/web |
| Riwayat dan status | Warga | Daftar laporan sendiri + garis waktu status | Sama |
| Peta laporan | Semua | Penanda berwarna menurut status, filter kategori | Sama; pin bisa digeser di semua platform |
| Kelola laporan | Admin | Verifikasi, tolak, ubah status, unggah foto hasil | Paling nyaman di layar ≥ 840 px |
| Aspirasi | Warga, Admin | Kirim usulan, dukung, tanggapan resmi | Sama |

### 5.2 Fitur Tambahan

| Fitur | Peran | Isi | Prioritas |
|---|---|---|---|
| Dasbor ringkasan | Admin | Jumlah per kategori dan status, grafik | Tinggi — murah, dampak demo besar |
| Dukung laporan serupa | Warga | Saran laporan terdekat sebelum kirim (radius 50 m) | Tinggi — mengurangi duplikat |
| Notifikasi push | Warga | Pemberitahuan saat status berubah | Sedang — batasi ke Android/iOS/Web |
| Draf offline | Warga | Simpan laporan saat sinyal lemah, kirim nanti | Sedang — bernilai di lapangan |

**Urutan pengerjaan:** semua fitur Wajib dulu sampai alur status utuh, baru Tambahan. Dasbor dan "dukung laporan serupa" didahulukan karena rasio manfaat-usaha terbaik.

---

## 6. Alur kerja

### 6.1 Alur status laporan

```
                  ┌──────────────┐
                  │   Menunggu   │  ← Warga mengirim
                  └──────┬───────┘
                         │
        ┌────────────────┴────────────────┐
        │ tidak valid / duplikat          │ Admin memeriksa
        ▼                                 ▼
   ┌──────────┐                    ┌──────────────┐
   │ Ditolak  │                    │ Diverifikasi │
   │(wajib    │                    └──────┬───────┘
   │ alasan)  │                           │ Petugas menangani
   └──────────┘                           ▼
                                   ┌──────────────┐
                                   │   Diproses   │
                                   └──────┬───────┘
                                          │ Wajib foto hasil
                                          ▼
                                   ┌──────────────┐
                                   │   Selesai    │
                                   └──────────────┘
```

**Aturan transisi:**

| Dari | Ke | Syarat wajib |
|---|---|---|
| Menunggu | Diverifikasi | — |
| Menunggu | Ditolak | **Alasan wajib diisi** |
| Diverifikasi | Diproses | — |
| Diproses | Selesai | **Minimal 1 foto hasil** |
| Ditolak | Menunggu | Hanya admin, dengan catatan alasan pembukaan ulang |
| Selesai | *(final)* | Tidak bisa diubah |

Setiap perubahan status **selalu** menulis satu baris ke `status_history` berisi status baru, catatan, admin, dan waktu. Riwayat tidak pernah diubah atau dihapus — ini yang membuat prinsip "Transparan" bisa dipertanggungjawabkan.

### 6.2 Alur membuat laporan (Warga)

1. Tekan tombol **Lapor** → pilih kategori: **Jalan Rusak**, **Lampu Mati**, atau **Sampah**.
2. Ambil foto dari kamera (mobile) atau pilih dari berkas (desktop/web). Maksimal 3, otomatis dikecilkan.
3. GPS terisi otomatis. **Warga bisa menggeser pin** jika kurang tepat. Akurasi ditampilkan dalam meter.
4. Aplikasi menampilkan **laporan serupa di sekitar (radius 50 m)**. Warga bisa mendukung laporan itu **atau** tetap membuat baru.
5. Tulis deskripsi singkat → periksa ringkasan → kirim.

**Kegagalan yang harus ditangani di setiap langkah:**

- Izin kamera ditolak → tampilkan alasan + tombol buka pengaturan + jalur alternatif (pilih berkas).
- Izin lokasi ditolak → tampilkan alasan + tombol buka pengaturan + jalur alternatif (geser pin manual).
- GPS tidak akurat (> 50 m) → tampilkan peringatan, pin tetap bisa digeser.
- Internet mati saat mengirim → simpan sebagai draf, isian tidak hilang.
- Foto gagal diunggah → laporan tetap tersimpan, foto bisa dicoba ulang tanpa membuat laporan baru.

### 6.3 Alur aspirasi

1. Warga mengirim usulan (judul + isi).
2. Warga lain mendukung — **satu akun satu dukungan** per aspirasi.
3. Admin memberi tanggapan resmi dan menetapkan status: **Ditinjau**, **Diterima**, atau **Belum Dapat Dilaksanakan**.

Dukungan dihitung sebagai angka, bukan daftar nama yang ditampilkan publik. Identitas pendukung tidak ditampilkan.

---

## 7. Rancangan layar

### 7.1 Layar Warga

| Layar | Isi utama | Catatan adaptif |
|---|---|---|
| **Masuk dan daftar** | Formulir akun, pesan kesalahan yang jelas | Satu kolom; di layar lebar dipusatkan maks. 420 px |
| **Beranda** | Sapaan, ringkasan laporan saya, laporan terbaru di sekitar, **peringatan "bukan untuk darurat"** | Compact: kartu bertumpuk. Expanded: dua kolom |
| **Formulir lapor** | Langkah bertahap: kategori → foto → lokasi → deskripsi → kirim | Stepper vertikal di mobile; panel samping di desktop |
| **Peta** | Penanda laporan, filter kategori, kartu ringkas saat penanda ditekan | Kartu di bawah (mobile) atau panel samping (desktop) |
| **Detail laporan** | Foto, peta kecil, status, garis waktu, tombol dukung | Dua kolom di layar lebar |
| **Aspirasi** | Daftar terbaru dan terpopuler, formulir usulan | Daftar + panel detail di layar lebar |
| **Profil** | Data akun, laporan saya, keluar | Sama |

### 7.2 Layar Admin

| Layar | Isi utama |
|---|---|
| **Dasbor** | Angka ringkasan, grafik per kategori/status, laporan yang menunggu |
| **Kelola laporan** | Tabel dengan filter, ubah status, unggah foto hasil |
| **Kelola aspirasi** | Daftar usulan dan formulir tanggapan |

**Tata letak admin:** sidebar permanen, area kerja lebar, tabel dengan kolom: Pelapor (disamarkan), Kategori, Lokasi, Status, Waktu, Aksi. Di layar < 840 px, tabel berubah menjadi daftar kartu.

### 7.3 Arah tampilan

- **Material 3**, satu warna utama (misalnya biru tua) sebagai *seed color*.
- **Warna status konsisten dan selalu disertai label teks** — jangan pernah mengandalkan warna saja:

| Status | Warna | Label |
|---|---|---|
| Menunggu | Abu-abu | "Menunggu" |
| Diverifikasi | Biru | "Diverifikasi" |
| Diproses | Oranye | "Diproses" |
| Selesai | Hijau | "Selesai" |
| Ditolak | Merah | "Ditolak" |

- Tombol besar (minimal 48×48 dp area sentuh), bahasa sederhana, tanpa istilah teknis.
- Tampilan admin menyesuaikan layar lebar dengan menu samping.

---

## 8. Arsitektur dan teknologi

### 8.1 Gambaran sistem

```
   ┌──────────┐         ┌─────────────────────────┐        ┌────────────────────┐
   │ Android  │         │                         │        │     Supabase       │
   │ (warga)  │────────▶│    Aplikasi Flutter     │◀──────▶│ Auth: akun & peran │
   └──────────┘         │                         │        │ PostgreSQL: data   │
   ┌──────────┐         │   Tampilan (UI)         │        │ Storage: foto      │
   │   iOS    │────────▶│   State (Riverpod)      │        │ Realtime: status   │
   │ (warga)  │         │   Repository            │        │ Edge Functions     │
   └──────────┘         │   Layanan: GPS, kamera  │        └────────────────────┘
   ┌──────────┐         │                         │                  │
   │   Web    │────────▶│                         │                  ▼
   │ (admin)  │         └────────────┬────────────┘        ┌────────────────────┐
   └──────────┘                      │                     │ Firebase Cloud     │
   ┌──────────┐                      ▼                     │ Messaging          │
   │ Windows  │────────▶   ┌────────────────────┐          │ (tambahan)         │
   │ macOS    │            │  OpenStreetMap     │          └────────────────────┘
   │ Linux    │            │  Gambar peta       │
   └──────────┘            └────────────────────┘
```

Satu aplikasi Flutter, satu backend Supabase. Tidak ada server sendiri.

### 8.2 Lapisan di dalam aplikasi

Permintaan berjalan berlapis, satu arah:

```
Tampilan (Widget)  →  State (Riverpod)  →  Repository  →  Layanan perangkat / Backend
```

Aturan lapisan:

- **Widget tidak pernah memanggil Supabase langsung.** Widget hanya membaca state dan memanggil method notifier.
- **Repository adalah satu-satunya tempat yang tahu tentang Supabase.** Ini yang membuat pengujian bisa memakai repository palsu.
- **Layanan perangkat** (GPS, kamera, geocoding) dibungkus antarmuka sendiri, sehingga perbedaan platform tidak merembes ke UI. Contoh: `LocationService` punya implementasi mobile (GPS) dan desktop (pin manual).

### 8.3 Teknologi dan versi

Diverifikasi pada 7 Desember 2026. **Flutter stable 3.50.2 · Dart 3.14.2.**

| Kebutuhan | Paket | Versi | Alasan |
|---|---|---|---|
| Framework & bahasa | Flutter, Dart | 3.50.2 / 3.14.2 | Wajib mata kuliah, satu basis kode |
| State management | `flutter_riverpod` | 3.5.0 | Rapi dan mudah diuji |
| Navigasi | `go_router` | 18.1.5 | Mendukung web dan pembatasan halaman per peran |
| Backend | `supabase_flutter` | 2.18.3 | Auth, database, foto, realtime dalam satu layanan |
| Peta | `flutter_map`, `latlong2` | 8.4.0 / 0.10.1 | Tanpa kunci API berbayar |
| GPS | `geolocator` | 14.2.0 | Koordinat + permintaan izin |
| Alamat dari koordinat | `geocoding` | 5.0.1 | Android/iOS/macOS; lainnya lewat Edge Function |
| Foto | `image_picker` | 1.2.4 | Kamera + pemilih berkas |
| Kompresi foto | `flutter_image_compress` | 2.5.1 | Mengecilkan ke target ~300 KB |
| Draf offline | `hive_ce`, `connectivity_plus` | 2.24.0 / 7.3.2 | Simpan lokal, kirim saat daring |
| Grafik admin | `fl_chart` | 1.3.2 | Grafik ringkasan |
| Notifikasi | `firebase_messaging` | 17.1.0 | Push saat status berubah |
| Izin | `permission_handler` | 13.1.1 | Permintaan izin seragam |
| Token aman | `flutter_secure_storage` | 11.2.0 | Sesi login di semua platform |
| Gambar jaringan | `cached_network_image` | 4.1.1 | Cache foto agar hemat kuota |
| Model & JSON | `freezed`, `json_serializable` | 4.0.3 / 6.15.2 | Model imutabel, serialisasi aman |
| Utilitas | `path_provider`, `intl`, `uuid`, `timeago` | 2.1.6 / 0.20.3 / 4.6.0 / 3.7.1 | Berkas, format tanggal, id, waktu relatif |
| Deep link | `app_links`, `url_launcher` | 7.2.2 / 6.3.3 | Tautan laporan, buka peta eksternal |
| Alat kerja | VS Code / Android Studio, Git, GitHub, Figma | — | Koding, versi, desain |

**Catatan versi yang mudah menjebak:**

- **Riverpod 3** menghapus `FamilyNotifier`; gunakan `Notifier` terpadu. Mutasi tidak butuh code generation.
- **go_router 18** memigrasi ke `material_ui`/`cupertino_ui` dan mensyaratkan Flutter ≥ 3.44.
- **flutter_map 8.4** menandai `SimpleAttributionWidget` dan `RichAttributionWidget` sebagai *deprecated*; gunakan `SimpleAttributionLayer` dan `ExpandableAttributionLayer`.

### 8.4 Strategi navigasi dan otorisasi halaman

- Rute publik: `/masuk`, `/daftar`.
- Rute warga: `/beranda`, `/peta`, `/lapor`, `/laporan/:id`, `/aspirasi`, `/profil`.
- Rute admin: `/admin`, `/admin/laporan`, `/admin/aspirasi`.

`go_router` melakukan **redirect berbasis peran** sebelum halaman dibangun: warga yang membuka `/admin/*` diarahkan ke `/beranda`; pengguna yang belum masuk diarahkan ke `/masuk`. Ini lapisan pertama. **Lapisan kedua dan yang menentukan adalah Row Level Security** — lihat [§10](#10-keamanan).

---

## 9. Rancangan data

### 9.1 Tabel

| Tabel | Kolom utama | Hubungan | Aturan |
|---|---|---|---|
| `profiles` | `id`, `nama`, `peran` (`warga`/`admin`), `dibuat_pada` | Satu per akun (`id` = id auth) | `peran` default `warga`; hanya admin yang boleh mengubah |
| `reports` | `id`, `pelapor_id`, `kategori`, `deskripsi`, `latitude`, `longitude`, `alamat`, `status`, `dibuat_pada`, `diperbarui_pada` | Milik satu warga | `alamat` boleh kosong; `status` default `Menunggu` |
| `report_photos` | `id`, `report_id`, `jalur_file`, `jenis` (`bukti`/`hasil`), `urutan` | Banyak per laporan | `jenis=hasil` wajib ada sebelum status Selesai |
| `status_history` | `id`, `report_id`, `status`, `catatan`, `admin_id`, `dibuat_pada` | Banyak per laporan | **Append-only**; tidak ada UPDATE/DELETE |
| `report_supports` | `id`, `warga_id`, `report_id` | Unik per pasangan | Satu akun satu dukungan |
| `aspirations` | `id`, `pembuat_id`, `judul`, `isi`, `status`, `tanggapan`, `dibuat_pada` | Milik satu warga | `status`: `Ditinjau`/`Diterima`/`Belum Dapat Dilaksanakan` |
| `aspiration_supports` | `id`, `warga_id`, `aspiration_id` | Unik per pasangan | Satu akun satu dukungan |

### 9.2 Indeks yang dibutuhkan

Ini bukan optimasi dini — tanpa indeks ini, query peta dan daftar akan lambat begitu data bertambah.

| Tabel | Indeks | Untuk |
|---|---|---|
| `reports` | `(status, kategori)` | Filter peta dan daftar admin |
| `reports` | `(pelapor_id, dibuat_pada desc)` | Riwayat laporan warga |
| `reports` | `(latitude, longitude)` | Deteksi laporan serupa radius 50 m |
| `report_supports` | unik `(warga_id, report_id)` | Mencegah dukungan ganda |
| `aspiration_supports` | unik `(warga_id, aspiration_id)` | Mencegah dukungan ganda |
| `status_history` | `(report_id, dibuat_pada)` | Garis waktu |

### 9.3 Penyimpanan foto

Bucket Supabase Storage: `report-photos`.

| Aturan | Nilai |
|---|---|
| Jalur berkas | `<report_id>/<uuid>.jpg` |
| Ukuran maksimal per foto | 300 KB (target setelah kompresi) |
| Jumlah per laporan | 3 (bukti) + 2 (hasil, admin) |
| Jenis file | Hanya JPEG |
| Akses baca | Publik (foto laporan memang publik), **tanpa** metadata EXIF lokasi |

**Metadata EXIF wajib dihapus** saat kompresi. Foto dari kamera ponsel menyimpan koordinat GPS presisi tinggi; membiarkannya berarti membocorkan lokasi persis pelapor — bertentangan dengan aturan "peta dan daftar publik tidak menampilkan identitas pelapor".

### 9.4 Perhitungan kapasitas

Kuota gratis Supabase: **database 500 MB, storage 1 GB, 2 proyek aktif**. Dengan target 300 KB per foto dan 3 foto per laporan:

- 1 GB ÷ 300 KB ≈ **3.000 foto** ≈ **1.000 laporan** (foto bukti saja).
- Foto hasil dari admin menambah konsumsi; perkirakan ~800 laporan efektif.
- Database 500 MB jauh lebih dari cukup untuk 1.000 laporan + riwayat status (teksnya kecil).

Cukup untuk demo dan satu desa simulasi. **Bukan** untuk produksi.

---

## 10. Keamanan

### 10.1 Matriks Row Level Security

RLS adalah pertahanan utama. UI hanya menyembunyikan tombol; **database yang menolak**.

| Tabel | Warga (baca) | Warga (tulis) | Admin (baca) | Admin (tulis) |
|---|---|---|---|---|
| `profiles` | Milik sendiri + profil publik terbatas | Milik sendiri (`nama` saja, **bukan** `peran`) | Semua | Semua |
| `reports` | Semua (data publik) | Insert milik sendiri; update **hanya** `deskripsi` selama status `Menunggu` | Semua | Semua |
| `report_photos` | Semua | Insert untuk laporan sendiri | Semua | Semua |
| `status_history` | Semua (publik) | ❌ **Tidak boleh insert** | Semua | Insert saja |
| `report_supports` | Semua (agregat) | Insert/hapus milik sendiri | Semua | Semua |
| `aspirations` | Semua | Insert milik sendiri; update `judul`/`isi` selama `Ditinjau` | Semua | Update `status`/`tanggapan` |
| `aspiration_supports` | Semua (agregat) | Insert/hapus milik sendiri | Semua | Semua |

**Tiga aturan yang paling mudah salah:**

1. **Warga tidak boleh menulis `status_history` sama sekali.** Kalau bisa, warga dapat memalsukan "Selesai" tanpa admin.
2. **Warga tidak boleh mengubah `profiles.peran`.** Perubahan peran hanya lewat dasbor Supabase (service role) atau kebijakan khusus admin.
3. **Admin tidak boleh mengubah `reports.status` tanpa menulis `status_history`.** Jalankan keduanya dalam satu transaksi (fungsi database), bukan dua panggilan terpisah dari aplikasi.

### 10.2 Aturan keamanan lain

- **Kunci rahasia (service role) tidak pernah disimpan di aplikasi.** Hanya `anon key` yang ada di klien — itu memang dirancang publik, dan RLS yang melindunginya.
- **Peran admin ditetapkan dari dasbor Supabase**, tidak bisa dipilih saat mendaftar.
- **Peta dan daftar publik tidak menampilkan identitas pelapor.** Nama pelapor tidak ikut dalam respons daftar; admin melihatnya lewat tampilan terpisah.
- **Izin kamera dan lokasi diminta saat dipakai**, disertai alasan singkat ("Kami butuh lokasi untuk menandai titik kerusakan").
- **Validasi koordinat** terhadap kotak batas wilayah simulasi; tolak koordinat di luar area.
- **Rate limit** pembuatan laporan (misalnya maks. 5 per jam per akun) untuk menahan spam.
- **Tidak ada rahasia di repo.** Variabel lingkungan untuk kunci; `*.env` masuk `.gitignore`.

---

## 11. Notifikasi

Notifikasi push adalah **fitur Tambahan** dan bergantung pada perubahan status.

**Alur:** admin mengubah status → trigger database memanggil Supabase Edge Function → fungsi mengirim pesan lewat Firebase Cloud Messaging → perangkat warga menerima notifikasi.

**Isi notifikasi:** judul laporan + status baru, tanpa data pribadi. Contoh: *"Laporan jalan rusak Anda kini Diproses."*

**Matriks platform:**

| Platform | Push | Alternatif |
|---|---|---|
| Android, iOS | ✅ | — |
| Web | ⚠️ | Push browser; butuh service worker dan izin |
| macOS | ✅ | — |
| Windows, Linux | ❌ | Realtime Supabase saat aplikasi terbuka |

**Keputusan rancangan:** notifikasi **tidak boleh** menjadi satu-satunya cara mengetahui perubahan status. Garis waktu di detail laporan selalu jadi sumber kebenaran, dan itu bekerja di semua platform tanpa Firebase.

---

## 12. Draf offline

Fitur Tambahan, tapi desainnya memengaruhi arsitektur sehingga harus diputuskan sejak awal.

**Perilaku:**

1. Saat warga mengirim dan jaringan tidak tersedia, laporan disimpan lokal sebagai draf dengan status `menunggu_kirim`.
2. Draf muncul di Beranda dengan penanda jelas ("Belum terkirim").
3. Saat koneksi kembali (`connectivity_plus`), draf dikirim otomatis, atau warga menekan "Kirim sekarang".
4. Setelah terkirim, draf dihapus lokal dan diganti laporan asli dari server.

**Yang disimpan lokal:** isian formulir, jalur foto sementara, koordinat, kategori. **Bukan** token sesi (itu di `flutter_secure_storage`).

**Batasan:** draf tidak menyelesaikan konflik. Jika laporan yang sama sudah dikirim dari perangkat lain, keduanya akan ada — inilah alasan "dukung laporan serupa" dan verifikasi admin tetap penting.

---

## 13. Aksesibilitas dan lokalisasi

| Aspek | Ketetapan |
|---|---|
| Bahasa | Indonesia, sederhana, tanpa istilah teknis |
| Ukuran teks | Menghormati pengaturan sistem; tidak ada teks lebih kecil dari 12 sp |
| Area sentuh | Minimal 48×48 dp |
| Kontras | Minimal 4.5:1 untuk teks normal (WCAG AA) |
| Warna status | **Selalu disertai label teks**, tidak pernah warna saja |
| Pembaca layar | Setiap gambar punya label; ikon tombol punya `tooltip`/semantik |
| Fokus keyboard | Wajib berfungsi penuh di Web dan desktop (admin memakai keyboard) |
| Format tanggal | `intl` dengan locale `id_ID` |

---

## 14. Pengujian

### 14.1 Jenis pengujian

| Jenis | Cakupan | Alat |
|---|---|---|
| Unit | Repository, model, logika status, validasi | `flutter_test` |
| Widget | Formulir lapor, kartu laporan, garis waktu, matriks izin | `flutter_test` |
| Integrasi | Alur penuh: lapor → verifikasi → selesai | `integration_test` |
| Manual multiplatform | Enam target, minimal satu kali per platform | Daftar periksa |

### 14.2 Skenario uji utama

Wajib lulus sebelum dikumpulkan:

1. **Alur utama** — warga membuat laporan, admin memproses, warga melihat status **Selesai**.
2. **Izin ditolak** — izin lokasi atau kamera ditolak; aplikasi memberi petunjuk dan jalur alternatif, tidak *crash*.
3. **Internet mati saat mengirim** — data isian tidak hilang; tersimpan sebagai draf.
4. **Pembatasan peran** — warga tidak bisa membuka halaman admin atau mengubah status. Diuji di UI **dan** langsung ke database (RLS).
5. **Foto hasil wajib** — admin tidak bisa menetapkan Selesai tanpa mengunggah foto hasil.
6. **Alasan wajib saat menolak** — tombol Tolak tidak aktif sampai alasan diisi.
7. **Dukungan ganda** — akun yang sama tidak bisa mendukung laporan yang sama dua kali.
8. **Laporan serupa** — radius 50 m menampilkan saran yang benar, dan warga bisa memilih tetap membuat baru.
9. **Pin digeser** — koordinat yang dikirim adalah posisi pin terakhir, bukan posisi GPS awal.
10. **Tampilan adaptif** — pada 360 px, 800 px, dan 1440 px, navigasi berubah sesuai breakpoint dan tidak ada elemen terpotong.

### 14.3 Matriks uji multiplatform

Minimal sekali per platform, dengan hasil dicatat:

| Platform | Masuk | Lapor + foto | Peta | Panel admin | Catatan |
|---|---|---|---|---|---|
| Android | ☐ | ☐ | ☐ | — | Target utama |
| iOS | ☐ | ☐ | ☐ | — | |
| Web | ☐ | ☐ | ☐ | ☐ | |
| Windows | ☐ | ☐ (pilih berkas) | ☐ | ☐ | |
| macOS | ☐ | ☐ (pilih berkas) | ☐ | ☐ | |
| Linux | ☐ | ☐ (pilih berkas) | ☐ | ☐ | |

---

## 15. Tahapan pengerjaan

Perkiraan **enam minggu**; sesuaikan dengan tenggat dan jumlah anggota tim.

| Minggu | Pekerjaan | Hasil yang bisa ditunjukkan |
|---|---|---|
| **1** | Finalisasi kebutuhan, desain Figma, siapkan Supabase (tabel, RLS, storage), scaffold enam platform | Desain dan tabel siap; aplikasi kosong berjalan di 6 platform |
| **2** | Akun, peran, navigasi adaptif, kerangka tiga bentuk | Masuk sesuai peran; navigasi berubah menurut lebar layar |
| **3** | Formulir lapor, kamera/pemilih berkas, GPS, kompresi foto | Laporan tersimpan dengan foto + koordinat |
| **4** | Riwayat, detail, peta, kelola laporan admin | **Alur status utuh** (Menunggu → Selesai) |
| **5** | Aspirasi, dasbor, fitur tambahan | Fitur lengkap |
| **6** | Pengujian enam platform, perbaikan, dokumentasi, latihan demo | Siap dikumpulkan |

**Titik kritis:** akhir minggu 4 adalah batas aman. Jika alur status belum utuh di minggu 4, **hentikan semua fitur Tambahan** dan selesaikan alur inti. Fitur Tambahan tidak bernilai jika alur utama belum bisa didemokan.

**Pembagian kerja yang disarankan (3 orang):**

- **Orang 1 — Data & keamanan:** skema, RLS, storage, repository, pengujian unit.
- **Orang 2 — UI warga:** formulir, beranda, detail, aspirasi, komponen adaptif.
- **Orang 3 — UI admin & peta:** panel admin, dasbor, peta, filter.

Semua orang memegang satu platform tambahan untuk verifikasi (mis. Orang 1: Linux, Orang 2: iOS, Orang 3: Windows).

---

## 16. Risiko dan penanganan

| Risiko | Dampak | Penanganan |
|---|---|---|
| **GPS kurang akurat** | Pin salah tempat | Tampilkan akurasi dalam meter; pin bisa digeser; di desktop pin jadi cara utama |
| **Kuota foto habis** | Laporan baru gagal unggah | Batasi 3 foto; kompres ke ~300 KB; hapus EXIF; pantau kuota |
| **Laporan palsu atau ganda** | Data kotor, prioritas salah | Verifikasi admin + saran laporan serupa radius 50 m + rate limit |
| **Proyek Supabase dijeda** | Demo gagal total | Proyek dijeda setelah seminggu minim aktivitas — **buka sehari sebelum demo**, dan siapkan proyek cadangan |
| **Waktu tidak cukup** | Fitur Tambahan terbengkalai | Selesaikan fitur Wajib dulu; kunci lingkup di minggu 1 |
| **Geocoding tidak tersedia di Web/desktop** | Alamat kosong | Alamat *nullable*; Edge Function sebagai cadangan; isian manual sebagai jalan terakhir |
| **Kamera desktop tidak ada** | Tidak bisa foto langsung | Tombol berubah jadi "Pilih Foto"; alur tetap sah |
| **Push tidak ada di Windows/Linux** | Admin lewat notifikasi | Realtime Supabase + garis waktu sebagai sumber kebenaran |
| **Perbedaan tampilan antar platform** | Demo tidak konsisten | Uji matriks §14.3; satu set komponen bersama, bukan kode terpisah per platform |
| **RLS salah tulis** | Data bocor atau warga bisa ubah status | Uji langsung ke database, bukan hanya lewat UI; tinjau kebijakan sebelum demo |

---

## 17. Biaya

Dicek 1 Desember 2026.

| Layanan | Paket gratis | Batas yang perlu diingat |
|---|---|---|
| **Supabase** | Database 500 MB, storage 1 GB, 2 proyek aktif | **Proyek dijeda setelah seminggu minim aktivitas** — aktifkan kembali sebelum demo |
| **Firebase Cloud Messaging** | Gratis | Hanya untuk push (Tambahan) |
| **OpenStreetMap** | Gratis | Wajib isi identitas aplikasi, tampilkan atribusi, hindari pemakaian berat |
| **Flutter, Supabase SDK, semua paket** | Gratis / open source | — |

**Kenapa bukan Firebase sebagai backend utama:** Cloud Storage Firebase mewajibkan paket Blaze dengan akun penagihan. Supabase memberi database + storage + auth + realtime dalam satu paket gratis tanpa kartu kredit.

**Aturan pakai OpenStreetMap yang wajib dipatuhi:**

1. Isi identitas aplikasi di *user agent* (`flutter_map` menyediakan `userAgentPackageName`).
2. Tampilkan atribusi "© OpenStreetMap contributors" — **selalu terlihat**, bukan tersembunyi di menu.
3. Jangan lakukan permintaan berlebihan; cache tile, jangan muat ulang saat pin bergeser.

Melanggar aturan ini bisa membuat akses tile diblokir, dan itu mematikan fitur Peta saat demo.

---

## 18. Kriteria selesai

Aplikasi dinyatakan selesai jika **semua** poin berikut terpenuhi:

**Fungsional**

- [ ] Warga bisa mendaftar, masuk, dan membuat laporan dengan foto + koordinat.
- [ ] Alur status Menunggu → Diverifikasi → Diproses → Selesai berjalan utuh dengan riwayat tercatat.
- [ ] Penolakan wajib beralasan; status Selesai wajib berfoto hasil.
- [ ] Peta menampilkan penanda berwarna menurut status dengan filter kategori.
- [ ] Aspirasi bisa dikirim, didukung (satu akun satu dukungan), dan ditanggapi admin.
- [ ] Warga hanya melihat dan mengubah datanya sendiri; admin tidak bisa diakses warga.

**Multiplatform**

- [ ] Aplikasi berjalan di **keenam** platform tanpa *crash*.
- [ ] Navigasi berubah benar pada tiga breakpoint.
- [ ] Fitur yang tidak tersedia di suatu platform punya jalur alternatif yang berfungsi (§3.2).
- [ ] Matriks uji §14.3 terisi lengkap.

**Keamanan**

- [ ] RLS diuji langsung ke database, bukan hanya lewat UI.
- [ ] Warga tidak bisa menulis `status_history` atau mengubah `peran`.
- [ ] Tidak ada kunci service role di kode aplikasi.
- [ ] EXIF dihapus dari foto yang diunggah.

**Kualitas**

- [ ] Sepuluh skenario uji §14.2 lulus.
- [ ] Tidak ada teks yang terpotong di 360 px.
- [ ] Kontras memenuhi WCAG AA; warna status selalu berlabel teks.
- [ ] Peringatan "bukan untuk keadaan darurat" terlihat di Beranda dan formulir lapor.

**Dokumentasi**

- [ ] README berisi cara menjalankan di enam platform.
- [ ] Skema database dan kebijakan RLS terdokumentasi.
- [ ] Akun demo (warga + admin) tersedia dan diuji sehari sebelum presentasi.

---

## Lampiran A — Daftar penyimpangan dari PDF asli

Bagian ini mencatat setiap tempat dokumen ini berbeda dari PDF, beserta alasannya. Berguna saat ditanya "kenapa tidak sama dengan rancangan awal".

| # | PDF asli | Rancangan ini | Alasan |
|---|---|---|---|
| 1 | Android (warga) + Web (admin) | Enam platform: Android, iOS, Web, Windows, macOS, Linux | Permintaan eksplisit "multiplatform". iOS gratis dari sisi kode; desktop memperkuat panel admin. |
| 2 | Geocoding "Android saja" | Android, iOS, macOS via SDK; Web/Windows/Linux via Edge Function atau isian manual | `geocoding` 5.0.1 hanya mendukung tiga platform itu. Klaim multiplatform harus punya jalur untuk sisanya. |
| 3 | Kamera di semua platform | Kamera langsung di mobile; pemilih berkas di desktop/web | `image_picker` di desktop hanya membuka pemilih berkas tanpa `cameraDelegate`. |
| 4 | Tombol Lapor "di tengah" menu bawah | FAB tengah di compact; sidebar di expanded | Di layar lebar, menu bawah tidak sesuai Material 3 dan menyia-nyiakan ruang. |
| 5 | Tidak menyebut penghapusan EXIF | EXIF wajib dihapus | Foto kamera menyimpan koordinat presisi tinggi; itu membocorkan lokasi pelapor dan bertentangan dengan aturan anonimitas. |
| 6 | Tidak menyebut indeks database | Enam indeks ditetapkan (§9.2) | Query peta, riwayat, dan deteksi radius 50 m akan lambat tanpa indeks. |
| 7 | Tidak menyebut rate limit | Maks. 5 laporan/jam per akun | Menahan spam tanpa menambah moderasi manual. |
| 8 | Tidak menyebut transaksi status | Perubahan status + riwayat dalam satu transaksi | Mencegah status berubah tanpa jejak audit. |
| 9 | Tidak menyebut matriks platform | Matriks dukungan fitur per platform (§3.2) | "Multiplatform" tanpa matriks hanya klaim; matriks membuat keterbatasan jujur dan teruji. |
| 10 | Tidak menyebut strategi navigasi peran | Redirect berbasis peran + RLS sebagai lapisan kedua | UI saja tidak cukup; database harus menolak. |
| 11 | Versi paket tidak disebut | Semua versi diverifikasi 7 Des 2026 | Mencegah tim memakai API usang (Riverpod 3, go_router 18, flutter_map 8 punya *breaking changes*). |
| 12 | Tidak menyebut `app_links`, `url_launcher`, `freezed`, `cached_network_image`, `flutter_secure_storage`, `flutter_image_compress` | Ditambahkan | Dibutuhkan untuk deep link web, model aman, cache foto, token aman, dan kompresi. |

---

## Lampiran B — Struktur folder

Struktur yang disarankan, mencerminkan pemisahan lapisan §8.2. Fitur dikelompokkan per domain, bukan per jenis file.

```
lib/
├── main.dart
├── app/
│   ├── router.dart              # go_router + redirect peran
│   ├── theme.dart               # Material 3, warna status
│   └── breakpoints.dart         # compact / medium / expanded
├── core/
│   ├── supabase.dart            # inisialisasi klien
│   ├── result.dart              # tipe hasil (sukses/gagal)
│   └── errors.dart              # pemetaan error ke pesan Indonesia
├── services/
│   ├── location_service.dart    # antarmuka + implementasi mobile/desktop
│   ├── camera_service.dart      # kamera vs pemilih berkas
│   ├── geocoding_service.dart   # SDK vs Edge Function
│   └── connectivity_service.dart
├── features/
│   ├── auth/                    # masuk, daftar, profil
│   ├── reports/                 # lapor, riwayat, detail, peta
│   ├── aspirations/
│   ├── admin/                   # dasbor, kelola laporan, kelola aspirasi
│   └── drafts/                  # draf offline
└── shared/
    ├── widgets/                 # tombol, kartu, badge status
    └── models/                  # freezed + json_serializable

supabase/
├── migrations/                  # skema, indeks, RLS
├── functions/                   # reverse-geocode, push
└── seed.sql                     # data demo
```

**Aturan yang dijaga struktur ini:**

- `features/*` tidak pernah mengimpor `supabase_flutter` langsung — hanya lewat `core` dan repository.
- `services/*` menyembunyikan perbedaan platform; UI tidak tahu apakah sedang di Android atau Windows.
- `shared/widgets` adalah satu-satunya sumber komponen, sehingga tampilan konsisten di enam platform.

---

*Rancangan ini adalah dokumen hidup. Setiap penyimpangan baru dari PDF harus ditambahkan ke Lampiran A.*
