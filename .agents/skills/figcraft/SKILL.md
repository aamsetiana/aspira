---
name: figcraft
description: "Merancang UI ASPIRA lewat FigCraft MCP headless: membuat frame, mengikat token variabel, mengaudit desain, mengekspor PNG. Pakai saat user minta tambah/ubah layar desain, memperbarui desain/aspira-ui.figcraft, atau memeriksa jarak/kontras/tipografi desain. Jangan pakai untuk menulis kode Flutter."
argument-hint: "<layar yang mau dibuat/diubah> | audit | ekspor"
metadata:
  opencode/slash: "true"
---

# FigCraft — desain ASPIRA lewat MCP

Berkas desain proyek ini: **`desain/aspira-ui.figcraft`** (4 halaman), hasil ekspor di **`desain/ekspor/`**, skrip pembangun di **`desain/skrip/`**.

FigCraft adalah **alat desain**, bukan agent skill pihak ketiga: agent mengendalikannya lewat **MCP** (JSON-RPC di stdin/stdout). Semua kerja desain terjadi di folder `desain/` — MCP dikurung di sana.

## Kapan dipakai

- Menambah layar/komponen baru ke `desain/aspira-ui.figcraft`.
- Memperbarui desain setelah `RANCANGAN.md` berubah.
- Memeriksa jarak, radius, kontras, tipografi sebelum implementasi Flutter.
- Menghasilkan PNG untuk dokumen, `diskusi/`, atau lampiran PR.

**Bukan** untuk menulis kode Flutter — desain dulu, implementasi belakangan.

## Sumber kebenaran desain

Baca dulu, jangan mengarang:

| Dokumen | Bagian |
|---|---|
| `RANCANGAN.md` | §7.1 layar warga, §7.2 layar admin, §7.3 arah tampilan (Material 3, warna status selalu berlabel), §3 multiplatform/adaptif |
| `desain/README.md` | isi halaman, daftar variabel, cara ekspor |
| `desain/skrip/lib.py` | token warna/jarak/radius/tipografi yang sudah dipakai |

Aturan yang tidak boleh dilanggar:

1. **Warna status selalu berpasangan dengan label teks** — jangan andalkan warna saja.
2. **Satu warna utama** (`warna/primer`) untuk aksi; warna status hanya untuk status.
3. **Area sentuh minimal 48×48 dp**; tombol utama lebar penuh di jangkauan jempol.
4. **Setiap layar punya versi compact (< 600 px) dan expanded (≥ 840 px).**
5. **Semua warna dan angka diikat ke variabel** — jangan tinggalkan nilai lepas.
6. Bahasa isi desain: **Indonesia**, sederhana, tanpa istilah teknis.

## Alur kerja

### 1. Bangun ulang (paling aman)

Skrip di `desain/skrip/` membangun seluruh berkas dari nol. Ini jalur utama — hasilnya bisa diulang dan di-review lewat diff.

```bash
python3 desain/skrip/build.py     # dokumen + 4 halaman + bind + rapikan + fix + bind
python3 desain/skrip/audit.py     # ringkasan temuan per halaman, mode Cerah DAN Gelap
python3 desain/skrip/audit.py --ketat   # gagal kalau ada temuan high
```

`audit.py` mengaudit kedua mode warna lalu mengembalikan mode ke Cerah **tanpa menyimpan berkas**, supaya build tetap
reproducible (SHA-256 sama tiap build) dan audit tidak diam-diam mengubah desain.

Untuk menambah layar: tambahkan fungsinya di `page03.py`/`page04.py`, lalu jalankan `build.py`.

### 2. Ubah langsung lewat MCP (untuk eksperimen)

Server MCP dijalankan agent lewat `.mcp.json` (Claude Code) dan `opencode.json` (OpenCode) — keduanya memanggil
`desain/skrip/mcp.sh`, yang menetapkan root baca/tulis ke `desain/` repo ini. Perintah yang tersedia dibaca dengan tool
`list_commands` — **jangan menebak nama perintah**; daftarnya panjang dan berubah antar versi.

Urutan yang terbukti bekerja:

```
list_commands                      → cari id perintah + parameternya
open_file {path: absolut}          → buka desain/aspira-ui.figcraft
page.list / page.select            → pilih halaman
create_node {type, parent, x, y, width, height, name, props}
run_command {command: "design.audit", params: {scope: "page"}}
run_command {command: "design.fix",   params: {scope: "page", dryRun: true}}
export {path: absolut.png, format: "png", scale: 2}
save_file {path: absolut}
```

Untuk pekerjaan yang harus bertahan, **ubah skripnya**, bukan hanya berkas `.figcraft` — kalau tidak, build berikutnya menimpa perubahan manual.

## Jebakan teknis

- **Properti dibungkus `props`** — bukan datar: `{"props": {"fill": "#1B3A6B", "cornerRadius": 12}}`.
- **`fontWeight` harus angka** (400/500/600/700), bukan string `"Bold"`.
- **`x`/`y` relatif ke induk**, bukan koordinat halaman.
- **Path harus absolut.** MCP me-resolve path relatif terhadap CWD proses server, bukan root otomatis — path relatif akan ditolak.
- **`--headless` wajib dua root**: `--automation-read-root` dan `--automation-write-root`, keduanya `desain/`.
- **Ekspor pakai `path`**, bukan `out`.
- **`export` tanpa `--page`/`--node` menghasilkan PNG transparan.** Untuk render halaman penuh dengan latar:
  ```bash
  figcraft-cli render desain/aspira-ui.figcraft -o desain/ekspor/03-layar-warga.png \
    --scale 2 --page "03 · Layar Warga"
  ```
- **Ellipse tidak bisa punya anak.** Untuk lingkaran berisi teks/ikon, pakai `frame` + `cornerRadius` = setengah tinggi.
- **`radius` "pil" dihitung tepat setengah tinggi.** Nilai 999 dilaporkan `radius.off-scale`; pakai tinggi/2 (token `radius/pil-28` = 14, `radius/pil-40` = 20).
- **`variable.bind` untuk warna teks memakai `fills/0/color`**, bukan `text` (kalau salah, isi teks tertimpa nilai warna — pernah terjadi, dan tidak bisa di-undo setelah `save_file`).
- **Latar halaman juga bisa diikat**: `page.setBackground {id, color: {$var: "warna/permukaan"}}`. Tanpa ini, mode Gelap gagal kontras karena latar tetap terang. `get_node`/`inspect_document` tidak menampilkan ikatan latar halaman — verifikasi lewat `get_node` setelah `variable.setMode`, atau buka ZIP-nya dan lihat `bound.background`.
- **Warna bernama sama bisa beda peran.** `#FFFFFF` dipakai `warna/di-primer` dan `warna/di-sidebar`; keduanya berbeda di mode Gelap. `bind.py` memilih berdasarkan konteks (leluhur bernama `Sidebar`), jangan hanya cocokkan hex.
- **Variabel warna bisa berupa alias alpha** (`colorAlpha`): `variable.set {variable, mode, value: {alpha: {variable, opacity}}}`. Bagus untuk garis hairline 10%; bentuk nilainya beda dari warna biasa, jadi pembaca peta token harus menangani keduanya.
- **`variable.update` tidak menerima `values`** — untuk mengubah nilai pakai `variable.set` per mode.
- **Padding diikat per sisi.** `paddingHorizontal` hanya menutup kiri/kanan; atas/bawah tetap tanpa token kalau hanya itu yang diikat.
- **`design.audit` memberi node + field + nama variabel** pada temuan `token.*`; pakai itu untuk `variable.bind`, jangan menebak dari `inspect_document`.
- **`design.fix` hanya memperbaiki temuan `fixable`.** Sisanya (radius pil, skala teks, bobot judul) dibereskan `rapikan.py`.
- **`inspect_document` punya daftar field tertutup** — `gap`/`padding` ada di dalam `layout`, bukan field tingkat atas.
- **`style.create` menerima `value` berupa array** untuk paint/effect: `[{"type": "solid", "color": "#..."}]`.

## Verifikasi sebelum selesai

```bash
python3 desain/skrip/audit.py --ketat          # tidak boleh ada temuan high, di kedua mode
# render ulang keempat halaman
for pair in "01 · Fondasi & Token:01-fondasi" "02 · Komponen:02-komponen" \
            "03 · Layar Warga:03-layar-warga" "04 · Layar Admin:04-layar-admin"; do
  figcraft-cli render desain/aspira-ui.figcraft -o "desain/ekspor/${pair##*:}.png" \
    --scale 2 --page "${pair%:*}"
done
```

Lalu **lihat PNG-nya** (tool Read bisa membuka gambar) — audit lolos tidak berarti tata letaknya enak dilihat. Periksa: teks terpotong, elemen tumpang tindih, kontras label status, dan apakah versi compact masih masuk layar.

## Batasan FigCraft

Versi 0.20.0, masih **alpha** (~49% paritas Figma). Jangan jadikan patokan kebenaran desain; ini alat bantu. Tidak ada jaringan saat MCP berjalan, dan akses file dikurung di `desain/`. Jangan pakai fitur kolaborasi untuk dokumen berisi data warga nyata — semua isi desain di repo ini fiktif.
