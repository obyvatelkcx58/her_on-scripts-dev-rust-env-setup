# her_on-scripts-dev-rust-env-setup

Shell, python helper scripts for Rust devs/agents to streamline repetitive tasks during development phase of Rust projects.

## Introduction

This project provides Rust base .toml config files of cargo tools and dev helper scripts to simplify, accelerate, and automate the tasks related to building, testing and keeping in shape Rust-based applications/libraries aka crates, either locally or on build agents.

This project is meant to be referenced in other Rust-based executables/libraries as git submodule.

Generic, not Rust related scripts (git, unix) live in [her_on-scripts-dev-env-setup](https://github.com/obyvatelkcx58/her_on-scripts-dev-env-setup), the submodule `her_on-scripts-dev-env-setup` of this repository. Projects which are not Rust-related shall reference it directly.

## Contributing

Contribution rules and project workflow notes live in [CONTRIBUTING.md](CONTRIBUTING.md). AI agents should read [AGENTS.md](AGENTS.md) as well.

## TL;DR

| Folder | Scope | Description |
|--------|-------|-------------|
| `.vscode` | **DEV** | Stores **shared global settings** (theme, fonts, formatting, etc.) to ensure a consistent development environment across the team. |
| `her_on-scripts-dev-env-setup` | **DEV \| CI** | Submodule with the generic git and unix helper scripts. `scripts/git-sync-submodules.sh`, `git-remove-submodule.sh`, `make-help.sh` and `perms.sh` run them via `scripts/dev-env-setup-exec.sh`, which checks the submodule out when needed. |
| `rust` | **DEV \| CI** | Base .toml config files of cargo tools (clippy, rustfmt, cargo-audit, cargo-deny, lints, `.cargo/config.toml`), see [rust/README.md](rust/README.md). |
| `scripts` | **DEV \| CI** | Rust developer helper scripts: local environment setup, build / test of a whole workspace, lockfile generation, `Cargo.toml` sorting, synchronization of the base .toml files. |

## Getting Started

```bash
git submodule add https://github.com/obyvatelkcx58/her_on-scripts-dev-rust-env-setup.git
make -C her_on-scripts-dev-rust-env-setup help          # targets of the Makefile
make -C her_on-scripts-dev-rust-env-setup cargo-tools   # set up the local Rust environment (scripts/cargo-tools.sh)
```

The scripts are split by OS:
- Debian/Ubuntu (also WSL on Windows) and Fedora: `scripts/cargo-tools.sh` installs the system packages, rustup with the stable and nightly toolchains, cargo-binstall and cargo tools, pre-commit.
- Windows: consider either `cross` or MSYS2 (gnu and msvc toolchains) and the helper (not tested well) scripts in `scripts/windows-(gnu|msvc)`.

Locally the +nightly channel is expected to be installed (either manually or by `cargo-tools.sh`) to be used by the pre-commit tool and `cargo fmt` for re-formatting files before committing them.

Update this project once referenced elsewhere as git submodule only if you need its latest version:
- all: `git submodule update --init --remote`
- this specific one: `cd her_on-scripts-dev-rust-env-setup ; git pull origin master --recurse-submodules ; cd -`

## Rust base .toml config files

Shared Rust quality templates (base .toml config files for tools like cargo audit, cargo deny etc) are available in `rust`. Consumer repositories can copy or symlink `clippy.toml`, `rustfmt.toml`, `deny.toml` and `.cargo/audit.toml` via:

```bash
python3 her_on-scripts-dev-rust-env-setup/scripts/rust-apply-base-toml-files.py --check
python3 her_on-scripts-dev-rust-env-setup/scripts/rust-apply-base-toml-files.py --mode copy --force
python3 her_on-scripts-dev-rust-env-setup/scripts/rust-apply-base-toml-files.py --mode copy --files clippy.toml,rustfmt.toml
```

## License

[Apache License 2.0](LICENSE)
