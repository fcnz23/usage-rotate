#!/usr/bin/env bash
# shellcheck shell=bash

die() {
  printf 'usage-rotate: %s\n' "$*" >&2
  exit 1
}

log() {
  if [ "${VERBOSE:-0}" -eq 1 ]; then
    printf '%s\n' "$*" >&2
  fi
}

load_config() {
  local file="$1"
  local output
  output="$(python3 - "$file" <<'PY'
import json
import shlex
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    data = json.load(handle)

for key in ("log_dir", "archive_dir", "pattern"):
    value = data.get(key)
    if not isinstance(value, str) or not value:
        raise SystemExit(f"missing string: {key}")
    print(f"CFG_{key.upper()}={shlex.quote(value)}")

print(f"CFG_RETENTION_MONTHS={int(data.get('retention_months', 12))}")
print(f"CFG_GZIP_LEVEL={int(data.get('gzip_level', 6))}")
PY
)" || die "invalid config: $file"
  eval "$output"
}

current_month() {
  date -u +%Y-%m
}

validate_month() {
  case "$1" in
    [0-9][0-9][0-9][0-9]-[0-9][0-9]) ;;
    *) die "invalid month: $1" ;;
  esac
}

validate_positive() {
  case "$2" in
    ''|*[!0-9]*) die "$1 must be a positive integer" ;;
  esac
  [ "$2" -gt 0 ] || die "$1 must be greater than zero"
}

validate_gzip() {
  case "$1" in
    [1-9]) ;;
    *) die "gzip level must be 1..9" ;;
  esac
}

rotate_usage_logs() {
  local log_dir="$1"
  local archive_dir="$2"
  local pattern="$3"
  local month="$4"
  local dry_run="$5"
  local source base target count=0

  if [ "$dry_run" -eq 0 ]; then
    mkdir -p "$archive_dir"
  fi

  while IFS= read -r -d '' source; do
    base="$(basename "$source")"
    target="$archive_dir/${month}-${base}.gz"
    if [ -e "$target" ]; then
      log "skip existing archive: $target"
      continue
    fi
    if [ "$dry_run" -eq 1 ]; then
      printf 'would archive %s -> %s\n' "$source" "$target"
    else
      gzip -c "-$GZIP_LEVEL" "$source" > "$target.tmp"
      mv "$target.tmp" "$target"
      rm -f -- "$source"
      log "archived $source -> $target"
    fi
    count=$((count + 1))
  done < <(find "$log_dir" -maxdepth 1 -type f -name "$pattern" -print0 | sort -z)

  printf 'processed %d file(s) for %s\n' "$count" "$month"
}

prune_archives() {
  local archive_dir="$1"
  local keep="$2"
  local dry_run="$3"
  local cutoff_days=$((keep * 31))

  [ -d "$archive_dir" ] || return 0
  if [ "$dry_run" -eq 1 ]; then
    find "$archive_dir" -maxdepth 1 -type f -name '*.log.gz' -mtime +"$cutoff_days" -print
  else
    find "$archive_dir" -maxdepth 1 -type f -name '*.log.gz' -mtime +"$cutoff_days" -print -delete
  fi
}
