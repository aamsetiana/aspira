#!/usr/bin/env python3
"""Ikat nilai lapisan ke variabel (mendukung warna transparan glassmorphism #RRGGBBAA).

Urutan konteks di `pilih` memastikan warna sama yang beda peran (`#F6F3F8` untuk
`di-permukaan` vs `di-sidebar`, `#A79EB0` untuk `di-permukaan-lemah` vs
`di-sidebar-lemah`, `#FFFFFF` di atas foto vs di tombol terang) tetap tepat
di kedua mode (Gelap Obsidian Plum Glass & Cerah Pearl Mauve Glass).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib.py")).read())

DRY = "--dry" in sys.argv

start()
tool("open_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})

warna, radius, jarak, teks = {}, {}, {}, {}

def color_to_hex(nilai):
    if not (isinstance(nilai, dict) and {"r", "g", "b"} <= set(nilai)):
        return None
    hx = "#%02X%02X%02X" % (round(nilai["r"] * 255),
                            round(nilai["g"] * 255),
                            round(nilai["b"] * 255))
    a = nilai.get("a", 1.0)
    if a < 0.999:
        hx += "%02X" % round(a * 255)
    return hx

dasar = {}
vars_list = run("variable.list")["variables"]
for v in vars_list:
    nilai = v["values"].get("VariableCollectionId:1/mode1", {}).get("value")
    if v["resolvedType"] == "color":
        hx = color_to_hex(nilai)
        if hx:
            dasar[v["id"]] = hx

for v in vars_list:
    mode1 = v["values"].get("VariableCollectionId:1/mode1", {})
    nilai = mode1.get("value")
    hx = None
    if v["resolvedType"] == "color" and isinstance(nilai, dict):
        if {"r", "g", "b"} <= set(nilai):
            hx = dasar.get(v["id"])
        elif mode1.get("type") == "colorAlpha" and nilai.get("variable") in dasar:
            base = dasar[nilai["variable"]][:7]
            hx = base + "%02X" % round(nilai["opacity"] * 255)
    if hx:
        warna.setdefault(hx, []).append(v["name"])
    elif v["resolvedType"] == "number":
        if v["name"].startswith("radius/"):
            radius.setdefault(nilai, v["name"])
        elif v["name"].startswith("jarak/"):
            jarak.setdefault(nilai, v["name"])
        elif v["name"].startswith("teks/"):
            teks.setdefault(nilai, v["name"])

print("warna:", len(warna), "| radius:", len(radius), "| jarak:", len(jarak),
      "| teks:", len(teks))


def hex_of(c, opacity=None):
    if isinstance(c, str):
        hx = c.upper()
        if len(hx) == 9:
            return hx
        hx = hx[:7]
    elif isinstance(c, dict) and {"r", "g", "b"} <= set(c):
        hx = "#%02X%02X%02X" % (round(c["r"] * 255), round(c["g"] * 255),
                                round(c["b"] * 255))
        if "a" in c and c["a"] < 0.999:
            opacity = c["a"]
    else:
        return None
    if opacity is not None and opacity < 0.999:
        return hx + "%02X" % round(opacity * 255)
    return hx


rencana = []
for p in run("page.list"):
    pohon = tool("get_node", {"id": p["id"], "depth": 14})

    def pilih(hx, leluhur, tipe=None):
        if hx is None:
            return None
        kandidat = warna.get(hx) or []
        if not kandidat:
            return None

        nama_diri = leluhur[-1] if leluhur else ""
        # 0. Swatch palet halaman 01 selalu diikat persis ke namanya.
        if nama_diri.startswith("Swatch — "):
            target = "warna/" + nama_diri[len("Swatch — "):]
            if target in kandidat:
                return target

        # 1. Kartu identitas berlatar foto + lapis gelap tetap.
        if "Kartu identitas" in leluhur:
            for utamakan in ("warna/di-foto", "warna/di-foto-lemah",
                             "warna/di-foto-terang"):
                if utamakan in kandidat:
                    return utamakan

        # 2. Teks/ikon di atas foto & tombol putih di atas foto.
        di_foto = any(k.startswith("Foto") for k in leluhur)
        if di_foto:
            if tipe in ("TEXT", "VECTOR"):
                if "warna/di-foto-terang" in kandidat:
                    return "warna/di-foto-terang"
                for utamakan in ("warna/di-foto", "warna/di-foto-lemah"):
                    if utamakan in kandidat:
                        return utamakan
            else:
                if "warna/di-foto" in kandidat:
                    return "warna/di-foto"

        # 3. Konteks Sidebar Admin.
        if "Sidebar" in leluhur:
            for utamakan in ("warna/di-sidebar-aktif", "warna/di-sidebar",
                             "warna/di-sidebar-lemah", "warna/sidebar-aktif",
                             "warna/sidebar"):
                if utamakan in kandidat:
                    return utamakan

        # 4. Pilihan umum: utamakan token non-sidebar untuk teks/permukaan.
        for utamakan in ("warna/di-permukaan", "warna/di-permukaan-lemah",
                         "warna/permukaan-kartu", "warna/permukaan",
                         "warna/kaca", "warna/kaca-tebal", "warna/kaca-mawar",
                         "warna/kaca-garis", "warna/primer", "warna/di-primer"):
            if utamakan in kandidat:
                return utamakan
        return kandidat[0]

    def jelajah(n, leluhur=()):
        nid, tipe = n["id"], n.get("type")
        leluhur = leluhur + (n.get("name") or "",)
        for i, paint in enumerate(n.get("fills") or []):
            hx = (hex_of(paint.get("color"), paint.get("opacity"))
                  if isinstance(paint, dict) else None)
            var = pilih(hx, leluhur, tipe)
            if var:
                rencana.append((nid, "fills/%d/color" % i, var))
        for i, paint in enumerate(n.get("strokes") or []):
            hx = (hex_of(paint.get("color"), paint.get("opacity"))
                  if isinstance(paint, dict) else None)
            var = pilih(hx, leluhur, tipe)
            if var:
                rencana.append((nid, "strokes/%d/color" % i, var))

        r = n.get("cornerRadius")
        if isinstance(r, (int, float)) and r in radius:
            rencana.append((nid, "cornerRadius", radius[r]))

        f = n.get("fontSize")
        if n.get("type") == "TEXT" and isinstance(f, (int, float)) and f in teks:
            rencana.append((nid, "fontSize", teks[f]))

        lay = n.get("layout") or {}
        gap = lay.get("gap")
        if isinstance(gap, (int, float)) and gap in jarak:
            rencana.append((nid, "gap", jarak[gap]))
        pad = lay.get("padding") or []
        for sisi, kunci in zip(pad, ("paddingTop", "paddingRight",
                                     "paddingBottom", "paddingLeft")):
            if isinstance(sisi, (int, float)) and sisi in jarak:
                rencana.append((nid, kunci, jarak[sisi]))

        for c in n.get("children") or []:
            jelajah(c, leluhur)

    jelajah(pohon)

print("rencana ikatan:", len(rencana))
if DRY:
    raise SystemExit(0)

ok, gagal = 0, 0
for nid, field, var in rencana:
    try:
        run("variable.bind", {"ids": [nid], "field": field, "variable": var})
        ok += 1
    except SystemExit as e:
        gagal += 1
        print("gagal", nid, field, var, str(e)[:100])
print("terikat:", ok, "gagal:", gagal)

tool("save_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})
