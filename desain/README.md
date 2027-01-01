# Desain ASPIRA

Berkas desain UI ASPIRA, dibuat dengan [FigCraft](https://github.com/storytold/figcraft) lewat MCP headless.
Sumber kebenaran rancangan tetap **`RANCANGAN.md` §7** (layar warga/admin, arah tampilan) dan **§13**
(kontras, ukuran teks, area sentuh) — folder ini adalah wujud visualnya, bukan pengganti dokumen itu.

## Bahasa visual

**Obsidian Plum Glass (mode default Gelap) & Pearl Mauve Glass (Cerah).** Mengadaptasi estetika glassmorphism tenang:
permukaan kaca buram (`backgroundBlur` + rim tipis 1 px + bayangan netral halus) di atas cahaya ambient rose-plum & peach lembut,
aksen utama pearl-lavender (`#E4C7E3` di Gelap / `#5B3A63` deep plum di Cerah), sorotan cincin emas lembut (`#EBD98A` / `#9A6B12`),
tipografi menyeluruh **`Poppins`** (`Semi Bold` untuk judul/tombol/label aktif dan `Regular` untuk isi/metadata),
ikon vektor modern bersudut bulat (`strokeCap`/`strokeJoin: round`), serta **dock kaca terpadu dengan tombol `+` tepat di tengah**
yang terkunci di bawah viewport mobile `390×844`. Warna status selalu berpasangan dengan titik warna + label teks.

| Unsur | Aturan |
|---|---|
| Warna utama | `#E4C7E3` (Gelap, default) / `#5B3A63` (Cerah) + wadah lembut `#3A2940` / `#EADCEB` |
| Kaca & cahaya | `kaca` (`#FFFFFF17` / `#FFFFFFBA`), `kaca-tebal` (`#FFFFFF24` / `#FFFFFFDC`), `kaca-mawar` (`#B07E9F2E` / `#6E486E1A`), `kaca-garis` rim 1 px; blur dijaga ringan (`blur=16–20` pada kartu utama/dock/modal, `blur=0` pada elemen inline) di atas 2 bola cahaya ambient (`cahaya-plum`, `cahaya-hangat`) bernama seragam agar `smartAnimate` bebas lag |
| Dock mobile | Satu kapsul kaca terpadu `358×68` (`cornerRadius=34`) berisi 4 tab + tombol `+` `52×52` tepat di tengah, dipasang di luar `Area gulir` (`constraints: center/bottom`) agar selalu diam di tengah bawah saat konten digulir |
| Permukaan | `#0C0B10` halaman Gelap / `#F4EFF6` Cerah, `#16141C` / `#FFFFFF` kartu & modal |
| Sorotan aktif | Cincin status emas lembut (`sorot-emas`: `#EBD98A` / `#9A6B12`) + kartu kaca mawar |
| Radius | 8–32 dari token + `cornerSmoothing: 0.75` (squircle lembut); pil = setengah tinggi (`pil-52` → 26, `pil-68` → 34) |
| Foto | Kartu penuh gambar + scrim plum-gelap; bilah kontrol kaca buram mengapung di dalam foto Detail; **foto hero layar Masuk meluruh ke permukaan** lewat mask gradien alpha (`foto_pudar()`) sehingga tak ada garis batas keras |
| Ikon | Vector path 24×24 modern (gaya Lucide/Solar, `strokeCap`/`strokeJoin: round`); proporsi chevron `kanan` dijaga ramping (`0.55×` lebar) agar tidak menyerupai `>` keyboard |
| Gradien | Scrim pengaman kontras foto & 2 bola cahaya ambient kabur (`layerBlur`) di belakang kaca; mask gradien alpha (`maskType="alpha"`) untuk memudarkan foto hero layar Masuk ke permukaan |
| Tipografi | `Poppins` menyeluruh (`Semi Bold` 600 & `Regular` 400 — face `500` pada bundel FigCraft setara `400`) dengan `DEFAULT_LH` terukur + angka tabular (`tnum`); minimal 12 px |

## Isi

| Berkas | Isi |
|---|---|
| `aspira-ui.figcraft` | Berkas desain utama (mode default **Gelap · Obsidian Plum Glass**): 4 halaman, koleksi `M3 · ASPIRA`, prototipe interaktif |
| `mode-gelap.figcraft` | Salinan paksa mode Gelap — untuk render & pemeriksaan |
| `mode-cerah.figcraft` | Salinan paksa mode Cerah (**Pearl Mauve Glass**) — untuk render & pemeriksaan |
| `ekspor/` | PNG 2× tiap halaman, **Cerah** (`*.png`) dan **Gelap** (`*-gelap.png`) |
| `aset/` | Logo ASPIRA, enam foto contoh (Wikimedia Commons), tiga citra satelit (Esri) dan `KREDIT.md` (atribusi lisensi) |
| `skrip/` | Skrip Python pembangun desain + perkakas audit/ekspor |

## Halaman

| Halaman | Isi |
|---|---|
| **01 · Fondasi & Token** | Palet 29 token warna/kaca/cahaya (nilai Gelap **dan** Cerah ditulis di label), 5 lencana status, skala tipografi `Poppins`, radius, pratinjau langsung `Kaca buram & cahaya ambient`, kartu `Sistem gerak`, aturan yang dijaga |
| **02 · Komponen** | Tombol kaca & aksen, CTA pil `Dukung laporan ini` (`64 px`), chip filter kaca dalam baris auto-layout, tombol ikon kaca 48 dp, lencana status, isian kaca + galat, pilihan kategori kaca, cincin status melingkar, kartu foto + kartu kaca mawar, dock kaca terpadu `68 px` (`+` tepat di tengah) |
| **03 · Layar Warga** | **Semua layar mobile compact `390×844` (scrollable `Area gulir`):** **3 frame pembuka logo otomatis** (Benih → Lahir → Mengendap → Masuk), Masuk, Daftar, Beranda (+ 4 filter tab berangka & `Kartu laporan sekitar`), Lapor 5 langkah penuh (+ pratinjau peta satelit di langkah 3 & deteksi 50 m), Peta satelit gaya Google Maps (citra Esri, pin tetes air berikon tengah via `pin_peta`, titik lokasi saya, kontrol lapis/kompas/target, lembar ringkas), Detail (bilah kaca foto + state didukung + CTA tetap), Aspirasi (cincin emas + 3 tab), Profil, Laporan saya (cincin status + dock terpadu tetap), Notifikasi — plus Beranda & Detail expanded (`900×744`) dan 8 overlay kaca (termasuk pemilih jenis peta di `Overlay — Filter peta`) |
| **04 · Layar Admin** | **4 layar desktop (`1200×824`)**: Dasbor (KPI sorotan kaca mawar, grafik batang ber-track kaca, tabel transparan), Kelola laporan (+ filter state), Kelola aspirasi (+ state pilihan), Pengaturan panel — plus versi compact scrollable (`390×844`) dan 5 modal kaca overlay |

## Prototipe interaktif & animasi

Berkas `aspira-ui.figcraft` sudah dilengkapi **4 flow prototipe** dan **467 interaksi** (`skrip/proto.py`) dengan **0 target terlewat**.
Untuk menjalankannya di FigCraft:

1. Buka `desain/aspira-ui.figcraft` di **FigCraft**.
2. Pilih halaman **`03 · Layar Warga`** atau **`04 · Layar Admin`**.
3. Tekan **`Alt + Cmd + Enter`** (Present) atau **`Shift + Space`** (Preview), lalu pilih salah satu flow:

| Flow | Halaman | Mulai dari | Sorotan interaksi & animasi |
|---|---|---|---|
| **Alur Warga · Mobile** | 03 · Layar Warga | `Pembuka / compact` (iPhone 14) | Pembuka **logo** otomatis 3 tahap (benih → lahir → mengendap) yang langsung masuk ke Masuk; ketuk layar untuk mempercepat (lihat di bawah) → Masuk (email) ⇄ Daftar / Atur ulang sandi → Beranda (segmen kaca `Laporan|Progres`, kartu sorotan foto, 4 tab kategori berangka, ringkasan status, `Notifikasi`, ganti tema Gelap/Cerah) → Lapor 5 langkah + deteksi laporan serupa 50 m → Peta (3 penanda + filter) → Detail (bilah kaca foto + baris pelapor bintang emas + 3 kartu progres kaca + CTA pil `24 ⇄ 25`) → Aspirasi (cincin emas `Terbaru/Populer/Ditinjau/Selesai` + kartu kaca mawar + usulan) → Profil. |
| **Warga · Layar Lebar** | 03 · Layar Warga | `Beranda / expanded` | Navigasi dua kolom Beranda ⇄ Detail dengan `Smart Animate` + tombol ganti mode warna. |
| **Panel Admin · Desktop** | 04 · Layar Admin | `Dasbor admin` (1200×824) | Sidebar 4 menu aktif, pencarian cepat, 4 KPI (sorotan kaca mawar), 5 filter laporan, pemilihan aspirasi, modal `Ubah status` → `Status diperbarui`, modal `Tanggapan terkirim`, dan ganti mode Gelap/Cerah. |
| **Panel Admin · Mobile** | 04 · Layar Admin | `Kelola laporan / compact` | Tab `Laporan ⇄ Aspirasi` + lembar bawah `Ubah status` & konfirmasi tanggapan. |

### Logo ASPIRA

Ikon aplikasi memakai huruf A putih dengan balon percakapan pada latar plum dari [gambar pilihan](aset/logo-aspira/konsep/aspira-awal.png).
Logo horizontal mengikuti latar [cerah](aset/logo-aspira/aspira-horizontal-cerah.svg) atau [gelap](aset/logo-aspira/aspira-horizontal-gelap.svg).
Di atas foto halaman Masuk, gunakan versi gelap pada kedua tema. Pertahankan rasio 776 × 200 dan ruang kosong bawaan logo.

### Pembuka logo otomatis 3 tahap — "Benih → Lahir → Mengendap"

Tiga frame `390×844` di baris 0 halaman `03 · Layar Warga` (`bangun_pembuka()` di `skrip/page03.py`), semua dengan **nama layer identik** supaya `smartAnimate` mulus 60 fps. Pembuka kini **hanya menampilkan logo ASPIRA** — tanpa gelombang, tanpa orb layanan, tanpa kartu pratinjau. Berjalan sendiri tanpa tombol; **tidak ada jalan pintas ke Beranda** — satu-satunya jalan ke Beranda adalah tombol **`Masuk`** di layar Masuk.

| Tahap | Frame | Yang terjadi |
|---|---|---|
| 1 | `Pembuka / compact` | **Benih** · Logo selebar `76 px` mulai terlihat, halo `196 px` redup, cincin rapat (`92/132 px`), bintang emas dekat pusat, slogan belum tampak, progres `44 px`. |
| 2 | `Pembuka 2 / compact` | **Lahir** · Logo tumbuh ke `216 px`, halo melebar `320 px`, cincin `184/252 px`, tiga bintang emas menyapu keluar, slogan muncul (`0.75`), progres `104 px`. |
| 3 | `Pembuka 3 / compact` | **Mengendap** · Logo menetap di lebar `194 px`, halo `356 px` penuh, cincin `216/290 px`, bintang di orbit terluar, progres `144 px` penuh, pil `Siap · Desa Cantilan`. |

Rantai perpindahan (semua `smartAnimate`, `EASE_SILK`):

| Dari | Ke | Otomatis (`afterDelay`) | Ketuk layar |
|---|---|---|---|
| `Pembuka / compact` | `Pembuka 2 / compact` | `460 ms` jeda · `520 ms` transisi | `280 ms` (`EASE_TAB`) |
| `Pembuka 2 / compact` | `Pembuka 3 / compact` | `520 ms` jeda · `520 ms` transisi | `280 ms` (`EASE_TAB`) |
| `Pembuka 3 / compact` | `Masuk / compact` | `620 ms` jeda · `560 ms` transisi | `280 ms` (`EASE_TAB`) |

Total ± 3,3 detik dari aplikasi dibuka sampai halaman Masuk; mengetuk di mana saja mempercepat ke tahap berikutnya (tetap lewat `Masuk`, tidak pernah melompat ke Beranda).

- **Lapisan visual** · Tiga cahaya ambient, dua cincin tipis, halo gradien radial, tiga bintang emas, logo vektor, pil status, slogan, bilah progres, petunjuk ketuk dan teks `ASPIRA · Desa Cantilan`.
- **Layar Masuk:** hanya ada **`Masuk`** (→ `Beranda / compact`) dan tautan sekunder `Belum punya akun? Daftar` (→ `Daftar / compact`), plus `Lupa kata sandi?` (→ overlay). Tidak ada tombol lain yang melompat ke Beranda.

Logo vektor tampil langsung di atas cahaya ambient, tanpa blur tambahan. `motion.timeline` halaman `03` diset `fps: 60, loop: false`.

Kurva animasi cepat, halus & bebas lag (tanpa pantulan berlebih):
- `gerak/halus`: `cubic-bezier(0.22, 1.0, 0.36, 1.0)` (`280 ms`) — kedatangan layar & transisi hero ke detail.
- `gerak/tab`: `cubic-bezier(0.20, 0.90, 0.30, 1.0)` (`220 ms`) — pergeseran pil dock kaca, chip filter, pin peta & tombol dukung.
- `gerak/lembar`: `cubic-bezier(0.16, 1.0, 0.30, 1.0)` (`280 ms`) — lembar bawah, alur Lapor & dialog fokus.
- `gerak/keluar`: `easeOut` (`180 ms`) — kembali & tutup overlay (selalu lebih cepat daripada masuk).

## Variabel (koleksi `M3 · ASPIRA`)

Dua mode: **Gelap** (Mode 1 / default) dan **Cerah** (Mode 2). Semua warna (termasuk `#RRGGBBAA` transparan kaca) dan angka di lapisan diikat ke variabel ini. **75 variabel**, **7672 ikatan** lapisan (`0 gagal`).

| Grup | Isi | Jumlah |
|---|---|---|
| `warna/*` | `permukaan`, `permukaan-kartu`, `permukaan-varian`, `kaca`, `kaca-tebal`, `kaca-mawar`, `kaca-garis`, `primer`, `di-primer`, `primer-wadah`, `di-primer-wadah`, `di-primer-lemah`, `sorot-emas`, `di-permukaan`, `di-permukaan-lemah`, `di-foto`, `di-foto-lemah`, `di-foto-terang`, `garis`, `galat`, `sidebar`, `di-sidebar`, `di-sidebar-lemah`, `sidebar-aktif`, `di-sidebar-aktif`, `baris-selang`, `peringatan-teks`, `cahaya-plum`, `cahaya-hangat` | 29 |
| `status/*-teks`, `status/*-wadah` | menunggu, diverifikasi, diproses, selesai, ditolak | 10 |
| `radius/*` | `kecil` 8, `sedang` 12, `besar` 16, `lebar` 20, `kartu` 24, `panel` 28, `besar-32` 32, `pil-28/40/48/52/56/68` | 13 |
| `jarak/*` | 4, 8, 12, 16, 20, 24, 32, 48 | 8 |
| `teks/*` | 12, 14, 16, 20, 24, 28, 32 | 7 |
| `gerak/*` | `halus`, `tab`, `lembar`, `keluar` | 4 |
| `durasi/*` | `masuk` 280, `tab` 220, `lembar` 280, `keluar` 180 | 4 |

### Aturan pengikatan token (`bind.py`)

`bind.py` mempertahankan kanal alfa 8 digit (`#RRGGBBAA`) dari `variable.list` sehingga token kaca transparan ikut berpindah saat mode diubah. Urutan prioritas konteks:

1. **Swatch halaman 01** (`Swatch — <nama>`) selalu terikat persis ke namanya.
2. **`Kartu identitas`** di Profil tetap memakai `di-foto*` karena berlatar foto + lapis gelap tetap.
3. **Turunan `Foto*`** (teks/ikon/pil di atas foto) memakai `di-foto` / `di-foto-lemah` / `di-foto-terang`.
4. **`Sidebar`** admin memakai `sidebar*` / `di-sidebar*`.
5. **Konteks umum** memprioritaskan token non-sidebar (`di-permukaan*`, `permukaan*`, `kaca*`, `primer`, `di-primer`).

`warna/garis` memakai `colorAlpha` 8% dari `warna/di-permukaan` agar garis pemisah tetap tipis di kedua mode.

Tipografi: `Teks/Judul besar` (32/38, `Poppins Semi Bold`), `Teks/Judul` (28/34, `Poppins Semi Bold`), `Teks/Subjudul` (20/26, `Poppins Semi Bold`), `Teks/Isi` (16/24, `Poppins Regular`), `Teks/Isi tebal` (16/24, `Poppins Semi Bold`), `Teks/Keterangan` (14/20, `Poppins Regular`), `Teks/Label` (12/16, `Poppins Semi Bold`), `Teks/Label kecil` (12/16, `Poppins Semi Bold`).

## Membangun ulang & ekspor

Butuh FigCraft **v0.20.0+** (binari di dalam bundle aplikasi). Skrip membangun berkas dari nol — jangan mengedit `.figcraft` langsung untuk perubahan yang harus bertahan.

```bash
python3 desain/skrip/build.py           # dokumen + 4 halaman + ikat token + rapikan + fix + prototipe
python3 desain/skrip/audit.py --ketat   # gagal kalau ada temuan high di Gelap atau Cerah
python3 desain/skrip/ekspor.py          # simpan mode-gelap/mode-cerah + render 8 PNG (skala 2×)
```

Tahap `build.py`: `build_aspira.py` → `page01…page04.py` → `bind.py` → `rapikan.py` → `fix.py` → `bind.py` → `proto.py`.

## Aset foto

Enam foto contoh di `desain/aset/` berasal dari **Wikimedia Commons** (lisensi CC BY-SA 3.0/4.0 dan CC BY 3.0) dan tiga citra peta satelit (`peta-satelit.jpg`, `peta-satelit-lampu.jpg`, `peta-satelit-sampah.jpg`) berasal dari **Esri World Imagery + World Reference Overlay**. **Atribusi wajib** — rincian ada di [`aset/KREDIT.md`](aset/KREDIT.md). Semua nama warga, alamat, dan nomor laporan di desain **fiktif**.

## Status audit & pemeriksaan visual

Audit terakhir (`--ketat`, exit 0), **0 temuan `high`** di kedua mode:

- **Mode Gelap (Obsidian Plum Glass):** **98.0 / 97.0 / 95.0 / 92.0** (halaman 01–04)
- **Mode Cerah (Pearl Mauve Glass):** **98.0 / 97.0 / 95.0 / 92.0** (halaman 01–04)

Sisa temuan `medium`: `type.sizes` (7 langkah skala 12–32 pada halaman 01/03/04, 6 langkah pada halaman 02).

Perbaikan yang ditemukan lewat **inspeksi visual PNG (Gelap & Cerah)**:

1. **`Pembuka / compact` mode Cerah:** ikon, judul, slogan, dan progres awalnya terikat ke `di-foto` (putih) di atas permukaan `#F4EFF6` → diadaptasi memakai `DI_PERMUKAAN` / `LEMAH` / `PRIMER` dan aturan `bind.py` dilepas untuk `Pembuka`, sehingga mode Cerah menampilkan splash Pearl Mauve Glass yang tajam dan `0` temuan `high`.
2. **`Peta / compact` kontras pencarian & kartu penanda:** pencarian diperkuat ke `KACA_TEBAL` dengan tinta `DI_PERMUKAAN`, dan kartu penanda memakai `KARTU` + blur.
3. **Dock terpadu `+` di tengah (`lib.py`) & gulir `390×844` (`page03.py`):** kapsul dock kaca tunggal `358×68` (`cornerRadius=34`, tombol `+` `52×52` di tengah) ditempatkan di luar `Area gulir` (`overflow="vertical"`, satu child `Konten gulir` `sizingV="hug"`) dengan `constraints: center/bottom`, sehingga menu tetap diam di tengah bawah saat konten digulir (termasuk `Laporan saya`).
4. **Proporsi ikon chevron `kanan` (`lib.py`) & jarak galat (`page02.py`):** vektor `kanan` diberi lebar `0.55×` tinggi agar tampil ramping (bukan `>` melebar seperti karakter keyboard), dan label kategori `page02.py` digeser `16 px` ke bawah agar tidak mepet dengan pesan galat 2 baris.
5. **Tinggi baris Poppins (`page03.py`):** kartu `Pilihan` di `Lapor langkah 1` dan `Kartu aspirasi` di `Aspirasi` diubah ke `sizingV="hug"` agar pembungkusan teks Poppins tidak terpotong (`0 layout.clipped`).
6. **Garis batas keras foto → formulir di layar `Masuk`:** foto hero dulu berhenti mendadak di `y=280` dengan scrim pekat, sehingga tampak "terpotong" di atas latar bercahaya (paling kentara di mode Cerah). Kini `foto_pudar()` (`lib.py`) membungkus foto dalam `Lapisan pudar` berisi **mask gradien alpha** (foto meluruh ke latar) + **scrim bertingkat** yang memuncak di belakang slogan lalu habis sebelum zona pudar. Tinggi foto `420 px`, badan formulir turun ke `y=300`, lencana `y=104`, slogan `y=140`. Kontras slogan tetap **≥ 14:1** di kedua mode dan tak ada lagi garis batas (diukur per baris pada render 2×).
7. **Peta satelit gaya Google Maps & pemusatan ikon `pin_peta` (`lib.py`, `page03.py`, `proto.py`):** ikon kategori di dalam pin tetes air sebelumnya bergeser dan terpotong akibat origin path SVG saat diletakkan di frame non-auto-layout, serta halo pin aktif terpotong kotak. Kini `pin_peta()` memakai lingkaran auto-layout `24×24`/`16×16` berisi warna pasangan `ST[status]` (kontras aman di Gelap & Cerah) dan halo radial diletakkan sebagai saudara di belakang pin (`clip=False`). Pil label penanda memakai permukaan adaptif `KARTU`, atribusi `Citra © Esri, Maxar, Earthstar` dipindah ke atas scrim, `Lapor langkah 3` memakai pratinjau satelit yang seragam, `Overlay — Filter peta` memuat pemilih jenis peta (`Satelit`, `Hibrida`, `Standar`), dan semua kontrol peta baru terhubung di prototipe (`Avatar`, `lapis`, `kompas`, `target`, `Tombol fokus GPS`).

## Catatan

- FigCraft masih **alpha** (~49% paritas Figma). Jangan jadikan patokan kebenaran desain.
- MCP dikurung di folder `desain/` tanpa koneksi jaringan.
