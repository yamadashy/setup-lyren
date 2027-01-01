#!/usr/bin/env bash
# Measure from `clock.sh start` until lyr --help and a first lyr run work.
# The arguments after the name of the measurement go before lyr. Needs GNU date.
set -euo pipefail
if [[ $1 == start ]]; then date +%s%3N > "$RUNNER_TEMP/clock"; exit; fi
name=$1
shift
start=$(< "$RUNNER_TEMP/clock")
ready=$(date +%s%3N)
"$@" lyr --help > /dev/null
help=$(date +%s%3N)
cd "$(mktemp -d)"
"$@" lyr new app
cd app
"$@" lyr run | tee output
run=$(date +%s%3N)
grep -qx 'Hello, app!' output
printf 'RESULT %s installed=%d help=%d run=%d (ms)\n' \
    "$name" $((ready - start)) $((help - start)) $((run - start)) |
    tee -a "$GITHUB_STEP_SUMMARY"
