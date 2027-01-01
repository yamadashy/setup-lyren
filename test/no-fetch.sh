#!/usr/bin/env bash
# Let git fail on a fetch for the rest of the job. Then a commit can only come from the cache.
set -euo pipefail
mkdir "$RUNNER_TEMP/no-fetch"
cat > "$RUNNER_TEMP/no-fetch/git" <<EOF
#!/bin/sh
case " \$* " in *' fetch '*) echo 'This job must not fetch.' >&2; exit 1 ;; esac
exec "$(command -v git)" "\$@"
EOF
chmod +x "$RUNNER_TEMP/no-fetch/git"
echo "$RUNNER_TEMP/no-fetch" >> "$GITHUB_PATH"
