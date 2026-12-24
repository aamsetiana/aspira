#!/usr/bin/env python3
"""Bangun dokumen proyek ASPIRA (PDF, A4) dari RANCANGAN.md + aset desain.

Isi: ringkasan proyek, kemitraan pilot Desa Cantilan (status sementara), model
bisnis, dan diagram alur sistem. Bahasa visual mengikuti sistem desain di
`desain/aspira-ui.figcraft`: monokrom editorial — satu tinta `#101828`,
permukaan abu hangat `#F2F1EF`, kartu putih, radius besar, Inter satu-satunya
huruf, dan warna status hanya pada lencana berlabel.

Tata letak dihitung, bukan ditebak: setiap blok teks dibungkus dan diukur
dengan mesin teks ReportLab memakai metrik Inter asli, jadi tidak ada teks
yang terpotong atau menabrak kaki halaman. Diagram digambar sebagai vektor
(garis, kotak, panah), bukan gambar tempelan.

    python3 dokumen/skrip/buat_dokumen.py
"""
import math
import os

from reportlab.lib.colors import HexColor, Color
from reportlab.lib.enums import TA_CENTER, TA_LEFT, TA_RIGHT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen import canvas
from reportlab.platypus import Paragraph

AKAR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
KELUAR = os.path.join(AKAR, "dokumen", "ASPIRA-dokumen.pdf")
ASET = os.path.join(AKAR, "presentasi", "aset")

HURUF_BERKAS = os.path.expanduser("~/Library/Fonts/Inter.ttc")

# ── token warna (sama dengan desain & presentasi) ────────────────────────────
TINTA = HexColor("#101828")
PERMUKAAN = HexColor("#F2F1EF")
KARTU = HexColor("#FFFFFF")
VARIAN = HexColor("#E7E5E1")
GARIS = HexColor("#DEDCD8")
LEMAH = HexColor("#5E636B")
DI_TINTA = HexColor("#FFFFFF")
DI_TINTA_LEMAH = HexColor("#C9CDD6")
AKSEN = HexColor("#B42318")
HIJAU = HexColor("#146C34")
ORANYE = HexColor("#A94A06")
BIRU = HexColor("#1D4ED8")
ABU = HexColor("#5E636B")

W, H = A4                      # 595,28 × 841,89 pt
M = 54.0                       # margin kiri/kanan
CW = W - 2 * M                 # 487,28 pt lebar isi
ATAS = 58.0                    # jarak atas (top-based)
BAWAH = H - 52.0               # batas bawah isi (top-based)
KAKI = H - 34.0                # garis dasar kaki halaman


def Y(y):
    """Koordinat top-based → koordinat ReportLab (bawah-based)."""
    return H - y


# ── huruf ────────────────────────────────────────────────────────────────────
def _daftar_huruf():
    berkas = HURUF_BERKAS
    if not os.path.exists(berkas):
        raise SystemExit("Font Inter tidak ada di %s" % berkas)
    for nama, indeks in (("Inter", 0), ("Inter-Italic", 3), ("Inter-Medium", 10),
                         ("Inter-SemiBold", 12), ("Inter-Bold", 14),
                         ("Inter-BoldItalic", 15)):
        pdfmetrics.registerFont(TTFont(nama, berkas, subfontIndex=indeks))
    pdfmetrics.registerFontFamily("Inter", normal="Inter", bold="Inter-Bold",
                                  italic="Inter-Italic",
                                  boldItalic="Inter-BoldItalic")


_daftar_huruf()

_STYLE = {}


def par(teks, size=9.6, leading=None, font="Inter", warna=TINTA,
        align=TA_LEFT, tracking=0):
    leading = leading if leading else size * 1.45
    kunci = (size, leading, font, str(warna), align, tracking)
    if kunci not in _STYLE:
        _STYLE[kunci] = ParagraphStyle(
            "p%d" % len(_STYLE), fontName=font, fontSize=size, leading=leading,
            textColor=warna, alignment=align, spaceBefore=0, spaceAfter=0,
            charSpace=tracking)
    return Paragraph(teks, _STYLE[kunci])


def lebar(teks, size, font="Inter", tracking=0):
    return (pdfmetrics.stringWidth(teks, font, size)
            + tracking * max(0, len(teks) - 1))


def tulis_xy(c, x, ybase, teks, font="Inter", size=9.0, tracking=0,
             warna=TINTA, align=TA_LEFT, w=None):
    """Teks satu baris dengan tracking; `ybase` = garis dasar (top-based).

    Jarak huruf (`Tc`) adalah bagian dari *graphics state* PDF, bukan milik
    satu blok teks — kalau tidak direset, semua teks sesudahnya ikut merenggang
    dan tata letak yang sudah diukur jadi salah. Karena itu selalu ditutup
    dengan `0 Tc`.
    """
    if tracking:
        t = c.beginText()
        t.setTextOrigin(x, Y(ybase))
        t.setFont(font, size)
        t.setFillColor(warna)
        t.setCharSpace(tracking)
        t.textOut(teks)
        c.drawText(t)
        c._code.append("0 Tc")
    else:
        c.setFont(font, size)
        c.setFillColor(warna)
        if align == TA_CENTER and w:
            c.drawCentredString(x + w / 2, Y(ybase), teks)
        elif align == TA_RIGHT and w:
            c.drawRightString(x + w, Y(ybase), teks)
        else:
            c.drawString(x, Y(ybase), teks)


def bungkus(teks, size, font, w, tracking=0):
    """Bungkus manual — dipakai untuk judul yang butuh tracking negatif."""
    hasil = []
    for bagian in teks.split("\n"):
        kata = bagian.split()
        if not kata:
            hasil.append("")
            continue
        baris = kata[0]
        for k in kata[1:]:
            coba = baris + " " + k
            if lebar(coba, size, font, tracking) <= w:
                baris = coba
            else:
                hasil.append(baris)
                baris = k
        hasil.append(baris)
    return hasil


def par_at(c, p, x, ytop, w):
    """Gambar paragraf; kembalikan y di bawahnya."""
    _, ph = p.wrap(w, 10000)
    p.drawOn(c, x, Y(ytop + ph))
    return ytop + ph


def tinggi_in_pt(teks, size, w, leading):
    """Tinggi paragraf (pt) setelah dibungkus pada lebar tertentu."""
    p = par(teks, size, leading)
    _, ph = p.wrap(w, 10000)
    return ph


def tulis(c, x, ytop, w, teks, **kw):
    return par_at(c, par(teks, **kw), x, ytop, w)


def judul(c, x, ytop, w, teks, size=25, font="Inter-Bold", warna=TINTA,
          tracking=-0.55, leading=None, align=TA_LEFT):
    leading = leading if leading else size * 1.13
    baris = bungkus(teks, size, font, w, tracking)
    y = ytop
    for b in baris:
        lebar_baris = lebar(b, size, font, tracking)
        xx = x if align == TA_LEFT else (x + (w - lebar_baris) / 2
                                         if align == TA_CENTER
                                         else x + w - lebar_baris)
        tulis_xy(c, xx, y + size * 0.79, b, font, size, tracking, warna)
        y += leading
    return y


def label(c, x, ytop, teks, size=7.4, warna=LEMAH, tracking=1.5,
          font="Inter-SemiBold", align=TA_LEFT, w=None):
    t = teks.upper()
    tw = lebar(t, size, font, tracking)
    xx = x
    if align == TA_CENTER and w:
        xx = x + (w - tw) / 2
    elif align == TA_RIGHT and w:
        xx = x + w - tw
    tulis_xy(c, xx, ytop + size * 0.72, t, font, size, tracking, warna)
    return ytop + size * 1.25


def kotak(c, x, ytop, w, h, isi=KARTU, garis=None, r=9, lw=0.7):
    c.saveState()
    if isi is not None:
        c.setFillColor(isi)
    if garis is not None:
        c.setStrokeColor(garis)
        c.setLineWidth(lw)
    c.roundRect(x, Y(ytop + h), w, h, r,
                stroke=1 if garis is not None else 0,
                fill=1 if isi is not None else 0)
    c.restoreState()


def garis(c, x1, y1, x2, y2, warna=GARIS, tebal=0.7):
    c.saveState()
    c.setStrokeColor(warna)
    c.setLineWidth(tebal)
    c.line(x1, Y(y1), x2, Y(y2))
    c.restoreState()


def panah(c, x1, y1, x2, y2, warna=LEMAH, tebal=0.85, kepala=5.2, putus=False):
    c.saveState()
    c.setStrokeColor(warna)
    c.setFillColor(warna)
    c.setLineWidth(tebal)
    if putus:
        c.setDash(2.2, 2.4)
    sudut = math.atan2(-(y2 - y1), x2 - x1)     # top-based → tanda dibalik
    ujung = kepala * 0.55
    bx = x2 - ujung * math.cos(sudut)
    by = y2 + ujung * math.sin(sudut)
    c.line(x1, Y(y1), bx, Y(by))
    p1 = (x2, Y(y2))
    p2 = (x2 - kepala * math.cos(sudut - 0.40),
          Y(y2) - kepala * math.sin(sudut - 0.40))
    p3 = (x2 - kepala * math.cos(sudut + 0.40),
          Y(y2) - kepala * math.sin(sudut + 0.40))
    jalur = c.beginPath()
    jalur.moveTo(*p1)
    jalur.lineTo(*p2)
    jalur.lineTo(*p3)
    jalur.close()
    c.drawPath(jalur, stroke=0, fill=1)
    c.restoreState()


def lencana(c, x, ytop, teks, warna=LEMAH, isi=None, size=7.2, pad=6.4,
            tinggi=15.0):
    w = lebar(teks, size, "Inter-SemiBold", 0.2) + pad * 2
    if isi is None:
        isi = Color(warna.red, warna.green, warna.blue, alpha=0.10)
    c.saveState()
    c.setFillColor(isi)
    c.roundRect(x, Y(ytop + tinggi), w, tinggi, tinggi / 2, stroke=0, fill=1)
    tulis_xy(c, x + pad, ytop + tinggi / 2 + size * 0.36, teks,
             "Inter-SemiBold", size, 0.2, warna)
    c.restoreState()
    return w


def teks_kotak(c, x, ytop, w, h, teks, size=8.4, leading=None, warna=TINTA,
               align=TA_LEFT, font="Inter"):
    leading = leading if leading else size * 1.34
    p = par(teks, size, leading, font, warna, align)
    _, ph = p.wrap(w, 1000)
    p.drawOn(c, x, Y(ytop + (h + ph) / 2))
    return ph


KOTAK_CENTANG = "\x00"     # penanda: digambar sebagai kotak, bukan huruf


def kotak_centang(c, x, ytop, sisi=7.2, warna=LEMAH):
    c.saveState()
    c.setStrokeColor(warna)
    c.setLineWidth(0.7)
    c.rect(x, Y(ytop + sisi), sisi, sisi, stroke=1, fill=0)
    c.restoreState()


def tabel(c, x, ytop, w, kolom, baris, size=8.6, leading=1.38, pad=6.5,
          kepala_warna=LEMAH):
    """Tabel editorial: hanya garis rambut horizontal, tanpa kotak penuh.

    `kolom` = [(judul, fraksi_lebar), …]. Baris = list of list of str.
    """
    total = sum(f for _, f in kolom)
    lebar_kolom = [w * f / total for _, f in kolom]
    y = ytop
    # kepala
    y += 4
    xx = x
    for (judul_kolom, _), lk in zip(kolom, lebar_kolom):
        label(c, xx, y, judul_kolom, size=7.1, warna=kepala_warna, tracking=1.25)
        xx += lk
    y += 9
    garis(c, x, y, x + w, y, GARIS, 0.7)
    y += pad
    for i, isi_baris in enumerate(baris):
        tinggi_baris = 0
        sel = []
        for nilai, lk in zip(isi_baris, lebar_kolom):
            # Penanda kotak centang tidak dicetak sebagai huruf: Inter tidak
            # punya glyph-nya. Teksnya dipisah, kotaknya digambar sebagai
            # vektor, dan lebar bungkus dikurangi selebar kotak itu.
            kotak = nilai.startswith(KOTAK_CENTANG)
            teks_sel = nilai[len(KOTAK_CENTANG):].lstrip() if kotak else nilai
            p = par(teks_sel, size, size * leading)
            lebar_teks = lk - pad * 0.9 - (12.0 if kotak else 0)
            _, ph = p.wrap(lebar_teks, 1000)
            sel.append((p, ph, kotak))
            tinggi_baris = max(tinggi_baris, ph)
        xx = x
        for (p, ph, kotak), lk in zip(sel, lebar_kolom):
            if kotak:
                kotak_centang(c, xx, y + 1.2, 7.2, LEMAH)
                p.drawOn(c, xx + 12.0, Y(y + ph))
            else:
                p.drawOn(c, xx, Y(y + ph))
            xx += lk
        y += tinggi_baris + pad
        if i < len(baris) - 1:
            garis(c, x, y - pad * 0.55, x + w, y - pad * 0.55, GARIS, 0.45)
    garis(c, x, y - pad * 0.55, x + w, y - pad * 0.55, GARIS, 0.7)
    return y + pad * 0.2


def tinggi_butir(butir, w, size=8.1, leading=11.6, jarak=4.4):
    h = 0.0
    for b in butir:
        p = par(b, size, leading)
        _, ph = p.wrap(w, 1000)
        h += ph + jarak
    return h


def kartu_butir(c, x, ytop, w, judul_kolom, warna, butir, size=8.1,
                leading=11.6, jarak=4.4, isi=KARTU, garis_kotak=None):
    """Kartu berbutir dengan tinggi yang dihitung dari isinya.

    Tinggi kotak tidak pernah ditebak: kalau teksnya berubah, kotaknya ikut
    memanjang, jadi butir terakhir tidak mungkin keluar dari kotak.
    """
    h = 40 + tinggi_butir(butir, w - 40, size, leading, jarak) + 12
    kotak(c, x, ytop, w, h, isi=isi, garis=garis_kotak)
    lencana(c, x + 14, ytop + 13, judul_kolom, warna=warna)
    yy = ytop + 40
    for b in butir:
        c.setFillColor(warna)
        c.circle(x + 17, Y(yy + 3.4), 1.5, stroke=0, fill=1)
        yy = tulis(c, x + 24, yy - 1.2, w - 40, b, size=size, leading=leading,
                   warna=TINTA if garis_kotak is None else LEMAH) + jarak
    return h


def jalur(c, titik, warna=LEMAH, tebal=0.85, putus=False):
    """Garis patah (polyline) dengan kepala panah di titik terakhir."""
    c.saveState()
    c.setStrokeColor(warna)
    c.setFillColor(warna)
    c.setLineWidth(tebal)
    if putus:
        c.setDash(2.2, 2.4)
    for i in range(len(titik) - 1):
        x1, y1 = titik[i]
        x2, y2 = titik[i + 1]
        if i == len(titik) - 2:
            # ruang untuk kepala panah
            sudut = math.atan2(-(y2 - y1), x2 - x1)
            x2 -= 3.0 * math.cos(sudut)
            y2 += 3.0 * math.sin(sudut)
        c.line(x1, Y(y1), x2, Y(y2))
    (xa, ya), (xb, yb) = titik[-2], titik[-1]
    sudut = math.atan2(-(yb - ya), xb - xa)
    kepala = 5.4
    p1 = (xb, Y(yb))
    p2 = (xb - kepala * math.cos(sudut - 0.40), Y(yb) - kepala * math.sin(sudut - 0.40))
    p3 = (xb - kepala * math.cos(sudut + 0.40), Y(yb) - kepala * math.sin(sudut + 0.40))
    jalur_p = c.beginPath()
    jalur_p.moveTo(*p1)
    jalur_p.lineTo(*p2)
    jalur_p.lineTo(*p3)
    jalur_p.close()
    c.drawPath(jalur_p, stroke=0, fill=1)
    c.restoreState()


# ── halaman ──────────────────────────────────────────────────────────────────
def cek_muat(y, nama):
    """Gagal keras kalau isi halaman melewati batas bawah.

    Tanpa ini, halaman yang kelebihan isi cuma "terlihat agak penuh" sampai
    ada yang menabrak kaki halaman — jadi batasnya diuji, bukan ditaksir.
    """
    if y > BAWAH:
        raise SystemExit(
            "isi halaman %s melewati batas: y=%.1f > %.1f (kelebihan %.1f pt)"
            % (nama, y, BAWAH, y - BAWAH))


def halaman(c, nomor, gelap=False, kaki=True):
    if kaki:
        warna = DI_TINTA_LEMAH if gelap else LEMAH
        c.setFont("Inter", 7.4)
        c.setFillColor(warna)
        c.drawString(M, Y(KAKI), "ASPIRA · Dokumen proyek v1.0")
        c.setFont("Inter-SemiBold", 7.4)
        c.drawRightString(W - M, Y(KAKI), "%02d" % nomor)
        garis(c, M, KAKI - 12, W - M, KAKI - 12, GARIS if not gelap else TINTA, 0.5)
    c.showPage()


def kepala(c, no, atas, teks_judul, bawah=None, size=24, w=None):
    # Permukaan halaman diwarnai lebih dulu: kartu putih di atas latar putih
    # tidak terlihat sebagai kartu, dan itu membuat hierarki halaman hilang.
    c.setFillColor(PERMUKAAN)
    c.rect(0, 0, W, H, stroke=0, fill=1)
    w = w or CW
    label(c, M, ATAS, "%s · %s" % (no, atas))
    y = judul(c, M, ATAS + 16, w, teks_judul, size=size)
    y += 6
    if bawah:
        y = tulis(c, M, y, w * 0.93, bawah, size=10.6, leading=15.4, warna=LEMAH)
        y += 4
    return y


# ── isi ──────────────────────────────────────────────────────────────────────
def sampul(c):
    c.setFillColor(TINTA)
    c.rect(0, 0, W, H, stroke=0, fill=1)

    # panel terang menempel tepi kanan: satu layar utuh, bukan potongan acak
    px, pw = 372.0, W - 372.0
    c.setFillColor(PERMUKAAN)
    c.roundRect(px, Y(H - 18), pw, H - 36, 22, stroke=0, fill=1)

    layar = os.path.join(ASET, "layar-beranda.png")
    if os.path.exists(layar):
        iw, ih = 780.0, 1688.0
        lw = 148.0
        lh = lw * ih / iw
        c.drawImage(layar, px + (pw - lw) / 2, Y(H / 2 + lh / 2), lw, lh,
                    mask=None)

    label(c, M, 92, "Dokumen proyek · v1.0 · Desember 2026", warna=DI_TINTA_LEMAH)
    y = judul(c, M, 118, 300, "ASPIRA", size=60, warna=DI_TINTA, tracking=-2.4)
    garis(c, M, y + 8, M + 60, y + 8, DI_TINTA_LEMAH, 1.2)
    y = judul(c, M, y + 30, 290, "Suara warga,\nterjawab.", size=26,
              warna=DI_TINTA, tracking=-0.9)
    tulis(c, M, y + 18, 286,
          "Ringkasan proyek, kemitraan pilot <b>Desa Cantilan</b>, model bisnis, "
          "dan diagram alur sistem — dalam satu dokumen yang bisa dibaca "
          "dalam sepuluh menit.",
          size=10.4, leading=16.2, warna=DI_TINTA_LEMAH)

    # daftar isi ringkas — dokumen 12 halaman harus bisa dilompati.
    # Diletakkan tepat di bawah ringkasan, bukan menempel nama penulis.
    y_toc = 556.0
    garis(c, M, y_toc, M + 286, y_toc, HexColor("#2A3346"), 0.7)
    label(c, M, y_toc + 12, "Isi dokumen", warna=DI_TINTA_LEMAH)
    isi = [("01", "Ringkasan proyek", "02"),
           ("02", "Mitra pilot Desa Cantilan", "03"),
           ("03", "Model bisnis", "04–05"),
           ("04", "Diagram alur sistem", "06–08"),
           ("05", "Keamanan", "09"),
           ("06", "Uji, risiko, aksesibilitas", "10"),
           ("07", "Kriteria selesai", "11"),
           ("08", "Langkah berikutnya & kredit", "12")]
    yy = y_toc + 30
    for no, nama, hal in isi:
        tulis_xy(c, M, yy, no, "Inter-SemiBold", 7.0, 0.6,
                 HexColor("#8A93A5"))
        tulis_xy(c, M + 18, yy, nama, "Inter", 8.4, 0, DI_TINTA_LEMAH)
        tulis_xy(c, M + 286 - lebar(hal, 7.4, "Inter-SemiBold"), yy, hal,
                 "Inter-SemiBold", 7.4, 0, HexColor("#8A93A5"))
        yy += 14.2

    garis(c, M, H - 118, M + 286, H - 118, HexColor("#2A3346"), 0.7)
    label(c, M, H - 106, "Aam Setiana", warna=DI_TINTA)
    tulis(c, M, H - 90, 280,
          "Aplikasi Flutter enam platform untuk melaporkan jalan rusak, lampu "
          "mati, dan sampah — dengan status yang tidak pernah hilang.",
          size=9.0, leading=13.2, warna=DI_TINTA_LEMAH)
    tulis(c, M, H - 50, 280,
          "Diturunkan dari RANCANGAN.md v1.0 dan sistem desain "
          "desain/aspira-ui.figcraft.",
          size=7.4, leading=10.6, warna=HexColor("#8A93A5"))
    c.showPage()


def ringkasan(c):
    y = kepala(
        c, "01", "Ringkasan proyek", "Laporan warga yang tidak hilang\ndi percakapan.",
        "ASPIRA adalah aplikasi Flutter tempat warga melaporkan jalan rusak, "
        "lampu mati, dan sampah dengan foto serta titik GPS, lalu memantau "
        "penanganannya. Warga juga menyampaikan aspirasi dan mendukung usulan "
        "warga lain.")

    # masalah
    y += 16
    label(c, M, y, "Masalah yang dijawab")
    y += 14
    masalah = [
        ("Tercecer", "Laporan tenggelam di antara pesan obrolan. Tidak ada "
                     "daftar yang bisa ditelusuri atau dihitung."),
        ("Lokasi kabur", "Patokan lisan tidak cukup untuk mengirim petugas ke "
                         "titik yang tepat."),
        ("Tanpa tindak lanjut", "Pelapor tidak pernah tahu apakah laporannya "
                                "diproses, ditolak, atau diabaikan."),
    ]
    lw = (CW - 2 * 12) / 3
    tinggi_masalah = 52 + max(tinggi_in_pt(ket, 7.9, lw - 26, 11.4)
                              for _, ket in masalah)
    for i, (nama, ket) in enumerate(masalah):
        x = M + i * (lw + 12)
        kotak(c, x, y, lw, tinggi_masalah, isi=KARTU)
        label(c, x + 14, y + 14, "0%d" % (i + 1), size=7.2, warna=LEMAH)
        tulis(c, x + 14, y + 30, lw - 28, nama, size=11.4,
              font="Inter-SemiBold", tracking=-0.15)
        tulis(c, x + 14, y + 48, lw - 26, ket, size=7.9, leading=11.4,
              warna=LEMAH)
    y += tinggi_masalah + 18

    # prinsip
    label(c, M, y, "Tiga prinsip yang menentukan setiap layar")
    y += 14
    y = tabel(c, M, y, CW, [("Prinsip", 1.0), ("Arti", 2.5),
                            ("Konsekuensi desain", 3.4)], [
        ["<b>Cepat</b>", "Satu laporan selesai dalam alur singkat: foto → "
                         "lokasi otomatis → kategori → kirim.",
         "Formulir bertahap, maksimal empat langkah; tidak ada isian wajib "
         "yang bisa diisi otomatis."],
        ["<b>Transparan</b>", "Setiap laporan punya status, riwayat, dan bukti "
                              "penyelesaian.",
         "`status_history` bersifat <i>append-only</i>; foto hasil wajib "
         "sebelum status Selesai."],
        ["<b>Partisipatif</b>", "Warga mendukung laporan yang sama agar "
                                "prioritas terlihat dan duplikat berkurang.",
         "Deteksi laporan serupa radius 50 m sebelum kirim; satu akun satu "
         "dukungan."],
    ])
    y += 15

    # fakta kunci
    label(c, M, y, "Fakta kunci")
    y += 15
    fakta = [("6", "target platform"), ("2", "peran: warga, admin"),
             ("5", "status laporan"), ("3", "kategori laporan"),
             ("50 m", "radius laporan serupa"), ("≤3", "foto per laporan")]
    fw = (CW - 5 * 8) / 6
    for i, (angka, ket) in enumerate(fakta):
        x = M + i * (fw + 8)
        kotak(c, x, y, fw, 48, isi=VARIAN, r=7)
        tulis(c, x + 10, y + 10, fw - 16, angka, size=15,
              font="Inter-Bold", tracking=-0.4)
        tulis(c, x + 10, y + 30, fw - 14, ket, size=7.1, leading=9.6,
              warna=LEMAH)
    y += 48 + 17

    # kesiapan
    label(c, M, y, "Kesiapan per Desember 2026")
    y += 14
    kol = (CW - 14) / 2
    sudah = [
        "Rancangan v1.0: konsep, arsitektur, matriks enam platform.",
        "Skema database + RLS, <b>34 uji SQL lulus</b>.",
        "Scaffold enam platform; empat terbukti lewat CI.",
        "Sistem desain: 4 halaman, 58 variabel, dua mode warna.",
        "Presentasi 18 slide dan dokumen ini."]
    belum = [
        "Fitur aplikasi: UI, alur, integrasi Supabase.",
        "Koneksi ke backend sungguhan (baru skema).",
        "Uji lapangan dan data warga nyata.",
        "Kesepakatan tertulis dengan desa mitra.",
        "Anggaran operasional setelah masa pilot."]
    h1 = kartu_butir(c, M, y, kol, "Sudah ada", HIJAU, sudah, size=8.2,
                     leading=11.8, jarak=4.6)
    h2 = kartu_butir(c, M + kol + 14, y, kol, "Belum ada", AKSEN, belum,
                     size=8.2, leading=11.8, jarak=4.6, isi=None,
                     garis_kotak=GARIS)
    y += max(h1, h2) + 18

    kotak(c, M, y, CW, 40, isi=TINTA, r=8)
    tulis(c, M + 16, y + 11, CW - 32,
          "<b>Bukan untuk keadaan darurat.</b> Kalimat ini wajib tampil di "
          "layar Beranda dan di formulir lapor: ASPIRA bukan kanal darurat, "
          "dan tidak terhubung ke layanan pemerintah mana pun.",
          size=8.6, leading=12.4, warna=DI_TINTA)
    halaman(c, 2)
    return y + 40


def kemitraan(c):
    y = kepala(
        c, "02", "Mitra pilot", "Desa Cantilan,\nmitra sementara.",
        "Desa Cantilan dipakai sebagai satu wilayah simulasi: batas koordinat, "
        "satu atau dua admin desa, dan warga yang dilayani. Kemitraan ini "
        "berstatus <b>sementara</b> — belum ada perjanjian tertulis, dan "
        "seluruh angka di halaman ini adalah usulan yang menunggu konfirmasi.")

    y += 4
    lencana(c, M, y, "Status: sementara · belum ada perjanjian tertulis",
            warna=ORANYE)
    y += 26

    label(c, M, y, "Pembagian peran yang diusulkan")
    y += 14
    y = tabel(c, M, y, CW, [("Pihak", 1.15), ("Yang disediakan", 2.15),
                            ("Bentuk konkret", 3.3)], [
        ["<b>Desa Cantilan</b>",
         "Tuan rumah wilayah dan penerima laporan.",
         "Menunjuk 1–2 admin/petugas, menetapkan kotak batas koordinat desa, "
         "menyosialisasikan ke RW/RT, dan menindaklanjuti laporan sesuai "
         "kewenangan desa."],
        ["<b>Tim ASPIRA</b>",
         "Aplikasi, pendampingan, dan bukti dampak.",
         "Menyiapkan aplikasi enam platform, melatih admin (2 sesi), "
         "mendampingi minggu pertama, dan menyusun laporan ringkas bulanan."],
        ["<b>Warga</b>",
         "Mata dan telinga di lapangan.",
         "Melapor dengan foto dan titik GPS, mendukung laporan tetangga, dan "
         "memantau status lewat garis waktu."],
    ])
    y += 22

    # pasti vs asumsi
    label(c, M, y, "Yang sudah pasti dan yang masih asumsi")
    y += 14
    kol = (CW - 14) / 2
    tinggi_kartu = 0.0
    pasti = [
        "Wilayah layanan adalah <b>satu desa</b>, bukan seluruh kecamatan.",
        "Admin desa memakai panel web/desktop; warga memakai ponsel.",
        "Identitas pelapor tidak tampil di peta dan daftar publik.",
        "Foto yang diunggah tidak menyimpan metadata EXIF lokasi.",
        "Tidak ada integrasi API ke sistem pemerintah mana pun.",
    ]
    asumsi = [
        "Nama <b>Desa Cantilan</b> dan batas koordinatnya belum diverifikasi "
        "ke sumber resmi.",
        "Jumlah admin desa (1–2 orang) dan kewenangannya.",
        "Kanal sosialisasi: musyawarah desa, grup RW, atau poster balai desa.",
        "Dasar penunjukan: surat tugas kepala desa atau kesepakatan kerja.",
        "Siapa yang membiayai operasional setelah masa pilot berakhir.",
    ]
    for i, (judul_kolom, warna, butir) in enumerate([
            ("Sudah pasti", HIJAU, pasti), ("Asumsi — perlu konfirmasi", ORANYE, asumsi)]):
        x = M + i * (kol + 14)
        h = kartu_butir(c, x, y, kol, judul_kolom, warna, butir, size=8.1,
                        leading=11.6, jarak=4.4,
                        isi=KARTU if i == 0 else None,
                        garis_kotak=None if i == 0 else GARIS)
        tinggi_kartu = max(tinggi_kartu, h) if i else h
    y += tinggi_kartu + 16

    label(c, M, y, "Batas wilayah adalah satu baris kode")
    y += 14
    y = tulis(c, M, y, CW * 0.94,
              "Validasi pin memakai fungsi <font name='Inter-Medium'>aspira_area_bounds()</font> "
              "di database. Untuk Cantilan, kotak koordinat itu harus diukur "
              "dan ditetapkan lebih dulu; koordinat di luar kotak ditolak, jadi "
              "laporan tidak bisa masuk dari desa lain. Mengganti wilayah cukup "
              "mengubah empat angka di satu tempat — tidak ada kode aplikasi "
              "yang perlu disentuh.",
              size=9.4, leading=14.0)
    y += 16

    label(c, M, y, "Perlu dikonfirmasi sebelum minggu pertama")
    y += 13
    konfirmasi = [
        "Batas koordinat Desa Cantilan (empat angka: lat/lng minimum dan maksimum).",
        "Nama dan kontak admin desa yang akan memegang panel.",
        "Alur penindaklanjutan: siapa mengubah status, dan atas dasar apa.",
        "Domain web untuk demo dan alamat surel resmi desa.",
        "Bentuk kesepakatan: surat tugas, MoU ringkas, atau kerja sama pilot."]
    # Dua kolom: 01–03 di kiri, 04–05 di kanan — supaya tidak menabrak kaki.
    kol_k = (CW - 18) / 2
    y_awal = y
    bawah = y_awal
    for kol_i, mulai in ((0, 0), (1, 3)):
        yy = y_awal
        x = M + kol_i * (kol_k + 18)
        for j, b in enumerate(konfirmasi[mulai:mulai + 3]):
            c.setFillColor(TINTA)
            c.setFont("Inter-SemiBold", 8.4)
            c.drawString(x, Y(yy + 8), "%02d" % (mulai + j + 1))
            yy = tulis(c, x + 20, yy, kol_k - 22, b, size=8.6,
                       leading=12.2) + 4.0
        bawah = max(bawah, yy)
    y = bawah - 2
    halaman(c, 3)
    return y


def bisnis(c):
    y = kepala(
        c, "03", "Model bisnis", "Biaya nyaris nol di awal,\nnilainya di kepercayaan.",
        "ASPIRA tidak menjual lisensi perangkat lunak. Yang ditawarkan adalah "
        "layanan pelaporan yang bisa dipertanggungjawabkan: status yang "
        "tercatat, riwayat yang tidak bisa diubah, dan bukti penyelesaian.")

    y += 10
    label(c, M, y, "Siapa yang dilayani dan siapa yang membayar")
    y += 14
    y = tabel(c, M, y, CW, [("Pihak", 1.25), ("Yang didapat", 3.1),
                            ("Membayar", 1.35)], [
        ["<b>Warga</b>", "Melapor, memantau status, mendukung usulan. Tanpa "
                         "iklan dan tanpa biaya.", "Tidak"],
        ["<b>Desa pilot</b>", "Panel admin, dasbor ringkasan, pelatihan, dan "
                              "pendampingan selama pilot.", "Tidak (pilot)"],
        ["<b>Kecamatan / dinas</b>", "Dasbor agregat lintas desa, perbandingan "
                                     "kategori, dan rekap bulanan.",
         "Berbayar — <i>asumsi</i>"],
        ["<b>Kampus / CSR</b>", "Bukti dampak terukur dan laporan penggunaan "
                                "dana untuk program pengabdian.",
         "Pendana — <i>asumsi</i>"],
    ])
    y += 20

    label(c, M, y, "Struktur biaya")
    y += 14
    y = tabel(c, M, y, CW, [("Komponen", 1.6), ("Sekarang", 1.9),
                            ("Saat melewati batas", 2.6)], [
        ["Supabase — database 500 MB, storage 1 GB, auth, realtime",
         "Rp0 (paket gratis)", "±US$25/bulan (Pro) setelah ±800 laporan aktif"],
        ["OpenStreetMap — ubin peta",
         "Rp0", "Tetap gratis, dengan syarat atribusi dan <i>user agent</i>"],
        ["Firebase Cloud Messaging — notifikasi",
         "Rp0", "Rp0 (fitur tambahan, bukan ketergantungan)"],
        ["Flutter dan seluruh paket",
         "Rp0, open source", "Rp0"],
        ["Pendampingan, pelatihan, dan dukungan admin",
         "Jam kerja tim", "Bertambah sebanding jumlah desa"],
    ])
    y += 22

    # kapasitas
    label(c, M, y, "Kapasitas paket gratis")
    y += 15
    y = tulis(c, M, y, CW * 0.94,
              "1 GB storage ÷ 300 KB per foto ≈ <b>3.000 foto</b> ≈ <b>800–1.000 "
              "laporan</b> bila foto hasil admin ikut dihitung. Database 500 MB "
              "jauh lebih dari cukup, karena isinya teks.",
              size=9.4, leading=14) + 18

    kotak(c, M, y, CW, 46, isi=KARTU, garis=GARIS, r=8)
    tulis(c, M + 16, y + 10, CW - 32,
          "<b>Catatan jujur:</b> kuota ini cukup untuk demo dan satu desa. "
          "Untuk produksi lintas kecamatan, biaya hosting bukan lagi nol dan "
          "harus masuk anggaran — bukan hal yang bisa disembunyikan di "
          "presentasi.",
          size=8.5, leading=12.2)
    y += 46 + 22

    # alur uang: rantai pendek, bukan empat kartu — cukup satu baris
    label(c, M, y, "Alur uang yang diusulkan")
    y += 13
    rantai = ["APBDes / hibah / program", "Hosting + pendampingan",
              "Tim ASPIRA", "Warga: gratis, tanpa iklan"]
    x = M
    for i, r in enumerate(rantai):
        w_r = lebar(r, 7.8, "Inter-SemiBold") + 20
        kotak(c, x, y, w_r, 22, isi=VARIAN if i < 3 else TINTA, r=11)
        tulis_xy(c, x + 10, y + 14.6, r, "Inter-SemiBold", 7.8, 0,
                 TINTA if i < 3 else DI_TINTA)
        x += w_r
        if i < 3:
            panah(c, x + 3, y + 11, x + 13, y + 11, LEMAH, 0.8)
            x += 16
    y += 22 + 14
    y = tulis(c, M, y, CW * 0.94,
              "Warga tidak pernah membayar, dan tidak ada iklan. Bila ada pihak "
              "yang menawarkan biaya untuk menaikkan prioritas laporan, itu "
              "bertentangan dengan prinsip transparan — dan harus ditolak.",
              size=8.6, leading=12.4, warna=LEMAH)
    halaman(c, 4)
    return y


def bisnis2(c):
    y = kepala(c, "03", "Model bisnis · lanjutan",
               "Tiga jalur pendanaan,\nsatu syarat: jangan menjanjikan lebih.",
               size=22)

    y += 12
    jalur = [
        ("A", "APBDes / hibah desa",
         "Desa membayar biaya operasional tahunan yang kecil — hosting, "
         "pendampingan, dan pelatihan admin baru.",
         "Paling realistis untuk satu desa. Nilainya kecil, jadi harus "
         "dibungkus sebagai program, bukan langganan perangkat lunak."),
        ("B", "Langganan kecamatan / dinas",
         "Satu kontrak untuk banyak desa, dengan dasbor agregat dan rekap "
         "bulanan sebagai nilai tambah.",
         "Butuh bukti dari pilot lebih dulu. Tanpa data satu desa yang "
         "berjalan, tidak ada dasar untuk menawarkan lintas desa."),
        ("C", "Jasa pendampingan & pelatihan",
         "Pelatihan admin, penyusunan SOP pelaporan, dan pendampingan "
         "musyawarah desa.",
         "Pendapatan paling cepat terealisasi karena tidak bergantung pada "
         "anggaran teknologi."),
    ]
    lw = (CW - 2 * 11) / 3
    hh = 186
    for i, (kode, nama, isi, catatan) in enumerate(jalur):
        x = M + i * (lw + 11)
        kotak(c, x, y, lw, hh, isi=KARTU)
        label(c, x + 14, y + 13, "Jalur " + kode, size=7.0, warna=LEMAH)
        tulis(c, x + 14, y + 26, lw - 26, nama, size=11.6,
              font="Inter-SemiBold", tracking=-0.2, leading=14.4)
        yy = tulis(c, x + 14, y + 64, lw - 26, isi, size=8.1, leading=11.8,
                   warna=TINTA)
        garis(c, x + 14, y + hh - 56, x + lw - 14, y + hh - 56, GARIS, 0.5)
        tulis(c, x + 14, y + hh - 46, lw - 26, catatan, size=7.5, leading=10.4,
              warna=LEMAH)
    y += hh + 16
    lencana(c, M, y, "Ketiga jalur adalah asumsi — belum ada yang divalidasi",
            warna=ORANYE)
    y += 32

    label(c, M, y, "Risiko bisnis dan penanganannya")
    y += 14
    y = tabel(c, M, y, CW, [("Risiko", 1.5), ("Akibat", 2.0),
                            ("Penanganan", 3.2)], [
        ["Ketergantungan hibah", "Pilot berhenti saat dana habis.",
         "Biaya marginal mendekati nol, jadi desa bisa melanjutkan sendiri; "
         "yang dibeli adalah pendampingan, bukan server."],
        ["Adopsi warga rendah", "Data sedikit, prioritas tidak terlihat.",
         "Sosialisasi lewat RW/RT, satu laporan contoh diproses terbuka, dan "
         "garis waktu yang bisa dilihat siapa pun."],
        ["Beban admin desa", "Laporan menumpuk, status basi.",
         "Kuota 5 laporan/jam per akun, deteksi duplikat radius 50 m, dan "
         "dasbor yang menampilkan laporan terlama menunggu."],
        ["Kuota Supabase", "Proyek dijeda setelah seminggu minim aktivitas.",
         "Aktifkan kembali sebelum demo, siapkan proyek cadangan, dan "
         "rencanakan pindah ke paket Pro saat laporan menembus ±800."],
    ])
    y += 20

    label(c, M, y, "Yang tidak dijanjikan")
    y += 13
    tidak = [
        "Integrasi SIPD, e-office, atau API pemerintah mana pun.",
        "Kanal darurat — tidak ada nomor darurat, tidak ada SLA respons.",
        "Chat warga–petugas, moderasi komentar, atau pelaporan anonim.",
        "Jaminan bahwa setiap laporan akan dikerjakan; ASPIRA mencatat dan "
        "menampilkan, keputusan tetap di desa.",
    ]
    for b in tidak:
        c.setFillColor(AKSEN)
        c.circle(M + 3, Y(y + 4), 1.6, stroke=0, fill=1)
        y = tulis(c, M + 12, y - 1, CW - 16, b, size=9.0, leading=13.2) + 5
    y += 22

    label(c, M, y, "Urutan membuktikan model bisnis")
    y += 14
    bukti = [("Pilot berjalan", "Satu desa memakai ASPIRA minimal empat minggu "
                                "dengan data nyata dan admin yang aktif."),
             ("Bukti dampak", "Angka median waktu tindakan dan proporsi laporan "
                              "yang selesai bisa ditunjukkan ke pihak lain."),
             ("Baru ditawarkan", "Kontrak kecamatan atau dinas diajukan setelah "
                                 "dua hal di atas ada — bukan sebelumnya.")]
    lw3 = (CW - 2 * 12) / 3
    for i, (nama, isi) in enumerate(bukti):
        x = M + i * (lw3 + 12)
        kotak(c, x, y, lw3, 76, isi=KARTU if i == 0 else None,
              garis=None if i == 0 else GARIS, r=8)
        label(c, x + 14, y + 12, "Langkah 0%d" % (i + 1), size=6.8, warna=LEMAH)
        tulis(c, x + 14, y + 26, lw3 - 26, nama, size=10.2,
              font="Inter-SemiBold", tracking=-0.15)
        tulis(c, x + 14, y + 42, lw3 - 26, isi, size=7.6, leading=10.6,
              warna=LEMAH)
    y += 76
    halaman(c, 5)
    return y


def diagram_arsitektur(c):
    y = kepala(
        c, "04", "Diagram alur sistem", "Dari foto warga sampai\nstatus selesai.",
        "Satu basis kode Flutter, satu backend Supabase. Tidak ada server "
        "aplikasi sendiri: autentikasi, data, foto, dan pembaruan status "
        "ditangani Supabase, dan database — bukan antarmuka — yang menolak "
        "tindakan yang tidak sah.")

    y += 18
    label(c, M, y, "Arsitektur sistem")
    y += 16

    # geometri kolom
    x0 = M
    kol = [("Klien", 84), ("Aplikasi Flutter", 116), ("Supabase", 148),
           ("Layanan luar", 96)]
    celah = 13.5
    xs, xk = [], x0
    for _, lk in kol:
        xs.append((xk, lk))
        xk += lk + celah

    atas = y
    tinggi = 268

    # kolom 1 — klien
    klien = [("Android · iOS", "warga"), ("Web", "admin + warga"),
             ("Windows · macOS\n· Linux", "admin")]
    cy = atas
    for nama, peran in klien:
        kotak(c, xs[0][0], cy, kol[0][1], 58, isi=KARTU, garis=GARIS, r=8)
        teks_kotak(c, xs[0][0] + 8, cy + 6, kol[0][1] - 16, 32, nama,
                   size=8.2, font="Inter-SemiBold", align=TA_CENTER)
        teks_kotak(c, xs[0][0] + 6, cy + 36, kol[0][1] - 12, 16, peran,
                   size=6.8, warna=LEMAH, align=TA_CENTER)
        cy += 70

    # kolom 2 — Flutter
    kotak(c, xs[1][0], atas, kol[1][1], tinggi - 20, isi=TINTA, r=11)
    label(c, xs[1][0] + 12, atas + 12, "Satu basis kode", warna=DI_TINTA_LEMAH,
          size=6.6)
    tulis(c, xs[1][0] + 12, atas + 24, kol[1][1] - 24, "Aplikasi\nFlutter",
          size=12.4, font="Inter-Bold", warna=DI_TINTA, leading=14.6,
          tracking=-0.3)
    lapis = ["Tampilan (UI)", "State · Riverpod", "Repository",
             "Layanan: GPS,\nkamera, kompresi"]
    ly = atas + 78
    for lap in lapis:
        kotak(c, xs[1][0] + 10, ly, kol[1][1] - 20, 36,
              isi=HexColor("#1B2436"), r=6)
        teks_kotak(c, xs[1][0] + 18, ly, kol[1][1] - 36, 36, lap, size=7.4,
                   warna=DI_TINTA_LEMAH)
        ly += 43

    # kolom 3 — Supabase
    kotak(c, xs[2][0], atas, kol[2][1], tinggi - 20, isi=KARTU, garis=GARIS, r=11)
    label(c, xs[2][0] + 12, atas + 12, "Backend", size=6.6)
    tulis(c, xs[2][0] + 12, atas + 24, kol[2][1] - 24, "Supabase",
          size=12.4, font="Inter-Bold", tracking=-0.3)
    isi_sb = [("Auth", "akun & peran"),
              ("PostgreSQL", "8 tabel + RLS"),
              ("Storage", "foto laporan"),
              ("Realtime", "perubahan status"),
              ("Edge Functions", "geocoding, push")]
    sy = atas + 56
    for nama, ket in isi_sb:
        garis(c, xs[2][0] + 12, sy - 4, xs[2][0] + kol[2][1] - 12, sy - 4,
              GARIS, 0.45)
        tulis(c, xs[2][0] + 12, sy + 1, 78, nama, size=8.4,
              font="Inter-SemiBold")
        tulis(c, xs[2][0] + 88, sy + 2.5, kol[2][1] - 100, ket, size=7.1,
              warna=LEMAH)
        sy += 38

    # kolom 4 — layanan luar
    luar = [("OpenStreetMap", "ubin peta · atribusi wajib"),
            ("Firebase Cloud\nMessaging", "push (fitur tambahan)")]
    ly = atas
    for nama, ket in luar:
        kotak(c, xs[3][0], ly, kol[3][1], 66, isi=VARIAN, r=8)
        teks_kotak(c, xs[3][0] + 9, ly + 9, kol[3][1] - 18, 26, nama, size=7.9,
                   font="Inter-SemiBold", align=TA_CENTER)
        teks_kotak(c, xs[3][0] + 7, ly + 38, kol[3][1] - 14, 22, ket, size=6.6,
                   warna=LEMAH, align=TA_CENTER)
        ly += 78

    # panah antar kolom: dari kartu tengah kolom klien, bukan dari udara
    for i in range(2):
        xa = xs[i][0] + kol[i][1]
        xb = xs[i + 1][0]
        ya = atas + 99
        panah(c, xa + 2, ya - 6, xb - 2, ya - 6, LEMAH, 1.0)
        panah(c, xb - 2, ya + 8, xa + 2, ya + 8, LEMAH, 1.0, putus=True)
    tulis(c, M, atas + tinggi + 2, CW,
          "Warga &amp; admin &rarr; aplikasi Flutter &rarr; Supabase (HTTPS · JSON, "
          "klien hanya memegang <i>anon key</i>) &rarr; layanan luar. Garis putus-putus "
          "adalah arah balik: pembaruan status dan ubin peta.",
          size=7.4, leading=10.4, warna=LEMAH)

    # panah supabase → layanan luar (sejajar dengan pusat kartu tujuan)
    for ly_tujuan in (atas + 33, atas + 111):
        panah(c, xs[2][0] + kol[2][1] + 2, ly_tujuan, xs[3][0] - 2, ly_tujuan,
              LEMAH, 0.9)

    y = atas + tinggi + 22
    garis(c, M, y, W - M, y, GARIS, 0.6)
    y += 16

    # tiga catatan
    catatan = [
        ("Database yang menolak",
         "UI hanya menyembunyikan tombol. RLS dan trigger di PostgreSQL yang "
         "menegakkan peran, transisi status, dan foto hasil."),
        ("Rahasia tidak di klien",
         "Hanya <i>anon key</i> yang ada di aplikasi — memang dirancang publik. "
         "<i>Service role</i> tidak pernah keluar dari dasbor Supabase."),
        ("Atribusi peta",
         "Ubin OpenStreetMap wajib menampilkan “© OpenStreetMap contributors” "
         "dan mengisi <i>user agent</i>; melanggar berarti peta mati."),
    ]
    lw = (CW - 2 * 13) / 3
    for i, (nama, isi) in enumerate(catatan):
        x = M + i * (lw + 13)
        tulis(c, x, y, lw, nama, size=8.8, font="Inter-SemiBold",
              tracking=-0.1)
        tulis(c, x, y + 14, lw, isi, size=7.8, leading=11.2, warna=LEMAH)
    y += 76

    # ── rancangan data ringkas ───────────────────────────────────────────────
    label(c, M, y, "Delapan tabel, satu aturan: riwayat tidak bisa diubah")
    y += 13
    y = tabel(c, M, y, CW, [("Tabel", 1.15), ("Isi", 2.35),
                            ("Aturan yang dijaga database", 3.1)], [
        ["profiles", "Akun + peran (<i>warga</i>/<i>admin</i>)",
         "Peran hanya bisa diubah admin; pendaftaran selalu warga."],
        ["reports", "Laporan: kategori, koordinat, status",
         "Status awal Menunggu; transisi dijaga trigger."],
        ["report_photos", "Foto bukti dan foto hasil",
         "Maks. 3 bukti + 2 hasil; Selesai wajib punya foto hasil."],
        ["status_history", "Jejak setiap transisi status",
         "<b>Append-only</b> — warga tidak boleh menulis sama sekali."],
        ["report_supports", "Dukungan warga atas laporan",
         "Unik per (warga, laporan) — satu akun satu dukungan."],
        ["aspirations", "Usulan warga + tanggapan resmi",
         "Warga hanya bisa menyunting selama status Ditinjau."],
        ["aspiration_supports", "Dukungan warga atas aspirasi",
         "Unik per pasangan; identitas pendukung tidak publik."],
        ["profiles · auth", "Sesi dan token",
         "Kunci <i>service role</i> tidak pernah ada di klien."],
    ], size=8.0, leading=1.34, pad=5.2)
    halaman(c, 6)
    return y


def diagram_alur(c):
    y = kepala(c, "04", "Diagram alur sistem · lanjutan",
               "Satu laporan, delapan langkah.", size=23)

    y += 14
    langkah = [
        ("Warga mengirim", "Foto, pin lokasi, kategori, deskripsi singkat."),
        ("Foto dikompres", "Target ≤300 KB, EXIF lokasi dihapus."),
        ("Unggah ke Storage", "Bucket <font name='Inter-Medium'>report-photos</font>, "
                              "jalur <font name='Inter-Medium'>&lt;report_id&gt;/&lt;uuid&gt;.jpg</font>."),
        ("Baris laporan dibuat", "Status awal <b>Menunggu</b>; dukungan dan "
                                 "riwayat siap."),
        ("Admin melihat", "Realtime + dasbor; laporan terlama menunggu di atas."),
        ("Status diubah lewat RPC", "Satu transaksi: ubah status + tulis riwayat."),
        ("Riwayat bertambah", "<font name='Inter-Medium'>status_history</font> "
                              "hanya bisa ditambah, tidak diubah."),
        ("Warga melihat", "Garis waktu yang sama dengan yang dilihat admin."),
    ]
    bw, bh, gap = 108.0, 62.0, 18.0
    baris_y = [y, y + bh + 46]
    for i, (nama, isi) in enumerate(langkah):
        baris = 0 if i < 4 else 1
        kol = i if i < 4 else 7 - i
        x = M + kol * (bw + gap)
        yy = baris_y[baris]
        kotak(c, x, yy, bw, bh, isi=KARTU if baris == 0 else VARIAN,
              garis=None, r=8)
        c.setFillColor(TINTA if baris == 0 else LEMAH)
        c.setFont("Inter-Bold", 8.4)
        c.drawString(x + 10, Y(yy + 15), "%02d" % (i + 1))
        teks_kotak(c, x + 10, yy + 20, bw - 18, 16, nama, size=8.0,
                   font="Inter-SemiBold")
        teks_kotak(c, x + 10, yy + 35, bw - 18, 24, isi, size=6.6,
                   warna=LEMAH, leading=8.6)

    # panah baris atas (kiri → kanan)
    for i in range(3):
        xa = M + i * (bw + gap) + bw
        panah(c, xa + 1, baris_y[0] + bh / 2, xa + gap - 1, baris_y[0] + bh / 2,
              LEMAH, 0.9)
    # turun di ujung kanan
    xr = M + 3 * (bw + gap) + bw / 2
    panah(c, xr, baris_y[0] + bh + 1, xr, baris_y[1] - 1, LEMAH, 0.9)
    # panah baris bawah (kanan → kiri)
    for i in range(4, 8):
        kol = i if i < 4 else 7 - i
        if kol == 0:
            continue
        xa = M + kol * (bw + gap)
        panah(c, xa - 1, baris_y[1] + bh / 2, xa - gap + 1,
              baris_y[1] + bh / 2, LEMAH, 0.9)
    label(c, M, baris_y[1] + bh + 10, "Arah panah baris kedua: kanan → kiri",
          size=6.6)

    y = baris_y[1] + bh + 34

    # diagram status — kotak di satu baris, cabang tolak di bawah kiri
    label(c, M, y, "Alur status laporan")
    y += 16
    kartu_h = 196
    kotak(c, M, y, CW, kartu_h, isi=KARTU, r=10)
    bw2, bh2, jeda = 84.0, 30.0, 34.0
    bx = M + 24
    baris1 = y + 40
    pos = {"menunggu": (bx, baris1),
           "diverifikasi": (bx + (bw2 + jeda), baris1),
           "diproses": (bx + 2 * (bw2 + jeda), baris1),
           "selesai": (bx + 3 * (bw2 + jeda), baris1),
           "ditolak": (bx, y + 124)}
    warna_status = {"menunggu": ABU, "diverifikasi": BIRU, "diproses": ORANYE,
                    "selesai": HIJAU, "ditolak": AKSEN}
    for nama, (px, py) in pos.items():
        w_ = warna_status[nama]
        c.saveState()
        c.setFillColor(Color(w_.red, w_.green, w_.blue, alpha=0.10))
        c.roundRect(px, Y(py + bh2), bw2, bh2, 7, stroke=0, fill=1)
        c.setStrokeColor(Color(w_.red, w_.green, w_.blue, alpha=0.45))
        c.setLineWidth(0.7)
        c.roundRect(px, Y(py + bh2), bw2, bh2, 7, stroke=1, fill=0)
        c.setFillColor(w_)
        c.setFont("Inter-SemiBold", 8.6)
        c.drawCentredString(px + bw2 / 2, Y(py + bh2 / 2 + 3.0),
                            nama.capitalize())
        c.restoreState()

    # transisi maju
    for a, b, ket in (("menunggu", "diverifikasi", "diperiksa"),
                      ("diverifikasi", "diproses", "ditangani"),
                      ("diproses", "selesai", "foto hasil")):
        (xa, ya), (xb, yb) = pos[a], pos[b]
        panah(c, xa + bw2 + 2, ya + bh2 / 2, xb - 2, yb + bh2 / 2, LEMAH, 0.9)
        mx = (xa + bw2 + xb) / 2
        tulis(c, mx - 24, ya + bh2 / 2 - 11.6, 48, ket, size=6.2, warna=LEMAH,
              align=TA_CENTER)
    # tolak: turun dari Menunggu — Ditolak adalah daun, bukan jalan kembali.
    # Pembukaan ulang (Ditolak → Menunggu) sengaja hanya dicatat di tabel aturan
    # di bawah: menggambarnya sebagai panah balik membuat diagram sulit dibaca
    # padahal kejadiannya jarang dan selalu lewat admin.
    (xa, ya), (xb, yb) = pos["menunggu"], pos["ditolak"]
    panah(c, xa + bw2 / 2, ya + bh2 + 2, xb + bw2 / 2, yb - 2, LEMAH, 0.9)
    tulis(c, xa + bw2 + 12, yb + bh2 / 2 - 3.2, 150,
          "tidak valid / duplikat", size=6.6, warna=LEMAH)

    tulis(c, M + 24, y + kartu_h - 34, CW - 48,
          "Setiap transisi menulis satu baris <font name='Inter-Medium'>status_history</font>: "
          "status baru, catatan, admin, dan waktu. Transisi di luar diagram ini "
          "ditolak trigger database, bukan hanya oleh tombol yang disembunyikan. "
          "Warna status selalu berpasangan dengan label teks, tidak pernah warna "
          "saja (WCAG AA).",
          size=7.6, leading=10.8, warna=LEMAH)
    y += kartu_h + 16

    # aturan penjaga
    y = tabel(c, M, y, CW, [("Dari → ke", 1.3), ("Syarat wajib", 3.2)], [
        ["Menunggu → Ditolak", "Alasan wajib diisi; tanpa alasan, tombol tidak aktif dan database menolak."],
        ["Diproses → Selesai", "Minimal satu foto hasil (<i>jenis = hasil</i>) sudah tersimpan."],
        ["Ditolak → Menunggu", "Hanya admin, disertai catatan alasan pembukaan ulang."],
        ["Selesai", "Final — tidak bisa diubah siapa pun lewat aplikasi."],
    ], size=8.2, leading=1.35)
    y += 20

    # alur aspirasi — jalur kedua, lebih pendek dari laporan
    label(c, M, y, "Alur aspirasi — jalur kedua, lebih pendek")
    y += 13
    aspirasi = [("Warga mengusulkan", "Judul dan isi usulan; tanpa kategori "
                                      "dan tanpa foto."),
                ("Warga lain mendukung", "Satu akun satu dukungan; angka "
                                         "dukungan tampil, identitas tidak."),
                ("Admin menanggapi", "Tanggapan resmi + status: Ditinjau, "
                                     "Diterima, atau Belum Dapat Dilaksanakan.")]
    lw3 = (CW - 2 * 12) / 3
    for i, (nama, isi) in enumerate(aspirasi):
        x = M + i * (lw3 + 12)
        kotak(c, x, y, lw3, 68, isi=VARIAN, r=8)
        label(c, x + 13, y + 10, "Tahap 0%d" % (i + 1), size=6.6)
        tulis(c, x + 13, y + 22, lw3 - 24, nama, size=9.4,
              font="Inter-SemiBold", tracking=-0.1)
        tulis(c, x + 13, y + 37, lw3 - 24, isi, size=7.4, leading=10.4,
              warna=LEMAH)
        if i < 2:
            panah(c, x + lw3 + 2, y + 34, x + lw3 + 10, y + 34, LEMAH, 0.8)
    y += 68 + 14
    tulis(c, M, y, CW * 0.94,
          "Aspirasi tidak memakai foto hasil dan tidak punya transisi "
          "Selesai — karena usulan bukan pekerjaan fisik. Mencampurnya dengan "
          "alur laporan akan membuat kedua alur sulit diaudit.",
          size=8.6, leading=12.4, warna=LEMAH)
    halaman(c, 7)
    return y


def ketahanan(c):
    y = kepala(
        c, "04", "Diagram alur sistem · ketahanan",
        "Rencana untuk saat\nsesuatu gagal.", size=23,
        bawah="Alur yang bahagia mudah digambar. Yang menentukan apakah warga "
              "tetap percaya adalah perilaku aplikasi saat izin ditolak, sinyal "
              "hilang, atau foto gagal naik.")

    y += 14
    label(c, M, y, "Kegagalan yang harus ditangani di setiap langkah")
    y += 13
    y = tabel(c, M, y, CW, [("Kegagalan", 1.5), ("Perilaku aplikasi", 3.2),
                            ("Yang tidak boleh terjadi", 2.6)], [
        ["Izin kamera ditolak",
         "Alasan ditampilkan + tombol buka pengaturan + jalur pilih berkas.",
         "Formulir buntu tanpa jalan keluar."],
        ["Izin lokasi ditolak",
         "Pin bisa digeser manual; koordinat tetap wajib.",
         "Laporan terkirim tanpa titik sama sekali."],
        ["GPS tidak akurat (&gt;50 m)",
         "Akurasi ditampilkan dalam meter; pin tetap bisa digeser.",
         "Akurasi disembunyikan seolah presisi."],
        ["Internet mati saat mengirim",
         "Isian disimpan sebagai draf lokal, ditandai “Belum terkirim”.",
         "Isian hilang dan warga harus mengulang."],
        ["Foto gagal diunggah",
         "Laporan tetap tersimpan; foto bisa dicoba ulang.",
         "Harus membuat laporan baru untuk mengunggah ulang."],
        ["Laporan ganda",
         "Saran laporan serupa radius 50 m sebelum kirim.",
         "Duplikat dihitung sebagai dua prioritas."],
    ], size=7.9, leading=1.32, pad=4.6)
    y += 20

    label(c, M, y, "Draf offline — fitur tambahan yang memengaruhi arsitektur")
    y += 13
    langkah_offline = [
        ("Sinyal hilang", "Laporan disimpan lokal berstatus "
                          "<font name='Inter-Medium'>menunggu_kirim</font>; muncul di "
                          "Beranda dengan penanda “Belum terkirim”."),
        ("Koneksi kembali", "<font name='Inter-Medium'>connectivity_plus</font> memicu "
                            "pengiriman otomatis, atau warga menekan “Kirim sekarang”."),
        ("Terkirim", "Draf lokal dihapus dan diganti laporan asli dari server. "
                     "Token sesi tidak pernah ikut disimpan di draf."),
    ]
    lw = (CW - 2 * 12) / 3
    # tinggi kartu dari butir terpanjang — bukan angka tetap yang bisa terlewati
    tinggi_off = 35 + max(tinggi_in_pt(isi, 7.4, lw - 24, 10.2)
                          for _, isi in langkah_offline) + 12
    for i, (nama, isi) in enumerate(langkah_offline):
        x = M + i * (lw + 12)
        kotak(c, x, y, lw, tinggi_off, isi=VARIAN, r=8)
        label(c, x + 13, y + 10, "Langkah 0%d" % (i + 1), size=6.6)
        tulis(c, x + 13, y + 21, lw - 24, nama, size=9.4,
              font="Inter-SemiBold", tracking=-0.1)
        tulis(c, x + 13, y + 35, lw - 24, isi, size=7.4, leading=10.2,
              warna=LEMAH)
    y += tinggi_off + 14
    y = tulis(c, M, y, CW * 0.94,
              "Draf tidak menyelesaikan konflik: bila laporan yang sama dikirim "
              "dari dua perangkat, keduanya tetap ada. Karena itu deteksi "
              "laporan serupa dan verifikasi admin bukan hiasan — keduanya yang "
              "menahan duplikat.",
              size=8.4, leading=12.0, warna=LEMAH) + 20

    label(c, M, y, "Notifikasi bukan satu-satunya sumber kebenaran")
    y += 13
    y = tabel(c, M, y, CW, [("Platform", 1.1), ("Push", 1.0),
                            ("Jalur alternatif", 3.2)], [
        ["Android · iOS", "Tersedia", "—"],
        ["Web", "Terbatas", "Push browser; butuh service worker dan izin."],
        ["macOS", "Tersedia", "—"],
        ["Windows · Linux", "Tidak ada", "Realtime Supabase selama aplikasi terbuka."],
    ], size=7.9, leading=1.32, pad=4.6)
    y += 10
    y = tulis(c, M, y, CW * 0.94,
              "Keputusan rancangan: garis waktu di detail laporan selalu jadi "
              "sumber kebenaran, dan ia bekerja di semua platform tanpa "
              "Firebase. Kalau push gagal, status tetap bisa dilihat.",
              size=8.4, leading=12.0, warna=LEMAH) + 30

    # Ringkas: apa yang harus tetap benar walau semua yang lain gagal.
    kotak(c, M, y, CW, 62, isi=TINTA, r=9)
    tulis(c, M + 18, y + 12, 150, "Kalau semua gagal,\nsatu hal tetap benar.",
          size=10.2, font="Inter-Bold", warna=DI_TINTA, leading=12.8,
          tracking=-0.2)
    tulis(c, M + 178, y + 12, CW - 198,
          "Garis waktu laporan tetap bisa dibuka dan tetap akurat, karena ia "
          "dibaca langsung dari tabel <font name='Inter-Medium'>status_history</font> yang "
          "hanya bisa ditambah. Tidak ada notifikasi, tidak ada peta, tidak ada "
          "push — dan warga masih bisa tahu laporannya sampai di mana.",
          size=8.2, leading=11.8, warna=DI_TINTA_LEMAH)
    y += 62
    halaman(c, 8)
    return y


def keamanan(c):
    y = kepala(
        c, "05", "Keamanan", "Yang menolak bukan tombol\nyang disembunyikan.",
        size=23,
        bawah="Antarmuka hanya menyembunyikan. Yang benar-benar menolak adalah "
              "Row Level Security di PostgreSQL — dan itu diuji langsung ke "
              "database, bukan hanya lewat layar.")

    y += 14
    label(c, M, y, "Matriks akses per tabel")
    y += 13
    y = tabel(c, M, y, CW, [("Tabel", 1.1), ("Warga", 2.6),
                            ("Admin", 2.2)], [
        ["profiles", "Baca milik sendiri; ubah <i>nama</i> saja — "
                     "<b>tidak</b> <i>peran</i>.", "Semua baris."],
        ["reports", "Insert milik sendiri; ubah deskripsi hanya selama "
                    "Menunggu.", "Semua, termasuk ubah status."],
        ["report_photos", "Insert untuk laporan sendiri.",
         "Semua, termasuk foto hasil."],
        ["status_history", "<b>Tidak boleh insert sama sekali.</b>",
         "Insert saja — tidak bisa ubah."],
        ["report_supports", "Insert/hapus milik sendiri.", "Semua."],
        ["aspirations", "Insert milik sendiri; sunting selama Ditinjau.",
         "Ubah status dan tanggapan."],
        ["aspiration_supports", "Insert/hapus milik sendiri.", "Semua."],
    ], size=8.1, leading=1.34, pad=5.0)
    y += 16

    y = tulis(c, M, y, CW * 0.94,
              "Tiga aturan yang paling mudah salah: warga tidak boleh menulis "
              "<i>status_history</i> — kalau bisa, status “Selesai” dapat "
              "dipalsukan; warga tidak boleh mengubah <i>peran</i>; dan admin "
              "tidak boleh mengubah status tanpa menulis riwayat. Dua yang "
              "terakhir dijaga dalam satu transaksi lewat fungsi "
              "<font name='Inter-Medium'>aspira_change_report_status()</font>, "
              "bukan dua panggilan terpisah dari aplikasi.",
              size=8.8, leading=13.0) + 24

    label(c, M, y, "Aturan keamanan lain")
    y += 13
    aturan = [
        ("Rahasia tidak di klien",
         "Hanya <i>anon key</i> yang ada di aplikasi — memang dirancang publik, "
         "dan RLS yang melindunginya. <i>Service role</i> tidak pernah keluar "
         "dari dasbor Supabase."),
        ("Peran tidak dipilih saat mendaftar",
         "Pendaftaran selalu menghasilkan peran warga. Peran admin ditetapkan "
         "dari dasbor Supabase, bukan dari formulir."),
        ("Identitas pelapor tidak publik",
         "Peta dan daftar tidak menyertakan nama pelapor; admin melihatnya lewat "
         "tampilan terpisah."),
        ("EXIF dibuang, bukan disembunyikan",
         "Foto kamera ponsel menyimpan koordinat presisi tinggi. Metadata itu "
         "dihapus saat kompresi, karena membiarkannya membocorkan lokasi persis "
         "pelapor."),
        ("Koordinat divalidasi ke wilayah",
         "Pin di luar kotak batas desa ditolak database, jadi laporan tidak bisa "
         "masuk dari wilayah lain."),
        ("Rate limit dan anti-duplikat",
         "Maksimal 5 laporan per jam per akun; laporan serupa radius 50 m "
         "disarankan sebelum kirim."),
    ]
    kol = (CW - 14) / 2
    sum_tinggi = 0.0
    for baris_i in range(3):
        tinggi_baris = 0.0
        for kol_i in range(2):
            idx = baris_i * 2 + kol_i
            nama, isi = aturan[idx]
            x = M + kol_i * (kol + 14)
            h = 24 + tinggi_in_pt(isi, 8.0, kol - 26, 11.4) + 9
            tinggi_baris = max(tinggi_baris, h)
        for kol_i in range(2):
            idx = baris_i * 2 + kol_i
            nama, isi = aturan[idx]
            x = M + kol_i * (kol + 14)
            yy = y + sum_tinggi
            kotak(c, x, yy, kol, tinggi_baris, isi=KARTU if baris_i % 2 == 0
                  else None, garis=None if baris_i % 2 == 0 else GARIS, r=8)
            tulis(c, x + 13, yy + 10, kol - 24, nama, size=8.8,
                  font="Inter-SemiBold", tracking=-0.1)
            tulis(c, x + 13, yy + 23, kol - 26, isi, size=8.0, leading=11.4,
                  warna=LEMAH)
        sum_tinggi += tinggi_baris + 9
    y += sum_tinggi + 18

    label(c, M, y, "Data yang tidak pernah disimpan")
    y += 13
    y = tabel(c, M, y, CW, [("Data", 1.6), ("Alasan", 3.2)], [
        ["Kunci <i>service role</i>", "Hanya ada di dasbor Supabase; kalau bocor, "
                                      "seluruh RLS bisa dilewati."],
        ["EXIF lokasi pada foto", "Membocorkan koordinat presisi tinggi pelapor, "
                                  "padahal identitas pelapor tidak publik."],
        ["Token sesi di draf offline", "Draf disimpan sebagai berkas biasa; token "
                                       "hanya boleh ada di "
                                       "<font name='Inter-Medium'>flutter_secure_storage</font>."],
        ["Identitas pendukung aspirasi", "Dukungan dihitung sebagai angka, bukan "
                                         "daftar nama yang bisa dilihat publik."],
    ], size=8.1, leading=1.32, pad=4.4)

    halaman(c, 9)
    return y


def uji(c):
    y = kepala(
        c, "06", "Uji dan risiko", "Diuji, bukan\ndiasumsikan.",
        size=23,
        bawah="Rancangan ini hanya berguna kalau kegagalannya sudah dipikirkan "
              "lebih dulu. Halaman ini mendaftar risiko yang paling mungkin "
              "menggagalkan demo, dan matriks uji enam platform.")

    y += 14
    label(c, M, y, "Risiko yang paling mungkin menggagalkan demo")
    y += 12
    y = tabel(c, M, y, CW, [("Risiko", 1.5), ("Akibat", 1.8),
                            ("Penanganan", 3.2)], [
        ["Proyek Supabase dijeda",
         "Demo gagal total.",
         "Proyek dijeda setelah seminggu minim aktivitas — buka sehari sebelum "
         "demo, dan siapkan proyek cadangan."],
        ["RLS salah tulis",
         "Data bocor atau warga bisa mengubah status.",
         "Uji langsung ke database, bukan lewat UI; 34 uji SQL sudah ada dan "
         "harus dijalankan sebelum demo."],
        ["Kuota foto habis",
         "Laporan baru gagal unggah.",
         "Batasi 3 foto, kompres ke ~300 KB, hapus EXIF, pantau kuota."],
        ["Geocoding tidak tersedia di Web/desktop",
         "Alamat kosong.",
         "Alamat <i>nullable</i>; isian manual sebagai jalan terakhir. Yang "
         "wajib hanya koordinat."],
        ["Kamera desktop tidak ada",
         "Tidak bisa foto langsung.",
         "Tombol berubah menjadi “Pilih Foto”; alur tetap sah."],
    ], size=8.0, leading=1.34, pad=4.8)
    y += 16

    label(c, M, y, "Matriks uji enam platform — minimal sekali per platform")
    y += 12
    y = tabel(c, M, y, CW, [("Platform", 1.2), ("Masuk", 0.8), ("Lapor + foto", 1.1),
                            ("Peta", 0.8), ("Panel admin", 1.1),
                            ("Catatan", 2.4)], [
        ["Android", KOTAK_CENTANG, KOTAK_CENTANG, KOTAK_CENTANG, "—", "Target utama; kamera + GPS paling lengkap."],
        ["iOS", KOTAK_CENTANG, KOTAK_CENTANG, KOTAK_CENTANG, "—", "Gratis dari sisi kode."],
        ["Web", KOTAK_CENTANG, KOTAK_CENTANG, KOTAK_CENTANG, KOTAK_CENTANG, "Admin butuh layar lebar."],
        ["Windows", KOTAK_CENTANG, KOTAK_CENTANG + " (pilih berkas)", KOTAK_CENTANG, KOTAK_CENTANG, "Panel admin desktop."],
        ["macOS", KOTAK_CENTANG, KOTAK_CENTANG + " (pilih berkas)", KOTAK_CENTANG, KOTAK_CENTANG, "Bisa diuji di mesin ini."],
        ["Linux", KOTAK_CENTANG, KOTAK_CENTANG + " (pilih berkas)", KOTAK_CENTANG, KOTAK_CENTANG, "Lewat CI, bukan mesin lokal."],
    ], size=8.0, leading=1.34, pad=4.6)
    y += 22

    label(c, M, y, "Aksesibilitas dan lokalisasi — ketetapan, bukan cita-cita")
    y += 12
    y = tabel(c, M, y, CW, [("Aspek", 1.4), ("Ketetapan", 3.4)], [
        ["Bahasa", "Indonesia, sederhana, tanpa istilah teknis."],
        ["Ukuran teks", "Menghormati pengaturan sistem; tidak ada teks di bawah "
                        "12 sp."],
        ["Area sentuh", "Minimal 48×48 dp — tombol besar, bukan ikon kecil."],
        ["Kontras", "Minimal 4.5:1 untuk teks normal (WCAG AA)."],
        ["Warna status", "Selalu disertai label teks; tidak pernah warna saja."],
        ["Pembaca layar", "Setiap gambar punya label; ikon tombol punya "
                          "<i>tooltip</i> dan semantik."],
        ["Fokus keyboard", "Wajib berfungsi penuh di Web dan desktop — admin "
                           "memakai keyboard."],
        ["Format tanggal", "<font name='Inter-Medium'>intl</font> dengan locale "
                           "<font name='Inter-Medium'>id_ID</font>."],
    ], size=8.0, leading=1.34, pad=4.6)
    y += 22

    isi_peringatan = (
        "Kalimat ini wajib tampil di layar Beranda dan di formulir lapor. "
        "ASPIRA tidak punya nomor darurat, tidak punya SLA respons, dan tidak "
        "terhubung ke layanan pemerintah mana pun. Menampilkannya bukan "
        "formalitas — ia mencegah orang menunggu bantuan yang tidak akan datang.")
    h_peringatan = max(34.0,
                       12 + tinggi_in_pt(isi_peringatan, 8.2, CW - 198, 11.8)
                       + 12)
    kotak(c, M, y, CW, h_peringatan, isi=TINTA, r=9)
    tulis(c, M + 18, y + 12, 150, "Bukan untuk\nkeadaan darurat.", size=10.4,
          font="Inter-Bold", warna=DI_TINTA, leading=13.0, tracking=-0.2)
    tulis(c, M + 178, y + 12, CW - 198, isi_peringatan,
          size=8.2, leading=11.8, warna=DI_TINTA_LEMAH)
    y += h_peringatan
    halaman(c, 10)
    return y


def kriteria(c):
    y = kepala(
        c, "07", "Kriteria selesai", "Kapan proyek ini\nboleh disebut selesai.",
        size=23,
        bawah="Semua poin harus terpenuhi — bukan sebagian besar. Daftar ini "
              "diambil langsung dari RANCANGAN.md §18, jadi tidak ada kriteria "
              "yang lahir belakangan untuk membenarkan keadaan.")

    y += 14
    kriteria = [
        ("Fungsional", ["Warga bisa mendaftar, masuk, dan membuat laporan "
                        "dengan foto + koordinat.",
                        "Alur Menunggu → Diverifikasi → Diproses → Selesai "
                        "berjalan utuh dengan riwayat tercatat.",
                        "Penolakan wajib beralasan; Selesai wajib berfoto hasil.",
                        "Aspirasi bisa dikirim, didukung, dan ditanggapi admin."]),
        ("Multiplatform", ["Berjalan di keenam platform tanpa <i>crash</i>.",
                           "Navigasi berubah benar pada tiga breakpoint.",
                           "Fitur yang tidak tersedia punya jalur alternatif "
                           "yang berfungsi.",
                           "Matriks uji §14.3 terisi lengkap."]),
        ("Keamanan", ["RLS diuji langsung ke database, bukan hanya lewat UI.",
                      "Warga tidak bisa menulis <i>status_history</i> atau "
                      "mengubah <i>peran</i>.",
                      "Tidak ada <i>service role</i> di kode aplikasi.",
                      "EXIF dihapus dari foto yang diunggah."]),
        ("Kualitas & dokumentasi",
         ["Sepuluh skenario uji lulus; tidak ada teks terpotong di 360 px.",
          "Kontras WCAG AA; warna status selalu berlabel teks.",
          "Peringatan “bukan untuk keadaan darurat” terlihat di Beranda dan "
          "formulir lapor.",
          "README, skema, dan RLS terdokumentasi; akun demo diuji sehari "
          "sebelum presentasi."]),
    ]
    kol = (CW - 14) / 2
    for baris_i in range(2):
        tinggi_baris = 0.0
        for kol_i in range(2):
            judul_k, butir = kriteria[baris_i * 2 + kol_i]
            h = 24 + tinggi_butir(butir, kol - 34, 7.8, 11.2, 4.2) + 10
            tinggi_baris = max(tinggi_baris, h)
        for kol_i in range(2):
            judul_k, butir = kriteria[baris_i * 2 + kol_i]
            x = M + kol_i * (kol + 14)
            kotak(c, x, y, kol, tinggi_baris, isi=VARIAN, r=8)
            label(c, x + 13, y + 9, judul_k, size=6.8)
            yb = y + 22
            for b in butir:
                c.setFillColor(LEMAH)
                c.circle(x + 16, Y(yb + 3.2), 1.4, stroke=0, fill=1)
                yb = tulis(c, x + 22, yb - 1, kol - 34, b, size=7.8,
                           leading=11.2, warna=TINTA) + 4.2
        y += tinggi_baris + 10
    y += 12

    label(c, M, y, "Sepuluh skenario uji yang wajib lulus")
    y += 12
    skenario = [
        "Alur utama — warga membuat laporan, admin memproses, warga melihat "
        "status Selesai.",
        "Izin ditolak — izin lokasi atau kamera ditolak; aplikasi memberi "
        "petunjuk dan jalur alternatif, tidak <i>crash</i>.",
        "Internet mati saat mengirim — data isian tidak hilang; tersimpan "
        "sebagai draf.",
        "Pembatasan peran — warga tidak bisa membuka halaman admin atau "
        "mengubah status; diuji di UI dan langsung ke database.",
        "Foto hasil wajib — admin tidak bisa menetapkan Selesai tanpa "
        "mengunggah foto hasil.",
        "Alasan wajib saat menolak — tombol Tolak tidak aktif sampai alasan "
        "diisi.",
        "Dukungan ganda — akun yang sama tidak bisa mendukung laporan yang "
        "sama dua kali.",
        "Laporan serupa — radius 50 m menampilkan saran yang benar, dan warga "
        "bisa memilih tetap membuat baru.",
        "Pin digeser — koordinat yang dikirim adalah posisi pin terakhir, "
        "bukan posisi GPS awal.",
        "Tampilan adaptif — pada 360 px, 800 px, dan 1440 px navigasi berubah "
        "sesuai breakpoint dan tidak ada elemen terpotong.",
    ]
    # Dua kolom: 01–05 kiri, 06–10 kanan. Tiap kolom dihitung sendiri lalu
    # diambil yang paling bawah, jadi tidak ada nomor yang menabrak kaki.
    kol_s = (CW - 18) / 2
    bawah = y
    for kol_i, mulai in ((0, 0), (1, 5)):
        yy = y
        x = M + kol_i * (kol_s + 18)
        for j, b in enumerate(skenario[mulai:mulai + 5]):
            c.setFillColor(TINTA)
            c.setFont("Inter-SemiBold", 8.2)
            c.drawString(x, Y(yy + 8), "%02d" % (mulai + j + 1))
            yy = tulis(c, x + 20, yy, kol_s - 22, b, size=8.2,
                       leading=11.8) + 5
        bawah = max(bawah, yy)
    y = bawah + 24

    kotak(c, M, y, CW, 52, isi=KARTU, garis=GARIS, r=8)
    tulis(c, M + 16, y + 11, CW - 32,
          "<b>Cara memakai daftar ini:</b> setiap poin diuji, dicatat hasilnya, "
          "dan yang gagal diperbaiki — bukan dihapus dari daftar. Kalau ada poin "
          "yang memang tidak akan dikerjakan, keputusan itu harus tertulis "
          "beserta alasannya, supaya pembaca berikutnya tahu ini pilihan dan "
          "bukan kelalaian.",
          size=8.4, leading=12.0)
    y += 52
    halaman(c, 11)
    return y


def penutup(c):
    y = kepala(c, "08", "Langkah berikutnya",
               "Yang harus terjadi\ndalam enam minggu.", size=23)

    y += 14
    y = tabel(c, M, y, CW, [("Minggu", 0.9), ("Pekerjaan", 3.4),
                            ("Hasil yang bisa ditunjukkan", 3.0)], [
        ["<b>1</b>", "Konfirmasi kemitraan Cantilan, tetapkan kotak koordinat, "
                     "finalisasi kebutuhan.",
         "Batas wilayah di database; kesepakatan pilot tertulis."],
        ["<b>2</b>", "Akun, peran, navigasi adaptif tiga bentuk.",
         "Masuk sesuai peran di enam platform."],
        ["<b>3</b>", "Formulir lapor, kamera/pemilih berkas, GPS, kompresi foto.",
         "Laporan tersimpan dengan foto dan koordinat."],
        ["<b>4</b>", "Peta, detail laporan, garis waktu, dukungan.",
         "Warga bisa memantau status; admin bisa memverifikasi."],
        ["<b>5</b>", "Panel admin, ubah status, unggah foto hasil, aspirasi.",
         "Satu laporan bisa berjalan sampai Selesai."],
        ["<b>6</b>", "Uji enam platform, pelatihan admin desa, perbaikan.",
         "Demo hidup dengan data pilot."],
    ], size=8.4, leading=1.36)
    y += 18

    label(c, M, y, "Indikator keberhasilan pilot")
    y += 15
    indikator = [("≥ 30", "laporan warga dalam\nempat minggu pertama"),
                 ("≥ 70%", "laporan berstatus\nDiverifikasi atau lebih"),
                 ("≤ 3 hari", "median waktu dari\nMenunggu ke tindakan"),
                 ("2 orang", "admin desa terlatih\ndan aktif memakai panel")]
    lw = (CW - 3 * 10) / 4
    for i, (angka, ket) in enumerate(indikator):
        x = M + i * (lw + 10)
        kotak(c, x, y, lw, 76, isi=VARIAN, r=8)
        tulis(c, x + 12, y + 10, lw - 20, angka, size=16,
              font="Inter-Bold", tracking=-0.5)
        tulis(c, x + 12, y + 38, lw - 18, ket, size=7.6, leading=10.4,
              warna=LEMAH)
    y += 76 + 14

    tulis(c, M, y, CW * 0.94,
          "Angka di atas adalah target pilot, bukan janji kontrak. Bila salah "
          "satu tidak tercapai, yang direvisi adalah rancangan sosialisasinya — "
          "bukan targetnya diam-diam diturunkan.",
          size=9.0, leading=13.0, warna=LEMAH)
    y += 34

    garis(c, M, y, W - M, y, GARIS, 0.6)
    y += 16
    label(c, M, y, "Sumber dan kredit")
    y += 14
    sumber = [
        ("Isi", "RANCANGAN.md v1.0 §1–§18 (masalah, alur status, RLS, tahapan, "
                "biaya) dan supabase/migrations/0001–0002 (tipe status, trigger, RPC)."),
        ("Desain", "desain/aspira-ui.figcraft — 4 halaman, 58 variabel, mode "
                   "Cerah dan Gelap; tangkapan layar diambil dari "
                   "presentasi/aset/."),
        ("Foto contoh", "Enam foto Wikimedia Commons (CC BY 3.0/4.0, CC BY-SA "
                        "3.0/4.0). Atribusi lengkap: desain/aset/KREDIT.md."),
        ("Kemitraan", "Desa Cantilan disebut sebagai mitra pilot sementara. "
                      "Belum ada dokumen kesepakatan; bagian yang masih asumsi "
                      "ditandai di halaman 3."),
    ]
    for nama, isi in sumber:
        tulis(c, M, y, 62, nama, size=8.0, font="Inter-SemiBold", warna=LEMAH)
        y = tulis(c, M + 66, y, CW - 70, isi, size=8.0, leading=11.4,
                  warna=LEMAH) + 6

    y += 12
    label(c, M, y, "Berkas rujukan di repo")
    y += 13
    y = tabel(c, M, y, CW, [("Berkas", 1.7), ("Isi", 3.0)], [
        ["RANCANGAN.md", "Rancangan lengkap 18 bagian: konsep, arsitektur, "
                         "data, keamanan, tahapan, biaya."],
        ["supabase/migrations/", "Skema + RLS + trigger + RPC perubahan status "
                                 "(0001, 0002) beserta 34 uji SQL."],
        ["desain/", "Sistem desain FigCraft: 4 halaman, 58 variabel, dua mode; "
                    "README dan kredit foto."],
        ["presentasi/", "18 slide PowerPoint, dibangun dari skrip yang sama "
                        "prinsipnya: tata letak dihitung."],
    ], size=8.0, leading=1.34, pad=4.6)
    y += 12
    garis(c, M, y, W - M, y, GARIS, 0.5)
    y += 10
    y = tulis(c, M, y, CW,
              "Dokumen ini dihasilkan ulang oleh <font name='Inter-Medium'>dokumen/skrip/buat_dokumen.py</font> "
              "— teks dibungkus dan diukur, diagram digambar sebagai vektor, dan "
              "setiap halaman diuji tidak melewati batas bawah.",
              size=7.4, leading=10.4, warna=LEMAH)
    halaman(c, 12)
    return y


def bangun():
    os.makedirs(os.path.dirname(KELUAR), exist_ok=True)
    c = canvas.Canvas(KELUAR, pagesize=A4)
    c.setTitle("ASPIRA — Dokumen proyek")
    c.setAuthor("Aam Setiana")
    c.setSubject("Ringkasan proyek, kemitraan pilot Desa Cantilan, model "
                 "bisnis, dan diagram alur sistem")
    c.setCreator("dokumen/skrip/buat_dokumen.py")
    for fungsi in (sampul, ringkasan, kemitraan, bisnis, bisnis2,
                   diagram_arsitektur, diagram_alur, ketahanan, keamanan, uji, kriteria, penutup):
        akhir = fungsi(c)
        if akhir is not None:
            print("   %-20s akhir y=%.1f (batas %.1f)" % (fungsi.__name__, akhir, BAWAH))
            cek_muat(akhir, fungsi.__name__)
    c.save()
    print("selesai → %s" % KELUAR)


if __name__ == "__main__":
    bangun()
