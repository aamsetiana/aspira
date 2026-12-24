#!/usr/bin/env python3
"""Audit semua halaman di kedua mode warna (Gelap & Cerah), lalu cetak ringkasan.

    python3 desain/skrip/audit.py            # ringkasan
    python3 desain/skrip/audit.py --ketat    # gagal kalau ada temuan high
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib.py")).read())

KETAT = "--ketat" in sys.argv
MODE = ["Gelap", "Cerah"]

start()
tool("open_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})

gagal = False
for mode in MODE:
    print("── mode %s" % mode)
    for p in run("page.list"):
        run("variable.setMode", {"ids": [p["id"]], "collection": "M3 · ASPIRA",
                                 "mode": mode})
        run("page.select", {"id": p["id"]})
        r = run("design.audit", {"scope": "page"})
        print("  %-22s skor %5.1f  tinggi %d  sedang %d  rendah %d"
              % (p["name"], r["score"], r["counts"]["high"],
                 r["counts"]["medium"], r["counts"]["low"]))
        for f in r["findings"]:
            if f["severity"] != "low":
                print("     %-8s %-22s %s" % (f["severity"], f["rule"], f["path"][:90]))
                print("              %s" % f["message"][:120])
                if f["severity"] == "high":
                    gagal = True

# Kembalikan mode default (Gelap) di memori saja tanpa menyimpan.
for p in run("page.list"):
    run("variable.setMode", {"ids": [p["id"]], "collection": "M3 · ASPIRA", "mode": "Gelap"})

if KETAT and gagal:
    raise SystemExit("audit gagal: ada temuan high")
