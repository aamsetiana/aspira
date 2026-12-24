#!/usr/bin/env python3
"""Rapikan temuan audit yang tidak bisa diperbaiki `design.fix` otomatis.

`design.fix` hanya memperbaiki temuan yang ditandai `fixable`. Tiga hal di sini
masih lolos dan harus dibereskan dengan tangan:

  1. **Pil** — FigCraft menganggap radius "pill" hanya bila tepat setengah
     tinggi (radius 999 dianggap di luar skala). Jadi setiap radius 999 diubah
     menjadi tinggi/2.
  2. **Radius & jarak** — radius di luar 8/12/16 dan gap/padding di luar grid
     4 px dibulatkan ke nilai terdekat pada skala token.
  3. **Judul** — bobot judul di atas 600 diturunkan ke 600 (aturan `type.weight`).

Dipakai setelah `bind.py`; skrip ini idempoten.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib.py")).read())

RADIUS_SKALA = [8, 12, 16, 20, 24, 28, 32]
GRID = 4
# Skala tipografi RANCANGAN §7.3 — 8 langkah; dipakai semua layar.
TEKS_SKALA = [12, 14, 16, 20, 24, 28, 32]


def terdekat(nilai, skala):
    return min(skala, key=lambda s: (abs(s - nilai), s))


def bulat_grid(nilai):
    return max(GRID, int(round(nilai / GRID)) * GRID)


start()
tool("open_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})

ubah = {"pil": 0, "radius": 0, "jarak": 0, "bobot": 0, "ukuran": 0}

for p in run("page.list"):
    run("page.select", {"id": p["id"]})
    pohon = tool("get_node", {"id": p["id"], "depth": 14})

    def jelajah(n):
        nid, tipe = n["id"], n.get("type")
        tinggi = n.get("height")
        radius = n.get("cornerRadius")

        # Pil sah bila radiusnya tepat setengah tinggi. Tanpa pengecualian ini,
        # setiap pil (mis. nav 72 → 36) akan "dibulatkan" ke skala dan berhenti
        # jadi pil.
        is_pil = (isinstance(radius, (int, float)) and isinstance(tinggi, (int, float))
                  and tinggi > 0 and abs(radius - tinggi / 2) < 0.6)

        if isinstance(radius, (int, float)) and radius > 0 and not is_pil:
            if radius >= 999 and isinstance(tinggi, (int, float)):
                setp([nid], cornerRadius=round(tinggi / 2))
                ubah["pil"] += 1
            elif radius not in RADIUS_SKALA and radius < 999:
                setp([nid], cornerRadius=terdekat(radius, RADIUS_SKALA))
                ubah["radius"] += 1

        lay = n.get("layout") or {}
        if lay.get("mode"):
            gap = lay.get("gap") or 0
            pad = lay.get("padding") or [0, 0, 0, 0]
            baru = {}
            if gap and gap % GRID:
                baru["gap"] = bulat_grid(gap)
            pad_baru = [bulat_grid(x) if x % GRID else x for x in pad]
            if pad_baru != pad:
                baru["padding"] = pad_baru
            if baru:
                setp([nid], **baru)
                ubah["jarak"] += 1

        if tipe == "TEXT" and n.get("fontWeight") == 700 and (n.get("fontSize") or 0) >= 20:
            setp([nid], fontWeight=600)
            ubah["bobot"] += 1

        ukuran = n.get("fontSize")
        if tipe == "TEXT" and isinstance(ukuran, (int, float)) and ukuran not in TEKS_SKALA:
            setp([nid], fontSize=terdekat(ukuran, TEKS_SKALA))
            ubah["ukuran"] += 1

        for c in n.get("children") or []:
            jelajah(c)

    jelajah(pohon)

print("dirapikan:", ubah)
tool("save_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})
