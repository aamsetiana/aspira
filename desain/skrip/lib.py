#!/usr/bin/env python3
"""Helpers untuk membangun `desain/aspira-ui.figcraft` lewat FigCraft MCP (headless).

Bahasa visual: Obsidian Plum Glass (mode default Gelap) & Pearl Mauve Glass (Cerah).
Permukaan kaca buram (backgroundBlur + rim tipis 1 px) di atas cahaya ambient
rose-plum lembut, tipografi Poppins (Semi Bold / Regular), ikon vektor modern
bersudut bulat, dock terpadu + di tengah, dan status berlabel teks (RANCANGAN §7.3 & §13).
"""
import json, os, subprocess

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
DESAIN = os.path.join(REPO, "desain")
ASET = os.path.join(DESAIN, "aset")
CLI = "/Applications/FigCraft.app/Contents/MacOS/figcraft-cli"

_p = None
_id = 0


def start():
    global _p, _id
    _p = subprocess.Popen(
        [CLI, "mcp", "--headless",
         "--automation-read-root", DESAIN,
         "--automation-write-root", DESAIN],
        stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
        text=True, bufsize=1)
    _id = 0
    rpc("initialize", {"protocolVersion": "2025-06-18", "capabilities": {},
                       "clientInfo": {"name": "aspira-build", "version": "1"}})
    _p.stdin.write(json.dumps({"jsonrpc": "2.0", "method": "notifications/initialized"}) + "\n")
    _p.stdin.flush()


def rpc(method, params):
    global _id
    _id += 1
    _p.stdin.write(json.dumps({"jsonrpc": "2.0", "id": _id, "method": method,
                               "params": params}) + "\n")
    _p.stdin.flush()
    while True:
        line = _p.stdout.readline()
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


def node(**kw):
    r = tool("create_node", kw)
    return r["id"] if isinstance(r, dict) else r


def setp(ids, **props):
    return tool("set_properties", {"ids": ids if isinstance(ids, list) else [ids],
                                   "props": props})


def frame(parent, x, y, w, h, name, **props):
    cr = props.get("cornerRadius", 0)
    max_cr = max(cr) if isinstance(cr, (list, tuple)) else cr
    if isinstance(max_cr, (int, float)) and max_cr >= 12 and "cornerSmoothing" not in props:
        props["cornerSmoothing"] = 0.75
    return node(type="frame", parent=parent, x=x, y=y, width=w, height=h,
                name=name, props=props)


def rect(parent, x, y, w, h, name, **props):
    return node(type="rectangle", parent=parent, x=x, y=y, width=w, height=h,
                name=name, props=props)


def ellipse(parent, x, y, w, h, name, **props):
    return node(type="ellipse", parent=parent, x=x, y=y, width=w, height=h,
                name=name, props=props)


WEIGHTS = {"Thin": 100, "ExtraLight": 200, "Light": 300, "Regular": 400,
           "Medium": 500, "Semi Bold": 600, "SemiBold": 600, "Bold": 700,
           "ExtraBold": 800, "Black": 900}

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

# Alias kompatibilitas untuk skrip lama
HERO, DI_HERO, DI_HERO_LEMAH = KACA_MAWAR, DI_PERMUKAAN, LEMAH
HERO_TOMBOL, DI_HERO_TOMBOL = "#FFFFFF", DI_FOTO_TERANG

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

STATUS = [
    ("Menunggu",     "#D0CBD6", "#FFFFFF1C", "#4E4759", "#ECE9F0"),
    ("Diverifikasi", "#8CD4FF", "#13344A", "#0369A1", "#E0F2FE"),
    ("Diproses",     "#F7CA79", "#3D2B14", "#A94A06", "#FEF3DC"),
    ("Selesai",      "#8CE5AE", "#143524", "#146C34", "#E2F5E9"),
    ("Ditolak",      "#FFA39E", "#421B22", "#B42318", "#FDE8E8"),
]
ST = {s[0]: (s[1], s[2]) for s in STATUS}

RADIUS = [("kecil", 8), ("sedang", 12), ("besar", 16), ("lebar", 20),
          ("kartu", 24), ("panel", 28), ("besar-32", 32),
          ("pil-28", 14), ("pil-40", 20), ("pil-48", 24), ("pil-52", 26),
          ("pil-56", 28), ("pil-68", 34)]
RADIUS_SKALA = [8, 12, 16, 20, 24, 28, 32]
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
DEFAULT_LH = {32: 38, 28: 34, 24: 30, 20: 26, 16: 24, 14: 20, 12: 16}


def text(parent, x, y, s, size=14, weight="Regular", color=DI_PERMUKAAN,
         name=None, w=None, lh=None, align=None, family=None, **extra):
    # Tipografi seragam Poppins: Semi Bold (600) untuk penekanan, Regular (400) untuk isi.
    fam = family or "Poppins"
    props = {"fontFamily": fam,
             "fontSize": size,
             "fontWeight": WEIGHTS.get(weight, weight),
             "fill": color}
    final_lh = lh if lh is not None else DEFAULT_LH.get(size)
    if final_lh is not None:
        props["lineHeight"] = final_lh
    if align:
        props["textAlign"] = align
    props.update(extra)
    kw = dict(type="text", parent=parent, x=x, y=y, text=s,
              name=name or s.split("\n")[0][:28], props=props)
    if w is not None:
        kw["width"] = w
    return node(**kw)


def hstack(parent, x, y, h, name, gap=0, pad=0, w=None, **props):
    p = dict(layout="horizontal", gap=gap, padding=pad, sizingV="fixed", **props)
    if w is None and "sizingH" not in props:
        p["sizingH"] = "hug"
    kw = dict(type="frame", parent=parent, x=x, y=y, height=h, name=name, props=p)
    if w is not None:
        kw["width"] = w
    return node(**kw)


def vstack(parent, x, y, w, name, gap=0, pad=0, h=None, **props):
    p = dict(layout="vertical", gap=gap, padding=pad, sizingH="fixed", **props)
    if h is None and "sizingV" not in props:
        p["sizingV"] = "hug"
    kw = dict(type="frame", parent=parent, x=x, y=y, width=w, name=name, props=p)
    if h is not None:
        kw["height"] = h
    return node(**kw)


# ── ikon: vector path 24×24 modern (gaya Lucide/Solar, sudut bulat) ───────────
IKON = {
    "beranda": "M4.5 10.5 L11.1 5.1 C11.6 4.7 12.4 4.7 12.9 5.1 L19.5 10.5 C19.8 10.8 20 11.2 20 11.7 V18 C20 19.1 19.1 20 18 20 H6 C4.9 20 4 19.1 4 18 V11.7 C4 11.2 4.2 10.8 4.5 10.5 Z M9.5 20 V15.5 C9.5 14.4 10.4 13.5 11.5 13.5 H12.5 C13.6 13.5 14.5 14.4 14.5 15.5 V20",
    "peta": "M3.5 6.8 C3.5 6.1 4 5.5 4.7 5.3 L9 4 L15 6 L19.3 4.6 C19.9 4.4 20.5 4.9 20.5 5.5 V17.2 C20.5 17.9 20 18.5 19.3 18.7 L15 20 L9 18 L4.7 19.4 C4.1 19.6 3.5 19.1 3.5 18.5 Z M9 4.2 V17.8 M15 6.2 V19.8",
    "plus": "M12 5.5 V18.5 M5.5 12 H18.5",
    "hati": "M12 20.2 C12 20.2 4.2 15.2 4.2 9.6 C4.2 6.8 6.4 4.8 9 4.8 C10.6 4.8 11.5 5.7 12 6.7 C12.5 5.7 13.4 4.8 15 4.8 C17.6 4.8 19.8 6.8 19.8 9.6 C19.8 15.2 12 20.2 12 20.2 Z",
    "profil": "M12 11.5 C14.2 11.5 16 9.7 16 7.5 C16 5.3 14.2 3.5 12 3.5 C9.8 3.5 8 5.3 8 7.5 C8 9.7 9.8 11.5 12 11.5 Z M5 19.8 C5.6 16.5 8.5 14.5 12 14.5 C15.5 14.5 18.4 16.5 19 19.8",
    "cari": "M11 18 C14.9 18 18 14.9 18 11 C18 7.1 14.9 4 11 4 C7.1 4 4 7.1 4 11 C4 14.9 7.1 18 11 18 Z M16.3 16.3 L20 20",
    "saring": "M4 7 H10 M14 7 H20 M12 9 A2 2 0 1 0 12 5 A2 2 0 1 0 12 9 M4 17 H14 M18 17 H20 M16 19 A2 2 0 1 0 16 15 A2 2 0 1 0 16 19",
    "panah": "M5 12 H18.5 M13 6.5 L18.5 12 L13 17.5",
    "kanan": "M9.5 7.5 L14 12 L9.5 16.5",
    "kembali": "M19 12 H5.5 M11 6.5 L5.5 12 L11 17.5",
    "tutup": "M6.5 6.5 L17.5 17.5 M17.5 6.5 L6.5 17.5",
    "kamera": "M4 9 C4 7.9 4.9 7 6 7 H8.2 L9.6 5.2 C9.9 4.8 10.4 4.5 11 4.5 H13 C13.6 4.5 14.1 4.8 14.4 5.2 L15.8 7 H18 C19.1 7 20 7.9 20 9 V17.5 C20 18.6 19.1 19.5 18 19.5 H6 C4.9 19.5 4 18.6 4 17.5 Z M12 16.5 C13.9 16.5 15.5 14.9 15.5 13 C15.5 11.1 13.9 9.5 12 9.5 C10.1 9.5 8.5 11.1 8.5 13 C8.5 14.9 10.1 16.5 12 16.5 Z",
    "centang": "M5 12.5 L9.8 17.3 L19 7.2",
    "jam": "M12 20 C16.4 20 20 16.4 20 12 C20 7.6 16.4 4 12 4 C7.6 4 4 7.6 4 12 C4 16.4 7.6 20 12 20 Z M12 7.5 V12 L15.2 13.8",
    "lokasi": "M12 20.8 C12 20.8 18.8 15 18.8 10.2 C18.8 6.4 15.8 3.5 12 3.5 C8.2 3.5 5.2 6.4 5.2 10.2 C5.2 15 12 20.8 12 20.8 Z M12 12.8 C13.4 12.8 14.5 11.7 14.5 10.3 C14.5 8.9 13.4 7.8 12 7.8 C10.6 7.8 9.5 8.9 9.5 10.3 C9.5 11.7 10.6 12.8 12 12.8 Z",
    "grafik": "M4.5 19.5 H19.5 M6.5 16.5 V12.5 C6.5 11.9 6.9 11.5 7.5 11.5 H8.5 C9.1 11.5 9.5 11.9 9.5 12.5 V16.5 M11 16.5 V8.5 C11 7.9 11.4 7.5 12 7.5 H13 C13.6 7.5 14 7.9 14 8.5 V16.5 M15.5 16.5 V5.5 C15.5 4.9 15.9 4.5 16.5 4.5 H17.5 C18.1 4.5 18.5 4.9 18.5 5.5 V16.5",
    "dokumen": "M14 3.5 H7.5 C6.1 3.5 5 4.6 5 6 V18 C5 19.4 6.1 20.5 7.5 20.5 H16.5 C17.9 20.5 19 19.4 19 18 V8.5 L14 3.5 Z M14 3.5 V8.5 H19 M8.5 13 H15.5 M8.5 16.5 H13.5",
    "pengaturan": "M12 15 A3 3 0 1 0 12 9 A3 3 0 1 0 12 15 M12 3.5 V5.5 M12 18.5 V20.5 M3.5 12 H5.5 M18.5 12 H20.5 M6 6 L7.4 7.4 M16.6 16.6 L18 18 M18 6 L16.6 7.4 M7.4 16.6 L6 18 M12 18.5 A6.5 6.5 0 1 0 12 5.5 A6.5 6.5 0 1 0 12 18.5",
    "tambah": "M12 5.5 V18.5 M5.5 12 H18.5",
    "bulan": "M19.8 14.5 C18.6 15.1 17.2 15.4 15.8 15.4 C11.4 15.4 7.8 11.8 7.8 7.4 C7.8 6 8.1 4.6 8.7 3.5 C5.7 4.8 3.6 7.8 3.6 11.3 C3.6 16 7.4 19.8 12.1 19.8 C15.6 19.8 18.6 17.7 19.8 14.5 Z",
    "lonceng": "M18 15.5 V10 C18 6.7 15.3 4 12 4 C8.7 4 6 6.7 6 10 V15.5 C5.4 16.4 4.6 17.2 4.2 17.6 C4 17.9 4.2 18.3 4.6 18.3 H19.4 C19.8 18.3 20 17.9 19.8 17.6 C19.4 17.2 18.6 16.4 18 15.5 Z M10 20.3 C10.6 21 11.3 21.3 12 21.3 C12.7 21.3 13.4 21 14 20.3",
    "tanya": "M12 20 C16.4 20 20 16.4 20 12 C20 7.6 16.4 4 12 4 C7.6 4 4 7.6 4 12 C4 16.4 7.6 20 12 20 Z M9.6 9.5 C9.9 8.3 10.9 7.6 12.1 7.6 C13.5 7.6 14.5 8.5 14.5 9.8 C14.5 11.2 12.5 11.7 12.1 12.8 V13.5 M12 16.5 V16.6",
    "keluar": "M15 16.5 L19.5 12 L15 7.5 M19.5 12 H9.5 M12.5 4.5 H7 C5.6 4.5 4.5 5.6 4.5 7 V17 C4.5 18.4 5.6 19.5 7 19.5 H12.5",
    "jalan": "M5.5 19.5 L8.8 5 C9 4.4 9.5 4 10.1 4 H13.9 C14.5 4 15 4.4 15.2 5 L18.5 19.5 M12 7.5 V9.5 M12 12.5 V14.8 M12 17.8 V19.5",
    "lampu": "M9.5 18 H14.5 M10.5 20.5 H13.5 M9 15 C9 13.7 8.4 12.8 7.6 12 C6.6 11 6 9.6 6 8.2 C6 5.2 8.7 3.5 12 3.5 C15.3 3.5 18 5.2 18 8.2 C18 9.6 17.4 11 16.4 12 C15.6 12.8 15 13.7 15 15 Z",
    "sampah": "M4.5 7 H19.5 M9.5 7 V5 C9.5 4.4 9.9 4 10.5 4 H13.5 C14.1 4 14.5 4.4 14.5 5 V7 M6.5 7 L7.5 18.2 C7.6 19.2 8.4 20 9.4 20 H14.6 C15.6 20 16.4 19.2 16.5 18.2 L17.5 7 M10 11 V16 M14 11 V16",
    "air": "M12 3.5 C12 3.5 6 10.4 6 14.4 C6 17.7 8.7 20.4 12 20.4 C15.3 20.4 18 17.7 18 14.4 C18 10.4 12 3.5 12 3.5 Z",
    "suara": "M4.5 10.5 C4.5 9.7 5.2 9 6 9 H8.8 L14.4 5.2 C15 4.8 15.8 5.2 15.8 6 V18 C15.8 18.8 15 19.2 14.4 18.8 L8.8 15 H6 C5.2 15 4.5 14.3 4.5 13.5 Z M18.4 9.2 C19.4 10.5 19.4 13.5 18.4 14.8 M20.6 7 C22.3 9.7 22.3 14.3 20.6 17",
    "kirim": "M4 11.4 L19.6 4.8 C20.1 4.6 20.6 5.1 20.4 5.6 L15.6 19.6 C15.4 20.2 14.6 20.2 14.3 19.6 L11.4 13.6 L4.4 12.7 C3.8 12.6 3.5 11.7 4 11.4 Z M11.4 13.6 L19.8 5.2",
    "gembok": "M6 12 C6 10.9 6.9 10 8 10 H16 C17.1 10 18 10.9 18 12 V18 C18 19.1 17.1 20 16 20 H8 C6.9 20 6 19.1 6 18 Z M8.5 10 V7.5 C8.5 5.6 10.1 4 12 4 C13.9 4 15.5 5.6 15.5 7.5 V10",
    "telepon": "M6.5 4.5 H10 L11.5 8.5 L9.2 10 C10.4 12.2 11.8 13.6 14 14.8 L15.5 12.5 L19.5 14 V17.5 C19.5 18.6 18.6 19.5 17.5 19.5 C10.6 19.5 4.5 13.4 4.5 6.5 C4.5 5.4 5.4 4.5 6.5 4.5 Z",
    "pengguna": "M5 19 C5 15.8 7.8 14 11 14 C14.2 14 17 15.8 17 19 M11 11 A3.2 3.2 0 1 0 11 4.6 A3.2 3.2 0 1 0 11 11 M17.5 14.5 C19.5 15 21 16.5 21 19 M16.5 10.6 A2.6 2.6 0 1 0 16.5 5.4",
    "perisai": "M12 3.5 L18.5 6.2 C19.1 6.4 19.5 7 19.5 7.7 V11.8 C19.5 16.1 16.3 19.2 12 20.5 C7.7 19.2 4.5 16.1 4.5 11.8 V7.7 C4.5 7 4.9 6.4 5.5 6.2 Z M9 12.2 L11.1 14.3 L15.2 9.8",
    "bagikan": "M18 8 A3 3 0 1 0 18 2 A3 3 0 1 0 18 8 M6 15 A3 3 0 1 0 6 9 A3 3 0 1 0 6 15 M18 22 A3 3 0 1 0 18 16 A3 3 0 1 0 18 22 M8.6 10.6 L15.4 6.4 M8.6 13.4 L15.4 17.6",
    "kalender": "M4 7 C4 5.9 4.9 5 6 5 H18 C19.1 5 20 5.9 20 7 V18 C20 19.1 19.1 20 18 20 H6 C4.9 20 4 19.1 4 18 Z M4 10 H20 M8 3 V6.5 M16 3 V6.5",
    "info": "M12 20 C16.4 20 20 16.4 20 12 C20 7.6 16.4 4 12 4 C7.6 4 4 7.6 4 12 C4 16.4 7.6 20 12 20 Z M12 11.5 V16 M12 8.2 V8.3",
    "bintang": "M12 4 L14.4 9 L19.8 9.8 L15.9 13.6 L16.8 19 L12 16.4 L7.2 19 L8.1 13.6 L4.2 9.8 L9.6 9 Z",
    "lapis": "M12 3.6 L20.4 7.9 L12 12.2 L3.6 7.9 Z M4.6 12 L12 15.9 L19.4 12 M4.6 16.1 L12 20 L19.4 16.1",
    "kompas": "M12 20.4 C16.6 20.4 20.4 16.6 20.4 12 C20.4 7.4 16.6 3.6 12 3.6 C7.4 3.6 3.6 7.4 3.6 12 C3.6 16.6 7.4 20.4 12 20.4 Z M15.6 8.4 L13.8 13.8 L8.4 15.6 L10.2 10.2 Z",
    "target": "M12 19.6 C16.2 19.6 19.6 16.2 19.6 12 C19.6 7.8 16.2 4.4 12 4.4 C7.8 4.4 4.4 7.8 4.4 12 C4.4 16.2 7.8 19.6 12 19.6 Z M12 14.4 C13.3 14.4 14.4 13.3 14.4 12 C14.4 10.7 13.3 9.6 12 9.6 C10.7 9.6 9.6 10.7 9.6 12 C9.6 13.3 10.7 14.4 12 14.4 Z M12 2.4 V5.6 M12 18.4 V21.6 M2.4 12 H5.6 M18.4 12 H21.6",
    "mata": "M2.8 12 C4.8 7.8 8.2 6 12 6 C15.8 6 19.2 7.8 21.2 12 C19.2 16.2 15.8 18 12 18 C8.2 18 4.8 16.2 2.8 12 Z M12 14.6 A2.6 2.6 0 1 0 12 9.4 A2.6 2.6 0 1 0 12 14.6",
    "mata-tutup": "M3.5 3.5 L20.5 20.5 M10.6 6.2 C11.1 6.1 11.5 6 12 6 C15.8 6 19.2 7.8 21.2 12 C20.4 13.6 19.4 14.9 18.2 15.9 M6.2 8.2 C4.8 9.2 3.7 10.5 2.8 12 C4.8 16.2 8.2 18 12 18 C13.5 18 14.9 17.7 16.2 17.1",
}


def ikon(parent, x, y, ukuran, nama, warna, tebal=1.75, label=None):
    # Jaga proporsi asli vektor sempit agar chevron 'kanan' tetap ramping (bukan > melebar).
    lebar = max(6, round(ukuran * 0.55)) if nama == "kanan" else ukuran
    return node(type="vector", parent=parent, x=x, y=y, width=lebar, height=ukuran,
                name=label or ("Ikon " + nama), path=IKON[nama],
                props={"stroke": warna, "strokeWeight": tebal,
                       "strokeCap": "round", "strokeJoin": "round",
                       "fill": "transparent"})


# ── efek kaca buram & cahaya ambient (ringan & mulus tanpa lag) ───────────────
def latar_cahaya(parent, w, h, pola="atas"):
    """Tiga bola mesh aurora bernama seragam agar selaras Flutter & smartAnimate mulus.

    Siluet identik dengan `AspiraAmbientBackdrop`:
      1. Rose-plum di kiri atas (`cahaya-plum`)
      2. Peach-rose hangat di kanan atas (`cahaya-hangat`)
      3. Lavender mist di kiri bawah (`cahaya-kabut`)
    """
    geser = {
        "atas": (0, 0),
        "kanan": (20, 12),
        "penuh": (-10, 16),
        "admin": (0, 0),
    }.get(pola, (12, -8))
    dx, dy = geser

    if h < 400:
        br = 68
        orbs = (
            ("Cahaya ambient 1", -round(w * 0.16), -round(h * 0.35),
             round(w * 0.65), round(h * 1.10), CAHAYA_PLUM, br),
            ("Cahaya ambient 2", round(w * 0.50), -round(h * 0.08),
             round(w * 0.62), round(h * 1.05), CAHAYA_HANGAT, br),
            ("Cahaya ambient 3", -round(w * 0.14), round(h * 0.45),
             round(w * 0.58), round(h * 0.90), CAHAYA_KABUT, br),
        )
    elif w >= 600:
        br = 120
        orbs = (
            ("Cahaya ambient 1", -120 + dx, -120 + dy,
             round(w * 0.52), round(h * 0.58), CAHAYA_PLUM, br),
            ("Cahaya ambient 2", round(w * 0.56) - dx, round(h * 0.08) + dy,
             round(w * 0.48), round(h * 0.54), CAHAYA_HANGAT, br),
            ("Cahaya ambient 3", -100 + dx, round(h * 0.56) - dy,
             round(w * 0.46), round(h * 0.50), CAHAYA_KABUT, br),
        )
    else:
        br = 92
        orbs = (
            ("Cahaya ambient 1", -110 + dx, -90 + dy,
             380, 420, CAHAYA_PLUM, br),
            ("Cahaya ambient 2", w - 220 - dx, 90 + dy,
             340, 380, CAHAYA_HANGAT, br),
            ("Cahaya ambient 3", -110 + dx, h - 250 - dy,
             340, 340, CAHAYA_KABUT, br),
        )
    for nm, ox, oy, ow, oh, col, b in orbs:
        el = ellipse(parent, ox, oy, ow, oh, nm, fill=col)
        setp([el], effects=[{"type": "layerBlur", "radius": b}])


def efek_kaca(nid, blur=18, bayang=True, rim=True):
    """Kaca buram ringan: backgroundBlur hanya bila blur > 0 agar bebas lag."""
    eff = []
    if blur and blur > 0:
        eff.append({"type": "backgroundBlur", "radius": blur})
    if rim:
        eff.append({"type": "innerShadow", "offset": [0, 1], "radius": 1,
                    "spread": 0, "color": "#FFFFFF22"})
    if bayang:
        eff.append({"type": "dropShadow", "offset": [0, 10], "radius": 28,
                    "spread": -6, "color": "#0000002B"})
    if eff:
        return setp([nid], effects=eff)
    return None


def kartu_kaca(parent, x, y, w, h, name, isi=KACA, radius=24, blur=18,
               bayang=True, **props):
    """Kartu kaca buram dengan rim tipis 1 px (KACA_GARIS)."""
    p = dict(fill=isi, cornerRadius=radius, stroke=KACA_GARIS, strokeWeight=1,
             sizingH="fixed", sizingV="fixed" if h is not None else "hug")
    p.update(props)
    k = frame(parent, x, y, w, h, name, **p)
    efek_kaca(k, blur=blur, bayang=bayang, rim=True)
    return k


def tombol_ikon_kaca(parent, x, y, d, nama, warna=DI_PERMUKAAN, isi=KACA,
                     tebal=1.75, label=None, blur=0):
    """Tombol ikon bulat kaca 48×48 dp dengan rim tipis 1 px (ringan tanpa blur bersarang)."""
    b = frame(parent, x, y, d, d, label or ("Tombol ikon — " + nama), fill=isi,
              cornerRadius=d / 2, stroke=KACA_GARIS, strokeWeight=1,
              layout="horizontal", mainAlign="center", crossAlign="center",
              sizingH="fixed", sizingV="fixed")
    efek_kaca(b, blur=blur, bayang=False, rim=True)
    ikon(b, 0, 0, round(d * 0.42), nama, warna, tebal)
    return b


def tombol_ikon(parent, x, y, d, nama, warna=DI_PERMUKAAN, isi=KACA,
                garis=None, tebal=1.75, elevasi=True, blur=0):
    """Alias seragam tombol ikon bulat kaca."""
    return tombol_ikon_kaca(parent, x, y, d, nama, warna=warna, isi=isi,
                            tebal=tebal, blur=blur)


# ── navigasi mengapung kaca terpadu (+ di tengah) ─────────────────────────────
def navbar_dock(parent, x, y, w=358, aktif="beranda"):
    """Satu kapsul dock kaca mengapung berisi 4 tab + tombol + tepat di tengah."""
    dock = frame(parent, x, y, w, 68, "Navigasi dock", fill=KACA,
                 cornerRadius=34, stroke=KACA_GARIS, strokeWeight=1,
                 layout="horizontal", gap=4, padding=[8, 8, 8, 8],
                 sizingH="fixed", sizingV="fixed", mainAlign="spaceBetween",
                 crossAlign="center")
    efek_kaca(dock, blur=20, bayang=True, rim=True)
    setp([dock], constraints={"horizontal": "center", "vertical": "bottom"})

    def tambah_tab(kode, label):
        on = (kode == aktif)
        slot = frame(dock, 0, 0, 66, 52, "Tab " + kode,
                     fill=KACA_TEBAL if on else "transparent",
                     cornerRadius=26, layout="vertical", gap=0,
                     padding=[4, 4, 4, 4], mainAlign="center",
                     crossAlign="center", sizingH="fixed", sizingV="fixed")
        if on:
            setp(slot, stroke=KACA_GARIS, strokeWeight=1)
        ikon(slot, 0, 0, 18, kode, DI_PERMUKAAN if on else LEMAH,
             tebal=1.95 if on else 1.65)
        text(slot, 0, 0, label, size=12,
             weight="Semi Bold" if on else "Regular",
             color=DI_PERMUKAAN if on else LEMAH, align="center", w=60,
             name="Label " + kode)

    tambah_tab("beranda", "Beranda")
    tambah_tab("peta", "Peta")

    cta = frame(dock, 0, 0, 52, 52, "Lapor tengah", fill=PRIMER, cornerRadius=26,
                layout="horizontal", mainAlign="center", crossAlign="center",
                sizingH="fixed", sizingV="fixed")
    bayangan_primer(cta, alpha=0.26)
    ikon(cta, 0, 0, 22, "plus", DI_PRIMER, tebal=2.2, label="Ikon lapor tengah")

    tambah_tab("hati", "Aspirasi")
    tambah_tab("profil", "Profil")
    return dock


# ── foto & scrim ──────────────────────────────────────────────────────────────
def logo_aspira(parent, x, y, lebar, di_foto=False):
    """Sisipkan vektor resmi. Di atas foto gelap, warna merek selalu tetap."""
    tinggi = lebar * 200 / 776
    sumber = os.path.join(ASET, "logo-aspira", "aspira-horizontal-gelap")
    if di_foto:
        return run("image.place", {"path": sumber + ".png", "parent": parent,
                                   "x": x, "y": y, "width": lebar, "height": tinggi,
                                   "mode": "fit", "name": "Logo ASPIRA"})["id"]
    # Impor sebagai path agar bind.py mengikat simbol dan tulisan ke tema.
    with open(sumber + ".svg", encoding="utf-8") as f:
        svg = f.read().replace('width="776" height="200"',
                               f'width="{lebar}" height="{tinggi}"')
    svg = svg.replace("#FFFFFF", DI_PERMUKAAN)
    kotak = rect(parent, x, y, lebar, tinggi, "Logo ASPIRA", fill="transparent")
    logo = run("edit.pasteReplace", {"ids": [kotak], "svg": svg})["ids"][0]
    setp(logo, name="Logo ASPIRA")
    return logo


def logo_orb_aspira(parent, x, y, ukuran=88):
    """Emblem orb kaca bercahaya ASPIRA dengan cincin orbital & simbol vektor tajam."""
    wadah_w = round(ukuran * 2.0)
    wadah_h = round(ukuran * 1.44)
    cx = wadah_w / 2
    cy = wadah_h / 2
    wadah = frame(parent, x, y, wadah_w, wadah_h, "Orb ASPIRA",
                  fill="transparent", clip=False, sizingH="fixed", sizingV="fixed")

    # 2 cincin orbital konsentris tipis
    for idx, rasio in enumerate((1.72, 1.32), start=1):
        d_c = round(ukuran * rasio)
        cincin = frame(wadah, cx - d_c / 2, cy - d_c / 2, d_c, d_c,
                       "Cincin orbital %d" % idx, fill="transparent",
                       cornerRadius=d_c / 2, stroke=KACA_GARIS, strokeWeight=1,
                       sizingH="fixed", sizingV="fixed")
        setp([cincin], opacity=0.48 if idx == 1 else 0.78)

    # Aura pendaran lembut di belakang orb
    d_aura = round(ukuran * 1.48)
    aura = ellipse(wadah, cx - d_aura / 2, cy - d_aura / 2, d_aura, d_aura,
                   "Aura orb ASPIRA", fill="#9E64AF")
    setp([aura], fills=[{"type": "radialGradient",
                         "stops": ["#9E64AF58", "#9E64AF1E", "#9E64AF00"]}],
         effects=[{"type": "layerBlur", "radius": 24}])

    # Bola kaca Obsidian Plum
    bola = frame(wadah, cx - ukuran / 2, cy - ukuran / 2, ukuran, ukuran,
                 "Bola orb ASPIRA", fill="#241333", cornerRadius=ukuran / 2,
                 stroke="#F3DBF7CC", strokeWeight=1.25, clip=True,
                 sizingH="fixed", sizingV="fixed")
    setp([bola], fills=[{"type": "radialGradient",
                         "stops": [
                             {"color": "#140B1D", "position": 0.0},
                             {"color": "#241333", "position": 0.56},
                             {"color": "#633C76", "position": 0.85},
                             {"color": "#ECD2EE", "position": 1.0},
                         ]}],
         effects=[
             {"type": "innerShadow", "offset": [0, 2], "radius": 6,
              "spread": 0, "color": "#F7E2FB99"},
             {"type": "dropShadow", "offset": [0, 8], "radius": 22,
              "spread": -2, "color": "#00000066"},
         ])

    # Kilau kaca atas halus
    kw, kh = round(ukuran * 0.58), round(ukuran * 0.30)
    kilau = ellipse(bola, (ukuran - kw) / 2 - 4, round(ukuran * 0.12), kw, kh,
                    "Kilau orb", fill="#F9EEFB")
    setp([kilau], fills=[{"type": "radialGradient",
                          "stops": ["#F9EEFB54", "#E8CEF000"]}])

    # Simbol vektor ASPIRA (A + balon percakapan) berwarna mutiara tetap
    sym_w = round(ukuran * 0.44)
    sym_h = round(sym_w * 736 / 800)
    sx = (ukuran - sym_w) / 2
    sy = (ukuran - sym_h) / 2 - 1
    sumber_sym = os.path.join(ASET, "logo-aspira", "aspira-simbol-plum.svg")
    with open(sumber_sym, encoding="utf-8") as f:
        svg = f.read().replace('width="824" height="760"',
                               f'width="{sym_w}" height="{sym_h}"')
    svg = svg.replace("#5B3A63", "#FAF5FC")
    kotak = rect(bola, sx, sy, sym_w, sym_h, "Simbol orb ASPIRA", fill="transparent")
    simbol = run("edit.pasteReplace", {"ids": [kotak], "svg": svg})["ids"][0]
    setp(simbol, name="Simbol orb ASPIRA")
    return wadah


def ikon_google(parent, x, y, ukuran=18):
    """Lambang G 4 warna resmi Google sebagai vektor tajam."""
    svg = (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{ukuran}" height="{ukuran}" viewBox="0 0 24 24">'
        '<path fill="#EA4335" d="M12 5.04c1.66 0 3.15.57 4.32 1.69l3.24-3.24C17.6 1.66 15.05.5 12 .5 7.46.5 3.55 3.1 1.64 6.91l3.77 2.93C6.3 7.16 8.91 5.04 12 5.04z"/>'
        '<path fill="#4285F4" d="M23.49 12.27c0-.79-.07-1.54-.19-2.27H12v4.51h6.47c-.29 1.48-1.14 2.73-2.4 3.58l3.71 2.88c2.16-2 3.71-4.94 3.71-8.7z"/>'
        '<path fill="#FBBC05" d="M5.41 14.16A7.01 7.01 0 0 1 5.04 12c0-.75.13-1.48.37-2.16L1.64 6.91A11.48 11.48 0 0 0 .5 12c0 1.85.44 3.6 1.14 5.09l3.77-2.93z"/>'
        '<path fill="#34A853" d="M12 23.5c3.05 0 5.61-1.01 7.48-2.73l-3.71-2.88c-1.01.68-2.3 1.09-3.77 1.09-3.09 0-5.7-2.12-6.59-4.96l-3.77 2.93C3.55 20.9 7.46 23.5 12 23.5z"/>'
        '</svg>'
    )
    kotak = rect(parent, x, y, ukuran, ukuran, "Ikon Google", fill="transparent")
    g = run("edit.pasteReplace", {"ids": [kotak], "svg": svg})["ids"][0]
    setp(g, name="Ikon Google")
    return g


def foto(parent, x, y, w, h, nama, berkas, radius=0):
    f = frame(parent, x, y, w, h, nama, fill=VARIAN, cornerRadius=radius, clip=True,
              sizingH="fixed", sizingV="fixed")
    run("image.place", {"path": os.path.join(ASET, berkas), "parent": f,
                        "x": 0, "y": 0, "width": w, "height": h,
                        "mode": "crop", "name": "Isi " + nama})
    return f


def foto_pudar(parent, x, y, w, h, nama, berkas, pudar=0.58, akhir=0.78,
               scrim=((0.00, "#0E0C1300"), (0.16, "#0E0C1338"), (0.30, "#0E0C13B8"),
                      (0.46, "#0E0C13D9"), (0.56, "#0E0C13CC"), (0.66, "#0E0C1366"),
                      (0.78, "#0E0C1300"))):
    """Foto hero yang tepi bawahnya meluruh ke latar (mask gradien alpha).

    `Lapisan pudar` (anak pertama) memuat mask + gambar + scrim; karena mask
    hanya berlaku di dalam frame itu, teks/lencana yang diletakkan sesudahnya
    di frame `nama` tetap tajam.

    - `pudar` (0–1) = posisi mulai meluruh, `akhir` = posisi alpha 0. Mask
      dibuat ber-easing (turun cepat lalu ekor panjang) supaya peralihannya
      terasa seperti gradasi, bukan garis.
    - `scrim` = daftar `(posisi, warna)` gradien gelap di atas foto. Scrim
      memuncak di belakang slogan lalu habis sebelum zona pudar, jadi di mode
      Cerah tidak ada pita kelabu dan di mode Gelap foto menyatu ke permukaan.
    """
    f = frame(parent, x, y, w, h, nama, fill="transparent", clip=False,
              sizingH="fixed", sizingV="fixed")
    lap = frame(f, 0, 0, w, h, "Lapisan pudar", fill="transparent", clip=True,
                sizingH="fixed", sizingV="fixed")
    m = rect(lap, 0, 0, w, h, "Mask pudar", fill="#FFFFFF")
    p1 = pudar + (akhir - pudar) * 0.34
    p2 = pudar + (akhir - pudar) * 0.70
    setp([m], isMask=True, maskType="alpha",
         fills=[{"type": "linearGradient", "from": [0.5, 0.0], "to": [0.5, 1.0],
                 "stops": [{"color": "#FFFFFFFF", "position": 0.0},
                           {"color": "#FFFFFFFF", "position": pudar},
                           {"color": "#FFFFFFB8", "position": p1},
                           {"color": "#FFFFFF2E", "position": p2},
                           {"color": "#FFFFFF00", "position": akhir}]}])
    run("image.place", {"path": os.path.join(ASET, berkas), "parent": lap,
                        "x": 0, "y": 0, "width": w, "height": h,
                        "mode": "crop", "name": "Isi " + nama})
    sc = rect(lap, 0, 0, w, h, "Scrim pudar", fill="#000000")
    setp([sc], fills=[{"type": "linearGradient", "from": [0.5, 0.0],
                       "to": [0.5, 1.0],
                       "stops": [{"color": c, "position": pos} for pos, c in scrim]}])
    return f

def scrim(parent, x, y, w, h, nama="Scrim", akhir="#140D19E0"):
    """Gradien lembut bernuansa plum-gelap agar teks putih di atas foto selalu terbaca."""
    r = rect(parent, x, y, w, h, nama, fill="#000000")
    setp([r], fills=[{"type": "linearGradient", "stops": ["#00000000", akhir]}])
    return r


# ── komponen kecil yang dipakai berulang ─────────────────────────────────────
def pil(parent, x, y, w, h, nama, isi=KACA, garis=None, radius=None):
    p = dict(fill=isi, cornerRadius=radius if radius is not None else h / 2,
             layout="horizontal", mainAlign="center", crossAlign="center",
             sizingH="fixed", sizingV="fixed")
    if garis:
        p.update(stroke=garis, strokeWeight=1)
    return frame(parent, x, y, w, h, nama, **p)


def panah_bulat(parent, x, y, d=40, nama="Tombol panah hero",
                isi=HERO_TOMBOL, warna=DI_HERO_TOMBOL, ik="panah", elevasi=False):
    b = frame(parent, x, y, d, d, nama, fill=isi, cornerRadius=d / 2,
              layout="horizontal", mainAlign="center", crossAlign="center",
              sizingH="fixed", sizingV="fixed")
    if elevasi:
        bayangan_halus(b)
    ikon(b, 0, 0, round(d * 0.42), ik, warna, tebal=1.8, label="Ikon " + nama)
    return b


def tombol_cta_hero(parent, x, y, w, h, judul, sub, ik_kiri="hati",
                    ik_kanan="panah", nama=None, aktif=False):
    """Bilah CTA kaca buram / aksen pearl-plum lengket (layar Detail)."""
    nm = nama or ("Tombol CTA aktif" if aktif else ("Tombol — " + judul))
    bar = frame(parent, x, y, w, h, nm,
                fill=KACA_MAWAR if aktif else PRIMER, cornerRadius=h / 2,
                stroke=KACA_GARIS if aktif else None,
                strokeWeight=1 if aktif else 0,
                layout="horizontal", gap=12, padding=[8, 12, 8, 12],
                sizingH="fixed", sizingV="fixed", mainAlign="spaceBetween",
                crossAlign="center")
    if aktif:
        efek_kaca(bar, blur=18, bayang=True, rim=True)
    else:
        bayangan_primer(bar, alpha=0.26)
    kiri = frame(bar, 0, 0, w - 80, h - 16, "Kiri CTA", fill="transparent",
                 layout="horizontal", gap=12, sizingH="fixed", sizingV="fixed",
                 crossAlign="center")
    ic_w = frame(kiri, 0, 0, 40, 40, "Wadah ikon CTA",
                 fill=KACA_TEBAL if aktif else DI_PRIMER_LEMAH, cornerRadius=20,
                 layout="horizontal", mainAlign="center", crossAlign="center",
                 sizingH="fixed", sizingV="fixed")
    ikon(ic_w, 0, 0, 18, ik_kiri, DI_PERMUKAAN if aktif else PRIMER, tebal=1.85)
    tkol = frame(kiri, 0, 0, w - 136, 40, "Teks CTA", fill="transparent",
                 layout="vertical", gap=0, sizingH="fixed", sizingV="hug")
    text(tkol, 0, 0, judul, size=14, weight="Semi Bold",
         color=DI_PERMUKAAN if aktif else DI_PRIMER, sizingH="fill", name="Judul CTA")
    text(tkol, 0, 0, sub, size=12,
         color=LEMAH if aktif else DI_PRIMER_LEMAH,
         sizingH="fill", name="Sub CTA")
    if aktif:
        panah_bulat(bar, 0, 0, d=40, nama="Ikon centang CTA",
                    isi=PRIMER, warna=DI_PRIMER, ik="centang", elevasi=False)
    else:
        panah_bulat(bar, 0, 0, d=40, nama="Tombol panah hero",
                    isi=DI_PRIMER, warna=PRIMER, ik=ik_kanan, elevasi=False)
    return bar


def chip(parent, x, y, s, aktif=False, w=None, h=36, size=12):
    """Chip kaca ringan: aktif menggunakan pill aksen pearl-plum, pasif kaca halus."""
    isi = PRIMER if aktif else KACA
    warna = DI_PRIMER if aktif else DI_PERMUKAAN
    p = pil(parent, x, y, w or 0, h, "Chip " + s, isi=isi,
            garis=None if aktif else KACA_GARIS, radius=h / 2)
    text(p, 0, 0, s, size=size, weight="Semi Bold" if aktif else "Regular",
         color=warna, name="Label chip")
    setp(p, sizingH="hug", padding=[0, 16, 0, 16], gap=0)
    setp(p, x=x)
    return p


def lencana(parent, status, fg, bg, x=0, y=0, w=None, h=26, size=12, dot=True):
    """Lencana status: titik warna + label teks (RANCANGAN §7.3)."""
    b = frame(parent, x, y, w or 0, h, "Lencana/" + status, fill=bg,
              cornerRadius=h / 2, layout="horizontal", gap=4,
              padding=[0, 12, 0, 12], crossAlign="center",
              sizingH="fixed" if w else "hug", sizingV="fixed")
    if dot:
        ellipse(b, 0, 0, 6, 6, "Titik " + status, fill=fg)
    text(b, 0, 0, status, size=size, weight="Semi Bold", color=fg,
         name="Label " + status)
    return b


def tombol(parent, x, y, w, h, s, gaya="tinta", ikon_kanan=None, size=14):
    """Tombol pil modern: `tinta` (aksen utama), `tonal` (wadah plum lembut),
    `kartu`/`kaca` (kaca ringan), `putih` (terang di atas foto), `garis`."""
    isi = {"tinta": PRIMER, "tonal": PRIMER_WADAH, "kartu": KACA_TEBAL,
           "kaca": KACA, "putih": "#FFFFFF", "garis": "transparent"}[gaya]
    warna = {"tinta": DI_PRIMER, "tonal": DI_PRIMER_WADAH, "kartu": DI_PERMUKAAN,
             "kaca": DI_PERMUKAAN, "putih": DI_FOTO_TERANG, "garis": DI_PERMUKAAN}[gaya]
    garis = KACA_GARIS if gaya in ("kartu", "kaca", "garis") else None
    b = pil(parent, x, y, w, h, "Tombol — " + s, isi=isi, garis=garis)
    if gaya == "tinta":
        bayangan_primer(b, alpha=0.24)
    elif gaya in ("kartu", "kaca"):
        efek_kaca(b, blur=0, bayang=False, rim=True)
    text(b, 0, 0, s, size=size, weight="Semi Bold", color=warna, name="Label tombol")
    if ikon_kanan:
        ikon(b, 0, 0, 18, ikon_kanan, warna, label="Ikon tombol")
        setp(b, gap=8)
    return b


def avatar(parent, x, y, d, inisial, isi=KACA_TEBAL, warna=DI_PERMUKAAN, size=None):
    a = frame(parent, x, y, d, d, "Avatar", fill=isi, cornerRadius=d / 2,
              stroke=KACA_GARIS, strokeWeight=1,
              layout="horizontal", mainAlign="center", crossAlign="center",
              sizingH="fixed", sizingV="fixed")
    text(a, 0, 0, inisial, size=size or round(d * 0.34), weight="Semi Bold",
         color=warna, name="Inisial")
    return a


def cincin_progres(parent, x, y, d, angka, aktif=False, label=None, nama=None):
    """Cincin progres kaca melingkar (meniru penanda hari referensi kanan)."""
    wrap = frame(parent, x, y, max(d, 64), None, nama or ("Cincin " + (label or angka)),
                 fill="transparent", layout="vertical", gap=4,
                 sizingH="fixed", sizingV="hug", crossAlign="center")
    if label:
        text(wrap, 0, 0, label, size=12, weight="Semi Bold" if aktif else "Regular",
             color=DI_PERMUKAAN if aktif else LEMAH, align="center", w=max(d, 64))
    ring = frame(wrap, 0, 0, d, d, "Lingkaran " + (label or angka),
                 fill=KACA_TEBAL if aktif else KACA, cornerRadius=d / 2,
                 stroke=SOROT_EMAS if aktif else KACA_GARIS,
                 strokeWeight=2 if aktif else 1,
                 layout="horizontal", mainAlign="center", crossAlign="center",
                 sizingH="fixed", sizingV="fixed")
    text(ring, 0, 0, angka, size=12, weight="Semi Bold",
         color=DI_PERMUKAAN if aktif else LEMAH, features={"tnum": True})
    return wrap


def label_kapital(parent, x, y, s, warna=LEMAH, size=12, w=None):
    return text(parent, x, y, s.upper(), size=size, weight="Semi Bold",
                color=warna, w=w, letterSpacing=0.8, name="Label — " + s)


# ── bayangan netral (bebas color.colored-shadow) ──────────────────────────────
def bayangan(nid, y=10, blur=28, alpha=0.22, spread=0):
    return setp([nid], effects=[{"type": "dropShadow", "offset": [0, y],
                                 "radius": blur, "spread": spread,
                                 "color": "#000000%02X" % round(alpha * 255)}])


def bayangan_halus(nid):
    return setp([nid], effects=[
        {"type": "dropShadow", "offset": [0, 2], "radius": 8, "spread": 0, "color": "#00000014"},
    ])


def bayangan_kartu(nid):
    return setp([nid], effects=[
        {"type": "dropShadow", "offset": [0, 10], "radius": 28, "spread": -6, "color": "#00000024"},
    ])


def bayangan_dock(nid):
    return setp([nid], effects=[
        {"type": "dropShadow", "offset": [0, 16], "radius": 36, "spread": -6, "color": "#00000038"},
    ])


def bayangan_primer(nid, alpha=0.24):
    return setp([nid], effects=[
        {"type": "dropShadow", "offset": [0, 8], "radius": 24, "spread": -4,
         "color": "#000000%02X" % round(alpha * 255)},
    ])

def bayangan_teks(nid, alpha=0.6):
    """Halo gelap tipis di belakang teks/ikon putih di atas citra peta."""
    return setp([nid], effects=[
        {"type": "dropShadow", "offset": [0, 0], "radius": 6, "spread": 0,
         "color": "#000000%02X" % round(alpha * 255)},
    ])

# ── pin peta bergaya Google Maps (tetes air berwarna + lingkaran putih) ───────
# Lingkaran r=12 di (12,12) + dua garis singgung ke ujung (12,34); bbox 24×34.
PIN_TETES = "M12 0 A12 12 0 0 1 22.05 18.55 L12 34 L1.95 18.55 A12 12 0 0 1 12 0 Z"

def pin_peta(parent, tx, ty, ik, warna, nama, aktif=False, latar="#FFFFFF"):
    """Pin tetes air ala Google Maps; `tx, ty` = ujung bawah pin di layar.

    Pin aktif membesar (40×56) dengan halo radial lembut di belakangnya (sebagai
    saudara agar tidak terpotong batas frame pin); pin biasa 30×42. Lingkaran
    dalam memakai auto-layout agar ikon vektor selalu tepat di tengah (tidak
    tergeser origin path SVG) dengan kontras aman di mode Gelap maupun Cerah.
    """
    w, h = (40, 56) if aktif else (30, 42)
    cy = round(12 / 34 * h)
    if aktif:
        d_h = 68
        halo = ellipse(parent, tx - d_h / 2, (ty - h) + cy - d_h / 2, d_h, d_h,
                       "Halo " + nama, fill="#FFFFFF")
        setp([halo], fills=[{"type": "radialGradient",
                             "stops": ["#FFFFFF66", "#FFFFFF22", "#FFFFFF00"]}])
    pin = frame(parent, tx - w / 2, ty - h, w, h, nama, fill="transparent",
                sizingH="fixed", sizingV="fixed", clip=False)
    node(type="vector", parent=pin, x=0, y=0, width=w, height=h,
         name="Tetes " + nama, path=PIN_TETES,
         props={"fill": warna, "stroke": "#FFFFFF",
                "strokeWeight": 2.5 if aktif else 2.0,
                "strokeJoin": "round"})
    d = 24 if aktif else 16
    bulat = frame(pin, round(w / 2 - d / 2), cy - d // 2, d, d,
                  "Lingkaran " + nama, fill=latar, cornerRadius=d / 2,
                  layout="horizontal", mainAlign="center", crossAlign="center",
                  sizingH="fixed", sizingV="fixed")
    u = 14 if aktif else 10
    ikon(bulat, 0, 0, u, ik, warna, tebal=1.9 if aktif else 1.6,
         label="Ikon " + nama)
    return pin


# ── prototipe & animasi (cepat, halus, bebas lag) ─────────────────────────────
EASE_SILK = {"customBezier": {"x1": 0.22, "y1": 1.0, "x2": 0.36, "y2": 1.0}}
EASE_TAB = {"customBezier": {"x1": 0.20, "y1": 0.90, "x2": 0.30, "y2": 1.0}}
SPRING_CALM = EASE_TAB
EASE_SHEET = {"customBezier": {"x1": 0.16, "y1": 1.0, "x2": 0.30, "y2": 1.0}}
EASE_EXIT = "easeOut"


def proto_nav(src, dest, trans="smartAnimate", direction=None, ms=280,
              easing=None, trigger=None, preserve_scroll=False):
    t = {"type": trans}
    if direction:
        t["direction"] = direction
    action = {"type": "navigate", "dest": dest}
    if preserve_scroll:
        action["preserveScroll"] = True
    return run("proto.interaction.add", {
        "id": src,
        "trigger": trigger or {"type": "onClick"},
        "action": action,
        "transition": t,
        "durationMs": ms,
        "easing": easing if easing is not None else EASE_SILK,
    })


def proto_back(src, trans="smartAnimate", direction=None, ms=180, easing=EASE_EXIT):
    t = {"type": trans}
    if direction:
        t["direction"] = direction
    return run("proto.interaction.add", {
        "id": src,
        "trigger": {"type": "onClick"},
        "action": {"type": "back"},
        "transition": t,
        "durationMs": ms,
        "easing": easing,
    })


def proto_overlay(src, dest, position="bottomCenter", direction="bottom",
                  ms=280, bg="#06040A88", close_outside=True, easing=None):
    trans = {"type": "moveIn", "direction": direction} if direction else {"type": "dissolve"}
    return run("proto.interaction.add", {
        "id": src,
        "trigger": {"type": "onClick"},
        "action": {
            "type": "openOverlay",
            "dest": dest,
            "position": position,
            "close_on_outside": close_outside,
            "background": bg,
        },
        "transition": trans,
        "durationMs": ms,
        "easing": easing if easing is not None else EASE_SHEET,
    })


def proto_close_overlay(src, direction="bottom", ms=180):
    trans = {"type": "moveOut", "direction": direction} if direction else {"type": "dissolve"}
    return run("proto.interaction.add", {
        "id": src,
        "trigger": {"type": "onClick"},
        "action": {"type": "closeOverlay"},
        "transition": trans,
        "durationMs": ms,
        "easing": EASE_EXIT,
    })


def proto_swap_overlay(src, dest, ms=200):
    return run("proto.interaction.add", {
        "id": src,
        "trigger": {"type": "onClick"},
        "action": {"type": "swapOverlay", "dest": dest},
        "transition": {"type": "dissolve"},
        "durationMs": ms,
        "easing": EASE_EXIT,
    })


def proto_toggle_mode(src, col_id, ms=220):
    """Alihkan mode warna Gelap (Obsidian Plum Glass) ⇄ Cerah (Pearl Mauve Glass)."""
    return run("proto.interaction.add", {
        "id": src,
        "trigger": {"type": "onClick"},
        "action": {
            "type": "conditional",
            "blocks": [
                {
                    "expression": "mode('M3 · ASPIRA') == 'Gelap'",
                    "actions": [{"type": "setVariableMode", "collection": col_id, "mode": "Cerah"}],
                },
                {
                    "actions": [{"type": "setVariableMode", "collection": col_id, "mode": "Gelap"}],
                },
            ],
        },
        "transition": {"type": "dissolve"},
        "durationMs": ms,
        "easing": EASE_TAB,
    })
