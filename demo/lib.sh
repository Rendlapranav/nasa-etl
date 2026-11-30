# Shared helpers for the demo scripts. Sourced by run.sh and demo/*.sh; not meant to be run directly.
# Environment: DEMO_AUTO=1 runs every step without waiting for Enter (rehearsal / testing).

DEMO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$DEMO_ROOT" || exit 1

if [ -t 1 ]; then
  B=$'\e[1m'; DIM=$'\e[2m'; CY=$'\e[36m'; GR=$'\e[32m'; YE=$'\e[33m'; RD=$'\e[31m'; RS=$'\e[0m'
else
  B=; DIM=; CY=; GR=; YE=; RD=; RS=
fi

# Java 8 + project Hadoop conf + virtualenv + (optional) services. Idempotent; safe in a subshell.
ensure_env() {
  # shellcheck disable=SC1091
  source "$DEMO_ROOT/scripts/env.sh" > /dev/null || { echo "${RD}Java 8 environment failed. Run: bash run.sh setup${RS}" >&2; return 1; }
  [ -f "$DEMO_ROOT/.venv/bin/activate" ] || { echo "${RD}Not set up yet. Run: bash run.sh setup${RS}" >&2; return 1; }
  # shellcheck disable=SC1091
  source "$DEMO_ROOT/.venv/bin/activate"
}

ensure_services() {
  python "$DEMO_ROOT/scripts/manage.py" start > /dev/null 2>&1 || {
    echo "${RD}Could not start PostgreSQL/MongoDB. Run: bash run.sh check${RS}" >&2; return 1; }
}

banner() { printf '\n%s== %s ==%s\n' "$B$CY" "$1" "$RS"; }
say()    { printf '%sSAY:%s %s\n' "$YE" "$RS" "$1"; }

wait_enter() {
  [ "${DEMO_AUTO:-0}" = 1 ] && return 0
  local ans
  read -r -p "${DIM}$1  [Enter = run, s = skip, q = quit segment]${RS} " ans || return 1
  case "$ans" in s|S) return 2 ;; q|Q) exit 0 ;; esac
}

# step "title" "what to say" "command" ["command text to display instead"]
step() {
  local title="$1" talk="$2" cmd="$3" shown="${4:-$3}" rc=0
  banner "$title"
  [ -n "$talk" ] && say "$talk"
  printf '%s$ %s%s\n' "$GR" "$shown" "$RS"
  wait_enter "" || rc=$?
  [ "$rc" = 2 ] && { echo "${DIM}(skipped)${RS}"; return 0; }
  [ "$rc" != 0 ] && return 0
  eval "$cmd"
  rc=$?
  [ "$rc" != 0 ] && echo "${RD}(command exited with status $rc)${RS}"
  return 0
}

# Only talk, no command (for explanations or screen sharing a document).
talk() { banner "$1"; shift; for line in "$@"; do say "$line"; done; [ "${DEMO_AUTO:-0}" = 1 ] || read -r -p "${DIM}[Enter to continue]${RS} " _ || true; }

# Newest completed run of a pipeline (empty if none). Used to compare runs across segments.
latest_run() {
  python - "$1" <<'PY'
import sys
from nasa_etl import config, db
conn = db.connect(config.load_config())
cur = conn.cursor()
cur.execute("select max(run_id) from runs where pipeline_name=%s and status='completed'", (sys.argv[1],))
print(cur.fetchone()[0] or "")
PY
}

# Id of the newest completed demo run of a pipeline (2 batches of 10,000 July records). If none exists yet,
# the run is executed first, so every part (P1-P4) works on its own, in any order, on a fresh database.
demo_run() {
  local id
  id=$(_demo_run_id "$1")
  if [ -z "$id" ]; then
    echo "${DIM}(no demo run of $1 yet; running it first)${RS}" >&2
    python -m nasa_etl -p "$1" -i "$DEMO_INPUT" -b "$DEMO_BATCH" --max-batches 2 --no-report >&2 || return 1
    id=$(_demo_run_id "$1")
  fi
  printf '%s' "$id"
}
_demo_run_id() {
  python - "$1" "$DEMO_BATCH" <<'PY'
import sys
from nasa_etl import config, db
conn = db.connect(config.load_config())
cur = conn.cursor()
cur.execute("select max(run_id) from runs where pipeline_name=%s and status='completed' and batch_size_config=%s "
            "and non_empty_batches=2 and total_processed_records=%s", (sys.argv[1], int(sys.argv[2]), 2 * int(sys.argv[2])))
print(cur.fetchone()[0] or "")
PY
}

# psql against the project's private PostgreSQL; the password never appears on screen or in argv.
demo_psql() {
  local conn
  conn=$(python - <<'PY'
from dotenv import dotenv_values
v = dotenv_values(".env")
print("PGPASSWORD=%s\nhost=127.0.0.1 port=%s dbname=%s user=%s" % (
    v["PG_PASSWORD"], v.get("PG_PORT", "55432"), v.get("PG_DATABASE", "etl_phase1_demo"), v.get("PG_USER", "etl_user")))
PY
)
  PGPASSWORD="$(printf '%s' "$conn" | sed -n '1s/^PGPASSWORD=//p')" psql "$(printf '%s' "$conn" | sed -n 2p)" "$@"
}

DEMO_INPUT="data/raw/NASA_access_log_Jul95"
DEMO_BATCH=10000

# Name card: shows the presenter of a part in large text, so the name is visible in the recording.
# Names come from demo/team.conf (PART=Full Name).
team_name() { sed -n "s/^$1=//p" "$DEMO_ROOT/demo/team.conf" 2>/dev/null | head -1; }
name_card() {
  local part="$1" title="$2" who
  who=$(team_name "$part"); who="${who:-$part}"
  printf '\n%s############################################################%s\n' "$B$CY" "$RS"
  printf '%s#  NASA Log ETL  |  Part %s: %s%s\n' "$B$CY" "$part" "$title" "$RS"
  printf '%s#  Presenter: %s%s\n' "$B$CY" "$who" "$RS"
  printf '%s############################################################%s\n' "$B$CY" "$RS"
}
all_names() { sed -n 's/^P[0-9]=//p' "$DEMO_ROOT/demo/team.conf" 2>/dev/null | paste -sd, - | sed 's/,/, /g'; }

# Id of the newest completed run of any pipeline (used after a menu choice, when the pipeline is not known).
newest_run() {
  python - <<'PY'
from nasa_etl import config, db
cur = db.connect(config.load_config()).cursor()
cur.execute("select max(run_id) from runs where status='completed'")
print(cur.fetchone()[0] or "")
PY
}
