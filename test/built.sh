#!/usr/bin/env bash
# Check that this job has built Lyren $1 times and not taken it from a cache.
set -euo pipefail
shopt -s nullglob
builds=("$RUNNER_TEMP"/setup-lyren.*/source/.work/boot-path)
echo "Builds in this job: ${#builds[@]}"
[[ ${#builds[@]} == "$1" ]]
