#!/usr/bin/env bash
# The steps of action.yml. This has to run on Bash 3.2, which macOS ships.
set -euo pipefail

repository=https://github.com/lyren-lang/lyren

# Part of the cache key. Raise it when the content of the directory changes.
format=v1

fail() {
    # Escaped, so that an input cannot start a workflow command of its own.
    local text=$1
    text=${text//'%'/%25}
    text=${text//$'\r'/%0D}
    text=${text//$'\n'/%0A}
    echo "::error title=setup-lyren::$text"
    exit 1
}

# Check the version and the runner, and say where lyr goes.
plan() {
    local kind version=$VERSION key=
    if [[ $version =~ ^nightly-[0-9]{4}-[0-9]{2}-[0-9]{2}\.[1-9][0-9]*$ ]]; then
        kind=nightly
    elif [[ $version =~ ^[0-9a-fA-F]{64}$ ]]; then
        kind=commit
        version=$(tr A-F a-f <<< "$version")
    else
        fail "Cannot use the version '$version'. Give a tag such as nightly-2026-12-31.244 or a full commit ID of 64 hexadecimal digits."
    fi

    case $kind-$RUNNER_OS-$RUNNER_ARCH in
        nightly-Linux-X64 | nightly-Linux-ARM64) ;;
        commit-Linux-X64 | commit-macOS-ARM64)
            key=setup-lyren-$format-$RUNNER_OS-$RUNNER_ARCH-$version ;;
        nightly-macOS-ARM64)
            fail "Lyren has no nightly package for macOS. Give the commit ID of the tag instead. This prints it: git ls-remote $repository.git refs/tags/$version" ;;
        commit-Linux-ARM64)
            fail "Lyren cannot be built on Linux arm64 yet. Give a nightly tag that has a package for it." ;;
        *)
            fail "Lyren does not support $RUNNER_OS $RUNNER_ARCH. Use Linux x86-64, Linux arm64 or macOS on Apple silicon." ;;
    esac

    {
        echo "version=$version"
        echo "directory=$RUNNER_TEMP/setup-lyren/$version"
        echo "key=$key"
    } >> "$GITHUB_OUTPUT"
}

# Download the file $1 of the release into the current directory.
download() {
    local status url=$repository/releases/download/$VERSION/$1
    status=$(curl --silent --show-error --location --proto '=https' --retry 3 \
        --output "$1" --write-out '%{http_code}' "$url") || fail "Could not download $url"
    case $status in
        200) ;;
        404) fail "The release $VERSION has no $1. Either the tag does not exist or this nightly has no package for Linux $RUNNER_ARCH: $repository/releases/tag/$VERSION" ;;
        *) fail "Could not download $url: HTTP status $status" ;;
    esac
}

# Leave the package of a nightly in ./package.
fetch_nightly() {
    local name=lyren-linux-x86_64
    if [[ $RUNNER_ARCH == ARM64 ]]; then name=lyren-linux-aarch64; fi
    download "$name.tar.gz"
    download "$name.tar.gz.sha256"
    sha256sum --check "$name.tar.gz.sha256" ||
        fail "The checksum of $name.tar.gz is wrong. The download may be damaged."
    tar -xzf "$name.tar.gz"
    mv "$name" package
}

# Build a commit and leave the same files as in a nightly in ./package.
build_commit() {
    local lyr
    # The repository has SHA-256 object names. Git has to know before the first fetch.
    git init --quiet --object-format=sha256 source
    git -C source fetch --quiet --depth 1 "$repository.git" "$VERSION" ||
        fail "Could not fetch the commit $VERSION from $repository"
    git -C source checkout --quiet FETCH_HEAD
    source/x boot || fail "The boot of Lyren failed. Its output is above."
    lyr=$(cat source/.work/boot-path)
    # The boot names lyr by an absolute link into its own directory. lyr itself only
    # needs workspace-tools, so nothing else of the boot has to stay.
    mkdir package
    mv "${lyr%/lyr}/workspace-tools" package/
    ln -s workspace-tools/lyr package/lyr
}

install() {
    local work
    # It is there after a cache hit, or if the job has used this action before.
    if [[ ! -x $DIRECTORY/lyr ]]; then
        # The runner empties RUNNER_TEMP after the job.
        work=$(mktemp -d "$RUNNER_TEMP/setup-lyren.XXXXXXXX")
        cd "$work"
        if [[ $VERSION == nightly-* ]]; then fetch_nightly; else build_commit; fi
        mkdir -p "${DIRECTORY%/*}"
        mv package "$DIRECTORY"
    fi
    "$DIRECTORY/lyr" --help > /dev/null || fail "The installed lyr does not start."
    echo "$DIRECTORY" >> "$GITHUB_PATH"
    {
        echo "version=$VERSION"
        echo "path=$DIRECTORY/lyr"
    } >> "$GITHUB_OUTPUT"
    echo "Installed Lyren $VERSION in $DIRECTORY"
}

case ${1-} in
    plan) plan ;;
    install) install ;;
    *) echo 'Usage: setup.sh plan|install' >&2; exit 2 ;;
esac
