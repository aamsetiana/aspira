#!/usr/bin/env python3
"""Halaman 03 · Layar Warga — Obsidian Plum Glass (Gelap default) & Pearl Mauve Glass (Cerah).

Semua layar mobile compact berukuran tepat 390×844 (iPhone 14):
- Konten dibungkus `Area gulir` (overflow vertikal) sehingga layar dengan informasi
  tambahan di bawah lipatan tetap bisa digulir alami.
- Dock kaca terpadu (4 tab + tombol + tepat di tengah) terpasang langsung di luar
  `Area gulir` dengan constraint center/bottom sehingga selalu diam di tengah bawah.
- Tipografi seragam Poppins (Semi Bold / Regular) dan ikon vektor modern bersudut bulat.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib.py")).read())
start()
tool("open_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})

PAGE = [p for p in run("page.list") if p["name"].startswith("03")][0]["id"]
run("page.select", {"id": PAGE})
run("page.setBackground", {"id": PAGE, "color": {"$var": "warna/permukaan"}})

label_kapital(PAGE, 0, 0, "RANCANGAN §7.1 · OBSIDIAN PLUM GLASS · POPPINS · DOCK TERPADU")
text(PAGE, 0, 24, "Layar warga", size=32, weight="Semi Bold", color=DI_PERMUKAAN,
     name="Judul halaman", letterSpacing=-0.8)
text(PAGE, 0, 68, "Viewport mobile 390×844 dengan gulir vertikal, dock kaca terpadu (+ di tengah) "
     "terkunci di bawah, tipografi Poppins, ikon modern bersudut bulat, dan 100% fitur ASPIRA.",
     size=16, color=LEMAH, w=1180, lh=24, name="Keterangan halaman")

W, H = 390, 844
GAP_X = 64
ROW_GAP = 128
Y0 = 144
Y1 = Y0 + H + ROW_GAP


def layar(x, y, nama, w=W, h=H, latar=PERMUKAAN, alir=False, overflow=None):
    p = dict(fill=latar, cornerRadius=32, sizingH="fixed", sizingV="fixed", clip=True)
    if alir:
        p.update(layout="vertical", gap=0)
    if overflow:
        p["overflow"] = overflow
    return frame(PAGE, x, y, w, h, nama, **p)


def area_gulir(parent, y=0, h=H, pad_b=108, gap=20, pad_x=20, pad_t=0):
    """Viewport gulir vertikal tanpa auto-layout yang membungkus satu stack hug."""
    vp = frame(parent, 0, y, W, h, "Area gulir", fill="transparent",
               clip=True, overflow="vertical", sizingH="fixed", sizingV="fixed")
    konten = frame(vp, 0, 0, W, None, "Konten gulir", fill="transparent",
                   layout="vertical", gap=gap,
                   padding=[pad_t, pad_x, pad_b, pad_x],
                   sizingH="fixed", sizingV="hug")
    return konten


def caption(x, y, s):
    label_kapital(PAGE, x, y, s, warna=LEMAH, size=12)


def appbar(parent, judul, sub=None, w=W, aksi=None, kembali=False, pad=20, y=0):
    n_kiri = 1 if kembali else 0
    n_kanan = len(aksi or [])
    lebar_kanan = sum(a[2] if len(a) > 2 else 48 for a in (aksi or [])) + max(0, n_kanan - 1) * 8
    lebar_kiri = n_kiri * 60
    bar = frame(parent, 0, y, w, 84, "App bar", fill="transparent",
                layout="horizontal", gap=12, padding=[16, pad, 12, pad],
                sizingH="fixed", sizingV="fixed", crossAlign="center")
    if kembali:
        tombol_ikon_kaca(bar, 0, 0, 48, "kembali")
    kol_w = max(120, w - 2 * pad - lebar_kanan - lebar_kiri - (12 if n_kanan else 0))
    kol = frame(bar, 0, 0, kol_w, None, "Teks app bar", fill="transparent",
                layout="vertical", gap=0, sizingH="fixed", sizingV="hug")
    text(kol, 0, 0, judul, size=24, weight="Semi Bold", color=DI_PERMUKAAN,
         sizingH="fill", name="Judul app bar")
    if sub:
        text(kol, 0, 0, sub, size=12, color=LEMAH, sizingH="fill", name="Sub app bar")
    if aksi:
        grup = frame(bar, 0, 0, lebar_kanan, 48, "Aksi app bar", fill="transparent",
                     layout="horizontal", gap=8, sizingH="hug", sizingV="fixed",
                     crossAlign="center")
        for item in aksi:
            nama, gaya = item[0], item[1]
            uk = item[2] if len(item) > 2 else 48
            if gaya == "avatar":
                avatar(grup, 0, 0, uk, nama)
            elif gaya == "pil":
                tombol(grup, 0, 0, uk, 44, nama, gaya="kaca", ikon_kanan="plus", size=14)
            else:
                tombol_ikon_kaca(grup, 0, 0, uk, nama)
    return bar


def nav_bawah(parent, aktif="beranda"):
    return navbar_dock(parent, 16, H - 84, w=W - 32, aktif=aktif)


def peringatan_darurat(parent, w):
    """Peringatan tenang 'bukan untuk darurat' (wajib RANCANGAN §2 & §7.1)."""
    warn = frame(parent, 0, 0, w, 32, "Peringatan bukan darurat",
                 fill="transparent", layout="horizontal", gap=8,
                 padding=[0, 4, 0, 4], sizingH="fixed", sizingV="fixed",
                 crossAlign="center")
    ling = frame(warn, 0, 0, 20, 20, "Ikon peringatan", fill=ST["Diproses"][1],
                 cornerRadius=10, layout="horizontal", mainAlign="center",
                 crossAlign="center", sizingH="fixed", sizingV="fixed")
    ikon(ling, 0, 0, 12, "info", ST["Diproses"][0], tebal=1.9)
    text(warn, 0, 0, "Bukan untuk darurat · Hubungi 112 jika mendesak", size=12,
         weight="Regular", color=LEMAH, sizingH="fill", name="Teks peringatan")
    return warn


def ringkasan_kaca(parent, w, item, kepala_label=None, tautan=None,
                   berwarna=True, tinggi_ubin=80):
    """Tiga ubin kaca berdiri sendiri di atas permukaan (tanpa kartu bersarang)."""
    wrap = frame(parent, 0, 0, w, None, "Kartu ringkasan", fill="transparent",
                 layout="vertical", gap=12, sizingH="fixed", sizingV="hug")
    if kepala_label:
        top = frame(wrap, 0, 0, w, 24, "Kepala ringkasan", fill="transparent",
                    layout="horizontal", sizingH="fixed", sizingV="fixed",
                    mainAlign="spaceBetween", crossAlign="center")
        text(top, 0, 0, kepala_label, size=16, weight="Semi Bold",
             color=DI_PERMUKAAN, sizingH="hug")
        if tautan:
            tw = frame(top, 0, 0, 112, 24, "Tautan " + tautan, fill="transparent",
                       layout="horizontal", gap=4, sizingH="hug", sizingV="fixed",
                       crossAlign="center")
            text(tw, 0, 0, tautan, size=12, weight="Semi Bold", color=PRIMER, sizingH="hug")
            ikon(tw, 0, 0, 14, "kanan", PRIMER, tebal=1.7)
    baris = frame(wrap, 0, 0, w, tinggi_ubin, "Baris angka", fill="transparent",
                  layout="horizontal", gap=12, sizingH="fixed", sizingV="fixed")
    kol_w = (w - 12 * (len(item) - 1)) // len(item)
    for label, angka, st_key in item:
        if berwarna and st_key in ST:
            fg, bg = ST[st_key]
            tile_bg, num_col = bg, fg
        else:
            fg, tile_bg, num_col = PRIMER, KACA, DI_PERMUKAAN
        kol = kartu_kaca(baris, 0, 0, kol_w, tinggi_ubin, "Ringkas " + label,
                         isi=tile_bg, radius=20, blur=0, bayang=False,
                         layout="vertical", gap=4, padding=12,
                         mainAlign="center", crossAlign="center")
        text(kol, 0, 0, angka, size=24, weight="Semi Bold", color=num_col,
             align="center", w=kol_w - 24, name="Angka " + label,
             features={"tnum": True})
        bl = frame(kol, 0, 0, kol_w - 16, 20, "Label " + label, fill="transparent",
                   layout="horizontal", gap=4, sizingH="hug", sizingV="fixed",
                   mainAlign="center", crossAlign="center")
        if berwarna and st_key in ST:
            ellipse(bl, 0, 0, 6, 6, "Titik " + label, fill=fg)
        text(bl, 0, 0, label, size=12, weight="Regular",
             color=fg if (berwarna and st_key in ST) else LEMAH,
             sizingH="hug", name="Teks " + label)
    return wrap


def bilah_progres(parent, w, aktif, total=5):
    bar = frame(parent, 0, 0, w, 4, "Progres langkah", fill="transparent",
                layout="horizontal", gap=8, sizingH="fixed", sizingV="fixed")
    seg_w = (w - (total - 1) * 8) // total
    for i in range(1, total + 1):
        rect(bar, 0, 0, seg_w, 4, "Segmen %d" % i,
             fill=PRIMER if i <= aktif else KACA_TEBAL, cornerRadius=2)
    return bar


BERANDA_DATA = {
    "Semua": ("foto-jalan-rusak.jpg", "Jalan berlubang", "Jl. Cihampelas 8 · 3 hari lalu",
              "Diverifikasi", ST["Diverifikasi"]),
    "Jalan": ("foto-jalan-rusak.jpg", "Jalan berlubang", "Jl. Cihampelas 8 · 3 hari lalu",
              "Diverifikasi", ST["Diverifikasi"]),
    "Lampu": ("foto-lampu-jalan.jpg", "Lampu jalan mati", "Jl. Merdeka 12 · 2 hari lalu",
              "Diproses", ST["Diproses"]),
    "Sampah": ("foto-sampah.jpg", "Tumpukan sampah", "Jl. Dago 44 · 4 hari lalu",
               "Selesai", ST["Selesai"]),
}


def bangun_beranda(x, y, nama_frame, filter_aktif="Semua"):
    """Beranda 390×844 scrollable dengan dock kaca terpadu (+ di tengah) diam di bawah."""
    scr = layar(x, y, nama_frame)
    latar_cahaya(scr, W, H, pola="atas")

    isi = area_gulir(scr, y=0, h=H, pad_t=16, pad_x=20, pad_b=108, gap=20)

    # Top bar minimalis: avatar kiri, tombol kaca bulan & lonceng kanan
    top = frame(isi, 0, 0, W - 40, 56, "Kepala beranda", fill="transparent",
                layout="horizontal", gap=12, padding=[0, 0, 4, 0],
                sizingH="fixed", sizingV="fixed", mainAlign="spaceBetween",
                crossAlign="center")
    av_wrap = frame(top, 0, 0, 200, 48, "Identitas kiri", fill="transparent",
                    layout="horizontal", gap=12, sizingH="hug", sizingV="fixed",
                    crossAlign="center")
    avatar(av_wrap, 0, 0, 48, "SW", isi=KACA_TEBAL, warna=DI_PERMUKAAN, size=16)
    sapa = frame(av_wrap, 0, 0, 144, 40, "Sapaan warga", fill="transparent",
                 layout="vertical", gap=0, sizingH="fixed", sizingV="hug")
    text(sapa, 0, 0, "Desa Cantilan", size=12, color=LEMAH, sizingH="fill")
    text(sapa, 0, 0, "Halo, Sari", size=16, weight="Semi Bold",
         color=DI_PERMUKAAN, sizingH="fill")
    aksi_h = frame(top, 0, 0, 104, 48, "Aksi beranda", fill="transparent",
                   layout="horizontal", gap=8, sizingH="hug", sizingV="fixed",
                   crossAlign="center")
    tombol_ikon_kaca(aksi_h, 0, 0, 48, "bulan")
    bel = tombol_ikon_kaca(aksi_h, 0, 0, 48, "lonceng")
    ellipse(bel, 32, 10, 8, 8, "Titik notifikasi baru", fill=SOROT_EMAS)

    # Segmented glass switcher (Laporan | Progres)
    seg_wrap = frame(isi, 0, 0, W - 40, 44, "Wadah segmen", fill="transparent",
                     layout="horizontal", mainAlign="center", crossAlign="center",
                     sizingH="fixed", sizingV="fixed")
    seg = kartu_kaca(seg_wrap, 0, 0, 224, 44, "Segmen beranda", isi=KACA,
                     radius=22, blur=16, bayang=False, layout="horizontal",
                     gap=4, padding=4, mainAlign="center", crossAlign="center")
    t1 = frame(seg, 0, 0, 106, 36, "Tab Laporan aktif", fill=KACA_TEBAL,
               cornerRadius=18, stroke=KACA_GARIS, strokeWeight=1,
               layout="horizontal", mainAlign="center", crossAlign="center",
               sizingH="fixed", sizingV="fixed")
    text(t1, 0, 0, "Laporan", size=14, weight="Semi Bold", color=DI_PERMUKAAN)
    t2 = frame(seg, 0, 0, 106, 36, "Tab Progres", fill="transparent",
               cornerRadius=18, layout="horizontal", mainAlign="center",
               crossAlign="center", sizingH="fixed", sizingV="fixed")
    text(t2, 0, 0, "Progres", size=14, color=LEMAH)

    # Blok 1 · Hero glass photo card
    hero = frame(isi, 0, 0, W - 40, 232, "Kartu sorotan", fill=KARTU,
                 cornerRadius=28, clip=True, stroke=KACA_GARIS, strokeWeight=1,
                 sizingH="fixed", sizingV="fixed")
    bayangan_dock(hero)
    hf = foto(hero, 0, 0, W - 40, 232, "Foto sorotan", "foto-lampu-jalan.jpg")
    scrim(hf, 0, 56, W - 40, 176, akhir="#1B0F20EB")
    sup_p = frame(hf, 16, 16, 92, 28, "Pil dukungan sorotan", fill="#FFFFFF29",
                  cornerRadius=14, stroke="#FFFFFF33", strokeWeight=1,
                  layout="horizontal", gap=4, padding=[0, 12, 0, 12],
                  mainAlign="center", crossAlign="center",
                  sizingH="hug", sizingV="fixed")
    ikon(sup_p, 0, 0, 12, "hati", DI_FOTO, tebal=1.85)
    text(sup_p, 0, 0, "+24", size=12, weight="Semi Bold", color=DI_FOTO,
         features={"tnum": True})
    st_p = frame(hf, W - 40 - 116, 16, 100, 28, "Status sorotan", fill="#FFFFFF",
                 cornerRadius=14, layout="horizontal", gap=4,
                 padding=[0, 12, 0, 12], mainAlign="center", crossAlign="center",
                 sizingH="fixed", sizingV="fixed")
    ellipse(st_p, 0, 0, 6, 6, "Titik aktif sorotan", fill="#A94A06")
    text(st_p, 0, 0, "Diproses", size=12, weight="Semi Bold", color=DI_FOTO_TERANG)

    text(hf, 20, 122, "Lampu jalan mati", size=24, weight="Semi Bold", color=DI_FOTO,
         w=W - 80)
    m_row = frame(hf, 20, 158, W - 80, 20, "Meta sorotan", fill="transparent",
                  layout="horizontal", gap=8, sizingH="fixed", sizingV="fixed",
                  crossAlign="center")
    ikon(m_row, 0, 0, 14, "lokasi", DI_FOTO_LEMAH)
    text(m_row, 0, 0, "Jl. Merdeka 12 · #A-0142", size=12, color=DI_FOTO_LEMAH,
         sizingH="hug")
    f_row = frame(hf, 20, 190, W - 80, 24, "Kaki sorotan", fill="transparent",
                  layout="horizontal", sizingH="fixed", sizingV="fixed",
                  mainAlign="spaceBetween", crossAlign="center")
    text(f_row, 0, 0, "Tahap 3 dari 4", size=12, color=DI_FOTO_LEMAH,
         sizingH="hug", features={"tnum": True})
    go_s = frame(f_row, 0, 0, 104, 24, "Lihat sorotan", fill="transparent",
                 layout="horizontal", gap=4, sizingH="hug", sizingV="fixed",
                 crossAlign="center")
    text(go_s, 0, 0, "Lihat detail", size=12, weight="Semi Bold", color=DI_FOTO,
         sizingH="hug")
    ikon(go_s, 0, 0, 14, "kanan", DI_FOTO, tebal=1.75)

    # Tab teks minimal berangka
    tabbar = frame(isi, 0, 0, W - 40, 28, "Tab kategori", fill="transparent",
                   layout="horizontal", gap=16, sizingH="fixed", sizingV="fixed",
                   crossAlign="center")
    for lbl, cnt in (("Semua", "12"), ("Jalan", "5"), ("Lampu", "4"), ("Sampah", "3")):
        on = (lbl == filter_aktif)
        tf = frame(tabbar, 0, 0, 0, 28, "Chip " + lbl, fill="transparent",
                   layout="horizontal", gap=4, sizingH="hug", sizingV="fixed",
                   crossAlign="center")
        text(tf, 0, 0, lbl, size=14, weight="Semi Bold" if on else "Regular",
             color=DI_PERMUKAAN if on else LEMAH, sizingH="hug")
        text(tf, 0, 0, cnt, size=12, weight="Semi Bold",
             color=PRIMER if on else LEMAH, sizingH="hug", features={"tnum": True})

    # Blok 2 · Kartu split asimetris (foto kiri + info kanan)
    img, jdl, meta, st, bw = BERANDA_DATA[filter_aktif]
    split = frame(isi, 0, 0, W - 40, 156, "Kartu laporan utama", fill="transparent",
                  layout="horizontal", gap=16, sizingH="fixed", sizingV="fixed",
                  crossAlign="center")
    foto(split, 0, 0, 148, 148, "Foto utama", img, radius=24)
    sr = frame(split, 0, 0, W - 40 - 164, 148, "Info utama", fill="transparent",
               layout="vertical", gap=8, sizingH="fixed", sizingV="hug",
               mainAlign="center")
    lencana(sr, st, bw[0], bw[1], h=24, size=12)
    text(sr, 0, 0, jdl, size=20, weight="Semi Bold", color=DI_PERMUKAAN,
         w=W - 40 - 164, lh=26)
    text(sr, 0, 0, meta, size=12, color=LEMAH, sizingH="fill")
    lnk = frame(sr, 0, 0, 120, 24, "Tautan lihat peta", fill="transparent",
                layout="horizontal", gap=4, sizingH="hug", sizingV="fixed",
                crossAlign="center")
    text(lnk, 0, 0, "Lihat di peta", size=12, weight="Semi Bold", color=PRIMER,
         sizingH="hug")
    ikon(lnk, 0, 0, 14, "kanan", PRIMER, tebal=1.7)

    # Blok 3 · Ringkasan kaca berdiri sendiri
    ringkasan_kaca(isi, W - 40, (
        ("Menunggu", "1", "Menunggu"),
        ("Diproses", "1", "Diproses"),
        ("Selesai", "1", "Selesai"),
    ), kepala_label="Laporan saya", tautan="Lihat semua", berwarna=True, tinggi_ubin=80)

    # Konten lanjutan di bawah lipatan untuk membuktikan gulir + dock tetap di tengah
    sekitar = kartu_kaca(isi, 0, 0, W - 40, 88, "Kartu laporan sekitar",
                         isi=KACA, radius=20, blur=0, bayang=False,
                         layout="horizontal", gap=12, padding=12,
                         crossAlign="center")
    foto(sekitar, 0, 0, 64, 64, "Foto sekitar", "foto-sampah.jpg", radius=16)
    sk_t = frame(sekitar, 0, 0, 168, 56, "Teks sekitar", fill="transparent",
                 layout="vertical", gap=4, sizingH="fixed", sizingV="hug")
    text(sk_t, 0, 0, "Tumpukan sampah", size=14, weight="Semi Bold",
         color=DI_PERMUKAAN, sizingH="fill")
    text(sk_t, 0, 0, "Jl. Dago 44 · Selesai", size=12, color=LEMAH, sizingH="fill")
    lencana(sekitar, "Selesai", *ST["Selesai"], h=24, size=12)

    peringatan_darurat(isi, W - 40)

    # Dock kaca terpadu selalu terkunci di tengah bawah (di luar Area gulir)
    nav_bawah(scr, "beranda")
    return scr


PETA_DATA = {
    "jalan": {
        "berkas": "peta-satelit.jpg", "foto": "foto-jalan-rusak.jpg",
        "st": "Diverifikasi", "judul": "Jalan berlubang",
        "lok": "Jl. Cihampelas 8 · 350 m", "label": "Jl. Cihampelas 8",
        "pin": {"jalan": (150, 500), "lampu": (136, 330), "sampah": (144, 208)},
    },
    "lampu": {
        "berkas": "peta-satelit-lampu.jpg", "foto": "foto-lampu-jalan.jpg",
        "st": "Diproses", "judul": "Lampu jalan mati",
        "lok": "Jl. Merdeka 12 · 180 m", "label": "Jl. Merdeka 12",
        "pin": {"lampu": (252, 520), "jalan": (96, 500), "sampah": (272, 352)},
    },
    "sampah": {
        "berkas": "peta-satelit-sampah.jpg", "foto": "foto-sampah.jpg",
        "st": "Selesai", "judul": "Tumpukan sampah",
        "lok": "Jl. Dago 44 · 620 m", "label": "Jl. Dago 44",
        "pin": {"sampah": (198, 472), "jalan": (102, 404), "lampu": (300, 300)},
    },
}

PIN_IKON = (("jalan", "jalan", "Penanda jalan"),
            ("lampu", "lampu", "Penanda lampu"),
            ("sampah", "sampah", "Penanda sampah"))

# Titik "lokasi saya" ala Google Maps (biru + cincin putih) — bukan laporan.
PETA_SAYA = {"jalan": (300, 470), "lampu": (168, 400), "sampah": (110, 470)}


def chip_peta(parent, x, y, s, aktif=False, h=36, size=12):
    """Chip filter peta ala Google Maps: pil solid + bayangan tipis."""
    p = pil(parent, x, y, 0, h, "Chip " + s, isi=PRIMER if aktif else KARTU,
            garis=None if aktif else KACA_GARIS, radius=h / 2)
    text(p, 0, 0, s, size=size, weight="Semi Bold" if aktif else "Regular",
         color=DI_PRIMER if aktif else DI_PERMUKAAN, name="Label chip")
    setp(p, sizingH="hug", padding=[0, 16, 0, 16], gap=0)
    setp(p, x=x)
    bayangan_halus(p)
    return p


def bangun_peta(x, y, nama_frame, pin_aktif="jalan"):
    """Peta gaya Google Maps satelit: citra penuh layar, pin tetes air berwarna
    status, label tempat putih berhalo, titik lokasi saya, kontrol mengapung
    (cari, lapis, kompas, target), dan lembar ringkas penanda di bawah.

    Permukaan memakai `KARTU` solid (putih di Cerah, gelap di Gelap) seperti
    kartu Google Maps; satu-satunya `backgroundBlur` di layar ini adalah dock.
    """
    d = PETA_DATA[pin_aktif]
    scr = layar(x, y, nama_frame)

    # Citra satelit penuh layar (termasuk label jalan bawaan Esri)
    foto(scr, 0, 0, W, H, "Foto peta satelit", d["berkas"])

    # Scrim bawah agar lembar ringkas & dock terbaca di atas citra ramai
    sb = rect(scr, 0, 452, W, 392, "Scrim bawah peta", fill="#000000")
    setp([sb], fills=[{"type": "linearGradient", "from": [0.5, 0.0],
                       "to": [0.5, 1.0],
                       "stops": [{"color": "#0C0B1000", "position": 0.0},
                                 {"color": "#0C0B1073", "position": 0.34},
                                 {"color": "#0C0B10D6", "position": 0.56},
                                 {"color": "#0C0B10F7", "position": 1.0}]}])

    # Atribusi citra — di atas scrim agar selalu terbaca (pil gelap khas Google Maps)
    atr = pil(scr, 16, 560, 0, 24, "Atribusi peta", isi="#0C0B1099", radius=12)
    setp(atr, sizingH="hug", padding=[0, 12, 0, 12], gap=0)
    setp(atr, x=16)
    text(atr, 0, 0, "Citra © Esri, Maxar, Earthstar", size=12,
         color=DI_FOTO, name="Teks atribusi peta")

    # Titik lokasi saya (biru khas Google Maps) dengan halo radial lembut
    sx, sy = PETA_SAYA[pin_aktif]
    halo = ellipse(scr, sx - 28, sy - 28, 56, 56, "Halo lokasi saya", fill="#4285F4")
    setp([halo], fills=[{"type": "radialGradient",
                         "stops": ["#4285F44D", "#4285F414", "#4285F400"]}])
    ellipse(scr, sx - 8, sy - 8, 16, 16, "Titik lokasi saya", fill="#FFFFFF")
    ellipse(scr, sx - 6, sy - 6, 12, 12, "Inti lokasi saya", fill="#4285F4")

    # Pin gaya Google Maps — non-aktif dulu supaya pin aktif selalu di atas
    urut = [p for p in PIN_IKON if p[0] != pin_aktif] + \
           [p for p in PIN_IKON if p[0] == pin_aktif]
    for kode, ik, nm in urut:
        on = (kode == pin_aktif)
        px, py = d["pin"][kode]
        fg_p, bg_p = ST[PETA_DATA[kode]["st"]]
        pin = pin_peta(scr, px, py, ik, fg_p, nm, aktif=on, latar=bg_p)
        bayangan(pin, y=5, blur=14 if on else 10, alpha=0.5 if on else 0.35)

    # Label tempat di atas pin aktif — pil solid adaptif Gelap/Cerah khas Google Maps
    px, py = d["pin"][pin_aktif]
    fg_a, _ = ST[d["st"]]
    wadah_lbl = frame(scr, max(12, min(W - 212, px - 100)), py - 96, 200, 28,
                      "Wadah label penanda", fill="transparent",
                      layout="horizontal", mainAlign="center",
                      crossAlign="center", sizingH="fixed", sizingV="fixed")
    lbl = pil(wadah_lbl, 0, 0, 0, 28, "Label penanda", isi=KARTU,
              garis=KACA_GARIS, radius=14)
    setp(lbl, sizingH="hug", padding=[0, 12, 0, 12], gap=8)
    ellipse(lbl, 0, 0, 6, 6, "Titik label penanda", fill=fg_a)
    text(lbl, 0, 0, d["label"], size=12, weight="Semi Bold",
         color=DI_PERMUKAAN, name="Teks label penanda")
    bayangan_halus(lbl)

    # Bilah cari mengapung + avatar (khas Google Maps)
    cari = kartu_kaca(scr, 16, 20, 306, 52, "Pencarian peta", isi=KARTU,
                      radius=26, blur=0, layout="horizontal", gap=8,
                      padding=[0, 4, 0, 16], mainAlign="spaceBetween",
                      crossAlign="center")
    bayangan_kartu(cari)
    kiri = frame(cari, 0, 0, 232, 40, "Kiri pencarian", fill="transparent",
                 layout="horizontal", gap=8, sizingH="hug", sizingV="fixed",
                 crossAlign="center")
    ikon(kiri, 0, 0, 18, "cari", LEMAH)
    text(kiri, 0, 0, "Cari jalan atau dusun", size=14, color=LEMAH, sizingH="hug")
    tombol_ikon_kaca(cari, 0, 0, 44, "saring", isi=PRIMER, warna=DI_PRIMER)
    av = avatar(scr, 330, 24, 44, "SW", isi=KARTU, warna=DI_PERMUKAAN, size=14)
    bayangan_halus(av)

    # Chip filter kategori
    chipbar = frame(scr, 16, 84, W - 32, 36, "Chip filter peta",
                    fill="transparent", layout="horizontal", gap=8,
                    sizingH="fixed", sizingV="fixed")
    aktif_chip = {"jalan": "Jalan", "lampu": "Lampu", "sampah": "Sampah"}[pin_aktif]
    for s in ("Semua", "Jalan", "Lampu", "Sampah"):
        chip_peta(chipbar, 0, 0, s, aktif=(s == aktif_chip), h=36, size=12)

    # Kontrol mengapung kanan: lapis, kompas, lalu "lokasi saya" di atas lembar
    for nm_tb, ik, ty in (("Tombol ikon — lapis", "lapis", 132),
                          ("Tombol ikon — kompas", "kompas", 184),
                          ("Tombol ikon — target", "target", 540)):
        tb = tombol_ikon_kaca(scr, 330, ty, 44, ik, isi=KARTU, warna=DI_PERMUKAAN,
                              label=nm_tb)
        bayangan_halus(tb)

    # Lembar ringkas penanda (kartu bawah gaya Google Maps)
    fg, bg = ST[d["st"]]
    kartu = kartu_kaca(scr, 12, 620, 366, None, "Kartu ringkas penanda", isi=KARTU,
                       radius=24, blur=0, layout="vertical", gap=8,
                       padding=[12, 16, 12, 16], crossAlign="center",
                       sizingH="fixed", sizingV="hug")
    bayangan_kartu(kartu)
    rect(kartu, 0, 0, 36, 4, "Pegangan kartu peta", fill=GARIS, cornerRadius=2)
    row = frame(kartu, 0, 0, 334, 88, "Isi kartu peta", fill="transparent",
                layout="horizontal", gap=12, sizingH="fixed", sizingV="fixed",
                mainAlign="spaceBetween", crossAlign="center")
    foto(row, 0, 0, 80, 80, "Foto penanda", d["foto"], radius=16)
    kol = frame(row, 0, 0, 178, None, "Teks kartu peta", fill="transparent",
                layout="vertical", gap=4, sizingH="fixed", sizingV="hug",
                mainAlign="center")
    lencana(kol, d["st"], fg, bg, h=24, size=12)
    text(kol, 0, 0, d["judul"], size=16, weight="Semi Bold",
         color=DI_PERMUKAAN, sizingH="fill")
    text(kol, 0, 0, d["lok"], size=12, color=LEMAH, sizingH="fill")
    panah_bulat(row, 0, 0, d=44, nama="Tombol — Lihat detail",
                isi=PRIMER, warna=DI_PRIMER, ik="panah", elevasi=False)

    nav_bawah(scr, "peta")
    return scr


def bangun_detail(x, y, nama_frame, didukung=False):
    """Detail laporan 390×844 scrollable dengan bilah aksi CTA lengket di bawah."""
    scr = layar(x, y, nama_frame)
    latar_cahaya(scr, W, H, pola="kanan")

    vp = area_gulir(scr, y=0, h=756, pad_t=0, pad_x=0, pad_b=24, gap=0)

    # Foto hero dengan kontrol kaca mengapung
    df = foto(vp, 0, 0, W, 276, "Foto laporan", "foto-lampu-jalan.jpg",
              radius=[0, 0, 28, 28])
    scrim_top = rect(df, 0, 0, W, 92, "Scrim atas", fill="#000000")
    setp([scrim_top], fills=[{"type": "linearGradient", "stops": ["#0C0B1099", "#00000000"]}])
    scrim(df, 0, 160, W, 116, akhir="#180F1DE0")
    tombol_ikon_kaca(df, 16, 20, 48, "kembali", isi="#18121E88", warna=DI_FOTO, blur=14)
    tombol_ikon_kaca(df, W - 64, 20, 48, "hati",
                     isi=PRIMER if didukung else "#18121E88",
                     warna=DI_PRIMER if didukung else DI_FOTO, blur=14)
    bar_f = frame(df, 16, 216, W - 32, 44, "Bilah kaca foto", fill="#FFFFFF29",
                  cornerRadius=22, stroke="#FFFFFF33", strokeWeight=1,
                  layout="horizontal", gap=12, padding=[0, 12, 0, 8],
                  sizingH="fixed", sizingV="fixed", mainAlign="spaceBetween",
                  crossAlign="center")
    efek_kaca(bar_f, blur=16, bayang=False, rim=True)
    lencana(bar_f, "Diproses", *ST["Diproses"], h=28, size=12)
    text(bar_f, 0, 0, "#A-0142 · 3 foto", size=12, weight="Semi Bold",
         color=DI_FOTO, sizingH="hug", features={"tnum": True})

    badan = frame(vp, 0, 0, W, None, "Badan detail", fill="transparent",
                  layout="vertical", gap=16, padding=[20, 20, 20, 20],
                  sizingH="fixed", sizingV="hug")

    text(badan, 0, 0, "Lampu jalan mati sejak tiga hari", size=24,
         weight="Semi Bold", color=DI_PERMUKAAN, w=W - 40, lh=30)
    text(badan, 0, 0, "Lampu penerangan di depan gang mati sejak Senin malam. "
         "Jalan menjadi gelap dan rawan bagi warga yang melintas.", size=14,
         color=LEMAH, w=W - 40, lh=20)

    rep = frame(badan, 0, 0, W - 40, 44, "Baris pelapor", fill="transparent",
                layout="horizontal", sizingH="fixed", sizingV="fixed",
                mainAlign="spaceBetween", crossAlign="center")
    rp_l = frame(rep, 0, 0, 216, 40, "Kiri pelapor", fill="transparent",
                 layout="horizontal", gap=12, sizingH="hug", sizingV="fixed",
                 crossAlign="center")
    avatar(rp_l, 0, 0, 40, "SW", isi=KACA_TEBAL, warna=DI_PERMUKAAN, size=14)
    rpt = frame(rp_l, 0, 0, 156, 36, "Teks pelapor", fill="transparent",
                layout="vertical", gap=0, sizingH="fixed", sizingV="hug")
    text(rpt, 0, 0, "Pelapor", size=12, color=LEMAH, sizingH="fill")
    text(rpt, 0, 0, "Sari Wulandari", size=14, weight="Semi Bold", color=DI_PERMUKAAN,
         sizingH="fill")
    rp_r = frame(rep, 0, 0, 68, 28, "Skor dukungan", fill="transparent",
                 layout="horizontal", gap=4, sizingH="hug", sizingV="fixed",
                 crossAlign="center")
    text(rp_r, 0, 0, "25" if didukung else "24", size=16, weight="Semi Bold",
         color=DI_PERMUKAAN, features={"tnum": True})
    ikon(rp_r, 0, 0, 16, "bintang", SOROT_EMAS, tebal=1.85)

    lok_k = kartu_kaca(badan, 0, 0, W - 40, 48, "Lokasi klik peta", isi=KACA,
                       radius=16, blur=0, bayang=False, layout="horizontal",
                       padding=[0, 16, 0, 16], mainAlign="spaceBetween",
                       crossAlign="center")
    lk_i = frame(lok_k, 0, 0, 240, 24, "Kiri lokasi", fill="transparent",
                 layout="horizontal", gap=8, sizingH="hug", sizingV="fixed",
                 crossAlign="center")
    ikon(lk_i, 0, 0, 16, "lokasi", PRIMER)
    text(lk_i, 0, 0, "Jl. Merdeka 12 · 180 m", size=14, color=DI_PERMUKAAN, sizingH="hug")
    ikon(lok_k, 0, 0, 14, "kanan", LEMAH, tebal=1.7)

    ph = frame(badan, 0, 0, W - 40, 24, "Kepala progres", fill="transparent",
               layout="horizontal", sizingH="fixed", sizingV="fixed",
               mainAlign="spaceBetween", crossAlign="center")
    text(ph, 0, 0, "Progres penanganan", size=16, weight="Semi Bold",
         color=DI_PERMUKAAN, sizingH="hug")
    text(ph, 0, 0, "3 tahap", size=12, color=LEMAH, sizingH="hug", features={"tnum": True})

    PERISTIWA = [
        ("Laporan diterima", "12 Mei, 09:14", "centang", True, "Selesai"),
        ("Diverifikasi petugas", "12 Mei, 11:02", "perisai", True, "Diverifikasi"),
        ("Sedang diperbaiki", "13 Mei, 08:30", "lampu", False, "Diproses"),
    ]
    for judul, waktu, ik_p, selesai, st_lbl in PERISTIWA:
        row = kartu_kaca(badan, 0, 0, W - 40, 68, "Peristiwa — " + judul,
                         isi=KACA_MAWAR if not selesai else KACA, radius=20,
                         blur=16 if not selesai else 0, bayang=False,
                         layout="horizontal", gap=12,
                         padding=[0, 16, 0, 12], mainAlign="spaceBetween",
                         crossAlign="center")
        kl = frame(row, 0, 0, 212, 40, "Kiri peristiwa", fill="transparent",
                   layout="horizontal", gap=12, sizingH="fixed", sizingV="fixed",
                   crossAlign="center")
        ic = frame(kl, 0, 0, 40, 40, "Ikon peristiwa",
                   fill=DI_FOTO if selesai else KACA_TEBAL, cornerRadius=20,
                   layout="horizontal", mainAlign="center", crossAlign="center",
                   sizingH="fixed", sizingV="fixed")
        ikon(ic, 0, 0, 18, ik_p, DI_FOTO_TERANG if selesai else DI_PERMUKAAN, tebal=1.8)
        kt = frame(kl, 0, 0, 160, 36, "Teks peristiwa", fill="transparent",
                   layout="vertical", gap=0, sizingH="fixed", sizingV="hug")
        text(kt, 0, 0, judul, size=14, weight="Semi Bold", color=DI_PERMUKAAN, sizingH="fill")
        text(kt, 0, 0, waktu, size=12, color=LEMAH, sizingH="fill", features={"tnum": True})
        kr = frame(row, 0, 0, 96, 24, "Status kanan", fill="transparent",
                   layout="horizontal", gap=4, sizingH="hug", sizingV="fixed",
                   crossAlign="center")
        text(kr, 0, 0, st_lbl, size=12, weight="Semi Bold", color=ST[st_lbl][0], sizingH="hug")
        ikon(kr, 0, 0, 14, "kanan", LEMAH, tebal=1.65)

    kaki = frame(scr, 0, H - 88, W, 88, "Bilah aksi detail", fill=PERMUKAAN,
                 layout="vertical", gap=0, padding=[12, 20, 12, 20],
                 sizingH="fixed", sizingV="fixed", mainAlign="center",
                 crossAlign="center")
    rect(scr, 0, H - 88, W, 1, "Garis bilah aksi", fill=GARIS)
    if didukung:
        tombol_cta_hero(kaki, 0, 0, W - 40, 64, "Laporan didukung",
                        "25 warga mendukung", ik_kiri="centang",
                        nama="Tombol — Didukung (25)", aktif=True)
    else:
        tombol_cta_hero(kaki, 0, 0, W - 40, 64, "Dukung laporan ini",
                        "24 warga mendukung", ik_kiri="hati", ik_kanan="panah",
                        nama="Tombol — Dukung laporan ini (24)", aktif=False)
    return scr


ASPIRASI_LISTS = {
    "Terbaru": [
        ("Perbaikan trotoar Dago", "Rina Kartika · RW 02", "184", "Diverifikasi", "jalan", True),
        ("Taman baca di RW 04", "Budi Santoso · RW 04", "96", "Diproses", "dokumen", False),
        ("Lampu penerangan gang", "Sari Wulandari · RW 04", "71", "Menunggu", "lampu", False),
    ],
    "Terpopuler": [
        ("Perbaikan trotoar Dago", "Rina Kartika · RW 02", "184", "Diverifikasi", "jalan", True),
        ("Bank sampah terpadu", "Hendra Wijaya · RW 01", "142", "Diproses", "sampah", False),
        ("Taman baca di RW 04", "Budi Santoso · RW 04", "96", "Diproses", "dokumen", False),
    ],
    "Selesai": [
        ("Posyandu ramah lansia", "Dewi Lestari · RW 03", "128", "Selesai", "hati", True),
        ("Papan petunjuk dusun", "Agus Pramono · RW 01", "89", "Selesai", "lokasi", False),
    ],
}


def bangun_aspirasi(x, y, nama_frame, tab_aktif="Terbaru"):
    """Aspirasi 390×844 scrollable dengan dock kaca terpadu (+ di tengah) diam di bawah."""
    scr = layar(x, y, nama_frame)
    latar_cahaya(scr, W, H, pola="kanan")

    isi = area_gulir(scr, y=0, h=H, pad_t=16, pad_x=20, pad_b=108, gap=20)

    top = frame(isi, 0, 0, W - 40, 48, "Kepala aspirasi", fill="transparent",
                layout="horizontal", sizingH="fixed", sizingV="fixed",
                mainAlign="spaceBetween", crossAlign="center")
    tombol_ikon_kaca(top, 0, 0, 48, "bulan")
    tombol(top, 0, 0, 124, 44, "Usulan", gaya="kaca", ikon_kanan="plus", size=14)

    hdr = frame(isi, 0, 0, W - 40, None, "Judul aspirasi", fill="transparent",
                layout="vertical", gap=4, sizingH="fixed", sizingV="hug",
                crossAlign="center")
    text(hdr, 0, 0, "Aspirasi warga", size=24, weight="Semi Bold",
         color=DI_PERMUKAAN, align="center", w=W - 40)
    text(hdr, 0, 0, "Desa Cantilan · Mei", size=12, color=LEMAH,
         align="center", w=W - 40)

    rings = frame(isi, 0, 0, W - 40, 84, "Cincin tab aspirasi",
                  fill="transparent", layout="horizontal", gap=8,
                  sizingH="fixed", sizingV="fixed", mainAlign="spaceBetween",
                  crossAlign="center")
    for lbl, num, nm_tab in (("Terbaru", "8", "Chip Terbaru"),
                             ("Populer", "5", "Chip Terpopuler"),
                             ("Ditinjau", "3", "Ring Ditinjau"),
                             ("Selesai", "2", "Chip Selesai")):
        aktif = ((lbl == "Terbaru" and tab_aktif == "Terbaru") or
                 (lbl == "Populer" and tab_aktif == "Terpopuler") or
                 (lbl == "Selesai" and tab_aktif == "Selesai"))
        cincin_progres(rings, 0, 0, 48, num, aktif=aktif, label=lbl, nama=nm_tab)

    sec_h = frame(isi, 0, 0, W - 40, 24, "Subjudul usulan", fill="transparent",
                  layout="horizontal", sizingH="fixed", sizingV="fixed",
                  mainAlign="spaceBetween", crossAlign="center")
    text(sec_h, 0, 0, "Usulan warga", size=16, weight="Semi Bold", color=DI_PERMUKAAN,
         sizingH="hug")
    text(sec_h, 0, 0, tab_aktif, size=12, color=LEMAH, sizingH="hug")

    list_u = frame(isi, 0, 0, W - 40, None, "Daftar aspirasi", fill="transparent",
                   layout="vertical", gap=16, sizingH="fixed", sizingV="hug")
    for idx_a, (judul, nama, dkg, status, ik_u, aktif_suka) in enumerate(ASPIRASI_LISTS[tab_aktif]):
        fg, bg = ST[status]
        is_hero = (idx_a == 0)
        k = kartu_kaca(list_u, 0, 0, W - 40, None, "Kartu aspirasi — " + judul,
                       isi=KACA_MAWAR if is_hero else KACA, radius=24,
                       blur=18 if is_hero else 0, bayang=is_hero,
                       layout="vertical", gap=16, padding=20)
        row_t = frame(k, 0, 0, W - 80, None, "Baris atas aspirasi", fill="transparent",
                      layout="horizontal", gap=8, sizingH="fixed", sizingV="hug",
                      mainAlign="spaceBetween", crossAlign="center")
        kl = frame(row_t, 0, 0, 232, None, "Kiri kartu aspirasi", fill="transparent",
                   layout="horizontal", gap=12, sizingH="fixed", sizingV="hug",
                   crossAlign="center")
        ic = frame(kl, 0, 0, 44, 44, "Ikon usulan",
                   fill=DI_FOTO if is_hero else KACA_TEBAL, cornerRadius=22,
                   layout="horizontal", mainAlign="center", crossAlign="center",
                   sizingH="fixed", sizingV="fixed")
        ikon(ic, 0, 0, 18, ik_u, DI_FOTO_TERANG if is_hero else DI_PERMUKAAN, tebal=1.8)
        kt = frame(kl, 0, 0, 176, None, "Teks usulan", fill="transparent",
                   layout="vertical", gap=0, sizingH="fixed", sizingV="hug")
        text(kt, 0, 0, judul, size=14, weight="Semi Bold", color=DI_PERMUKAAN, sizingH="fill")
        text(kt, 0, 0, nama, size=12, color=LEMAH, sizingH="fill")

        pil_s = frame(row_t, 0, 0, 72, 28,
                      "Pil dukungan aktif" if aktif_suka else "Pil dukungan",
                      fill=KACA_TEBAL if aktif_suka else KACA, cornerRadius=14,
                      stroke=KACA_GARIS, strokeWeight=1,
                      layout="horizontal", gap=4, padding=[0, 8, 0, 8],
                      mainAlign="center", crossAlign="center",
                      sizingH="hug", sizingV="fixed")
        ikon(pil_s, 0, 0, 12, "hati", PRIMER if aktif_suka else LEMAH)
        text(pil_s, 0, 0, dkg, size=12, weight="Semi Bold", color=DI_PERMUKAAN,
             features={"tnum": True})

        row_b = frame(k, 0, 0, W - 80, 26, "Baris bawah aspirasi", fill="transparent",
                      layout="horizontal", sizingH="fixed", sizingV="fixed",
                      mainAlign="spaceBetween", crossAlign="center")
        lencana(row_b, status, fg, bg, h=24, size=12)
        det = frame(row_b, 0, 0, 68, 24, "Tautan detail usulan", fill="transparent",
                    layout="horizontal", gap=4, sizingH="hug", sizingV="fixed",
                    crossAlign="center")
        text(det, 0, 0, "Detail", size=12, weight="Semi Bold", color=DI_PERMUKAAN, sizingH="hug")
        ikon(det, 0, 0, 14, "kanan", DI_PERMUKAAN, tebal=1.7)

    ajakan = kartu_kaca(isi, 0, 0, W - 40, 72, "Ajakan usulan", isi=KACA,
                        radius=24, blur=0, bayang=False, layout="horizontal",
                        gap=12, padding=[12, 16, 12, 16],
                        mainAlign="spaceBetween", crossAlign="center")
    ak_l = frame(ajakan, 0, 0, 256, 44, "Kiri ajakan", fill="transparent",
                 layout="horizontal", gap=12, sizingH="fixed", sizingV="fixed",
                 crossAlign="center")
    ic_aj = frame(ak_l, 0, 0, 40, 40, "Wadah ikon ajakan", fill=PRIMER_WADAH,
                  cornerRadius=20, layout="horizontal", mainAlign="center",
                  crossAlign="center", sizingH="fixed", sizingV="fixed")
    ikon(ic_aj, 0, 0, 18, "suara", DI_PRIMER_WADAH, tebal=1.8)
    tk_aj = frame(ak_l, 0, 0, 200, 36, "Teks ajakan", fill="transparent",
                  layout="vertical", gap=0, sizingH="fixed", sizingV="hug")
    text(tk_aj, 0, 0, "Punya usulan untuk desa?", size=14, weight="Semi Bold",
         color=DI_PERMUKAAN, sizingH="fill")
    text(tk_aj, 0, 0, "Sampaikan ide Anda", size=12, color=LEMAH, sizingH="fill")
    panah_bulat(ajakan, 0, 0, d=40, isi=KACA_TEBAL, warna=DI_PERMUKAAN)

    nav_bawah(scr, "hati")
    return scr


def bangun_pembuka(x, y, nama_frame, tahap=1):
    """Pembuka logo minimalis 3 tahap: benih → lahir → mengendap (390×844).

    Hanya logo ASPIRA yang tampil: ia tumbuh dari titik kecil, lingkar cahaya
    melebar di belakangnya, lalu mengendap sebagai aksen utama sebelum layar
    otomatis masuk ke `Masuk / compact`. Tanpa tombol dan tanpa jalan pintas ke
    Beranda — satu-satunya jalan ke Beranda adalah tombol `Masuk`.

    Mengetuk layar mempercepat ke tahap berikutnya (dipasang `proto.py`).
    Seluruh layer memakai nama identik lintas tahap agar smartAnimate bergerak
    mulus 60 fps. Logo vektor tidak memerlukan backgroundBlur.
    """
    scr = layar(x, y, nama_frame)
    cx = W / 2
    cy = 350

    # 1. Tiga bola cahaya aurora bernama seragam (layerBlur ringan, selaras Masuk)
    orb_cfg = {
        1: ((-100, 120, 320, 340), (150, 260, 300, 320), (-90, 560, 280, 280)),
        2: ((-110, -20, 360, 400), (160, 150, 330, 360), (-105, 580, 320, 320)),
        3: ((-110, -90, 380, 420), (170, 90, 340, 380), (-110, 594, 340, 340)),
    }[tahap]
    for nm, (ox, oy, ow, oh), col in (
        ("Cahaya ambient 1", orb_cfg[0], CAHAYA_PLUM),
        ("Cahaya ambient 2", orb_cfg[1], CAHAYA_HANGAT),
        ("Cahaya ambient 3", orb_cfg[2], CAHAYA_KABUT),
    ):
        el = ellipse(scr, ox, oy, ow, oh, nm, fill=col)
        setp([el], effects=[{"type": "layerBlur", "radius": 92}])

    # 2. Dua cincin hairline yang melebar dari logo (blur=0)
    rings_cfg = {
        1: ((132, 0.35), (92, 0.20)),
        2: ((252, 0.75), (184, 0.50)),
        3: ((290, 1.00), (216, 0.70)),
    }[tahap]
    for idx_g, (d, op) in ((2, rings_cfg[0]), (1, rings_cfg[1])):
        rg = ellipse(scr, cx - d / 2, cy - d / 2, d, d, "Cincin %d" % idx_g,
                     fill="transparent", stroke=KACA_GARIS, strokeWeight=1)
        setp([rg], opacity=op)

    # 3. Lingkar cahaya radial di belakang logo (gradien, tanpa blur).
    #    Berhenti di 0.70 agar tidak ada tepi keras di batas lingkaran.
    hd, hop = {1: (196, 0.55), 2: (320, 0.85), 3: (356, 1.00)}[tahap]
    halo = ellipse(scr, cx - hd / 2, cy - hd / 2, hd, hd,
                   "Lingkar cahaya logo", fill=PRIMER)
    setp([halo], fills=[{"type": "radialGradient",
                         "stops": [PRIMER + "73", PRIMER + "2E", PRIMER + "00"]}],
         opacity=hop)

    # 4. Tiga bintang orbit emas yang menyapu searah jarum jam
    sparks_cfg = {
        1: ((cx - 2, cy - 44, 6), (cx + 34, cy - 2, 5), (cx - 30, cy + 24, 5), 0.30),
        2: ((cx + 108, cy - 84, 8), (cx + 122, cy + 42, 6), (cx - 116, cy - 32, 6), 0.90),
        3: ((cx + 126, cy - 98, 8), (cx + 110, cy + 82, 6), (cx - 136, cy + 16, 6), 1.00),
    }[tahap]
    for idx_s in range(3):
        sx, sy, sd = sparks_cfg[idx_s]
        sp = ellipse(scr, sx, sy, sd, sd, "Bintang orbit %d" % (idx_s + 1),
                     fill=SOROT_EMAS)
        setp([sp], opacity=sparks_cfg[3])

    # 5. Pertahankan proporsi logo saat tumbuh dan mengendap di dalam cincin.
    lebar = {1: 76, 2: 216, 3: 194}[tahap]
    mark = logo_aspira(scr, cx - lebar / 2, cy - lebar * 100 / 776, lebar)
    setp(mark, opacity=0.62 if tahap == 1 else 1.0)

    # 6. Pil status kecil di kiri atas
    pil_lbl = {1: "Memuat…", 2: "Menyiapkan ASPIRA…", 3: "Siap · Desa Cantilan"}[tahap]
    pil_st = frame(scr, 20, 28, 0, 32, "Pil status buka", fill=KACA,
                   cornerRadius=16, stroke=KACA_GARIS, strokeWeight=1,
                   layout="horizontal", gap=8, padding=[0, 12, 0, 12],
                   sizingH="hug", sizingV="fixed", crossAlign="center")
    setp([pil_st], opacity={1: 0.55, 2: 0.85, 3: 1.0}[tahap])
    ellipse(pil_st, 0, 0, 6, 6, "Titik status buka", fill=SOROT_EMAS)
    text(pil_st, 0, 0, pil_lbl, size=12, weight="Semi Bold", color=DI_PERMUKAAN,
         sizingH="hug", name="Teks status buka")

    # 7. Slogan di bawah logo
    sy = {1: 524, 2: 514, 3: 512}[tahap]
    ts = text(scr, 24, sy, "Suara warga, terjawab", size=16, color=LEMAH,
              w=W - 48, align="center", name="Pembuka slogan")
    setp([ts], opacity={1: 0.0, 2: 0.75, 3: 1.0}[tahap])

    # 8. Bilah progres tipis (144 px) yang terisi penuh saat logo mengendap
    pw = {1: 44, 2: 104, 3: 144}[tahap]
    track = frame(scr, 123, 610, 144, 6, "Pembuka progres", fill=KACA_TEBAL,
                  cornerRadius=3, sizingH="fixed", sizingV="fixed", clip=True)
    rect(track, 0, 0, pw, 6, "Pembuka isi progres", fill=PRIMER, cornerRadius=3)

    # 9. Petunjuk interaksi & kaki merek
    text(scr, 24, 634, "Ketuk layar untuk mempercepat", size=12, color=LEMAH,
         w=W - 48, align="center", name="Pembuka petunjuk")
    text(scr, 24, 772, "ASPIRA · Desa Cantilan", size=12, color=LEMAH,
         w=W - 48, align="center", name="Pembuka kaki")
    return scr


# ═══════════════════════════════════════════════════════════════════════════════
# BARIS 0 · ALUR PEMBUKA LOGO OTOMATIS (benih → lahir → mengendap → Masuk)
# ═══════════════════════════════════════════════════════════════════════════════
for idx_b, (nm_b, cap_b) in enumerate((
    ("Pembuka / compact", "0a · Pembuka 1 — benih logo"),
    ("Pembuka 2 / compact", "0b · Pembuka 2 — logo lahir"),
    ("Pembuka 3 / compact", "0c · Pembuka 3 — logo mengendap → Masuk"),
)):
    xb = idx_b * (W + GAP_X)
    caption(xb, Y0 - 28, cap_b)
    bangun_pembuka(xb, Y0, nm_b, tahap=idx_b + 1)


# ═══════════════════════════════════════════════════════════════════════════════
# BARIS 1 · ALUR UTAMA WARGA (semua viewport mobile tepat 390×844)
# ═══════════════════════════════════════════════════════════════════════════════

# ── 1 · Masuk ────────────────────────────────────────────────────────────────
X = 0
caption(X, Y1 - 28, "1 · Masuk — orb bercahaya minimalis")
masuk = layar(X, Y1, "Masuk / compact")
latar_cahaya(masuk, W, H, pola="atas")

# Tombol kaca ganti tema di pojok kanan atas
tombol_ikon_kaca(masuk, W - 20 - 48, 40, 48, "bulan")

# Centerpiece orb kaca bercahaya ASPIRA
logo_orb_aspira(masuk, (W - 176) // 2, 72, ukuran=88)

badan_m = frame(masuk, 0, 198, W, H - 198, "Badan masuk", fill="transparent",
                layout="vertical", gap=14, padding=[0, 24, 24, 24],
                sizingH="fixed", sizingV="fixed")
j_m = frame(badan_m, 0, 0, W - 48, None, "Kepala masuk", fill="transparent",
            layout="vertical", gap=8, sizingH="fixed", sizingV="hug",
            crossAlign="center")
text(j_m, 0, 0, "Selamat datang", size=28, weight="Semi Bold",
     color=DI_PERMUKAAN, align="center", sizingH="fill", letterSpacing=-0.6)
text(j_m, 0, 0, "Masuk untuk melapor dan memantau\ntindak lanjut warga bersama.",
     size=14, color=LEMAH, align="center", sizingH="fill", lh=20)

for judul, nilai, punya_mata in (
    ("Email", "nama@email.com", False),
    ("Kata sandi", "Masukkan kata sandi Anda", True),
):
    kf = frame(badan_m, 0, 0, W - 48, None, "Grup " + judul, fill="transparent",
               layout="vertical", gap=6, sizingH="fixed", sizingV="hug")
    text(kf, 0, 0, judul, size=12, weight="Semi Bold", color=DI_PERMUKAAN, sizingH="fill")
    box = kartu_kaca(kf, 0, 0, W - 48, 52, "Isian/" + judul, isi=KACA,
                     radius=16, blur=0, bayang=False, layout="horizontal",
                     gap=12, padding=[0, 16, 0, 16], mainAlign="spaceBetween",
                     crossAlign="center")
    text(box, 0, 0, nilai, size=14, color=LEMAH)
    if punya_mata:
        ikon(box, 0, 0, 18, "mata-tutup", LEMAH, tebal=1.7)

text(badan_m, 0, 0, "Lupa kata sandi?", size=14, weight="Semi Bold",
     color=PRIMER, w=W - 48, align="right", name="Tautan lupa sandi")

aksi_m = frame(badan_m, 0, 0, W - 48, None, "Aksi masuk", fill="transparent",
               layout="vertical", gap=12, sizingH="fixed", sizingV="hug")
tombol(aksi_m, 0, 0, W - 48, 54, "Masuk", gaya="tinta", ikon_kanan="panah")

# Pemisah horizontal "Atau lanjutkan dengan"
pemisah = frame(aksi_m, 0, 0, W - 48, 20, "Pemisah masuk", fill="transparent",
                layout="horizontal", gap=12, sizingH="fixed", sizingV="fixed",
                mainAlign="center", crossAlign="center")
rect(pemisah, 0, 0, 72, 1, "Garis kiri", fill=KACA_GARIS)
text(pemisah, 0, 0, "Atau lanjutkan dengan", size=12, color=LEMAH, sizingH="hug")
rect(pemisah, 0, 0, 72, 1, "Garis kanan", fill=KACA_GARIS)

# Tombol Google pil penuh
btn_g = kartu_kaca(aksi_m, 0, 0, W - 48, 52, "Tombol — Lanjutkan dengan Google",
                   isi=KACA, radius=26, blur=0, bayang=False,
                   layout="horizontal", gap=10, mainAlign="center",
                   crossAlign="center")
ikon_google(btn_g, 0, 0, 18)
text(btn_g, 0, 0, "Lanjutkan dengan Google", size=14, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="hug")

# Tautan daftar bawah (nama dipertahankan untuk proto.py)
btn_d = frame(aksi_m, 0, 0, W - 48, 48, "Tombol — Belum punya akun? Daftar",
              fill="transparent", layout="horizontal", gap=4,
              mainAlign="center", crossAlign="center",
              sizingH="fixed", sizingV="fixed")
text(btn_d, 0, 0, "Belum punya akun?", size=14, color=LEMAH, sizingH="hug")
text(btn_d, 0, 0, "Daftar", size=14, weight="Semi Bold", color=PRIMER, sizingH="hug")

text(badan_m, 0, 0,
     "Warga dan Admin masuk lewat halaman ini\ndengan email atau Google.",
     size=12, color=LEMAH, w=W - 48, align="center", lh=18,
     name="Catatan peran masuk")

# ── 2 · Beranda ──────────────────────────────────────────────────────────────
X += W + GAP_X
caption(X, Y1 - 28, "2 · Beranda — gulir & dock terpadu")
bangun_beranda(X, Y1, "Beranda / compact", filter_aktif="Semua")

# ── 3a · Lapor 1/5: Kategori ─────────────────────────────────────────────────
X += W + GAP_X
caption(X, Y1 - 28, "3a · Lapor 1/5 — kategori")
lap1 = layar(X, Y1, "Lapor langkah 1 / compact")
latar_cahaya(lap1, W, H, pola="kanan")
appbar(lap1, "Buat laporan", "Langkah 1 dari 5 · Kategori", kembali=True)
b1 = area_gulir(lap1, y=84, h=672, pad_t=12, pad_x=20, pad_b=24, gap=16)
bilah_progres(b1, W - 40, aktif=1)
peringatan_darurat(b1, W - 40)
head1 = frame(b1, 0, 0, W - 40, None, "Kepala lapor 1", fill="transparent",
              layout="vertical", gap=4, sizingH="fixed", sizingV="hug")
text(head1, 0, 0, "Apa yang ingin dilaporkan?", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill")
text(head1, 0, 0, "Pilih kategori agar diteruskan ke petugas terkait.",
     size=14, color=LEMAH, w=W - 40, lh=20)
for nama, ik, sub, on in (
        ("Jalan rusak", "jalan", "Lubang, retak, atau aspal ambles", True),
        ("Lampu jalan mati", "lampu", "Penerangan padam atau redup", False),
        ("Tumpukan sampah", "sampah", "Sampah menumpuk di area umum", False),
        ("Saluran & drainase", "air", "Got tersumbat atau genangan air", False)):
    kartu = kartu_kaca(b1, 0, 0, W - 40, None, "Pilihan " + nama,
                       isi=KACA_MAWAR if on else KACA, radius=20,
                       blur=16 if on else 0, bayang=False, layout="horizontal",
                       gap=12, padding=[16, 16, 16, 16], mainAlign="spaceBetween",
                       crossAlign="center")
    kiri = frame(kartu, 0, 0, 280, None, "Isi pilihan", fill="transparent",
                 layout="horizontal", gap=12, sizingH="fixed", sizingV="hug",
                 crossAlign="center")
    ling = frame(kiri, 0, 0, 44, 44, "Lingkaran ikon",
                 fill=DI_FOTO if on else KACA_TEBAL, cornerRadius=22,
                 layout="horizontal", mainAlign="center", crossAlign="center",
                 sizingH="fixed", sizingV="fixed")
    ikon(ling, 0, 0, 20, ik, DI_FOTO_TERANG if on else DI_PERMUKAAN)
    tkol = frame(kiri, 0, 0, 224, None, "Teks kategori", fill="transparent",
                 layout="vertical", gap=0, sizingH="fixed", sizingV="hug")
    text(tkol, 0, 0, nama, size=16, weight="Semi Bold", color=DI_PERMUKAAN, sizingH="fill")
    text(tkol, 0, 0, sub, size=12, color=LEMAH, sizingH="fill")
    if on:
        ikon(kartu, 0, 0, 20, "centang", PRIMER, tebal=2.1)
kaki1 = frame(lap1, 0, H - 88, W, 88, "Bilah aksi lapor 1", fill="transparent",
              layout="horizontal", padding=[12, 20, 16, 20],
              sizingH="fixed", sizingV="fixed", crossAlign="center")
tombol(kaki1, 0, 0, W - 40, 56, "Lanjut ke foto", gaya="tinta", ikon_kanan="panah")

# ── 3b · Lapor 2/5: Foto ─────────────────────────────────────────────────────
X += W + GAP_X
caption(X, Y1 - 28, "3b · Lapor 2/5 — foto")
lap2 = layar(X, Y1, "Lapor langkah 2 / compact")
latar_cahaya(lap2, W, H, pola="atas")
appbar(lap2, "Buat laporan", "Langkah 2 dari 5 · Foto", kembali=True)
b2 = area_gulir(lap2, y=84, h=672, pad_t=12, pad_x=20, pad_b=24, gap=20)
bilah_progres(b2, W - 40, aktif=2)
head2 = frame(b2, 0, 0, W - 40, None, "Kepala lapor 2", fill="transparent",
              layout="vertical", gap=4, sizingH="fixed", sizingV="hug")
text(head2, 0, 0, "Unggah bukti foto", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill")
text(head2, 0, 0, "Foto yang jelas mempercepat verifikasi di lapangan.",
     size=14, color=LEMAH, w=W - 40, lh=20)
unggah = kartu_kaca(b2, 0, 0, W - 40, 184, "Unggah foto", isi=KACA,
                    radius=24, blur=16, bayang=False, layout="vertical", gap=8,
                    mainAlign="center", crossAlign="center")
setp(unggah, stroke=KACA_GARIS, strokeWeight=1, dashes=[6, 6])
ling_c = frame(unggah, 0, 0, 56, 56, "Lingkaran kamera", fill=KACA_TEBAL,
               cornerRadius=28, layout="horizontal", mainAlign="center",
               crossAlign="center", sizingH="fixed", sizingV="fixed")
ikon(ling_c, 0, 0, 24, "kamera", PRIMER)
text(unggah, 0, 0, "Ambil foto atau pilih dari galeri", size=14, weight="Semi Bold",
     color=DI_PERMUKAAN)
text(unggah, 0, 0, "JPG atau PNG · Maksimal 3 foto", size=12, color=LEMAH)
label_kapital(b2, 0, 0, "Foto terpilih (3)", size=12)
pilih = frame(b2, 0, 0, W - 40, 104, "Foto terpilih", fill="transparent",
              layout="horizontal", gap=12, sizingH="fixed", sizingV="fixed",
              crossAlign="center")
foto(pilih, 0, 0, 108, 104, "Foto 1", "foto-jalan-rusak.jpg", radius=20)
foto(pilih, 0, 0, 108, 104, "Foto 2", "foto-drainase.jpg", radius=20)
foto(pilih, 0, 0, 108, 104, "Foto 3", "foto-sampah.jpg", radius=20)
kaki2 = frame(lap2, 0, H - 88, W, 88, "Bilah aksi lapor 2", fill="transparent",
              layout="horizontal", padding=[12, 20, 16, 20],
              sizingH="fixed", sizingV="fixed", crossAlign="center")
tombol(kaki2, 0, 0, W - 40, 56, "Lanjut ke lokasi", gaya="tinta", ikon_kanan="panah")

# ── 3c · Lapor 3/5: Lokasi ───────────────────────────────────────────────────
X += W + GAP_X
caption(X, Y1 - 28, "3c · Lapor 3/5 — lokasi & 50 m")
lap3 = layar(X, Y1, "Lapor langkah 3 / compact")
latar_cahaya(lap3, W, H, pola="kanan")
appbar(lap3, "Buat laporan", "Langkah 3 dari 5 · Lokasi", kembali=True)
b3 = area_gulir(lap3, y=84, h=672, pad_t=12, pad_x=20, pad_b=24, gap=16)
bilah_progres(b3, W - 40, aktif=3)
text(b3, 0, 0, "Tentukan titik lokasi", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill")
map_prev = frame(b3, 0, 0, W - 40, 200, "Pratinjau peta lokasi", fill=VARIAN,
                 cornerRadius=24, clip=True, stroke=KACA_GARIS, strokeWeight=1,
                 sizingH="fixed", sizingV="fixed")
foto(map_prev, 0, 0, W - 40, 200, "Foto peta mini", "peta-satelit-lampu.jpg")
halo_m = ellipse(map_prev, 94 - 20, 134 - 20, 40, 40, "Halo lokasi mini", fill="#4285F4")
setp([halo_m], fills=[{"type": "radialGradient",
                       "stops": ["#4285F44D", "#4285F414", "#4285F400"]}])
ellipse(map_prev, 94 - 7, 134 - 7, 14, 14, "Titik lokasi mini", fill="#FFFFFF")
ellipse(map_prev, 94 - 5, 134 - 5, 10, 10, "Inti lokasi mini", fill="#4285F4")
pin_m = pin_peta(map_prev, (W - 40) // 2, 128, "lokasi", ST["Diproses"][0],
                 "Penanda titik GPS", aktif=True, latar=ST["Diproses"][1])
bayangan(pin_m, y=5, blur=14, alpha=0.5)
atr_m = pil(map_prev, 12, 164, 0, 24, "Atribusi peta mini", isi="#0C0B1099", radius=12)
setp(atr_m, sizingH="hug", padding=[0, 12, 0, 12], gap=0)
setp(atr_m, x=12)
text(atr_m, 0, 0, "Satelit · Esri", size=12, color=DI_FOTO,
     name="Teks atribusi mini")
btn_gps = tombol_ikon_kaca(map_prev, W - 40 - 48, 152, 36, "target", isi=KARTU,
                           warna=DI_PERMUKAAN, label="Tombol fokus GPS")
bayangan_halus(btn_gps)

lok_k = kartu_kaca(b3, 0, 0, W - 40, 72, "Kartu alamat GPS", isi=KACA,
                   radius=20, blur=0, bayang=False, layout="horizontal",
                   gap=12, padding=[0, 16, 0, 16], crossAlign="center")
ip3 = frame(lok_k, 0, 0, 40, 40, "Ikon GPS", fill=KACA_TEBAL, cornerRadius=20,
            layout="horizontal", mainAlign="center", crossAlign="center",
            sizingH="fixed", sizingV="fixed")
ikon(ip3, 0, 0, 18, "lokasi", PRIMER)
tk_l = frame(lok_k, 0, 0, 248, 40, "Teks GPS", fill="transparent",
             layout="vertical", gap=0, sizingH="fixed", sizingV="hug")
text(tk_l, 0, 0, "Jl. Merdeka 12, Desa Cantilan", size=14, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill")
text(tk_l, 0, 0, "GPS aktif · Akurasi 8 m", size=12, color=LEMAH, sizingH="fill")

serupa = kartu_kaca(b3, 0, 0, W - 40, 64, "Laporan serupa 50 m", isi=KACA_MAWAR,
                    radius=16, blur=0, bayang=False, layout="horizontal",
                    gap=12, padding=[8, 16, 8, 16], mainAlign="spaceBetween",
                    crossAlign="center")
ks_l = frame(serupa, 0, 0, 260, 48, "Teks serupa", fill="transparent",
             layout="horizontal", gap=8, sizingH="fixed", sizingV="fixed",
             crossAlign="center")
ikon(ks_l, 0, 0, 18, "lokasi", PRIMER)
t_sr = frame(ks_l, 0, 0, 232, 40, "Label serupa", fill="transparent",
             layout="vertical", gap=0, sizingH="fixed", sizingV="hug")
text(t_sr, 0, 0, "1 laporan serupa dalam 50 m", size=12, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill")
text(t_sr, 0, 0, "Dukung agar cepat ditangani", size=12, color=LEMAH, sizingH="fill")
ikon(serupa, 0, 0, 14, "kanan", DI_PERMUKAAN, tebal=1.7)

label_kapital(b3, 0, 0, "Patokan tambahan (opsional)", size=12)
pat = kartu_kaca(b3, 0, 0, W - 40, 52, "Isian patokan", isi=KACA, radius=16,
                 blur=0, bayang=False, layout="horizontal",
                 padding=[0, 16, 0, 16], crossAlign="center")
text(pat, 0, 0, "Depan Balai RW 04, dekat pos ronda", size=14, color=DI_PERMUKAAN)
kaki3 = frame(lap3, 0, H - 88, W, 88, "Bilah aksi lapor 3", fill="transparent",
              layout="horizontal", padding=[12, 20, 16, 20],
              sizingH="fixed", sizingV="fixed", crossAlign="center")
tombol(kaki3, 0, 0, W - 40, 56, "Lanjut ke deskripsi", gaya="tinta", ikon_kanan="panah")

# ── 3d · Lapor 4/5: Deskripsi ────────────────────────────────────────────────
X += W + GAP_X
caption(X, Y1 - 28, "3d · Lapor 4/5 — deskripsi")
lap4 = layar(X, Y1, "Lapor langkah 4 / compact")
latar_cahaya(lap4, W, H, pola="atas")
appbar(lap4, "Buat laporan", "Langkah 4 dari 5 · Deskripsi", kembali=True)
b4 = area_gulir(lap4, y=84, h=672, pad_t=12, pad_x=20, pad_b=24, gap=16)
bilah_progres(b4, W - 40, aktif=4)
text(b4, 0, 0, "Jelaskan singkat masalahnya", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill")
g_jdl = frame(b4, 0, 0, W - 40, None, "Grup judul", fill="transparent",
              layout="vertical", gap=8, sizingH="fixed", sizingV="hug")
label_kapital(g_jdl, 0, 0, "Judul singkat", size=12)
jdl_b = kartu_kaca(g_jdl, 0, 0, W - 40, 56, "Isian judul", isi=KACA,
                   radius=16, blur=0, bayang=False, layout="horizontal",
                   padding=[0, 16, 0, 16], crossAlign="center")
text(jdl_b, 0, 0, "Jalan berlubang depan Balai RW 04", size=14, color=DI_PERMUKAAN)

g_dsk = frame(b4, 0, 0, W - 40, None, "Grup keterangan", fill="transparent",
              layout="vertical", gap=8, sizingH="fixed", sizingV="hug")
label_kapital(g_dsk, 0, 0, "Keterangan tambahan", size=12)
dsk_b = kartu_kaca(g_dsk, 0, 0, W - 40, 160, "Isian keterangan", isi=KACA,
                   radius=20, blur=0, bayang=False, layout="vertical", padding=16)
text(dsk_b, 0, 0, "Aspal berlubang sekitar 40 cm di depan balai RW 04. "
     "Membahayakan pengendara motor saat malam atau hujan.",
     size=14, color=DI_PERMUKAAN, w=W - 72, lh=22)

priv4 = frame(b4, 0, 0, W - 40, 48, "Jaminan privasi", fill="transparent",
              layout="horizontal", gap=8, padding=[0, 4, 0, 4],
              sizingH="fixed", sizingV="fixed", crossAlign="center")
ikon(priv4, 0, 0, 18, "perisai", PRIMER)
text(priv4, 0, 0, "Identitas Anda disamarkan di tampilan publik.",
     size=12, color=LEMAH, sizingH="fill")

kaki4 = frame(lap4, 0, H - 88, W, 88, "Bilah aksi lapor 4", fill="transparent",
              layout="horizontal", padding=[12, 20, 16, 20],
              sizingH="fixed", sizingV="fixed", crossAlign="center")
tombol(kaki4, 0, 0, W - 40, 56, "Tinjau laporan", gaya="tinta", ikon_kanan="panah")

# ── 3e · Lapor 5/5: Tinjau & Kirim ───────────────────────────────────────────
X += W + GAP_X
caption(X, Y1 - 28, "3e · Lapor 5/5 — kartu kaca terpadu")
lap5 = layar(X, Y1, "Lapor langkah 5 / compact")
latar_cahaya(lap5, W, H, pola="kanan")
appbar(lap5, "Buat laporan", "Langkah 5 dari 5 · Tinjau & kirim", kembali=True)
b5 = area_gulir(lap5, y=84, h=672, pad_t=12, pad_x=20, pad_b=24, gap=20)
bilah_progres(b5, W - 40, aktif=5)
text(b5, 0, 0, "Periksa sebelum dikirim", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill")

ring = kartu_kaca(b5, 0, 0, W - 40, None, "Ringkasan laporan", isi=KACA,
                  radius=24, blur=18, layout="vertical", gap=16, padding=20)
atas_r = frame(ring, 0, 0, W - 80, 80, "Header tinjauan", fill="transparent",
               layout="horizontal", gap=12, sizingH="fixed", sizingV="fixed",
               crossAlign="center")
foto(atas_r, 0, 0, 80, 80, "Foto ringkasan", "foto-jalan-rusak.jpg", radius=16)
rk = frame(atas_r, 0, 0, 218, 72, "Teks ringkasan", fill="transparent",
           layout="vertical", gap=4, sizingH="fixed", sizingV="hug")
lencana(rk, "Jalan rusak", *ST["Diverifikasi"], h=24, size=12, dot=False)
text(rk, 0, 0, "Jalan berlubang Balai RW", size=16, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill")
text(rk, 0, 0, "Jl. Merdeka 12 · 3 foto", size=12, color=LEMAH, sizingH="fill")

rect(ring, 0, 0, W - 80, 1, "Garis tinjau 1", fill=GARIS)
sec_d = frame(ring, 0, 0, W - 80, None, "Tinjau deskripsi", fill="transparent",
              layout="vertical", gap=4, sizingH="fixed", sizingV="hug")
label_kapital(sec_d, 0, 0, "Deskripsi", size=12)
text(sec_d, 0, 0, "Aspal berlubang sekitar 40 cm di depan balai RW 04. "
     "Membahayakan pengendara motor saat hujan.", size=14, color=DI_PERMUKAAN,
     w=W - 80, lh=20)

rect(ring, 0, 0, W - 80, 1, "Garis tinjau 2", fill=GARIS)
sec_p = frame(ring, 0, 0, W - 80, None, "Tinjau patokan", fill="transparent",
              layout="vertical", gap=4, sizingH="fixed", sizingV="hug")
label_kapital(sec_p, 0, 0, "Patokan lokasi", size=12)
text(sec_p, 0, 0, "Depan Balai RW 04, dekat pos ronda", size=14, color=LEMAH, sizingH="fill")

kaki5 = frame(lap5, 0, H - 88, W, 88, "Bilah aksi lapor 5", fill="transparent",
              layout="horizontal", padding=[12, 20, 16, 20],
              sizingH="fixed", sizingV="fixed", crossAlign="center")
tombol(kaki5, 0, 0, W - 40, 56, "Kirim laporan sekarang", gaya="tinta", ikon_kanan="kirim")

# ── 4 · Peta ─────────────────────────────────────────────────────────────────
X += W + GAP_X
caption(X, Y1 - 28, "4 · Peta — satelit Google Maps")
bangun_peta(X, Y1, "Peta / compact", pin_aktif="jalan")

# ── 5 · Detail laporan ───────────────────────────────────────────────────────
X += W + GAP_X
caption(X, Y1 - 28, "5 · Detail — gulir & CTA tetap")
bangun_detail(X, Y1, "Detail laporan / compact", didukung=False)

# ── 6 · Aspirasi ─────────────────────────────────────────────────────────────
X += W + GAP_X
caption(X, Y1 - 28, "6 · Aspirasi — cincin & dock terpadu")
bangun_aspirasi(X, Y1, "Aspirasi / compact", tab_aktif="Terbaru")

# ── 7 · Profil ───────────────────────────────────────────────────────────────
X += W + GAP_X
caption(X, Y1 - 28, "7 · Profil — gulir & dock terpadu")
prof = layar(X, Y1, "Profil / compact")
latar_cahaya(prof, W, H, pola="atas")

vp_p = area_gulir(prof, y=0, h=H, pad_t=0, pad_x=0, pad_b=108, gap=0)
appbar(vp_p, "Profil", "Akun warga terverifikasi")

isi_p = frame(vp_p, 0, 0, W, None, "Isi profil", fill="transparent",
              layout="vertical", gap=24, padding=[12, 20, 0, 20],
              sizingH="fixed", sizingV="hug")

kartu_id = frame(isi_p, 0, 0, W - 40, 156, "Kartu identitas", fill=KARTU,
                 cornerRadius=24, clip=True, stroke=KACA_GARIS, strokeWeight=1,
                 sizingH="fixed", sizingV="fixed")
foto(kartu_id, 0, 0, W - 40, 156, "Latar identitas", "foto-kota.jpg")
lapis = rect(kartu_id, 0, 0, W - 40, 156, "Lapis tinta", fill=DI_FOTO_TERANG)
setp([lapis], opacity=0.84)
avatar(kartu_id, 20, 20, 48, "SW", isi="#FFFFFF", warna=DI_FOTO_TERANG, size=16)
b_id = lencana(kartu_id, "Terverifikasi", *ST["Selesai"], h=24, size=12)
setp(b_id, x=W - 40 - 132, y=24)
text(kartu_id, 20, 88, "Sari Wulandari", size=20, weight="Semi Bold", color=DI_FOTO)
text(kartu_id, 20, 118, "sari.wulandari@desa.id · Warga RW 04", size=12, color=DI_FOTO_LEMAH)

ringkasan_kaca(isi_p, W - 40, (
    ("Laporan", "3", None),
    ("Dukungan", "24", None),
    ("Usulan", "1", None),
), kepala_label=None, tautan=None, berwarna=False, tinggi_ubin=80)

grup_menu = kartu_kaca(isi_p, 0, 0, W - 40, None, "Kartu pengaturan", isi=KACA,
                       radius=24, blur=18, layout="vertical", gap=0,
                       padding=[8, 0, 8, 0], clip=True)
MENU = [
    ("Ganti tema (Gelap / Cerah)", "bulan", False),
    ("Laporan saya", "dokumen", False),
    ("Notifikasi", "lonceng", False),
    ("Bantuan & darurat", "tanya", False),
    ("Keluar", "keluar", True),
]
for idx, (nama, ik, bahaya) in enumerate(MENU):
    if idx > 0:
        div_row = frame(grup_menu, 0, 0, W - 40, 1, "Garis menu %d" % idx,
                        fill="transparent", layout="horizontal",
                        padding=[0, 20, 0, 64], sizingH="fixed", sizingV="fixed")
        rect(div_row, 0, 0, W - 124, 1, "Isi garis %d" % idx, fill=GARIS)
    m = frame(grup_menu, 0, 0, W - 40, 56, "Menu " + nama, fill="transparent",
              layout="horizontal", padding=[0, 20, 0, 16],
              sizingH="fixed", sizingV="fixed", mainAlign="spaceBetween",
              crossAlign="center")
    mk = frame(m, 0, 0, 268, 36, "Kiri menu", fill="transparent",
               layout="horizontal", gap=12, sizingH="hug", sizingV="fixed",
               crossAlign="center")
    kot_i = frame(mk, 0, 0, 36, 36, "Wadah ikon",
                  fill=ST["Ditolak"][1] if bahaya else KACA_TEBAL,
                  cornerRadius=12, layout="horizontal", mainAlign="center",
                  crossAlign="center", sizingH="fixed", sizingV="fixed")
    ikon(kot_i, 0, 0, 16, ik, ST["Ditolak"][0] if bahaya else DI_PERMUKAAN)
    text(mk, 0, 0, nama, size=14, weight="Semi Bold",
         color=ST["Ditolak"][0] if bahaya else DI_PERMUKAAN, sizingH="hug")
    ikon(m, 0, 0, 14, "kanan", LEMAH, tebal=1.7)

nav_bawah(prof, "profil")


# ═══════════════════════════════════════════════════════════════════════════════
# BARIS 2 · LAYAR LEBAR (EXPANDED) + SUB-LAYAR LENGKAP
# ═══════════════════════════════════════════════════════════════════════════════
Y2 = Y1 + H + ROW_GAP
EX_W, EX_H = 900, 744

# ── 8 · Beranda expanded ─────────────────────────────────────────────────────
caption(0, Y2 - 28, "8 · Beranda — expanded (≥ 840 px)")
eks = layar(0, Y2, "Beranda / expanded", w=EX_W, h=EX_H, alir=False)
latar_cahaya(eks, EX_W, EX_H, pola="admin")
appbar(eks, "Selamat pagi, Sari Wulandari", "Desa Cantilan · 3 laporan saya", w=EX_W,
       aksi=[("bulan", "ikon", 48), ("SW", "avatar", 48)], pad=32)
dua = frame(eks, 0, 84, EX_W, EX_H - 84, "Dua kolom", fill="transparent",
            layout="horizontal", gap=24, padding=[8, 32, 24, 32],
            sizingH="fixed", sizingV="fixed", crossAlign="min")
kiri = frame(dua, 0, 0, 388, None, "Kolom kiri", fill="transparent",
             layout="vertical", gap=20, sizingH="fixed", sizingV="hug")
hero_ex = kartu_kaca(kiri, 0, 0, 388, 120, "Kartu sorotan expanded", isi=KACA_MAWAR,
                     radius=24, blur=18, layout="horizontal", gap=12, padding=20,
                     mainAlign="spaceBetween", crossAlign="center")
he_l = frame(hero_ex, 0, 0, 288, 76, "Teks sorotan expanded", fill="transparent",
             layout="vertical", gap=4, sizingH="fixed", sizingV="hug")
lencana(he_l, "Diproses", *ST["Diproses"], h=24, size=12)
text(he_l, 0, 0, "Lampu jalan mati · #A-0142", size=16, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill")
text(he_l, 0, 0, "Jl. Merdeka 12 · Estimasi minggu ini", size=12,
     color=LEMAH, sizingH="fill")
panah_bulat(hero_ex, 0, 0, d=44, isi=DI_FOTO, warna=DI_FOTO_TERANG)

ringkasan_kaca(kiri, 388, (
    ("Menunggu", "1", "Menunggu"),
    ("Diproses", "1", "Diproses"),
    ("Selesai", "1", "Selesai"),
), kepala_label="Laporan saya", tautan=None, berwarna=True, tinggi_ubin=80)
tombol(kiri, 0, 0, 388, 48, "Buat laporan baru", gaya="tinta", ikon_kanan="plus", size=14)
peringatan_darurat(kiri, 388)
label_kapital(kiri, 0, 0, "Terakhir saya laporkan", size=12)
for judul, lokasi, status, berkas in (
        ("Lampu jalan mati", "Jl. Merdeka 12", "Diproses", "foto-lampu-jalan.jpg"),
        ("Tumpukan sampah", "Jl. Dago 44", "Selesai", "foto-sampah.jpg")):
    fg, bg = ST[status]
    r = kartu_kaca(kiri, 0, 0, 388, 72, "Ringkas — " + judul, isi=KACA,
                   radius=20, blur=0, bayang=False, layout="horizontal",
                   gap=12, padding=12, crossAlign="center")
    foto(r, 0, 0, 48, 48, "Foto ringkas", berkas, radius=12)
    kol = frame(r, 0, 0, 176, 40, "Teks ringkas", fill="transparent",
                layout="vertical", gap=0, sizingH="fixed", sizingV="hug")
    text(kol, 0, 0, judul, size=14, weight="Semi Bold", color=DI_PERMUKAAN, sizingH="fill")
    text(kol, 0, 0, lokasi, size=12, color=LEMAH, sizingH="fill")
    lencana(r, status, fg, bg, h=24, size=12)

kanan = frame(dua, 0, 0, 424, None, "Kolom kanan", fill="transparent",
              layout="vertical", gap=16, sizingH="fixed", sizingV="hug")
text(kanan, 0, 0, "Laporan terbaru di sekitar", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill")
ke_f = frame(kanan, 0, 0, 424, 520, "Kartu jalan rusak", fill=KARTU,
             cornerRadius=28, clip=True, stroke=KACA_GARIS, strokeWeight=1,
             sizingH="fixed", sizingV="fixed")
kf_i = foto(ke_f, 0, 0, 424, 520, "Foto jalan rusak", "foto-jalan-rusak.jpg")
scrim(kf_i, 0, 260, 424, 260, akhir="#180F1DEB")
b_ke = lencana(kf_i, "Diverifikasi", *ST["Diverifikasi"], h=26, size=12)
setp(b_ke, x=20, y=20)
text(kf_i, 20, 440, "Jalan berlubang", size=24, weight="Semi Bold", color=DI_FOTO, w=320)
text(kf_i, 20, 474, "Jl. Cihampelas 8 · 3 hari lalu", size=12, color=DI_FOTO_LEMAH, w=320)
panah_bulat(kf_i, 364, 460, d=40)


def bangun_detail_expanded(x, y, nama_frame, didukung=False):
    de = layar(x, y, nama_frame, w=EX_W, h=EX_H, alir=False)
    latar_cahaya(de, EX_W, EX_H, pola="admin")
    appbar(de, "Detail laporan", "Laporan #A-0142", w=EX_W, kembali=True,
           aksi=[("bulan", "ikon", 48), ("hati", "ikon", 48)], pad=32)
    dua2 = frame(de, 0, 84, EX_W, EX_H - 84, "Dua kolom detail", fill="transparent",
                 layout="horizontal", gap=24, padding=[8, 32, 24, 32],
                 sizingH="fixed", sizingV="fixed", crossAlign="min")
    kiri2 = frame(dua2, 0, 0, 484, None, "Kolom foto", fill="transparent",
                  layout="vertical", gap=16, sizingH="fixed", sizingV="hug")
    pf_e = frame(kiri2, 0, 0, 484, 560, "Foto detail", fill=KARTU,
                 cornerRadius=28, clip=True, stroke=KACA_GARIS, strokeWeight=1,
                 sizingH="fixed", sizingV="fixed")
    pf_i = foto(pf_e, 0, 0, 484, 560, "Foto detail lampu", "foto-lampu-jalan.jpg")
    scrim(pf_i, 0, 320, 484, 240, akhir="#180F1DEB")
    bd_e = lencana(pf_i, "Diproses", *ST["Diproses"], h=26, size=12)
    setp(bd_e, x=20, y=20)
    text(pf_i, 20, 484, "Lampu jalan mati", size=24, weight="Semi Bold", color=DI_FOTO, w=400)
    text(pf_i, 20, 518, "Jl. Merdeka 12 · 2 hari lalu", size=12, color=DI_FOTO_LEMAH, w=400)

    kanan2 = frame(dua2, 0, 0, 328, None, "Kolom status", fill="transparent",
                   layout="vertical", gap=16, sizingH="fixed", sizingV="hug")
    row_i1 = frame(kanan2, 0, 0, 328, 56, "Info expanded 1", fill="transparent",
                   layout="horizontal", gap=8, sizingH="fixed", sizingV="fixed")
    row_i2 = frame(kanan2, 0, 0, 328, 56, "Info expanded 2", fill="transparent",
                   layout="horizontal", gap=8, sizingH="fixed", sizingV="fixed")
    for rw, ik, lb in ((row_i1, "lampu", "Lampu mati"),
                       (row_i1, "lokasi", "Merdeka · 180 m"),
                       (row_i2, "jam", "2 hari lalu"),
                       (row_i2, "hati", "25 dukungan" if didukung else "24 dukungan")):
        ut = kartu_kaca(rw, 0, 0, 160, 56, "Ubin exp " + lb, isi=KACA,
                        radius=16, blur=0, bayang=False, layout="horizontal",
                        gap=8, padding=[0, 12, 0, 12], crossAlign="center")
        ikon(ut, 0, 0, 18, ik, PRIMER, tebal=1.8)
        text(ut, 0, 0, lb, size=12, weight="Semi Bold", color=DI_PERMUKAAN, sizingH="hug")

    text(kanan2, 0, 0, "Deskripsi warga", size=16, weight="Semi Bold",
         color=DI_PERMUKAAN, sizingH="fill")
    text(kanan2, 0, 0, "Lampu penerangan di depan gang mati sejak Senin malam. "
         "Jalan jadi gelap dan rawan.", size=14, color=LEMAH, w=328, lh=20)
    rect(kanan2, 0, 0, 328, 1, "Garis detail expanded", fill=GARIS)
    text(kanan2, 0, 0, "Progres penanganan", size=16, weight="Semi Bold",
         color=DI_PERMUKAAN, sizingH="fill")
    for label, ket in (("Menunggu", "12 Mei, 09:14"),
                       ("Diverifikasi", "12 Mei, 11:02"),
                       ("Diproses", "13 Mei, 08:30")):
        fg, bg = ST[label]
        row_r = frame(kanan2, 0, 0, 328, 28, "Riwayat " + label, fill="transparent",
                      layout="horizontal", sizingH="fixed", sizingV="fixed",
                      mainAlign="spaceBetween", crossAlign="center")
        lencana(row_r, label, fg, bg, h=24, size=12)
        text(row_r, 0, 0, ket, size=12, color=LEMAH, sizingH="hug", features={"tnum": True})
    if didukung:
        tombol_cta_hero(kanan2, 0, 0, 328, 64, "Laporan didukung",
                        "25 warga mendukung", ik_kiri="centang",
                        nama="Tombol — Didukung (25)", aktif=True)
    else:
        tombol_cta_hero(kanan2, 0, 0, 328, 64, "Dukung laporan ini",
                        "24 warga mendukung", ik_kiri="hati",
                        nama="Tombol — Dukung laporan (24)", aktif=False)
    return de


EX2 = EX_W + GAP_X
caption(EX2, Y2 - 28, "9 · Detail laporan — expanded")
bangun_detail_expanded(EX2, Y2, "Detail laporan / expanded", didukung=False)

# ── 10 · Daftar akun ─────────────────────────────────────────────────────────
S2X = EX2 + EX_W + GAP_X
caption(S2X, Y2 - 28, "10 · Daftar akun")
daftar = layar(S2X, Y2, "Daftar / compact")
latar_cahaya(daftar, W, H, pola="penuh")
appbar(daftar, "Daftar akun", "Khusus warga Desa Cantilan", kembali=True)
bd = area_gulir(daftar, y=84, h=H - 84, pad_t=12, pad_x=24, pad_b=24, gap=16)
for judul, nilai, ik in (("Nama lengkap", "Sari Wulandari", "profil"),
                         ("Email", "sari.wulandari@desa.id", "suara"),
                         ("RT / RW", "RW 04 · Desa Cantilan", "lokasi"),
                         ("Buat kata sandi", "••••••••", "gembok")):
    kf = frame(bd, 0, 0, W - 48, None, "Grup " + judul, fill="transparent",
               layout="vertical", gap=8, sizingH="fixed", sizingV="hug")
    text(kf, 0, 0, judul, size=12, weight="Semi Bold", color=LEMAH, sizingH="fill")
    bx = kartu_kaca(kf, 0, 0, W - 48, 52, "Isian/" + judul, isi=KACA,
                    radius=16, blur=0, bayang=False, layout="horizontal",
                    gap=12, padding=[0, 16, 0, 16], crossAlign="center")
    ikon(bx, 0, 0, 18, ik, PRIMER)
    text(bx, 0, 0, nilai, size=14, color=DI_PERMUKAAN)
text(bd, 0, 0, "Akun baru otomatis terdaftar sebagai peran Warga.",
     size=12, color=LEMAH, w=W - 48)
tombol(bd, 0, 0, W - 48, 56, "Buat akun & masuk", gaya="tinta", ikon_kanan="panah")
tombol(bd, 0, 0, W - 48, 48, "Sudah punya akun? Masuk", gaya="kaca", size=14)

# ── 11 · Laporan saya (dock kaca terpadu tetap di bawah!) ────────────────────
S2X += W + GAP_X
caption(S2X, Y2 - 28, "11 · Laporan saya — gulir & dock terpadu")
lap_saya = layar(S2X, Y2, "Laporan saya / compact")
latar_cahaya(lap_saya, W, H, pola="kanan")

isi_ls_wrap = area_gulir(lap_saya, y=0, h=H, pad_t=16, pad_x=20, pad_b=108, gap=20)
top_ls = frame(isi_ls_wrap, 0, 0, W - 40, 48, "Baris atas laporan", fill="transparent",
               layout="horizontal", sizingH="fixed", sizingV="fixed",
               mainAlign="spaceBetween", crossAlign="center")
tombol_ikon_kaca(top_ls, 0, 0, 48, "kembali")
tombol(top_ls, 0, 0, 112, 44, "Lapor", gaya="kaca", ikon_kanan="plus", size=14)

hdr_ls = frame(isi_ls_wrap, 0, 0, W - 40, None, "Judul laporan saya", fill="transparent",
               layout="vertical", gap=4, sizingH="fixed", sizingV="hug",
               crossAlign="center")
text(hdr_ls, 0, 0, "Laporan saya", size=24, weight="Semi Bold",
     color=DI_PERMUKAAN, align="center", w=W - 40)
text(hdr_ls, 0, 0, "3 laporan tercatat · Mei", size=12, color=LEMAH,
     align="center", w=W - 40)

rings_ls = frame(isi_ls_wrap, 0, 0, W - 40, 84, "Cincin status saya",
                 fill="transparent", layout="horizontal", gap=8,
                 sizingH="fixed", sizingV="fixed", mainAlign="spaceBetween",
                 crossAlign="center")
for lbl, num, on in (("Tunggu", "1", False), ("Verif", "0", False),
                     ("Proses", "1/3", True), ("Selesai", "1", False)):
    cincin_progres(rings_ls, 0, 0, 48, num, aktif=on, label=lbl,
                   nama={"Tunggu": "Ringkas Menunggu", "Proses": "Ringkas Diproses",
                         "Selesai": "Ringkas Selesai"}.get(lbl, "Ringkas Verif"))

isi_ls = frame(isi_ls_wrap, 0, 0, W - 40, None, "Isi laporan saya", fill="transparent",
               layout="vertical", gap=16, sizingH="fixed", sizingV="hug")
for idx_ls, (judul, kode, lok_t, st, wkt, img) in enumerate((
        ("Lampu jalan mati", "#A-0142", "Jl. Merdeka 12", "Diproses", "2 hari lalu", "foto-lampu-jalan.jpg"),
        ("Jalan berlubang", "#A-0148", "Balai RW 04", "Menunggu", "Baru saja", "foto-jalan-rusak.jpg"),
        ("Tumpukan sampah", "#A-0118", "Jl. Dago 44", "Selesai", "6 hari lalu", "foto-sampah.jpg"))):
    fg, bg = ST[st]
    is_top = (idx_ls == 0)
    kl = kartu_kaca(isi_ls, 0, 0, W - 40, 116, "Item laporan — " + judul,
                    isi=KACA_MAWAR if is_top else KACA, radius=24,
                    blur=18 if is_top else 0, bayang=is_top,
                    layout="horizontal", gap=16, padding=16, crossAlign="center")
    foto(kl, 0, 0, 80, 80, "Foto item", img, radius=16)
    col = frame(kl, 0, 0, 222, None, "Isi item", fill="transparent",
                layout="vertical", gap=4, sizingH="fixed", sizingV="hug")
    top_i = frame(col, 0, 0, 222, 24, "Atas item", fill="transparent",
                  layout="horizontal", sizingH="fixed", sizingV="fixed",
                  mainAlign="spaceBetween", crossAlign="center")
    lencana(top_i, st, fg, bg, h=24, size=12)
    text(top_i, 0, 0, kode, size=12, color=LEMAH, sizingH="hug", features={"tnum": True})
    text(col, 0, 0, judul, size=16, weight="Semi Bold", color=DI_PERMUKAAN, sizingH="fill")
    text(col, 0, 0, lok_t + " · " + wkt, size=12, color=LEMAH, sizingH="fill")

nav_bawah(lap_saya, "beranda")

# ── 12 · Notifikasi ──────────────────────────────────────────────────────────
S2X += W + GAP_X
caption(S2X, Y2 - 28, "12 · Notifikasi")
notif = layar(S2X, Y2, "Notifikasi / compact")
latar_cahaya(notif, W, H, pola="atas")
appbar(notif, "Notifikasi", "Pembaruan laporan & usulan", kembali=True)
isi_n = area_gulir(notif, y=84, h=H - 84, pad_t=12, pad_x=20, pad_b=32, gap=16)
label_kapital(isi_n, 0, 0, "Hari ini", size=12)
for jdl, ket, wkt, st, baru in (
        ("Laporan #A-0142 sedang diproses", "Perbaikan lampu jalan dijadwalkan minggu ini.", "2 jam lalu", "Diproses", True),
        ("Usulan Anda diverifikasi", "Perbaikan trotoar Dago mendapat 184 dukungan.", "5 jam lalu", "Diverifikasi", True)):
    fg, bg = ST[st]
    kn = kartu_kaca(isi_n, 0, 0, W - 40, None, "Notif — " + jdl,
                    isi=KACA_MAWAR if baru else KACA, radius=20, blur=0,
                    bayang=False, layout="vertical", gap=8, padding=20)
    tn = frame(kn, 0, 0, W - 80, 24, "Atas notif", fill="transparent",
               layout="horizontal", sizingH="fixed", sizingV="fixed",
               mainAlign="spaceBetween", crossAlign="center")
    lencana(tn, st, fg, bg, h=24, size=12)
    text(tn, 0, 0, wkt, size=12, color=LEMAH, sizingH="hug")
    text(kn, 0, 0, jdl, size=14, weight="Semi Bold", color=DI_PERMUKAAN, sizingH="fill")
    text(kn, 0, 0, ket, size=12, color=LEMAH, w=W - 80, lh=16)

label_kapital(isi_n, 0, 0, "Minggu ini", size=12)
kn3 = kartu_kaca(isi_n, 0, 0, W - 40, None, "Notif — Laporan selesai",
                 isi=KACA, radius=20, blur=0, bayang=False,
                 layout="vertical", gap=8, padding=20)
tn3 = frame(kn3, 0, 0, W - 80, 24, "Atas notif 3", fill="transparent",
            layout="horizontal", sizingH="fixed", sizingV="fixed",
            mainAlign="spaceBetween", crossAlign="center")
lencana(tn3, "Selesai", *ST["Selesai"], h=24, size=12)
text(tn3, 0, 0, "6 hari lalu", size=12, color=LEMAH, sizingH="hug")
text(kn3, 0, 0, "Laporan #A-0118 telah selesai", size=14, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill")
text(kn3, 0, 0, "Tumpukan sampah di Jl. Dago 44 sudah diangkut.",
     size=12, color=LEMAH, w=W - 80, lh=16)

# ── 13 · State Detail expanded didukung ──────────────────────────────────────
S2X += W + GAP_X
caption(S2X, Y2 - 28, "State · Detail expanded didukung")
bangun_detail_expanded(S2X, Y2, "Detail — didukung / expanded", didukung=True)


# ═══════════════════════════════════════════════════════════════════════════════
# BARIS 3 · STATE INTERAKTIF LENGKAP + 8 LEMBAR OVERLAY KACA
# ═══════════════════════════════════════════════════════════════════════════════
Y3 = Y2 + H + ROW_GAP
S3X = 0

caption(S3X, Y3 - 28, "State · Beranda filter Jalan")
bangun_beranda(S3X, Y3, "Beranda — Jalan / compact", filter_aktif="Jalan")

S3X += W + GAP_X
caption(S3X, Y3 - 28, "State · Beranda filter Lampu")
bangun_beranda(S3X, Y3, "Beranda — Lampu / compact", filter_aktif="Lampu")

S3X += W + GAP_X
caption(S3X, Y3 - 28, "State · Beranda filter Sampah")
bangun_beranda(S3X, Y3, "Beranda — Sampah / compact", filter_aktif="Sampah")

S3X += W + GAP_X
caption(S3X, Y3 - 28, "State · Peta pin Lampu")
bangun_peta(S3X, Y3, "Peta — Lampu / compact", pin_aktif="lampu")

S3X += W + GAP_X
caption(S3X, Y3 - 28, "State · Peta pin Sampah")
bangun_peta(S3X, Y3, "Peta — Sampah / compact", pin_aktif="sampah")

S3X += W + GAP_X
caption(S3X, Y3 - 28, "State · Detail didukung")
bangun_detail(S3X, Y3, "Detail — didukung / compact", didukung=True)

S3X += W + GAP_X
caption(S3X, Y3 - 28, "State · Aspirasi Terpopuler")
bangun_aspirasi(S3X, Y3, "Aspirasi — Terpopuler / compact", tab_aktif="Terpopuler")

S3X += W + GAP_X
caption(S3X, Y3 - 28, "State · Aspirasi Selesai")
bangun_aspirasi(S3X, Y3, "Aspirasi — Selesai / compact", tab_aktif="Selesai")

# ── 8 OVERLAY KACA BURAM ─────────────────────────────────────────────────────
OX = S3X + W + GAP_X

caption(OX, Y3 - 28, "Overlay · Laporan terkirim")
ov_ok = kartu_kaca(PAGE, OX, Y3, 358, 344, "Overlay — Laporan terkirim", isi=KARTU,
                   radius=32, blur=20, layout="vertical", gap=12, padding=24,
                   mainAlign="center", crossAlign="center")
cek_ok = frame(ov_ok, 0, 0, 64, 64, "Lingkaran sukses", fill=ST["Selesai"][1],
               cornerRadius=32, layout="horizontal", mainAlign="center",
               crossAlign="center", sizingH="fixed", sizingV="fixed")
ikon(cek_ok, 0, 0, 28, "centang", ST["Selesai"][0], tebal=2.2)
text(ov_ok, 0, 0, "Laporan terkirim", size=24, weight="Semi Bold",
     color=DI_PERMUKAAN, align="center", w=310)
text(ov_ok, 0, 0, "Nomor #A-0148. Petugas Desa Cantilan akan memverifikasi dalam 1×24 jam.",
     size=14, color=LEMAH, align="center", w=310, lh=20)
tombol(ov_ok, 0, 0, 310, 48, "Lihat laporan saya", gaya="tinta", size=14)
tombol(ov_ok, 0, 0, 310, 44, "Kembali ke Beranda", gaya="kaca", size=14)

caption(OX, Y3 + 388, "Overlay · Tulis usulan")
ov_us = kartu_kaca(PAGE, OX, Y3 + 416, 358, 368, "Overlay — Tulis usulan", isi=KARTU,
                   radius=32, blur=20, layout="vertical", gap=12, padding=20)
rect(ov_us, 0, 0, 40, 4, "Pegangan lembar", fill=KACA_TEBAL, cornerRadius=2)
kep_u = frame(ov_us, 0, 0, 318, 36, "Kepala usulan", fill="transparent",
              layout="horizontal", sizingH="fixed", sizingV="fixed",
              mainAlign="spaceBetween", crossAlign="center")
text(kep_u, 0, 0, "Tulis usulan baru", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="hug")
tombol_ikon_kaca(kep_u, 0, 0, 36, "tutup", isi=KACA_TEBAL, warna=DI_PERMUKAAN)
bx1 = kartu_kaca(ov_us, 0, 0, 318, 48, "Isian judul usulan", isi=KACA,
                 radius=16, blur=0, bayang=False, layout="horizontal",
                 padding=[0, 16, 0, 16], crossAlign="center")
text(bx1, 0, 0, "Pengadaan tempat sampah pilah RW 04", size=14, color=DI_PERMUKAAN)
bx2 = kartu_kaca(ov_us, 0, 0, 318, 96, "Isian rincian usulan", isi=KACA,
                 radius=16, blur=0, bayang=False, layout="vertical", padding=16)
text(bx2, 0, 0, "Usulan 3 titik tempat sampah organik & anorganik di jalan utama RW 04.",
     size=14, color=LEMAH, w=286, lh=20)
tombol(ov_us, 0, 0, 318, 52, "Kirim usulan", gaya="tinta", ikon_kanan="kirim")

OX2 = OX + 358 + 48
caption(OX2, Y3 - 28, "Overlay · Usulan terkirim")
ov_uok = kartu_kaca(PAGE, OX2, Y3, 358, 284, "Overlay — Usulan terkirim", isi=KARTU,
                    radius=32, blur=20, layout="vertical", gap=12, padding=24,
                    mainAlign="center", crossAlign="center")
ck_u = frame(ov_uok, 0, 0, 56, 56, "Lingkaran sukses usulan", fill=ST["Selesai"][1],
             cornerRadius=28, layout="horizontal", mainAlign="center",
             crossAlign="center", sizingH="fixed", sizingV="fixed")
ikon(ck_u, 0, 0, 24, "centang", ST["Selesai"][0], tebal=2.2)
text(ov_uok, 0, 0, "Usulan dipublikasikan", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, align="center", w=310)
text(ov_uok, 0, 0, "Warga lain kini bisa mendukung usulan Anda di halaman Aspirasi.",
     size=14, color=LEMAH, align="center", w=310, lh=20)
tombol(ov_uok, 0, 0, 310, 48, "Selesai", gaya="tinta", size=14)

caption(OX2, Y3 + 324, "Overlay · Detail aspirasi")
ov_da = kartu_kaca(PAGE, OX2, Y3 + 352, 358, 408, "Overlay — Detail aspirasi",
                   isi=KARTU, radius=32, blur=20, layout="vertical",
                   gap=16, padding=24)
kep_da = frame(ov_da, 0, 0, 310, 36, "Kepala detail aspirasi", fill="transparent",
               layout="horizontal", sizingH="fixed", sizingV="fixed",
               mainAlign="spaceBetween", crossAlign="center")
lencana(kep_da, "Diverifikasi", *ST["Diverifikasi"], h=26, size=12)
tombol_ikon_kaca(kep_da, 0, 0, 36, "tutup", isi=KACA_TEBAL, warna=DI_PERMUKAAN)
text(ov_da, 0, 0, "Perbaikan trotoar Dago", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill")
text(ov_da, 0, 0, "Rina Kartika · RW 02 · 184 dukungan", size=12,
     color=LEMAH, sizingH="fill")
text(ov_da, 0, 0, "Trotoar sepanjang 120 m di depan SDN berlubang saat hujan.",
     size=14, color=LEMAH, w=310, lh=20)
rect(ov_da, 0, 0, 310, 1, "Garis detail aspirasi", fill=GARIS)
res_d = frame(ov_da, 0, 0, 310, None, "Tanggapan resmi desa", fill="transparent",
              layout="vertical", gap=4, padding=0, sizingH="fixed", sizingV="hug")
label_kapital(res_d, 0, 0, "Tanggapan Desa Cantilan", warna=PRIMER, size=12)
text(res_d, 0, 0, "Sudah masuk jadwal perbaikan minggu depan bersama tim teknis desa.",
     size=12, color=DI_PERMUKAAN, w=310, lh=16)
tombol(ov_da, 0, 0, 310, 48, "Dukung usulan (185)", gaya="tinta", ikon_kanan="hati", size=14)

OX3 = OX2 + 358 + 48
caption(OX3, Y3 - 28, "Overlay · Bantuan & darurat")
ov_hlp = kartu_kaca(PAGE, OX3, Y3, 358, 308, "Overlay — Bantuan", isi=KARTU,
                    radius=32, blur=20, layout="vertical", gap=16, padding=24)
text(ov_hlp, 0, 0, "Bantuan & layanan darurat", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill")
peringatan_darurat(ov_hlp, 310)
text(ov_hlp, 0, 0, "ASPIRA melayani laporan fasilitas umum non-darurat. "
     "Untuk kebakaran, medis, atau keamanan, langsung hubungi 112.",
     size=14, color=LEMAH, w=310, lh=20)
tombol(ov_hlp, 0, 0, 310, 48, "Mengerti", gaya="tinta")

caption(OX3, Y3 + 352, "Overlay · Atur ulang sandi")
ov_pw = kartu_kaca(PAGE, OX3, Y3 + 380, 358, 280, "Overlay — Atur ulang sandi",
                   isi=KARTU, radius=32, blur=20, layout="vertical",
                   gap=12, padding=24)
text(ov_pw, 0, 0, "Atur ulang kata sandi", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill")
text(ov_pw, 0, 0, "Masukkan email terdaftar untuk menerima tautan pemulihan kata sandi.",
     size=14, color=LEMAH, w=310, lh=20)
bpw = kartu_kaca(ov_pw, 0, 0, 310, 48, "Isian email reset", isi=KACA,
                 radius=16, blur=0, bayang=False, layout="horizontal",
                 gap=8, padding=[0, 16, 0, 16], crossAlign="center")
ikon(bpw, 0, 0, 18, "profil", PRIMER)
text(bpw, 0, 0, "sari.wulandari@desa.id", size=14, color=DI_PERMUKAAN)
tombol(ov_pw, 0, 0, 310, 48, "Kirim tautan reset", gaya="tinta", size=14)

OX4 = OX3 + 358 + 48
caption(OX4, Y3 - 28, "Overlay · Konfirmasi keluar")
ov_out = kartu_kaca(PAGE, OX4, Y3, 342, 232, "Overlay — Konfirmasi keluar",
                    isi=KARTU, radius=32, blur=20, layout="vertical",
                    gap=12, padding=24)
text(ov_out, 0, 0, "Keluar dari akun?", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill")
text(ov_out, 0, 0, "Draf laporan yang belum dikirim tetap tersimpan aman di perangkat Anda.",
     size=14, color=LEMAH, w=294, lh=20)
bar_o = frame(ov_out, 0, 0, 294, 48, "Tombol keluar", fill="transparent",
              layout="horizontal", gap=12, sizingH="fixed", sizingV="fixed")
tombol(bar_o, 0, 0, 138, 48, "Batal", gaya="kaca", size=14)
tombol(bar_o, 0, 0, 144, 48, "Ya, keluar", gaya="tinta", size=14)

caption(OX4, Y3 + 280, "Overlay · Filter & cari peta")
ov_fp = kartu_kaca(PAGE, OX4, Y3 + 308, 358, None, "Overlay — Filter peta",
                   isi=KARTU, radius=32, blur=20, layout="vertical",
                   gap=12, padding=20, sizingH="fixed", sizingV="hug")
kep_fp = frame(ov_fp, 0, 0, 318, 36, "Kepala filter peta", fill="transparent",
               layout="horizontal", sizingH="fixed", sizingV="fixed",
               mainAlign="spaceBetween", crossAlign="center")
text(kep_fp, 0, 0, "Cari & saring peta", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="hug")
tombol_ikon_kaca(kep_fp, 0, 0, 36, "tutup", isi=KACA_TEBAL, warna=DI_PERMUKAAN)
bx_fp = kartu_kaca(ov_fp, 0, 0, 318, 48, "Isian cari peta", isi=KACA,
                   radius=16, blur=0, bayang=False, layout="horizontal",
                   gap=8, padding=[0, 16, 0, 16], crossAlign="center")
ikon(bx_fp, 0, 0, 18, "cari", PRIMER)
text(bx_fp, 0, 0, "Jl. Merdeka, Desa Cantilan", size=14, color=DI_PERMUKAAN)
label_kapital(ov_fp, 0, 0, "Jenis peta", size=12)
jp = frame(ov_fp, 0, 0, 318, 36, "Pilihan jenis peta", fill="transparent",
           layout="horizontal", gap=8, sizingH="fixed", sizingV="fixed",
           crossAlign="center")
chip(jp, 0, 0, "Satelit", aktif=True, h=36, size=12)
chip(jp, 0, 0, "Hibrida", aktif=False, h=36, size=12)
chip(jp, 0, 0, "Standar", aktif=False, h=36, size=12)
label_kapital(ov_fp, 0, 0, "Pilih kategori cepat", size=12)
for kat_lbl, ik_k in (("Jalan rusak", "jalan"), ("Lampu jalan mati", "lampu"),
                      ("Tumpukan sampah", "sampah")):
    rfp = kartu_kaca(ov_fp, 0, 0, 318, 44, "Filter peta — " + kat_lbl, isi=KACA,
                     radius=16, blur=0, bayang=False, layout="horizontal",
                     padding=[0, 16, 0, 16], mainAlign="spaceBetween",
                     crossAlign="center")
    kfp = frame(rfp, 0, 0, 224, 32, "Kiri filter", fill="transparent",
                layout="horizontal", gap=8, sizingH="hug", sizingV="fixed",
                crossAlign="center")
    ikon(kfp, 0, 0, 16, ik_k, PRIMER)
    text(kfp, 0, 0, kat_lbl, size=14, weight="Semi Bold", color=DI_PERMUKAAN, sizingH="hug")
    ikon(rfp, 0, 0, 14, "kanan", LEMAH, tebal=1.7)
tombol(ov_fp, 0, 0, 318, 48, "Tampilkan semua", gaya="tinta", size=14)

tool("save_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})
print("halaman 03 selesai: Poppins + dock terpadu tetap + gulir 390x844")
