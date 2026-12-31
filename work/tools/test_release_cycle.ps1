param(
    [string]$ReleaseZip = "",
    [string]$PackageDirectory = "",
    [string]$TestDirectory = "",
    [switch]$KeepTestDirectory
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression.FileSystem

$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$sourceDir = Join-Path $repoRoot "source_exe_01"
$runRoot = [IO.Path]::GetFullPath((Join-Path $repoRoot "run"))
$releaseDir = Join-Path $repoRoot "release\GundamTactics_Win11Patch"
$checksumEntries = @("install.bat", "uninstall.bat", "README.txt", "CHANGELOG.txt", "patch_files/install.ps1", "patch_files/apply.ps1", "patch_files/revert.ps1", "patch_files/import96.ps1", "patch_files/QTIM32.dll", "patch_files/CMGR32.dll")
$expectedEntries = @($checksumEntries + "checksums.txt")
$originalSha256 = "38bde2e4513c665d1425fd00203d0000001c5b81bc37899507b6ef7129f238d3"
$patchedSha256 = "385b2161c197028c039c22942c7fde4a3a7b2143ef8973cabeebc437d2d4c048"
$phase7PatchedSha256 = "77a2b963068f4a1b794bea234b737d1c28770a5615b1d788d6b77306c21771cd"
$phase6PatchedSha256 = "505f1e8ac4746c82045ff4901975476273915ad67477e790dc9c957543909238"
$phase5PatchedSha256 = "607299a2cd7d5aeb1375cd838cd343cd81f9289311cea659d100c700d4035ec4"
$phase4PatchedSha256 = "c693d60b73cbba731dbacbea255e845e97a0dae95cc80812316a5795e4f15942"
$legacyPatchedSha256 = "82c92402ac9c9282992d3c343dbb7c62463a3a5e58569ff845670bf166b867d4"
$runtimeSha256 = "dbbe7e208955c0173d2a41a8873d1ccdacdca96e42948f861768e1dde3afc77f"
$cmgrRuntimeSha256 = "9fc00aece0c9db38b7e7001d261a060567eb035a343f4d833e58fd163e80f9e4"

if ($ReleaseZip -and $PackageDirectory) { throw "use either -ReleaseZip or -PackageDirectory, not both" }
if (-not $TestDirectory) { $TestDirectory = Join-Path $runRoot "rt" }
$testRoot = [IO.Path]::GetFullPath($TestDirectory)
if (-not $testRoot.StartsWith($runRoot + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
    throw "test directory must be below run: $testRoot"
}
$shortTestRoot = $null
if (-not (Test-Path -LiteralPath $sourceDir)) { throw "source_exe_01 not found: $sourceDir" }

# Takes Phase 8 (the early proxy load and its code cave) back out of a patched
# executable, giving the v1.4.0-v1.4.2 (Phase 7) bytes.
function Undo-Phase8([byte[]]$Data) {
    [byte[]]$call = @(0xe8,0x35,0x09,0x00,0x00)
    [Array]::Copy($call, 0, $Data, 0xE566, $call.Length)
    [Array]::Clear($Data, 0x379D0, 16)
}

# Takes Phase 7 (the multi-instance check and its code cave) out as well,
# giving the v1.3.0 (Phase 6) bytes.
function Undo-Phase7([byte[]]$Data) {
    Undo-Phase8 $Data
    [byte[]]$check = @(0x85,0xc0,0x74,0x22,0x6a,0x10)
    [Array]::Copy($check, 0, $Data, 0xE514, $check.Length)
    [Array]::Clear($Data, 0x378D0, 108)
}

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-ShortPath([string]$Path) {
    if (-not ([System.Management.Automation.PSTypeName]'GundamTactics.ShortPath'.Type)) {
        Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Runtime.InteropServices;
namespace GundamTactics {
    public static class ShortPath {
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        private static extern uint GetShortPathName(string longPath, StringBuilder shortPath, uint bufferLength);
        public static string Get(string path) {
            var buffer = new StringBuilder(32768);
            uint length = GetShortPathName(path, buffer, (uint)buffer.Capacity);
            if (length == 0) throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
            return buffer.ToString();
        }
    }
}
"@
    }
    return [GundamTactics.ShortPath]::Get($Path)
}

function Get-BytesSha256Test([byte[]]$Data) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash($Data))).Replace("-", "").ToLowerInvariant() }
    finally { $sha.Dispose() }
}

function Assert-Hash([string]$Path, [string]$Expected, [string]$Label) {
    $actual = Get-Sha256 $Path
    if ($actual -ne $Expected.ToLowerInvariant()) { throw "$Label hash mismatch: $actual; expected $Expected" }
    Write-Host "$Label sha256=$actual"
}

function Assert-NotExists([string]$Path, [string]$Label) {
    if (Test-Path -LiteralPath $Path) { throw "$Label unexpectedly exists: $Path" }
}

function Assert-Exists([string]$Path, [string]$Label) {
    if (-not (Test-Path -LiteralPath $Path)) { throw "$Label is missing: $Path" }
}

# The scratch key (GUNDAM_WIN11PATCH_TEST_LAYERS_KEY) exercises the real registry code.
function Get-TestLayersKey {
    if ($env:GUNDAM_WIN11PATCH_TEST_LAYERS_KEY) { return $env:GUNDAM_WIN11PATCH_TEST_LAYERS_KEY }
    return "HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers"
}

function Get-LayerValue([string]$ExePath) {
    if ($env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE) {
        $path = $env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE
        if (-not (Test-Path -LiteralPath $path)) { return $null }
        $document = ([IO.File]::ReadAllText($path) | ConvertFrom-Json)
        $property = if ($document.values) { $document.values.PSObject.Properties[$ExePath] } else { $null }
        if ($null -ne $property) { return [string]$property.Value }
        return $null
    }
    $key = Get-TestLayersKey
    if (-not (Test-Path -LiteralPath $key)) { return $null }
    try {
        $property = Get-ItemProperty -LiteralPath $key -Name $ExePath -ErrorAction Stop
        return [string]$property.$ExePath
    } catch [System.Management.Automation.PSArgumentException] {
        return $null
    }
}

function Set-LayerValue([string]$ExePath, [string]$Value) {
    if ($env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE) {
        $path = $env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE
        $document = if (Test-Path -LiteralPath $path) {
            ([IO.File]::ReadAllText($path) | ConvertFrom-Json)
        } else { [pscustomobject]@{ keyExists = $false; values = [pscustomobject]@{} } }
        if (-not $document.values) { $document | Add-Member NoteProperty values ([pscustomobject]@{}) }
        $property = $document.values.PSObject.Properties[$ExePath]
        if ($null -eq $property) {
            $document.values | Add-Member NoteProperty -Name $ExePath -Value $Value
        } else { $property.Value = $Value }
        $document.keyExists = $true
        [IO.File]::WriteAllText($path, ($document | ConvertTo-Json -Depth 5 -Compress) + "`r`n")
        return
    }
    $key = Get-TestLayersKey
    if (-not (Test-Path -LiteralPath $key)) { New-Item -Path $key -Force | Out-Null }
    New-ItemProperty -LiteralPath $key -Name $ExePath -Value $Value -PropertyType String -Force | Out-Null
}

function Remove-LayerValue([string]$ExePath) {
    if ($env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE) {
        $path = $env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE
        if (-not (Test-Path -LiteralPath $path)) { return }
        $document = ([IO.File]::ReadAllText($path) | ConvertFrom-Json)
        if ($document.values) { $document.values.PSObject.Properties.Remove($ExePath) }
        if (-not $document.values -or $document.values.PSObject.Properties.Count -eq 0) {
            Remove-Item -LiteralPath $path -Force
        } else {
            [IO.File]::WriteAllText($path, ($document | ConvertTo-Json -Depth 5 -Compress) + "`r`n")
        }
        return
    }
    $key = Get-TestLayersKey
    if (Test-Path -LiteralPath $key) {
        Remove-ItemProperty -LiteralPath $key -Name $ExePath -ErrorAction SilentlyContinue
    }
}

function Assert-LayerValue([string]$ExePath, $Expected, [string]$Label) {
    $actual = Get-LayerValue $ExePath
    if ($null -eq $Expected) {
        if ($null -ne $actual -and $actual -ne "") { throw "$Label AppCompat value mismatch: '$actual'; expected absent" }
    } elseif ($actual -ne $Expected) {
        throw "$Label AppCompat value mismatch: '$actual'; expected '$Expected'"
    }
}

function New-TestCopy([string]$Name) {
    $dir = Join-Path $script:shortTestRoot $Name
    if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    Get-ChildItem -LiteralPath $sourceDir -Force | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination $dir -Recurse -Force
    }
    return $dir
}

function Invoke-Apply([string]$Dir, [switch]$Register, [switch]$RunAsAdmin, [switch]$Clear) {
    if ($Clear) {
        . $script:applyScript -InstallPath $Dir -ClearAppCompat
    } elseif ($RunAsAdmin) {
        . $script:applyScript -InstallPath $Dir -RunAsAdmin
    } elseif ($Register) {
        . $script:applyScript -InstallPath $Dir -RegisterAppCompat
    } else {
        . $script:applyScript -InstallPath $Dir
    }
}

function Invoke-Revert([string]$Dir) {
    . $script:revertScript -InstallPath $Dir
}

function Assert-CleanRevert([string]$Dir, [string]$Label) {
    Assert-Hash (Join-Path $Dir "gundam.exe") $originalSha256 "$Label gundam.exe"
    Assert-Hash (Join-Path $Dir "QTIM32.DLL") $runtimeSha256 "$Label QTIM32.DLL"
    Assert-Hash (Join-Path $Dir "CMGR32.DLL") $cmgrRuntimeSha256 "$Label CMGR32.DLL"
    Assert-NotExists (Join-Path $Dir "QTIM32R.DLL") "$Label QTIM32R.DLL"
    Assert-NotExists (Join-Path $Dir "CMGR32R.DLL") "$Label CMGR32R.DLL"
    Assert-NotExists (Join-Path $Dir "gundam.exe.orig") "$Label gundam.exe.orig"
    Assert-NotExists (Join-Path $Dir "gundam_win11patch.state.json") "$Label AppCompat sidecar"
}

$archiveExtracted = $null
$script:mounted96 = $false
$script:tested96 = $false
$testPackageDir = $null
$testDirCreated = $false

try {
    if ($ReleaseZip) {
        $zipPath = [IO.Path]::GetFullPath($ReleaseZip)
        if (-not (Test-Path -LiteralPath $zipPath)) { throw "release ZIP not found: $zipPath" }
        $archiveExtracted = Join-Path $runRoot ("release_test_package_{0}_{1}" -f $PID, ([guid]::NewGuid().ToString("N")))
        New-Item -ItemType Directory -Path $archiveExtracted -Force | Out-Null
        $archive = [IO.Compression.ZipFile]::OpenRead($zipPath)
        try {
            $entryNames = @($archive.Entries | ForEach-Object { $_.FullName })
            if (@(Compare-Object $expectedEntries $entryNames).Count -ne 0) {
                throw "release ZIP entry allowlist mismatch: $($entryNames -join ', ')"
            }
        } finally { $archive.Dispose() }
        [IO.Compression.ZipFile]::ExtractToDirectory($zipPath, $archiveExtracted)
        $testPackageDir = $archiveExtracted
    } elseif ($PackageDirectory) {
        $testPackageDir = [IO.Path]::GetFullPath($PackageDirectory)
    } else {
        $testPackageDir = $releaseDir
    }

    foreach ($entry in $expectedEntries) { Assert-Exists (Join-Path $testPackageDir $entry) "package $entry" }
    $packagePrefix = [IO.Path]::GetFullPath($testPackageDir).TrimEnd('\').Length + 1
    $actualEntries = @(Get-ChildItem -LiteralPath $testPackageDir -Recurse -File -Force |
        ForEach-Object { $_.FullName.Substring($packagePrefix).Replace('\', '/') })
    if (@(Compare-Object $expectedEntries $actualEntries).Count -ne 0) {
        throw "release directory entry allowlist mismatch: $($actualEntries -join ', ')"
    }

    $checksums = @{}
    Get-Content -LiteralPath (Join-Path $testPackageDir "checksums.txt") | ForEach-Object {
        if ($_ -match '^([0-9A-Fa-f]{64})\s{2}(.+)$') { $checksums[$Matches[2]] = $Matches[1].ToLowerInvariant() }
    }
    foreach ($entry in $checksumEntries) {
        if (-not $checksums.ContainsKey($entry)) { throw "checksums.txt is missing $entry" }
        Assert-Hash (Join-Path $testPackageDir $entry) $checksums[$entry] "package $entry"
    }
    $proxySha256 = $checksums["patch_files/QTIM32.dll"]
    $cmgrProxySha256 = $checksums["patch_files/CMGR32.dll"]
    $script:applyScript = Join-Path $testPackageDir "patch_files\apply.ps1"
    $script:revertScript = Join-Path $testPackageDir "patch_files\revert.ps1"
    $script:installScript = Join-Path $testPackageDir "patch_files\install.ps1"

    # Keep the clean-copy transactions on the physical 8.3 short path as in
    # v1.0.12; the long spelling is the long-path acceptance target.
    $shortRunRoot = Get-ShortPath $runRoot
    $testRelative = $testRoot.Substring($runRoot.Length).TrimStart([char[]]@('\', '/'))
    $shortTestRoot = Join-Path $shortRunRoot $testRelative

    if (Test-Path -LiteralPath $testRoot) { Remove-Item -LiteralPath $testRoot -Recurse -Force }
    New-Item -ItemType Directory -Path $shortTestRoot -Force | Out-Null
    $testDirCreated = $true
    $env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE = Join-Path $shortTestRoot "appcompat_registry.json"

    Write-Host "--- clean cycle: apply -> revert -> apply -> revert ---"
    $cycle = New-TestCopy "cycle"
    $cycleExe = Join-Path $cycle "gundam.exe"
    Assert-Hash $cycleExe $originalSha256 "cycle initial gundam.exe"
    Assert-Hash (Join-Path $cycle "QTIM32.DLL") $runtimeSha256 "cycle initial QTIM32.DLL"
    Assert-Hash (Join-Path $cycle "CMGR32.DLL") $cmgrRuntimeSha256 "cycle initial CMGR32.DLL"
    Invoke-Apply $cycle
    Assert-Hash $cycleExe $patchedSha256 "cycle first patched gundam.exe"
    Assert-Hash (Join-Path $cycle "QTIM32.DLL") $proxySha256 "cycle first proxy QTIM32.DLL"
    Assert-Hash (Join-Path $cycle "CMGR32.DLL") $cmgrProxySha256 "cycle first proxy CMGR32.DLL"
    Assert-Hash (Join-Path $cycle "QTIM32R.DLL") $runtimeSha256 "cycle first QTIM32R.DLL"
    Assert-Hash (Join-Path $cycle "CMGR32R.DLL") $cmgrRuntimeSha256 "cycle first CMGR32R.DLL"
    Assert-Hash (Join-Path $cycle "gundam.exe.orig") $originalSha256 "cycle first gundam.exe.orig"
    Assert-NotExists (Join-Path $cycle "gundam_win11patch.state.json") "cycle sidecar without AppCompat"
    Invoke-Revert $cycle
    Assert-CleanRevert $cycle "cycle first revert"
    Invoke-Apply $cycle
    Assert-Hash $cycleExe $patchedSha256 "cycle second patched gundam.exe"
    Invoke-Revert $cycle
    Assert-CleanRevert $cycle "cycle final revert"

    Write-Host "--- v1.4.2 install (Phase 7 executable) upgrades from gundam.exe.orig ---"
    $upgrade142 = New-TestCopy "upgrade142"
    $upgrade142Exe = Join-Path $upgrade142 "gundam.exe"
    Invoke-Apply $upgrade142
    [byte[]]$phase7Bytes = [IO.File]::ReadAllBytes($upgrade142Exe)
    Undo-Phase8 $phase7Bytes
    [IO.File]::WriteAllBytes($upgrade142Exe, $phase7Bytes)
    Assert-Hash $upgrade142Exe $phase7PatchedSha256 "upgrade142 v1.4.2 gundam.exe"
    Invoke-Apply $upgrade142
    Assert-Hash $upgrade142Exe $patchedSha256 "upgrade142 patched gundam.exe"
    Assert-Hash (Join-Path $upgrade142 "gundam.exe.orig") $originalSha256 "upgrade142 gundam.exe.orig"
    Invoke-Revert $upgrade142
    Assert-CleanRevert $upgrade142 "upgrade142 final revert"

    Write-Host "--- v1.3.0 install (Phase 6 executable) upgrades from gundam.exe.orig ---"
    $upgrade130 = New-TestCopy "upgrade130"
    $upgrade130Exe = Join-Path $upgrade130 "gundam.exe"
    Invoke-Apply $upgrade130
    [byte[]]$phase6Bytes = [IO.File]::ReadAllBytes($upgrade130Exe)
    Undo-Phase7 $phase6Bytes
    [IO.File]::WriteAllBytes($upgrade130Exe, $phase6Bytes)
    Assert-Hash $upgrade130Exe $phase6PatchedSha256 "upgrade130 v1.3.0 gundam.exe"
    Invoke-Apply $upgrade130
    Assert-Hash $upgrade130Exe $patchedSha256 "upgrade130 patched gundam.exe"
    Assert-Hash (Join-Path $upgrade130 "gundam.exe.orig") $originalSha256 "upgrade130 gundam.exe.orig"
    Invoke-Revert $upgrade130
    Assert-CleanRevert $upgrade130 "upgrade130 final revert"

    Write-Host "--- v1.2.2 install (Phase 5 executable) upgrades from gundam.exe.orig ---"
    $upgrade122 = New-TestCopy "upgrade122"
    $upgrade122Exe = Join-Path $upgrade122 "gundam.exe"
    Invoke-Apply $upgrade122
    [byte[]]$phase5Bytes = [IO.File]::ReadAllBytes($upgrade122Exe)
    Undo-Phase7 $phase5Bytes
    $phase5Bytes[0x8696] = 0x8c
    [IO.File]::WriteAllBytes($upgrade122Exe, $phase5Bytes)
    Assert-Hash $upgrade122Exe $phase5PatchedSha256 "upgrade122 v1.2.2 gundam.exe"
    Invoke-Apply $upgrade122
    Assert-Hash $upgrade122Exe $patchedSha256 "upgrade122 patched gundam.exe"
    Assert-Hash (Join-Path $upgrade122 "gundam.exe.orig") $originalSha256 "upgrade122 gundam.exe.orig"
    Invoke-Revert $upgrade122
    Assert-CleanRevert $upgrade122 "upgrade122 final revert"

    Write-Host "--- v1.0.15 install (Phase 4 executable) upgrades from gundam.exe.orig ---"
    $upgrade15 = New-TestCopy "upgrade15"
    $upgrade15Exe = Join-Path $upgrade15 "gundam.exe"
    Invoke-Apply $upgrade15
    [byte[]]$phase4Bytes = [IO.File]::ReadAllBytes($upgrade15Exe)
    [byte[]]$stretchCall = @(0xff,0x15,0x78,0xc2,0x44,0x00)
    [Array]::Copy($stretchCall, 0, $phase4Bytes, 0x678C, $stretchCall.Length)
    Undo-Phase7 $phase4Bytes
    $phase4Bytes[0x8696] = 0x8c
    [Array]::Clear($phase4Bytes, 0x37980, 76)
    [IO.File]::WriteAllBytes($upgrade15Exe, $phase4Bytes)
    Assert-Hash $upgrade15Exe $phase4PatchedSha256 "upgrade15 v1.0.15 gundam.exe"
    Invoke-Apply $upgrade15
    Assert-Hash $upgrade15Exe $patchedSha256 "upgrade15 patched gundam.exe"
    Assert-Hash (Join-Path $upgrade15 "gundam.exe.orig") $originalSha256 "upgrade15 gundam.exe.orig"
    Invoke-Revert $upgrade15
    Assert-CleanRevert $upgrade15 "upgrade15 final revert"

    Write-Host "--- v1.0.12 install (legacy executable) upgrades from gundam.exe.orig ---"
    $upgrade = New-TestCopy "upgrade"
    $upgradeExe = Join-Path $upgrade "gundam.exe"
    Invoke-Apply $upgrade
    [byte[]]$legacyBytes = [IO.File]::ReadAllBytes($upgradeExe)
    [Array]::Copy($stretchCall, 0, $legacyBytes, 0x678C, $stretchCall.Length)
    Undo-Phase7 $legacyBytes
    $legacyBytes[0x8696] = 0x8c
    [Array]::Clear($legacyBytes, 0x37980, 76)
    [byte[]]$getcwdWrapper = @(0x8b,0x44,0x24,0x08,0x8b,0x4c,0x24,0x04,0x50,0x51,0x6a,0x00,0xe8,0x0f,0x00,0x00,0x00,0x83,0xc4,0x0c,0xc3)
    [Array]::Copy($getcwdWrapper, 0, $legacyBytes, 0x30360, $getcwdWrapper.Length)
    [IO.File]::WriteAllBytes($upgradeExe, $legacyBytes)
    Assert-Hash $upgradeExe $legacyPatchedSha256 "upgrade legacy gundam.exe"
    Invoke-Apply $upgrade
    Assert-Hash $upgradeExe $patchedSha256 "upgrade patched gundam.exe"
    Assert-Hash (Join-Path $upgrade "gundam.exe.orig") $originalSha256 "upgrade gundam.exe.orig"
    Invoke-Revert $upgrade
    Assert-CleanRevert $upgrade "upgrade final revert"

    foreach ($previous in @(
        @{ Version = "v1.0.14"; Sha256 = "3925975d279d553fe3418e43b2bffce2c401d3eccf46ec6bdf1fb75ea3fdfd6c" },
        @{ Version = "v1.0.16"; Sha256 = "ce481563d035c5ba09883b7e00967ba73557969366657f31a00b7afa0c710af2" },
        @{ Version = "v1.2.0"; Sha256 = "d3ec190e097a4a377164c985f0d314fed1b73678460fb8116a35e5fb4c815489" },
        @{ Version = "v1.2.1"; Sha256 = "054245d7e7a66e59f60d318eff2939798c066a011ba07bc19bf0e6888703dec0" },
        @{ Version = "v1.2.2"; Sha256 = "785da89f24737fae362091ecd796a9b393218156c165e3b92e273855d95b9810" },
        @{ Version = "v1.3.0"; Sha256 = "1ec86b68484f24652b4b33bb55970d08bba48dc722cc5af0e0287876b94c95a1" },
        @{ Version = "v1.4.0"; Sha256 = "6b395c569151843f6c36965b72bfbd819804a5fe76c3e284561c13bbe8fc8520" },
        @{ Version = "v1.4.1"; Sha256 = "58008148b61592adbc5c53f70aefaf2ddd20e11a54a31747c1d7e8e71aab6398" },
        @{ Version = "v1.4.2"; Sha256 = "3bb1ba7b1a7cfe56099a172609da559de4adf67ba2275d89c173e28fc9623183" }
    )) {
        $label = "proxyupgrade" + ($previous.Version -replace "[^0-9]", "")
        Write-Host ("--- {0} QTIM32 proxy upgrades in place; revert removes MidiLoop copies ---" -f $previous.Version)
        $previousZip = Join-Path $repoRoot ("release\GundamTactics_Win11Patch_{0}.zip" -f $previous.Version)
        if (-not (Test-Path -LiteralPath $previousZip)) { Write-Host "SKIP: $previousZip not found"; continue }
        $proxyUpgrade = New-TestCopy $label
        Invoke-Apply $proxyUpgrade
        $previousArchive = [IO.Compression.ZipFile]::OpenRead($previousZip)
        try {
            $entry = $previousArchive.GetEntry("patch_files/QTIM32.dll")
            if (-not $entry) { throw ("{0} ZIP has no patch_files/QTIM32.dll" -f $previous.Version) }
            $stream = $entry.Open()
            try {
                $target = [IO.File]::Create((Join-Path $proxyUpgrade "QTIM32.DLL"))
                try { $stream.CopyTo($target) } finally { $target.Dispose() }
            } finally { $stream.Dispose() }
            $cmgrEntry = $previousArchive.GetEntry("patch_files/CMGR32.dll")
            if ($cmgrEntry) {
                $stream = $cmgrEntry.Open()
                try {
                    $target = [IO.File]::Create((Join-Path $proxyUpgrade "CMGR32.DLL"))
                    try { $stream.CopyTo($target) } finally { $target.Dispose() }
                } finally { $stream.Dispose() }
            }
        } finally { $previousArchive.Dispose() }
        Assert-Hash (Join-Path $proxyUpgrade "QTIM32.DLL") $previous.Sha256 ("{0} {1} QTIM32.DLL" -f $label, $previous.Version)
        Invoke-Apply $proxyUpgrade
        Assert-Hash (Join-Path $proxyUpgrade "QTIM32.DLL") $proxySha256 "$label upgraded QTIM32.DLL"
        Assert-Hash (Join-Path $proxyUpgrade "CMGR32.DLL") $cmgrProxySha256 "$label upgraded CMGR32.DLL"
        Assert-Hash (Join-Path $proxyUpgrade "QTIM32R.DLL") $runtimeSha256 "$label QTIM32R.DLL"
        $midiLoop = Join-Path $proxyUpgrade "MidiLoop"
        New-Item -ItemType Directory -Path $midiLoop -Force | Out-Null
        [IO.File]::WriteAllBytes((Join-Path $midiLoop "M02gm.mid"), [byte[]](0x4d, 0x54, 0x68, 0x64))
        Invoke-Revert $proxyUpgrade
        Assert-CleanRevert $proxyUpgrade "$label final revert"
        Assert-NotExists $midiLoop "$label MidiLoop"
    }

    Write-Host "--- install.ps1: quoted path with a trailing backslash arrives with a stray quote ---"
    $wizard = New-TestCopy "wizard"
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode install -GameDir ($wizard + '\"') -Yes
    if ($LASTEXITCODE -ne 0) { throw "install.ps1 failed ($LASTEXITCODE)" }
    Assert-Hash (Join-Path $wizard "gundam.exe") $patchedSha256 "wizard patched gundam.exe"
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode uninstall -GameDir $wizard -Yes
    if ($LASTEXITCODE -ne 0) { throw "install.ps1 -Mode uninstall failed ($LASTEXITCODE)" }
    Assert-CleanRevert $wizard "wizard final revert"

    Write-Host "--- install.ps1: package extracted inside the game folder is auto-detected ---"
    foreach ($layout in @("flat", "subfolder")) {
        $inside = New-TestCopy "inside_$layout"
        $insidePackage = if ($layout -eq "flat") { $inside } else { Join-Path $inside "GundamTactics_Win11Patch" }
        New-Item -ItemType Directory -Path $insidePackage -Force | Out-Null
        Get-ChildItem -LiteralPath $testPackageDir -Force | ForEach-Object {
            Copy-Item -LiteralPath $_.FullName -Destination $insidePackage -Recurse -Force
        }
        Assert-Hash (Join-Path $inside "QTIM32.DLL") $runtimeSha256 "inside $layout stock QTIM32.DLL kept"
        Assert-Hash (Join-Path $inside "CMGR32.DLL") $cmgrRuntimeSha256 "inside $layout stock CMGR32.DLL kept"
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $insidePackage "patch_files\install.ps1") -Mode install -Yes
        if ($LASTEXITCODE -ne 0) { throw "install.ps1 inside $layout failed ($LASTEXITCODE)" }
        Assert-Hash (Join-Path $inside "gundam.exe") $patchedSha256 "inside $layout patched gundam.exe"
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $insidePackage "patch_files\install.ps1") -Mode uninstall -Yes
        if ($LASTEXITCODE -ne 0) { throw "install.ps1 uninstall inside $layout failed ($LASTEXITCODE)" }
        Assert-CleanRevert $inside "inside $layout final revert"
    }

    Write-Host "--- install.ps1: stock DLLs overwritten by a v1.0.13-style flat copy are refused ---"
    $clobbered = New-TestCopy "clobbered"
    Copy-Item -LiteralPath (Join-Path $testPackageDir "patch_files\QTIM32.dll") -Destination (Join-Path $clobbered "QTIM32.DLL") -Force
    Copy-Item -LiteralPath (Join-Path $testPackageDir "patch_files\CMGR32.dll") -Destination (Join-Path $clobbered "CMGR32.DLL") -Force
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode install -GameDir $clobbered -Yes
    if ($LASTEXITCODE -ne 1) { throw "install.ps1 accepted overwritten stock DLLs ($LASTEXITCODE)" }
    Assert-Hash (Join-Path $clobbered "gundam.exe") $originalSha256 "clobbered gundam.exe untouched"
    Assert-NotExists (Join-Path $clobbered "gundam.exe.orig") "clobbered executable backup"

    Write-Host "--- long physical path (over the old 54-byte limit) is accepted ---"
    $null = New-TestCopy "path_long"
    $pathLong = Join-Path $testRoot "path_long"
    Invoke-Apply $pathLong
    Assert-Hash (Join-Path $pathLong "gundam.exe") $patchedSha256 "long path patched gundam.exe"
    Invoke-Revert $pathLong
    Assert-CleanRevert $pathLong "long path final revert"

    if ([Text.Encoding]::Default.CodePage -eq 932) {
        Write-Host "--- path over the 256-byte full-path limit is refused before any mutation ---"
        # 100 double-byte characters: over 256 ANSI/MBCS bytes, under MAX_PATH characters.
        $pathRefused = Join-Path $testRoot ([string]::new([char]0x30AC, 100))
        New-Item -ItemType Directory -Path $pathRefused -Force | Out-Null
        Get-ChildItem -LiteralPath $sourceDir -Force | ForEach-Object {
            Copy-Item -LiteralPath $_.FullName -Destination $pathRefused -Recurse -Force
        }
        $pathRejected = $false
        try { Invoke-Apply $pathRefused } catch { $pathRejected = $true; Write-Host "expected path refusal: $($_.Exception.Message)" }
        if (-not $pathRejected) { throw "apply unexpectedly accepted an overlong install path" }
        Assert-Hash (Join-Path $pathRefused "gundam.exe") $originalSha256 "path refusal gundam.exe"
        Assert-Hash (Join-Path $pathRefused "QTIM32.DLL") $runtimeSha256 "path refusal QTIM32.DLL"
        Assert-Hash (Join-Path $pathRefused "CMGR32.DLL") $cmgrRuntimeSha256 "path refusal CMGR32.DLL"
        Assert-NotExists (Join-Path $pathRefused "gundam.exe.orig") "path refusal executable backup"
    } else {
        Write-Host "--- skipped 256-byte refusal test: ANSI code page is not 932 ---"
    }

    $nonAnsiName = [string]::new([char]0xD55C, 2)
    $ansi = [Text.Encoding]::Default
    if ($ansi.GetString($ansi.GetBytes($nonAnsiName)) -cne $nonAnsiName) {
        Write-Host "--- path outside the ANSI code page is refused before any mutation ---"
        $pathNonAnsi = Join-Path $testRoot $nonAnsiName
        New-Item -ItemType Directory -Path $pathNonAnsi -Force | Out-Null
        Get-ChildItem -LiteralPath $sourceDir -Force | ForEach-Object {
            Copy-Item -LiteralPath $_.FullName -Destination $pathNonAnsi -Recurse -Force
        }
        $nonAnsiRejected = $false
        try { Invoke-Apply $pathNonAnsi } catch { $nonAnsiRejected = $true; Write-Host "expected non-ANSI refusal: $($_.Exception.Message)" }
        if (-not $nonAnsiRejected) { throw "apply unexpectedly accepted a path outside the ANSI code page" }
        Assert-Hash (Join-Path $pathNonAnsi "gundam.exe") $originalSha256 "non-ANSI refusal gundam.exe"
        Assert-NotExists (Join-Path $pathNonAnsi "gundam.exe.orig") "non-ANSI refusal executable backup"
    } else {
        Write-Host "--- skipped non-ANSI refusal test: test characters are in the ANSI code page ---"
    }

    Write-Host "--- AppCompat absent: sidecar records absence and revert removes package value ---"
    $compatAbsent = New-TestCopy "compat_absent"
    $compatAbsentExe = Join-Path $compatAbsent "gundam.exe"
    Remove-LayerValue $compatAbsentExe
    Invoke-Apply $compatAbsent -Register
    Assert-LayerValue $compatAbsentExe "~ WIN95" "AppCompat absent after apply"
    $absentState = Get-Content -Raw (Join-Path $compatAbsent "gundam_win11patch.state.json") | ConvertFrom-Json
    if ([bool]$absentState.before.hasValue) { throw "AppCompat absent case sidecar unexpectedly has a value" }
    Invoke-Revert $compatAbsent
    Assert-LayerValue $compatAbsentExe $null "AppCompat absent after revert"
    Assert-CleanRevert $compatAbsent "AppCompat absent final"

    Write-Host "--- AppCompat existing package value: sidecar restores the previous value ---"
    $compatExisting = New-TestCopy "compat_existing"
    $compatExistingExe = Join-Path $compatExisting "gundam.exe"
    Remove-LayerValue $compatExistingExe
    Set-LayerValue $compatExistingExe "~ WIN95 RUNASADMIN"
    Invoke-Apply $compatExisting -Register
    Assert-LayerValue $compatExistingExe "~ WIN95" "AppCompat existing after apply"
    $existingState = Get-Content -Raw (Join-Path $compatExisting "gundam_win11patch.state.json") | ConvertFrom-Json
    if (-not [bool]$existingState.before.hasValue -or [string]$existingState.before.value -ne "~ WIN95 RUNASADMIN") {
        throw "AppCompat existing case did not record its previous value"
    }
    Invoke-Revert $compatExisting
    Assert-LayerValue $compatExistingExe "~ WIN95 RUNASADMIN" "AppCompat existing after revert"
    Assert-CleanRevert $compatExisting "AppCompat existing final"
    Remove-LayerValue $compatExistingExe

    Write-Host "--- unrelated existing AppCompat value without sidecar is refused ---"
    $compatUnknown = New-TestCopy "compat_unknown"
    $compatUnknownExe = Join-Path $compatUnknown "gundam.exe"
    Remove-LayerValue $compatUnknownExe
    Set-LayerValue $compatUnknownExe "~ CUSTOM_USER_VALUE"
    $refused = $false
    try { Invoke-Apply $compatUnknown -Register } catch { $refused = $true; Write-Host "expected refusal: $($_.Exception.Message)" }
    if (-not $refused) { throw "apply unexpectedly overwrote an unrelated AppCompat value" }
    Assert-Hash $compatUnknownExe $originalSha256 "AppCompat refusal gundam.exe"
    Assert-Hash (Join-Path $compatUnknown "QTIM32.DLL") $runtimeSha256 "AppCompat refusal QTIM32.DLL"
    Assert-LayerValue $compatUnknownExe "~ CUSTOM_USER_VALUE" "AppCompat refusal preserved value"
    Assert-NotExists (Join-Path $compatUnknown "gundam.exe.orig") "AppCompat refusal backup"
    Remove-LayerValue $compatUnknownExe

    # A value set on the Compatibility tab before patching (the v1.4.1 refusal case).
    $tabLayer = "~ RUNASADMIN 16BITCOLOR WIN95"

    Write-Host "--- user AppCompat value without sidecar: default apply succeeds and leaves it untouched ---"
    $compatUser = New-TestCopy "compat_user"
    $compatUserExe = Join-Path $compatUser "gundam.exe"
    Remove-LayerValue $compatUserExe
    Set-LayerValue $compatUserExe $tabLayer
    Invoke-Apply $compatUser
    Assert-Hash $compatUserExe $patchedSha256 "AppCompat user value patched gundam.exe"
    Assert-Hash (Join-Path $compatUser "QTIM32.DLL") $proxySha256 "AppCompat user value proxy QTIM32.DLL"
    Assert-LayerValue $compatUserExe $tabLayer "AppCompat user value after apply"
    Assert-NotExists (Join-Path $compatUser "gundam_win11patch.state.json") "AppCompat user value sidecar"
    Invoke-Apply $compatUser
    Assert-LayerValue $compatUserExe $tabLayer "AppCompat user value after re-apply"
    Invoke-Revert $compatUser
    Assert-CleanRevert $compatUser "AppCompat user value final"
    Assert-LayerValue $compatUserExe $tabLayer "AppCompat user value after revert"
    Remove-LayerValue $compatUserExe

    Write-Host "--- -ClearAppCompat: removes the user value, records it, and revert restores it ---"
    $compatClear = New-TestCopy "compat_clear"
    $compatClearExe = Join-Path $compatClear "gundam.exe"
    Remove-LayerValue $compatClearExe
    Set-LayerValue $compatClearExe $tabLayer
    Invoke-Apply $compatClear -Clear
    Assert-Hash $compatClearExe $patchedSha256 "AppCompat clear patched gundam.exe"
    Assert-LayerValue $compatClearExe $null "AppCompat clear after apply"
    $clearState = Get-Content -Raw (Join-Path $compatClear "gundam_win11patch.state.json") | ConvertFrom-Json
    if (-not [bool]$clearState.before.hasValue -or [string]$clearState.before.value -ne $tabLayer) { throw "AppCompat clear sidecar did not record the user value" }
    Invoke-Apply $compatClear -Clear
    $clearState = Get-Content -Raw (Join-Path $compatClear "gundam_win11patch.state.json") | ConvertFrom-Json
    if ([string]$clearState.before.value -ne $tabLayer) { throw "AppCompat clear re-apply replaced the recorded value" }
    Invoke-Revert $compatClear
    Assert-CleanRevert $compatClear "AppCompat clear final"
    Assert-LayerValue $compatClearExe $tabLayer "AppCompat clear after revert"
    Remove-LayerValue $compatClearExe

    Write-Host "--- -ClearAppCompat with no value is a no-op without a sidecar ---"
    $compatClearNone = New-TestCopy "compat_clear_none"
    $compatClearNoneExe = Join-Path $compatClearNone "gundam.exe"
    Remove-LayerValue $compatClearNoneExe
    Invoke-Apply $compatClearNone -Clear
    Assert-LayerValue $compatClearNoneExe $null "AppCompat clear none after apply"
    Assert-NotExists (Join-Path $compatClearNone "gundam_win11patch.state.json") "AppCompat clear none sidecar"
    Invoke-Revert $compatClearNone
    Assert-CleanRevert $compatClearNone "AppCompat clear none final"

    Write-Host "--- -ClearAppCompat cannot be combined with -RegisterAppCompat ---"
    $compatBoth = New-TestCopy "compat_both"
    $bothRefused = $false
    # & (not dot-sourcing): a top-level dot-source would replace this script's Set-LayerValue/Remove-LayerValue helpers.
    try { & $script:applyScript -InstallPath $compatBoth -ClearAppCompat -RegisterAppCompat } catch { $bothRefused = $true; Write-Host "expected refusal: $($_.Exception.Message)" }
    if (-not $bothRefused) { throw "apply accepted -ClearAppCompat with -RegisterAppCompat" }
    Assert-Hash (Join-Path $compatBoth "gundam.exe") $originalSha256 "AppCompat both refusal gundam.exe"
    Assert-NotExists (Join-Path $compatBoth "gundam.exe.orig") "AppCompat both refusal backup"

    Write-Host "--- revert keeps a user value set after a -RegisterAppCompat apply ---"
    $compatLater = New-TestCopy "compat_later"
    $compatLaterExe = Join-Path $compatLater "gundam.exe"
    Remove-LayerValue $compatLaterExe
    Invoke-Apply $compatLater -Register
    Set-LayerValue $compatLaterExe $tabLayer
    Invoke-Revert $compatLater
    Assert-CleanRevert $compatLater "AppCompat later final"
    Assert-LayerValue $compatLaterExe $tabLayer "AppCompat later after revert"
    Remove-LayerValue $compatLaterExe

    Write-Host "--- install.ps1 -Yes clears a user value; uninstall restores it ---"
    $compatWizard = New-TestCopy "compat_wizard"
    $compatWizardExe = Join-Path $compatWizard "gundam.exe"
    Remove-LayerValue $compatWizardExe
    Set-LayerValue $compatWizardExe $tabLayer
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode install -GameDir $compatWizard -Yes
    if ($LASTEXITCODE -ne 0) { throw "install.ps1 with a user AppCompat value failed ($LASTEXITCODE)" }
    Assert-Hash $compatWizardExe $patchedSha256 "AppCompat wizard patched gundam.exe"
    Assert-LayerValue $compatWizardExe $null "AppCompat wizard after install"
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode uninstall -GameDir $compatWizard -Yes
    if ($LASTEXITCODE -ne 0) { throw "install.ps1 -Mode uninstall with a cleared AppCompat value failed ($LASTEXITCODE)" }
    Assert-CleanRevert $compatWizard "AppCompat wizard final"
    Assert-LayerValue $compatWizardExe $tabLayer "AppCompat wizard after uninstall"
    Remove-LayerValue $compatWizardExe

    Write-Host "--- '~ WIN95' set on the Compatibility tab (no sidecar) is the user's: kept by apply/revert, cleared by install.ps1 ---"
    $compatWin95 = New-TestCopy "compat_win95"
    $compatWin95Exe = Join-Path $compatWin95 "gundam.exe"
    Remove-LayerValue $compatWin95Exe
    Set-LayerValue $compatWin95Exe "~ WIN95"
    Invoke-Apply $compatWin95
    Assert-LayerValue $compatWin95Exe "~ WIN95" "AppCompat WIN95 after apply"
    Invoke-Revert $compatWin95
    Assert-CleanRevert $compatWin95 "AppCompat WIN95 revert"
    Assert-LayerValue $compatWin95Exe "~ WIN95" "AppCompat WIN95 after revert"
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode install -GameDir $compatWin95 -Yes
    if ($LASTEXITCODE -ne 0) { throw "install.ps1 with a user '~ WIN95' value failed ($LASTEXITCODE)" }
    Assert-LayerValue $compatWin95Exe $null "AppCompat WIN95 after install"
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode uninstall -GameDir $compatWin95 -Yes
    if ($LASTEXITCODE -ne 0) { throw "install.ps1 -Mode uninstall with a cleared '~ WIN95' value failed ($LASTEXITCODE)" }
    Assert-CleanRevert $compatWin95 "AppCompat WIN95 final"
    Assert-LayerValue $compatWin95Exe "~ WIN95" "AppCompat WIN95 after uninstall"
    Remove-LayerValue $compatWin95Exe

    Write-Host "--- the scratch-key test hook refuses paths that leave its root ---"
    $hookCopy = New-TestCopy "compat_hook"
    foreach ($badKey in @(
        "HKCU:\Software\GundamWin11PatchTest\..\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers",
        "HKCU:\Software\GundamWin11PatchTest\.\Layers",
        "HKCU:\Software\GundamWin11PatchTest/../Layers",
        "HKCU:\Software\GundamWin11PatchTest\*"
    )) {
        $env:GUNDAM_WIN11PATCH_TEST_LAYERS_KEY = $badKey
        $hookRefused = $false
        try { & $script:applyScript -InstallPath $hookCopy } catch { $hookRefused = $true }
        finally { Remove-Item Env:GUNDAM_WIN11PATCH_TEST_LAYERS_KEY -ErrorAction SilentlyContinue }
        if (-not $hookRefused) { throw "apply accepted the test Layers key '$badKey'" }
        Assert-Hash (Join-Path $hookCopy "gundam.exe") $originalSha256 "test hook refusal gundam.exe"
    }

    Write-Host "--- real registry (scratch key): AppCompat writes keep other programs' values ---"
    $savedRegistryFile = $env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE
    $scratchRoot = "HKCU:\Software\GundamWin11PatchTest"
    try {
        Remove-Item Env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE -ErrorAction SilentlyContinue
        if (Test-Path -LiteralPath $scratchRoot) { Remove-Item -LiteralPath $scratchRoot -Recurse -Force }
        $env:GUNDAM_WIN11PATCH_TEST_LAYERS_KEY = "$scratchRoot\Layers"
        $otherExe = "C:\OtherGame\other.exe"
        Set-LayerValue $otherExe "~ WIN98"
        $compatReal = New-TestCopy "compat_real"
        $compatRealExe = Join-Path $compatReal "gundam.exe"
        Invoke-Apply $compatReal -Register
        Assert-LayerValue $compatRealExe "~ WIN95" "real registry after -RegisterAppCompat"
        Assert-LayerValue $otherExe "~ WIN98" "real registry other value after -RegisterAppCompat"
        Invoke-Revert $compatReal
        Assert-CleanRevert $compatReal "real registry register final"
        Assert-LayerValue $compatRealExe $null "real registry after revert"
        Assert-LayerValue $otherExe "~ WIN98" "real registry other value after revert"
        Set-LayerValue $compatRealExe $tabLayer
        Invoke-Apply $compatReal -Clear
        Assert-LayerValue $compatRealExe $null "real registry after -ClearAppCompat"
        Assert-LayerValue $otherExe "~ WIN98" "real registry other value after -ClearAppCompat"
        Invoke-Revert $compatReal
        Assert-CleanRevert $compatReal "real registry clear final"
        Assert-LayerValue $compatRealExe $tabLayer "real registry restored user value"
        Assert-LayerValue $otherExe "~ WIN98" "real registry other value after restore"
    } finally {
        Remove-Item Env:GUNDAM_WIN11PATCH_TEST_LAYERS_KEY -ErrorAction SilentlyContinue
        if (Test-Path -LiteralPath $scratchRoot) { Remove-Item -LiteralPath $scratchRoot -Recurse -Force }
        $env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE = $savedRegistryFile
    }

    Write-Host "--- injected mid-transaction failure rolls back files, registry, and sidecar ---"
    $rollback = New-TestCopy "rollback"
    $rollbackExe = Join-Path $rollback "gundam.exe"
    Remove-LayerValue $rollbackExe
    $env:GUNDAM_WIN11PATCH_TEST_FAIL_AFTER_APP_COMPAT = "1"
    $rollbackFailed = $false
    try { Invoke-Apply $rollback -Register } catch { $rollbackFailed = $true; Write-Host "expected rollback failure: $($_.Exception.Message)" }
    Remove-Item Env:GUNDAM_WIN11PATCH_TEST_FAIL_AFTER_APP_COMPAT -ErrorAction SilentlyContinue
    if (-not $rollbackFailed) { throw "failure injection did not fail apply" }
    Assert-Hash $rollbackExe $originalSha256 "rollback gundam.exe"
    Assert-Hash (Join-Path $rollback "QTIM32.DLL") $runtimeSha256 "rollback QTIM32.DLL"
    Assert-Hash (Join-Path $rollback "CMGR32.DLL") $cmgrRuntimeSha256 "rollback CMGR32.DLL"
    Assert-LayerValue $rollbackExe $null "rollback AppCompat value"
    Assert-CleanRevert $rollback "rollback final"

    $iso96 = Join-Path $repoRoot "source_iso_96\GundamTactics.iso"
    if (Test-Path -LiteralPath $iso96) {
        Write-Host "--- 1996 edition: copy from the disc, expand QuickTime from qt32.exe, apply, revert ---"
        $image96 = Get-DiskImage -ImagePath $iso96
        if (-not $image96.Attached) {
            Mount-DiskImage -ImagePath $iso96 -Access ReadOnly -StorageType ISO | Out-Null
            $script:mounted96 = $true
        }
        $disc96 = $null
        for ($i = 0; $i -lt 20 -and -not $disc96; $i++) {
            $letter = (Get-DiskImage -ImagePath $iso96 | Get-Volume).DriveLetter
            if ($letter) { $disc96 = "${letter}:\" } else { Start-Sleep -Milliseconds 500 }
        }
        if (-not $disc96) { throw "1996 ISO mounted without a drive letter" }
        $discFiles96 = @(Get-ChildItem -LiteralPath $disc96 -Recurse -File -Force |
            Where-Object { @("setup.exe", "qt32.exe", "autorun.inf") -notcontains $_.Name.ToLowerInvariant() -or $_.DirectoryName.TrimEnd('\') -ne $disc96.TrimEnd('\') })
        $qtNames96 = @("QTIM32.DLL", "CMGR32.DLL", "MCIQTENU.Q32", "CVID32.QTC", "DCI32.QTC", "DHIO32.QTC", "IV32QT32.QTC", "JPEG32.QTC", "MC32.QTC", "NAVG32.QTC", "RAW32.QTC", "RLE32.QTC", "RPZA32.QTC", "SMC32.QTC")

        function Assert-Imported96([string]$Dir, [string]$Label, [string[]]$PreExisting = @()) {
            foreach ($file in $discFiles96) {
                $relative = $file.FullName.Substring($disc96.Length)
                if ($relative -ieq "gundam.exe") { continue }
                $target = Join-Path $Dir $relative
                Assert-Exists $target "$Label $relative"
                if ($PreExisting -notcontains $relative -and (Get-Item -LiteralPath $target -Force).IsReadOnly) { throw "$Label $relative is read-only" }
            }
            Assert-Hash (Join-Path $Dir "Bmp\TITLE\TITLE.BMP") (Get-Sha256 (Join-Path $disc96 "Bmp\TITLE\TITLE.BMP")) "$Label 1996 TITLE.BMP"
            foreach ($name in $qtNames96) {
                if ($name -in @("QTIM32.DLL", "CMGR32.DLL")) { continue }
                Assert-Hash (Join-Path $Dir $name) (Get-Sha256 (Join-Path $sourceDir $name)) "$Label $name"
            }
            foreach ($name in @("setup.exe", "qt32.exe", "autorun.inf")) { Assert-NotExists (Join-Path $Dir $name) "$Label $name" }
            if (@(Get-ChildItem -LiteralPath $Dir -Force -Filter ".gt96_import_*").Count -ne 0) { throw "$Label import staging folder left behind" }
        }

        $gt96 = Join-Path $script:shortTestRoot "gt96"
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode install -DiscDir $disc96 -GameDir $gt96 -Yes
        if ($LASTEXITCODE -ne 0) { throw "install.ps1 -DiscDir failed ($LASTEXITCODE)" }
        Assert-Hash (Join-Path $gt96 "gundam.exe") $patchedSha256 "gt96 patched gundam.exe"
        Assert-Hash (Join-Path $gt96 "gundam.exe.orig") $originalSha256 "gt96 gundam.exe.orig"
        Assert-Hash (Join-Path $gt96 "QTIM32.DLL") $proxySha256 "gt96 proxy QTIM32.DLL"
        Assert-Hash (Join-Path $gt96 "QTIM32R.DLL") $runtimeSha256 "gt96 QTIM32R.DLL"
        Assert-Hash (Join-Path $gt96 "CMGR32.DLL") $cmgrProxySha256 "gt96 proxy CMGR32.DLL"
        Assert-Hash (Join-Path $gt96 "CMGR32R.DLL") $cmgrRuntimeSha256 "gt96 CMGR32R.DLL"
        Assert-Imported96 $gt96 "gt96"
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode uninstall -GameDir $gt96 -Yes
        if ($LASTEXITCODE -ne 0) { throw "install.ps1 -Mode uninstall on gt96 failed ($LASTEXITCODE)" }
        Assert-CleanRevert $gt96 "gt96 revert"
        Assert-Imported96 $gt96 "gt96 revert"

        Write-Host "--- 1996 edition: a folder that already holds the copied game is patched without copying ---"
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode install -DiscDir $disc96 -GameDir $gt96 -Yes
        if ($LASTEXITCODE -ne 0) { throw "install.ps1 -DiscDir on a copied folder failed ($LASTEXITCODE)" }
        Assert-Hash (Join-Path $gt96 "gundam.exe") $patchedSha256 "gt96 second patched gundam.exe"
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode uninstall -GameDir $gt96 -Yes
        if ($LASTEXITCODE -ne 0) { throw "install.ps1 second uninstall on gt96 failed ($LASTEXITCODE)" }
        Assert-CleanRevert $gt96 "gt96 second revert"

        Write-Host "--- 1996 edition: a C:\G-TACT-like folder keeps saves and identical setup files ---"
        $saves96 = Join-Path $script:shortTestRoot "gt96_saves"
        New-Item -ItemType Directory -Path $saves96 -Force | Out-Null
        [IO.File]::WriteAllBytes((Join-Path $saves96 "sfd1"), [byte[]](1..64))
        Copy-Item -LiteralPath (Join-Path $disc96 "gundam.ico") -Destination $saves96
        Copy-Item -LiteralPath (Join-Path $disc96 "readme.doc") -Destination $saves96
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode install -DiscDir $disc96 -GameDir $saves96 -Yes
        if ($LASTEXITCODE -ne 0) { throw "install.ps1 -DiscDir into a save folder failed ($LASTEXITCODE)" }
        Assert-Hash (Join-Path $saves96 "gundam.exe") $patchedSha256 "gt96_saves patched gundam.exe"
        Assert-Hash (Join-Path $saves96 "sfd1") (Get-BytesSha256Test ([byte[]](1..64))) "gt96_saves sfd1 untouched"
        Assert-Imported96 $saves96 "gt96_saves" @("gundam.ico", "readme.doc")

        Write-Host "--- 1996 edition: a conflicting destination file is refused before any change ---"
        $conflict96 = Join-Path $script:shortTestRoot "gt96_conflict"
        New-Item -ItemType Directory -Path $conflict96 -Force | Out-Null
        [IO.File]::WriteAllText((Join-Path $conflict96 "readme.doc"), "not the disc file")
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode install -DiscDir $disc96 -GameDir $conflict96 -Yes
        if ($LASTEXITCODE -ne 1) { throw "install.ps1 accepted a conflicting destination ($LASTEXITCODE)" }
        $left96 = @(Get-ChildItem -LiteralPath $conflict96 -Force | ForEach-Object { $_.Name })
        if ($left96.Count -ne 1 -or $left96[0] -ne "readme.doc") { throw "conflict destination changed: $($left96 -join ', ')" }

        Write-Host "--- 1996 edition: the disc itself and the save folder are refused as destinations ---"
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode install -DiscDir $disc96 -GameDir $disc96 -Yes
        if ($LASTEXITCODE -ne 1) { throw "install.ps1 accepted the disc as destination ($LASTEXITCODE)" }
        $saveProbe96 = "C:\G-TACT\gt96_release_test_{0}" -f ([guid]::NewGuid().ToString("N"))
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode install -DiscDir $disc96 -GameDir $saveProbe96 -Yes
        if ($LASTEXITCODE -ne 1) { throw "install.ps1 accepted a folder below C:\G-TACT ($LASTEXITCODE)" }
        Assert-NotExists $saveProbe96 "destination below the save folder"

        function Get-FolderState96([string]$Dir) {
            return @(Get-ChildItem -LiteralPath $Dir -Recurse -Force | Sort-Object FullName | ForEach-Object {
                $hash = if ($_.PSIsContainer) { "dir" } else { Get-Sha256 $_.FullName }
                "{0}|{1}|{2}" -f $_.FullName.Substring($Dir.Length), $hash, $_.Attributes
            }) -join "`n"
        }
        foreach ($point in @("copy", "expand", "move")) {
            Write-Host "--- 1996 edition: failure injected at '$point' restores the save folder exactly ---"
            $inject96 = Join-Path $script:shortTestRoot "gt96_fail_$point"
            New-Item -ItemType Directory -Path $inject96 -Force | Out-Null
            [IO.File]::WriteAllBytes((Join-Path $inject96 "sfd1"), [byte[]](1..64))
            Copy-Item -LiteralPath (Join-Path $disc96 "gundam.ico") -Destination $inject96
            $before96 = Get-FolderState96 $inject96
            $env:GUNDAM_WIN11PATCH_TEST_FAIL_IMPORT96 = $point
            try {
                & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode install -DiscDir $disc96 -GameDir $inject96 -Yes
            } finally { Remove-Item Env:GUNDAM_WIN11PATCH_TEST_FAIL_IMPORT96 -ErrorAction SilentlyContinue }
            if ($LASTEXITCODE -ne 1) { throw "injected '$point' failure did not fail install.ps1 ($LASTEXITCODE)" }
            $after96 = Get-FolderState96 $inject96
            if ($after96 -cne $before96) { throw "save folder changed after injected '$point' failure:`n$after96" }
            Write-Host "gt96_fail_$point folder state unchanged"
        }
        Write-Host "--- 1996 edition: failure injected at 'move' into a new folder removes the folder ---"
        $injectNew96 = Join-Path $script:shortTestRoot "gt96_fail_new"
        $env:GUNDAM_WIN11PATCH_TEST_FAIL_IMPORT96 = "move"
        try {
            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode install -DiscDir $disc96 -GameDir $injectNew96 -Yes
        } finally { Remove-Item Env:GUNDAM_WIN11PATCH_TEST_FAIL_IMPORT96 -ErrorAction SilentlyContinue }
        if ($LASTEXITCODE -ne 1) { throw "injected failure into a new folder did not fail install.ps1 ($LASTEXITCODE)" }
        Assert-NotExists $injectNew96 "new 1996 destination after injected failure"

        if ($ansi.GetString($ansi.GetBytes($nonAnsiName)) -cne $nonAnsiName) {
            Write-Host "--- 1996 edition: apply refusal after the copy removes everything the copy created ---"
            $refused96 = Join-Path $testRoot ("gt96_" + $nonAnsiName)
            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode install -DiscDir $disc96 -GameDir $refused96 -Yes
            if ($LASTEXITCODE -ne 1) { throw "install.ps1 accepted a non-ANSI 1996 destination ($LASTEXITCODE)" }
            Assert-NotExists $refused96 "non-ANSI 1996 destination"
            $refusedSaves96 = Join-Path $testRoot ("gt96s_" + $nonAnsiName)
            New-Item -ItemType Directory -Path $refusedSaves96 -Force | Out-Null
            [IO.File]::WriteAllBytes((Join-Path $refusedSaves96 "sfd1"), [byte[]](1..64))
            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script:installScript -Mode install -DiscDir $disc96 -GameDir $refusedSaves96 -Yes
            if ($LASTEXITCODE -ne 1) { throw "install.ps1 accepted a non-ANSI 1996 save folder ($LASTEXITCODE)" }
            $left96 = @(Get-ChildItem -LiteralPath $refusedSaves96 -Force | ForEach-Object { $_.Name })
            if ($left96.Count -ne 1 -or $left96[0] -ne "sfd1") { throw "non-ANSI save folder changed: $($left96 -join ', ')" }
        }
        $script:tested96 = $true
    } else {
        Write-Host "--- skipped 1996 edition tests: source_iso_96\GundamTactics.iso not found ---"
    }

    Write-Host "PASS: ZIP extraction, checksums, QTIM32/CMGR32 apply/revert cycle, v1.0.12/v1.0.15/v1.2.2/v1.3.0 executable upgrades, v1.0.14/v1.0.16/v1.2.0/v1.2.1/v1.2.2/v1.3.0/v1.4.0/v1.4.1/v1.4.2 QTIM32 and CMGR32 proxy upgrades and MidiLoop cleanup, installer (trailing-backslash path, in-game-folder auto-detect, overwritten-DLL refusal), long-path acceptance, path/non-ANSI refusal, AppCompat absent/present/refusal/user value (incl. ~ WIN95)/clear/installer clear/real-registry scratch key and its path guard, rollback, and the 1996 edition disc import (copy, QuickTime expansion, re-run, save folder, conflict refusal, disc/save-folder destination refusal, injected copy/expand/move failures, rollback after apply refusal) all passed."
} finally {
    Remove-Item Env:GUNDAM_WIN11PATCH_TEST_FAIL_AFTER_APP_COMPAT -ErrorAction SilentlyContinue
    Remove-Item Env:GUNDAM_WIN11PATCH_TEST_FAIL_IMPORT96 -ErrorAction SilentlyContinue
    Remove-Item Env:GUNDAM_WIN11PATCH_TEST_REGISTRY_FILE -ErrorAction SilentlyContinue
    Remove-Item Env:GUNDAM_WIN11PATCH_TEST_LAYERS_KEY -ErrorAction SilentlyContinue
    if ($script:mounted96) { Dismount-DiskImage -ImagePath (Join-Path $repoRoot "source_iso_96\GundamTactics.iso") | Out-Null }
    if (-not $KeepTestDirectory -and $testDirCreated -and (Test-Path -LiteralPath $testRoot)) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
    if ($archiveExtracted -and (Test-Path -LiteralPath $archiveExtracted)) {
        Remove-Item -LiteralPath $archiveExtracted -Recurse -Force
    }
}
