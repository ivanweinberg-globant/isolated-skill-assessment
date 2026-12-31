#!/usr/bin/env sh
# Confidentiality check for evidence-pack material (transcripts, notes, reports).
# Scans one text file against six categories and writes a review report.
# This script never declares a file safe to share; the person decides.
# Usage: ./scripts/confidentiality-check.sh --file PATH --out DIR [--watchlist FILE]
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source=lib.sh
. "$SCRIPT_DIR/lib.sh"

FILE=""
OUT="work/confidentiality"
WATCHLIST=""

while [ $# -gt 0 ]; do
  case "$1" in
    --file)
      FILE=${2:?}
      shift 2
      ;;
    --out)
      OUT=${2:?}
      shift 2
      ;;
    --watchlist)
      WATCHLIST=${2:?}
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 --file PATH --out DIR [--watchlist FILE]"
      echo "Checks a text file for PII, credentials, links, dates, client/project"
      echo "names, and repository names. Writes confidentiality-report.md."
      exit 0
      ;;
    *)
      isa_die "unknown argument: $1"
      ;;
  esac
done

[ -n "$FILE" ] || isa_die "--file is required"
[ -f "$FILE" ] || isa_die "file not found: $FILE"
[ -n "$WATCHLIST" ] || WATCHLIST=""
if [ -n "$WATCHLIST" ] && [ ! -f "$WATCHLIST" ]; then
  isa_die "watchlist not found: $WATCHLIST"
fi

mkdir -p "$OUT"
REPORT="$OUT/confidentiality-report.md"
STAMP=$(isa_iso8601)

# Patterns (POSIX ERE)
EMAIL_RE='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
PHONE_RE='(\+[0-9]{1,3}[ .-]?)?[0-9]{3}[ .-][0-9]{3}[ .-][0-9]{4}'
CRED_TOKEN_RE='ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[A-Z0-9]{12,}|sk-[A-Za-z0-9_-]{16,}|xox[baprs]-[A-Za-z0-9-]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{5,}'
CRED_KV_RE='(password|passwd|secret|api_key|apikey|access_token|auth_token|token)[[:space:]]*[:=]'
LINK_RE='https?://[A-Za-z0-9./_%?&=+~#-]+'
DATE_ISO_RE='[0-9]{4}-[0-9]{2}-[0-9]{2}'
DATE_MON_RE='(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*[[:space:]]+[0-9]{1,2},?[[:space:]]+[0-9]{4}'
DATE_SLASH_RE='[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}'
REPO_GH_RE='github\.com/[A-Za-z0-9._-]+/[A-Za-z0-9._-]+'

# scan_re PATTERN [case-insensitive]
# Prints "line: snippet" (snippet capped at 80 chars), one per match.
# -a treats the file as text even if it contains NUL bytes (e.g. transcripts
# that captured binary tool output); without it grep prints "Binary file ...
# matches" and the findings are lost.
scan_re() {
  _ci=""
  [ "${2:-0}" = "1" ] && _ci="-i"
  grep -a -n $_ci -E "$1" "$FILE" 2>/dev/null | awk -F: '{
    line = $1
    rest = $0
    sub(/^[0-9]+:/, "", rest)
    sub(/^[ \t]+/, "", rest)
    if (length(rest) > 80) rest = substr(rest, 1, 80) "..."
    print line ": " rest
  }' || true
}

# scan_watchlist: one fixed-string, case-insensitive pass per watchlist term.
scan_watchlist() {
  [ -n "$WATCHLIST" ] || return 0
  while IFS= read -r term || [ -n "$term" ]; do
    case "$term" in
      '' | \#*) continue ;;
    esac
    grep -a -n -i -F "$term" "$FILE" 2>/dev/null | awk -F: '{
      line = $1
      rest = $0
      sub(/^[0-9]+:/, "", rest)
      sub(/^[ \t]+/, "", rest)
      if (length(rest) > 80) rest = substr(rest, 1, 80) "..."
      print line ": " rest
    }' || true
  done <"$WATCHLIST"
}

FIND_PII=$(printf '%s\n%s' "$(scan_re "$EMAIL_RE" 1)" "$(scan_re "$PHONE_RE" 0)")
FIND_CRED=$(printf '%s\n%s' "$(scan_re "$CRED_TOKEN_RE" 0)" "$(scan_re "$CRED_KV_RE" 1)")
FIND_LINK=$(scan_re "$LINK_RE" 0)
FIND_DATE=$(printf '%s\n%s\n%s' "$(scan_re "$DATE_ISO_RE" 0)" "$(scan_re "$DATE_MON_RE" 0)" "$(scan_re "$DATE_SLASH_RE" 0)")
FIND_CLIENT=$(scan_watchlist)
FIND_REPO=$(printf '%s\n%s' "$(scan_watchlist)" "$(scan_re "$REPO_GH_RE" 0)")

# Drop blank lines and duplicate findings, preserving order.
clean() {
  printf '%s\n' "$1" | grep -v '^[[:space:]]*$' | awk '!seen[$0]++' || true
}
FIND_PII=$(clean "$FIND_PII")
FIND_CRED=$(clean "$FIND_CRED")
FIND_LINK=$(clean "$FIND_LINK")
FIND_DATE=$(clean "$FIND_DATE")
FIND_CLIENT=$(clean "$FIND_CLIENT")
FIND_REPO=$(clean "$FIND_REPO")

verdict_for() {
  if [ -n "$1" ]; then
    echo "NEEDS REVIEW"
  else
    echo "CLEAN"
  fi
}

V_PII=$(verdict_for "$FIND_PII")
V_CRED=$(verdict_for "$FIND_CRED")
V_LINK=$(verdict_for "$FIND_LINK")
V_DATE=$(verdict_for "$FIND_DATE")
V_CLIENT=$(verdict_for "$FIND_CLIENT")
V_REPO=$(verdict_for "$FIND_REPO")

NEEDS=0
for v in "$V_PII" "$V_CRED" "$V_LINK" "$V_DATE" "$V_CLIENT" "$V_REPO"; do
  [ "$v" = "NEEDS REVIEW" ] && NEEDS=$((NEEDS + 1))
done

section() {
  # $1 = title, $2 = verdict, $3 = findings, $4 = note
  {
    echo "## $1"
    echo ""
    echo "Verdict: **$2**"
    echo ""
    if [ -n "$3" ]; then
      printf '%s\n' "$3" | sed 's/^/- /'
    else
      echo "- no findings"
    fi
    echo ""
    if [ -n "$4" ]; then
      echo "_$4_"
      echo ""
    fi
  }
}

{
  echo "# Confidentiality report"
  echo ""
  echo "- File: $FILE"
  echo "- Checked at: $STAMP"
  if [ -n "$WATCHLIST" ]; then
    echo "- Watchlist: $WATCHLIST"
  else
    echo "- Watchlist: none (client/project and repository name checks use built-in patterns only)"
  fi
  echo ""
  section "1. PII (emails, phone numbers)" "$V_PII" "$FIND_PII" "Emails and phone-shaped numbers. Review each hit in context."
  section "2. Credentials (tokens, keys, secrets)" "$V_CRED" "$FIND_CRED" "Known token shapes and key=value assignments. Any real credential must be removed."
  section "3. Links (all http/https URLs)" "$V_LINK" "$FIND_LINK" "Every URL is listed; classify each as public or non-public."
  section "4. Dates (ISO, month-name, D/M/YYYY)" "$V_DATE" "$FIND_DATE" "All date-shaped strings. Internal dates are expected to be false positives; keep only the ones that matter."
  section "5. Client / project names (watchlist)" "$V_CLIENT" "$FIND_CLIENT" "Case-insensitive fixed-string matches from the watchlist."
  section "6. Repository names (watchlist + github.com refs)" "$V_REPO" "$FIND_REPO" "Watchlist matches plus every github.com/owner/repo reference."
  echo "## Overall"
  echo ""
  if [ "$NEEDS" -eq 0 ]; then
    echo "All six categories report CLEAN. This script does not declare the file safe to share; the person confirms each box."
  else
    echo "$NEEDS of 6 categories report NEEDS REVIEW. This script does not declare the file safe to share; the person confirms each box."
  fi
  echo ""
} >"$REPORT"

echo "report written: $REPORT"
echo "categories needing review: $NEEDS/6"
