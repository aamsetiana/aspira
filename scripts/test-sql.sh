#!/usr/bin/env bash
# ============================================================================
# ASPIRA — Uji SQL lokal
# ----------------------------------------------------------------------------
# Membuat database sementara, menjalankan shim Supabase + kedua migrasi,
# lalu menjalankan 34 pengujian perilaku RLS.
#
# Butuh: PostgreSQL 16+ (psql, createdb, dropdb) berjalan di localhost.
# Tidak butuh Docker maupun Supabase CLI.
# ============================================================================

set -euo pipefail

DB="${ASPIRA_TEST_DB:-aspira_test}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if ! pg_isready -q 2>/dev/null; then
  echo "PostgreSQL tidak berjalan. Mulai dulu, misalnya:" >&2
  echo "  brew services start postgresql@16" >&2
  exit 1
fi

echo "→ Membuat database uji: $DB"
dropdb --if-exists "$DB" >/dev/null 2>&1 || true
createdb "$DB"

cleanup() {
  if [ "${ASPIRA_KEEP_DB:-0}" != "1" ]; then
    dropdb --if-exists "$DB" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

run() {
  local file="$1"
  if ! psql -q -d "$DB" -v ON_ERROR_STOP=1 -f "$file" >/dev/null 2>"$TMP_ERR"; then
    echo "✗ GAGAL menjalankan: $file" >&2
    cat "$TMP_ERR" >&2
    exit 1
  fi
  echo "  ✓ $(basename "$file")"
}

TMP_ERR="$(mktemp)"
trap 'rm -f "$TMP_ERR"; cleanup' EXIT

echo "→ Menerapkan skema"
run "$ROOT/supabase/tests/00_supabase_shim.sql"
run "$ROOT/supabase/migrations/0001_initial_schema.sql"
run "$ROOT/supabase/migrations/0002_rls_and_guards.sql"
run "$ROOT/supabase/migrations/0004_oauth_profile_name.sql"
run "$ROOT/supabase/migrations/0005_enable_realtime.sql"
run "$ROOT/supabase/migrations/0006_allow_realtime_gps_location.sql"
run "$ROOT/supabase/migrations/0007_admin_email_aamsetiana.sql"
run "$ROOT/supabase/migrations/0008_expand_report_categories.sql"
run "$ROOT/supabase/migrations/0009_allow_citizen_delete_pending.sql"
run "$ROOT/supabase/migrations/0010_staged_aspiration_status.sql"
run "$ROOT/supabase/migrations/0011_warga_profile_fields.sql"

echo "→ Menjalankan pengujian RLS"
OUT="$(psql -d "$DB" -f "$ROOT/supabase/tests/01_rls_behaviour.sql" 2>&1 || true)"
echo "$OUT" | grep -E "PASS|GAGAL" | sed 's/psql:[^ ]* NOTICE:  //' || true

PASS=$(echo "$OUT" | grep -c "PASS" || true)
FAIL=$(echo "$OUT" | grep -c "GAGAL" || true)
ERRORS=$(echo "$OUT" | grep -c "ERROR:" || true)

echo
echo "─────────────────────────────────────────"
echo "Lulus: $PASS   Gagal: $FAIL   Error: $ERRORS"
echo "─────────────────────────────────────────"

# ── Gerbang jumlah uji ─────────────────────────────────────────────────────
# Tanpa ini, menghapus uji secara rapi (SQL tetap valid) akan membuat skrip
# "lulus" dengan lebih sedikit pengujian — kegagalan yang tidak terlihat.
# Bila Anda menambah/menghapus uji dengan sengaja, ubah angka ini.
HARAP_LULUS="${ASPIRA_EXPECTED_PASS:-62}"

if [ "$FAIL" -gt 0 ] || [ "$ERRORS" -gt 0 ]; then
  echo "✗ Ada pengujian yang gagal." >&2
  exit 1
fi

if [ "$PASS" -ne "$HARAP_LULUS" ]; then
  echo "✗ Jumlah uji lulus $PASS, seharusnya $HARAP_LULUS." >&2
  echo "  Kemungkinan ada uji yang terhapus atau tidak pernah berjalan." >&2
  echo "  Bila perubahan ini disengaja, perbarui HARAP_LULUS di skrip ini." >&2
  exit 1
fi

echo "✓ Semua $PASS pengujian lulus."
