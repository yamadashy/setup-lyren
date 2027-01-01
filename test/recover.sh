#!/usr/bin/env bash
# An incomplete directory, as from a damaged cache, must not stop an install. Linux x86-64.
set -euo pipefail
setup=$(cd "$(dirname "$0")/.." && pwd)/setup.sh
RUNNER_TEMP=$(mktemp -d)
export RUNNER_TEMP GITHUB_OUTPUT=$RUNNER_TEMP/output GITHUB_PATH=$RUNNER_TEMP/path
export VERSION=nightly-2026-12-31.244 DIRECTORY=$RUNNER_TEMP/lyren
mkdir -p "$DIRECTORY/workspace-tools"
ln -s workspace-tools/lyr "$DIRECTORY/lyr"
touch "$DIRECTORY/left"
bash "$setup" install
[[ ! -e $DIRECTORY/left && ! -e $DIRECTORY/package ]]
PATH=$(< "$GITHUB_PATH"):$PATH bash "${0%/*}/project.sh" "$DIRECTORY/lyr"
