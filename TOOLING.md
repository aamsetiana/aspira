# ASPIRA — Tooling

Folder ini berisi aplikasi **Lapor Warga dan Aspirasi** (lihat `Rancangan Aplikasi Lapor Warga dan Aspirasi.pdf`).
Dokumen ini menjelaskan tooling agent yang sudah terpasang di projek ini.

> Status: **tooling saja**. Aplikasi belum di-scaffold.

## Ringkasan

| Tool | Fungsi | Dipanggil dengan | Lokasi |
|---|---|---|---|
| [security-audit](https://github.com/cloudflare/security-audit-skill) | Audit keamanan 6 fase, adversarial validation, output `findings.json` | "security audit this codebase" | `.agents/skills/security-audit` |
| [impeccable](https://github.com/pbakaus/impeccable) | Design review, 24 command (`critique`, `audit`, `polish`, …), slop detector | `/impeccable critique <target>` | `.agents/skills/impeccable` |
| [hallmark](https://github.com/Nutlope/hallmark) | Desain halaman baru dari 50 tema, anti-AI-slop, browser lint | `/hallmark <prompt>` | `.agents/skills/hallmark` |
| [ECC](https://github.com/affaan-m/ECC) | Harness OS: agents, commands, hooks, rules, memory | `/ecc:*`, subagent | `.claude/` |
| [graphify](https://github.com/Graphify-Labs/graphify) | Knowledge graph codebase, query/path/explain | `/graphify .` | `.claude/skills/graphify`, `.opencode/skills/graphify` |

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

## Konfigurasi yang sudah disesuaikan

- **`.graphifyignore`** — mengecualikan `.agents/`, `.claude/`, `.opencode/`, `graphify-out/` agar graph hanya berisi kode projek (tanpa ini graphify mengindeks ~1000 file tooling).
- **Telemetry impeccable dimatikan** — `~/.impeccable/config.json` → `"telemetry": false`. Default-nya menyala dan mengirim data katalog; laporan `critique`/`audit` juga di-upload ke server Impeccable.
- **Manifest plugin duplikat dihapus** — `plugin.json` dan `marketplace.json` yang ditulis ECC ke `.claude/` dihapus; install ini pakai jalur direktori, bukan plugin marketplace, dan manifest itu bisa bentrok dengan marketplace `ecc@ecc` global.
- **`.gitignore`** — `graphify-out/`, `.hallmark/`, install-state ECC, dan file `settings.local.json` diabaikan.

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
```

## Struktur

```
.agents/skills/          # sumber skill (universal, dibaca OpenCode)
├── security-audit/
├── hallmark/
└── impeccable/
.claude/                 # Claude Code: ECC + symlink skill
├── skills/              # 50+ skill ECC + 3 symlink + graphify
├── agents/  commands/  rules/  hooks/  scripts/
└── settings.json        # hook ECC + graphify
.opencode/
├── skills/graphify/
└── plugins/graphify.js
skills-lock.json         # versi & hash skill yang terpasang
AGENTS.md                # aturan graphify untuk agent
```
