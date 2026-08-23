# install-build-tools.ps1
# Windows C++ / MinGW-w64 build environment setup

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host " C++ BUILD ENVIRONMENT INSTALLER" -ForegroundColor Cyan
Write-Host " MinGW-w64 / GCC / Make / WindRes" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# -------------------------------------------------
# Administrator check
# -------------------------------------------------
$isAdmin = ([Security.Principal.WindowsPrincipal] `
    [Security.Principal.WindowsIdentity]::GetCurrent()
).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator
)

if (-not $isAdmin) {
    Write-Host "[!] Administrator privileges are recommended." -ForegroundColor Yellow
    Write-Host "[*] Continuing with user-level setup where possible."
    Write-Host ""
}

# -------------------------------------------------
# Windows check
# -------------------------------------------------
Write-Host "[1/6] Checking Windows..." -ForegroundColor Green

$os = Get-CimInstance Win32_OperatingSystem

Write-Host "      OS      : $($os.Caption)"
Write-Host "      Version : $($os.Version)"
Write-Host "      Arch    : $env:PROCESSOR_ARCHITECTURE"
Write-Host ""

# -------------------------------------------------
# Check existing tools
# -------------------------------------------------
Write-Host "[2/6] Checking compiler tools..." -ForegroundColor Green

$tools = @(
    "g++",
    "gcc",
    "windres",
    "mingw32-make",
    "make"
)

foreach ($tool in $tools) {
    try {
        $result = Get-Command $tool -ErrorAction Stop
        Write-Host "[OK] $tool -> $($result.Source)" -ForegroundColor Green
    }
    catch {
        Write-Host "[MISSING] $tool" -ForegroundColor Yellow
    }
}

Write-Host ""

# -------------------------------------------------
# Check winget
# -------------------------------------------------
Write-Host "[3/6] Checking Windows Package Manager..." -ForegroundColor Green

try {
    $winget = Get-Command winget -ErrorAction Stop
    Write-Host "[OK] winget found: $($winget.Source)" -ForegroundColor Green
}
catch {
    Write-Host "[ERROR] winget is not available." -ForegroundColor Red
    Write-Host ""
    Write-Host "Install/update App Installer from Microsoft Store,"
    Write-Host "then run this script again."
    exit 1
}

Write-Host ""

# -------------------------------------------------
# Install MSYS2
# -------------------------------------------------
Write-Host "[4/6] Checking MSYS2..." -ForegroundColor Green

$msys2Paths = @(
    "C:\msys64",
    "C:\msys2"
)

$msys2 = $null

foreach ($path in $msys2Paths) {
    if (Test-Path $path) {
        $msys2 = $path
        break
    }
}

if ($null -eq $msys2) {
    Write-Host "[*] MSYS2 not found." -ForegroundColor Yellow
    Write-Host "[*] Installing MSYS2..."

    winget install `
        --id MSYS2.MSYS2 `
        --exact `
        --accept-package-agreements `
        --accept-source-agreements

    if (Test-Path "C:\msys64") {
        $msys2 = "C:\msys64"
    }
}

if ($null -eq $msys2) {
    Write-Host "[!] MSYS2 installation path could not be detected." -ForegroundColor Yellow
}
else {
    Write-Host "[OK] MSYS2: $msys2" -ForegroundColor Green
}

Write-Host ""

# -------------------------------------------------
# Install MinGW-w64 packages
# -------------------------------------------------
Write-Host "[5/6] Installing/checking MinGW-w64..." -ForegroundColor Green

if ($msys2 -and (Test-Path "$msys2\usr\bin\bash.exe")) {

    $bash = "$msys2\usr\bin\bash.exe"

    Write-Host "[*] Updating MSYS2 package database..."

    & $bash -lc "pacman -Sy --noconfirm"

    Write-Host "[*] Installing MinGW-w64 GCC toolchain..."

    & $bash -lc `
        "pacman -S --needed --noconfirm mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-binutils mingw-w64-ucrt-x86_64-make"

    Write-Host "[OK] Toolchain installation completed." -ForegroundColor Green
}

Write-Host ""

# -------------------------------------------------
# Add compiler to PATH
# -------------------------------------------------
Write-Host "[6/6] Configuring PATH..." -ForegroundColor Green

$mingwBin = "C:\msys64\ucrt64\bin"

if (Test-Path $mingwBin) {

    $userPath = [Environment]::GetEnvironmentVariable(
        "Path",
        "User"
    )

    if (-not $userPath) {
        $userPath = ""
    }

    if ($userPath -notlike "*$mingwBin*") {

        $newPath = if ($userPath) {
            "$userPath;$mingwBin"
        }
        else {
            $mingwBin
        }

        [Environment]::SetEnvironmentVariable(
            "Path",
            $newPath,
            "User"
        )

        Write-Host "[OK] Added MinGW to user PATH." -ForegroundColor Green
    }
    else {
        Write-Host "[OK] MinGW already exists in PATH." -ForegroundColor Green
    }

    # Update current PowerShell session
    $env:Path = "$mingwBin;$env:Path"
}
else {
    Write-Host "[!] MinGW bin directory was not found: $mingwBin" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host " VERIFYING INSTALLATION" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

$checkTools = @(
    "gcc",
    "g++",
    "windres",
    "mingw32-make"
)

foreach ($tool in $checkTools) {

    try {
        $cmd = Get-Command $tool -ErrorAction Stop

        Write-Host "[OK] $tool" -ForegroundColor Green

        try {
            & $cmd.Source --version | Select-Object -First 1
        }
        catch {}
    }
    catch {
        Write-Host "[MISSING] $tool" -ForegroundColor Red
    }

    Write-Host ""
}

Write-Host "============================================" -ForegroundColor Cyan
Write-Host " INSTALLATION FINISHED" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Close and reopen PowerShell/Command Prompt"
Write-Host "so the updated PATH is loaded."
Write-Host ""
Write-Host "Then verify with:"
Write-Host "  g++ --version"
Write-Host "  gcc --version"
Write-Host "  windres --version"
Write-Host "  mingw32-make --version"
Write-Host ""