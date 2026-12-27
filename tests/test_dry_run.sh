#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/logs"
printf 'delta\n' > "$TMP/logs/usage-2024-08.log"

out="$("$ROOT/bin/usage-rotate" --config "$ROOT/config/usage-rotate.yml" --log-dir "$TMP/logs" --archive-dir "$TMP/archive" --month 2024-08 --dry-run)"
case "$out" in
  *"would archive"*) ;;
  *) printf 'missing dry-run notice\n' >&2; exit 1 ;;
esac
[ -f "$TMP/logs/usage-2024-08.log" ] || { printf 'source removed\n' >&2; exit 1; }
[ ! -e "$TMP/archive/2024-08-usage-2024-08.log.gz" ] || { printf 'archive created\n' >&2; exit 1; }
printf 'dry-run test passed\n'
