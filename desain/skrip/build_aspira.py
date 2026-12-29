#!/usr/bin/env python3
"""Build `desain/aspira-ui.figcraft` through FigCraft's MCP server (headless).

Sumber kebenaran rancangan: RANCANGAN.md §7 (layar, arah tampilan) dan §3 (multiplatform).

Bahasa visual: Obsidian Plum Glass (mode default Gelap) & Pearl Mauve Glass (Cerah).
Permukaan kaca buram (backgroundBlur + rim tipis 1 px) di atas cahaya ambient
rose-plum lembut, tipografi Poppins (Semi Bold / Regular), ikon vektor modern
bersudut bulat, dan status berlabel teks (RANCANGAN §7.3).
"""
import json, os, subprocess

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
DESAIN = os.path.join(REPO, "desain")
OUT = os.path.join(DESAIN, "aspira-ui.figcraft")
CLI = "/Applications/FigCraft.app/Contents/MacOS/figcraft-cli"

p = subprocess.Popen(
    [CLI, "mcp", "--headless",
     "--automation-read-root", DESAIN,
     "--automation-write-root", DESAIN],
    stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
    text=True, bufsize=1)

_id = 0
def rpc(method, params):
    global _id
    _id += 1
    p.stdin.write(json.dumps({"jsonrpc": "2.0", "id": _id, "method": method, "params": params}) + "\n")
    p.stdin.flush()
    while True:
        line = p.stdout.readline()
        if not line:
            raise SystemExit("server closed")
        try:
            msg = json.loads(line)
        except json.JSONDecodeError:
            continue
        if msg.get("id") == _id:
            if "error" in msg:
                raise SystemExit("rpc error: %s" % json.dumps(msg["error"])[:800])
            return msg["result"]

rpc("initialize", {"protocolVersion": "2025-06-18", "capabilities": {},
                   "clientInfo": {"name": "aspira-build", "version": "1"}})
p.stdin.write(json.dumps({"jsonrpc": "2.0", "method": "notifications/initialized"}) + "\n")
p.stdin.flush()

def tool(name, args):
    r = rpc("tools/call", {"name": name, "arguments": args})
    txt = "".join(c.get("text", "") for c in r.get("content", []))
    if r.get("isError"):
        raise SystemExit("tool %s failed: %s" % (name, txt[:1200]))
    try:
        return json.loads(txt)
    except json.JSONDecodeError:
        return txt

def run(cmd, params=None):
    return tool("run_command", {"command": cmd, "params": params or {}})

# ── token · Obsidian Plum Aurora (Gelap = default) / Pearl Mauve Aurora (Cerah) ──
PERMUKAAN = "#0E0C13"
KARTU = "#16141C"
VARIAN = "#1F1B27"
KACA = "#FFFFFF1A"
KACA_TEBAL = "#FFFFFF28"
KACA_MAWAR = "#B07E9F33"
KACA_GARIS = "#FFFFFF22"
PRIMER, DI_PRIMER = "#E4C7E3", "#150F1A"
PRIMER_WADAH, DI_PRIMER_WADAH = "#3A2940", "#F0DCF0"
DI_PRIMER_LEMAH = "#3D2D45"
SOROT_EMAS = "#EBD98A"
DI_PERMUKAAN, LEMAH = "#F6F3F8", "#A79EB0"
DI_FOTO, DI_FOTO_LEMAH, DI_FOTO_TERANG = "#FFFFFF", "#E8DFEC", "#18121E"
GARIS = "#F6F3F814"
GALAT = "#FF9B94"
SIDEBAR, DI_SIDEBAR, DI_SIDEBAR_LEMAH = "#131119", "#F6F3F8", "#A79EB0"
SIDEBAR_AKTIF, DI_SIDEBAR_AKTIF = "#FFFFFF1F", "#F6F3F8"
BARIS_SELANG, PERINGATAN_TEKS = "#FFFFFF0A", "#F5C878"
CAHAYA_PLUM = "#7B4A7C9E"
CAHAYA_HANGAT = "#7D4C4285"
CAHAYA_KABUT = "#4B316B47"

# Urutan: (nama, Gelap [default], Cerah)
COLOUR_TOKENS = [
    ("permukaan", PERMUKAAN, "#F1E8F5"),
    ("permukaan-kartu", KARTU, "#FAF7FC"),
    ("permukaan-varian", VARIAN, "#E8DDF0"),
    ("kaca", KACA, "#FFFFFFA6"),
    ("kaca-tebal", KACA_TEBAL, "#FFFFFFCC"),
    ("kaca-mawar", KACA_MAWAR, "#9C5E9636"),
    ("kaca-garis", KACA_GARIS, "#5B3A6338"),
    ("primer", PRIMER, "#5B3A63"),
    ("di-primer", DI_PRIMER, "#FFFFFF"),
    ("primer-wadah", PRIMER_WADAH, "#EADCEB"),
    ("di-primer-wadah", DI_PRIMER_WADAH, "#462A4D"),
    ("di-primer-lemah", DI_PRIMER_LEMAH, "#D7C0DA"),
    ("sorot-emas", SOROT_EMAS, "#9A6B12"),
    ("di-permukaan", DI_PERMUKAAN, "#1C1523"),
    ("di-permukaan-lemah", LEMAH, "#5E5169"),
    ("di-foto", DI_FOTO, DI_FOTO),
    ("di-foto-lemah", DI_FOTO_LEMAH, DI_FOTO_LEMAH),
    ("di-foto-terang", DI_FOTO_TERANG, DI_FOTO_TERANG),
    ("garis", DI_PERMUKAAN, "#1C1523"),
    ("galat", GALAT, "#B42318"),
    ("sidebar", SIDEBAR, "#FAF7FC"),
    ("di-sidebar", DI_SIDEBAR, "#1C1523"),
    ("di-sidebar-lemah", DI_SIDEBAR_LEMAH, "#5E5169"),
    ("sidebar-aktif", SIDEBAR_AKTIF, "#EADCEB"),
    ("di-sidebar-aktif", DI_SIDEBAR_AKTIF, "#4A2D52"),
    ("baris-selang", BARIS_SELANG, "#5B3A6308"),
    ("peringatan-teks", PERINGATAN_TEKS, "#854D0E"),
    ("cahaya-plum", CAHAYA_PLUM, "#9C5FB088"),
    ("cahaya-hangat", CAHAYA_HANGAT, "#E5948280"),
    ("cahaya-kabut", CAHAYA_KABUT, "#8E76C852"),
]

# Urutan: (label, fg_gelap, bg_gelap, fg_cerah, bg_cerah)
STATUS = [
    ("Menunggu",     "#D0CBD6", "#FFFFFF1C", "#4E4759", "#ECE9F0"),
    ("Diverifikasi", "#8CD4FF", "#13344A", "#0369A1", "#E0F2FE"),
    ("Diproses",     "#F7CA79", "#3D2B14", "#A94A06", "#FEF3DC"),
    ("Selesai",      "#8CE5AE", "#143524", "#146C34", "#E2F5E9"),
    ("Ditolak",      "#FFA39E", "#421B22", "#B42318", "#FDE8E8"),
]

RADIUS = [("kecil", 8), ("sedang", 12), ("besar", 16), ("lebar", 20),
          ("kartu", 24), ("panel", 28), ("besar-32", 32),
          ("pil-28", 14), ("pil-40", 20), ("pil-48", 24), ("pil-52", 26),
          ("pil-56", 28), ("pil-68", 34)]
SPACING = [("4", 4), ("8", 8), ("12", 12), ("16", 16), ("20", 20), ("24", 24),
           ("32", 32), ("48", 48)]
TEKS = [("12", 12), ("14", 14), ("16", 16), ("20", 20), ("24", 24),
        ("28", 28), ("32", 32)]
TYPE_SCALE = [
    ("Judul besar", 32, "Semi Bold", 38, "Poppins"),
    ("Judul", 28, "Semi Bold", 34, "Poppins"),
    ("Subjudul", 20, "Semi Bold", 26, "Poppins"),
    ("Isi", 16, "Regular", 24, "Poppins"),
    ("Isi tebal", 16, "Semi Bold", 24, "Poppins"),
    ("Keterangan", 14, "Regular", 20, "Poppins"),
    ("Label", 12, "Semi Bold", 16, "Poppins"),
    ("Label kecil", 12, "Semi Bold", 16, "Poppins"),
]

# ── dokumen ──────────────────────────────────────────────────────────────────
run("file.new", {"name": "ASPIRA UI"})
run("page.rename", {"id": run("page.list")[0]["id"], "name": "01 · Fondasi & Token"})
for name in ("02 · Komponen", "03 · Layar Warga", "04 · Layar Admin"):
    run("page.add", {"name": name})

# Koleksi variabel: Gelap (default, Obsidian Plum Glass) & Cerah (Pearl Mauve Glass)
col = run("variable.createCollection", {"name": "M3 · ASPIRA", "modes": ["Gelap", "Cerah"]})["id"]
for name, dark, light in COLOUR_TOKENS:
    run("variable.create", {"collection": col, "name": "warna/" + name, "type": "color",
                            "values": {"Gelap": dark, "Cerah": light}})

garis_id = {v["name"]: v["id"] for v in run("variable.list")["variables"]}["warna/garis"]
teks_id = {v["name"]: v["id"] for v in run("variable.list")["variables"]}["warna/di-permukaan"]
for mode, alpha in (("Gelap", 0.08), ("Cerah", 0.08)):
    run("variable.set", {"variable": garis_id, "mode": mode,
                         "value": {"alpha": {"variable": teks_id, "opacity": alpha}}})

for label, dfg, _dbg, lfg, _lbg in STATUS:
    run("variable.create", {"collection": col, "name": "status/%s-teks" % label.lower(),
                            "type": "color", "values": {"Gelap": dfg, "Cerah": lfg}})
for label, _dfg, dbg, _lfg, lbg in STATUS:
    run("variable.create", {"collection": col, "name": "status/%s-wadah" % label.lower(),
                            "type": "color", "values": {"Gelap": dbg, "Cerah": lbg}})

for name, value in RADIUS:
    run("variable.create", {"collection": col, "name": "radius/" + name, "type": "number",
                            "value": value})
for name, value in SPACING:
    run("variable.create", {"collection": col, "name": "jarak/" + name, "type": "number",
                            "value": value})
for name, value in TEKS:
    run("variable.create", {"collection": col, "name": "teks/" + name, "type": "number",
                            "value": value})

# Token gerak & durasi (halus, responsif, tanpa lag atau pantulan berlebih)
EASE_SILK = {"customBezier": {"x1": 0.22, "y1": 1.0, "x2": 0.36, "y2": 1.0}}
EASE_TAB = {"customBezier": {"x1": 0.20, "y1": 0.90, "x2": 0.30, "y2": 1.0}}
EASE_SHEET = {"customBezier": {"x1": 0.16, "y1": 1.0, "x2": 0.30, "y2": 1.0}}
for name, value in (("halus", EASE_SILK), ("tab", EASE_TAB),
                    ("lembar", EASE_SHEET), ("keluar", "easeOut")):
    run("variable.create", {"collection": col, "name": "gerak/" + name,
                            "type": "easing", "value": value})
for name, ms in (("masuk", 280), ("tab", 220), ("lembar", 280), ("keluar", 180)):
    run("variable.create", {"collection": col, "name": "durasi/" + name,
                            "type": "number", "value": ms})

# Gaya teks (Poppins di seluruh UI: Semi Bold untuk judul/label, Regular untuk isi)
for name, size, weight, lh, fam in TYPE_SCALE:
    run("style.create", {"type": "text", "name": "Teks/" + name,
                         "value": {"fontFamily": fam, "fontSize": size,
                                   "fontStyle": weight, "lineHeight": "%dpx" % lh}})
run("style.create", {"type": "paint", "name": "Warna/Aksen", "value": [{"type": "solid", "color": PRIMER}]})
run("style.create", {"type": "paint", "name": "Warna/Kaca", "value": [{"type": "solid", "color": KACA}]})
run("style.create", {"type": "paint", "name": "Warna/Permukaan", "value": [{"type": "solid", "color": PERMUKAAN}]})
run("style.create", {"type": "effect", "name": "Elevasi/Kartu",
                     "value": [{"type": "dropShadow", "color": "#00000028",
                                "offset": [0, 10], "radius": 28, "spread": -4}]})
for st_nama, st_kind, st_dur in (("Gerak/Masuk Halus", "Opacity", 260),
                                 ("Gerak/Skala Lembut", "Scale", 260)):
    r_st = rpc("tools/call", {"name": "run_command", "arguments": {
        "command": "style.create",
        "params": {"type": "animation", "name": st_nama,
                   "value": {"kind": st_kind, "duration_ms": st_dur,
                             "delay_ms": 0,
                             "easing": {"CustomBezier": {"x1": 0.22, "y1": 1.0, "x2": 0.36, "y2": 1.0}}}},
    }})
    if r_st.get("isError"):
        run("style.create", {"type": "animation", "name": st_nama,
                             "value": {"kind": st_kind, "duration_ms": st_dur,
                                       "delay_ms": 0, "easing": "EaseOut"}})

run("design.configure", {"preset": "recommended", "grid": 4,
                         "radii": [8, 12, 16, 20, 24, 28, 32],
                         "brand": [PRIMER, DI_PRIMER]})

tool("save_file", {"path": os.path.join(DESAIN, "aspira-ui.figcraft")})
print("fondasi glassmorphism siap:", run("page.list"))
