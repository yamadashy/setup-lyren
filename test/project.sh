#!/usr/bin/env bash
# Use lyr from PATH in a new project. $1 is the path that the action has returned.
set -euo pipefail
[[ $(command -v lyr) == "$1" ]] || { echo "PATH has $(command -v lyr), not $1" >&2; exit 1; }
cd "$(mktemp -d)"
lyr new app
cd app
lyr check
lyr test
lyr run | tee output
grep -qx 'Hello, app!' output
