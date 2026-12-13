# Rust cargo tools base reusable .toml config files

## Introduction

Shared Rust cargo tools .toml configuration files for repositories that consume
`her_on-scripts-dev-rust-env-setup` as a submodule.

## Files

- `clippy.toml` - root Clippy configuration. Clippy discovers it by walking up
  from the crate being checked.
- `rustfmt.toml` - root rustfmt configuration. The projects using it run
  nightly rustfmt in pre-commit because some options are unstable on stable
  rustfmt.
- `cargo-audit.toml` - baseline `cargo-audit` policy, synchronized to
  `.cargo/audit.toml` in consumer repositories.
- `cargo-deny.toml` - baseline `cargo-deny` policy, synchronized to
  `deny.toml` in consumer repositories.
- `cargo-lints-workspace.toml` - snippet for a workspace root `Cargo.toml`.
- `cargo-lints-self.toml` - snippet for a single-crate root-package
  workspace `Cargo.toml`.
- `cargo-lints-workspace-member.toml` - snippet for workspace member crates.
- `cargo-config.toml` - optional `.cargo/config.toml` baseline.

Cargo manifests, rustfmt, Clippy and cargo-deny do not have a shared
general-purpose TOML `include` mechanism. Cargo config files are the exception:
`.cargo/config.toml` supports a top-level `include`, where included files load
left to right, later included files override earlier included files, and the
including file overrides all included values.

Use these patterns:

1. Copy or symlink config files from this directory into each repo.
   `cargo-audit.toml` is installed as `.cargo/audit.toml`, and
   `cargo-deny.toml` is installed as `deny.toml`.
2. For `cargo-deny`, run with an explicit config:

   ```bash
   cargo deny check --config her_on-scripts-dev-rust-env-setup/rust/cargo-deny.toml all
   ```

3. For Cargo lints, paste the relevant snippet into `Cargo.toml`. In
   workspaces, keep the full lint policy in `[workspace.lints]` and let each
   member crate inherit it with:

   ```toml
   [lints]
   workspace = true
   ```

4. For single-crate repositories, it is still useful to add `[workspace]` to
   the same manifest as `[package]`. Cargo treats that package as the workspace
   root package, so the repo can use the same `[workspace.lints]` plus
   `[lints] workspace = true` model as a multi-crate workspace.

5. Use `.cargo/config.toml` `include` only for Cargo configuration, for
   example shared aliases, registry, target or terminal settings. Keep project
   overrides in the including repo because the repo file wins last.

   ```toml
   include = [
       { path = "../her_on-scripts-dev-rust-env-setup/rust/cargo-config.toml", optional = true },
   ]

   [term]
   color = "always"
   ```

6. Do not use Cargo config `paths = ["/path/to/override"]` for shared cargo tools .toml files
   configuration. `paths` is a dependency source override: it asks Cargo to use
   local package directories instead of registry packages while testing a local
   dependency fix. It belongs in a developer-local `.cargo/config.toml` when
   needed, not in committed templates. Use `[patch]` for a committed or
   graph-changing dependency override.

Cargo `include` and `exclude` names also appear in `Cargo.toml`, but there they
mean packaging filters under `[package]`, not TOML composition. Workspace
membership uses `[workspace] members` and `[workspace] exclude`, which is a third
separate concept.

## Synchronizing files

From a consumer repo root:

```bash
python3 her_on-scripts-dev-rust-env-setup/scripts/rust-apply-base-toml-files.py --check
python3 her_on-scripts-dev-rust-env-setup/scripts/rust-apply-base-toml-files.py --mode copy --force
python3 her_on-scripts-dev-rust-env-setup/scripts/rust-apply-base-toml-files.py --mode symlink --files clippy.toml rustfmt.toml cargo-audit.toml
python3 her_on-scripts-dev-rust-env-setup/scripts/rust-apply-base-toml-files.py --mode copy --files clippy.toml,rustfmt.toml
```

Prefer copy mode for Windows-heavy projects. Symlink mode is convenient on
Linux/WSL but can be awkward on Windows without developer-mode privileges.

Keep local `.cargo/audit.toml` and `deny.toml` exceptions in the consuming repo
when they are genuinely project-specific, for example reviewed RustSec advisory
IDs or license clarifications for generated FFI crates.
