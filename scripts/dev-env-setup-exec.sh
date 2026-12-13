#!/usr/bin/env bash

set -euo pipefail

usage() {
    cat <<'EOF'
Usage:
  dev-env-setup-exec.sh <script-path> [args ...]

Runs <script-path> (relative to her_on-scripts-dev-env-setup/scripts) from the
her_on-scripts-dev-env-setup submodule, keeping the caller's working directory, arguments
and exit code. Initializes the submodule first when it is not checked out yet
(fresh, non-recursive clone).
EOF
}

die() {
    echo "ERROR: $*" >&2
    exit 1
}

[[ $# -ge 1 && "$1" != "-h" && "$1" != "--help" ]] || {
    usage
    exit 1
}

SUBMODULE=her_on-scripts-dev-env-setup
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET="$REPO_DIR/$SUBMODULE/scripts/$1"
shift

# --checkout also covers a submodule configured `update = none` in .gitmodules.
if [[ ! -f "$TARGET" ]]; then
    echo "== $SUBMODULE submodule is not checked out, initializing it in: $REPO_DIR" >&2
    git -C "$REPO_DIR" submodule update --init --checkout -- "$SUBMODULE" >&2 \
        || die "Could not initialize $SUBMODULE. Run manually: git -C \"$REPO_DIR\" submodule update --init --checkout -- $SUBMODULE"
    [[ -f "$TARGET" ]] || die "Script not found in $SUBMODULE: $TARGET"
fi

exec bash "$TARGET" "$@"
