#!/usr/bin/env python3

import argparse
import os
import re
import shutil
import subprocess
from pathlib import Path


def find_project_root(start: Path) -> Path:
    for p in [start, *start.parents]:
        if (p / "Cargo.toml").is_file():
            return p
    raise RuntimeError("Cargo.toml not found in any parent directory")


def run(cmd: list[str], cwd=None):
    subprocess.run(cmd, check=True, cwd=cwd)


def ensure_cargo_sort():
    if shutil.which("cargo-sort") is None:
        run(["cargo", "install", "cargo-sort"])


def is_package_manifest(manifest: Path) -> bool:
    try:
        text = manifest.read_text(encoding="utf-8")
    except OSError:
        return False
    for line in text.splitlines():
        if line.strip().startswith("[package]"):
            return True
    return False


def parse_args():
    parser = argparse.ArgumentParser(
        prog="cargo-sort",
        description="Sort Cargo.toml file entriesat the project root does the same for all subprojects (workspace members/crates) if such exists.",
    )
    parser.add_argument(
        "-c",
        "--use-cwd",
        action="store_true",
        help="Use the current working directory as the project root instead of the script's location.",
    )
    parser.add_argument(
        "--exclude-folder-regex",
        action="append",
        default=[],
        help="Regex for folders to skip. Can be repeated or comma-separated.",
    )
    args = parser.parse_args()
    try:
        args.exclude_folder_regex = [
            re.compile(pattern.strip().strip("'\""))
            for value in args.exclude_folder_regex
            for pattern in value.split(",")
            if pattern.strip().strip("'\"")
        ]
    except re.error as exc:
        parser.error(f"invalid --exclude-folder-regex: {exc}")
    return args


def is_excluded_dir(path: Path, project_root: Path, exclude_regexes) -> bool:
    try:
        rel_path = path.relative_to(project_root).as_posix()
    except ValueError:
        rel_path = path.as_posix()

    return any(
        regex.search(rel_path) or regex.search(path.name)
        for regex in exclude_regexes
    )


def iter_subproject_manifests(
    project_root: Path, exclude_folder_regexes=None
) -> list[Path]:
    exclude_folder_regexes = exclude_folder_regexes or []
    skip_dirs = {
        ".git",
        "target",
        "node_modules",
        ".venv",
        "venv",
        "__pycache__",
    }
    search_roots = []
    crates_dir = project_root / "crates"
    if crates_dir.is_dir():
        search_roots.append(crates_dir)
    else:
        search_roots.append(project_root)

    manifests = []
    root_manifest = project_root / "Cargo.toml"
    for base in search_roots:
        if base != project_root and is_excluded_dir(
            base, project_root, exclude_folder_regexes
        ):
            continue

        for dirpath, dirnames, filenames in os.walk(base):
            dirnames[:] = [
                d
                for d in dirnames
                if d not in skip_dirs
                and not d.startswith(".")
                and not is_excluded_dir(
                    Path(dirpath) / d, project_root, exclude_folder_regexes
                )
            ]
            if "Cargo.toml" in filenames:
                manifest = Path(dirpath) / "Cargo.toml"
                if manifest != root_manifest:
                    manifests.append(manifest)
    return sorted(manifests, key=lambda p: str(p))


def main():
    args = parse_args()

    work_dir = ""
    if args.use_cwd:
        print("Working directory set to current shell directory where the Python process was started.")
        work_dir = Path(os.getcwd())
    else:
        print("Working directory set to path of the script itself (path of the script file being executed).")
        work_dir = Path(__file__).resolve().parent

    assert work_dir is not None and work_dir.is_dir(), f"Working directory {work_dir} is either empty or not a directory"
    print(f"Working directory: {work_dir}")
    project_root = find_project_root(work_dir)

    ensure_cargo_sort()

    manifests = iter_subproject_manifests(project_root, args.exclude_folder_regex)
    root_manifest = project_root / "Cargo.toml"
    if root_manifest.is_file() and is_package_manifest(root_manifest):
        manifests = [root_manifest, *manifests]

    for manifest in manifests:
        run(["cargo", "sort", "."], cwd=manifest.parent)


if __name__ == "__main__":
    main()
