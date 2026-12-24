#!/usr/bin/env python3
"""Simpan salinan mode Cerah & Gelap lalu render seluruh 8 PNG (skala 2×).

Konvensi berkas:
  - `desain/aspira-ui.figcraft`   = mode default Gelap (Obsidian Plum Glass)
  - `desain/mode-gelap.figcraft`  = salinan paksa Gelap
  - `desain/mode-cerah.figcraft`  = salinan paksa Cerah (Pearl Mauve Glass)
  - `desain/ekspor/*.png`         = render Cerah
  - `desain/ekspor/*-gelap.png`   = render Gelap
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib.py")).read())

EKSPOR = os.path.join(DESAIN, "ekspor")
os.makedirs(EKSPOR, exist_ok=True)
ASAL = os.path.join(DESAIN, "aspira-ui.figcraft")
GELAP = os.path.join(DESAIN, "mode-gelap.figcraft")
CERAH = os.path.join(DESAIN, "mode-cerah.figcraft")

start()
tool("open_file", {"path": ASAL})
for p in run("page.list"):
    run("variable.setMode", {"ids": [p["id"]], "collection": "M3 · ASPIRA", "mode": "Gelap"})
tool("save_file", {"path": GELAP})
print("tersimpan:", GELAP)

for p in run("page.list"):
    run("variable.setMode", {"ids": [p["id"]], "collection": "M3 · ASPIRA", "mode": "Cerah"})
tool("save_file", {"path": CERAH})
print("tersimpan:", CERAH)

PASANGAN = [
    ("01 · Fondasi & Token", "01-fondasi"),
    ("02 · Komponen", "02-komponen"),
    ("03 · Layar Warga", "03-layar-warga"),
    ("04 · Layar Admin", "04-layar-admin"),
]

for nama_halaman, slug in PASANGAN:
    for berkas, akhiran in ((CERAH, ""), (GELAP, "-gelap")):
        out = os.path.join(EKSPOR, slug + akhiran + ".png")
        print("render:", os.path.basename(out))
        r = subprocess.run([CLI, "render", berkas, "-o", out, "--scale", "2", "--page", nama_halaman])
        if r.returncode != 0:
            raise SystemExit("gagal render %s (kode %d)" % (out, r.returncode))

print("ekspor selesai: 8 PNG di desain/ekspor/")
