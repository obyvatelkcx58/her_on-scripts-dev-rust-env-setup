#!/usr/bin/env python3

from __future__ import annotations

import argparse
import filecmp
import os
import shutil
import sys
from collections.abc import Iterable
from dataclasses import dataclass
from pathlib import Path


@dataclass(frozen=True)
class CargoToolTomlFile:
    key: str
    aliases: tuple[str, ...]
    source: Path
    target: Path


QUALITY_FILES = (
    CargoToolTomlFile("clippy.toml", (), Path("clippy.toml"), Path("clippy.toml")),
    CargoToolTomlFile("rustfmt.toml", (), Path("rustfmt.toml"), Path("rustfmt.toml")),
    CargoToolTomlFile(
        "cargo-deny.toml",
        ("deny.toml",),
        Path("cargo-deny.toml"),
        Path("deny.toml"),
    ),
    CargoToolTomlFile(
        "cargo-audit.toml",
        ("audit.toml",),
        Path("cargo-audit.toml"),
        Path(".cargo/audit.toml"),
    ),
)
QUALITY_FILE_KEYS = tuple(file.key for file in QUALITY_FILES)
QUALITY_FILES_BY_KEY = {file.key: file for file in QUALITY_FILES}
QUALITY_FILES_BY_NAME = {
    name: file
    for file in QUALITY_FILES
    for name in (file.key, *file.aliases)
}


@dataclass(frozen=True)
class SyncResult:
    file_name: str
    status: str
    detail: str = ""


def default_template_dir() -> Path:
    repository_root = Path(__file__).resolve().parents[1]
    return repository_root / "rust"


def parse_file_keys(raw_files: list[str], parser: argparse.ArgumentParser) -> list[str]:
    file_names = [
        file_name
        for raw_file in raw_files
        for file_name in (part.strip() for part in raw_file.split(","))
        if file_name
    ]

    selected_keys: list[str] = []
    selected_key_set: set[str] = set()
    invalid_names: list[str] = []

    for file_name in file_names:
        quality_file = QUALITY_FILES_BY_NAME.get(file_name)
        if quality_file is None:
            invalid_names.append(file_name)
            continue

        if quality_file.key not in selected_key_set:
            selected_keys.append(quality_file.key)
            selected_key_set.add(quality_file.key)

    if invalid_names:
        valid_files = ", ".join(QUALITY_FILE_KEYS)
        alias_files = ", ".join(
            alias
            for quality_file in QUALITY_FILES
            for alias in quality_file.aliases
        )
        parser.error(
            "argument --files: invalid choice(s): "
            f"{', '.join(invalid_names)} "
            f"(choose from {valid_files}; legacy aliases: {alias_files})"
        )

    if not selected_keys:
        parser.error("argument --files: expected at least one file name")

    return selected_keys


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Synchronize shared Rust tools .toml config files into a Rust repo.",
    )
    parser.add_argument(
        "--target",
        type=Path,
        default=Path.cwd(),
        help="Rust repository root. Defaults to the current directory.",
    )
    parser.add_argument(
        "--template-dir",
        type=Path,
        default=default_template_dir(),
        help="Directory containing shared Rust base .toml files.",
    )
    parser.add_argument(
        "--mode",
        choices=("copy", "symlink"),
        default="copy",
        help="Install config files by copying or by creating relative symlinks.",
    )
    parser.add_argument(
        "--files",
        nargs="+",
        default=list(QUALITY_FILE_KEYS),
        metavar="FILE",
        help=(
            "Template files to synchronize (default: all): "
            f"{', '.join(QUALITY_FILE_KEYS)}. Accepts space-separated or "
            "comma-separated names. Legacy aliases: deny.toml, audit.toml."
        ),
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="Overwrite existing files that differ from the template.",
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help="Only report drift; do not change files.",
    )
    args = parser.parse_args()
    args.files = parse_file_keys(args.files, parser)
    return args


def require_rust_repo(target: Path) -> Path:
    target = target.resolve()
    if not (target / "Cargo.toml").is_file():
        raise SystemExit(f"error: {target} does not look like a Rust repo root")
    return target


def require_template_dir(
    template_dir: Path,
    quality_files: Iterable[CargoToolTomlFile],
) -> Path:
    template_dir = template_dir.resolve()
    missing = [
        file.source.as_posix()
        for file in quality_files
        if not (template_dir / file.source).is_file()
    ]
    if missing:
        missing_list = ", ".join(missing)
        raise SystemExit(f"error: missing template files in {template_dir}: {missing_list}")
    return template_dir


def points_to(src: Path, dst: Path) -> bool:
    if not dst.is_symlink():
        return False

    try:
        return dst.resolve(strict=True) == src.resolve(strict=True)
    except FileNotFoundError:
        return False


def same_contents(src: Path, dst: Path) -> bool:
    if not dst.exists() or dst.is_dir():
        return False

    if points_to(src, dst):
        return True

    return filecmp.cmp(src, dst, shallow=False)


def install_file(src: Path, dst: Path, mode: str) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    if dst.exists() or dst.is_symlink():
        dst.unlink()

    if mode == "copy":
        shutil.copy2(src, dst)
        return

    rel_src = os.path.relpath(src, start=dst.parent)
    dst.symlink_to(rel_src)


def sync_one(
    template_dir: Path,
    target: Path,
    quality_file: CargoToolTomlFile,
    mode: str,
    force: bool,
    check: bool,
) -> SyncResult:
    src = template_dir / quality_file.source
    dst = target / quality_file.target
    file_name = quality_file.target.as_posix()

    if same_contents(src, dst):
        return SyncResult(file_name, "ok")

    if check:
        if dst.exists() or dst.is_symlink():
            return SyncResult(file_name, "drift", "different from template")
        return SyncResult(file_name, "missing")

    if (dst.exists() or dst.is_symlink()) and not force:
        return SyncResult(file_name, "blocked", "different; rerun with --force to overwrite")

    install_file(src, dst, mode)
    return SyncResult(file_name, "installed", mode)


def print_results(results: list[SyncResult]) -> None:
    width = max(len(result.file_name) for result in results)
    for result in results:
        detail = f" ({result.detail})" if result.detail else ""
        print(f"{result.file_name:<{width}}  {result.status}{detail}")


def main() -> int:
    args = parse_args()
    selected_files = [QUALITY_FILES_BY_KEY[file_name] for file_name in args.files]
    target = require_rust_repo(args.target)
    template_dir = require_template_dir(args.template_dir, selected_files)

    results = [
        sync_one(
            template_dir,
            target,
            quality_file,
            args.mode,
            args.force,
            args.check,
        )
        for quality_file in selected_files
    ]
    print_results(results)

    failed = any(result.status in {"blocked", "drift", "missing"} for result in results)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
