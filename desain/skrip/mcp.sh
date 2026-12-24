#!/usr/bin/env bash
# Jalankan server MCP FigCraft yang dikurung di folder desain/ proyek ini.
#
# Dipakai oleh .mcp.json (Claude Code) dan opencode.json (OpenCode), supaya
# konfigurasi tidak menanam path absolut dan tetap jalan setelah repo dipindah.
#
#   --headless                        tanpa jendela GUI (aman, tidak menyentuh layar pengguna)
#   --automation-read-root desain/    satu-satunya folder yang boleh dibaca MCP
#   --automation-write-root desain/   satu-satunya folder yang boleh ditulis MCP
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DESAIN="$REPO/desain"

# Pakai binari di dalam bundle aplikasi (v0.20.0); symlink ~/.local/bin bisa
# menunjuk versi lama.
CLI="/Applications/FigCraft.app/Contents/MacOS/figcraft-cli"
if [ ! -x "$CLI" ]; then
  CLI="$(command -v figcraft-cli || true)"
fi
if [ -z "$CLI" ] || [ ! -x "$CLI" ]; then
  echo "figcraft-cli tidak ditemukan. Pasang FigCraft dulu (lihat TOOLING.md §6A)." >&2
  exit 1
fi

exec "$CLI" mcp --headless \
  --automation-read-root "$DESAIN" \
  --automation-write-root "$DESAIN"
