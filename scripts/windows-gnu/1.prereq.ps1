[CmdletBinding()]
param(
    [string]$Msys2Root = "C:\msys64"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-Msys2BashPath {
    param([string]$Root)
    $bashPath = Join-Path $Root "usr\bin\bash.exe"
    if (-not (Test-Path $bashPath)) {
        throw "MSYS2 bash not found at '$bashPath'. Install MSYS2 from https://www.msys2.org/ and re-run the script."
    }
    return $bashPath
}

$bashExe = Get-Msys2BashPath -Root $Msys2Root

function Invoke-Msys2 {
    param([string]$Command)
    Write-Host "[MSYS2] $Command"
    & $bashExe -lc $Command
    if ($LASTEXITCODE -ne 0) {
        throw "MSYS2 command failed with exit code $LASTEXITCODE"
    }
}

Invoke-Msys2 "pacman -Syu --noconfirm"

$packages = @(
    "mingw-w64-ucrt-x86_64-toolchain",
    "mingw-w64-ucrt-x86_64-cmake",
    "mingw-w64-ucrt-x86_64-ninja",
    "mingw-w64-ucrt-x86_64-openssl",
    "mingw-w64-ucrt-x86_64-pkgconf",
    "mingw-w64-ucrt-x86_64-postgresql",
    "mingw-w64-ucrt-x86_64-llvm",
    "mingw-w64-ucrt-x86_64-clang",
    "mingw-w64-ucrt-x86_64-lld",
    "mingw-w64-ucrt-x86_64-gdb",
    "mingw-w64-ucrt-x86_64-lldb",
    "git",
    "make",
    "binutils",
    "base-devel"
) | Sort-Object -Unique

$packageList = $packages -join ' '
Invoke-Msys2 "pacman -S --needed --noconfirm $packageList"

Write-Warning "Leaving mingw-w64-ucrt-x86_64-rust installed may conflict with rustup-managed toolchains."
$checkRustCmd = "if pacman -Q mingw-w64-ucrt-x86_64-rust >/dev/null 2>&1; then echo 'Removing pacman-provided Rust toolchain to avoid conflicts...'; pacman -Rsn --noconfirm mingw-w64-ucrt-x86_64-rust; else echo 'Pacman Rust toolchain not installed.'; fi"
Invoke-Msys2 $checkRustCmd

Invoke-Msys2 "/ucrt64/bin/clang.exe --version"
Invoke-Msys2 "/ucrt64/bin/llvm-ar.exe --version"

Write-Host "All MSYS2 prerequisites installed."
Write-Host "Run '. .\2.env.ps1' to configure the build environment."
