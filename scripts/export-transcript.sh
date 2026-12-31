#!/usr/bin/env sh
# Export a Coda session transcript from the Coda SQLite database to Markdown.
# Read-only: never modifies the database.
# Usage:
#   ./scripts/export-transcript.sh --list [--db PATH]
#   ./scripts/export-transcript.sh --session ID --out DIR [--db PATH]
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source=lib.sh
. "$SCRIPT_DIR/lib.sh"

DB="$HOME/.coda/coda.db"
LIST=0
SESSION=""
OUT="work/transcripts"

while [ $# -gt 0 ]; do
  case "$1" in
    --db)
      DB=${2:?}
      shift 2
      ;;
    --list)
      LIST=1
      shift
      ;;
    --session)
      SESSION=${2:?}
      shift 2
      ;;
    --out)
      OUT=${2:?}
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 --list [--db PATH]"
      echo "       $0 --session ID --out DIR [--db PATH]"
      echo "Exports Coda session transcripts from the SQLite database (read-only)."
      exit 0
      ;;
    *)
      isa_die "unknown argument: $1"
      ;;
  esac
done

[ -f "$DB" ] || isa_die "database not found: $DB"
[ "$LIST" -eq 1 ] || [ -n "$SESSION" ] || isa_die "one of --list or --session is required"
case "$SESSION" in
  *[!a-f0-9-]*) isa_die "invalid session id: $SESSION" ;;
esac

EXPORT_JS=$(cat <<'NODE_EOF'
const { DatabaseSync } = require('node:sqlite');
const db = new DatabaseSync(process.argv[1], { readOnly: true });
const mode = process.argv[2];
const session = process.argv[3] || '';
if (mode === 'list') {
  const rows = db.prepare(
    'SELECT s.id, s.project_dir, s.title, s.created_at, COUNT(m.id) AS n ' +
    'FROM sessions s LEFT JOIN messages m ON m.session_id = s.id ' +
    'GROUP BY s.id ORDER BY s.created_at ASC'
  ).all();
  for (const r of rows) {
    const when = new Date(r.created_at).toISOString().slice(0, 16).replace('T', ' ');
    console.log(when + ' | ' + r.id + ' | ' + (r.project_dir || '') + ' | ' + (r.title || '') + ' | ' + r.n + ' messages');
  }
} else {
  const s = db.prepare('SELECT * FROM sessions WHERE id = ?').get(session);
  if (!s) { console.error('session not found: ' + session); process.exit(1); }
  const msgs = db.prepare('SELECT role, content FROM messages WHERE session_id = ? ORDER BY rowid ASC').all(session);
  console.log('# Coda session transcript');
  console.log('');
  console.log('- Session ID: ' + s.id);
  console.log('- Project: ' + (s.project_dir || ''));
  console.log('- Title: ' + (s.title || ''));
  console.log('- Created: ' + new Date(s.created_at).toISOString());
  console.log('- Updated: ' + new Date(s.updated_at).toISOString());
  console.log('- Messages: ' + msgs.length);
  for (const m of msgs) {
    console.log('');
    console.log('## [' + m.role + ']');
    console.log('');
    const c = m.content;
    if (typeof c !== 'string' || c === '') continue;
    let parts = null;
    try { parts = JSON.parse(c); } catch (e) { parts = null; }
    if (Array.isArray(parts)) {
      for (const p of parts) {
        if (!p || typeof p !== 'object') continue;
        if (p.type === 'text' && typeof p.text === 'string' && p.text.trim() !== '') {
          console.log(p.text);
          console.log('');
        } else if (p.type === 'tool-call') {
          console.log('> tool-call: ' + (p.toolName || '') + ' ' + JSON.stringify(p.args === undefined ? {} : p.args));
        } else if (p.type) {
          console.log('> ' + p.type + ': ' + JSON.stringify(p));
        }
      }
    } else {
      console.log(c);
    }
  }
}
NODE_EOF
)

have_node=0
command -v node >/dev/null 2>&1 && have_node=1
NODE_FLAGS=""
if [ "$have_node" -eq 1 ]; then
  if ! node -e "require('node:sqlite')" >/dev/null 2>&1; then
    if node --experimental-sqlite -e "require('node:sqlite')" >/dev/null 2>&1; then
      NODE_FLAGS="--experimental-sqlite"
    else
      have_node=0
    fi
  fi
fi

if [ "$have_node" -eq 1 ]; then
  if [ "$LIST" -eq 1 ]; then
    # shellcheck disable=SC2086
    node $NODE_FLAGS -e "$EXPORT_JS" "$DB" list ""
  else
    mkdir -p "$OUT"
    OUT_FILE="$OUT/$SESSION.md"
    # shellcheck disable=SC2086
    node $NODE_FLAGS -e "$EXPORT_JS" "$DB" session "$SESSION" >"$OUT_FILE"
    echo "transcript written: $OUT_FILE"
  fi
  exit 0
fi

if command -v sqlite3 >/dev/null 2>&1; then
  if [ "$LIST" -eq 1 ]; then
    sqlite3 -readonly "$DB" "SELECT datetime(s.created_at/1000, 'unixepoch') || ' | ' || s.id || ' | ' || coalesce(s.project_dir, '') || ' | ' || coalesce(s.title, '') || ' | ' || COUNT(m.id) || ' messages' FROM sessions s LEFT JOIN messages m ON m.session_id = s.id GROUP BY s.id ORDER BY s.created_at;"
    exit 0
  fi
  mkdir -p "$OUT"
  OUT_FILE="$OUT/$SESSION.md"
  PROJ=$(sqlite3 -readonly "$DB" "SELECT coalesce(project_dir, '') FROM sessions WHERE id = '$SESSION';")
  TITLE=$(sqlite3 -readonly "$DB" "SELECT coalesce(title, '') FROM sessions WHERE id = '$SESSION';")
  CREATED=$(sqlite3 -readonly "$DB" "SELECT datetime(created_at/1000, 'unixepoch') FROM sessions WHERE id = '$SESSION';")
  UPDATED=$(sqlite3 -readonly "$DB" "SELECT datetime(updated_at/1000, 'unixepoch') FROM sessions WHERE id = '$SESSION';")
  COUNT=$(sqlite3 -readonly "$DB" "SELECT COUNT(*) FROM messages WHERE session_id = '$SESSION';")
  US=$(printf '\037')
  {
    echo "# Coda session transcript"
    echo ""
    echo "- Session ID: $SESSION"
    echo "- Project: $PROJ"
    echo "- Title: $TITLE"
    echo "- Created: $CREATED"
    echo "- Updated: $UPDATED"
    echo "- Messages: $COUNT"
    sqlite3 -readonly "$DB" "SELECT role || char(31) || coalesce(content, '') FROM messages WHERE session_id = '$SESSION' ORDER BY rowid;" |
      while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in
          *"$US"*)
            role=${line%%"$US"*}
            rest=${line#*"$US"}
            printf '\n## [%s]\n\n' "$role"
            if [ -n "$rest" ]; then
              printf '%s\n' "$rest"
            fi
            ;;
          *)
            printf '%s\n' "$line"
            ;;
        esac
      done
  } >"$OUT_FILE"
  echo "transcript written: $OUT_FILE"
  exit 0
fi

isa_die "neither node (with node:sqlite) nor sqlite3 is available; install one to export transcripts"
