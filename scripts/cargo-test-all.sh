#!/usr/bin/env bash

set -euo pipefail

curr_path=$(pwd)
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
script_name=$(basename "$0")

cleanup() {
    echo "Exiting from $script_name..."
    cd "$curr_path"
}
trap cleanup EXIT

cd "$script_dir/../.."

cargo t --workspace --all-targets --all-features --examples --benches
