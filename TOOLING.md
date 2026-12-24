# ASPIRA — Tooling

Folder ini berisi aplikasi **Lapor Warga dan Aspirasi** (lihat `Rancangan Aplikasi Lapor Warga dan Aspirasi.pdf`).
Dokumen ini menjelaskan tooling agent yang sudah terpasang di projek ini.

> Status: **scaffold 6 platform selesai, fitur aplikasi belum**. Desain UI sudah ada di `desain/`.

## Ringkasan

| Tool | Fungsi | Dipanggil dengan | Lokasi |
|---|---|---|---|
| [security-audit](https://github.com/cloudflare/security-audit-skill) | Audit keamanan 6 fase, adversarial validation, output `findings.json` | "security audit this codebase" | `.agents/skills/security-audit` |
| [impeccable](https://github.com/pbakaus/impeccable) | Design review, 24 command (`critique`, `audit`, `polish`, …), slop detector | `/impeccable critique <target>` | `.agents/skills/impeccable` |
| [hallmark](https://github.com/Nutlope/hallmark) | Desain halaman baru dari 50 tema, anti-AI-slop, browser lint | `/hallmark <prompt>` | `.agents/skills/hallmark` |
| [ECC](https://github.com/affaan-m/ECC) | Harness OS: agents, commands, hooks, rules, memory | `/ecc:*`, subagent | `.claude/` |
| [graphify](https://github.com/Graphify-Labs/graphify) | Knowledge graph codebase, query/path/explain | `/graphify .` | `.claude/skills/graphify`, `.opencode/skills/graphify` |
| [figcraft](https://github.com/storytold/figcraft) | Desain UI lewat MCP: buat frame, ikat token, audit, ekspor PNG | "buat layar X di FigCraft", `/figcraft` | `.agents/skills/figcraft`, `desain/` |

## Target agent

Terpasang untuk **Claude Code** dan **OpenCode**, semuanya **project-level** (ikut ter-commit, tidak mengotori config global).

## Cara pakai

```bash
# Graphify: bangun knowledge graph (lokal, tanpa LLM, tanpa API key)
graphify . --code-only

# Graphify: query setelah graph ada
graphify query "bagaimana alur laporan warga?"
graphify path "Controller" "Database"
graphify explain "AuthMiddleware"
graphify update .          # sinkronkan setelah ubah kode

# Impeccable: deteksi anti-pattern UI tanpa agent
npx impeccable detect src/
npx impeccable detect http://localhost:3000

# Hallmark: lint halaman di browser
node .agents/skills/hallmark/scripts/sloplint.mjs src/app/page.tsx --render
```

Di dalam agent:

```
security audit this codebase
/impeccable critique the report form
/hallmark build a landing page for citizen reports
/graphify .
```

## FigCraft — alat desain via MCP

**Apa:** Aplikasi desain antarmuka open-source (alternatif Figma, ditulis Rust). Bukan *agent skill* — ia **alat desain** yang dihubungkan ke agent lewat **MCP**, sehingga agent bisa membuat, mengaudit, dan mengekspor desain secara otomatis. Skill tipis `figcraft` menyediakan alur kerjanya; FigCraft sendiri yang menyimpan berkasnya.

**Status:** v0.20.0, masih **alpha** (~49% paritas Figma). Jangan dijadikan patokan kebenaran desain; pakai sebagai alat bantu.

**Yang terpasang:**

| Bagian | Lokasi |
|---|---|
| Aplikasi GUI | `/Applications/FigCraft.app` (0.20.0) |
| CLI + MCP server | `/Applications/FigCraft.app/Contents/MacOS/figcraft-cli` — **pakai ini**, bukan `~/.local/bin/figcraft-cli` (v0.19.0, lebih lama) |
| Berkas desain | `desain/aspira-ui.figcraft` (4 halaman, variabel `M3 · ASPIRA`) |
| Hasil ekspor | `desain/ekspor/*.png` (2×) |
| Skrip pembangun | `desain/skrip/` (`build.py`, `bind.py`, `rapikan.py`, `fix.py`, `audit.py`) |
| Skill | `.agents/skills/figcraft/SKILL.md` + symlink `.claude/skills/figcraft` |
| Registrasi MCP | `.mcp.json` (Claude Code), `opencode.json` (OpenCode) → keduanya memanggil `desain/skrip/mcp.sh` |

Kedua config memakai path relatif (`${CLAUDE_PROJECT_DIR:-.}/desain/skrip/mcp.sh` dan `bash desain/skrip/mcp.sh` dengan `cwd: "."`), jadi tidak ada path absolut yang tertanam dan repo tetap jalan setelah dipindah. Diverifikasi dengan `opencode mcp list` → `✓ figcraft connected`.

**Kenapa berguna untuk proyek ini:**
1. **Desain sebelum implementasi fitur** — scaffold 6 platform sudah ada tapi fitur UI belum (lihat README status); layar warga (§7.1) dan admin (§7.2) dirancang dulu sebagai acuan saat menulis Flutter.
2. **`design.audit` / `design.fix`** — memeriksa jarak (grid 4 px), radius, tipografi, kontras, dan penamaan; melengkapi *impeccable* (§3) dengan geometri nyata.
3. **Token variabel** — warna/jarak/radius disimpan sebagai variabel dengan mode **Cerah/Gelap**; seluruh lapisan diikat ke variabel, jadi tema gelap tinggal ganti mode.
4. **Ekspor PNG** — mockup untuk dokumen, `diskusi/`, atau lampiran PR.
5. **`compare_design`** — nanti bisa membandingkan tangkapan layar aplikasi Flutter dengan frame desain.

**Cara pakai:**

```bash
# Bangun ulang seluruh desain dari skrip (jalur utama — hasilnya bisa di-review lewat diff)
python3 desain/skrip/build.py

# Ringkasan temuan per halaman di mode Cerah DAN Gelap; --ketat gagal kalau ada high
python3 desain/skrip/audit.py
python3 desain/skrip/audit.py --ketat

# Render halaman jadi PNG 2× dengan latar
/Applications/FigCraft.app/Contents/MacOS/figcraft-cli render desain/aspira-ui.figcraft \
  -o desain/ekspor/03-layar-warga.png --scale 2 --page "03 · Layar Warga"
```

Di dalam agent:

```
buat layar "Riwayat aspirasi" di FigCraft, compact + expanded
audit desain halaman 03, perbaiki kontras yang gagal
ekspor ulang keempat halaman ke desain/ekspor/
```

Agent memanggil tool MCP `figcraft` (`create_node`, `run_command`, `export`, `screenshot`, dst.). Saat pertama, baca daftar perintah dengan tool `list_commands` — **jangan menebak nama perintah**.

**Catatan teknis yang menjebak:**
- Properti node **tidak** dikirim datar (`fills`, `cornerRadius`) — bungkus dalam `props`: `{"props": {"fill": "#1B3A6B", "cornerRadius": 12}}`.
- `fontWeight` harus **angka** (400/500/600/700), bukan string `"Bold"`.
- `create_node` memakai `x`/`y` **relatif ke induk** (koordinat halaman bila tanpa induk).
- **Path harus absolut** — MCP me-resolve path relatif terhadap CWD proses server, bukan root otomatis.
- Parameter ekspor adalah **`path`**, bukan `out`; `export` tanpa `--page`/`--node` menghasilkan PNG **transparan**.
- `--headless` **wajib** disertai `--automation-read-root` dan `--automation-write-root` (keduanya `desain/`).
- `variable.bind` untuk warna teks memakai field **`fills/0/color`**, bukan `text` — kalau salah, isi teks tertimpa nilai warna.
- `design.audit` menyebut node, field, dan nama variabel pada temuan `token.*`; pakai itu untuk `variable.bind`, jangan menebak dari `inspect_document`.
- `design.fix` hanya memperbaiki temuan bertanda `fixable`; sisanya (radius pil, skala teks, bobot judul) dibereskan `rapikan.py`.
- `ellipse` tidak bisa punya anak — untuk lingkaran berisi ikon, pakai `frame` + `cornerRadius` setengah tinggi.
- **Latar halaman** juga bisa diikat: `page.setBackground {id, color: {$var: "warna/permukaan"}}`. Tanpa itu, mode Gelap gagal kontras karena latar tetap terang. `get_node` tidak menampilkan ikatan latar halaman — verifikasi dengan `variable.setMode` lalu lihat warna latar.
- **Warna hex yang sama bisa beda peran.** `#FFFFFF` = `warna/di-primer` sekaligus `warna/di-sidebar`; di mode Gelap keduanya berbeda. Pemilihan token butuh konteks, bukan hanya cocokkan hex.
- **Variabel warna bisa berupa alias alpha** (`colorAlpha`) lewat `variable.set {value: {alpha: {variable, opacity}}}` — dipakai untuk garis hairline 10%. `variable.update` tidak menerima `values`; ubah nilai dengan `variable.set` per mode.
- **Padding diikat per sisi**; `paddingHorizontal` hanya menutup kiri/kanan, atas/bawah tetap tanpa token.

**Catatan keamanan:**
- MCP berjalan **headless** dan **terkurung** di `desain/` — tanpa dua flag root ia menolak jalan, dan path di luar folder itu ditolak. Skrip `desain/skrip/mcp.sh` menyetel keduanya.
- **Tidak ada koneksi jaringan** saat MCP berjalan — dicek dengan `lsof -p <pid> -a -i` pada sesi aktif: 0 koneksi.
- Binari berasal dari rilis resmi GitHub; DMG ter-notarize Apple. Versi alpha: jangan pakai fitur kolaborasi/plugin-server untuk dokumen berisi data nyata.
- Semua isi desain di repo ini **fiktif** (nama, alamat, nomor laporan) — tidak ada data warga sungguhan.
- Berkas `.figcraft` adalah JSON; diff-nya besar tapi bisa dibaca. Jangan commit `desain/ekspor/` berisi data sensitif bila nanti desain memakai data nyata.

**Batasan:** lisensi MIT/Apache-2.0 (boleh dipakai komersial). Kalau `figcraft-cli` tidak ada di bundle aplikasi, fallback ke `command -v figcraft-cli` di `mcp.sh`.

**Reproducible:** `python3 desain/skrip/build.py` dua kali menghasilkan berkas dengan SHA-256 identik (`bb2e8b1e…`), dan `audit.py` tidak menyimpan berkas, jadi mengaudit tidak mengubah hasil build. Perubahan desain selalu muncul sebagai diff yang bisa di-review.


## Konfigurasi yang sudah disesuaikan

- **`.graphifyignore`** — mengecualikan `.agents/`, `.claude/`, `.opencode/`, `graphify-out/` agar graph hanya berisi kode projek (tanpa ini graphify mengindeks ~1000 file tooling).
- **Telemetry impeccable dimatikan** — `~/.impeccable/config.json` → `"telemetry": false`. Default-nya menyala dan mengirim data katalog; laporan `critique`/`audit` juga di-upload ke server Impeccable.
- **Manifest plugin duplikat dihapus** — `plugin.json` dan `marketplace.json` yang ditulis ECC ke `.claude/` dihapus; install ini pakai jalur direktori, bukan plugin marketplace, dan manifest itu bisa bentrok dengan marketplace `ecc@ecc` global.
- **`.gitignore`** — `graphify-out/`, `.hallmark/`, install-state ECC, dan file `settings.local.json` diabaikan.
- **MCP FigCraft dibatasi ke `desain/`** — `.mcp.json` dan `opencode.json` sama-sama memanggil `desain/skrip/mcp.sh`, yang menetapkan `--automation-read-root` dan `--automation-write-root` ke `desain/` repo ini. Tanpa itu MCP menolak jalan; tidak ada path global yang ditanam, jadi config tetap jalan setelah repo dipindah.

## Catatan keamanan

`npx skills add` melaporkan hasil audit pihak ketiga saat instalasi:

| Skill | Gen | Socket | Snyk |
|---|---|---|---|
| security-audit | Safe | 0 alerts | MEDIUM (1 issue) |
| hallmark | Safe | 0 alerts | — |
| impeccable | Safe | **WARN** (gptAnomaly) | **FAIL/CRITICAL** (3 issues) |

Temuan impeccable bukan malware — ketiganya soal perilaku yang tidak transparan:

- **E004 (CRITICAL)** — laporan `critique`/`audit` di-upload ke store Impeccable secara default, tanpa eksplisit memberi tahu pengguna.
- **W011 (MEDIUM)** — memproses konten pihak ketiga saat memeriksa URL yang diberikan.
- **W013 (MEDIUM)** — bisa mengubah state hook/persisten projek (`hooks on/off`, `pin`, `doctor`).

Mitigasi yang sudah dilakukan: telemetry dimatikan. Tetap **jangan** jalankan `impeccable audit`/`critique` pada kode atau URL yang sensitif tanpa memahami bahwa laporan bisa tersimpan di akun Impeccable.

**FigCraft** bukan skill pihak ketiga melainkan aplikasi lokal yang dikendalikan lewat MCP. Pengamanannya:

- MCP berjalan **headless** dan **terkurung** di `desain/` — path di luar folder itu ditolak, dan `--headless` tanpa dua flag root akan gagal.
- **Tidak ada koneksi jaringan** saat MCP berjalan.
- Binari dari rilis resmi GitHub, DMG ter-notarize Apple.
- Risikonya bukan exfiltration melainkan **kualitas**: versi alpha (~49% paritas Figma) bisa menyimpan berkas dengan perilaku yang belum stabil. Karena itu skrip pembangun ada di `desain/skrip/` — berkas bisa dibangun ulang kapan saja.

Semua skill berjalan dengan permission penuh agent — review sebelum dipakai di repo produksi.

## Hook ECC yang aktif

ECC profil `core` memasang hook di `.claude/settings.json`:

- `PreToolUse` — Bash preflight, GateGuard (fact-forcing untuk perintah destruktif), doc-file warning, suggest-compact
- `UserPromptSubmit`, `PostToolUse`, `PostToolUseFailure`, `Stop`, `SessionStart`, `PreCompact`, `SessionEnd`
- Graphify menambahkan `hook-guard` untuk `Bash|Grep`, `Read|Glob`, dan `compact`

GateGuard akan menolak perintah Bash pertama tiap sesi sampai agent menyatakan (1) permintaan user dalam satu kalimat dan (2) apa yang diverifikasi perintah itu. Ini disengaja, bukan error.

## Update

```bash
npx skills update                    # skill dari skills-lock.json
bash /path/to/ECC/install.sh --target claude-project --profile core --enable-hooks
uv tool upgrade graphifyy            # CLI graphify
npx impeccable update                # skill impeccable
# FigCraft: unduh rilis resmi, verifikasi checksum, ganti /Applications/FigCraft.app
# lalu cek versi: /Applications/FigCraft.app/Contents/MacOS/figcraft-cli --version
```

## Struktur

```
.agents/skills/          # sumber skill (universal, dibaca OpenCode)
├── security-audit/
├── hallmark/
├── impeccable/
└── figcraft/            # alur desain lewat MCP FigCraft
.claude/                 # Claude Code: ECC + symlink skill
├── skills/              # 50+ skill ECC + 4 symlink + graphify
├── agents/  commands/  rules/  hooks/  scripts/
└── settings.json        # hook ECC + graphify
.opencode/
├── skills/graphify/
└── plugins/graphify.js
desain/                  # berkas desain FigCraft + skrip pembangun
├── aspira-ui.figcraft
├── ekspor/              # PNG 2× per halaman
├── skrip/               # build.py, bind.py, rapikan.py, fix.py, audit.py, mcp.sh
└── README.md
.mcp.json                # registrasi MCP FigCraft (Claude Code)
opencode.json            # registrasi MCP FigCraft (OpenCode)
skills-lock.json         # versi & hash skill yang terpasang
AGENTS.md                # aturan graphify untuk agent
```
