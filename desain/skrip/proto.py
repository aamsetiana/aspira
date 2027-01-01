#!/usr/bin/env python3
"""Pasang seluruh alur prototipe, animasi teredam kritis, overlay, ganti mode,
dan motion clip tenang di `desain/aspira-ui.figcraft`.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib.py")).read())

start()
tool("open_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})

COL_ID = None
for col in run("variable.list").get("collections", []):
    if col.get("name") == "M3 · ASPIRA":
        COL_ID = col["id"]
        break


def index_children(node_tree):
    peta = {}
    def walk(n):
        nm = n.get("name") or ""
        peta.setdefault(nm, []).append(n["id"])
        for c in n.get("children") or []:
            walk(c)
    walk(node_tree)
    return peta


def first(idx, name):
    ids = idx.get(name) or []
    return ids[0] if ids else None


def all_ids(idx, name):
    return idx.get(name) or []


pages = {p["name"]: p["id"] for p in run("page.list")}
P03 = [v for k, v in pages.items() if k.startswith("03")][0]
P04 = [v for k, v in pages.items() if k.startswith("04")][0]

total_interaksi = 0
terlewat = []


def wire(fn, label_ctx, *args, **kwargs):
    global total_interaksi
    if not args or args[0] is None:
        terlewat.append(label_ctx)
        return
    fn(*args, **kwargs)
    total_interaksi += 1


# ═══════════════════════════════════════════════════════════════════════════════
# HALAMAN 03 · PROTOTIPE WARGA (iPhone 14 · 390×844 + Expanded)
# ═══════════════════════════════════════════════════════════════════════════════
run("page.select", {"id": P03})
run("proto.settings", {
    "device": "iPhone 14",
    "background": "#08070B",
    "rotation": "portrait",
})
run("motion.timeline", {"page": P03, "fps": 60, "loop": False})

tree03 = tool("get_node", {"id": P03, "depth": 14})
top03 = {c["name"]: c for c in (tree03.get("children") or []) if c.get("type") == "FRAME"}
idx03 = {name: index_children(node) for name, node in top03.items()}


def id03(name):
    return top03[name]["id"]


run("proto.flow.add", {"start": id03("Pembuka / compact"), "name": "Alur Warga · Mobile"})
run("proto.flow.rename", {
    "start": id03("Pembuka / compact"),
    "name": "Alur Warga · Mobile",
    "description": "Alur lengkap warga (Obsidian Plum Glass · Poppins · bebas lag): "
                   "pembuka logo otomatis 3 tahap (benih → lahir → mengendap) yang "
                   "langsung masuk ke layar Masuk tanpa klik, "
                   "semua layar mobile 390×844 scrollable dengan dock kaca terpadu (+ di tengah) terkunci di bawah, "
                   "masuk/daftar/reset, beranda + kartu sorotan + 4 tab kategori, "
                   "lapor 5 langkah + deteksi 50 m, peta + 3 penanda, detail bilah kaca foto + progres, "
                   "aspirasi cincin emas + 3 tab + usulan, profil + ganti tema Gelap/Cerah.",
})
run("proto.flow.add", {"start": id03("Beranda / expanded"), "name": "Warga · Layar Lebar"})
run("proto.flow.rename", {
    "start": id03("Beranda / expanded"),
    "name": "Warga · Layar Lebar",
    "description": "Tata letak adaptif ≥ 840 px: Beranda dua kolom ⇄ Detail laporan (+ dukung & ganti tema).",
})

run("responsive.set", {"ids": [id03("Beranda / compact")], "viewport": "mobile", "group": "Beranda"})
run("responsive.set", {"ids": [id03("Beranda / expanded")], "viewport": "desktop", "group": "Beranda"})
run("responsive.set", {"ids": [id03("Detail laporan / compact")], "viewport": "mobile", "group": "Detail laporan"})
run("responsive.set", {"ids": [id03("Detail laporan / expanded")], "viewport": "desktop", "group": "Detail laporan"})

# 1. Pembuka logo otomatis (benih → lahir → mengendap) → Masuk
#    Otomatis lewat `afterDelay` + `smartAnimate`; mengetuk layar mempercepat
#    ke tahap berikutnya. Tanpa jalan pintas ke Beranda — hanya tombol `Masuk`.
for src_nm, dst_nm, jeda, durasi in (
    ("Pembuka / compact", "Pembuka 2 / compact", 460, 520),
    ("Pembuka 2 / compact", "Pembuka 3 / compact", 520, 520),
    ("Pembuka 3 / compact", "Masuk / compact", 620, 560),
):
    wire(proto_nav, "splash.%s→%s" % (src_nm, dst_nm),
         id03(src_nm), id03(dst_nm), trans="smartAnimate", ms=durasi,
         easing=EASE_SILK, trigger={"type": "afterDelay", "ms": jeda})

# Ketuk di mana saja pada pembuka untuk mempercepat ke tahap berikutnya.
for src_nm, dst_nm in (("Pembuka / compact", "Pembuka 2 / compact"),
                       ("Pembuka 2 / compact", "Pembuka 3 / compact"),
                       ("Pembuka 3 / compact", "Masuk / compact")):
    wire(proto_nav, "splash.tap.%s" % src_nm, id03(src_nm), id03(dst_nm),
         trans="smartAnimate", ms=280, easing=EASE_TAB)

# 2. Masuk ⇄ Daftar + Lupa kata sandi (email)
ix_m = idx03["Masuk / compact"]
wire(proto_nav, "masuk.submit", first(ix_m, "Tombol — Masuk"), id03("Beranda / compact"),
     trans="smartAnimate", ms=280, easing=EASE_SILK)
wire(proto_nav, "masuk.daftar", first(ix_m, "Tombol — Belum punya akun? Daftar"), id03("Daftar / compact"),
     trans="push", direction="left", ms=280, easing=EASE_SILK)
wire(proto_overlay, "masuk.lupa", first(ix_m, "Tautan lupa sandi"), id03("Overlay — Atur ulang sandi"),
     position="bottomCenter", direction="bottom", ms=280, easing=EASE_SHEET)
wire(proto_close_overlay, "reset.kirim", first(idx03["Overlay — Atur ulang sandi"], "Tombol — Kirim tautan reset"),
     direction="bottom", ms=180)

ix_df = idx03["Daftar / compact"]
wire(proto_back, "daftar.back", first(ix_df, "Tombol ikon — kembali"), trans="push", direction="right", ms=180)
wire(proto_nav, "daftar.masuk", first(ix_df, "Tombol — Sudah punya akun? Masuk"), id03("Masuk / compact"),
     trans="push", direction="right", ms=180, easing=EASE_EXIT)
wire(proto_nav, "daftar.submit", first(ix_df, "Tombol — Buat akun & masuk"), id03("Beranda / compact"),
     trans="smartAnimate", ms=280, easing=EASE_SILK)

# 3. Navigasi dock terpadu (+ di tengah) — transisi cepat & bebas lag di semua 12 layar tab
TAB_SCREENS = (
    "Beranda / compact",
    "Beranda — Jalan / compact",
    "Beranda — Lampu / compact",
    "Beranda — Sampah / compact",
    "Laporan saya / compact",
    "Peta / compact",
    "Peta — Lampu / compact",
    "Peta — Sampah / compact",
    "Aspirasi / compact",
    "Aspirasi — Terpopuler / compact",
    "Aspirasi — Selesai / compact",
    "Profil / compact",
)
NAV_TARGETS = (
    ("Tab beranda", "Beranda / compact", "smartAnimate", None, 220, EASE_TAB),
    ("Tab peta", "Peta / compact", "smartAnimate", None, 220, EASE_TAB),
    ("Lapor tengah", "Lapor langkah 1 / compact", "moveIn", "bottom", 280, EASE_SHEET),
    ("Tab hati", "Aspirasi / compact", "smartAnimate", None, 220, EASE_TAB),
    ("Tab profil", "Profil / compact", "smartAnimate", None, 220, EASE_TAB),
)
for scr_name in TAB_SCREENS:
    ix = idx03[scr_name]
    for tab_layer, target_scr, trans, direc, ms, ease in NAV_TARGETS:
        if target_scr != scr_name:
            wire(proto_nav, "%s.%s" % (scr_name, tab_layer), first(ix, tab_layer),
                 id03(target_scr), trans=trans, direction=direc, ms=ms, easing=ease)

# 4. Beranda — hero sorotan, ringkasan, 4 akses cepat, 4 filter, kartu foto
BERANDA_MAP = {
    "Semua": "Beranda / compact",
    "Jalan": "Beranda — Jalan / compact",
    "Lampu": "Beranda — Lampu / compact",
    "Sampah": "Beranda — Sampah / compact",
}
for aktif_k, scr_name in BERANDA_MAP.items():
    ix = idx03[scr_name]
    if COL_ID:
        wire(proto_toggle_mode, "%s.tema" % scr_name, first(ix, "Tombol ikon — bulan"), COL_ID)
    wire(proto_nav, "%s.notif" % scr_name, first(ix, "Tombol ikon — lonceng"),
         id03("Notifikasi / compact"), trans="push", direction="left", ms=280, easing=EASE_SILK)
    wire(proto_nav, "%s.avatar" % scr_name, first(ix, "Avatar"),
         id03("Profil / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)
    wire(proto_nav, "%s.tab_progres" % scr_name, first(ix, "Tab Progres"),
         id03("Laporan saya / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)
    wire(proto_nav, "%s.sorotan" % scr_name, first(ix, "Kartu sorotan"),
         id03("Detail laporan / compact"), trans="smartAnimate", ms=280, easing=EASE_SILK)
    wire(proto_nav, "%s.lihat_sorotan" % scr_name, first(ix, "Lihat sorotan"),
         id03("Detail laporan / compact"), trans="smartAnimate", ms=280, easing=EASE_SILK)
    wire(proto_overlay, "%s.darurat" % scr_name, first(ix, "Peringatan bukan darurat"),
         id03("Overlay — Bantuan"), position="bottomCenter", direction="bottom", ms=280, easing=EASE_SHEET)
    for ring_nm in ("Kartu ringkasan", "Tautan Lihat semua",
                    "Ringkas Menunggu", "Ringkas Diproses", "Ringkas Selesai"):
        wire(proto_nav, "%s.%s" % (scr_name, ring_nm), first(ix, ring_nm),
             id03("Laporan saya / compact"), trans="push", direction="left", ms=280, easing=EASE_SILK)
    wire(proto_nav, "%s.lihat_peta" % scr_name, first(ix, "Tautan lihat peta"),
         id03("Peta / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)
    wire(proto_nav, "%s.kartu_utama" % scr_name, first(ix, "Kartu laporan utama"),
         id03("Detail laporan / compact"), trans="smartAnimate", ms=280, easing=EASE_SILK)
    wire(proto_nav, "%s.kartu_sekitar" % scr_name, first(ix, "Kartu laporan sekitar"),
         id03("Detail laporan / compact"), trans="smartAnimate", ms=280, easing=EASE_SILK)
    for chip_lbl, dest_scr in BERANDA_MAP.items():
        if chip_lbl != aktif_k:
            wire(proto_nav, "%s.chip.%s" % (scr_name, chip_lbl),
                 first(ix, "Chip " + chip_lbl), id03(dest_scr),
                 trans="smartAnimate", ms=220, easing=EASE_TAB)

# Motion clip tenang hanya pada 1 kartu fokus Beranda
nid_sorot = first(idx03["Beranda / compact"], "Kartu sorotan")
if nid_sorot:
    run("motion.clip", {"ids": [nid_sorot], "kind": "Opacity", "time": 0})

# 5. Alur Buat Laporan 5 langkah + deteksi laporan serupa 50 m
LAPOR_STEPS = [
    ("Lapor langkah 1 / compact", "Tombol — Lanjut ke foto", "Beranda / compact", "Lapor langkah 2 / compact"),
    ("Lapor langkah 2 / compact", "Tombol — Lanjut ke lokasi", "Lapor langkah 1 / compact", "Lapor langkah 3 / compact"),
    ("Lapor langkah 3 / compact", "Tombol — Lanjut ke deskripsi", "Lapor langkah 2 / compact", "Lapor langkah 4 / compact"),
    ("Lapor langkah 4 / compact", "Tombol — Tinjau laporan", "Lapor langkah 3 / compact", "Lapor langkah 5 / compact"),
]
for idx_s, (scr_name, btn_next, back_scr, next_scr) in enumerate(LAPOR_STEPS):
    ix = idx03[scr_name]
    back_trans, back_dir = ("moveOut", "bottom") if idx_s == 0 else ("smartAnimate", None)
    wire(proto_nav, "%s.back" % scr_name, first(ix, "Tombol ikon — kembali"),
         id03(back_scr), trans=back_trans, direction=back_dir, ms=180, easing=EASE_EXIT)
    wire(proto_nav, "%s.next" % scr_name, first(ix, btn_next),
         id03(next_scr), trans="smartAnimate", ms=280, easing=EASE_SILK)
for kat_nm in ("Pilihan Jalan rusak", "Pilihan Lampu jalan mati",
               "Pilihan Tumpukan sampah", "Pilihan Saluran & drainase",
               "Pilihan Fasilitas umum", "Pilihan Lainnya"):
    wire(proto_nav, "lapor1.%s" % kat_nm, first(idx03["Lapor langkah 1 / compact"], kat_nm),
         id03("Lapor langkah 2 / compact"), trans="smartAnimate", ms=280, easing=EASE_SILK)
wire(proto_nav, "lapor2.unggah", first(idx03["Lapor langkah 2 / compact"], "Unggah foto"),
     id03("Lapor langkah 3 / compact"), trans="smartAnimate", ms=280, easing=EASE_SILK)
wire(proto_nav, "lapor3.gps", first(idx03["Lapor langkah 3 / compact"], "Kartu alamat GPS"),
     id03("Lapor langkah 4 / compact"), trans="smartAnimate", ms=280, easing=EASE_SILK)
wire(proto_nav, "lapor3.pin", first(idx03["Lapor langkah 3 / compact"], "Penanda titik GPS"),
     id03("Peta / compact"), trans="smartAnimate", ms=280, easing=EASE_SILK)
wire(proto_nav, "lapor3.fokus", first(idx03["Lapor langkah 3 / compact"], "Tombol fokus GPS"),
     id03("Peta — Lampu / compact"), trans="smartAnimate", ms=260, easing=EASE_SILK)
wire(proto_nav, "lapor3.serupa", first(idx03["Lapor langkah 3 / compact"], "Laporan serupa 50 m"),
     id03("Detail laporan / compact"), trans="smartAnimate", ms=280, easing=EASE_SILK)
wire(proto_nav, "lapor5.edit", first(idx03["Lapor langkah 5 / compact"], "Ringkasan laporan"),
     id03("Lapor langkah 1 / compact"), trans="smartAnimate", ms=180, easing=EASE_EXIT)

ix_l5 = idx03["Lapor langkah 5 / compact"]
wire(proto_nav, "lapor5.back", first(ix_l5, "Tombol ikon — kembali"),
     id03("Lapor langkah 4 / compact"), trans="smartAnimate", ms=180, easing=EASE_EXIT)
wire(proto_overlay, "lapor5.kirim", first(ix_l5, "Tombol — Kirim laporan sekarang"),
     id03("Overlay — Laporan terkirim"), position="center", direction=None,
     ms=280, bg="#06040A88", close_outside=False, easing=EASE_SHEET)

ix_ok = idx03["Overlay — Laporan terkirim"]
wire(proto_nav, "ok.riwayat", first(ix_ok, "Tombol — Lihat laporan saya"),
     id03("Laporan saya / compact"), trans="smartAnimate", ms=280, easing=EASE_SILK)
wire(proto_nav, "ok.beranda", first(ix_ok, "Tombol — Kembali ke Beranda"),
     id03("Beranda / compact"), trans="smartAnimate", ms=280, easing=EASE_SILK)

# 6. Peta — 3 penanda, 4 chip filter, dan lembar cari/saring
PETA_MAP = {
    "jalan": "Peta / compact",
    "lampu": "Peta — Lampu / compact",
    "sampah": "Peta — Sampah / compact",
}
for aktif_p, scr_name in PETA_MAP.items():
    ix = idx03[scr_name]
    wire(proto_overlay, "%s.cari" % scr_name, first(ix, "Pencarian peta"),
         id03("Overlay — Filter peta"), position="bottomCenter", direction="bottom", ms=280, easing=EASE_SHEET)
    wire(proto_overlay, "%s.saring" % scr_name, first(ix, "Tombol ikon — saring"),
         id03("Overlay — Filter peta"), position="bottomCenter", direction="bottom", ms=280, easing=EASE_SHEET)
    wire(proto_nav, "%s.avatar" % scr_name, first(ix, "Avatar"),
         id03("Profil / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)
    wire(proto_overlay, "%s.lapis" % scr_name, first(ix, "Tombol ikon — lapis"),
         id03("Overlay — Filter peta"), position="bottomCenter", direction="bottom", ms=280, easing=EASE_SHEET)
    target_dest = "Peta — Lampu / compact" if aktif_p != "lampu" else "Peta / compact"
    wire(proto_nav, "%s.target" % scr_name, first(ix, "Tombol ikon — target"),
         id03(target_dest), trans="smartAnimate", ms=260, easing=EASE_SILK)
    if aktif_p != "jalan":
        wire(proto_nav, "%s.kompas" % scr_name, first(ix, "Tombol ikon — kompas"),
             id03("Peta / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)
    for pin_k, pin_layer, chip_lbl in (("jalan", "Penanda jalan", "Jalan"),
                                       ("lampu", "Penanda lampu", "Lampu"),
                                       ("sampah", "Penanda sampah", "Sampah")):
        if pin_k != aktif_p:
            wire(proto_nav, "%s.%s" % (scr_name, pin_layer), first(ix, pin_layer),
                 id03(PETA_MAP[pin_k]), trans="smartAnimate", ms=220, easing=EASE_TAB)
            wire(proto_nav, "%s.chip.%s" % (scr_name, chip_lbl), first(ix, "Chip " + chip_lbl),
                 id03(PETA_MAP[pin_k]), trans="smartAnimate", ms=220, easing=EASE_TAB)
    if aktif_p != "jalan":
        wire(proto_nav, "%s.chip.Semua" % scr_name, first(ix, "Chip Semua"),
             id03("Peta / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)
    wire(proto_nav, "%s.detail_btn" % scr_name, first(ix, "Tombol — Lihat detail"),
         id03("Detail laporan / compact"), trans="smartAnimate", ms=280, easing=EASE_SILK)
    wire(proto_nav, "%s.detail_card" % scr_name, first(ix, "Kartu ringkas penanda"),
         id03("Detail laporan / compact"), trans="smartAnimate", ms=280, easing=EASE_SILK)

ix_fp = idx03["Overlay — Filter peta"]
wire(proto_close_overlay, "fp.tutup", first(ix_fp, "Tombol ikon — tutup"), direction="bottom", ms=180)
for jp_nm in ("Chip Satelit", "Chip Hibrida", "Chip Standar"):
    wire(proto_close_overlay, "fp.%s" % jp_nm, first(ix_fp, jp_nm), direction="bottom", ms=180)
wire(proto_nav, "fp.jalan", first(ix_fp, "Filter peta — Jalan rusak"),
     id03("Peta / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)
wire(proto_nav, "fp.lampu", first(ix_fp, "Filter peta — Lampu jalan mati"),
     id03("Peta — Lampu / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)
wire(proto_nav, "fp.sampah", first(ix_fp, "Filter peta — Tumpukan sampah"),
     id03("Peta — Sampah / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)
wire(proto_nav, "fp.semua", first(ix_fp, "Tombol — Tampilkan semua"),
     id03("Peta / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)

# 7. Detail laporan ⇄ Detail didukung + ubin lokasi menuju Peta
for scr_name, alt_scr, btn_nm in (
        ("Detail laporan / compact", "Detail — didukung / compact", "Tombol — Dukung laporan ini (24)"),
        ("Detail — didukung / compact", "Detail laporan / compact", "Tombol — Didukung (25)")):
    ix = idx03[scr_name]
    wire(proto_back, "%s.back" % scr_name, first(ix, "Tombol ikon — kembali"), trans="smartAnimate", ms=180)
    wire(proto_nav, "%s.dukung_cta" % scr_name, first(ix, btn_nm), id03(alt_scr),
         trans="smartAnimate", ms=220, easing=EASE_TAB)
    wire(proto_nav, "%s.hati" % scr_name, first(ix, "Tombol ikon — hati"), id03(alt_scr),
         trans="smartAnimate", ms=220, easing=EASE_TAB)
    wire(proto_nav, "%s.lokasi" % scr_name, first(ix, "Lokasi klik peta"),
         id03("Peta — Lampu / compact"), trans="smartAnimate", ms=280, easing=EASE_SILK)

# 8. Aspirasi — cincin emas, 3 tab, ajakan usulan, detail usulan
ASP_MAP = {
    "Terbaru": "Aspirasi / compact",
    "Terpopuler": "Aspirasi — Terpopuler / compact",
    "Selesai": "Aspirasi — Selesai / compact",
}
for aktif_a, scr_name in ASP_MAP.items():
    ix = idx03[scr_name]
    if COL_ID:
        wire(proto_toggle_mode, "%s.tema" % scr_name, first(ix, "Tombol ikon — bulan"), COL_ID)
    wire(proto_overlay, "%s.usulan" % scr_name, first(ix, "Tombol — Usulan"),
         id03("Overlay — Tulis usulan"), position="bottomCenter", direction="bottom", ms=280, easing=EASE_SHEET)
    wire(proto_overlay, "%s.ajakan" % scr_name, first(ix, "Ajakan usulan"),
         id03("Overlay — Tulis usulan"), position="bottomCenter", direction="bottom", ms=280, easing=EASE_SHEET)
    ditinjau_dest = "Aspirasi / compact" if aktif_a == "Terpopuler" else "Aspirasi — Terpopuler / compact"
    wire(proto_nav, "%s.ring.ditinjau" % scr_name, first(ix, "Ring Ditinjau"),
         id03(ditinjau_dest), trans="smartAnimate", ms=220, easing=EASE_TAB)
    for tab_lbl, dest_scr in ASP_MAP.items():
        if tab_lbl != aktif_a:
            wire(proto_nav, "%s.chip.%s" % (scr_name, tab_lbl),
                 first(ix, "Chip " + tab_lbl), id03(dest_scr),
                 trans="smartAnimate", ms=220, easing=EASE_TAB)
    for k_name, ids in ix.items():
        if k_name.startswith(("Kartu aspirasi — ", "Pil dukungan")):
            for nid in ids:
                wire(proto_overlay, "%s.%s" % (scr_name, k_name), nid,
                     id03("Overlay — Detail aspirasi"), position="bottomCenter",
                     direction="bottom", ms=280, easing=EASE_SHEET)

wire(proto_close_overlay, "us.tutup", first(idx03["Overlay — Tulis usulan"], "Tombol ikon — tutup"),
     direction="bottom", ms=180)
wire(proto_swap_overlay, "us.kirim", first(idx03["Overlay — Tulis usulan"], "Tombol — Kirim usulan"),
     id03("Overlay — Usulan terkirim"), ms=200)
wire(proto_close_overlay, "uok.selesai", first(idx03["Overlay — Usulan terkirim"], "Tombol — Selesai"),
     direction=None, ms=180)
wire(proto_close_overlay, "da.tutup", first(idx03["Overlay — Detail aspirasi"], "Tombol ikon — tutup"),
     direction="bottom", ms=180)
wire(proto_swap_overlay, "da.dukung", first(idx03["Overlay — Detail aspirasi"], "Tombol — Dukung usulan (185)"),
     id03("Overlay — Usulan terkirim"), ms=200)

# 9. Profil, Laporan saya & Notifikasi
ix_p = idx03["Profil / compact"]
if COL_ID:
    wire(proto_toggle_mode, "profil.tema", first(ix_p, "Menu Ganti tema (Gelap / Cerah)"), COL_ID)
wire(proto_nav, "profil.id", first(ix_p, "Kartu identitas"),
     id03("Laporan saya / compact"), trans="push", direction="left", ms=280, easing=EASE_SILK)
wire(proto_nav, "profil.laporan", first(ix_p, "Ringkas Laporan"),
     id03("Laporan saya / compact"), trans="push", direction="left", ms=280, easing=EASE_SILK)
wire(proto_nav, "profil.dukungan", first(ix_p, "Ringkas Dukungan"),
     id03("Detail — didukung / compact"), trans="smartAnimate", ms=280, easing=EASE_SILK)
wire(proto_nav, "profil.usulan", first(ix_p, "Ringkas Usulan"),
     id03("Aspirasi / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)
wire(proto_nav, "profil.menu_laporan", first(ix_p, "Menu Laporan saya"),
     id03("Laporan saya / compact"), trans="push", direction="left", ms=280, easing=EASE_SILK)
wire(proto_nav, "profil.menu_notif", first(ix_p, "Menu Notifikasi"),
     id03("Notifikasi / compact"), trans="push", direction="left", ms=280, easing=EASE_SILK)
wire(proto_overlay, "profil.menu_bantuan", first(ix_p, "Menu Bantuan & darurat"),
     id03("Overlay — Bantuan"), position="bottomCenter", direction="bottom", ms=280, easing=EASE_SHEET)
wire(proto_overlay, "profil.menu_keluar", first(ix_p, "Menu Keluar"),
     id03("Overlay — Konfirmasi keluar"), position="center", direction=None, ms=220, bg="#06040A88", easing=EASE_SHEET)

wire(proto_close_overlay, "bantuan.ok", first(idx03["Overlay — Bantuan"], "Tombol — Mengerti"),
     direction="bottom", ms=180)
wire(proto_close_overlay, "keluar.batal", first(idx03["Overlay — Konfirmasi keluar"], "Tombol — Batal"),
     direction=None, ms=180)
wire(proto_nav, "keluar.ya", first(idx03["Overlay — Konfirmasi keluar"], "Tombol — Ya, keluar"),
     id03("Masuk / compact"), trans="dissolve", ms=220, easing=EASE_EXIT)

ix_ls = idx03["Laporan saya / compact"]
wire(proto_back, "ls.back", first(ix_ls, "Tombol ikon — kembali"), trans="push", direction="right", ms=180)
wire(proto_nav, "ls.lapor", first(ix_ls, "Tombol — Lapor"), id03("Lapor langkah 1 / compact"),
     trans="moveIn", direction="bottom", ms=280, easing=EASE_SHEET)
for nm in ("Ringkas Menunggu", "Ringkas Verif", "Ringkas Diproses", "Ringkas Selesai"):
    wire(proto_nav, "ls.%s" % nm, first(ix_ls, nm), id03("Detail laporan / compact"),
         trans="smartAnimate", ms=280, easing=EASE_SILK)
for nm, ids in ix_ls.items():
    if nm.startswith("Item laporan — "):
        wire(proto_nav, "ls.%s" % nm, ids[0], id03("Detail laporan / compact"),
             trans="smartAnimate", ms=280, easing=EASE_SILK)

ix_nt = idx03["Notifikasi / compact"]
wire(proto_back, "nt.back", first(ix_nt, "Tombol ikon — kembali"), trans="push", direction="right", ms=180)
for nm, ids in ix_nt.items():
    if nm.startswith("Notif — "):
        dest = id03("Aspirasi / compact") if "Usulan" in nm else id03("Detail laporan / compact")
        wire(proto_nav, "nt.%s" % nm, ids[0], dest, trans="smartAnimate", ms=280, easing=EASE_SILK)

# 10. Warga Expanded
ix_be = idx03["Beranda / expanded"]
if COL_ID:
    wire(proto_toggle_mode, "be.tema", first(ix_be, "Tombol ikon — bulan"), COL_ID)
wire(proto_overlay, "be.darurat", first(ix_be, "Peringatan bukan darurat"),
     id03("Overlay — Bantuan"), position="center", direction=None, ms=220, bg="#06040A88", easing=EASE_SHEET)
wire(proto_overlay, "be.buat", first(ix_be, "Tombol — Buat laporan baru"),
     id03("Overlay — Tulis usulan"), position="center", direction=None, ms=220, bg="#06040A88", easing=EASE_SHEET)
wire(proto_nav, "be.avatar", first(ix_be, "Avatar"), id03("Detail laporan / expanded"),
     trans="smartAnimate", ms=280, easing=EASE_SILK)
for nm in ("Kartu sorotan expanded", "Kartu ringkasan", "Kartu jalan rusak",
           "Ringkas — Lampu jalan mati", "Ringkas — Tumpukan sampah"):
    wire(proto_nav, "be.%s" % nm, first(ix_be, nm), id03("Detail laporan / expanded"),
         trans="smartAnimate", ms=280, easing=EASE_SILK)

for scr_name, alt_scr, btn_nm in (
        ("Detail laporan / expanded", "Detail — didukung / expanded", "Tombol — Dukung laporan (24)"),
        ("Detail — didukung / expanded", "Detail laporan / expanded", "Tombol — Didukung (25)")):
    ix = idx03[scr_name]
    if COL_ID:
        wire(proto_toggle_mode, "%s.tema" % scr_name, first(ix, "Tombol ikon — bulan"), COL_ID)
    wire(proto_nav, "%s.back" % scr_name, first(ix, "Tombol ikon — kembali"),
         id03("Beranda / expanded"), trans="smartAnimate", ms=180, easing=EASE_EXIT)
    wire(proto_nav, "%s.cta" % scr_name, first(ix, btn_nm), id03(alt_scr),
         trans="smartAnimate", ms=220, easing=EASE_TAB)
    wire(proto_nav, "%s.hati" % scr_name, first(ix, "Tombol ikon — hati"), id03(alt_scr),
         trans="smartAnimate", ms=220, easing=EASE_TAB)


# ═══════════════════════════════════════════════════════════════════════════════
# HALAMAN 04 · PROTOTIPE ADMIN (Desktop 1200×784 + Mobile 390×844)
# ═══════════════════════════════════════════════════════════════════════════════
run("page.select", {"id": P04})
run("proto.settings", {
    "device": "Custom size",
    "width": 1200,
    "height": 824,
    "background": "#08070B",
})
run("motion.timeline", {"page": P04, "fps": 60, "loop": False})

tree04 = tool("get_node", {"id": P04, "depth": 14})
top04 = {c["name"]: c for c in (tree04.get("children") or []) if c.get("type") == "FRAME"}
idx04 = {name: index_children(node) for name, node in top04.items()}


def id04(name):
    return top04[name]["id"]


run("proto.flow.add", {"start": id04("Dasbor admin"), "name": "Panel Admin · Desktop"})
run("proto.flow.rename", {
    "start": id04("Dasbor admin"),
    "name": "Panel Admin · Desktop",
    "description": "4 menu sidebar aktif (Poppins & ikon modern), pencarian cepat, 4 KPI (sorotan kaca mawar), "
                   "5 filter laporan, pemilihan aspirasi, modal ubah status, & ganti tema Gelap/Cerah.",
})
run("proto.flow.add", {"start": id04("Kelola laporan / compact"), "name": "Panel Admin · Mobile"})
run("proto.flow.rename", {
    "start": id04("Kelola laporan / compact"),
    "name": "Panel Admin · Mobile",
    "description": "Tampilan adaptif petugas (390×844 scrollable): tab Laporan ⇄ Aspirasi, filter, & modal.",
})

run("responsive.set", {"ids": [id04("Kelola laporan / compact")], "viewport": "mobile", "group": "Kelola laporan"})
run("responsive.set", {"ids": [id04("Kelola laporan / expanded")], "viewport": "desktop", "group": "Kelola laporan"})
run("responsive.set", {"ids": [id04("Kelola aspirasi / compact")], "viewport": "mobile", "group": "Kelola aspirasi"})
run("responsive.set", {"ids": [id04("Kelola aspirasi / expanded")], "viewport": "desktop", "group": "Kelola aspirasi"})

ADMIN_DESKTOP = (
    "Dasbor admin",
    "Kelola laporan / expanded",
    "Kelola laporan — Menunggu / expanded",
    "Kelola laporan — Diproses / expanded",
    "Kelola laporan — Selesai / expanded",
    "Kelola aspirasi / expanded",
    "Kelola aspirasi — Taman baca / expanded",
    "Pengaturan admin / expanded",
)
SIDEBAR_TARGETS = (
    ("Menu Dasbor", "Dasbor admin"),
    ("Menu Kelola laporan", "Kelola laporan / expanded"),
    ("Menu Kelola aspirasi", "Kelola aspirasi / expanded"),
    ("Menu Pengaturan", "Pengaturan admin / expanded"),
)
for scr_name in ADMIN_DESKTOP:
    ix = idx04[scr_name]
    for menu_name, target in SIDEBAR_TARGETS:
        if target != scr_name:
            wire(proto_nav, "%s.%s" % (scr_name, menu_name), first(ix, menu_name),
                 id04(target), trans="smartAnimate", ms=220, easing=EASE_TAB)
    if scr_name != "Pengaturan admin / expanded":
        wire(proto_nav, "%s.petugas" % scr_name, first(ix, "Petugas"),
             id04("Pengaturan admin / expanded"), trans="smartAnimate", ms=220, easing=EASE_TAB)
    if COL_ID:
        wire(proto_toggle_mode, "%s.tema" % scr_name, first(ix, "Tombol ikon — bulan"), COL_ID)
    wire(proto_overlay, "%s.cari" % scr_name, first(ix, "Tombol ikon — cari"),
         id04("Overlay — Pencarian admin"), position="center", direction=None,
         ms=220, bg="#06040A88", easing=EASE_SHEET)
    for ubah_id in (all_ids(ix, "Tombol — Ubah") +
                    all_ids(ix, "Tombol — Ubah status") +
                    all_ids(ix, "Tombol — Buka modal")):
        wire(proto_overlay, "%s.ubah" % scr_name, ubah_id,
             id04("Overlay — Ubah status"), position="center", direction=None,
             ms=280, bg="#06040A88", easing=EASE_SHEET)
    for k_name, ids in ix.items():
        if k_name.startswith("Baris — "):
            wire(proto_overlay, "%s.%s" % (scr_name, k_name), ids[0],
                 id04("Overlay — Ubah status"), position="center", direction=None,
                 ms=280, bg="#06040A88", easing=EASE_SHEET)

ix_d = idx04["Dasbor admin"]
wire(proto_nav, "dash.baru", first(ix_d, "Angka — Laporan baru"),
     id04("Kelola laporan / expanded"), trans="smartAnimate", ms=280, easing=EASE_SILK)
wire(proto_nav, "dash.menunggu", first(ix_d, "Angka — Menunggu"),
     id04("Kelola laporan — Menunggu / expanded"), trans="smartAnimate", ms=280, easing=EASE_SILK)
wire(proto_nav, "dash.diproses", first(ix_d, "Angka — Diproses"),
     id04("Kelola laporan — Diproses / expanded"), trans="smartAnimate", ms=280, easing=EASE_SILK)
wire(proto_nav, "dash.selesai", first(ix_d, "Angka — Selesai"),
     id04("Kelola laporan — Selesai / expanded"), trans="smartAnimate", ms=280, easing=EASE_SILK)

LAP_FILTERS = {
    "Semua": "Kelola laporan / expanded",
    "Menunggu": "Kelola laporan — Menunggu / expanded",
    "Diverifikasi": "Kelola laporan / expanded",
    "Diproses": "Kelola laporan — Diproses / expanded",
    "Selesai": "Kelola laporan — Selesai / expanded",
}
for scr_name in ("Kelola laporan / expanded", "Kelola laporan — Menunggu / expanded",
                 "Kelola laporan — Diproses / expanded", "Kelola laporan — Selesai / expanded"):
    ix = idx04[scr_name]
    for chip_lbl, dest_scr in LAP_FILTERS.items():
        if dest_scr != scr_name:
            wire(proto_nav, "%s.chip.%s" % (scr_name, chip_lbl),
                 first(ix, "Chip " + chip_lbl), id04(dest_scr),
                 trans="smartAnimate", ms=220, easing=EASE_TAB)

for scr_name in ("Kelola aspirasi / expanded", "Kelola aspirasi — Taman baca / expanded"):
    ix = idx04[scr_name]
    if scr_name != "Kelola aspirasi / expanded":
        wire(proto_nav, "%s.trotoar" % scr_name, first(ix, "Usulan — Perbaikan trotoar Dago"),
             id04("Kelola aspirasi / expanded"), trans="smartAnimate", ms=220, easing=EASE_TAB)
    if scr_name != "Kelola aspirasi — Taman baca / expanded":
        wire(proto_nav, "%s.taman" % scr_name, first(ix, "Usulan — Taman baca di RW 04"),
             id04("Kelola aspirasi — Taman baca / expanded"), trans="smartAnimate", ms=220, easing=EASE_TAB)
    wire(proto_nav, "%s.lampu" % scr_name, first(ix, "Usulan — Lampu penerangan gang"),
         id04("Kelola aspirasi — Taman baca / expanded" if scr_name == "Kelola aspirasi / expanded"
              else "Kelola aspirasi / expanded"),
         trans="smartAnimate", ms=220, easing=EASE_TAB)
    wire(proto_overlay, "%s.kirim" % scr_name, first(ix, "Tombol — Kirim tanggapan"),
         id04("Overlay — Tanggapan terkirim"), position="center", direction=None,
         ms=280, bg="#06040A88", easing=EASE_SHEET)

if COL_ID:
    wire(proto_toggle_mode, "set.tema",
         first(idx04["Pengaturan admin / expanded"], "Tombol — Ganti mode tampilan"), COL_ID)

for mod_nm, alt_mod in (("Overlay — Ubah status", "Overlay — Ubah status Selesai"),
                        ("Overlay — Ubah status Selesai", "Overlay — Ubah status")):
    ix = idx04[mod_nm]
    wire(proto_close_overlay, "%s.tutup" % mod_nm, first(ix, "Tombol ikon — tutup"), direction=None, ms=180)
    wire(proto_close_overlay, "%s.batal" % mod_nm, first(ix, "Tombol — Batal"), direction=None, ms=180)
    wire(proto_swap_overlay, "%s.simpan" % mod_nm, first(ix, "Tombol — Simpan status"),
         id04("Overlay — Status diperbarui"), ms=200)
    for opsi_nm in ("Opsi Menunggu", "Opsi Diverifikasi", "Opsi Diproses",
                    "Opsi Selesai", "Unggah bukti hasil"):
        wire(proto_swap_overlay, "%s.%s" % (mod_nm, opsi_nm), first(ix, opsi_nm),
             id04(alt_mod), ms=180)

wire(proto_close_overlay, "sok.selesai", first(idx04["Overlay — Status diperbarui"], "Tombol — Selesai"),
     direction=None, ms=180)
wire(proto_close_overlay, "tk.selesai", first(idx04["Overlay — Tanggapan terkirim"], "Tombol — Selesai"),
     direction=None, ms=180)

ix_sr = idx04["Overlay — Pencarian admin"]
wire(proto_close_overlay, "sr.tutup", first(ix_sr, "Tombol ikon — tutup"), direction=None, ms=180)
wire(proto_nav, "sr.1", first(ix_sr, "Hasil — Laporan #A-0142 · Lampu mati"),
     id04("Kelola laporan — Diproses / expanded"), trans="smartAnimate", ms=280, easing=EASE_SILK)
wire(proto_nav, "sr.2", first(ix_sr, "Hasil — Antrean menunggu verifikasi (7)"),
     id04("Kelola laporan — Menunggu / expanded"), trans="smartAnimate", ms=280, easing=EASE_SILK)
wire(proto_nav, "sr.3", first(ix_sr, "Hasil — Usulan · Perbaikan trotoar Dago"),
     id04("Kelola aspirasi / expanded"), trans="smartAnimate", ms=280, easing=EASE_SILK)

for scr_name in ("Kelola laporan / compact", "Kelola laporan — Menunggu / compact"):
    ix = idx04[scr_name]
    wire(proto_nav, "%s.tab_asp" % scr_name, first(ix, "Tab Aspirasi"),
         id04("Kelola aspirasi / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)
    if COL_ID:
        wire(proto_toggle_mode, "%s.tema" % scr_name, first(ix, "Tombol ikon — bulan"), COL_ID)
    wire(proto_overlay, "%s.saring" % scr_name, first(ix, "Tombol ikon — saring"),
         id04("Overlay — Pencarian admin"), position="center", direction=None,
         ms=220, bg="#06040A88", easing=EASE_SHEET)
    if scr_name != "Kelola laporan — Menunggu / compact":
        wire(proto_nav, "%s.chip_m" % scr_name, first(ix, "Chip Menunggu"),
             id04("Kelola laporan — Menunggu / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)
        wire(proto_nav, "%s.chip_d" % scr_name, first(ix, "Chip Diproses"),
             id04("Kelola laporan — Menunggu / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)
    else:
        wire(proto_nav, "%s.chip_s" % scr_name, first(ix, "Chip Semua"),
             id04("Kelola laporan / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)
        wire(proto_nav, "%s.chip_d" % scr_name, first(ix, "Chip Diproses"),
             id04("Kelola laporan / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)
    for ubah_id in all_ids(ix, "Tombol — Ubah status"):
        wire(proto_overlay, "%s.ubah" % scr_name, ubah_id,
             id04("Overlay — Ubah status"), position="bottomCenter", direction="bottom",
             ms=280, bg="#06040A88", easing=EASE_SHEET)
    for k_name, ids in ix.items():
        if k_name.startswith("Kartu — "):
            wire(proto_overlay, "%s.%s" % (scr_name, k_name), ids[0],
                 id04("Overlay — Ubah status"), position="bottomCenter", direction="bottom",
                 ms=280, bg="#06040A88", easing=EASE_SHEET)

ix_ka = idx04["Kelola aspirasi / compact"]
wire(proto_nav, "ka.tab_lap", first(ix_ka, "Tab Laporan"),
     id04("Kelola laporan / compact"), trans="smartAnimate", ms=220, easing=EASE_TAB)
if COL_ID:
    wire(proto_toggle_mode, "ka.tema", first(ix_ka, "Tombol ikon — bulan"), COL_ID)
wire(proto_overlay, "ka.saring", first(ix_ka, "Tombol ikon — saring"),
     id04("Overlay — Pencarian admin"), position="center", direction=None,
     ms=220, bg="#06040A88", easing=EASE_SHEET)
for tang_id in all_ids(ix_ka, "Tombol — Tulis tanggapan"):
    wire(proto_overlay, "ka.tanggapan", tang_id,
         id04("Overlay — Tanggapan terkirim"), position="center", direction=None,
         ms=220, bg="#06040A88", easing=EASE_SHEET)
for k_name, ids in ix_ka.items():
    if k_name.startswith("Usulan compact — "):
        wire(proto_overlay, "ka.%s" % k_name, ids[0],
             id04("Overlay — Tanggapan terkirim"), position="center", direction=None,
             ms=220, bg="#06040A88", easing=EASE_SHEET)

# Motion clip tenang hanya pada 1 kartu KPI fokus Dasbor Admin
nid_kpi = first(idx04["Dasbor admin"], "Angka — Laporan baru")
if nid_kpi:
    run("motion.clip", {"ids": [nid_kpi], "kind": "Opacity", "time": 0})

run("proto.presentOptions", {"scale": "fit", "deviceFrame": True, "hotspotHints": True})

tool("save_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})
print("prototipe selesai: 4 flow, %d interaksi terpasang, %d terlewat" % (total_interaksi, len(terlewat)))
if terlewat:
    print("PERINGATAN target None:", terlewat)
