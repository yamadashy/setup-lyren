#!/usr/bin/env bash
# What the action has to refuse, and the message for it. Needs Linux tools and the network.
set -euo pipefail
setup=$(cd "$(dirname "$0")/.." && pwd)/setup.sh
nightly="nightly-2026-12-31.244"
commit=f77d4f5e14caac7ca4b54f7575b47b1267affd494c3089a07c9d167af5bb1850
export RUNNER_TEMP GITHUB_OUTPUT GITHUB_PATH
RUNNER_TEMP=$(mktemp -d)
GITHUB_OUTPUT=$RUNNER_TEMP/output
GITHUB_PATH=$RUNNER_TEMP/path
failed=0

# refuse MESSAGE COMMAND... passes if the command fails with the message.
refuse() {
    local message=$1 output
    shift
    if output=$("$@" 2>&1); then
        echo "not ok: no failure, expected: $message"; failed=1
    elif [[ $output != *"$message"* ]]; then
        echo "not ok: expected: $message"; echo "$output"; failed=1
    elif [[ $(grep -c '^::' <<< "$output") != 1 ]]; then
        echo "not ok: more than one workflow command"; echo "$output"; failed=1
    else
        echo "ok: $message"
    fi
}

plan() { env RUNNER_OS="$1" RUNNER_ARCH="$2" VERSION="$3" bash "$setup" plan; }
install() {
    env RUNNER_OS=Linux RUNNER_ARCH="$1" VERSION="$2" DIRECTORY="$RUNNER_TEMP/$1-$2" \
        bash "$setup" install
}

for version in '' latest nightly main v1.0.0 "${commit:0:40}" "${commit}0" "${commit%?}g" \
    nightly-2026-12-31 nightly-2026-12-31.0 "$nightly/../x" " $nightly" "$nightly"$'\n::notice::x' \
    '$(touch injected)' '"; exit 0; "'; do
    refuse 'Cannot use the version' plan Linux X64 "$version"
done
refuse 'no nightly package for macOS' plan macOS ARM64 "$nightly"
refuse 'cannot be built on Linux arm64' plan Linux ARM64 "$commit"
refuse 'does not support Windows X64' plan Windows X64 "$nightly"
refuse 'does not support macOS X64' plan macOS X64 "$commit"
[[ ! -e $GITHUB_OUTPUT ]] || { echo 'not ok: a refused plan has written outputs'; failed=1; }

refuse 'has no lyren-linux-x86_64.tar.gz' install X64 nightly-2026-12-31.99999
refuse 'no package for Linux ARM64' install ARM64 "$nightly"
refuse 'Could not fetch the commit' install X64 "${commit//[0-9]/0}"

# A curl that damages the archive after the download.
mkdir "$RUNNER_TEMP/bin"
cat > "$RUNNER_TEMP/bin/curl" <<EOF
#!/usr/bin/env bash
"$(command -v curl)" "\$@" || exit
if [[ -f lyren-linux-x86_64.tar.gz ]]; then echo damaged >> lyren-linux-x86_64.tar.gz; fi
EOF
chmod +x "$RUNNER_TEMP/bin/curl"
PATH=$RUNNER_TEMP/bin:$PATH refuse 'checksum of lyren-linux-x86_64.tar.gz is wrong' install X64 "$nightly"
[[ ! -e $RUNNER_TEMP/X64-$nightly && ! -e $GITHUB_PATH ]] ||
    { echo 'not ok: a refused install has left files'; failed=1; }
exit "$failed"
