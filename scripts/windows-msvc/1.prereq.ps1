[CmdletBinding()]
param(
    [string]$VcpkgRoot = "C:\vcpkg",
    [string]$Triplet = "x64-windows-static"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ── 1. Visual Studio Build Tools ─────────────────────────────────────────────
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
if (-not (Test-Path $vswhere)) {
    throw @"
vswhere.exe not found. Install Visual Studio Build Tools with the C++ workload:
  winget install Microsoft.VisualStudio.2022.BuildTools --override "--add Microsoft.VisualStudio.Workload.VCTools --includeRecommended --passive"
"@
}

$vsInstall = & $vswhere -latest -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (-not $vsInstall) {
    throw @"
No Visual Studio installation found with C++ tools.
Install the 'Desktop development with C++' workload via Visual Studio Installer.
"@
}
Write-Host "Visual Studio found at: $vsInstall"

# ── 2. vcpkg ─────────────────────────────────────────────────────────────────
$vcpkgExe = Join-Path $VcpkgRoot "vcpkg.exe"
if (-not (Test-Path $vcpkgExe)) {
    Write-Host "vcpkg not found at '$VcpkgRoot'. Cloning and bootstrapping..."

    if (-not (Test-Path $VcpkgRoot)) {
        git clone https://github.com/microsoft/vcpkg.git $VcpkgRoot
    }

    $bootstrap = Join-Path $VcpkgRoot "bootstrap-vcpkg.bat"
    & $bootstrap -disableMetrics
    if ($LASTEXITCODE -ne 0) { throw "vcpkg bootstrap failed." }
}
# Update vcpkg ports to latest
Write-Host "Updating vcpkg ports..."
git -C $VcpkgRoot pull --quiet
$bootstrap = Join-Path $VcpkgRoot "bootstrap-vcpkg.bat"
& $bootstrap -disableMetrics | Out-Null

Write-Host "vcpkg: $(& $vcpkgExe version | Select-Object -First 1)"
# Set VCPKG_ROOT for the current user so 2.env.ps1 can find it
[System.Environment]::SetEnvironmentVariable("VCPKG_ROOT", $VcpkgRoot, "User")
$env:VCPKG_ROOT = $VcpkgRoot

# ── 3. Install vcpkg packages ────────────────────────────────────────────────
Write-Host "Installing openssl:$Triplet ..."
& $vcpkgExe install "openssl:$Triplet" --no-print-usage
if ($LASTEXITCODE -ne 0) { throw "vcpkg install openssl:$Triplet failed." }

# ── 4. PostgreSQL (libpq) ───────────────────────────────────────────────────
# vcpkg libpq port uses legacy MSBuild build broken on VS 18+ (TRK0002).
# Use official PostgreSQL installation instead.
$pgDirs = @(
    "${env:ProgramFiles}\PostgreSQL"
    "${env:ProgramFiles(x86)}\PostgreSQL"
) | Where-Object { Test-Path $_ }

# Find a numeric version directory (e.g. "16", "17") — skip non-version dirs like "psqlODBC"
$pgVersion = $pgDirs | ForEach-Object {
    Get-ChildItem $_ -Directory | Where-Object { $_.Name -match '^\d+$' }
} | Sort-Object { [int]$_.Name } -Descending | Select-Object -First 1

if (-not $pgVersion) {
    Write-Host "PostgreSQL (with dev files) not found. Installing via winget..."
    winget install --id PostgreSQL.PostgreSQL.16 --accept-source-agreements --accept-package-agreements
    # Re-detect after install
    $pgVersion = Get-ChildItem "${env:ProgramFiles}\PostgreSQL" -Directory |
        Where-Object { $_.Name -match '^\d+$' } |
        Sort-Object { [int]$_.Name } -Descending |
        Select-Object -First 1
    if (-not $pgVersion) {
        throw "PostgreSQL installation failed or version directory not found."
    }
}
$pgRoot = $pgVersion.FullName
$pgLib = Join-Path $pgRoot "lib"

if (-not (Test-Path (Join-Path $pgLib "libpq.lib"))) {
    throw "libpq.lib not found in '$pgLib'. Reinstall PostgreSQL with development files."
}
Write-Host "PostgreSQL found at: $pgRoot"
# Save PG_ROOT for 2.env.ps1
[System.Environment]::SetEnvironmentVariable("PG_ROOT", $pgRoot, "User")
$env:PG_ROOT = $pgRoot

# ── 4. CMake & Ninja ─────────────────────────────────────────────────────────
function Resolve-ToolPath {
    param([string]$Name, [string]$WingetId)

    $cmd = Get-Command $Name -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $candidates = [System.Collections.Generic.List[string]]::new()
    switch ($Name.ToLowerInvariant()) {
        "cmake" {
            $candidates.Add((Join-Path $env:ProgramFiles "CMake\bin\cmake.exe"))
            $candidates.Add((Join-Path ${env:ProgramFiles(x86)} "CMake\bin\cmake.exe"))
        }
        "ninja" {
            $candidates.Add((Join-Path $env:ProgramFiles "Ninja\ninja.exe"))
            $candidates.Add((Join-Path ${env:ProgramFiles(x86)} "Ninja\ninja.exe"))
        }
    }

    $wingetPkgRoot = Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages"
    if (Test-Path $wingetPkgRoot) {
        Get-ChildItem $wingetPkgRoot -Directory -Filter "$WingetId*" -ErrorAction SilentlyContinue |
            ForEach-Object {
                $candidates.Add((Join-Path $_.FullName "$Name.exe"))
                $candidates.Add((Join-Path $_.FullName "bin\$Name.exe"))
            }
    }

    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path $candidate)) { return $candidate }
    }

    return $null
}

function Assert-Tool {
    param([string]$Name, [string]$WingetId)

    $toolPath = Resolve-ToolPath -Name $Name -WingetId $WingetId
    if ($toolPath) {
        Write-Host "$Name found: $toolPath"
        return
    }

    Write-Host "$Name not on PATH. Attempting install via winget..."
    winget install --id $WingetId --accept-source-agreements --accept-package-agreements
    $wingetExit = $LASTEXITCODE

    $toolPath = Resolve-ToolPath -Name $Name -WingetId $WingetId
    if ($toolPath) {
        $toolDir = Split-Path $toolPath -Parent
        if (($env:Path -split ";") -notcontains $toolDir) {
            $env:Path = "$toolDir;$env:Path"
        }
        Write-Host "$Name ready: $toolPath"
        return
    }

    if ($wingetExit -ne 0) {
        throw "Failed to install $Name via winget (exit code $wingetExit), and '$Name.exe' was not found."
    }

    throw "$Name installation completed, but '$Name.exe' is still unavailable."
}

Assert-Tool -Name "cmake" -WingetId "Kitware.CMake"
Assert-Tool -Name "ninja" -WingetId "Ninja-build.Ninja"
Write-Host ""
Write-Host "All MSVC prerequisites installed."
Write-Host "Run '. .\2.env.ps1' to configure the build environment."
