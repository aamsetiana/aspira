# Presentasi ASPIRA

Presentasi PowerPoint 18 slide tentang proyek ASPIRA: masalah, alur kerja,
sistem desain, layar warga dan admin, keamanan, serta tahapan. Semua tangkapan
layar berasal dari berkas desain FigCraft di `../desain/`, jadi presentasi dan
desain tidak bisa berbeda diam-diam: mengubah desain lalu membangun ulang
presentasi akan memperbarui gambarnya.

## Berkas

| Berkas | Isi |
| --- | --- |
| `ASPIRA-presentasi.pptx` | Keluaran utama, 16:9, 18 slide. |
| `skrip/buat_ppt.py` | Pembangun presentasi — satu-satunya sumber tata letak. |
| `aset/` | Potongan gambar dari render FigCraft (dihasilkan skrip, bukan manual). |
| `pratinjau/` | `aspira.pdf` + `s01.png`–`s18.png` hasil render PowerPoint. |

## Membangun

```sh
python3 presentasi/skrip/buat_ppt.py
```

Prasyarat:

- `python-pptx` (`pip install python-pptx`), `Pillow`, `PyMuPDF` untuk pratinjau.
- Font **Inter** terpasang di `~/Library/Fonts/Inter.ttc` (rilis Inter 4.1).
  Skrip mengukur teks dengan metrik font asli; tanpa font ini tata letak
  dihitung dengan metrik cadangan dan judul bisa menabrak paragraf.
- Render FigCraft yang sudah diekspor di `../desain/ekspor/*.png` (skala 2×).
  Kalau desain berubah, ekspor ulang dulu:

```sh
/Applications/FigCraft.app/Contents/MacOS/figcraft-cli render \
  desain/aspira-ui.figcraft -o desain/ekspor/03-layar-warga.png \
  --scale 2 --page "03 · Layar Warga"
```

## Cara tata letak dihitung

Skrip tidak menebak posisi. Setiap teks diukur dengan metrik Inter asli
(`tinggi_in()`, `lebar_pt()`), lalu tinggi kotak dihitung dari hasil ukur itu,
termasuk `line_spacing` PowerPoint yang mengalikan tinggi baris intrinsik
Inter (`LH = 1.22`). Karena itu judul, paragraf, dan kaki halaman tidak
bertabrakan meski teksnya diganti.

Aset layar dipotong dari render memakai koordinat `absoluteBounds` tiap bingkai
di `../desain/skrip/page03.py` dan `page04.py` (lihat `siapkan_aset()`).
Sudut bingkai diganti warna latar slide lewat masker ber-radius, sehingga latar
halaman FigCraft (`#E7E5E1`) tidak muncul sebagai kotak di sudut. Gambar layar
dibuat kotak penuh (tanpa alpha) karena tepi transparan di PDF PowerPoint selalu
menyisakan garis tipis; layar mode gelap memakai latar slide gelap, layar mode
cerah memakai latar terang.

Spesimen tipografi digambar langsung dengan Inter, bukan tangkapan layar, agar
tajam di semua resolusi.

## Merender pratinjau

PowerPoint dipakai sebagai renderer (tidak ada LibreOffice di mesin ini):

```sh
osascript <<'EOF'
tell application "Microsoft PowerPoint"
  activate
  open POSIX file "/path/ke/ASPIRA/presentasi/ASPIRA-presentasi.pptx"
  save active presentation in POSIX file "/path/ke/ASPIRA/presentasi/pratinjau/aspira.pdf" as save as PDF
  close active presentation saving no
end tell
EOF

python3 - <<'EOF'
import fitz
doc = fitz.open("presentasi/pratinjau/aspira.pdf")
for i, p in enumerate(doc):
    p.get_pixmap(dpi=110).save("presentasi/pratinjau/s%02d.png" % (i + 1))
EOF
```

Proses ini butuh 1–2 menit karena PowerPoint harus dibuka lebih dulu.

## Urutan slide

| # | Slide | Isi |
| --- | --- | --- |
| 01 | Sampul | Judul, ringkasan satu paragraf, layar beranda |
| 02 | Konteks | Tiga masalah: tercecer, lokasi kabur, tanpa tindak lanjut |
| 03 | Prinsip | Tiga patokan keputusan data dan tampilan |
| 04 | Platform | Flutter multiplatform, satu basis kode |
| 05 | Alur kerja | Status tidak bisa hilang; append-only |
| 06 | Fondasi visual | 22 token warna, radius, tipografi |
| 07 | Komponen | Kartu, isian, tombol, chip, ikon, lencana, nav |
| 08 | Layar warga 1 | Masuk, beranda, formulir, detail |
| 09 | Layar warga 2 | Peta, aspirasi, profil |
| 10 | Adaptif | Beranda & detail expanded (≥ 840 px) |
| 11 | Layar admin | Dasbor, kelola laporan, kelola aspirasi |
| 12 | Mode gelap | 58 variabel punya nilai Cerah & Gelap |
| 13 | Arsitektur | Lapisan aplikasi, data, layanan |
| 14 | Keamanan | Row Level Security, bukan tombol tersembunyi |
| 15 | Privasi | EXIF, data pribadi, kunci service role |
| 16 | Tahapan | Urutan pengerjaan |
| 17 | Penutup | Ringkasan + layar beranda mode gelap |
| 18 | Kredit | Atribusi enam foto Wikimedia (CC BY / CC BY-SA) |

## Kredit foto

Enam foto contoh berasal dari Wikimedia Commons (CC BY / CC BY-SA). Atribusi
lengkap ada di `../desain/aset/KREDIT.md`; lisensi tersebut mewajibkan
pencantuman sumber, jadi jangan hapus berkas itu saat memakai presentasi ini
di luar lingkungan proyek.
