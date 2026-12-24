#!/usr/bin/env python3
"""Halaman 04 · Layar Admin — Obsidian Plum Glass (Gelap default) & Pearl Mauve Glass (Cerah).

Sidebar gelap/terang bersih dengan pil aktif kaca, ambient glow rose-plum lembut
di belakang panel, tipografi Poppins (Semi Bold / Regular), ikon modern bersudut
bulat, kartu KPI sorotan kaca mawar, grafik batang ber-track kaca, dan 5 modal.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib.py")).read())
start()
tool("open_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})

PAGE = [p for p in run("page.list") if p["name"].startswith("04")][0]["id"]
run("page.select", {"id": PAGE})
run("page.setBackground", {"id": PAGE, "color": {"$var": "warna/permukaan"}})

label_kapital(PAGE, 0, 0, "RANCANGAN §7.2 · OBSIDIAN PLUM GLASS · POPPINS · PANEL PETUGAS")
text(PAGE, 0, 24, "Layar admin", size=32, weight="Semi Bold", color=DI_PERMUKAAN,
     name="Judul halaman", letterSpacing=-0.8)
text(PAGE, 0, 68, "Panel kaca buram di atas cahaya ambient rose-plum, tipografi Poppins, "
     "ikon modern bersudut bulat, kartu KPI sorotan kaca mawar, dan 5 modal interaktif.",
     size=16, color=LEMAH, w=1180, lh=24, name="Keterangan halaman")

DW, DH = 1200, 824
CH = 844
GAP = 64
Y1 = 144
W_SIDE = 240
W_KERJA = DW - W_SIDE
W_ISI = W_KERJA - 64


def caption(x, y, s):
    label_kapital(PAGE, x, y, s, warna=LEMAH, size=12)


def layar_admin(x, y, nama_frame, w=DW, h=DH, pola="admin"):
    """Frame admin tanpa auto-layout agar cahaya ambient berada di belakang panel."""
    scr = frame(PAGE, x, y, w, h, nama_frame, fill=PERMUKAAN, cornerRadius=32,
                sizingH="fixed", sizingV="fixed", clip=True)
    latar_cahaya(scr, w, h, pola=pola)
    return scr


def area_gulir_admin(parent, w=390, h=CH, pad_b=24, gap=16):
    vp = frame(parent, 0, 0, w, h, "Area gulir", fill="transparent",
               clip=True, overflow="vertical", sizingH="fixed", sizingV="fixed")
    return frame(vp, 0, 0, w, None, "Konten gulir", fill="transparent",
                 layout="vertical", gap=gap, padding=[20, 20, pad_b, 20],
                 sizingH="fixed", sizingV="hug")


def sidebar(parent, w, h, aktif="Dasbor"):
    """Sidebar bersih dengan pil aktif kaca buram."""
    s = frame(parent, 0, 0, w, h, "Sidebar", fill=SIDEBAR, layout="vertical",
              gap=0, padding=[24, 16, 24, 16], sizingH="fixed", sizingV="fixed",
              mainAlign="spaceBetween")
    atas = frame(s, 0, 0, w - 32, None, "Bagian atas sidebar", fill="transparent",
                 layout="vertical", gap=8, sizingH="fixed", sizingV="hug")
    kepala = frame(atas, 0, 0, w - 32, 48, "Kepala sidebar", fill="transparent",
                   layout="horizontal", gap=12, sizingH="fixed", sizingV="fixed",
                   crossAlign="center")
    logo_box = frame(kepala, 0, 0, 40, 40, "Logo", fill=PRIMER, cornerRadius=12,
                     layout="horizontal", mainAlign="center", crossAlign="center",
                     sizingH="fixed", sizingV="fixed")
    bayangan_primer(logo_box, alpha=0.26)
    ikon(logo_box, 0, 0, 20, "suara", DI_PRIMER, tebal=1.9)
    kol = frame(kepala, 0, 0, w - 84, 40, "Nama", fill="transparent",
                layout="vertical", gap=0, sizingH="fixed", sizingV="hug")
    text(kol, 0, 0, "ASPIRA", size=16, weight="Semi Bold", color=DI_SIDEBAR,
         sizingH="fill", letterSpacing=0.8)
    text(kol, 0, 0, "Desa Cantilan", size=12, color=DI_SIDEBAR_LEMAH, sizingH="fill")

    rect(atas, 0, 0, w - 32, 16, "Jarak", fill="transparent")
    label_kapital(atas, 0, 0, "Menu utama", warna=DI_SIDEBAR_LEMAH, size=12)
    for nama, ik in (("Dasbor", "grafik"), ("Kelola laporan", "dokumen"),
                     ("Kelola aspirasi", "hati"), ("Pengaturan", "pengaturan")):
        on = (nama == aktif)
        item = frame(atas, 0, 0, w - 32, 48, "Menu " + nama,
                     fill=SIDEBAR_AKTIF if on else "transparent",
                     cornerRadius=16, layout="horizontal", gap=12,
                     padding=[0, 12, 0, 12], sizingH="fixed", sizingV="fixed",
                     crossAlign="center")
        if on:
            setp(item, stroke=KACA_GARIS, strokeWeight=1)
        ikon(item, 0, 0, 20, ik, DI_SIDEBAR_AKTIF if on else DI_SIDEBAR_LEMAH,
             tebal=1.95 if on else 1.65)
        text(item, 0, 0, nama, size=14, weight="Semi Bold" if on else "Regular",
             color=DI_SIDEBAR_AKTIF if on else DI_SIDEBAR, sizingH="hug")

    kaki_wrap = frame(s, 0, 0, w - 32, None, "Kaki sidebar", fill="transparent",
                      layout="vertical", gap=12, sizingH="fixed", sizingV="hug")
    kaki = kartu_kaca(kaki_wrap, 0, 0, w - 32, 60, "Petugas", isi=KACA,
                      radius=16, blur=0, bayang=False, layout="horizontal",
                      gap=12, padding=[0, 12, 0, 12], crossAlign="center")
    avatar(kaki, 0, 0, 36, "AP", isi=PRIMER_WADAH, warna=DI_PRIMER_WADAH, size=12)
    kol2 = frame(kaki, 0, 0, w - 104, 36, "Nama petugas", fill="transparent",
                 layout="vertical", gap=0, sizingH="fixed", sizingV="hug")
    text(kol2, 0, 0, "Agus Pratama", size=14, weight="Semi Bold",
         color=DI_SIDEBAR, sizingH="fill")
    text(kol2, 0, 0, "Verifikator · Aktif", size=12, color=DI_SIDEBAR_LEMAH,
         sizingH="fill")
    return s


def kepala_kerja(parent, w, judul, sub, aksi=("bulan", "cari")):
    k = frame(parent, 0, 0, w, 64, "Kepala area kerja", fill="transparent",
              layout="horizontal", sizingH="fixed", sizingV="fixed",
              mainAlign="spaceBetween", crossAlign="center")
    kol = frame(k, 0, 0, w - 120, None, "Judul", fill="transparent",
                layout="vertical", gap=2, sizingH="fixed", sizingV="hug")
    text(kol, 0, 0, judul, size=28, weight="Semi Bold", color=DI_PERMUKAAN,
         sizingH="fill", letterSpacing=-0.6)
    text(kol, 0, 0, sub, size=14, color=LEMAH, sizingH="fill")
    grup = frame(k, 0, 0, 108, 48, "Aksi kepala", fill="transparent",
                 layout="horizontal", gap=8, sizingH="hug", sizingV="fixed",
                 crossAlign="center")
    for ik in aksi:
        tombol_ikon_kaca(grup, 0, 0, 48, ik)
    return k


BARIS = [
    ("Sari W", "Lampu mati", "Jl. Merdeka 12", "Menunggu", "2 hari"),
    ("Budi S", "Jalan rusak", "Jl. Cihampelas 8", "Diverifikasi", "3 hari"),
    ("Rina K", "Sampah", "Jl. Dago 44", "Diproses", "4 hari"),
    ("Agus P", "Drainase", "Jl. Sukajadi 2", "Selesai", "6 hari"),
]

BARIS_LENGKAP = BARIS + [
    ("Dedi H", "Jalan rusak", "Jl. Braga 19", "Menunggu", "1 hari"),
    ("Lina M", "Lampu mati", "Gang Melati 3", "Diproses", "2 hari"),
]

BARIS_MENUNGGU = [b for b in BARIS_LENGKAP if b[3] == "Menunggu"] + [
    ("Tono R", "Drainase", "Jl. Kenanga 5", "Menunggu", "5 jam"),
]


def buat_tabel(parent, w, baris_data, tinggi=264):
    tabel = kartu_kaca(parent, 0, 0, w, tinggi, "Tabel laporan", isi=KACA,
                       radius=28, blur=18, layout="vertical", gap=0, clip=True)
    kepala = frame(tabel, 0, 0, w, 48, "Kepala tabel", fill="transparent",
                   layout="horizontal", gap=8, padding=[0, 20, 0, 20],
                   sizingH="fixed", sizingV="fixed", crossAlign="center")
    KOLOM = (("Pelapor", 148), ("Kategori", 130), ("Lokasi", 212),
             ("Status", 140), ("Waktu", 96), ("Aksi", 90))
    for judul, lebar in KOLOM:
        t = text(kepala, 0, 0, judul, size=12, weight="Semi Bold", color=LEMAH,
                 letterSpacing=0.6)
        setp(t, width=lebar, sizingH="fixed")
    for i, (pelapor, kategori, lokasi, status, waktu) in enumerate(baris_data):
        fg, bg = ST[status]
        baris = frame(tabel, 0, 0, w, 52, "Baris — " + pelapor,
                      fill=BARIS_SELANG if i % 2 == 0 else "transparent",
                      layout="horizontal", gap=8, padding=[0, 20, 0, 20],
                      sizingH="fixed", sizingV="fixed", crossAlign="center")
        for teks, lebar, warna, bobot in ((pelapor, 148, DI_PERMUKAAN, "Semi Bold"),
                                          (kategori, 130, DI_PERMUKAAN, "Regular"),
                                          (lokasi, 212, LEMAH, "Regular"),
                                          (None, 140, None, None),
                                          (waktu, 96, LEMAH, "Regular")):
            if teks is None:
                sel = frame(baris, 0, 0, 140, 28, "Sel status", fill="transparent",
                            layout="horizontal", sizingH="fixed", sizingV="fixed",
                            crossAlign="center")
                lencana(sel, status, fg, bg, h=26, size=12)
                continue
            t = text(baris, 0, 0, teks, size=14, weight=bobot, color=warna)
            setp(t, width=lebar, sizingH="fixed")
        tombol(baris, 0, 0, 80, 32, "Ubah", gaya="kaca", size=12)
    return tabel


def bangun_kelola_laporan(x, y, nama_frame, filter_st="Semua"):
    scr = layar_admin(x, y, nama_frame)
    sidebar(scr, W_SIDE, DH, "Kelola laporan")
    k_lap = frame(scr, W_SIDE, 0, W_KERJA, DH, "Area kerja laporan",
                  fill="transparent", layout="vertical", gap=24,
                  padding=[24, 32, 24, 32], sizingH="fixed", sizingV="fixed")
    SUBS = {
        "Semua": "18 laporan masuk · 7 menunggu verifikasi",
        "Menunggu": "3 laporan menunggu verifikasi petugas",
        "Diverifikasi": "2 laporan sudah diverifikasi lapangan",
        "Diproses": "2 laporan sedang dalam perbaikan",
        "Selesai": "2 laporan selesai ditangani minggu ini",
    }
    kepala_kerja(k_lap, W_ISI, "Kelola laporan", SUBS.get(filter_st, SUBS["Semua"]))

    bar_fil = frame(k_lap, 0, 0, W_ISI, 44, "Baris filter laporan",
                    fill="transparent", layout="horizontal", sizingH="fixed",
                    sizingV="fixed", mainAlign="spaceBetween", crossAlign="center")
    chips_l = frame(bar_fil, 0, 0, 580, 40, "Chip status laporan",
                    fill="transparent", layout="horizontal", gap=8,
                    sizingH="hug", sizingV="fixed")
    for s in ("Semua", "Menunggu", "Diverifikasi", "Diproses", "Selesai"):
        chip(chips_l, 0, 0, s, aktif=(s == filter_st), h=40, size=14)
    tombol(bar_fil, 0, 0, 156, 44, "Ubah status", gaya="tinta", size=14)

    if filter_st == "Semua":
        data = BARIS_LENGKAP
    elif filter_st == "Menunggu":
        data = BARIS_MENUNGGU
    else:
        data = [b for b in BARIS_LENGKAP if b[3] == filter_st] or BARIS[:2]
    buat_tabel(k_lap, W_ISI, data, tinggi=368)

    cat_l = frame(k_lap, 0, 0, W_ISI, 48, "Catatan verifikasi", fill="transparent",
                  layout="horizontal", gap=12, padding=[0, 4, 0, 4],
                  sizingH="fixed", sizingV="fixed", mainAlign="spaceBetween",
                  crossAlign="center")
    kiri_c = frame(cat_l, 0, 0, 620, 24, "Teks panduan", fill="transparent",
                   layout="horizontal", gap=8, sizingH="fixed", sizingV="fixed",
                   crossAlign="center")
    ikon(kiri_c, 0, 0, 16, "info", PRIMER)
    text(kiri_c, 0, 0, "Pastikan foto hasil perbaikan diunggah sebelum mengubah status menjadi Selesai.",
         size=12, color=LEMAH, sizingH="hug")
    tombol(cat_l, 0, 0, 156, 40, "Buka modal", gaya="kaca", ikon_kanan="panah", size=12)
    return scr


ADMIN_USULAN = [
    ("Perbaikan trotoar Dago", "Rina Kartika", "184", "Diverifikasi",
     "Terima kasih atas usulannya. Tim desa sudah menjadwalkan perbaikan trotoar minggu depan setelah pengiriman material selesai."),
    ("Taman baca di RW 04", "Budi Santoso", "96", "Menunggu",
     "Usulan sangat baik untuk anak-anak RW 04. Kami akan meninjau ruangan balai RW bersama karang taruna pekan ini."),
    ("Lampu penerangan gang", "Sari Wulandari", "71", "Diproses",
     "Pengadaan 4 unit lampu LED tenaga surya sudah masuk tahap pemasangan oleh teknisi desa."),
]


def bangun_kelola_aspirasi(x, y, nama_frame, dipilih_idx=0):
    asp_exp = layar_admin(x, y, nama_frame)
    sidebar(asp_exp, W_SIDE, DH, "Kelola aspirasi")
    k_asp = frame(asp_exp, W_SIDE, 0, W_KERJA, DH, "Area kerja aspirasi",
                  fill="transparent", layout="vertical", gap=24,
                  padding=[24, 32, 24, 32], sizingH="fixed", sizingV="fixed")
    kepala_kerja(k_asp, W_ISI, "Kelola aspirasi",
                 "8 usulan warga · 3 belum ditanggapi")

    split = frame(k_asp, 0, 0, W_ISI, 640, "Dua kolom aspirasi", fill="transparent",
                  layout="horizontal", gap=24, sizingH="fixed", sizingV="fixed",
                  crossAlign="min")
    daftar_u = frame(split, 0, 0, 432, 640, "Daftar usulan", fill="transparent",
                     layout="vertical", gap=16, sizingH="fixed", sizingV="fixed")
    for idx_u, (judul, nama, dkg, st, _draft) in enumerate(ADMIN_USULAN):
        fg, bg = ST[st]
        dipilih = (idx_u == dipilih_idx)
        ku = kartu_kaca(daftar_u, 0, 0, 432, None, "Usulan — " + judul,
                        isi=KACA_MAWAR if dipilih else KACA, radius=24,
                        blur=18 if dipilih else 0, bayang=dipilih,
                        layout="vertical", gap=8, padding=20)
        top_u = frame(ku, 0, 0, 392, 32, "Baris atas", fill="transparent",
                      layout="horizontal", sizingH="fixed", sizingV="fixed",
                      mainAlign="spaceBetween", crossAlign="center")
        lencana(top_u, st, fg, bg, h=24, size=12)
        text(top_u, 0, 0, dkg + " dukungan", size=12, weight="Semi Bold",
             color=PRIMER if dipilih else LEMAH, sizingH="hug", features={"tnum": True})
        text(ku, 0, 0, judul, size=16, weight="Semi Bold",
             color=DI_PERMUKAAN, sizingH="fill")
        text(ku, 0, 0, "Oleh " + nama + " · RW 04", size=12, color=LEMAH, sizingH="fill")

    jdl_s, nm_s, dkg_s, _st, draft_s = ADMIN_USULAN[dipilih_idx]
    panel_t = kartu_kaca(split, 0, 0, W_ISI - 456, 540, "Panel tanggapan",
                         isi=KACA, radius=28, blur=18, layout="vertical",
                         gap=20, padding=24)
    label_kapital(panel_t, 0, 0, "Tanggapan resmi petugas", warna=PRIMER, size=12)
    text(panel_t, 0, 0, jdl_s, size=24, weight="Semi Bold", color=DI_PERMUKAAN,
         sizingH="fill")
    text(panel_t, 0, 0, "Diusulkan " + nm_s + " · " + dkg_s + " dukungan warga",
         size=14, color=LEMAH, sizingH="fill")
    box_t = kartu_kaca(panel_t, 0, 0, W_ISI - 504, 176, "Isian tanggapan",
                       isi=KACA_TEBAL, radius=16, blur=0, bayang=False,
                       layout="vertical", padding=16)
    text(box_t, 0, 0, draft_s, size=14, color=DI_PERMUKAAN, w=W_ISI - 536, lh=22)
    cat_p = frame(panel_t, 0, 0, W_ISI - 504, 36, "Kebijakan tanggapan",
                  fill="transparent", layout="horizontal", gap=8,
                  sizingH="fixed", sizingV="fixed", crossAlign="center")
    ikon(cat_p, 0, 0, 16, "info", PRIMER)
    text(cat_p, 0, 0, "Tanggapan wajib memuat rencana tindakan dan perkiraan waktu.",
         size=12, color=LEMAH, sizingH="fill")
    kaki_t = frame(panel_t, 0, 0, W_ISI - 504, 52, "Aksi tanggapan",
                   fill="transparent", layout="horizontal", sizingH="fixed",
                   sizingV="fixed", mainAlign="spaceBetween", crossAlign="center")
    lencana(kaki_t, "Diproses", *ST["Diproses"], h=28, size=12)
    tombol(kaki_t, 0, 0, 200, 52, "Kirim tanggapan", gaya="tinta",
           ikon_kanan="kirim", size=14)
    return asp_exp


def bangun_modal_status(x, y, nama_frame, status_aktif="Diproses"):
    ov_st = kartu_kaca(PAGE, x, y, 420, 456, nama_frame, isi=KARTU,
                       radius=32, blur=20, layout="vertical", gap=16, padding=24)
    kep_st = frame(ov_st, 0, 0, 372, 36, "Kepala modal status", fill="transparent",
                   layout="horizontal", sizingH="fixed", sizingV="fixed",
                   mainAlign="spaceBetween", crossAlign="center")
    text(kep_st, 0, 0, "Ubah status laporan", size=20, weight="Semi Bold",
         color=DI_PERMUKAAN, sizingH="hug", letterSpacing=-0.4)
    tombol_ikon_kaca(kep_st, 0, 0, 36, "tutup", isi=KACA_TEBAL, warna=DI_PERMUKAAN)
    text(ov_st, 0, 0, "Laporan #A-0142 · Lampu mati · Jl. Merdeka 12", size=14,
         color=LEMAH, sizingH="fill")

    label_kapital(ov_st, 0, 0, "Pilih status baru", size=12)
    grid_st = frame(ov_st, 0, 0, 372, 92, "Pilihan status", fill="transparent",
                    layout="horizontal", gap=8, crossGap=8, wrap=True,
                    sizingH="fixed", sizingV="fixed")
    for st in ("Menunggu", "Diverifikasi", "Diproses", "Selesai"):
        fg, bg = ST[st]
        aktif = (st == status_aktif)
        pil_s = kartu_kaca(grid_st, 0, 0, 180, 42, "Opsi " + st,
                           isi=KACA_MAWAR if aktif else KACA, radius=16,
                           blur=0, bayang=False, layout="horizontal", gap=8,
                           padding=[0, 12, 0, 12], mainAlign="spaceBetween",
                           crossAlign="center")
        lencana(pil_s, st, fg, bg, h=24, size=12)
        if aktif:
            ikon(pil_s, 0, 0, 16, "centang", PRIMER, tebal=2.1)

    unggah_a = kartu_kaca(ov_st, 0, 0, 372, 64, "Unggah bukti hasil",
                          isi=KACA_MAWAR if status_aktif == "Selesai" else KACA,
                          radius=18, blur=0, bayang=False, layout="horizontal",
                          gap=12, padding=[0, 16, 0, 16], crossAlign="center")
    setp(unggah_a, stroke=PRIMER if status_aktif == "Selesai" else KACA_GARIS,
         strokeWeight=1, dashes=[5, 5])
    ikon(unggah_a, 0, 0, 20, "centang" if status_aktif == "Selesai" else "kamera",
         PRIMER)
    text(unggah_a, 0, 0,
         "Foto hasil perbaikan terlampir (1 berkas)" if status_aktif == "Selesai"
         else "Unggah foto bukti penanganan (opsional)",
         size=12, color=DI_PERMUKAAN if status_aktif == "Selesai" else LEMAH,
         sizingH="fill")

    aksi_st = frame(ov_st, 0, 0, 372, 52, "Tombol modal status", fill="transparent",
                    layout="horizontal", gap=12, sizingH="fixed", sizingV="fixed")
    tombol(aksi_st, 0, 0, 128, 52, "Batal", gaya="kaca", size=14)
    tombol(aksi_st, 0, 0, 232, 52, "Simpan status", gaya="tinta",
           ikon_kanan="centang", size=14)
    return ov_st


def bangun_laporan_compact(x, y, nama_frame, filter_st="Semua"):
    scr = layar_admin(x, y, nama_frame, w=390, h=CH, pola="kanan")
    kompak_l = area_gulir_admin(scr, w=390, h=CH, pad_b=24, gap=16)
    kepala_kerja(kompak_l, 350, "Kelola laporan",
                 "3 menunggu verifikasi" if filter_st == "Menunggu" else "12 laporan · 7 menunggu",
                 aksi=("bulan", "saring"))

    seg_l = kartu_kaca(kompak_l, 0, 0, 350, 44, "Tab admin", isi=KACA,
                       radius=22, blur=16, bayang=False, layout="horizontal",
                       gap=4, padding=4, crossAlign="center")
    tab1 = frame(seg_l, 0, 0, 169, 36, "Tab Laporan aktif", fill=KACA_TEBAL,
                 cornerRadius=18, stroke=KACA_GARIS, strokeWeight=1,
                 layout="horizontal", mainAlign="center", crossAlign="center",
                 sizingH="fixed", sizingV="fixed")
    text(tab1, 0, 0, "Laporan", size=14, weight="Semi Bold", color=DI_PERMUKAAN)
    tab2 = frame(seg_l, 0, 0, 169, 36, "Tab Aspirasi", fill="transparent",
                 cornerRadius=18, layout="horizontal", mainAlign="center",
                 crossAlign="center", sizingH="fixed", sizingV="fixed")
    text(tab2, 0, 0, "Aspirasi", size=14, color=LEMAH)

    chip_cl = frame(kompak_l, 0, 0, 350, 40, "Chip status compact",
                    fill="transparent", layout="horizontal", gap=8,
                    sizingH="fixed", sizingV="fixed")
    for s in ("Semua", "Menunggu", "Diproses"):
        chip(chip_cl, 0, 0, s, aktif=(s == filter_st), h=40, size=14)

    rows = BARIS_MENUNGGU if filter_st == "Menunggu" else (
        [b for b in BARIS_LENGKAP if b[3] == "Diproses"] if filter_st == "Diproses" else BARIS[:3]
    )
    for idx_r, (pelapor, kategori, lokasi, status, waktu) in enumerate(rows[:3]):
        fg, bg = ST[status]
        k = kartu_kaca(kompak_l, 0, 0, 350, None, "Kartu — " + pelapor,
                       isi=KACA_MAWAR if idx_r == 0 else KACA, radius=24,
                       blur=18 if idx_r == 0 else 0, bayang=(idx_r == 0),
                       layout="vertical", gap=12, padding=20)
        atas = frame(k, 0, 0, 310, 28, "Baris atas", fill="transparent",
                     layout="horizontal", sizingH="fixed", sizingV="fixed",
                     mainAlign="spaceBetween", crossAlign="center")
        text(atas, 0, 0, kategori, size=16, weight="Semi Bold", color=DI_PERMUKAAN,
             sizingH="hug")
        lencana(atas, status, fg, bg, h=26, size=12)
        b2 = frame(k, 0, 0, 310, 20, "Baris lokasi", fill="transparent",
                   layout="horizontal", gap=8, sizingH="fixed", sizingV="fixed",
                   crossAlign="center")
        ikon(b2, 0, 0, 14, "lokasi", LEMAH)
        text(b2, 0, 0, lokasi + " · " + waktu + " lalu", size=12, color=LEMAH, sizingH="hug")
        kaki_c = frame(k, 0, 0, 310, 44, "Baris aksi", fill="transparent",
                       layout="horizontal", sizingH="fixed", sizingV="fixed",
                       mainAlign="spaceBetween", crossAlign="center")
        text(kaki_c, 0, 0, "Pelapor: " + pelapor, size=12, color=LEMAH, sizingH="hug")
        tombol(kaki_c, 0, 0, 124, 40, "Ubah status", gaya="kaca", size=12)
    return scr


# ═══════════════════════════════════════════════════════════════════════════════
# BARIS 1 · 4 LAYAR DESKTOP UTAMA (1200 × 824)
# ═══════════════════════════════════════════════════════════════════════════════

caption(0, Y1 - 28, "1 · Dasbor — kaca buram, KPI sorotan mawar & grafik")
dash = layar_admin(0, Y1, "Dasbor admin")
sidebar(dash, W_SIDE, DH, "Dasbor")

kerja = frame(dash, W_SIDE, 0, W_KERJA, DH, "Area kerja", fill="transparent",
              layout="vertical", gap=24, padding=[24, 32, 24, 32],
              sizingH="fixed", sizingV="fixed")
kepala_kerja(kerja, W_ISI, "Dasbor", "Ringkasan laporan warga · 7 hari terakhir")

kpi = frame(kerja, 0, 0, W_ISI, 124, "Kartu angka", fill="transparent",
            layout="horizontal", gap=16, sizingH="fixed", sizingV="fixed")
KPI_ITEMS = (
    ("Laporan baru", "18", "+4 dari kemarin", True, None, None),
    ("Menunggu", "7", "perlu verifikasi", False, "jam", "Menunggu"),
    ("Diproses", "6", "sedang dikerjakan", False, "lokasi", "Diproses"),
    ("Selesai", "5", "minggu ini", False, "centang", "Selesai"),
)
for label, angka, ket, aksen, ik_k, st_k in KPI_ITEMS:
    kw = (W_ISI - 48) / 4
    k = kartu_kaca(kpi, 0, 0, kw, 124, "Angka — " + label,
                   isi=KACA_MAWAR if aksen else KACA, radius=24, blur=18,
                   layout="vertical", gap=4, padding=20)
    top_k = frame(k, 0, 0, kw - 40, 28, "Atas " + label,
                  fill="transparent", layout="horizontal", sizingH="fixed",
                  sizingV="fixed", mainAlign="spaceBetween", crossAlign="center")
    text(top_k, 0, 0, label, size=12, weight="Semi Bold",
         color=DI_PERMUKAAN if aksen else LEMAH, sizingH="hug")
    if aksen:
        panah_bulat(top_k, 0, 0, d=28, nama="Tombol panah hero",
                    isi=DI_FOTO, warna=DI_FOTO_TERANG)
    elif ik_k and st_k:
        fg_k, bg_k = ST[st_k]
        ic_b = frame(top_k, 0, 0, 24, 24, "Ikon KPI " + label, fill=bg_k,
                     cornerRadius=12, layout="horizontal", mainAlign="center",
                     crossAlign="center", sizingH="fixed", sizingV="fixed")
        ikon(ic_b, 0, 0, 12, ik_k, fg_k, tebal=1.9)
    text(k, 0, 0, angka, size=32, weight="Semi Bold",
         color=DI_PERMUKAAN, sizingH="fill",
         letterSpacing=-0.8, features={"tnum": True})
    text(k, 0, 0, ket, size=12, color=LEMAH, sizingH="fill")

analitik = frame(kerja, 0, 0, W_ISI, 248, "Baris analitik", fill="transparent",
                 layout="horizontal", gap=20, sizingH="fixed", sizingV="fixed")

grafik = kartu_kaca(analitik, 0, 0, 536, 248, "Grafik per kategori", isi=KACA,
                    radius=28, blur=18, layout="vertical", gap=16, padding=20)
kepala_g = frame(grafik, 0, 0, 496, 24, "Kepala grafik", fill="transparent",
                 layout="horizontal", sizingH="fixed", sizingV="fixed",
                 mainAlign="spaceBetween", crossAlign="center")
text(kepala_g, 0, 0, "Laporan per kategori", size=16, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="hug")
text(kepala_g, 0, 0, "Total 18 laporan", size=12, weight="Semi Bold",
     color=PRIMER, sizingH="hug")
batang = frame(grafik, 0, 0, 496, 168, "Batang", fill="transparent",
               layout="horizontal", gap=0, padding=[0, 16, 0, 16],
               sizingH="fixed", sizingV="fixed", mainAlign="spaceBetween",
               crossAlign="max")
for nama, nilai, tinggi in (("Jalan rusak", "8", 112), ("Lampu mati", "5", 72),
                            ("Sampah", "3", 48), ("Drainase", "2", 32)):
    kol = frame(batang, 0, 0, 88, 164, "Kolom " + nama, fill="transparent",
                layout="vertical", gap=8, sizingH="fixed", sizingV="fixed",
                mainAlign="max", crossAlign="center")
    text(kol, 0, 0, nilai, size=14, weight="Semi Bold", color=DI_PERMUKAAN,
         align="center", w=88, features={"tnum": True})
    rel_b = frame(kol, 0, 0, 40, 112, "Track " + nama, fill=KACA_TEBAL,
                  cornerRadius=20, layout="vertical", sizingH="fixed",
                  sizingV="fixed", mainAlign="max", crossAlign="center",
                  clip=True)
    rect(rel_b, 0, 0, 40, tinggi, "Batang " + nama, fill=PRIMER, cornerRadius=20)
    text(kol, 0, 0, nama, size=12, color=LEMAH, align="center", w=88, lh=16)

dist = kartu_kaca(analitik, 0, 0, W_ISI - 556, 248, "Distribusi status", isi=KACA,
                  radius=28, blur=18, layout="vertical", gap=16, padding=20)
text(dist, 0, 0, "Distribusi status", size=16, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill")
for st, persen, lebar_bar in (("Menunggu", "39% · 7", 118),
                              ("Diproses", "33% · 6", 100),
                              ("Selesai", "28% · 5", 84)):
    fg, bg = ST[st]
    item_d = frame(dist, 0, 0, W_ISI - 596, 44, "Baris " + st,
                   fill="transparent", layout="vertical", gap=8,
                   sizingH="fixed", sizingV="fixed")
    top_d = frame(item_d, 0, 0, W_ISI - 596, 24, "Info " + st,
                  fill="transparent", layout="horizontal", sizingH="fixed",
                  sizingV="fixed", mainAlign="spaceBetween", crossAlign="center")
    lencana(top_d, st, fg, bg, h=24, size=12)
    text(top_d, 0, 0, persen, size=12, weight="Semi Bold", color=LEMAH,
         sizingH="hug", features={"tnum": True})
    rel = frame(item_d, 0, 0, W_ISI - 596, 8, "Rel " + st, fill=KACA_TEBAL,
                cornerRadius=4, sizingH="fixed", sizingV="fixed", clip=True)
    rect(rel, 0, 0, lebar_bar, 8, "Isi " + st, fill=fg, cornerRadius=4)

buat_tabel(kerja, W_ISI, BARIS, tinggi=264)

X2 = DW + GAP
caption(X2, Y1 - 28, "2 · Kelola laporan — desktop lengkap")
bangun_kelola_laporan(X2, Y1, "Kelola laporan / expanded", filter_st="Semua")

X3 = X2 + DW + GAP
caption(X3, Y1 - 28, "3 · Kelola aspirasi — daftar & tanggapan resmi")
bangun_kelola_aspirasi(X3, Y1, "Kelola aspirasi / expanded", dipilih_idx=0)

X4 = X3 + DW + GAP
caption(X4, Y1 - 28, "4 · Pengaturan — desa, SLA & tim petugas")
set_exp = layar_admin(X4, Y1, "Pengaturan admin / expanded")
sidebar(set_exp, W_SIDE, DH, "Pengaturan")

k_set = frame(set_exp, W_SIDE, 0, W_KERJA, DH, "Area kerja pengaturan",
              fill="transparent", layout="vertical", gap=20,
              padding=[24, 32, 24, 32], sizingH="fixed", sizingV="fixed")
kepala_kerja(k_set, W_ISI, "Pengaturan panel",
             "Profil wilayah, kebijakan tanggapan, dan tim petugas")

grid_set = frame(k_set, 0, 0, W_ISI, 620, "Dua kolom pengaturan",
                 fill="transparent", layout="horizontal", gap=20,
                 sizingH="fixed", sizingV="fixed", crossAlign="min")
col_s1 = frame(grid_set, 0, 0, 440, None, "Kolom kiri pengaturan",
               fill="transparent", layout="vertical", gap=16,
               sizingH="fixed", sizingV="hug")
kartu_desa = kartu_kaca(col_s1, 0, 0, 440, None, "Kartu profil desa", isi=KACA,
                        radius=28, blur=18, layout="vertical", gap=12, padding=24)
label_kapital(kartu_desa, 0, 0, "Wilayah aktif", warna=PRIMER, size=12)
text(kartu_desa, 0, 0, "Desa Cantilan", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="fill", letterSpacing=-0.4)
text(kartu_desa, 0, 0, "Kec. Japara · Kab. Kuningan · 6 RW terdaftar", size=14,
     color=LEMAH, sizingH="fill")
rect(kartu_desa, 0, 0, 392, 1, "Garis desa", fill=GARIS)
bar_sla = frame(kartu_desa, 0, 0, 392, 44, "Baris SLA", fill="transparent",
                layout="horizontal", sizingH="fixed", sizingV="fixed",
                mainAlign="spaceBetween", crossAlign="center")
text(bar_sla, 0, 0, "Batas waktu tanggapan usulan", size=14, weight="Semi Bold",
     color=DI_PERMUKAAN, sizingH="hug")
lencana(bar_sla, "7 hari kerja", *ST["Selesai"], h=26, size=12)

kartu_tema = kartu_kaca(col_s1, 0, 0, 440, None, "Kartu tampilan admin",
                        isi=KACA_MAWAR, radius=28, blur=18, layout="vertical",
                        gap=12, padding=24)
label_kapital(kartu_tema, 0, 0, "Tampilan panel", warna=PRIMER, size=12)
text(kartu_tema, 0, 0, "Ganti mode Gelap / Cerah langsung untuk semua layar.",
     size=14, color=LEMAH, w=392, lh=20)
tombol(kartu_tema, 0, 0, 392, 48, "Ganti mode tampilan", gaya="tinta",
       ikon_kanan="bulan", size=14)

col_s2 = kartu_kaca(grid_set, 0, 0, W_ISI - 460, None, "Kartu tim petugas",
                    isi=KACA, radius=28, blur=18, layout="vertical",
                    gap=0, padding=24)
label_kapital(col_s2, 0, 0, "Tim petugas verifikator (3)", warna=PRIMER, size=12)
rect(col_s2, 0, 0, W_ISI - 508, 12, "Spasi petugas", fill="transparent")
for idx_pt, (nama, peran, inis) in enumerate((
        ("Agus Pratama", "Verifikator utama · Semua RW", "AP"),
        ("Nadia Kusuma", "Koordinator fasilitas jalan", "NK"),
        ("Rizal Mahendra", "Admin aspirasi warga", "RM"))):
    if idx_pt > 0:
        rect(col_s2, 0, 0, W_ISI - 508, 1, "Garis petugas %d" % idx_pt, fill=GARIS)
    row_p = frame(col_s2, 0, 0, W_ISI - 508, 64, "Petugas — " + nama,
                  fill="transparent", layout="horizontal",
                  padding=[0, 4, 0, 4], sizingH="fixed", sizingV="fixed",
                  mainAlign="spaceBetween", crossAlign="center")
    k_p = frame(row_p, 0, 0, 260, 40, "Info petugas", fill="transparent",
                layout="horizontal", gap=12, sizingH="hug", sizingV="fixed",
                crossAlign="center")
    avatar(k_p, 0, 0, 40, inis, isi=PRIMER_WADAH, warna=DI_PRIMER_WADAH, size=12)
    tp = frame(k_p, 0, 0, 208, 36, "Teks petugas", fill="transparent",
               layout="vertical", gap=0, sizingH="fixed", sizingV="hug")
    text(tp, 0, 0, nama, size=14, weight="Semi Bold", color=DI_PERMUKAAN, sizingH="fill")
    text(tp, 0, 0, peran, size=12, color=LEMAH, sizingH="fill")
    lencana(row_p, "Aktif", *ST["Selesai"], h=24, size=12)


# ═══════════════════════════════════════════════════════════════════════════════
# BARIS 2 · COMPACT (390 × 844) + STATE FILTER & ASPIRASI
# ═══════════════════════════════════════════════════════════════════════════════
Y2 = Y1 + DH + 120

caption(0, Y2 - 28, "5 · Kelola laporan — compact")
bangun_laporan_compact(0, Y2, "Kelola laporan / compact", filter_st="Semua")

XC_M = 390 + GAP
caption(XC_M, Y2 - 28, "State · Laporan compact Menunggu")
bangun_laporan_compact(XC_M, Y2, "Kelola laporan — Menunggu / compact", filter_st="Menunggu")

XC2 = XC_M + 390 + GAP
caption(XC2, Y2 - 28, "6 · Kelola aspirasi — compact")
scr_ka = layar_admin(XC2, Y2, "Kelola aspirasi / compact", w=390, h=CH, pola="kanan")
kompak_a = area_gulir_admin(scr_ka, w=390, h=CH, pad_b=24, gap=16)
kepala_kerja(kompak_a, 350, "Kelola aspirasi", "8 usulan · 3 belum ditanggapi",
             aksi=("bulan", "saring"))

seg_a = kartu_kaca(kompak_a, 0, 0, 350, 44, "Tab admin", isi=KACA,
                   radius=22, blur=16, bayang=False, layout="horizontal",
                   gap=4, padding=4, crossAlign="center")
ta1 = frame(seg_a, 0, 0, 169, 36, "Tab Laporan", fill="transparent",
            cornerRadius=18, layout="horizontal", mainAlign="center",
            crossAlign="center", sizingH="fixed", sizingV="fixed")
text(ta1, 0, 0, "Laporan", size=14, color=LEMAH)
ta2 = frame(seg_a, 0, 0, 169, 36, "Tab Aspirasi aktif", fill=KACA_TEBAL,
            cornerRadius=18, stroke=KACA_GARIS, strokeWeight=1,
            layout="horizontal", mainAlign="center", crossAlign="center",
            sizingH="fixed", sizingV="fixed")
text(ta2, 0, 0, "Aspirasi", size=14, weight="Semi Bold", color=DI_PERMUKAAN)

for idx_a, (judul, nama, dkg, st, _draft) in enumerate(ADMIN_USULAN):
    fg, bg = ST[st]
    ka = kartu_kaca(kompak_a, 0, 0, 350, None, "Usulan compact — " + judul,
                    isi=KACA_MAWAR if idx_a == 0 else KACA, radius=24,
                    blur=18 if idx_a == 0 else 0, bayang=(idx_a == 0),
                    layout="vertical", gap=12, padding=20)
    top_a = frame(ka, 0, 0, 310, 26, "Baris atas", fill="transparent",
                  layout="horizontal", sizingH="fixed", sizingV="fixed",
                  mainAlign="spaceBetween", crossAlign="center")
    lencana(top_a, st, fg, bg, h=24, size=12)
    text(top_a, 0, 0, dkg + " dukungan", size=12, weight="Semi Bold",
         color=LEMAH, sizingH="hug", features={"tnum": True})
    text(ka, 0, 0, judul, size=16, weight="Semi Bold", color=DI_PERMUKAAN,
         sizingH="fill")
    text(ka, 0, 0, "Oleh " + nama, size=12, color=LEMAH, sizingH="fill")
    tombol(ka, 0, 0, 310, 44, "Tulis tanggapan", gaya="kaca", size=14)

XF = XC2 + 390 + GAP
caption(XF, Y2 - 28, "State · Filter Menunggu")
bangun_kelola_laporan(XF, Y2, "Kelola laporan — Menunggu / expanded", filter_st="Menunggu")

XF2 = XF + DW + GAP
caption(XF2, Y2 - 28, "State · Filter Diproses")
bangun_kelola_laporan(XF2, Y2, "Kelola laporan — Diproses / expanded", filter_st="Diproses")

XF3 = XF2 + DW + GAP
caption(XF3, Y2 - 28, "State · Filter Selesai")
bangun_kelola_laporan(XF3, Y2, "Kelola laporan — Selesai / expanded", filter_st="Selesai")

XF4 = XF3 + DW + GAP
caption(XF4, Y2 - 28, "State · Aspirasi Taman baca")
bangun_kelola_aspirasi(XF4, Y2, "Kelola aspirasi — Taman baca / expanded", dipilih_idx=1)


# ═══════════════════════════════════════════════════════════════════════════════
# BARIS 3 · 5 MODAL OVERLAY KACA ADMIN
# ═══════════════════════════════════════════════════════════════════════════════
Y3 = Y2 + CH + 120
XO = 0
caption(XO, Y3 - 28, "Overlay · Ubah status (Diproses)")
bangun_modal_status(XO, Y3, "Overlay — Ubah status", status_aktif="Diproses")

XO_S = XO + 420 + GAP
caption(XO_S, Y3 - 28, "Overlay · Ubah status (Selesai)")
bangun_modal_status(XO_S, Y3, "Overlay — Ubah status Selesai", status_aktif="Selesai")

XO2 = XO_S + 420 + GAP
caption(XO2, Y3 - 28, "Overlay · Status diperbarui")
ov_sok = kartu_kaca(PAGE, XO2, Y3, 360, 272, "Overlay — Status diperbarui",
                    isi=KARTU, radius=32, blur=20, layout="vertical",
                    gap=12, padding=24, mainAlign="center", crossAlign="center")
ck_s = frame(ov_sok, 0, 0, 56, 56, "Lingkaran sukses status", fill=ST["Selesai"][1],
             cornerRadius=28, layout="horizontal", mainAlign="center",
             crossAlign="center", sizingH="fixed", sizingV="fixed")
ikon(ck_s, 0, 0, 24, "centang", ST["Selesai"][0], tebal=2.2)
text(ov_sok, 0, 0, "Status diperbarui", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, align="center", w=312)
text(ov_sok, 0, 0, "Laporan #A-0142 kini berstatus Diproses. Warga pelapor telah diberitahu.",
     size=14, color=LEMAH, align="center", w=312, lh=20)
tombol(ov_sok, 0, 0, 312, 48, "Selesai", gaya="tinta", size=14)

XO3 = XO2 + 360 + GAP
caption(XO3, Y3 - 28, "Overlay · Tanggapan terkirim")
ov_tk = kartu_kaca(PAGE, XO3, Y3, 360, 272, "Overlay — Tanggapan terkirim",
                   isi=KARTU, radius=32, blur=20, layout="vertical",
                   gap=12, padding=24, mainAlign="center", crossAlign="center")
cek_t = frame(ov_tk, 0, 0, 56, 56, "Lingkaran sukses admin", fill=ST["Selesai"][1],
              cornerRadius=28, layout="horizontal", mainAlign="center",
              crossAlign="center", sizingH="fixed", sizingV="fixed")
ikon(cek_t, 0, 0, 24, "centang", ST["Selesai"][0], tebal=2.2)
text(ov_tk, 0, 0, "Tanggapan terkirim", size=20, weight="Semi Bold",
     color=DI_PERMUKAAN, align="center", w=312, letterSpacing=-0.4)
text(ov_tk, 0, 0, "Status usulan diperbarui menjadi Diproses dan warga menerima notifikasi.",
     size=14, color=LEMAH, align="center", w=312, lh=20)
tombol(ov_tk, 0, 0, 312, 48, "Selesai", gaya="tinta", size=14)

XO4 = XO3 + 360 + GAP
caption(XO4, Y3 - 28, "Overlay · Pencarian cepat admin")
ov_sr = kartu_kaca(PAGE, XO4, Y3, 440, 344, "Overlay — Pencarian admin",
                   isi=KARTU, radius=32, blur=20, layout="vertical",
                   gap=12, padding=20)
kep_sr = kartu_kaca(ov_sr, 0, 0, 400, 44, "Kotak cari admin", isi=KACA,
                    radius=16, blur=0, bayang=False, layout="horizontal",
                    padding=[0, 8, 0, 14], mainAlign="spaceBetween",
                    crossAlign="center")
ks_l = frame(kep_sr, 0, 0, 280, 32, "Kiri cari admin", fill="transparent",
             layout="horizontal", gap=8, sizingH="hug", sizingV="fixed",
             crossAlign="center")
ikon(ks_l, 0, 0, 18, "cari", PRIMER)
text(ks_l, 0, 0, "Cari nomor laporan, lokasi, atau usulan...", size=14, color=LEMAH, sizingH="hug")
tombol_ikon_kaca(kep_sr, 0, 0, 32, "tutup", isi=KACA_TEBAL, warna=DI_PERMUKAAN)
label_kapital(ov_sr, 0, 0, "Hasil cepat", size=12)
for nm_h, sub_h, ik_h in (
        ("Laporan #A-0142 · Lampu mati", "Jl. Merdeka 12 · Diproses", "dokumen"),
        ("Antrean menunggu verifikasi (7)", "Buka daftar laporan menunggu", "jam"),
        ("Usulan · Perbaikan trotoar Dago", "184 dukungan · Kelola aspirasi", "hati")):
    rh = kartu_kaca(ov_sr, 0, 0, 400, 56, "Hasil — " + nm_h, isi=KACA,
                    radius=18, blur=0, bayang=False, layout="horizontal",
                    padding=[0, 14, 0, 14], mainAlign="spaceBetween",
                    crossAlign="center")
    k_h = frame(rh, 0, 0, 330, 40, "Teks hasil", fill="transparent",
                layout="horizontal", gap=12, sizingH="hug", sizingV="fixed",
                crossAlign="center")
    ikon(k_h, 0, 0, 18, ik_h, PRIMER)
    th = frame(k_h, 0, 0, 290, 36, "Label hasil", fill="transparent",
               layout="vertical", gap=0, sizingH="fixed", sizingV="hug")
    text(th, 0, 0, nm_h, size=14, weight="Semi Bold", color=DI_PERMUKAAN, sizingH="fill")
    text(th, 0, 0, sub_h, size=12, color=LEMAH, sizingH="fill")
    ikon(rh, 0, 0, 14, "kanan", LEMAH, tebal=1.7)

tool("save_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})
print("halaman 04 selesai: Poppins + ikon modern + compact 390x844")
