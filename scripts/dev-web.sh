#!/usr/bin/env bash
# ============================================================================
# ASPIRA — Launcher Chrome Admin dengan Auto-Update & Profil Persisten
# ----------------------------------------------------------------------------
# Menjalankan `scripts/watch-web.mjs` di latar belakang bersama
# `flutter run -d chrome` sehingga setiap perubahan di lib/, web/, assets/,
# atau pubspec.yaml otomatis memicu Hot Restart tanpa perlu restart manual.
# ============================================================================

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WEB_PORT="${WEB_PORT:-3000}"
PID_FILE="$ROOT/.dart_tool/aspira_web.pid"
CHROME_PROFILE="$ROOT/.dart_tool/aspira_chrome_profile"
DART_DEFINE="$ROOT/dart_define.json"

if [ ! -f "$DART_DEFINE" ]; then
  echo "✗ Berkas dart_define.json tidak ditemukan di $DART_DEFINE" >&2
  echo "  Salin atau buat dart_define.json terlebih dahulu sebelum menjalankan script ini." >&2
  exit 1
fi

mkdir -p "$ROOT/.dart_tool" "$CHROME_PROFILE"

WATCH_PID=""
cleanup() {
  if [ -n "$WATCH_PID" ] && kill -0 "$WATCH_PID" 2>/dev/null; then
    kill "$WATCH_PID" 2>/dev/null || true
    wait "$WATCH_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT INT TERM

cd "$ROOT"

echo "→ Menyalakan watcher auto-update (port $WEB_PORT)..."
node "$ROOT/scripts/watch-web.mjs" --pid-file="$PID_FILE" --port="$WEB_PORT" &
WATCH_PID=$!

echo "→ Menjalankan ASPIRA Web di Chrome (http://localhost:$WEB_PORT)..."
echo "  Profil persisten: $CHROME_PROFILE (sesi login tetap tersimpan)"
echo "  Tombol terminal tetap aktif: r = Hot Reload, R = Hot Restart, q = Keluar"

flutter run -d chrome \
  --web-port="$WEB_PORT" \
  --dart-define-from-file="$DART_DEFINE" \
  --pid-file="$PID_FILE" \
  --web-browser-flag="--user-data-dir=$CHROME_PROFILE" \
  "$@"
