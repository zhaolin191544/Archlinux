#!/usr/bin/env python3
"""Report whether a dock-pinned app is running, for the CSS indicator dot."""
import json
import re
import subprocess
import sys

pat = re.compile(sys.argv[1], re.I) if len(sys.argv) > 1 else None
running = False
if pat:
    try:
        wins = json.loads(subprocess.check_output(["niri", "msg", "-j", "windows"]))
        running = any(pat.search(w.get("app_id") or "") for w in wins)
    except Exception:
        running = False
print(json.dumps({"text": " ", "class": "running" if running else "idle"}))
