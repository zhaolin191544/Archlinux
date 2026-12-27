#!/usr/bin/env bash
# Focus a running window matching APP_ID_REGEX, otherwise launch COMMAND.
# Usage: dock-app.sh <app-id-regex> <command> [args...]
set -euo pipefail
pattern=${1:?}
shift
id=$(niri msg -j windows 2>/dev/null | python3 -c '
import json, re, sys
pat = re.compile(sys.argv[1], re.I)
try:
    wins = json.load(sys.stdin)
except Exception:
    sys.exit(0)
# Prefer the focused match, else the most recently focused.
best = None
best_ts = -1
for w in wins:
    if not pat.search(w.get("app_id") or ""):
        continue
    if w.get("is_focused"):
        print(w["id"])
        sys.exit(0)
    ts = (w.get("focus_timestamp") or {}).get("secs") or 0
    if ts >= best_ts:
        best, best_ts = w["id"], ts
if best is not None:
    print(best)
' "$pattern")
if [[ -n "${id:-}" ]]; then
  niri msg action focus-window --id "$id"
else
  exec "$@"
fi
