[CmdletBinding()]
param(
    [ValidateSet("gcc", "clang")]
    [string]$Compiler = "gcc",
    [string]$Msys2Root = "C:\msys64"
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

$ucrtBin = Resolve-PathOrThrow -Path (Join-Path $Msys2Root "ucrt64\bin") -Description "MSYS2 UCRT64 bin directory"
$usrBin = Resolve-PathOrThrow -Path (Join-Path $Msys2Root "usr\bin") -Description "MSYS2 usr bin directory"
$ucrtRoot = Resolve-PathOrThrow -Path (Join-Path $Msys2Root "ucrt64") -Description "MSYS2 UCRT64 root"
$pkgConfigPath = Join-Path $ucrtRoot "lib\pkgconfig"
$pkgConfigExe = Join-Path $ucrtBin "pkg-config.exe"
$dlltool  = Join-Path $ucrtBin  'dlltool.exe'

$envUpdates = @{
    "Path"               = "$ucrtBin;$usrBin;$env:Path"
    "OPENSSL_DIR"        = $ucrtRoot
    "OPENSSL_ROOT_DIR"   = $ucrtRoot
    "OPENSSL_LIB_DIR"    = (Join-Path $ucrtRoot "lib")
    "OPENSSL_INCLUDE_DIR" = (Join-Path $ucrtRoot "include")
    "PKG_CONFIG_PATH"    = $pkgConfigPath
    "PKG_CONFIG"         = $pkgConfigExe
    "CMAKE_GENERATOR"    = "Ninja"
    "PQ_LIB_DIR"         = (Join-Path $ucrtRoot "lib")
    "DLLTOOL"            = $dlltool
}

switch ($Compiler) {
    "gcc" {
        $envUpdates["CC"] = "x86_64-w64-mingw32-gcc"
        $envUpdates["CXX"] = "x86_64-w64-mingw32-g++"
        $envUpdates["AR"] = "x86_64-w64-mingw32-gcc-ar"
        $envUpdates["RANLIB"] = "x86_64-w64-mingw32-gcc-ranlib"
    }
    "clang" {
        $envUpdates["CC"] = Join-Path $ucrtBin "clang.exe"
        $envUpdates["CXX"] = Join-Path $ucrtBin "clang++.exe"
        $envUpdates["AR"] = Join-Path $ucrtBin "llvm-ar.exe"
        $envUpdates["RANLIB"] = Join-Path $ucrtBin "llvm-ranlib.exe"
    }
}

foreach ($entry in $envUpdates.GetEnumerator()) {
    Set-Item -Path "Env:$($entry.Key)" -Value $entry.Value
}

Write-Host "Configured MSYS2 toolchain '$Compiler'."
