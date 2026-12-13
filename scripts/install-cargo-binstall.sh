#!/bin/sh
set -eu

version=1.29.0
# SHA-256 digests of the matching cargo-bins/cargo-binstall release assets.
case "$(uname -m)" in
    x86_64)
        target=x86_64-unknown-linux-musl
        digest=c8e8f2b51819b8b58603d38419898a610b9e571182a3344afe5e728004c62609 ;;
    aarch64)
        target=aarch64-unknown-linux-musl
        digest=0c68315ba8b896fdcade22d1b570466a5c0f042bf16f7ca7f45a1cec6b47157f ;;
    armv7l)
        target=armv7-unknown-linux-musleabihf
        digest=83197d7c162f40b70324595c9bd557b71bbe000e0ac91804aaae80f989c0687d ;;
    riscv64)
        target=riscv64gc-unknown-linux-musl
        digest=9a5ca755a867b6d727587d5a6aab90dc0a20e0294ce19cc711d2ad0013b02bba ;;
    *)
        echo "No verified cargo-binstall archive for $(uname -m)" >&2
        exit 1 ;;
esac

workdir=$(mktemp -d)
trap 'rm -rf "$workdir"' EXIT
cd "$workdir"
curl --fail --location --silent --show-error --proto '=https' --tlsv1.2 \
    "https://github.com/cargo-bins/cargo-binstall/releases/download/v${version}/cargo-binstall-${target}.tgz" \
    --output cargo-binstall.tgz
printf '%s  %s\n' "$digest" cargo-binstall.tgz | sha256sum -c -
tar -xzf cargo-binstall.tgz cargo-binstall
./cargo-binstall --self-install
