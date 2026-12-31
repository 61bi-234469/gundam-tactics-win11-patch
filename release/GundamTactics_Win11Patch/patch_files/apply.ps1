# v1.5.0
param(
    [string]$InstallPath = "",
    [switch]$RegisterAppCompat,
    [switch]$RunAsAdmin,
    [switch]$ClearAppCompat
)

$ErrorActionPreference = "Stop"

$ExpectedOriginalSha256 = "38bde2e4513c665d1425fd00203d0000001c5b81bc37899507b6ef7129f238d3"
$ExpectedPatchedSha256 = "385b2161c197028c039c22942c7fde4a3a7b2143ef8973cabeebc437d2d4c048"
# Older patched executables, upgraded by rebuilding from gundam.exe.orig:
# v1.0.2-v1.0.12 (no Phase 4 path fix), v1.0.13-v1.0.15 (no Phase 5 stretch mode),
# v1.0.16-v1.2.2 (no Phase 6 fade endpoints), v1.3.0 (no Phase 7 multi-instance setting)
# and v1.4.0-v1.4.2 (no Phase 8 early proxy load).
$KnownLegacyPatchedSha256 = @(
    "77a2b963068f4a1b794bea234b737d1c28770a5615b1d788d6b77306c21771cd",
    "505f1e8ac4746c82045ff4901975476273915ad67477e790dc9c957543909238",
    "607299a2cd7d5aeb1375cd838cd343cd81f9289311cea659d100c700d4035ec4",
    "82c92402ac9c9282992d3c343dbb7c62463a3a5e58569ff845670bf166b867d4",
    "c693d60b73cbba731dbacbea255e845e97a0dae95cc80812316a5795e4f15942"
)
# Phase 4 opens assets as ".\<relative>", so only the full path limit remains:
# directory + separator + longest asset + NUL must fit in 256 ANSI/MBCS bytes
# (Windows MAX_PATH, kept within QuickTime's 255-byte path strings).
$MaxFullPathBytes = 256
$ExpectedRuntimeSha256 = "dbbe7e208955c0173d2a41a8873d1ccdacdca96e42948f861768e1dde3afc77f"
$ExpectedProxySha256 = "ea718f1fcdc18809b8b1d6c1133ded99b4a241975960158642d2ba9955ef45ac"
# QTIM32.DLL proxies of v1.0.10-v1.4.2; applying over one of them upgrades it.
$KnownPreviousProxySha256 = @(
    "3bb1ba7b1a7cfe56099a172609da559de4adf67ba2275d89c173e28fc9623183",
    "58008148b61592adbc5c53f70aefaf2ddd20e11a54a31747c1d7e8e71aab6398",
    "6b395c569151843f6c36965b72bfbd819804a5fe76c3e284561c13bbe8fc8520",
    "1ec86b68484f24652b4b33bb55970d08bba48dc722cc5af0e0287876b94c95a1",
    "785da89f24737fae362091ecd796a9b393218156c165e3b92e273855d95b9810",
    "054245d7e7a66e59f60d318eff2939798c066a011ba07bc19bf0e6888703dec0",
    "d3ec190e097a4a377164c985f0d314fed1b73678460fb8116a35e5fb4c815489",
    "ce481563d035c5ba09883b7e00967ba73557969366657f31a00b7afa0c710af2",
    "08e39f76c954248d1f92541e9c4f0b9a46604d97ed1187469164377f0e7397b1",
    "3aaab62914d904198bf22472614532032adc438bbdd412eaa62af18ef701abf6",
    "3925975d279d553fe3418e43b2bffce2c401d3eccf46ec6bdf1fb75ea3fdfd6c"
)
$ExpectedCmgrRuntimeSha256 = "9fc00aece0c9db38b7e7001d261a060567eb035a343f4d833e58fd163e80f9e4"
# CMGR32.DLL proxies of v1.4.0-v1.4.2 and v1.0.10-v1.3.0; upgraded in place.
$KnownPreviousCmgrProxySha256 = @(
    "89f75e4ffd35a63762e82abc1b9d026fd28af89ea00f525021e9362ae71fdf59",
    "db6456350aefe2e35114b183458457d88c6e7e8974f29863bd5b83b2be3a964d"
)
$ExpectedCmgrProxySha256 = "4b99200a9c093696bb1e83c217c198314364a51cb526b186faef35f0b75d25a2"

function Ensure-AtomicFileType {
    if (-not ([System.Management.Automation.PSTypeName]'GundamTactics.AtomicFile'.Type)) {
        Add-Type -TypeDefinition @"
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
namespace GundamTactics {
    public static class AtomicFile {
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        private static extern bool MoveFileEx(string existingFileName,
            string newFileName, uint flags);
        public static void Move(string source, string destination, bool replace) {
            const uint MOVEFILE_REPLACE_EXISTING = 0x1;
            const uint MOVEFILE_WRITE_THROUGH = 0x8;
            uint flags = MOVEFILE_WRITE_THROUGH |
                (replace ? MOVEFILE_REPLACE_EXISTING : 0);
            if (!MoveFileEx(source, destination, flags)) {
                throw new Win32Exception(Marshal.GetLastWin32Error(),
                    "MoveFileEx failed");
            }
        }
    }
}
"@
    }
}
Ensure-AtomicFileType

# A quoted path that ends in a backslash reaches -File as ...\" (the
# backslash escapes the quote), so strip stray quotes and trailing separators.
function ConvertTo-CleanInstallPath([string]$Path) {
    $clean = $Path.Trim().Trim('"').Trim()
    if ($clean.Length -gt 3) { $clean = $clean.TrimEnd([char[]]@('\', '/')) }
    return $clean
}

function Get-GameDirectory {
    if ($InstallPath) { return (Resolve-Path -LiteralPath (ConvertTo-CleanInstallPath $InstallPath)).Path }
    $candidate = (Get-Location).Path
    if (Test-Path -LiteralPath (Join-Path $candidate "gundam.exe")) { return $candidate }
    throw "InstallPath is required when the current directory does not contain gundam.exe."
}

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-GamePathBudget([string]$Directory) {
    $encoding = [Text.Encoding]::Default
    $base = $Directory
    $root = [IO.Path]::GetPathRoot($base)
    if ($base -ne $root) { $base = $base.TrimEnd([char[]]@('\', '/')) }
    $physicalBase = (Get-Item -LiteralPath $Directory -Force).FullName
    $physicalRoot = [IO.Path]::GetPathRoot($physicalBase)
    if ($physicalBase -ne $physicalRoot) { $physicalBase = $physicalBase.TrimEnd([char[]]@('\', '/')) }
    # The package may be extracted inside the game folder; its own files are
    # not game assets.  Skip patch_files\ always, and the package folder when
    # it is a subfolder rather than the game folder itself.
    $packageRoots = @([IO.Path]::GetFullPath($PSScriptRoot).TrimEnd('\') + '\')
    $packageParent = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot)).TrimEnd('\')
    if (-not (Test-Path -LiteralPath (Join-Path $packageParent "gundam.exe"))) { $packageRoots += $packageParent + '\' }
    function Test-GameOpenedAsset([IO.FileInfo]$File) {
        foreach ($packageRoot in $packageRoots) {
            if ($File.FullName.StartsWith($packageRoot, [StringComparison]::OrdinalIgnoreCase)) { return $false }
        }
        $name = $File.Name.ToLowerInvariant()
        if ($File.Extension -ieq ".url") { return $false }
        if ($name -in @(
            "gundam.exe.orig", "gundam_win11patch.state.json",
            "qtim_compat.ini", "qtim_compat_trace.log",
            "cmgr_compat_trace.log", "qtim_gdi_trace.log"
        )) { return $false }
        if ($name.EndsWith(".tmp") -or $name.EndsWith(".orig")) { return $false }
        return $true
    }
    $files = @(Get-ChildItem -LiteralPath $Directory -Recurse -File -Force |
        Where-Object { Test-GameOpenedAsset $_ })
    if ($files.Count -eq 0) { throw "no game files found below: $Directory" }

    $longestBytes = -1
    $longestRelative = $null
    foreach ($file in $files) {
        $full = [IO.Path]::GetFullPath($file.FullName)
        $relative = $full.Substring($physicalBase.Length).TrimStart([char[]]@('\', '/'))
        $relative = $relative.Replace('/', '\')
        $relativeBytes = $encoding.GetByteCount($relative)
        if ($relativeBytes -gt $longestBytes) {
            $longestBytes = $relativeBytes
            $longestRelative = $relative
        }
    }
    $directoryBytes = $encoding.GetByteCount($base)
    $totalBytes = $directoryBytes + 1 + $longestBytes + 1
    return [pscustomobject]@{
        DirectoryBytes = $directoryBytes
        LongestRelative = $longestRelative
        LongestRelativeBytes = $longestBytes
        TotalBytes = $totalBytes
        MaximumDirectoryBytes = $MaxFullPathBytes - 1 - $longestBytes - 1
    }
}

function Assert-GamePathAnsi([string]$Directory) {
    # QuickTime resolves ".\Movie\..." through the ANSI current directory; a
    # character outside the system code page turns into '?' and every movie
    # is silently skipped (verified with a Hangul folder on code page 932).
    $encoding = [Text.Encoding]::Default
    $physical = (Get-Item -LiteralPath $Directory -Force).FullName
    foreach ($candidate in @($Directory, $physical)) {
        if ($encoding.GetString($encoding.GetBytes($candidate)) -cne $candidate) {
            throw ("install path contains characters that the system ANSI code page " +
                "({0}) cannot represent: '{1}'. Move the game to a folder whose name " +
                "uses only characters of that code page, such as C:\GundamTactics.") -f
                $encoding.CodePage, $candidate
        }
    }
}

function Assert-GamePathBudget([string]$Directory) {
    Assert-GamePathAnsi $Directory
    $budget = Get-GamePathBudget $Directory
    if ($budget.TotalBytes -gt $MaxFullPathBytes) {
        throw (("install path is too long: " +
            "directory={0} bytes, longest relative path='{1}' ({2} bytes), " +
            "full path including separator and NUL={3} bytes (limit $MaxFullPathBytes). " +
            "Maximum allowed install-directory length is {4} ANSI/MBCS bytes; " +
            "move the game to a shorter folder such as C:\GundamTactics.") -f
            $budget.DirectoryBytes, $budget.LongestRelative,
            $budget.LongestRelativeBytes, $budget.TotalBytes,
            $budget.MaximumDirectoryBytes)
    }
}

function New-TempPath([string]$Directory, [string]$Suffix) {
    return Join-Path $Directory (".{0}.{1}.{2}.tmp" -f
        [IO.Path]::GetFileNameWithoutExtension($Suffix), $PID,
        [guid]::NewGuid().ToString("N"))
}

function Stage-Bytes([string]$Destination, [byte[]]$Data, [string]$ExpectedHash) {
    $directory = [IO.Path]::GetDirectoryName($Destination)
    $temp = New-TempPath $directory ([IO.Path]::GetFileName($Destination))
    try {
        [IO.File]::WriteAllBytes($temp, $Data)
        if ((Get-Sha256 $temp) -ne $ExpectedHash) { throw "staged hash mismatch: $Destination" }
        return $temp
    } catch {
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue }
        throw
    }
}

function Assert-Bytes([byte[]]$Data, [int]$Offset, [byte[]]$Expected, [string]$Name) {
    if ($Offset -lt 0 -or $Offset + $Expected.Length -gt $Data.Length) { throw "$Name is outside the executable." }
    for ($i = 0; $i -lt $Expected.Length; $i++) {
        if ($Data[$Offset + $i] -ne $Expected[$i]) {
            $actual = ($Data[$Offset..($Offset + $Expected.Length - 1)] | ForEach-Object { $_.ToString("x2") }) -join " "
            $want = ($Expected | ForEach-Object { $_.ToString("x2") }) -join " "
            throw "unexpected bytes at $Name (offset 0x$('{0:x}' -f $Offset)): $actual; expected $want"
        }
    }
}

function Set-Bytes([byte[]]$Data, [int]$Offset, [byte[]]$Replacement) {
    for ($i = 0; $i -lt $Replacement.Length; $i++) { $null = $Data[$Offset + $i] = $Replacement[$i] }
}

function Assert-Zero([byte[]]$Data, [int]$Offset, [int]$Length, [string]$Name) {
    if ($Offset -lt 0 -or $Offset + $Length -gt $Data.Length) { throw "$Name is outside the executable." }
    for ($i = 0; $i -lt $Length; $i++) {
        if ($Data[$Offset + $i] -ne 0) { throw "$Name is not an empty code cave; refusing to overwrite it." }
    }
}

function Convert-Hex([string]$Text) {
    [byte[]]$result = @($Text -split "\s+" | Where-Object { $_ } | ForEach-Object { [Convert]::ToByte($_, 16) })
    return $result
}

function Get-PatchedExecutableBytes([byte[]]$Data) {
    Assert-Bytes $Data 0xEFA2 (Convert-Hex "74 1e") "VA 0x0040FBA2 color-depth branch"
    Assert-Bytes $Data 0x20921 (Convert-Hex "57 ff 15 dc c2 44 00 57 8b 2d 48 c3 44 00 ff d5") "VA 0x00421521 WAVEHDR store"
    Assert-Bytes $Data 0x2096C (Convert-Hex "a1 8c dc 43 00 85 c0 74 1d 50 ff 15 dc c2 44 00 a1 8c dc 43 00 50 ff 15 48 c3 44 00 c7 05 8c dc 43 00 00 00 00 00") "VA 0x0042156C cleanup hook"
    Assert-Zero $Data 0x37820 77 "VA 0x00438420 cleanup code cave"
    Assert-Bytes $Data 0x20A00 (Convert-Hex "83 ec 24 8b 0d d8 dd 43 00 85 c9 56 0f 84 82 00 00 00 83 3d 50 a1 44 00 08 75 79") "VA 0x00421600 MIDI poll hook"
    Assert-Zero $Data 0x37880 70 "VA 0x00438480 MIDI code cave"
    Assert-Bytes $Data 0xC7AA (Convert-Hex "6a 00 68 98 b2 43 00") "VA 0x0040D3AA movie NULL guard"

    Set-Bytes $Data 0xEFA2 (Convert-Hex "eb 1e")
    Set-Bytes $Data 0x20921 (Convert-Hex "89 3d 90 dc 43 00 90 90 90 90 90 90 90 90 90 90")
    Set-Bytes $Data 0x2096C (Convert-Hex "e9 af 6e 01 00 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90")
    Set-Bytes $Data 0x37820 (Convert-Hex "a1 90 dc 43 00 85 c0 74 1d 50 ff 15 dc c2 44 00 a1 90 dc 43 00 50 ff 15 48 c3 44 00 c7 05 90 dc 43 00 00 00 00 00 a1 8c dc 43 00 85 c0 74 1d 50 ff 15 dc c2 44 00 a1 8c dc 43 00 50 ff 15 48 c3 44 00 c7 05 8c dc 43 00 00 00 00 00 c3")
    Set-Bytes $Data 0x20A00 (Convert-Hex "e9 7b 6e 01 00 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90 90")
    Set-Bytes $Data 0x37880 (Convert-Hex "83 ec 24 56 8b 0d d8 dd 43 00 85 c9 74 33 83 3d 50 a1 44 00 08 75 2a e8 74 3b fd ff 8b 15 64 f6 43 00 3b c2 74 1b 3b c2 72 07 8d 52 06 3b c2 72 10 a3 64 f6 43 00 8b 0d d8 dd 43 00 e9 5a 91 fe ff 5e 83 c4 24 c3")
    Set-Bytes $Data 0xC7AA (Convert-Hex "5f 5e c3 90 90 90")
    return ,$Data
}

function Get-Phase3DisplayExecutableBytes([byte[]]$Data, [string]$Part = "b") {
    $normalized = $Part.ToLowerInvariant()
    if ($normalized -notin @("a", "b")) { throw "unknown Phase 3 part: $Part" }

    if ($normalized -eq "a") {
        # 不採用(実画面 A/B で PUSH 層反転)。診断呼出し専用。
        Assert-Bytes $Data 0xED4F (Convert-Hex "f7 d8 a3 c8 9a 44 00") "VA 0x0040F94F part a"
        Set-Bytes $Data 0xED4F (Convert-Hex "90 90")
    }
    if ($normalized -eq "b") {
        # Accepted Phase 3(b): FUN_004090F0 copied BMI biHeight = -416.
        Assert-Bytes $Data 0x8683 (Convert-Hex "ff 15 78 c2 44 00") "VA 0x00409283 part b call"
        Assert-Zero $Data 0x37950 22 "VA 0x00438550 Phase 3 part b code cave"
        Set-Bytes $Data 0x8683 (Convert-Hex "e9 c8 f2 02 00 90")
        Set-Bytes $Data 0x37950 (Convert-Hex "8b 4c 24 28 c7 41 08 60 fe ff ff ff 15 78 c2 44 00 e9 23 0d fd ff")
    }
    return ,$Data
}

function Get-PathFixExecutableBytes([byte[]]$Data) {
    # Phase 4: FUN_00430F60 (the game's getcwd wrapper) stores "." and returns
    # the buffer, so assets are opened as ".\<relative>" and the install
    # directory no longer has to fit gundam.exe's 80-byte path buffers.
    Assert-Bytes $Data 0x30360 (Convert-Hex "8b 44 24 08 8b 4c 24 04 50 51 6a 00 e8 0f 00 00 00 83 c4 0c c3") "VA 0x00430F60 getcwd wrapper"
    Set-Bytes $Data 0x30360 (Convert-Hex "8b 44 24 04 66 c7 00 2e 00 c3 cc cc cc cc cc cc cc cc cc cc cc")
    return ,$Data
}

function Get-StretchModeExecutableBytes([byte[]]$Data) {
    # Phase 5: FUN_00407200 (full-screen BMP loader) sets COLORONCOLOR before
    # StretchDIBits.  The default BLACKONWHITE ANDs palette indices when the
    # 587-pixel-wide HERBOR\MUSA.DOC is shrunk to 576, drawing vertical lines.
    # SetStretchBltMode is not imported: the cave resolves it via
    # GetModuleHandleA("GDI32.DLL") + GetProcAddress, then jumps to StretchDIBits.
    Assert-Bytes $Data 0x678C (Convert-Hex "ff 15 78 c2 44 00") "VA 0x0040738C BMP loader StretchDIBits call"
    Assert-Zero $Data 0x37980 76 "VA 0x00438580 Phase 5 code cave"
    Set-Bytes $Data 0x678C (Convert-Hex "e8 ef 11 03 00 90")
    Set-Bytes $Data 0x37980 (Convert-Hex "68 b0 85 43 00 ff 15 1c c3 44 00 85 c0 74 18 68 ba 85 43 00 50 ff 15 60 c3 44 00 85 c0 74 08 6a 03 ff 74 24 08 ff d0 ff 25 78 c2 44 00 cc cc cc 47 44 49 33 32 2e 44 4c 4c 00 53 65 74 53 74 72 65 74 63 68 42 6c 74 4d 6f 64 65 00")
    return ,$Data
}

function Get-FadeEndpointExecutableBytes([byte[]]$Data) {
    # Phase 6: FUN_004090F0 (palette fade) loops while the step counter is
    # below 100, so fade-out stopped at 2% (a dim copy of the old screen) and
    # fade-in at 98%.  jl -> jle (same target) adds the exact 0%/100% step.
    Assert-Bytes $Data 0x8689 (Convert-Hex "66 83 44 24 12 02 66 83 7c 24 12 64 0f 8c 27 ff ff ff") "VA 0x00409289 fade loop"
    Set-Bytes $Data 0x8695 (Convert-Hex "0f 8e")
    return ,$Data
}

function Get-MultiInstanceExecutableBytes([byte[]]$Data) {
    # Phase 7: FUN_0040F100 (WinMain's helper) quits with an ERROR box when a
    # "Gundam" window already exists.  The check jumps to a cave that keeps
    # that unless .\qtim_compat.ini has [game] multi_instance=1 exactly (read with the
    # game's own GetPrivateProfileStringA import); then a second copy starts.
    Assert-Bytes $Data 0xE514 (Convert-Hex "85 c0 74 22 6a 10 68 f8 d6 43 00") "VA 0x0040F114 single-instance check"
    Assert-Zero $Data 0x378D0 108 "VA 0x004384D0 Phase 7 code cave"
    Set-Bytes $Data 0xE514 (Convert-Hex "e9 b7 93 02 00 90")
    Set-Bytes $Data 0x378D0 (Convert-Hex "85 c0 0f 84 62 6c fd ff 50 83 ec 08 8b cc 68 2a 85 43 00 6a 04 51 68 28 85 43 00 68 19 85 43 00 68 14 85 43 00 ff 15 c0 c2 44 00 66 8b 0c 24 83 c4 08 58 66 83 f9 31 0f 84 2d 6c fd ff 6a 10 e9 06 6c fd ff 67 61 6d 65 00 6d 75 6c 74 69 5f 69 6e 73 74 61 6e 63 65 00 30 00 2e 5c 71 74 69 6d 5f 63 6f 6d 70 61 74 2e 69 6e 69 00")
    return ,$Data
}

function Get-DpiExecutableBytes([byte[]]$Data) {
    # Phase 8: FUN_0040F100 creates the main window at VA 0x0040F166, before
    # QuickTime (and so the QTIM32 proxy) is loaded; the window's frame then
    # stays at 96 DPI.  The call goes through a cave that loads QTIM32.DLL
    # first (the game's own name string and LoadLibraryA import) and jumps on
    # to the original function, so the proxy can choose the DPI awareness.
    Assert-Bytes $Data 0xE565 (Convert-Hex "56 e8 35 09 00 00 83 c4 04 85 c0") "VA 0x0040F166 window creation call"
    Assert-Bytes $Data 0x3BF34 (Convert-Hex "51 54 49 4d 33 32 2e 44 4c 4c 00") "VA 0x0043E334 DLL name"
    Assert-Zero $Data 0x379D0 16 "VA 0x004385D0 Phase 8 code cave"
    Set-Bytes $Data 0xE566 (Convert-Hex "e8 65 94 02 00")
    Set-Bytes $Data 0x379D0 (Convert-Hex "68 34 e3 43 00 ff 15 5c c3 44 00 e9 c0 74 fd ff")
    return ,$Data
}

function Get-FullPatchedExecutableBytes([byte[]]$Original) {
    [byte[]]$patched = Get-PatchedExecutableBytes $Original
    $patched = Get-Phase3DisplayExecutableBytes $patched "b"
    $patched = Get-PathFixExecutableBytes $patched
    $patched = Get-StretchModeExecutableBytes $patched
    $patched = Get-FadeEndpointExecutableBytes $patched
    $patched = Get-MultiInstanceExecutableBytes $patched
    $patched = Get-DpiExecutableBytes $patched
    return ,$patched
}

function Get-FileSnapshot([string]$Path) {
    if (Test-Path -LiteralPath $Path) { return [pscustomobject]@{ Path = $Path; Exists = $true; Bytes = [IO.File]::ReadAllBytes($Path) } }
    return [pscustomobject]@{ Path = $Path; Exists = $false; Bytes = $null }
}

function Restore-FileSnapshot($Snapshot) {
    if ($env:GUNDAM_WIN11PATCH_TEST_FAIL_ROLLBACK -and
        [IO.Path]::GetFileName($Snapshot.Path) -ieq $env:GUNDAM_WIN11PATCH_TEST_FAIL_ROLLBACK) {
        throw "test failure injected into the rollback"
    }
    if ($Snapshot.Exists) {
        $hash = [Security.Cryptography.SHA256]::Create().ComputeHash($Snapshot.Bytes)
        $expected = ([BitConverter]::ToString($hash)).Replace("-", "").ToLowerInvariant()
        # An unchanged file needs nothing. It may be the locked file that made the
        # run fail, which could not be replaced now either.
        if ((Test-Path -LiteralPath $Snapshot.Path) -and (Get-Sha256 $Snapshot.Path) -eq $expected) { return }
        $temp = Stage-Bytes $Snapshot.Path $Snapshot.Bytes $expected
        try { [GundamTactics.AtomicFile]::Move($temp, $Snapshot.Path, $true) }
        finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue } }
    } elseif (Test-Path -LiteralPath $Snapshot.Path) { Remove-Item -LiteralPath $Snapshot.Path -Force }
}

# Restores every file even when one of them fails, and returns the failures. A backup
# this run created is deleted only after the file it backs up is restored: while that
# file is still patched, the backup is the only copy of the original.
function Restore-AllSnapshots($Snapshots, $BackupOf) {
    $failed = @{}
    foreach ($snapshot in @($Snapshots | Where-Object { $_.Exists }) + @($Snapshots | Where-Object { -not $_.Exists })) {
        $owner = $BackupOf[$snapshot.Path]
        if (-not $snapshot.Exists -and $owner -and $failed.ContainsKey($owner)) { continue }
        try { Restore-FileSnapshot $snapshot } catch { $failed[$snapshot.Path] = $_.Exception.Message }
    }
    return @($failed.Keys | Sort-Object | ForEach-Object { "$_ ($($failed[$_]))" })
}

function Get-LayerState([string]$KeyPath, [string]$Name) {
    if ($env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE) {
        $testPath = $env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE
        if (-not (Test-Path -LiteralPath $testPath)) {
            return [pscustomobject]@{ KeyExists = $false; HasValue = $false; Value = $null }
        }
        $document = ([IO.File]::ReadAllText($testPath) | ConvertFrom-Json)
        $property = if ($document.values) { $document.values.PSObject.Properties[$Name] } else { $null }
        return [pscustomobject]@{
            KeyExists = [bool]$document.keyExists
            HasValue = $null -ne $property
            Value = if ($null -ne $property) { [string]$property.Value } else { $null }
        }
    }
    $keyExists = Test-Path -LiteralPath $KeyPath
    if (-not $keyExists) { return [pscustomobject]@{ KeyExists = $false; HasValue = $false; Value = $null } }
    # Not Get-ItemProperty: with [ ] in the path it treats the name as a wildcard and
    # reports a missing value as an empty one.
    $value = (Get-Item -LiteralPath $KeyPath).GetValue($Name, $null)
    if ($null -eq $value) { return [pscustomobject]@{ KeyExists = $true; HasValue = $false; Value = $null } }
    return [pscustomobject]@{ KeyExists = $true; HasValue = $true; Value = [string]$value }
}

function Restore-LayerState([string]$KeyPath, [string]$Name, $State) {
    if ($env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE) {
        $testPath = $env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE
        $document = if (Test-Path -LiteralPath $testPath) {
            ([IO.File]::ReadAllText($testPath) | ConvertFrom-Json)
        } else {
            [pscustomobject]@{ keyExists = $false; values = [pscustomobject]@{} }
        }
        if (-not $document.values) { $document | Add-Member NoteProperty values ([pscustomobject]@{}) }
        $property = $document.values.PSObject.Properties[$Name]
        if ($State.HasValue) {
            if ($null -eq $property) {
                $document.values | Add-Member NoteProperty -Name $Name -Value ([string]$State.Value)
            } else { $property.Value = [string]$State.Value }
        } elseif ($null -ne $property) {
            $document.values.PSObject.Properties.Remove($Name)
        }
        $document.keyExists = [bool]$State.KeyExists
        if (-not $document.keyExists -and $document.values.PSObject.Properties.Count -eq 0) {
            if (Test-Path -LiteralPath $testPath) { Remove-Item -LiteralPath $testPath -Force }
        } else {
            [IO.File]::WriteAllText($testPath, ($document | ConvertTo-Json -Depth 5 -Compress) + "`r`n")
        }
        return
    }
    if ($State.HasValue) {
        Initialize-LayerKey $KeyPath
        New-ItemProperty -LiteralPath $KeyPath -Name $Name -Value $State.Value -PropertyType String -Force | Out-Null
    } elseif ((Get-LayerState $KeyPath $Name).HasValue) {
        Remove-ItemProperty -LiteralPath $KeyPath -Name $Name -ErrorAction Stop
        if ((Get-LayerState $KeyPath $Name).HasValue) { throw "AppCompat value of gundam.exe could not be removed." }
    }
}

# Creates the Layers key only when it is missing. New-Item -Force on an existing
# registry key recreates it empty, which would erase the compatibility settings
# of every other program (fixed in v1.4.2).
function Initialize-LayerKey([string]$KeyPath) {
    if (-not (Test-Path -LiteralPath $KeyPath)) { New-Item -Path $KeyPath -Force | Out-Null }
}

function Remove-LayerValue([string]$KeyPath, [string]$Name) {
    if ($env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE) {
        Restore-LayerState $KeyPath $Name ([pscustomobject]@{ KeyExists = $true; HasValue = $false; Value = $null })
        return
    }
    Remove-ItemProperty -LiteralPath $KeyPath -Name $Name -ErrorAction Stop
    if ((Get-LayerState $KeyPath $Name).HasValue) { throw "AppCompat value of gundam.exe could not be removed." }
}

function Set-LayerValue([string]$KeyPath, [string]$Name, [string]$Value) {
    if ($env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE) {
        $testPath = $env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE
        $document = if (Test-Path -LiteralPath $testPath) {
            ([IO.File]::ReadAllText($testPath) | ConvertFrom-Json)
        } else { [pscustomobject]@{ keyExists = $false; values = [pscustomobject]@{} } }
        if (-not $document.values) { $document | Add-Member NoteProperty values ([pscustomobject]@{}) }
        $property = $document.values.PSObject.Properties[$Name]
        if ($null -eq $property) {
            $document.values | Add-Member NoteProperty -Name $Name -Value $Value
        } else { $property.Value = $Value }
        $document.keyExists = $true
        [IO.File]::WriteAllText($testPath, ($document | ConvertTo-Json -Depth 5 -Compress) + "`r`n")
        return
    }
    Initialize-LayerKey $KeyPath
    New-ItemProperty -LiteralPath $KeyPath -Name $Name -Value $Value -PropertyType String -Force | Out-Null
}

function Test-PackageLayer([string]$Value) {
    return $Value -eq "~ WIN95" -or $Value -eq "~ WIN95 RUNASADMIN"
}

function Test-LayerStateEqual($Left, $Right) {
    if ([bool]$Left.HasValue -ne [bool]$Right.HasValue) { return $false }
    if (-not $Left.HasValue) { return $true }
    return [string]$Left.Value -eq [string]$Right.Value
}

function Read-LayerSidecar([string]$Path, [string]$ExePath) {
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    try {
        $document = ([IO.File]::ReadAllText($Path) | ConvertFrom-Json)
        if ([int]$document.schema -ne 1 -or
            -not [string]$document.exe -or
            $null -eq $document.before) {
            throw "invalid AppCompat sidecar schema or executable path"
        }
        # Windows keeps the setting per path, so after the game folder was moved or
        # copied the record says nothing about this gundam.exe.
        if ([string]$document.exe -ne $ExePath) {
            Write-Warning "the saved compatibility setting belongs to '$($document.exe)', not to this folder; it is ignored."
            return $null
        }
        $hasValue = [bool]$document.before.hasValue
        if ($hasValue -and $null -eq $document.before.value) {
            throw "AppCompat sidecar marks a missing value as present"
        }
        return [pscustomobject]@{
            KeyExists = [bool]$document.before.keyExists
            HasValue = $hasValue
            Value = if ($hasValue) { [string]$document.before.value } else { $null }
        }
    } catch {
        throw "invalid AppCompat sidecar '$Path': $($_.Exception.Message)"
    }
}

function New-LayerSidecarBytes([string]$ExePath, $State) {
    $document = [ordered]@{
        schema = 1
        exe = $ExePath
        before = [ordered]@{
            keyExists = [bool]$State.KeyExists
            hasValue = [bool]$State.HasValue
            value = if ($State.HasValue) { [string]$State.Value } else { $null }
        }
        packageValues = @("~ WIN95", "~ WIN95 RUNASADMIN")
    }
    $json = $document | ConvertTo-Json -Depth 5 -Compress
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    return $utf8.GetBytes($json + "`r`n")
}

$gameDir = Get-GameDirectory
$exe = Join-Path $gameDir "gundam.exe"
$backup = Join-Path $gameDir "gundam.exe.orig"
$qtim = Join-Path $gameDir "QTIM32.dll"
$qtimReal = Join-Path $gameDir "QTIM32R.dll"
$cmgr = Join-Path $gameDir "CMGR32.dll"
$cmgrReal = Join-Path $gameDir "CMGR32R.dll"
$proxy = Join-Path $PSScriptRoot "QTIM32.dll"
$cmgrProxy = Join-Path $PSScriptRoot "CMGR32.dll"
$sidecar = Join-Path $gameDir "gundam_win11patch.state.json"
$layersKey = "HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers"
# Release tests point the real-registry code at a scratch key with this variable.
if ($env:GUNDAM_WIN11PATCH_TEST_LAYERS_KEY) {
    $testKey = $env:GUNDAM_WIN11PATCH_TEST_LAYERS_KEY
    # No '.'/'..' segments, '/' or wildcards, so the key cannot resolve outside the scratch root.
    if ($testKey -notlike "HKCU:\Software\GundamWin11PatchTest\*" -or $testKey -match '[/*?\[\]]' -or $testKey -match '\\\.{1,2}(\\|$)') {
        throw "test Layers key must be under HKCU:\Software\GundamWin11PatchTest\"
    }
    $layersKey = $env:GUNDAM_WIN11PATCH_TEST_LAYERS_KEY
}
if (-not (Test-Path -LiteralPath $exe)) { throw "gundam.exe not found: $exe" }
if (-not (Test-Path -LiteralPath $proxy) -or (Get-Sha256 $proxy) -ne $ExpectedProxySha256) { throw "verified release proxy is missing or has the wrong hash." }
if (-not (Test-Path -LiteralPath $cmgrProxy) -or (Get-Sha256 $cmgrProxy) -ne $ExpectedCmgrProxySha256) { throw "verified release CMGR32 proxy is missing or has the wrong hash." }
Assert-GamePathBudget $gameDir

$snapshots = @((Get-FileSnapshot $exe), (Get-FileSnapshot $backup), (Get-FileSnapshot $qtim), (Get-FileSnapshot $qtimReal), (Get-FileSnapshot $cmgr), (Get-FileSnapshot $cmgrReal), (Get-FileSnapshot $sidecar))
$layerBefore = Get-LayerState $layersKey $exe
$layerSidecar = Read-LayerSidecar $sidecar $exe
$wantsAppCompat = $RegisterAppCompat -or $RunAsAdmin
if ($wantsAppCompat -and $ClearAppCompat) { throw "-ClearAppCompat cannot be combined with -RegisterAppCompat or -RunAsAdmin." }
$currentIsPackage = -not $layerBefore.HasValue -or (Test-PackageLayer $layerBefore.Value)
# A package-looking value without a sidecar was set by the user: the Compatibility tab
# writes "~ WIN95" for Windows 95 mode alone, and the package always writes a sidecar.
$userOwnedLayer = $layerBefore.HasValue -and (-not $currentIsPackage -or -not $layerSidecar)
# Writing a package value must not replace a compatibility setting the user made.
if ($wantsAppCompat -and -not $currentIsPackage) {
    if (-not $layerSidecar) { throw "existing AppCompat value has no sidecar and is not a package value; refusing to overwrite." }
    if (-not (Test-LayerStateEqual $layerBefore $layerSidecar)) { throw "existing AppCompat value is not the package value recorded by the sidecar; refusing to overwrite." }
}
# -ClearAppCompat removes the per-user compatibility setting of gundam.exe, typically
# "~ RUNASADMIN 16BITCOLOR WIN95" left over from running the unpatched game. Under the
# Windows 95 layer the MIDI sequencer fails to open, so BGM stays silent. The previous
# value is saved in the sidecar (unless one already holds the earlier state) and revert
# restores it. Without the switch the registry is not touched at all.
$clearLayer = $ClearAppCompat -and $layerBefore.HasValue
$touchesLayer = $wantsAppCompat -or $clearLayer
if (-not $touchesLayer -and $userOwnedLayer) {
    Write-Warning "gundam.exe has its own compatibility setting '$($layerBefore.Value)'. It is left unchanged, but its Windows 95 mode can keep BGM silent; clear the Compatibility tab of gundam.exe or run apply.ps1 with -ClearAppCompat."
}
$staged = @()
$committed = $false
try {
    $exeHash = Get-Sha256 $exe
    $exeBytes = [IO.File]::ReadAllBytes($exe)
    if ((Test-Path -LiteralPath $backup) -and (Get-Sha256 $backup) -ne $ExpectedOriginalSha256) { throw "existing gundam.exe.orig is not the expected original." }
    if ($exeHash -ne $ExpectedOriginalSha256 -and $exeHash -ne $ExpectedPatchedSha256 -and $KnownLegacyPatchedSha256 -notcontains $exeHash) { throw "gundam.exe is neither the expected original nor a known patched build." }
    if ($exeHash -ne $ExpectedOriginalSha256 -and -not (Test-Path -LiteralPath $backup)) { throw "patched gundam.exe has no verified original backup." }

    $exeBackupStage = $null; $exeStage = $null
    if ($exeHash -eq $ExpectedOriginalSha256) {
        if (-not (Test-Path -LiteralPath $backup)) { $exeBackupStage = Stage-Bytes $backup $exeBytes $ExpectedOriginalSha256; $staged += $exeBackupStage }
        [byte[]]$patched = Get-FullPatchedExecutableBytes $exeBytes
        $exeStage = Stage-Bytes $exe $patched $ExpectedPatchedSha256; $staged += $exeStage
    } elseif ($KnownLegacyPatchedSha256 -contains $exeHash) {
        # Upgrade from v1.0.2-v1.4.2: rebuild from the verified original backup.
        [byte[]]$patched = Get-FullPatchedExecutableBytes ([IO.File]::ReadAllBytes($backup))
        $exeStage = Stage-Bytes $exe $patched $ExpectedPatchedSha256; $staged += $exeStage
    }

    $qtimStage = $null; $qtimRealStage = $null
    $qtimHash = if (Test-Path -LiteralPath $qtim) { Get-Sha256 $qtim } else { $null }
    $realHash = if (Test-Path -LiteralPath $qtimReal) { Get-Sha256 $qtimReal } else { $null }
    if ($qtimHash -eq $ExpectedProxySha256) {
        if ($realHash -ne $ExpectedRuntimeSha256) { throw "QTIM32.DLL is already the patch proxy but QTIM32R.DLL (the original QuickTime backup) is missing or modified. The original QTIM32.DLL was probably overwritten by copying the patch files straight into the game folder; restore QTIM32.DLL and CMGR32.DLL from the game CD (or reinstall the game) and run the patch again." }
    } elseif ($qtimHash -and $KnownPreviousProxySha256 -contains $qtimHash) {
        if ($realHash -ne $ExpectedRuntimeSha256) { throw "QTIM32.DLL is an older patch proxy but QTIM32R.DLL (the original QuickTime backup) is missing or modified; restore QTIM32.DLL and CMGR32.DLL from the game CD (or reinstall the game) and run the patch again." }
        $qtimStage = Stage-Bytes $qtim ([IO.File]::ReadAllBytes($proxy)) $ExpectedProxySha256; $staged += $qtimStage
    } elseif ($qtimHash -eq $ExpectedRuntimeSha256) {
        if ($realHash -and $realHash -ne $ExpectedRuntimeSha256) { throw "QTIM32R.DLL exists but is not the verified runtime." }
        if (-not $realHash) { $qtimRealStage = Stage-Bytes $qtimReal ([IO.File]::ReadAllBytes($qtim)) $ExpectedRuntimeSha256; $staged += $qtimRealStage }
        $qtimStage = Stage-Bytes $qtim ([IO.File]::ReadAllBytes($proxy)) $ExpectedProxySha256; $staged += $qtimStage
    } elseif ($null -eq $qtimHash -and $realHash -eq $ExpectedRuntimeSha256) {
        $qtimStage = Stage-Bytes $qtim ([IO.File]::ReadAllBytes($proxy)) $ExpectedProxySha256; $staged += $qtimStage
    } else { throw "QTIM32.DLL/QTIM32R.DLL is not a recognized stock or proxy layout." }

    $cmgrStage = $null; $cmgrRealStage = $null
    $cmgrHash = if (Test-Path -LiteralPath $cmgr) { Get-Sha256 $cmgr } else { $null }
    $cmgrRealHash = if (Test-Path -LiteralPath $cmgrReal) { Get-Sha256 $cmgrReal } else { $null }
    if ($cmgrHash -eq $ExpectedCmgrProxySha256) {
        if ($cmgrRealHash -ne $ExpectedCmgrRuntimeSha256) { throw "CMGR32.DLL is already the patch proxy but CMGR32R.DLL (the original backup) is missing or modified. The original CMGR32.DLL was probably overwritten by copying the patch files straight into the game folder; restore QTIM32.DLL and CMGR32.DLL from the game CD (or reinstall the game) and run the patch again." }
    } elseif ($cmgrHash -and $KnownPreviousCmgrProxySha256 -contains $cmgrHash -and $cmgrHash -ne $ExpectedCmgrProxySha256) {
        if ($cmgrRealHash -ne $ExpectedCmgrRuntimeSha256) { throw "CMGR32.DLL is an older patch proxy but CMGR32R.DLL (the original backup) is missing or modified; restore QTIM32.DLL and CMGR32.DLL from the game CD (or reinstall the game) and run the patch again." }
        $cmgrStage = Stage-Bytes $cmgr ([IO.File]::ReadAllBytes($cmgrProxy)) $ExpectedCmgrProxySha256; $staged += $cmgrStage
    } elseif ($cmgrHash -eq $ExpectedCmgrRuntimeSha256) {
        if ($cmgrRealHash -and $cmgrRealHash -ne $ExpectedCmgrRuntimeSha256) { throw "CMGR32R.DLL exists but is not the verified runtime." }
        if (-not $cmgrRealHash) { $cmgrRealStage = Stage-Bytes $cmgrReal ([IO.File]::ReadAllBytes($cmgr)) $ExpectedCmgrRuntimeSha256; $staged += $cmgrRealStage }
        $cmgrStage = Stage-Bytes $cmgr ([IO.File]::ReadAllBytes($cmgrProxy)) $ExpectedCmgrProxySha256; $staged += $cmgrStage
    } elseif ($null -eq $cmgrHash -and $cmgrRealHash -eq $ExpectedCmgrRuntimeSha256) {
        $cmgrStage = Stage-Bytes $cmgr ([IO.File]::ReadAllBytes($cmgrProxy)) $ExpectedCmgrProxySha256; $staged += $cmgrStage
    } else { throw "CMGR32.DLL/CMGR32R.DLL is not a recognized stock or proxy layout." }

    $sidecarStage = $null
    if ($touchesLayer -and -not $layerSidecar) {
        $sidecarBytes = New-LayerSidecarBytes $exe $layerBefore
        $sidecarHash = ([BitConverter]::ToString(([Security.Cryptography.SHA256]::Create()).ComputeHash($sidecarBytes))).Replace("-", "").ToLowerInvariant()
        $sidecarStage = Stage-Bytes $sidecar $sidecarBytes $sidecarHash
        $staged += $sidecarStage
    }

    if ($exeBackupStage) { [GundamTactics.AtomicFile]::Move($exeBackupStage, $backup, $false) }
    if ($exeStage) { [GundamTactics.AtomicFile]::Move($exeStage, $exe, $true) }
    if ($qtimRealStage) { [GundamTactics.AtomicFile]::Move($qtimRealStage, $qtimReal, $false) }
    if ($qtimStage) { [GundamTactics.AtomicFile]::Move($qtimStage, $qtim, $true) }
    if ($cmgrRealStage) { [GundamTactics.AtomicFile]::Move($cmgrRealStage, $cmgrReal, $false) }
    if ($cmgrStage) { [GundamTactics.AtomicFile]::Move($cmgrStage, $cmgr, $true) }

    if ($sidecarStage) { [GundamTactics.AtomicFile]::Move($sidecarStage, $sidecar, $true) }

    if ($wantsAppCompat) {
        $layer = if ($RunAsAdmin) { "~ WIN95 RUNASADMIN" } else { "~ WIN95" }
        Set-LayerValue $layersKey $exe $layer
    } elseif ($clearLayer) {
        Remove-LayerValue $layersKey $exe
    }
    if ($env:GUNDAM_WIN11PATCH_TEST_FAIL_AFTER_APP_COMPAT -eq "1") {
        throw "test failure injected after AppCompat commit"
    }
    $committed = $true
    Write-Host "v1.5.0 apply committed atomically: $gameDir"
    if ($clearLayer) { Write-Host "Removed the AppCompat value '$($layerBefore.Value)' of gundam.exe; revert restores the state saved in $sidecar" }
    elseif ($wantsAppCompat) { Write-Host "AppCompat pre-state saved in $sidecar" }
} catch {
    $failure = $_
    $notRestored = @()
    if ($touchesLayer) {
        try {
            if ($env:GUNDAM_WIN11PATCH_TEST_FAIL_ROLLBACK -eq "registry") { throw "test failure injected into the rollback" }
            Restore-LayerState $layersKey $exe $layerBefore
        } catch {
            $notRestored += "compatibility setting of gundam.exe ($($_.Exception.Message))"
            # Leave the sidecar as it is now: it is the only record of the earlier
            # setting, and the one from before the run may belong to another folder.
            $snapshots = @($snapshots | Where-Object { $_.Path -ne $sidecar })
        }
    }
    $notRestored += @(Restore-AllSnapshots $snapshots @{ $backup = $exe; $qtimReal = $qtim; $cmgrReal = $cmgr })
    if ($notRestored.Count -gt 0) {
        throw "apply failed and rollback also failed; not restored: $($notRestored -join '; '). Original error: $($failure.Exception.Message)"
    }
    throw $failure
} finally {
    foreach ($temp in $staged) { if ($temp -and (Test-Path -LiteralPath $temp)) { Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue } }
}

if ($committed) { Write-Host "QTIM32/CMGR32 companion proxies deployed; trace is OFF unless explicitly enabled." }
