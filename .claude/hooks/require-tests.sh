#!/usr/bin/env bash

PYTHON=".venv/Scripts/python"
[ ! -f "$PYTHON" ] && PYTHON=".venv/bin/python"

input=$(cat)

stop_active=$(printf '%s' "$input" | "$PYTHON" -c "
import sys, json
try:
    print(json.load(sys.stdin).get('stop_hook_active', False))
except Exception:
    print(False)
")

# Prevent infinite loop: if a Stop hook already fired this turn, skip.
[ "$stop_active" = "True" ] && exit 0

if ! output=$("$PYTHON" -m pytest tests/ -x --tb=short 2>&1); then
    printf '%s\n' "$output" >&2
    exit 2
fi

exit 0
