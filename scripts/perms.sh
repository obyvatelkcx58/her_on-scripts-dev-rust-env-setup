#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# her_on-scripts-dev-env-setup's perms.sh defaults its root to its own parent dir (her_on-scripts-dev-env-setup/scripts),
# so unless the caller asked for --use-cwd, pin the root to this repository as before.
for arg in "$@"; do
    case "$arg" in
        -c|--use-cwd) exec bash "$SCRIPT_DIR/dev-env-setup-exec.sh" unix/perms.sh "$@" ;;
        --) break ;;
    esac
done

cd "$SCRIPT_DIR/.."
exec bash "$SCRIPT_DIR/dev-env-setup-exec.sh" unix/perms.sh --use-cwd "$@"
