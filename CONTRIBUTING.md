# Contributing to her_on-scripts-dev-rust-env-setup

See:
- https://contributing.md/
- https://contributing.md/generator/
- https://agents.md/
- https://agents.md/#examples

## Purpose

This repository is meant to serve as a reusable support base for Rust-based projects. It is not a standalone Rust application or library.

It provides:
- Base Rust tool configuration files, mainly reusable `.toml` files for Cargo tools.
- Local development and CI helper scripts (`.sh`, `.py`, `.ps1`).

Generic, not Rust specific scripts belong to [her_on-scripts-dev-env-setup](https://github.com/obyvatelkcx58/her_on-scripts-dev-env-setup), the submodule of the same name.

Consumer repositories add this repository as a git submodule. Keep this repository generic, reusable, and focused on reducing duplication across QA and local development workflows.

## Repository Scope

- Prefer changes that are useful across more than one consuming repository.
- Avoid project-specific assumptions unless the user explicitly asks for them or the documentation already establishes them.
- Preserve backward compatibility where possible because consumers may call scripts directly.
- When changing scripts or shared TOML files, consider how the change behaves both in CI and when run locally.

## Dev stack

Runtime deps:
- shell
- python3

Dev deps:
- pre-commit

## Documentation Discovery

Before making changes, familiarize yourself with the project documentation:

1. First, search the repository root for `README.md` and any other `*.md` files.
2. Then search recursively for project documentation files, including `*.drawio`, `*.md`, `*.pdf`, `*.png`, and `*.txt`.
3. Exclude root-level files already covered by step 1.
4. Skip files whose names indicate that they document an external protocol,
   framework, library, or third-party solution rather than this repository.
5. Treat docs in the repository root, `./docs`, and `./.man` as whole-repository documentation.
6. Treat docs elsewhere as documentation for the directory where they live and its subdirectories.

## Development Principles

- CHANGELOG.md file maintenance (if such file exists):
  - simple sentences describing the change without complex technical details (exception would be that there is no other better place to put certain info for other dev-team members).
  - increment patch/minor/major according to semver recommendation (except docs modification since it doesnt provide any functional change; same rule applies to any file which doesn't change the behavior of the scripts from the functional perspective).
- Do not over-complicate the things. Take simplicity as prio and do not produce code which will be not used at all. Less code, less bugs and less to maintain, read and understand (KISS principle).
- Wherever you find similar code please try to re-use if possible, applicable and basically it makes sense in given scenario, instead of duplicating the same/similar functionality over and over (DRY principle).
- Follow DRY, KISS, YAGNI, and SOLID where they apply.
- Follow SOLID, Clean Code if applicable
- Separation of Concerns
- Minimise Coupling
- Code For The Maintainer
- Principle of Least Astonishment
- Boy Scout Rule
- Follow SINE (Simple Is Not Easy) - Achieving true simplicity requires deep understanding, careful thought, and intentional design
- Avoid messy, quick "hack" that is easy in the moment often results in a system that is far from simple to maintain later
- Use judgment instead of applying those principles mechanically. A small focused solution is sometimes more useful than a new over-engineered abstraction.
- Prefer existing repository patterns and helper APIs over new abstractions.
- Keep changes focused and avoid unrelated refactors.
- Ensure new JSON, TOML, and YAML properties or array items are added in alphabetical order when the format and local style allow it.
- Use clear names and predictable conventions because consuming repositories may rely on these files as a public surface.
- Always run tests before finishing.
- Once comments have been added or updated (if any), please follow these guidelines:
  - only in critical paths, key files, and important scripts
  - only if absolutely necessary
  - only where another developer could not easily infer the author's intent behind a particular change or feature.

## Dev environment tips

- Revise Makefile since was provided mainly for dev's convenience to streamline their repetitive work.
- Added ./scripts/cargo-tools.sh for any new devs to setup their local Rust environment.

## Versioning and Changelog

- For new features or major rework, when it makes sense, increment `version` (semver) and update `CHANGELOG.md`.
- Documentation-only wording updates usually do not require a version bump or a changelog entry unless the user asks for one.

## Scripts

Makefiles are primarily developer helpers, but some consuming repositories may also reuse Makefile commands in CI. Feel free to use existing Make targets when they fit the task.
