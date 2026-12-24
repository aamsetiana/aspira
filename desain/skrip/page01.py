#!/usr/bin/env python3
"""Halaman 01 · Fondasi & Token — Obsidian Plum Glass & Pearl Mauve Glass."""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib.py")).read())
start()
tool("open_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})

pages = run("page.list")
PAGE = [p for p in pages if p["name"].startswith("01")][0]["id"]
run("page.select", {"id": PAGE})
run("page.setBackground", {"id": PAGE, "color": {"$var": "warna/permukaan"}})

# ── kepala halaman ──
label_kapital(PAGE, 8, 0, "Sistem desain · Obsidian Plum Glass")
text(PAGE, 0, 24, "Obsidian Plum Glass", size=32, weight="Semi Bold",
     color=DI_PERMUKAAN, name="Judul halaman", letterSpacing=-0.8)
text(PAGE, 0, 68, "Permukaan kaca buram di atas cahaya rose-plum lembut (mode Gelap default), "
     "dipadukan mode Cerah Pearl Mauve Glass, tipografi Poppins, ikon modern bersudut bulat, dan status berlabel.",
     size=16, color=LEMAH, w=820, lh=24, name="Keterangan halaman")

# ── 1 · Palet & Token Kaca ──
Y = 148
text(PAGE, 0, Y, "Peran warna & kaca", size=24, weight="Semi Bold", color=DI_PERMUKAAN,
     name="Bagian — palet")

SW_W, SW_H, GAP = 132, 68, 12
BARIS = 6
for i, (name, dark, light) in enumerate(COLOUR_TOKENS):
    cx, cy = i % BARIS, i // BARIS
    x = 8 + cx * (SW_W + GAP)
    y = Y + 48 + cy * (SW_H + 72)
    isi, label = (GARIS, "%s · 8%%" % DI_PERMUKAAN) if name == "garis" else (dark, dark.upper())
    rect(PAGE, x, y, SW_W, SW_H, "Swatch — " + name, fill=isi, cornerRadius=16,
         stroke=KACA_GARIS, strokeWeight=1)
    text(PAGE, x, y + SW_H + 8, name, size=12, weight="Semi Bold", color=DI_PERMUKAAN,
         name="Nama — " + name)
    if name == "garis":
        text(PAGE, x, y + SW_H + 24, label, size=12, color=LEMAH,
             name="Nilai — " + name)
    else:
        text(PAGE, x, y + SW_H + 24, dark.upper(), size=12, color=LEMAH,
             name="Nilai gelap — " + name)
        text(PAGE, x, y + SW_H + 40, light.upper(), size=12, color=LEMAH,
             name="Nilai cerah — " + name)

Y_STATUS = Y + 48 + ((len(COLOUR_TOKENS) - 1) // BARIS + 1) * (SW_H + 72) + 24

# ── 2 · Status ──
text(PAGE, 0, Y_STATUS, "Warna status selalu berlabel", size=24, weight="Semi Bold",
     color=DI_PERMUKAAN, name="Bagian — status")
text(PAGE, 0, Y_STATUS + 36, "Setiap status tampil sebagai lencana titik warna + label teks. "
     "Warna saja tidak pernah jadi satu-satunya pembeda (RANCANGAN §7.3 & §13).",
     size=14, color=LEMAH, w=560, lh=20, name="Catatan status")
for i, (label, fg, bg, _lfg, _lbg) in enumerate(STATUS):
    y = Y_STATUS + 92 + i * 40
    lencana(PAGE, label, fg, bg, x=0, y=y, h=28, size=12)
    text(PAGE, 160, y + 4, "Laporan #%03d" % (i + 1), size=14, color=LEMAH,
         name="Contoh — " + label)

Y_AKHIR_KIRI = Y_STATUS + 92 + len(STATUS) * 40

# ── 3 · Tipografi (Poppins) ──
TX = 900
text(PAGE, TX, Y, "Tipografi Poppins", size=24, weight="Semi Bold",
     color=DI_PERMUKAAN, name="Bagian — tipografi")
text(PAGE, TX, Y + 36, "Seluruh layar memakai Poppins: bobot Semi Bold untuk judul, tombol, "
     "dan penekanan; Regular untuk teks isi dan metadata, minimal 12 px.",
     size=14, color=LEMAH, w=460, lh=20, name="Catatan tipografi")
y = Y + 92
for name, size, weight, lh, fam in TYPE_SCALE:
    tracking = -0.02 * size if size >= 28 else None
    kw = {"letterSpacing": tracking} if tracking else {}
    text(PAGE, TX, y, "Suara warga", size=size, weight=weight, family=fam,
         color=DI_PERMUKAAN, name="Contoh — " + name, **kw)
    text(PAGE, TX + 290, y + max(size - 14, 2), "%s · %d/%d" % (name, size, lh),
         size=12, color=LEMAH, name="Ukuran — " + name)
    y += max(lh, size) + 12

# ── 4 · Radius ──
Y_RADIUS = y + 16
text(PAGE, TX, Y_RADIUS, "Radius sudut", size=20, weight="Semi Bold", color=DI_PERMUKAAN,
     name="Bagian — radius")
for i, (name, value) in enumerate(RADIUS[:7]):
    x = TX + i * 64
    rect(PAGE, x, Y_RADIUS + 36, 52, 52, "Radius — " + name, fill=KACA,
         cornerRadius=value, stroke=KACA_GARIS, strokeWeight=1)
    text(PAGE, x, Y_RADIUS + 96, str(value), size=12, color=LEMAH,
         name="Nilai radius — " + name)

# ── 5 · Pratinjau kaca buram di atas cahaya ambient ──
Y_KACA = Y_RADIUS + 132
text(PAGE, TX, Y_KACA, "Kaca buram & cahaya ambient", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, name="Bagian — kaca")
demo_bg = frame(PAGE, TX, Y_KACA + 36, 460, 224, "Panggung kaca", fill=PERMUKAAN,
                cornerRadius=28, clip=True, stroke=KACA_GARIS, strokeWeight=1,
                sizingH="fixed", sizingV="fixed")
latar_cahaya(demo_bg, 460, 224, pola="kanan")
gc = kartu_kaca(demo_bg, 24, 32, 412, 160, "Contoh kartu kaca", isi=KACA_MAWAR,
                radius=24, layout="vertical", gap=12, padding=20,
                mainAlign="spaceBetween")
gt = frame(gc, 0, 0, 372, 28, "Atas kaca", fill="transparent",
           layout="horizontal", sizingH="fixed", sizingV="fixed",
           mainAlign="spaceBetween", crossAlign="center")
lencana(gt, "Diproses", *ST["Diproses"], h=26, size=12)
text(gt, 0, 0, "Kaca mawar buram", size=12, color=LEMAH, sizingH="hug")
text(gc, 0, 0, "Lampu jalan mati", size=24, weight="Semi Bold", color=DI_PERMUKAAN,
     sizingH="fill")
text(gc, 0, 0, "Jl. Merdeka 12 · #A-0142 · Rim tipis 1 px", size=12, color=LEMAH,
     sizingH="fill")

# ── 6 · Sistem gerak ──
Y_GERAK = Y_KACA + 288
text(PAGE, TX, Y_GERAK, "Sistem gerak (halus & bebas lag)", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, name="Bagian — gerak")
gerak_card = kartu_kaca(PAGE, TX, Y_GERAK + 36, 460, None, "Kartu sistem gerak",
                        isi=KACA, radius=24, layout="vertical", gap=12, padding=20)
for nama_g, dur_g, fungsi_g in (
    ("Masuk layar", "280 ms", "Kedatangan layar & transisi hero ke detail"),
    ("Tab & chip", "220 ms", "Pergeseran pil kaca, filter, pin & dukungan"),
    ("Lembar & modal", "280 ms", "Lembar bawah, alur Lapor & dialog fokus"),
    ("Keluar / tutup", "180 ms", "Selalu lebih cepat agar responsif & bebas lag"),
):
    baris_g = frame(gerak_card, 0, 0, 420, 48, "Gerak — " + nama_g,
                    fill=KACA_TEBAL, cornerRadius=16, layout="horizontal", gap=12,
                    padding=[8, 12, 8, 12], sizingH="fixed", sizingV="fixed",
                    mainAlign="spaceBetween", crossAlign="center")
    kg = frame(baris_g, 0, 0, 296, 36, "Teks gerak", fill="transparent",
               layout="vertical", gap=0, sizingH="fixed", sizingV="hug")
    text(kg, 0, 0, nama_g, size=14, weight="Semi Bold", color=DI_PERMUKAAN, sizingH="fill")
    text(kg, 0, 0, fungsi_g, size=12, color=LEMAH, sizingH="fill")
    pil_ms = frame(baris_g, 0, 0, 72, 28, "Durasi " + nama_g, fill=PRIMER_WADAH,
                   cornerRadius=14, layout="horizontal", mainAlign="center",
                   crossAlign="center", sizingH="fixed", sizingV="fixed")
    text(pil_ms, 0, 0, dur_g, size=12, weight="Semi Bold", color=DI_PRIMER_WADAH,
         features={"tnum": True})

# ── 7 · Aturan ──
Y_ATURAN = max(Y_AKHIR_KIRI + 28, Y_GERAK + 40)
text(PAGE, 0, Y_ATURAN, "Aturan yang dijaga", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, name="Bagian — aturan")
RULES = [
    "Mode default Gelap (Obsidian Plum Glass), mode Cerah (Pearl Mauve Glass).",
    "Dock mobile terpadu (tombol + tepat di tengah) tetap terkunci saat konten digulir.",
    "Satu warna aksen (pearl-lavender / deep plum); status selalu berlabel teks.",
    "Ikon vektor modern bersudut bulat; blur dijaga ringan agar interaksi bebas lag.",
    "Tipografi Poppins (Semi Bold / Regular) menyeluruh, minimal 12 px.",
]
for i, r in enumerate(RULES):
    text(PAGE, 0, Y_ATURAN + 36 + i * 28, "—  " + r, size=14, color=DI_PERMUKAAN,
         w=840, name="Aturan %d" % (i + 1))

text(PAGE, 0, Y_ATURAN + 36 + len(RULES) * 28 + 16,
     "Semua token warna, kaca, radius, jarak, dan gerak berasal dari halaman ini.",
     size=12, color=LEMAH, w=840, name="Catatan penutup")
frame(PAGE, 0, max(Y_ATURAN + 36 + len(RULES) * 28 + 56, Y_GERAK + 308), 10, 24,
      "Margin bawah", fill="transparent", sizingH="fixed", sizingV="fixed")

tool("save_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})
print("halaman 01 glassmorphism selesai")
