#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fail() { printf 'not ok - %s\n' "$*" >&2; exit 1; }
pass() { printf 'ok - %s\n' "$*"; }

mkdir -p "$TMP/logs" "$TMP/archive"
printf 'alpha\n' > "$TMP/logs/usage-2024-05.log"
printf 'beta\n' > "$TMP/logs/usage-2024-06.log"

"$ROOT/bin/usage-rotate" --config "$ROOT/config/usage-rotate.yml" \
  --log-dir "$TMP/logs" --archive-dir "$TMP/archive" --month 2024-06 --keep 1 >/dev/null
[ -f "$TMP/archive/2024-06-usage-2024-05.log.gz" ] || fail "first archive missing"
[ -f "$TMP/archive/2024-06-usage-2024-06.log.gz" ] || fail "second archive missing"
[ ! -e "$TMP/logs/usage-2024-05.log" ] || fail "source retained"
pass "archives logs and removes source"

printf 'gamma\n' > "$TMP/logs/usage-2024-07.log"
"$ROOT/bin/usage-rotate" --config "$ROOT/config/usage-rotate.yml" \
  --log-dir "$TMP/logs" --archive-dir "$TMP/archive" --month 2024-07 --dry-run >/dev/null
[ -f "$TMP/logs/usage-2024-07.log" ] || fail "dry-run removed source"
pass "dry-run leaves source"

if "$ROOT/bin/usage-rotate" --config "$ROOT/config/usage-rotate.yml" \
  --log-dir "$TMP/logs" --archive-dir "$TMP/archive" --keep 0 >/dev/null 2>&1; then
  fail "zero retention accepted"
fi
pass "rejects zero retention"

printf 'all tests passed\n'
