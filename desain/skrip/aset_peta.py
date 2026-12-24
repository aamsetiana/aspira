#!/usr/bin/env python3
"""Bangun aset peta satelit gaya Google Maps untuk layar `Peta` ASPIRA.

Sumber ubin (Esri ArcGIS Online — gratis dengan atribusi):
  · World_Imagery                         — citra satelit
  · Reference/World_Transportation        — garis jalan, nama jalan, nomor rumah
  · Reference/World_Boundaries_and_Places — nama tempat/POI

Tiga lokasi (fiktif "Desa Cantilan" di desain, nyata di Bandung) supaya tiap
layar Peta benar-benar "menggeser" ke jalan yang disebut di kartu laporan:
  · peta-satelit.jpg        → Jl. Cihampelas  (laporan jalan berlubang)
  · peta-satelit-lampu.jpg  → Jl. Merdeka     (laporan lampu jalan mati)
  · peta-satelit-sampah.jpg → Jl. Dago        (laporan tumpukan sampah)

Jendela 676×1329 px diperbesar ke 940×1848 px (= 470×924 dp @2×, 40 dp lebih
lebar/tinggi dari layar 390×844) supaya peta bisa digeser halus saat pin
dipilih. Jalankan hanya bila aset perlu dibuat ulang:

    python3 desain/skrip/aset_peta.py
"""
import io
import math
import os
import urllib.request

from PIL import Image

ASET = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "aset")
Z = 18                                        # zoom ubin
WIN_W, WIN_H = 676, 1329                      # jendela ubin (px)
OUT_W, OUT_H = 940, 1848                      # keluaran 470×924 dp @2×
LAYANAN = (
    ("World_Imagery", True),
    ("Reference/World_Transportation", False),
    ("Reference/World_Boundaries_and_Places", False),
)
UA = {"User-Agent": "ASPIRA-mockup/1.0 (desain prototipe; atribusi Esri)"}

# (berkas, lat, lon) — koordinat pusat tiap layar peta
LOKASI = (
    ("peta-satelit.jpg",        -6.8957, 107.6045),   # Jl. Cihampelas
    ("peta-satelit-lampu.jpg",  -6.9147, 107.6098),   # Jl. Merdeka
    ("peta-satelit-sampah.jpg", -6.8850, 107.6135),   # Jl. Dago
)


def deg2px(lat, lon, z):
    n = 2 ** z * 256
    x = (lon + 180.0) / 360.0 * n
    r = math.radians(lat)
    y = (1.0 - math.log(math.tan(r) + 1 / math.cos(r)) / math.pi) / 2.0 * n
    return x, y


def ubin(layanan, z, x, y):
    url = ("https://server.arcgisonline.com/ArcGIS/rest/services/%s/MapServer/tile/%d/%d/%d"
           % (layanan, z, y, x))
    data = urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=30).read()
    return Image.open(io.BytesIO(data))


def mosaik(layanan, rgb, kotak):
    tx0, ty0, tx1, ty1 = kotak
    latar = (0, 0, 0) if rgb else (0, 0, 0, 0)
    mos = Image.new("RGB" if rgb else "RGBA",
                    ((tx1 - tx0 + 1) * 256, (ty1 - ty0 + 1) * 256), latar)
    for tx in range(tx0, tx1 + 1):
        for ty in range(ty0, ty1 + 1):
            im = ubin(layanan, Z, tx, ty)
            im = im.convert("RGB") if rgb else im.convert("RGBA")
            pos = ((tx - tx0) * 256, (ty - ty0) * 256)
            if rgb:
                mos.paste(im, pos)
            else:
                mos.alpha_composite(im, pos)
    return mos


def buat(berkas, lat, lon):
    cx, cy = deg2px(lat, lon, Z)
    x0, y0 = cx - WIN_W / 2, cy - WIN_H / 2
    kotak = (int(x0 // 256), int(y0 // 256),
             int((x0 + WIN_W) // 256), int((y0 + WIN_H) // 256))
    ox, oy = int(x0 - kotak[0] * 256), int(y0 - kotak[1] * 256)

    hasil = None
    for layanan, rgb in LAYANAN:
        crop = mosaik(layanan, rgb, kotak).crop((ox, oy, ox + WIN_W, oy + WIN_H))
        if hasil is None:
            hasil = crop.convert("RGBA")
        else:
            hasil.alpha_composite(crop)
    hasil = hasil.convert("RGB").resize((OUT_W, OUT_H), Image.LANCZOS)
    tujuan = os.path.join(ASET, berkas)
    hasil.save(tujuan, quality=92, optimize=True)
    print("tersimpan: %-24s %s %.0f KB" % (berkas, hasil.size,
                                           os.path.getsize(tujuan) / 1024))


def main():
    for berkas, lat, lon in LOKASI:
        buat(berkas, lat, lon)


if __name__ == "__main__":
    main()
