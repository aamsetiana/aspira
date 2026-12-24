#!/usr/bin/env python3
"""Halaman 02 · Komponen — Obsidian Plum Glass & Pearl Mauve Glass."""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib.py")).read())
start()
tool("open_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})

PAGE = [p for p in run("page.list") if p["name"].startswith("02")][0]["id"]
run("page.select", {"id": PAGE})
run("page.setBackground", {"id": PAGE, "color": {"$var": "warna/permukaan"}})

# Cahaya ambient halus di kanvas komponen agar efek kaca buram tampak hidup
latar_cahaya(PAGE, 1280, 960, pola="admin")

label_kapital(PAGE, 0, 0, "Sistem desain · komponen kaca")
text(PAGE, 0, 24, "Komponen", size=32, weight="Semi Bold", color=DI_PERMUKAAN,
     name="Judul halaman", letterSpacing=-0.8)
text(PAGE, 0, 68, "Satu sumber komponen kaca buram, Poppins, ikon modern bersudut bulat, dan dock terpadu (RANCANGAN §8.2).",
     size=16, color=LEMAH, w=780, lh=24, name="Keterangan halaman")

# ═══ KOLOM 1 · aksi & lencana ════════════════════════════════════════════════
X1 = 0
text(PAGE, X1, 132, "Tombol, chip & CTA kaca", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, name="Bagian — tombol")

tombol(PAGE, X1, 172, 320, 56, "Buat laporan", gaya="tinta", ikon_kanan="panah")
tombol_cta_hero(PAGE, X1, 240, 320, 64, "Dukung laporan ini",
                "24 warga mendukung", ik_kiri="hati", nama="Tombol CTA hero contoh")
tombol(PAGE, X1, 316, 320, 48, "Lihat peta", gaya="tonal")
tombol(PAGE, X1, 376, 320, 48, "Batal", gaya="kaca")

label_kapital(PAGE, X1, 444, "Chip filter · kaca dan aksen")
chip_row = frame(PAGE, X1, 468, 360, 40, "Baris chip komponen", fill="transparent",
                 layout="horizontal", gap=8, sizingH="hug", sizingV="fixed",
                 crossAlign="center")
chip(chip_row, 0, 0, "Semua", aktif=True)
chip(chip_row, 0, 0, "Jalan", aktif=False)
chip(chip_row, 0, 0, "Lampu", aktif=False)
chip(chip_row, 0, 0, "Sampah", aktif=False)

label_kapital(PAGE, X1, 528, "Tombol ikon kaca · 48 dp")
tombol_ikon_kaca(PAGE, X1, 552, 48, "kembali")
tombol_ikon_kaca(PAGE, X1 + 60, 552, 48, "hati", isi=PRIMER, warna=DI_PRIMER)
tombol_ikon_kaca(PAGE, X1 + 120, 552, 48, "saring")
panah_bulat(PAGE, X1 + 180, 556, d=40, isi=KACA_TEBAL, warna=DI_PERMUKAAN)

label_kapital(PAGE, X1, 624, "Lencana status · titik + label")
for i, (label, fg, bg, _lfg, _lbg) in enumerate(STATUS):
    b = lencana(PAGE, label, fg, bg, h=28, size=12)
    setp(b, x=X1, y=648 + i * 40)

# ═══ KOLOM 2 · isian, pilihan & cincin progres ═══════════════════════════════
X2 = 408
text(PAGE, X2, 132, "Isian kaca & cincin status", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, name="Bagian — isian")


def isian(y, judul, nilai, galat=None, placeholder=False, tinggi=56):
    text(PAGE, X2, y, judul, size=12, weight="Semi Bold", color=LEMAH,
         name="Label isian — " + judul)
    box = kartu_kaca(PAGE, X2, y + 20, 360, tinggi, "Isian/" + judul, isi=KACA,
                     radius=16, blur=0, bayang=False, layout="horizontal",
                     padding=[0, 16, 0, 16], crossAlign="center")
    if galat:
        setp(box, stroke=GALAT, strokeWeight=1.5)
    text(box, 0, 0, nilai, size=14, color=LEMAH if placeholder else DI_PERMUKAAN,
         name="Nilai isian")
    if galat:
        text(PAGE, X2, y + tinggi + 28, galat, size=12, color=GALAT, w=360,
             lh=16, name="Pesan galat — " + judul)
    return box


isian(172, "Judul laporan", "Lampu jalan mati sejak tiga hari")
isian(268, "Kategori", "Pilih kategori", placeholder=True)
isian(364, "Lokasi", "Jl. Merdeka 12", galat="Lokasi belum ditemukan. Geser peta atau isi alamat manual.")

label_kapital(PAGE, X2, 492, "Pilihan kategori · kartu kaca")
for i, (nama, ik, aktif) in enumerate((("Jalan rusak", "jalan", True),
                                       ("Lampu mati", "lampu", False),
                                       ("Sampah", "sampah", False))):
    y = 516 + i * 64
    kartu = kartu_kaca(PAGE, X2, y, 360, 56, "Pilihan " + nama,
                       isi=KACA_MAWAR if aktif else KACA, radius=20, blur=0,
                       bayang=False, layout="horizontal", gap=12,
                       padding=[0, 16, 0, 16], mainAlign="spaceBetween",
                       crossAlign="center")
    kiri = frame(kartu, 0, 0, 260, 40, "Kiri pilihan", fill="transparent",
                 layout="horizontal", gap=12, sizingH="hug", sizingV="fixed",
                 crossAlign="center")
    ikon(kiri, 0, 0, 20, ik, DI_PERMUKAAN if aktif else LEMAH)
    text(kiri, 0, 0, nama, size=14, weight="Semi Bold" if aktif else "Regular",
         color=DI_PERMUKAAN, sizingH="hug", name="Label pilihan")
    if aktif:
        ikon(kartu, 0, 0, 18, "centang", PRIMER, label="Ikon terpilih")

label_kapital(PAGE, X2, 724, "Cincin status kaca · gaya referensi")
ring_row = frame(PAGE, X2, 752, 360, 84, "Contoh cincin status", fill="transparent",
                 layout="horizontal", gap=12, sizingH="fixed", sizingV="fixed",
                 mainAlign="spaceBetween")
for lbl, num, on in (("Tunggu", "1", False), ("Verif", "2", False),
                     ("Proses", "3/6", True), ("Selesai", "5", False)):
    cincin_progres(ring_row, 0, 0, 48, num, aktif=on, label=lbl)

# ═══ KOLOM 3 · kartu foto, kartu mawar kaca & dock ═══════════════════════════
X3 = 816
text(PAGE, X3, 132, "Kartu & dock mengapung", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, name="Bagian — kartu")

kartu = frame(PAGE, X3, 172, 358, 320, "Kartu/Laporan", fill=KARTU, cornerRadius=28,
              clip=True, stroke=KACA_GARIS, strokeWeight=1,
              sizingH="fixed", sizingV="fixed")
bayangan_dock(kartu)
isi = foto(kartu, 0, 0, 358, 320, "Foto laporan", "foto-jalan-rusak.jpg")
scrim(isi, 0, 128, 358, 192, akhir="#180F1DE8")
badge = lencana(isi, "Diverifikasi", *ST["Diverifikasi"], h=26, size=12)
setp(badge, x=20, y=20)
text(isi, 20, 238, "Jalan berlubang", size=24, weight="Semi Bold", color=DI_FOTO,
     name="Judul kartu")
text(isi, 20, 272, "Jl. Cihampelas 8 · 3 hari lalu", size=12, color=DI_FOTO_LEMAH,
     name="Meta kartu")
panah_bulat(isi, 298, 260, d=40)

mawar = kartu_kaca(PAGE, X3, 516, 358, 124, "Kartu/Kaca Mawar", isi=KACA_MAWAR,
                   radius=24, blur=18, layout="horizontal", gap=16, padding=20,
                   mainAlign="spaceBetween", crossAlign="center")
mk_l = frame(mawar, 0, 0, 264, 72, "Kiri mawar", fill="transparent",
             layout="horizontal", gap=12, sizingH="fixed", sizingV="fixed",
             crossAlign="center")
ic_m = frame(mk_l, 0, 0, 48, 48, "Ikon mawar", fill=DI_FOTO, cornerRadius=24,
             layout="horizontal", mainAlign="center", crossAlign="center",
             sizingH="fixed", sizingV="fixed")
ikon(ic_m, 0, 0, 22, "lampu", DI_FOTO_TERANG, tebal=1.8)
tm_c = frame(mk_l, 0, 0, 200, 48, "Teks mawar", fill="transparent",
             layout="vertical", gap=4, sizingH="fixed", sizingV="hug")
text(tm_c, 0, 0, "Lampu jalan mati", size=16, weight="Semi Bold", color=DI_PERMUKAAN,
     sizingH="fill")
text(tm_c, 0, 0, "Diproses · Jl. Merdeka 12", size=12, color=LEMAH, sizingH="fill")
ikon(mawar, 0, 0, 16, "kanan", DI_PERMUKAAN, tebal=1.7)

label_kapital(PAGE, X3, 668, "Navigasi · dock kaca terpadu (+ di tengah)")
navbar_dock(PAGE, X3, 696, w=358, aktif="beranda")

text(PAGE, 0, 868, "Semua permukaan kaca memakai backgroundBlur, rim tipis 1 px, dan cahaya ambient "
     "rose-plum di belakangnya agar kedalaman terasa halus tanpa garis kaku.",
     size=14, color=LEMAH, w=860, lh=20, name="Catatan komponen")
frame(PAGE, 0, 916, 10, 24, "Margin bawah", fill="transparent",
      sizingH="fixed", sizingV="fixed")

tool("save_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})
print("halaman 02 glassmorphism selesai")
