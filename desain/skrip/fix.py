#!/usr/bin/env python3
"""Jalankan `design.fix` di semua halaman, lalu simpan.

`design.fix` memperbaiki temuan yang ditandai `fixable` (mis. opasitas garis,
kontras teks) dalam satu langkah undo. Nilai yang berubah ikut diikat ulang oleh
`bind.py` pada tahap berikutnya.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib.py")).read())

start()
tool("open_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})

total = 0
for p in run("page.list"):
    run("page.select", {"id": p["id"]})
    hasil = run("design.fix", {"scope": "page"})
    total += hasil["changed"]
    print("%-22s %3d %s" % (p["name"], hasil["changed"], hasil["byRule"] or ""))

print("total diperbaiki:", total)
tool("save_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})
