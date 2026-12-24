# Dokumen ASPIRA

Dokumen proyek **12 halaman A4** dalam bahasa Indonesia: ringkasan proyek,
kemitraan pilot **Desa Cantilan** (berstatus sementara), model bisnis, dan
diagram alur sistem. Semua diagram digambar sebagai **vektor terprogram** —
bukan gambar tempelan — dan seluruh teks dibungkus serta diukur sebelum
digambar, jadi tidak ada paragraf yang terpotong.

## Berkas

| Berkas | Isi |
| --- | --- |
| `ASPIRA-dokumen.pdf` | Keluaran utama, A4, 12 halaman. |
| `skrip/buat_dokumen.py` | Pembangun dokumen — satu-satunya sumber tata letak. |
| `pratinjau/` | `p01.png`–`p12.png` hasil render PDF (110 dpi) untuk pemeriksaan visual. |

## Membangun

```sh
python3 dokumen/skrip/buat_dokumen.py
```

Prasyarat:

- `reportlab` (diuji 5.1.0) dan `PyMuPDF` untuk render pratinjau.
- Font **Inter** terpasang di `~/Library/Fonts/Inter.ttc` (rilis Inter 4.1).
  Skrip memuat subfont dari berkas koleksi itu: Regular, Italic, Medium,
  SemiBold, Bold, Bold Italic. Tanpa berkas ini skrip berhenti dengan pesan
  jelas — bukan diam-diam memakai metrik cadangan.
- `presentasi/aset/layar-beranda.png` untuk tangkapan layar di sampul.
  Berkas itu dihasilkan `presentasi/skrip/buat_ppt.py` dari render FigCraft.

Render pratinjau:

```sh
python3 - <<'EOF'
import fitz
d = fitz.open("dokumen/ASPIRA-dokumen.pdf")
for i, p in enumerate(d):
    p.get_pixmap(dpi=110).save("dokumen/pratinjau/p%02d.png" % (i + 1))
EOF
```

## Isi

| Halaman | Bagian |
| --- | --- |
| 01 | Sampul: judul, ringkasan satu paragraf, daftar isi, penulis. |
| 02 | **Ringkasan proyek** — masalah, tiga prinsip, fakta kunci, kesiapan Desember 2026. |
| 03 | **Mitra pilot Desa Cantilan** — pembagian peran, yang pasti vs asumsi, batas wilayah, lima hal yang perlu dikonfirmasi. |
| 04 | **Model bisnis** — siapa dilayani, struktur biaya, kapasitas paket gratis, alur uang. |
| 05 | Model bisnis lanjutan — tiga jalur pendanaan, risiko bisnis, yang tidak dijanjikan, urutan membuktikan model. |
| 06 | **Diagram alur sistem** — arsitektur klien → Flutter → Supabase → layanan luar, delapan tabel. |
| 07 | Alur delapan langkah satu laporan, diagram status, tabel aturan transisi, alur aspirasi. |
| 08 | Ketahanan — kegagalan per langkah, draf offline, matriks push, apa yang tetap benar. |
| 09 | Keamanan — matriks RLS per tabel, aturan lain, data yang tidak pernah disimpan. |
| 10 | Uji dan risiko — risiko demo, matriks enam platform, aksesibilitas, peringatan darurat. |
| 11 | Kriteria selesai — empat kelompok kriteria dan sepuluh skenario uji. |
| 12 | Langkah berikutnya enam minggu, indikator pilot, sumber dan kredit. |

## Cara tata letak dijaga

Skrip tidak menebak posisi dan tidak memakai tinggi kotak tetap untuk teks.

1. **Teks dibungkus dan diukur dulu.** `par()` membuat `Paragraph` ReportLab
   dengan metrik Inter asli; `tulis()` memakai `p.wrap(w, 1000)` untuk
   mendapatkan tinggi nyata, lalu mengembalikan `y` di bawahnya. Pemanggil
   wajib memakai nilai balik itu — tidak ada `y += 30` yang menebak tinggi
   paragraf.
2. **Tinggi kartu berbutir dihitung dari isinya.** `kartu_butir()` dan
   `tinggi_butir()` menjumlahkan tinggi tiap butir, jadi butir terakhir tidak
   mungkin keluar dari kotaknya.
3. **Batas bawah diuji, bukan ditaksir.** Setiap fungsi halaman mengembalikan
   `y` terakhirnya, dan `bangun()` memanggil `cek_muat()`. Kalau isi melewati
   `BAWAH` (789,9 pt), build **gagal** dengan pesan yang menyebut halaman dan
   kelebihan dalam poin. Ini yang menangkap halaman kepenuhan sebelum ada yang
   melihat teks menabrak kaki halaman.
4. **Jarak huruf selalu ditutup.** `Tc` adalah bagian dari *graphics state*
   PDF, bukan milik satu blok teks. `tulis_xy()` menutupnya dengan `0 Tc`
   setelah setiap teks ber-*tracking*; tanpa itu semua teks sesudahnya ikut
   merenggang dan tata letak yang sudah diukur jadi salah.

Pemeriksaan tambahan yang dipakai saat menyusun dokumen ini — tidak ada blok
teks yang keluar margin, dan tidak ada dua blok teks yang bertumpang tindih
lebih dari 2×2 pt:

```sh
python3 - <<'EOF'
import fitz
d = fitz.open("dokumen/ASPIRA-dokumen.pdf")
for i, p in enumerate(d):
    blok = [b for b in p.get_text("blocks") if b[6] == 0 and b[4].strip()]
    for a in range(len(blok)):
        for b in range(a + 1, len(blok)):
            A, B = blok[a], blok[b]
            ox = min(A[2], B[2]) - max(A[0], B[0])
            oy = min(A[3], B[3]) - max(A[1], B[1])
            if ox > 2 and oy > 2:
                print("p%02d tabrakan" % (i + 1), A[4][:40], B[4][:40])
EOF
```

## Diagram

Tidak ada Graphviz, tidak ada gambar tangan. Semua diagram dibangun dari
`kotak()`, `panah()`, `jalur()`, dan `tabel()`:

- **Arsitektur** (hlm. 06): empat kolom — klien, aplikasi Flutter, Supabase,
  layanan luar. Garis penuh = permintaan, garis putus-putus = arah balik.
- **Delapan langkah** (hlm. 07): kotak berurutan baris atas kiri→kanan, lalu
  baris bawah kanan→kiri dengan panah turun di ujung kanan.
- **Alur status** (hlm. 07): `Menunggu → Diverifikasi → Diproses → Selesai`
  dengan cabang `Ditolak` ke bawah. Pembukaan ulang `Ditolak → Menunggu`
  sengaja hanya dicatat di tabel aturan, bukan digambar sebagai panah balik —
  kejadiannya jarang dan selalu lewat admin, dan menggambarnya membuat diagram
  sulit dibaca.
- **Alur uang** (hlm. 04): rantai pil, bukan empat kartu.

Warna status memakai token yang sama dengan desain dan presentasi: abu
`#5E636B` (Menunggu), biru `#1D4ED8` (Diverifikasi), oranye `#A94A06`
(Diproses), hijau `#146C34` (Selesai), merah `#B42318` (Ditolak). Setiap warna
selalu berpasangan dengan label teks.

## Sumber isi dan asumsi

- **Isi teknis** diturunkan dari `RANCANGAN.md` v1.0 (§1–§18) dan
  `supabase/migrations/0001`–`0002` (tipe status, trigger transisi, RPC
  `aspira_change_report_status`).
- **Bahasa visual** mengikuti `desain/aspira-ui.figcraft`: tinta `#101828`,
  permukaan `#F2F1EF`, kartu putih, Inter satu-satunya huruf, warna utama
  sebagai tinta bukan bidang.
- **Desa Cantilan** disebut sebagai **mitra pilot sementara**. Nama dan batas
  koordinatnya **belum diverifikasi** ke sumber resmi dan belum ada dokumen
  kesepakatan. Halaman 03 memisahkan secara eksplisit mana yang sudah pasti
  dan mana yang masih asumsi; jangan menghapus pemisahan itu tanpa
  mengonfirmasi ke pihak desa lebih dulu.
- **Model bisnis** adalah usulan, bukan hasil validasi. Tiga jalur pendanaan
  (APBDes/hibah, langganan kecamatan/dinas, jasa pendampingan) ditandai
  sebagai asumsi di halaman 05.
- **Angka kapasitas** (1 GB ÷ 300 KB ≈ 3.000 foto ≈ 800–1.000 laporan)
  dihitung dari kuota Supabase yang dicatat di `RANCANGAN.md` §17, dicek
  1 Desember 2026.

## Kredit

Tangkapan layar di sampul berasal dari `presentasi/aset/layar-beranda.png`,
yang dipotong dari render FigCraft dan memuat foto contoh Wikimedia Commons.
Atribusi lengkap enam foto ada di `desain/aset/KREDIT.md` dan disebut ulang di
halaman 12 dokumen ini. Semua nama warga, alamat, dan nomor laporan di
tangkapan layar itu **fiktif**.
