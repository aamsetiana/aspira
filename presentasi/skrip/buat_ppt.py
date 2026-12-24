#!/usr/bin/env python3
"""Bangun presentasi ASPIRA (.pptx) dari aset FigCraft + RANCANGAN.md.

Bahasa visual presentasi mengikuti sistem desain di `desain/aspira-ui.figcraft`:
monokrom editorial — satu tinta `#101828`, permukaan abu hangat `#F2F1EF`,
kartu putih, radius besar, dan Inter sebagai satu-satunya huruf.

Aset layar dipotong dari render FigCraft (`desain/ekspor/*.png`) memakai
koordinat asli tiap bingkai, jadi presentasi tidak pernah "menjiplak" desain
secara manual — kalau desain berubah, cukup render ulang lalu jalankan ini.

Tata letak dihitung, bukan ditebak: setiap blok teks diukur dulu dengan metrik
Inter asli (PIL) supaya tidak ada judul yang menabrak paragraf atau keterangan
yang tertimpa kaki halaman.

    python3 presentasi/skrip/buat_ppt.py
"""
import os
from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageOps

from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.enum.shapes import MSO_SHAPE, MSO_CONNECTOR
from pptx.oxml.ns import qn

AKAR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SUMBER = os.path.join(AKAR, "desain", "ekspor")
ASET = os.path.join(AKAR, "presentasi", "aset")
KELUAR = os.path.join(AKAR, "presentasi", "ASPIRA-presentasi.pptx")

HURUF_BERKAS = os.path.expanduser("~/Library/Fonts/Inter.ttc")

# ── token ────────────────────────────────────────────────────────────────────
TINTA = RGBColor(0x10, 0x18, 0x28)
PERMUKAAN = RGBColor(0xF2, 0xF1, 0xEF)
KARTU = RGBColor(0xFF, 0xFF, 0xFF)
VARIAN = RGBColor(0xE7, 0xE5, 0xE1)
GARIS = RGBColor(0xDE, 0xDC, 0xD8)
LEMAH = RGBColor(0x5E, 0x63, 0x6B)
DI_TINTA = RGBColor(0xFF, 0xFF, 0xFF)
DI_TINTA_LEMAH = RGBColor(0xC9, 0xCD, 0xD6)
AKSEN = RGBColor(0xB4, 0x23, 0x18)
HIJAU = RGBColor(0x14, 0x6C, 0x34)
ORANYE = RGBColor(0xA9, 0x4A, 0x06)
BIRU = RGBColor(0x1D, 0x4E, 0xD8)

HURUF = "Inter"

W, H = 13.333, 7.5
M = 0.85                      # margin kiri/kanan
CW = W - 2 * M                # lebar isi
KAKI_Y = 6.86                 # garis dasar kaki halaman


# ── ukur teks dengan metrik Inter asli ───────────────────────────────────────
_FONT = {}


def _font(size, tebal):
    kunci = (size, tebal)
    if kunci not in _FONT:
        # 4× ukuran supaya pembulatan piksel tidak menggeser hasil
        _FONT[kunci] = ImageFont.truetype(
            HURUF_BERKAS, int(round(size * 4)), index=14 if tebal else 0)
    return _FONT[kunci]


def lebar_pt(teks, size, tebal=False):
    return _font(size, tebal).getlength(teks) / 4.0


# Inter punya line-height intrinsik ≈ 1,22 em. `line_spacing` di PowerPoint
# mengalikan angka itu, bukan tinggi huruf — kalau diabaikan, setiap kotak
# teks terukur ~20% terlalu pendek dan judul menabrak paragraf di bawahnya.
LH = 1.22


def tinggi_in(teks, size, lebar_in, line=1.25, tebal=False):
    """Tinggi blok teks (inci) setelah dibungkus pada lebar tertentu."""
    maks = lebar_in * 72.0
    baris_total = 0
    for par in teks.split("\n"):
        kata = par.split()
        if not kata:
            baris_total += 1
            continue
        n, cur = 1, lebar_pt(kata[0], size, tebal)
        for w in kata[1:]:
            ww = lebar_pt(" " + w, size, tebal)
            if cur + ww > maks:
                n += 1
                cur = lebar_pt(w, size, tebal)
            else:
                cur += ww
        baris_total += n
    return baris_total * size * LH * line / 72.0


# ── aset: potong dari render FigCraft ────────────────────────────────────────
# Latar halaman FigCraft (#E7E5E1) berbeda dari latar slide, jadi sudut bingkai
# dibuat transparan dengan radius yang sama dengan bingkai. Transparan — bukan
# diwarnai — supaya layar yang sama bisa dipakai di slide terang maupun gelap.
RADIUS_BINGKAI = 36     # satuan desain
TERANG = (0xF2, 0xF1, 0xEF)     # latar slide terang
GELAP = (0x10, 0x18, 0x28)      # latar slide gelap


def potong(berkas, nama, x, y, w, h, pad=0, skala=2, latar=None):
    """Potong satu bingkai dari render FigCraft (koordinat desain → piksel).

    `pad` boleh angka atau (kiri, atas, kanan, bawah) untuk spesimen yang butuh
    ruang bayangan. `latar` (RGB) dipakai untuk layar: sudut bingkai yang
    membawa latar halaman FigCraft (#E7E5E1) ditimpa warna latar slide, jadi
    gambarnya kotak penuh tanpa transparansi — tepi alpha di PDF PowerPoint
    selalu menyisakan garis tipis, dan itu yang dulu terlihat sebagai busur.
    """
    if not isinstance(pad, (tuple, list)):
        pad = (pad, pad, pad, pad)
    kiri, atas, kanan, bawah = pad
    im = Image.open(os.path.join(SUMBER, berkas)).convert("RGBA")
    box = (max(0, int((x - kiri) * skala)), max(0, int((y - atas) * skala)),
           min(im.width, int((x + w + kanan) * skala)),
           min(im.height, int((y + h + bawah) * skala)))
    im = im.crop(box)
    if latar is not None:
        # Masker ditarik 4 px ke dalam bingkai: di posisi itu piksel sumber
        # sudah berwarna permukaan layar murni, jadi tepinya membaur
        # permukaan→latar slide tanpa cincin abu-abu. Digambar 4× lalu
        # diperkecil dengan BOX (tanpa ringing).
        inset, skala_masker = 4, 4
        besar = Image.new("L", (im.width * skala_masker, im.height * skala_masker), 0)
        ImageDraw.Draw(besar).rounded_rectangle(
            (inset * skala * skala_masker, inset * skala * skala_masker,
             besar.width - 1 - inset * skala * skala_masker,
             besar.height - 1 - inset * skala * skala_masker),
            radius=int((RADIUS_BINGKAI - inset) * skala * skala_masker), fill=255)
        mask = besar.resize(im.size, Image.BOX)
        hasil = Image.new("RGB", im.size, latar)
        hasil.paste(im.convert("RGB"), (0, 0), mask)
        im = hasil
    im.save(os.path.join(ASET, nama))
    return os.path.join(ASET, nama)


def siapkan_aset():
    os.makedirs(ASET, exist_ok=True)
    layar = [("masuk", 0), ("beranda", 462), ("formulir", 924), ("peta", 1386),
             ("detail", 1848), ("aspirasi", 2310), ("profil", 2772)]
    for nama, x in layar:
        potong("03-layar-warga.png", "layar-%s.png" % nama, x, 144, 390, 844,
               latar=TERANG)
        potong("03-layar-warga-gelap.png", "layar-%s-gelap.png" % nama,
               x, 144, 390, 844, latar=GELAP)

    potong("03-layar-warga.png", "layar-beranda-expanded.png", 0, 1120, 900, 660,
           latar=TERANG)
    potong("03-layar-warga.png", "layar-detail-expanded.png", 972, 1120, 900, 660,
           latar=TERANG)

    potong("04-layar-admin.png", "layar-dasbor.png", 0, 144, 1200, 784, latar=TERANG)
    potong("04-layar-admin.png", "layar-kelola-laporan.png", 1272, 144, 420, 784,
           latar=TERANG)
    potong("04-layar-admin.png", "layar-kelola-aspirasi.png", 1764, 144, 460, 784,
           latar=TERANG)

    # Spesimen komponen & token: tanpa masker bingkai, karena latar halaman
    # FigCraft di area itu memang sudah sama dengan latar slide.
    for nama, x, y, w, h, *sisa in (
            ("komponen-kartu", 796, 200, 340, 420, (26, 8, 0, 22)),
            ("komponen-isian", 400, 196, 360, 312),
            ("komponen-tombol", 0, 196, 300, 200),
            ("komponen-chip", 0, 434, 356, 44),
            ("komponen-ikon", 0, 522, 244, 56),
            ("komponen-lencana", 0, 628, 100, 204),
            ("komponen-nav", 796, 798, 340, 72, (44, 6, 44, 44))):
        potong("02-komponen.png", nama + ".png", x, y, w, h,
               pad=sisa[0] if sisa else 4)

    potong("01-fondasi.png", "palet.png", 0, 210, 880, 448, pad=2)
    potong("01-fondasi.png", "radius.png", 890, 568, 470, 86, pad=2)


# ── pembantu tata letak ──────────────────────────────────────────────────────
def slide(prs, gelap=False):
    s = prs.slides.add_slide(prs.slide_layouts[6])
    latar = s.background.fill
    latar.solid()
    latar.fore_color.rgb = TINTA if gelap else PERMUKAAN
    return s


def spasi(run, pt):
    """Tracking huruf dalam poin (negatif = rapat)."""
    run.font._rPr.set("spc", str(int(round(pt * 100))))


def tb(slide, x, y, w, h, teks, size=15, tebal=False, warna=TINTA,
       tracking=0, line=1.25, align=PP_ALIGN.LEFT, anchor=MSO_ANCHOR.TOP,
       miring=False):
    box = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    f = box.text_frame
    f.word_wrap = True
    f.margin_left = f.margin_right = f.margin_top = f.margin_bottom = 0
    f.vertical_anchor = anchor
    f.auto_size = None
    for i, isi in enumerate(teks.split("\n")):
        p = f.paragraphs[0] if i == 0 else f.add_paragraph()
        p.alignment = align
        p.line_spacing = line
        p.space_before = Pt(0)
        p.space_after = Pt(0)
        r = p.add_run()
        r.text = isi
        r.font.name = HURUF
        r.font.size = Pt(size)
        r.font.bold = tebal
        r.font.italic = miring
        r.font.color.rgb = warna
        if tracking:
            spasi(r, tracking)
    return box


def teks(slide, x, y, w, isi, size=15, tebal=False, warna=TINTA, tracking=0,
         line=1.25, align=PP_ALIGN.LEFT, miring=False):
    """Teks dengan tinggi dihitung sendiri — tidak pernah terpotong."""
    h = tinggi_in(isi, size, w, line=line, tebal=tebal)
    tb(slide, x, y, w, h + 0.02, isi, size=size, tebal=tebal, warna=warna,
       tracking=tracking, line=line, align=align, miring=miring)
    return h


def kotak(slide, x, y, w, h, isi=KARTU, radius=0.22, garis=None, tebal=1.0):
    bentuk = slide.shapes.add_shape(
        MSO_SHAPE.ROUNDED_RECTANGLE, Inches(x), Inches(y), Inches(w), Inches(h))
    bentuk.adjustments[0] = min(0.5, radius / min(w, h) * 2) if min(w, h) else 0.1
    bentuk.fill.solid()
    bentuk.fill.fore_color.rgb = isi
    if garis is None:
        bentuk.line.fill.background()
    else:
        bentuk.line.color.rgb = garis
        bentuk.line.width = Pt(tebal)
    bentuk.shadow.inherit = False
    bentuk.text_frame.word_wrap = True
    return bentuk


def ukuran_gambar(jalur):
    with Image.open(jalur) as im:
        return im.width, im.height


def layar(slide, jalur, x, y, tinggi, desain_w, desain_h):
    """Tempel potongan layar; `x`,`y`,`tinggi` mengacu ke bingkai layar."""
    skala = tinggi / desain_h
    slide.shapes.add_picture(jalur, Inches(x), Inches(y),
                             width=Inches(desain_w * skala))
    return desain_w * skala, tinggi


def tempel(slide, jalur, x, y, lebar, desain_w, pad):
    """Tempel potongan ber-padding; `x`,`y`,`lebar` mengacu ke isi tanpa padding.

    `pad` = (kiri, atas, kanan, bawah) dalam satuan desain. Padding hanya
    menampung bayangan, jadi ukuran tampak tetap sesuai desain.
    """
    if not isinstance(pad, (tuple, list)):
        pad = (pad, pad, pad, pad)
    kiri, atas, kanan, bawah = pad
    skala = lebar / desain_w
    slide.shapes.add_picture(
        jalur, Inches(x - kiri * skala), Inches(y - atas * skala),
        width=Inches((desain_w + kiri + kanan) * skala))
    return lebar


def pasang(slide, jalur, x, y, w, h, align="tengah"):
    """Muat gambar ke dalam kotak w×h tanpa distorsi, kembalikan (w, h) nyata."""
    iw, ih = ukuran_gambar(jalur)
    skala = min(w / iw, h / ih)
    ww, hh = iw * skala, ih * skala
    xx = x + (w - ww) / 2 if align == "tengah" else x
    slide.shapes.add_picture(jalur, Inches(xx), Inches(y), width=Inches(ww))
    return ww, hh, xx


def panah(slide, x1, y1, x2, y2, warna=GARIS, tebal=1.4):
    c = slide.shapes.add_connector(MSO_CONNECTOR.STRAIGHT, Inches(x1), Inches(y1),
                                   Inches(x2), Inches(y2))
    c.line.color.rgb = warna
    c.line.width = Pt(tebal)
    ln = c.line._get_or_add_ln()
    ln.append(ln.makeelement(qn("a:tailEnd"),
                             {"type": "triangle", "w": "med", "len": "med"}))
    return c


def kicker(slide, x, y, teks_isi, warna=LEMAH, w=8.0):
    return tb(slide, x, y, w, 0.24, teks_isi.upper(), size=11.5, tebal=True,
              warna=warna, tracking=1.7)


def kaki(slide, nomor, gelap=False):
    warna = DI_TINTA_LEMAH if gelap else LEMAH
    tb(slide, M, KAKI_Y, 7.0, 0.24, "ASPIRA · Rancangan v1.0", size=11,
       warna=warna, tracking=0.3)
    tb(slide, W - M - 1.2, KAKI_Y, 1.2, 0.24, "%02d" % nomor, size=11,
       warna=warna, align=PP_ALIGN.RIGHT, tebal=True)


def kepala(slide, no, atas, judul_teks, bawah=None, gelap=False,
           lebar=9.7, size=38):
    """Kepala halaman; mengembalikan y tempat isi boleh mulai."""
    warna = DI_TINTA if gelap else TINTA
    lemah = DI_TINTA_LEMAH if gelap else LEMAH
    kicker(slide, M, 0.56, atas, warna=lemah)
    jh = tinggi_in(judul_teks, size, lebar, line=1.06, tebal=True)
    tb(slide, M, 0.82, lebar, jh + 0.06, judul_teks, size=size, tebal=True,
       warna=warna, tracking=-1.2, line=1.06)
    y = 0.82 + jh + 0.16
    if bawah:
        y += teks(slide, M, y, 8.7, bawah, size=17, warna=lemah, line=1.42) + 0.30
    kaki(slide, no, gelap=gelap)
    print("   kepala %02d selesai di y=%.2f" % (no, y))
    return y


# ── dokumen ──────────────────────────────────────────────────────────────────
def bangun():
    siapkan_aset()
    prs = Presentation()
    prs.slide_width = Inches(W)
    prs.slide_height = Inches(H)

    # ═══ 01 · Sampul ═════════════════════════════════════════════════════════
    s = slide(prs, gelap=True)
    kicker(s, M, 0.80, "Proyek akhir · Aplikasi Flutter multiplatform", DI_TINTA_LEMAH)
    tb(s, M, 1.18, 8.0, 1.45, "ASPIRA", size=84, tebal=True, warna=DI_TINTA,
       tracking=-3.2, line=0.98)
    tb(s, M, 2.72, 7.0, 1.75, "Suara warga,\nterjawab.", size=38, tebal=True,
       warna=DI_TINTA, tracking=-1.3, line=1.08)
    teks(s, M, 4.60, 5.6,
         "Pelaporan jalan rusak, lampu mati, dan sampah dengan foto serta "
         "lokasi GPS — dengan status yang tidak pernah hilang.",
         size=15.5, warna=DI_TINTA_LEMAH, line=1.45)
    tb(s, M, 6.30, 6.4, 0.3, "RANCANGAN V1.0 · DESEMBER 2026 · AAM SETIANA",
       size=11, warna=DI_TINTA_LEMAH, tracking=1.5, tebal=True)
    # Layar beranda dibiarkan melewati tepi kanan: satu layar utuh, bukan
    # potongan acak, supaya langsung terbaca sebagai aplikasi.
    # Panel terang menempel tepi kanan: bingkai ponsel berwarna permukaan, jadi
    # sudut bawahnya tidak muncul sebagai sisa garis terang di atas latar tinta.
    panel = s.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE,
                               Inches(9.30), Inches(0.18),
                               Inches(W - 9.30), Inches(7.14))
    panel.adjustments[0] = 0.09
    panel.fill.solid()
    panel.fill.fore_color.rgb = PERMUKAAN
    panel.line.fill.background()
    panel.shadow.inherit = False
    layar(s, os.path.join(ASET, "layar-beranda.png"), 9.70, 0.44, 6.62, 390, 844)

    # ═══ 02 · Masalah ════════════════════════════════════════════════════════
    s = slide(prs)
    y0 = kepala(s, 2, "Konteks", "Laporan warga hilang\ndi percakapan.",
                "Keluhan berpindah lewat obrolan, lisan, dan grup. Tidak ada "
                "nomor, tidak ada lokasi pasti, tidak ada bukti selesai.")
    isi = [("01", "Tercecer", "Laporan tenggelam di antara pesan lain. Tidak ada "
                              "daftar yang bisa ditelusuri atau dihitung."),
           ("02", "Lokasi kabur", "Patokan lisan tidak cukup untuk mengirim "
                                  "petugas ke titik yang tepat."),
           ("03", "Tanpa tindak lanjut", "Pelapor tidak pernah tahu apakah "
                                         "laporannya diproses, ditolak, atau diabaikan.")]
    lw = (CW - 0.34 * 2) / 3
    hh = 1.32 + max(tinggi_in(ket, 14, lw - 0.9, line=1.42) for _, _, ket in isi) + 0.28
    y = min(y0 + 0.26, 6.50 - hh)
    for i, (no, nama, ket) in enumerate(isi):
        x = M + i * (lw + 0.34)
        kotak(s, x, y, lw, hh, isi=KARTU)
        tb(s, x + 0.42, y + 0.36, 0.8, 0.26, no, size=11.5, tebal=True,
           warna=LEMAH, tracking=1.4)
        tb(s, x + 0.42, y + 0.70, lw - 0.84, 0.5, nama, size=20, tebal=True,
           tracking=-0.6)
        teks(s, x + 0.42, y + 1.26, lw - 0.9, ket, size=14, warna=LEMAH, line=1.42)

    # ═══ 03 · Prinsip ════════════════════════════════════════════════════════
    s = slide(prs)
    y0 = kepala(s, 3, "Prinsip rancangan", "Tiga prinsip yang\nmenentukan setiap layar.")
    prinsip = [("Cepat", "Satu laporan selesai dalam empat langkah: foto, lokasi "
                         "otomatis, kategori, kirim."),
               ("Transparan", "Setiap transisi status tercatat dengan waktu, "
                              "pelaku, dan catatan — riwayat tidak bisa diubah."),
               ("Partisipatif", "Dukungan warga menjadi prioritas, dan laporan "
                                "serupa dalam radius 50 m dideteksi sebelum kirim.")]
    lw = (CW - 0.7 * 2) / 3
    hh = 0.72 + max(tinggi_in(ket, 14.5, lw - 0.1, line=1.45)
                    for _, ket in prinsip)
    catatan = ("Ketiganya menjadi patokan keputusan data dan tampilan — "
               "bukan slogan.")
    hc = tinggi_in(catatan, 13.5, CW, line=1.3)
    # Blok prinsip diletakkan di tengah ruang yang tersisa, bukan menumpuk di
    # atas dan menyisakan lubang besar di bawah.
    y = y0 + max(0.35, (6.62 - y0 - (hh + 0.60 + hc)) / 2)
    for i, (nama, ket) in enumerate(prinsip):
        x = M + i * (lw + 0.7)
        if i:
            # Garis pemisah setinggi isinya, bukan tinggi tetap yang menyisakan
            # ruang kosong di bawah kolom terpendek.
            garis = s.shapes.add_connector(MSO_CONNECTOR.STRAIGHT,
                                           Inches(x - 0.35), Inches(y),
                                           Inches(x - 0.35), Inches(y + hh))
            garis.line.color.rgb = GARIS
            garis.line.width = Pt(1)
        tb(s, x, y, lw, 0.55, nama, size=30, tebal=True, tracking=-1.0)
        teks(s, x, y + 0.72, lw - 0.1, ket, size=14.5, warna=LEMAH, line=1.45)
    teks(s, M, y + hh + 0.60, CW, catatan, size=13.5, warna=LEMAH, miring=True)

    # ═══ 04 · Multiplatform ══════════════════════════════════════════════════
    s = slide(prs)
    y0 = kepala(s, 4, "Multiplatform", "Satu basis kode,\nenam target.",
                "Klaim multiplatform hanya jujur kalau keterbatasan tiap platform "
                "ditangani eksplisit — bukan disembunyikan.")
    platform = [("Android", "Warga · kamera & GPS native"),
                ("iOS", "Warga · kamera & GPS native"),
                ("Web", "Admin + warga · layar lebar"),
                ("Windows", "Panel admin desktop"),
                ("macOS", "Panel admin desktop"),
                ("Linux", "Panel admin desktop")]
    y = y0 + 0.05
    lw = (CW - 0.30 * 2) / 3
    for i, (nama, peran) in enumerate(platform):
        x = M + (i % 3) * (lw + 0.30)
        yy = y + (i // 3) * 0.86
        kotak(s, x, yy, lw, 0.76, isi=KARTU, radius=0.16)
        tb(s, x + 0.32, yy + 0.13, lw - 0.6, 0.28, nama, size=16, tebal=True,
           tracking=-0.3)
        tb(s, x + 0.32, yy + 0.43, lw - 0.6, 0.26, peran, size=11.5, warna=LEMAH)
    bp = [("< 600 px", "Compact", "NavigationBar bawah + FAB Lapor"),
          ("600–840 px", "Medium", "NavigationRail kiri"),
          ("≥ 840 px", "Expanded", "Sidebar permanen")]
    yb = y + 1.86
    kicker(s, M, yb, "Tiga bentuk tata letak", warna=LEMAH, w=5.0)
    for i, (lebar_px, kelas, nav) in enumerate(bp):
        x = M + i * (CW / 3)
        tb(s, x, yb + 0.36, CW / 3 - 0.4, 0.3, lebar_px, size=15, tebal=True)
        tb(s, x, yb + 0.68, CW / 3 - 0.4, 0.26, kelas, size=11.5, warna=LEMAH)
        tb(s, x, yb + 0.96, CW / 3 - 0.4, 0.3, nav, size=11.5, warna=TINTA)

    # ═══ 05 · Alur status ════════════════════════════════════════════════════
    s = slide(prs)
    y0 = kepala(s, 5, "Alur kerja", "Status yang tidak bisa hilang.",
                "Setiap perubahan menulis satu baris riwayat: status, catatan, "
                "admin, dan waktu. Riwayat bersifat append-only.")
    node = [("Menunggu", "Warga mengirim"), ("Diverifikasi", "Admin memeriksa"),
            ("Diproses", "Petugas menangani"), ("Selesai", "Wajib foto hasil")]
    y = y0 + 0.35
    wn, gap = 2.35, 0.72
    for i, (nama, ket) in enumerate(node):
        x = M + i * (wn + gap)
        kotak(s, x, y, wn, 0.98, isi=KARTU, radius=0.18)
        tb(s, x + 0.30, y + 0.18, wn - 0.5, 0.28, nama, size=15.5, tebal=True,
           tracking=-0.3)
        tb(s, x + 0.30, y + 0.52, wn - 0.5, 0.3, ket, size=11.5, warna=LEMAH)
        if i < 3:
            panah(s, x + wn + 0.14, y + 0.49, x + wn + gap - 0.14, y + 0.49)
    yt = y + 1.52
    panah(s, M + wn / 2, y + 1.00, M + wn / 2, yt + 0.16)
    kotak(s, M, yt, wn, 0.68, isi=KARTU, radius=0.16, garis=GARIS)
    tb(s, M + 0.30, yt + 0.20, wn - 0.5, 0.28, "Ditolak", size=14.5,
       tebal=True, warna=AKSEN)
    tb(s, M + wn + 0.30, yt + 0.22, 4.4, 0.28,
       "Wajib alasan · bisa dibuka ulang admin", size=11.5, warna=LEMAH)
    aturan = [("Alasan wajib", "Tombol Tolak tidak aktif sampai alasan diisi."),
              ("Foto hasil wajib", "Status Selesai ditolak tanpa minimal satu foto hasil."),
              ("Satu transaksi", "Status dan riwayat ditulis bersama, bukan dua panggilan.")]
    for i, (nama, ket) in enumerate(aturan):
        x = M + i * (CW / 3)
        tb(s, x, yt + 1.02, CW / 3 - 0.4, 0.26, nama, size=12.5, tebal=True)
        teks(s, x, yt + 1.30, CW / 3 - 0.45, ket, size=11.5, warna=LEMAH, line=1.35)

    # ═══ 06 · Bahasa visual ══════════════════════════════════════════════════
    s = slide(prs)
    y0 = kepala(s, 6, "Sistem desain · 01", "Monokrom editorial.")
    prinsip = [("Satu tinta", "`#101828` dipakai sebagai tinta — tombol, nav, "
                              "judul — bukan sebagai bidang berwarna."),
               ("Warna hanya untuk status", "Dan selalu berpasangan dengan label "
                                            "teks, tidak pernah warna saja."),
               ("Foto sebagai fokus", "Kartu penuh gambar dengan scrim gradien; "
                                      "teks putih hanya di atas scrim."),
               ("Radius & jarak terukur", "Radius 8–32 dari token; pil = setengah "
                                          "tinggi. Tidak ada gradien hiasan.")]
    y = y0 + 0.02
    for i, (nama, ket) in enumerate(prinsip):
        tb(s, M, y, 0.36, 0.26, "%02d" % (i + 1), size=11.5, tebal=True, warna=LEMAH)
        tb(s, M + 0.50, y - 0.02, 4.3, 0.28, nama, size=14, tebal=True)
        teks(s, M + 0.50, y + 0.28, 4.25, ket, size=12.5, warna=LEMAH, line=1.38)
        y += 0.94
    ww, hh, xx = pasang(s, os.path.join(ASET, "palet.png"), 5.85, 1.62, 6.6, 3.15)
    tb(s, xx, 1.62 + hh + 0.10, ww, 0.24,
       "22 TOKEN WARNA · NILAI CERAH & GELAP DITULIS BERDAMPINGAN",
       size=10.5, warna=LEMAH, tracking=0.7)
    # Spesimen tipografi digambar langsung dengan Inter, bukan tangkapan layar.
    yt = 5.30
    kicker(s, 5.85, yt, "Tipografi", warna=LEMAH, w=3.0)
    tb(s, 5.85, yt + 0.26, 4.2, 0.55, "Laporan warga", size=30, tebal=True,
       tracking=-1.0)
    tb(s, 5.85, yt + 0.84, 4.6, 0.24,
       "Inter · Semi Bold · tracking −1,0 pada judul ≥ 20 px", size=10.5, warna=LEMAH)
    ww, hh, xx = pasang(s, os.path.join(ASET, "radius.png"), 0.85, 5.62, 4.2, 0.70)
    tb(s, xx, 5.62 + hh + 0.08, 4.2, 0.22, "RADIUS 8 · 12 · 16 · 20 · 24 · 28 · 32",
       size=10.5, warna=LEMAH, tracking=0.7)

    # ═══ 07 · Komponen ═══════════════════════════════════════════════════════
    s = slide(prs)
    y0 = kepala(s, 7, "Sistem desain · 02", "Satu set komponen,\nsemua layar.",
                "Komponen yang sama dipakai di layar warga dan admin.")
    y = y0 + 0.02
    lebar_kartu = 2.35
    tempel(s, os.path.join(ASET, "komponen-kartu.png"), 0.85, y,
           lebar_kartu, 340, (26, 8, 0, 22))
    hh = lebar_kartu * 420 / 340
    tb(s, 0.85, y + hh + 0.14, 2.6, 0.26, "Kartu laporan", size=12, tebal=True)
    tb(s, 0.85, y + hh + 0.40, 2.6, 0.24, "Foto penuh + scrim", size=10.5,
       warna=LEMAH)

    ww, hh, xx = pasang(s, os.path.join(ASET, "komponen-isian.png"),
                        3.50, y, 3.15, 2.62)
    tb(s, xx, y + hh + 0.14, 3.3, 0.26, "Kolom isian", size=12, tebal=True)
    tb(s, xx, y + hh + 0.40, 3.3, 0.24, "Label, keadaan galat, pesan galat",
       size=10.5, warna=LEMAH)

    x3 = 7.12
    ww, hh, xx = pasang(s, os.path.join(ASET, "komponen-tombol.png"),
                        x3, y, 2.20, 1.46)
    ww2, hh2, xx2 = pasang(s, os.path.join(ASET, "komponen-chip.png"),
                           x3, y + hh + 0.22, 2.75, 0.36)
    ww3, hh3, xx3 = pasang(s, os.path.join(ASET, "komponen-ikon.png"),
                           x3, y + hh + hh2 + 0.48, 1.85, 0.46)
    tb(s, x3, y + hh + hh2 + hh3 + 0.66, 2.6, 0.26, "Tombol, chip, ikon", size=12,
       tebal=True)
    tb(s, x3, y + hh + hh2 + hh3 + 0.92, 2.6, 0.24,
       "Empat gaya tombol · target 48 dp", size=10.5, warna=LEMAH)

    x4 = 10.45
    ww, hh, xx = pasang(s, os.path.join(ASET, "komponen-lencana.png"),
                        x4, y, 1.0, 1.95)
    lebar_nav = 2.15
    tempel(s, os.path.join(ASET, "komponen-nav.png"), x4 - 0.55,
           y + hh + 0.22, lebar_nav, 340, (44, 6, 44, 44))
    hh2 = lebar_nav * 72 / 340
    tb(s, x4 - 0.55, y + hh + hh2 + 0.44, 2.2, 0.26, "Lencana & nav", size=12,
       tebal=True)
    tb(s, x4 - 0.55, y + hh + hh2 + 0.70, 2.2, 0.24,
       "Titik + label · pil mengapung", size=10.5, warna=LEMAH)

    # ═══ 08 · Layar warga 1 ══════════════════════════════════════════════════
    s = slide(prs)
    y0 = kepala(s, 8, "Layar warga · compact 390 × 844", "Masuk sampai detail laporan.")
    paket = [("masuk", "Masuk", "Foto pembuka + formulir akun"),
             ("beranda", "Beranda", "Sapaan, ringkasan, laporan sekitar"),
             ("formulir", "Formulir lapor", "Stepper lima langkah"),
             ("detail", "Detail laporan", "Status, garis waktu, dukungan")]
    y = y0 + 0.18
    hh = min(4.22, KAKI_Y - 0.62 - y)
    ww = hh * 390 / 844
    jarak = (CW - 4 * ww) / 3
    for i, (berkas, nama, ket) in enumerate(paket):
        x = M + i * (ww + jarak)
        layar(s, os.path.join(ASET, "layar-%s.png" % berkas), x, y, hh, 390, 844)
        tb(s, x, y + hh + 0.16, ww + 0.4, 0.26, nama, size=12.5, tebal=True)
        tb(s, x, y + hh + 0.42, ww + 0.55, 0.24, ket, size=10.5, warna=LEMAH)

    # ═══ 09 · Layar warga 2 ══════════════════════════════════════════════════
    s = slide(prs)
    y0 = kepala(s, 9, "Layar warga · compact 390 × 844", "Peta, aspirasi, dan profil.")
    paket = [("peta", "Peta", "Penanda berwarna menurut status"),
             ("aspirasi", "Aspirasi", "Usulan, dukungan, tanggapan"),
             ("profil", "Profil", "Akun, kontribusi, pengaturan")]
    y = y0 + 0.18
    hh = min(4.22, KAKI_Y - 0.62 - y)
    ww = hh * 390 / 844
    jarak = 0.62
    for i, (berkas, nama, ket) in enumerate(paket):
        x = M + i * (ww + jarak)
        layar(s, os.path.join(ASET, "layar-%s.png" % berkas), x, y, hh, 390, 844)
        tb(s, x, y + hh + 0.16, ww + 0.4, 0.26, nama, size=12.5, tebal=True)
        tb(s, x, y + hh + 0.42, ww + 0.55, 0.24, ket, size=10.5, warna=LEMAH)
    xn = M + 3 * (ww + jarak) + 0.25
    kicker(s, xn, y + 0.10, "Catatan", warna=LEMAH, w=3.2)
    teks(s, xn, y + 0.44, W - M - xn,
         "Peta memakai flutter_map + OpenStreetMap tanpa kunci API berbayar, "
         "dengan atribusi yang selalu terlihat.\n\n"
         "Dukungan dihitung sebagai angka — identitas pendukung tidak pernah "
         "ditampilkan publik.\n\n"
         "Filter kategori memakai chip; penanda memakai warna status yang "
         "selalu berpasangan dengan label.",
         size=12.5, warna=LEMAH, line=1.5)

    # ═══ 10 · Adaptif ════════════════════════════════════════════════════════
    s = slide(prs)
    y0 = kepala(s, 10, "Adaptif · ≥ 840 px", "Satu layar, dua ukuran.",
                "Perbedaan perilaku mengikuti peran, bukan platform: di layar "
                "lebar aplikasi yang sama terasa seperti panel admin.")
    y = y0 + 0.20
    hh = min(3.10, KAKI_Y - 0.80 - y)
    ww = hh * 900 / 660
    total = 2 * ww + 0.75
    x1 = M + (CW - total) / 2
    for i, (berkas, ket) in enumerate([
            ("layar-beranda-expanded.png", "Beranda expanded · dua kolom, ringkasan di kiri"),
            ("layar-detail-expanded.png", "Detail expanded · foto dan status berdampingan")]):
        x = x1 + i * (ww + 0.75)
        layar(s, os.path.join(ASET, berkas), x, y, hh, 900, 660)
        tb(s, x, y + hh + 0.14, ww, 0.24, ket, size=10.5, warna=LEMAH)
    tb(s, M, KAKI_Y - 0.42, CW, 0.26,
       "Di bawah 840 px, tabel admin berubah menjadi daftar kartu dan navigasi "
       "turun ke bawah — tanpa kode layar terpisah.",
       size=12, warna=LEMAH)

    # ═══ 11 · Admin ══════════════════════════════════════════════════════════
    s = slide(prs)
    y0 = kepala(s, 11, "Layar admin · sidebar permanen", "Kerja di layar lebar.",
                "Dasbor, kelola laporan, dan kelola aspirasi. Di layar sempit "
                "tabel berubah menjadi kartu.")
    y = y0 + 0.20
    hh = min(2.95, KAKI_Y - 0.60 - y)
    ww = hh * 1200 / 784
    layar(s, os.path.join(ASET, "layar-dasbor.png"), M, y, hh, 1200, 784)
    tb(s, M, y + hh + 0.12, ww, 0.24, "Dasbor · KPI, grafik kategori, antrean laporan",
       size=10.5, warna=LEMAH)
    xp = M + ww + 0.42
    for i, (berkas, nama) in enumerate([("layar-kelola-laporan.png", "Kelola laporan"),
                                        ("layar-kelola-aspirasi.png", "Kelola aspirasi")]):
        wp = hh * (420 if i == 0 else 460) / 784
        x = xp + (0 if i == 0 else wp + 0.30)
        layar(s, os.path.join(ASET, berkas), x, y, hh,
             420 if i == 0 else 460, 784)
        tb(s, x, y + hh + 0.12, wp + 0.2, 0.24, nama, size=10.5, warna=LEMAH)
    xn = xp + (hh * 420 / 784) + 0.30 + (hh * 460 / 784) + 0.45
    kicker(s, xn, y + 0.05, "Yang dijaga", warna=LEMAH, w=2.4)
    teks(s, xn, y + 0.36, W - M - xn,
         "Nama pelapor tidak ikut dalam respons publik — kolomnya disamarkan "
         "di tabel.\n\n"
         "Tabel di layar sempit berubah menjadi daftar kartu dengan aksi yang "
         "sama.\n\n"
         "Setiap aksi status membuka formulir yang mewajibkan catatan.",
         size=11.5, warna=LEMAH, line=1.45)

    # ═══ 12 · Mode gelap ═════════════════════════════════════════════════════
    s = slide(prs, gelap=True)
    y0 = kepala(s, 12, "Mode gelap", "Bukan tema tempelan.",
                "Seluruh 58 variabel punya nilai Cerah dan Gelap. Setiap halaman "
                "diaudit di kedua mode, bukan hanya dilihat sekali.", gelap=True)
    y = y0 + 0.15
    hh = min(3.30, KAKI_Y - 0.55 - y)
    ww = hh * 390 / 844
    for i, berkas in enumerate(("beranda", "detail", "profil")):
        layar(s, os.path.join(ASET, "layar-%s-gelap.png" % berkas),
              M + i * (ww + 0.28), y, hh, 390, 844)
    xn = M + 3 * ww + 0.56 + 0.35
    kicker(s, xn, y + 0.05, "Yang dijaga saat gelap", DI_TINTA_LEMAH, w=4.2)
    teks(s, xn, y + 0.40, W - M - xn,
         "Teks di atas foto tetap putih di kedua mode, karena scrim selalu "
         "hitam.\n\n"
         "Latar kontrol di atas foto tetap putih, jadi tintanya memakai token "
         "tetap — bukan token yang berbalik.\n\n"
         "Empat cacat mode gelap ditemukan lewat render dan lihat gambar, "
         "bukan lewat audit otomatis.",
         size=12.5, warna=DI_TINTA_LEMAH, line=1.5)

    # ═══ 13 · Arsitektur ═════════════════════════════════════════════════════
    s = slide(prs)
    y0 = kepala(s, 13, "Arsitektur", "Satu aplikasi, satu backend.",
                "Tidak ada server sendiri. Supabase memberi auth, database, "
                "foto, dan realtime dalam satu paket gratis.")
    lapis = [("Tampilan", "Widget · tidak pernah memanggil Supabase"),
             ("State", "Riverpod · Notifier per fitur"),
             ("Repository", "Satu-satunya yang tahu Supabase"),
             ("Layanan", "GPS, kamera, geocoding · per platform"),
             ("Supabase", "Auth · PostgreSQL · Storage · Realtime")]
    y = y0 + 0.18
    n = len(lapis)
    jarak = 0.24
    lw = (CW - (n - 1) * jarak) / n
    kh = 0.50 + max(tinggi_in(ket, 10.5, lw - 0.52, line=1.28)
                    for _, ket in lapis) + 0.20
    for i, (nama, ket) in enumerate(lapis):
        x = M + i * (lw + jarak)
        akhir = i == n - 1
        kotak(s, x, y, lw, kh, isi=TINTA if akhir else KARTU, radius=0.16)
        tb(s, x + 0.26, y + 0.18, lw - 0.5, 0.28, nama, size=14, tebal=True,
           warna=DI_TINTA if akhir else TINTA)
        teks(s, x + 0.26, y + 0.50, lw - 0.52, ket, size=10.5,
             warna=DI_TINTA_LEMAH if akhir else LEMAH, line=1.28)
        if i < n - 1:
            panah(s, x + lw + 0.03, y + 0.55, x + lw + jarak - 0.03, y + 0.55)
    yt = y + kh + 0.46
    kicker(s, M, yt, "Teknologi inti", warna=LEMAH, w=4.0)
    tek = [("Flutter 3.50.2 · Dart 3.14.2", "Satu basis kode, enam target"),
           ("flutter_map + OpenStreetMap", "Peta tanpa kunci API berbayar"),
           ("flutter_riverpod · go_router", "State dan redirect berbasis peran"),
           ("Hive · connectivity_plus", "Draf offline, kirim saat daring")]
    for i, (nama, ket) in enumerate(tek):
        x = M + (i % 2) * 5.85
        yy = yt + 0.36 + (i // 2) * 0.70
        tb(s, x, yy, 5.5, 0.26, nama, size=12.5, tebal=True)
        tb(s, x, yy + 0.26, 5.5, 0.24, ket, size=11, warna=LEMAH)

    # ═══ 14 · Keamanan ═══════════════════════════════════════════════════════
    s = slide(prs)
    y0 = kepala(s, 14, "Keamanan", "Database yang menolak,\nbukan tombol yang disembunyikan.",
                "UI hanya menyembunyikan; Row Level Security yang menentukan. "
                "Setiap aturan diuji langsung ke database, bukan lewat aplikasi.")
    aturan = [("Warga tidak menulis riwayat", "Kalau bisa, warga bisa memalsukan "
                                              "status Selesai."),
              ("Warga tidak mengubah peran", "Peran hanya ditetapkan admin lewat "
                                             "dasbor."),
              ("Status + riwayat satu transaksi", "Mencegah status berubah tanpa "
                                                  "jejak audit.")]
    lw = (CW - 0.34 * 2) / 3
    th = max(tinggi_in(nama, 15.5, lw - 0.8, line=1.18, tebal=True)
             for nama, _ in aturan)
    dh = max(tinggi_in(ket, 12.5, lw - 0.8, line=1.4) for _, ket in aturan)
    hh = 0.42 + th + 0.16 + dh + 0.28
    y = min(y0 + 0.10, 6.06 - hh)
    for i, (nama, ket) in enumerate(aturan):
        x = M + i * (lw + 0.34)
        kotak(s, x, y, lw, hh, isi=KARTU)
        tb(s, x + 0.40, y + 0.34, 0.8, 0.26, "%02d" % (i + 1), size=11.5,
           tebal=True, warna=AKSEN, tracking=1.4)
        tb(s, x + 0.40, y + 0.64, lw - 0.8, th + 0.04, nama, size=15.5, tebal=True,
           tracking=-0.4, line=1.18)
        teks(s, x + 0.40, y + 0.64 + th + 0.14, lw - 0.8, ket, size=12.5,
             warna=LEMAH, line=1.4)
    n1 = ("Kunci service role tidak pernah ada di aplikasi — hanya anon key, "
          "dan RLS yang melindunginya.")
    n2 = ("EXIF foto dihapus saat kompresi: koordinat GPS presisi tinggi akan "
          "membocorkan lokasi pelapor.")
    h1 = tinggi_in(n1, 13.5, CW, line=1.3)
    h2 = tinggi_in(n2, 13.5, CW, line=1.3)
    yn = min(y + hh + 0.40, KAKI_Y - 0.16 - h1 - h2 - 0.14)
    teks(s, M, yn, CW, n1, size=13.5, warna=TINTA)
    teks(s, M, yn + h1 + 0.14, CW, n2, size=13.5, warna=LEMAH)

    # ═══ 15 · Kualitas terukur ═══════════════════════════════════════════════
    s = slide(prs)
    y0 = kepala(s, 15, "Kualitas", "Diukur, bukan diklaim.",
                "Berkas desain dibangun dari skrip Python, lalu diperiksa "
                "perkakas audit di mode Cerah dan Gelap.")
    angka = [("58", "variabel desain", "warna, radius, jarak, ukuran teks"),
             ("2.020", "ikatan token", "0 gagal · seluruh lapisan terikat"),
             ("0", "temuan high", "di kedua mode warna"),
             ("4,5:1", "kontras minimum", "WCAG AA · teks ≥ 12 sp")]
    y = y0 + 0.25
    for i, (nilai, label, ket) in enumerate(angka):
        x = M + i * (CW / 4)
        tb(s, x, y, CW / 4 - 0.4, 0.85, nilai, size=44, tebal=True, tracking=-1.8)
        tb(s, x, y + 0.92, CW / 4 - 0.4, 0.28, label, size=13, tebal=True)
        teks(s, x, y + 1.22, CW / 4 - 0.45, ket, size=11.5, warna=LEMAH, line=1.35)
    yl = y + 1.95
    garis = s.shapes.add_connector(MSO_CONNECTOR.STRAIGHT, Inches(M), Inches(yl),
                                   Inches(W - M), Inches(yl))
    garis.line.color.rgb = GARIS
    garis.line.width = Pt(1)
    skor = [("01 · Fondasi & Token", "92"), ("02 · Komponen", "96"),
            ("03 · Layar Warga", "81"), ("04 · Layar Admin", "96")]
    kicker(s, M, yl + 0.22, "Skor audit per halaman", warna=LEMAH, w=5.0)
    for i, (nama, nilai) in enumerate(skor):
        x = M + i * 2.95
        tb(s, x, yl + 0.56, 2.6, 0.36, nilai, size=20, tebal=True)
        tb(s, x, yl + 0.92, 2.7, 0.26, nama, size=11, warna=LEMAH)
    tb(s, M, KAKI_Y - 0.36, CW, 0.24,
       "Area sentuh 48×48 dp · tidak ada teks di bawah 12 sp · warna status "
       "selalu berlabel teks.", size=11, warna=LEMAH)

    # ═══ 16 · Tahapan ════════════════════════════════════════════════════════
    s = slide(prs)
    y0 = kepala(s, 16, "Rencana kerja", "Enam minggu, satu alur yang utuh.",
                "Akhir minggu keempat adalah batas aman: kalau alur status "
                "belum utuh, semua fitur tambahan dihentikan.")
    minggu = [("1", "Fondasi", "Kebutuhan, sistem desain, Supabase, scaffold 6 platform"),
              ("2", "Akun & navigasi", "Peran, redirect, tiga bentuk tata letak"),
              ("3", "Lapor", "Kamera, GPS, kompresi foto, pin bisa digeser"),
              ("4", "Alur status", "Riwayat, detail, peta, kelola laporan admin"),
              ("5", "Aspirasi & dasbor", "Dukungan, tanggapan, grafik ringkasan"),
              ("6", "Pengujian", "Enam platform, perbaikan, dokumentasi, latihan demo")]
    y = y0 + 0.30
    lw = CW / 6
    for i, (no, nama, ket) in enumerate(minggu):
        x = M + i * lw
        lingk = s.shapes.add_shape(MSO_SHAPE.OVAL, Inches(x), Inches(y),
                                   Inches(0.50), Inches(0.50))
        lingk.fill.solid()
        lingk.fill.fore_color.rgb = TINTA if i < 4 else VARIAN
        lingk.line.fill.background()
        lingk.shadow.inherit = False
        tb(s, x, y + 0.13, 0.50, 0.28, no, size=13, tebal=True,
           warna=DI_TINTA if i < 4 else TINTA, align=PP_ALIGN.CENTER)
        tb(s, x, y + 0.68, lw - 0.30, 0.24, "Minggu " + no, size=11, warna=LEMAH)
        tb(s, x, y + 0.94, lw - 0.26, 0.62, nama, size=14, tebal=True,
           tracking=-0.3, line=1.15)
        teks(s, x, y + 1.62, lw - 0.28, ket, size=11, warna=LEMAH, line=1.35)
        if i < 5:
            panah(s, x + 0.54, y + 0.25, x + lw - 0.10, y + 0.25)
    tb(s, M, KAKI_Y - 0.52, CW, 0.3,
       "Pembagian tiga orang: data & keamanan · UI warga · UI admin & peta. "
       "Setiap orang memegang satu platform tambahan untuk verifikasi.",
       size=12, warna=LEMAH)

    # ═══ 17 · Penutup ════════════════════════════════════════════════════════
    s = slide(prs, gelap=True)
    kicker(s, M, 0.80, "Kriteria selesai", DI_TINTA_LEMAH)
    tb(s, M, 1.16, 7.6, 1.30, "Selesai berarti\nbisa dibuktikan.", size=42,
       tebal=True, warna=DI_TINTA, tracking=-1.5, line=1.06)
    syarat = [("Alur status utuh", "Menunggu → Diverifikasi → Diproses → "
                                   "Selesai, dengan riwayat tercatat."),
              ("Berjalan di enam platform", "Tanpa crash, dengan jalur alternatif "
                                            "untuk fitur yang tidak tersedia."),
              ("RLS diuji ke database", "Bukan hanya lewat UI; warga tidak bisa "
                                        "menulis riwayat atau mengubah peran."),
              ("Sepuluh skenario lulus", "Termasuk izin ditolak, internet mati, "
                                         "dan dukungan ganda.")]
    for i, (nama, ket) in enumerate(syarat):
        x = M + (i % 2) * 3.85
        y = 3.42 + (i // 2) * 1.35
        tb(s, x, y, 0.30, 0.28, "—", size=14, warna=DI_TINTA_LEMAH)
        tb(s, x + 0.34, y - 0.02, 3.2, 0.28, nama, size=14.5, tebal=True,
           warna=DI_TINTA)
        teks(s, x + 0.34, y + 0.28, 3.15, ket, size=11.5, warna=DI_TINTA_LEMAH,
             line=1.38)
    tb(s, M, 6.35, 7.2, 0.3, "ASPIRA · Rancangan v1.0 · Desember 2026", size=11,
       warna=DI_TINTA_LEMAH, tracking=1.2, tebal=True)
    panel = s.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE,
                               Inches(9.30), Inches(0.18),
                               Inches(W - 9.30), Inches(7.14))
    panel.adjustments[0] = 0.09
    panel.fill.solid()
    panel.fill.fore_color.rgb = TINTA
    panel.line.color.rgb = RGBColor(0x2A, 0x32, 0x42)
    panel.line.width = Pt(1)
    panel.shadow.inherit = False
    layar(s, os.path.join(ASET, "layar-beranda-gelap.png"), 9.70, 0.44, 6.62,
          390, 844)

    # ═══ 18 · Kredit ═════════════════════════════════════════════════════════
    # Wajib: foto contoh berlisensi CC BY / CC BY-SA, yang menuntut atribusi.
    s = slide(prs)
    y0 = kepala(s, 18, "Kredit & lisensi", "Foto contoh dan sumbernya.",
                "Enam foto di mockup berasal dari Wikimedia Commons. Atribusi "
                "lengkap ada di desain/aset/KREDIT.md.")
    kredit = [("Jalan berlubang", "Short Neron Pothole", "Infrogmation of New Orleans",
               "CC BY-SA 3.0"),
              ("Lampu jalan", "Lamp post at night", "Ahaiman", "CC BY-SA 4.0"),
              ("Tumpukan sampah", "Commercial waste bins, Lordship Lane",
               "Acabashi", "CC BY-SA 4.0"),
              ("Peta kota", "Bandung, West Java", "Toto Hermanto", "CC BY 3.0"),
              ("Foto pembuka", "Open drainage channel, Brisbane Airport",
               "Kgbo", "CC BY-SA 4.0"),
              ("Foto aspirasi", "Canterbury Shaker Village Meeting House",
               "Ztaked", "CC BY-SA 4.0")]
    lw = (CW - 0.30) / 2
    for i, (pakai, judul, pemilik, lisensi) in enumerate(kredit):
        x = M + (i % 2) * (lw + 0.30)
        y = y0 + 0.10 + (i // 2) * 1.02
        tb(s, x, y, lw, 0.24, pakai.upper(), size=10, tebal=True, warna=LEMAH,
           tracking=1.2)
        tb(s, x, y + 0.26, lw, 0.28, judul, size=14, tebal=True, tracking=-0.3)
        teks(s, x, y + 0.56, lw, "%s · %s" % (pemilik, lisensi), size=12,
             warna=LEMAH, line=1.3)
    yn = y0 + 0.10 + 3 * 1.02 + 0.04
    garis = s.shapes.add_connector(MSO_CONNECTOR.STRAIGHT, Inches(M), Inches(yn),
                                   Inches(M + CW), Inches(yn))
    garis.line.color.rgb = GARIS
    garis.line.width = Pt(1)
    catatan = ("Semua nama warga, alamat, nomor laporan, dan teks di desain "
               "fiktif. Foto hanya contoh — ganti dengan foto asli sebelum "
               "dipakai produksi. Karya turunan CC BY-SA harus tetap berlisensi "
               "CC BY-SA.")
    teks(s, M, yn + 0.22, CW, catatan, size=12.5, warna=LEMAH, line=1.4)

    prs.save(KELUAR)
    print("selesai:", os.path.relpath(KELUAR, AKAR), "·", len(prs.slides._sldIdLst),
          "slide")


if __name__ == "__main__":
    bangun()
