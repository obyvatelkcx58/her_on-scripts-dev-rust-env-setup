# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-13

Initial release.

### Added

- `scripts/cargo-tools.sh`: sets up a local Rust development environment on Debian/Ubuntu (also WSL) or Fedora: system packages, rustup with the stable and nightly toolchains, cargo-binstall (pinned, verified archive) and cargo tools, pre-commit.
- `scripts/windows-gnu`, `scripts/windows-msvc`: Rust environment setup for Windows, GNU and MSVC toolchains.
- `scripts/cargo-build-all.sh`, `scripts/cargo-test-all.sh`: build / test the whole workspace, all targets and features.
- `scripts/cargo-generate-lockfile.py`, `scripts/cargo-sort.py`, `scripts/rust-apply-base-toml-files.py`.
- `rust`: base .toml config files of cargo tools (clippy, rustfmt, cargo-audit, cargo-deny, lints, `.cargo/config.toml`).
- `her_on-scripts-dev-env-setup` as a submodule: `scripts/git-sync-submodules.sh`, `git-remove-submodule.sh`, `make-help.sh` and `perms.sh` run its scripts.
