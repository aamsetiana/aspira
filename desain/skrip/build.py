#!/usr/bin/env python3
"""Bangun ulang `desain/aspira-ui.figcraft` dari nol, lalu ikat token dan rapikan.

Urutan:
  1. build_aspira.py — dokumen, variabel (Cerah/Gelap), gaya, design.configure
  2. page01…page04   — isi tiap halaman
  3. bind.py         — ikat warna/angka ke variabel (digerakkan token)
  4. rapikan.py      — pil, radius, jarak, bobot, ukuran teks ke skala
  5. fix.py          — `design.fix` untuk sisa temuan yang bisa diperbaiki
  6. bind.py         — ikat ulang nilai yang berubah

Jalankan:
    python3 desain/skrip/build.py

Butuh FigCraft CLI v0.20+ di `/Applications/FigCraft.app/Contents/MacOS/figcraft-cli`.
Skrip ini menimpa `desain/aspira-ui.figcraft` — commit dulu kalau ada perubahan manual.
"""
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
TAHAP = ["build_aspira.py", "page01.py", "page02.py", "page03.py", "page04.py",
         "bind.py", "rapikan.py", "fix.py", "bind.py", "proto.py"]

for nama in TAHAP:
    print("──", nama)
    hasil = subprocess.run([sys.executable, str(HERE / nama)], cwd=HERE)
    if hasil.returncode != 0:
        raise SystemExit("gagal di %s (kode %d)" % (nama, hasil.returncode))
print("selesai: desain/aspira-ui.figcraft")
