[CmdletBinding()]
param(
    [string]$VcpkgRoot = "C:\vcpkg",
    [string]$Triplet = "x64-windows-static",
    [string]$Target = "x86_64-pc-windows-msvc",
    [switch]$StaticCrt
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Resolve-PathOrThrow {
    param(
        [string]$Path,
        [string]$Description
    )

    if (-not (Test-Path $Path)) {
        throw "$Description not found at '$Path'."
    }
    return $Path
}

# ── 1. Import Visual Studio dev environment ──────────────────────────────────
# Only invoke if cl.exe is not already on PATH (avoids double-init)
if (-not (Get-Command cl.exe -ErrorAction SilentlyContinue)) {
    $vswhere = Join-Path ${env:ProgramFiles(x86)} "Microsoft Visual Studio\Installer\vswhere.exe"
    if (-not (Test-Path $vswhere)) {
        throw "vswhere.exe not found. Run prereq.ps1 first."
    }

    $vsInstall = $null
    $vsQueries = @(
        # Preferred: exact C++ tools component (works with VS Build Tools).
        @("-latest", "-products", "*", "-requires", "Microsoft.VisualStudio.Component.VC.Tools.x86.x64"),
        # Fallback: workload ID if component query is unavailable/misconfigured.
        @("-latest", "-products", "*", "-requires", "Microsoft.VisualStudio.Workload.VCTools"),
        # Last resort: include prerelease channels.
        @("-latest", "-products", "*", "-prerelease", "-requires", "Microsoft.VisualStudio.Component.VC.Tools.x86.x64")
    )
    foreach ($query in $vsQueries) {
        $candidate = & $vswhere @query -property installationPath 2>$null
        if (-not [string]::IsNullOrWhiteSpace($candidate)) {
            $vsInstall = $candidate.Trim()
            break
        }
    }

    if ([string]::IsNullOrWhiteSpace($vsInstall)) {
        throw @"
No Visual Studio installation with C++ tools found.
Install Visual Studio Build Tools with C++ workload, for example:
  winget install Microsoft.VisualStudio.2022.BuildTools --override "--add Microsoft.VisualStudio.Workload.VCTools --includeRecommended --passive"
Then run 1.prereq.ps1 and 2.env.ps1 again.
"@
    }

    # Map Rust target to VS arch
    $arch = switch -regex ($Target) {
        '^(x86_64|amd64)-' { 'x64'; break }
        '^(i[3-6]86|x86)-' { 'x86'; break }
        '^aarch64-'         { 'arm64'; break }
        default             { 'x64' }
    }

    # Use VsDevCmd.bat via temp .cmd to capture env vars reliably
    $devCmd = Join-Path $vsInstall 'Common7\Tools\VsDevCmd.bat'
    $vcvarsAll = Join-Path $vsInstall 'VC\Auxiliary\Build\vcvarsall.bat'
    if (-not (Test-Path $devCmd) -and (Test-Path $vcvarsAll)) {
        $devCmd = $vcvarsAll
    }
    if (-not (Test-Path $devCmd)) {
        throw "Could not find VsDevCmd/vcvarsall script under '$vsInstall'. Ensure C++ Desktop workload is installed."
    }

    $tmpEnv = [IO.Path]::GetTempFileName()
    $tmpBat = [IO.Path]::ChangeExtension($tmpEnv, '.cmd')
    try {
        $cmdArgs = ''
        if ($devCmd -like '*VsDevCmd.bat') {
            $cmdArgs = " -arch=$arch -host_arch=x64 -no_logo"
        } elseif ($devCmd -like '*vcvarsall.bat') {
            $cmdArgs = " $arch"
        }

        $batContent = @(
            '@echo off',
            'setlocal enableextensions',
            ('call "{0}"{1}' -f $devCmd, $cmdArgs),
            'if errorlevel 1 exit /b 1',
            ('set > "{0}"' -f $tmpEnv)
        ) -join "`r`n"
        Set-Content -LiteralPath $tmpBat -Value $batContent -Encoding ASCII

        & cmd /c ('"{0}"' -f $tmpBat) | Out-Null
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path $tmpEnv)) {
            throw "Failed to run VsDevCmd to set MSVC environment."
        }
        Get-Content -LiteralPath $tmpEnv | ForEach-Object {
            if ($_ -match '^(?<k>[^=]+)=(?<v>.*)$') {
                Set-Item -Path "Env:$($Matches['k'])" -Value $Matches['v'] -ErrorAction SilentlyContinue | Out-Null
            }
        }
    }
    finally {
        if (Test-Path $tmpEnv) { Remove-Item -LiteralPath $tmpEnv -ErrorAction SilentlyContinue }
        if (Test-Path $tmpBat) { Remove-Item -LiteralPath $tmpBat -ErrorAction SilentlyContinue }
    }
}

# ── 2. Resolve vcpkg installed paths ─────────────────────────────────────────
$vcpkgInstalled = Resolve-PathOrThrow -Path (Join-Path $VcpkgRoot "installed\$Triplet") -Description "vcpkg installed triplet directory"
$vcpkgLib       = Join-Path $vcpkgInstalled "lib"
$vcpkgInclude   = Join-Path $vcpkgInstalled "include"
$vcpkgBin       = Join-Path $vcpkgInstalled "bin"
$pkgConfigPath  = Join-Path $vcpkgLib "pkgconfig"

# ── 3. Set environment variables ─────────────────────────────────────────────
# Avoid CRT mismatch with crates that are built for /MD on Windows (e.g. paho_mqtt_sys).
# Keep static CRT available behind an explicit switch.
$rustFlags = $env:RUSTFLAGS
if ([string]::IsNullOrWhiteSpace($rustFlags)) {
    $rustFlags = ""
}
$rustFlags = ($rustFlags -replace '(?<!\S)-Ctarget-feature=\+crt-static(?!\S)', '').Trim()
if ($StaticCrt) {
    if ($rustFlags) {
        $rustFlags = "$rustFlags -Ctarget-feature=+crt-static"
    } else {
        $rustFlags = "-Ctarget-feature=+crt-static"
    }
}

$envUpdates = @{
    "CARGO_BUILD_TARGET"    = $Target
    "VCPKG_ROOT"            = $VcpkgRoot
    "VCPKG_DEFAULT_TRIPLET" = $Triplet

    # OpenSSL
    "OPENSSL_DIR"           = $vcpkgInstalled
    "OPENSSL_ROOT_DIR"      = $vcpkgInstalled
    "OPENSSL_LIB_DIR"       = $vcpkgLib
    "OPENSSL_INCLUDE_DIR"   = $vcpkgInclude
    "OPENSSL_STATIC"        = "1"
    "OPENSSL_NO_VENDOR"     = "1"

    # PostgreSQL (from official installer, not vcpkg — VS 18 TRK0002 workaround)
    "PQ_LIB_DIR"            = (Join-Path $env:PG_ROOT "lib")

    # pkg-config
    "PKG_CONFIG_PATH"       = $pkgConfigPath

    # CMake
    "CMAKE_GENERATOR"       = "Ninja"
    "RUSTFLAGS"             = $rustFlags
}

foreach ($entry in $envUpdates.GetEnumerator()) {
    Set-Item -Path "Env:$($entry.Key)" -Value $entry.Value
}

# Add vcpkg bin and PostgreSQL bin to PATH
$extraPaths = @($vcpkgBin, (Join-Path $env:PG_ROOT "bin")) | Where-Object { $_ -and (Test-Path $_) }
if ($extraPaths) {
    $env:Path = ($extraPaths -join ";") + ";$env:Path"
}

Write-Host "Configured MSVC toolchain for target '$Target' (triplet: $Triplet)."
Write-Host ("CRT mode: " + ($(if ($StaticCrt) { "static (/MT)" } else { "dynamic (/MD)" })))
