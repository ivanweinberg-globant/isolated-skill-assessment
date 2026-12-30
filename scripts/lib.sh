#!/usr/bin/env sh
# Shared helpers for POSIX inspect scripts.
# shellcheck disable=SC2034

isa_die() {
  echo "error: $*" >&2
  exit 1
}

isa_need_cmd() {
  command -v "$1" >/dev/null 2>&1 || isa_die "required command not found: $1"
}

isa_iso8601() {
  date -u +"%Y-%m-%dT%H:%M:%SZ"
}

isa_sha256() {
  _file=$1
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$_file" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$_file" | awk '{print $1}'
  else
    isa_die "neither sha256sum nor shasum is available"
  fi
}

isa_file_size() {
  if command -v stat >/dev/null 2>&1; then
    # GNU stat first, BSD fallback.
    stat -c %s "$1" 2>/dev/null || stat -f %z "$1"
  else
    wc -c <"$1" | tr -d ' '
  fi
}

isa_is_dangerous_zip_path() {
  _p=$1
  case "$_p" in
    /*|\\*|*:*) return 0 ;;
  esac
  case "$_p" in
    ..|../*|*/..|*/../*) return 0 ;;
  esac
  printf '%s' "$_p" | grep -q '\.\.' && return 0
  return 1
}
