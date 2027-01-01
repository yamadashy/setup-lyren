#!/usr/bin/env bash
# Give setup.sh of this checkout the cache format $1, so that only jobs with the same one share a cache.
set -euo pipefail
cd "$(dirname "$0")/.."
sed "s/^format=v1\$/format=$1/" setup.sh > "$RUNNER_TEMP/setup.sh"
cat "$RUNNER_TEMP/setup.sh" > setup.sh
grep -qx "format=$1" setup.sh
