#!/usr/bin/env bash

PYTHON=".venv/Scripts/python"
[ ! -f "$PYTHON" ] && PYTHON=".venv/bin/python"

input=$(cat)

tool_name=$(printf '%s' "$input" | "$PYTHON" -c "
import sys, json
try:
    print(json.load(sys.stdin).get('tool_name', ''))
except Exception:
    print('')
")

file_path=$(printf '%s' "$input" | "$PYTHON" -c "
import sys, json
try:
    d = json.load(sys.stdin)
    inp = d.get('tool_input', {})
    print(inp.get('file_path', inp.get('path', '')))
except Exception:
    print('')
")

timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
printf '[%s] %s: %s\n' "$timestamp" "$tool_name" "$file_path" >> .claude/edit-log.txt

exit 0
