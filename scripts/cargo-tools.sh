#!/usr/bin/env bash

set -euo pipefail

# applies only to debian-based distro; on effect on Fedora etc
export DEBIAN_FRONTEND=noninteractive

# Detect the system package manager once and expose a uniform `pm_install`.
# Package names differ between Debian/Ubuntu (apt) and Fedora/RHEL (dnf/yum),
# so each caller passes the right list for the detected PM.
if command -v apt-get >/dev/null 2>&1 && command -v dpkg >/dev/null 2>&1; then
    PKG_MGR="apt"
elif command -v dnf >/dev/null 2>&1 && command -v rpm >/dev/null 2>&1; then
    PKG_MGR="dnf"
else
    echo "[ERROR] No supported package manager found (apt-get or dnf)." >&2
    exit 1
fi

echo "[INFO] Detected package manager: ${PKG_MGR}"

pm_update() {
    case "$PKG_MGR" in
        apt) sudo apt-get update ;;
        dnf) sudo dnf -y makecache ;;
    esac
}

pm_install() {
    case "$PKG_MGR" in
        apt) sudo apt-get install -y "$@" ;;
        dnf) sudo dnf install -y "$@" ;;
    esac
}

echo "[INFO] Installing system dependencies..."

pm_update

if [ "$PKG_MGR" = "apt" ]; then
    pm_install \
        build-essential \
        curl \
        git \
        pkg-config \
        libssl-dev \
        libpq-dev \
        lua5.4 \
        liblua5.4-dev \
        clang \
        cmake \
        jq \
        unzip \
        zip \
        python3 \
        python3-pip \
        pipx \
        graphviz \
        linux-tools-common \
        linux-tools-generic
else
    # Fedora / RHEL equivalents
    pm_install \
        gcc \
        gcc-c++ \
        make \
        curl \
        git \
        pkgconf-pkg-config \
        openssl-devel \
        libpq-devel \
        lua \
        lua-devel \
        clang \
        cmake \
        jq \
        unzip \
        zip \
        python3 \
        python3-devel \
        python3-pip \
        pipx \
        graphviz \
        perf
fi

echo "[INFO] Installing rustup..."

if ! command -v rustup >/dev/null 2>&1; then
    curl https://sh.rustup.rs -sSf | sh -s -- -y
fi
rustup self update

source "$HOME/.cargo/env"

echo "[INFO] Installing Rust toolchains..."

rustup toolchain install stable
rustup toolchain install nightly

rustup default stable

echo "[INFO] Installing Rust components..."

rustup component add rustfmt clippy rust-src
rustup component add rustfmt clippy rust-src --toolchain nightly

echo "[INFO] Installing cargo-binstall..."

if ! command -v cargo-binstall >/dev/null 2>&1; then
    sh "$(dirname "${BASH_SOURCE[0]}")/install-cargo-binstall.sh"
fi

echo "[INFO] Installing cargo tools..."

cargo binstall -y \
    cargo-audit \
    cargo-auditable \
    cargo-bundle \
    cargo-deny \
    cargo-edit@0.13.13 \
    cargo-expand \
    cargo-license \
    cargo-llvm-cov \
    cargo-msrv \
    cargo-release \
    cargo-sort \
    cargo-update \
    cargo-watch \
    cross \
    flamegraph \
    git-cliff \
    licensure \
    tokei \
    typos-cli \
    wasm-tools

echo "[INFO] Installing optional tools..."

cargo binstall -y \
    tokio-console \
    cargo-deps

echo "[INFO] Installing pre-commit..."

pipx install pre-commit || true

echo "[INFO] Verifying installation..."

rustup --version
cargo --version
rustc --version
cargo fmt --version
cargo +nightly fmt --version
cargo clippy --version
cross --version
licensure --version
typos --version

# rest of useful tools for development and testing..
pm_update
if [ "$PKG_MGR" = "apt" ]; then
    # mqtt server
    pm_install mosquitto
    # mqtt pub sub clients
    pm_install mosquitto-clients
else
    # Fedora ships the mosquitto_pub/mosquitto_sub clients inside the main package
    pm_install mosquitto
fi

echo "[INFO] Environment setup completed successfully."
