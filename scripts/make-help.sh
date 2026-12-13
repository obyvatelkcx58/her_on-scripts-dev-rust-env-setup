#!/usr/bin/env bash

set -euo pipefail

exec bash "$(dirname "${BASH_SOURCE[0]}")/dev-env-setup-exec.sh" unix/make-help.sh "$@"
