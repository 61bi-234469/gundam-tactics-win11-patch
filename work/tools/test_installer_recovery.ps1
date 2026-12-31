# Failure and odd-folder cases of apply.ps1 / revert.ps1 / install.ps1: a moved
# game folder, files locked by another process, a rollback that cannot finish,
# and folders with [ ] in their names. Uses only the top-level game files, so
# it runs beside test_release_cycle.ps1 (separate folder and registry key).
# -Case runs one group, so that the groups can run at the same time.
param(
    [string]$PackageDirectory = "",
    [ValidateSet("all", "moved", "locked", "rollback", "brackets")][string]$Case = "all"
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$sourceDir = Join-Path $repoRoot "source_exe_01"
if (-not $PackageDirectory) { $PackageDirectory = Join-Path $repoRoot "release\GundamTactics_Win11Patch" }
$package = [IO.Path]::GetFullPath($PackageDirectory)
$testRoot = Join-Path $repoRoot "run\rt_recovery_$Case"
$keyRoot = "HKCU:\Software\GundamWin11PatchTest\recovery_$PID"
$layersKey = "$keyRoot\Layers"
$original = @{
    "gundam.exe" = "38bde2e4513c665d1425fd00203d0000001c5b81bc37899507b6ef7129f238d3"
    "QTIM32.DLL" = "dbbe7e208955c0173d2a41a8873d1ccdacdca96e42948f861768e1dde3afc77f"
    "CMGR32.DLL" = "9fc00aece0c9db38b7e7001d261a060567eb035a343f4d833e58fd163e80f9e4"
}
$patchedExe = "385b2161c197028c039c22942c7fde4a3a7b2143ef8973cabeebc437d2d4c048"

function Get-Hash([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function Assert([bool]$Condition, [string]$Label) {
    if (-not $Condition) { throw "FAILED: $Label" }
    Write-Host "ok: $Label"
}
function New-Game([string]$Name) {
    $dir = Join-Path $testRoot $Name
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    Get-ChildItem -LiteralPath $sourceDir -File -Force | ForEach-Object {
        $target = Join-Path $dir $_.Name
        [IO.File]::Copy($_.FullName, $target)
        [IO.File]::SetAttributes($target, [IO.FileAttributes]::Normal)
    }
    return $dir
}
function Assert-Original([string]$Dir, [string]$Label) {
    foreach ($name in $original.Keys) { Assert ((Get-Hash (Join-Path $Dir $name)) -eq $original[$name]) "$Label $name is the original" }
    foreach ($name in "gundam.exe.orig", "QTIM32R.DLL", "CMGR32R.DLL", "gundam_win11patch.state.json") {
        Assert (-not (Test-Path -LiteralPath (Join-Path $Dir $name))) "$Label has no $name"
    }
    Assert (@(Get-ChildItem -LiteralPath $Dir -Filter "*.tmp" -Force).Count -eq 0) "$Label has no temporary files"
}
function Get-Layer([string]$Exe) { return (Get-Item -LiteralPath $layersKey).GetValue($Exe, $null) }
function Set-Layer([string]$Exe, [string]$Value) { [Microsoft.Win32.Registry]::SetValue(($layersKey -replace '^HKCU:', 'HKEY_CURRENT_USER'), $Exe, $Value) }
# Runs a package script in its own process; returns its exit code and output.
function Invoke-Script([string]$Script, [string[]]$Arguments, [string]$Root = $package, [string]$WorkDir = $repoRoot) {
    $info = New-Object Diagnostics.ProcessStartInfo
    $info.FileName = "$PSHOME\powershell.exe"
    $quoted = $Arguments | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
    $info.Arguments = '-NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $Root "patch_files\$Script") + '" ' + ($quoted -join ' ')
    $info.WorkingDirectory = $WorkDir
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    # The script runs in a console of its own, so it writes in the OEM code page.
    $oem = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage)
    $info.StandardOutputEncoding = $oem
    $info.StandardErrorEncoding = $oem
    $process = [Diagnostics.Process]::Start($info)
    $errors = $process.StandardError.ReadToEndAsync()
    $text = $process.StandardOutput.ReadToEnd()
    $process.WaitForExit()
    # Error text is wrapped at the console width; compare without white space.
    return [pscustomobject]@{ Code = $process.ExitCode; Text = (($text + $errors.Result) -replace '\s', '') }
}

if (Test-Path -LiteralPath $testRoot) { Remove-Item -LiteralPath $testRoot -Recurse -Force }
$savedKey = $env:GUNDAM_WIN11PATCH_TEST_LAYERS_KEY
try {
    New-Item -Path $layersKey -Force | Out-Null
    $env:GUNDAM_WIN11PATCH_TEST_LAYERS_KEY = $layersKey

    if ($Case -in "all", "moved") {
    Write-Host "--- the game folder was moved after -RegisterAppCompat ---"
    $old = New-Game "moved_old"
    $oldExe = Join-Path $old "gundam.exe"
    Assert ((Invoke-Script "apply.ps1" @("-InstallPath", $old, "-RegisterAppCompat")).Code -eq 0) "apply -RegisterAppCompat"
    $new = Join-Path $testRoot "moved_new"
    Move-Item -LiteralPath $old -Destination $new
    $newExe = Join-Path $new "gundam.exe"
    Assert ((Invoke-Script "apply.ps1" @("-InstallPath", $new)).Code -eq 0) "apply again after the move"
    Set-Layer $newExe "~ WIN95"
    Assert ((Invoke-Script "apply.ps1" @("-InstallPath", $new, "-ClearAppCompat")).Code -eq 0) "apply -ClearAppCompat after the move"
    Assert ($null -eq (Get-Layer $newExe)) "the user's value at the new path is cleared"
    Assert ((Invoke-Script "revert.ps1" @("-InstallPath", $new)).Code -eq 0) "revert after the move"
    Assert ((Get-Layer $newExe) -eq "~ WIN95") "the user's value at the new path is back"
    Assert ((Get-Layer $oldExe) -eq "~ WIN95") "the value of the old path is untouched"
    Assert-Original $new "moved"
    Assert ((Invoke-Script "apply.ps1" @("-InstallPath", $new, "-RegisterAppCompat")).Code -eq 0) "apply -RegisterAppCompat at the new path"
    $again = Join-Path $testRoot "moved_again"
    Move-Item -LiteralPath $new -Destination $again
    Assert ((Invoke-Script "revert.ps1" @("-InstallPath", $again)).Code -eq 0) "revert straight after a move"
    Assert-Original $again "moved again"

    Write-Host "--- after a move, the rollback cannot restore the compatibility setting ---"
    Assert ((Invoke-Script "apply.ps1" @("-InstallPath", $again, "-RegisterAppCompat")).Code -eq 0) "apply -RegisterAppCompat"
    $last = Join-Path $testRoot "moved_last"
    Move-Item -LiteralPath $again -Destination $last
    $lastExe = Join-Path $last "gundam.exe"
    $env:GUNDAM_WIN11PATCH_TEST_FAIL_AFTER_APP_COMPAT = "1"
    $env:GUNDAM_WIN11PATCH_TEST_FAIL_ROLLBACK = "registry"
    try { $result = Invoke-Script "apply.ps1" @("-InstallPath", $last, "-RegisterAppCompat") }
    finally { Remove-Item Env:GUNDAM_WIN11PATCH_TEST_FAIL_AFTER_APP_COMPAT, Env:GUNDAM_WIN11PATCH_TEST_FAIL_ROLLBACK }
    Assert ($result.Code -ne 0 -and $result.Text.Contains("compatibilitysettingofgundam.exe")) "apply names the setting"
    Assert ((Get-Layer $lastExe) -eq "~ WIN95") "the package value is left behind"
    Assert ((Invoke-Script "revert.ps1" @("-InstallPath", $last)).Code -eq 0) "revert"
    Assert ($null -eq (Get-Layer $lastExe)) "revert removes the package value"
    Assert-Original $last "moved last"

    }
    if ($Case -in "all", "locked") {
    foreach ($locked in "CMGR32.DLL", "gundam.exe") {
        Write-Host "--- $locked is locked by another process ---"
        $dir = New-Game "locked_$locked"
        $handle = [IO.File]::Open((Join-Path $dir $locked), "Open", "Read", "Read")
        try { $result = Invoke-Script "install.ps1" @("-Mode", "install", "-GameDir", $dir, "-Yes") } finally { $handle.Dispose() }
        Assert ($result.Code -eq 1) "install with $locked locked fails"
        Assert (-not $result.Text.Contains("rollbackalsofailed")) "the rollback with $locked locked is complete"
        Assert ($result.Text.Contains("ゲームのファイルは実行前の状態のままです")) "install.ps1 says the files are unchanged"
        Assert-Original $dir "locked $locked"
        Assert ((Invoke-Script "apply.ps1" @("-InstallPath", $dir)).Code -eq 0) "apply once $locked is free"
        $handle = [IO.File]::Open((Join-Path $dir $locked), "Open", "Read", "Read")
        try { $result = Invoke-Script "revert.ps1" @("-InstallPath", $dir) } finally { $handle.Dispose() }
        Assert ($result.Code -ne 0 -and -not $result.Text.Contains("rollbackalsofailed")) "revert with $locked locked rolls back"
        Assert ((Get-Hash (Join-Path $dir "gundam.exe")) -eq $patchedExe) "the game is still patched"
        Assert ((Invoke-Script "revert.ps1" @("-InstallPath", $dir)).Code -eq 0) "revert once $locked is free"
        Assert-Original $dir "unlocked $locked"
    }

    }
    if ($Case -in "all", "rollback") {
    Write-Host "--- the rollback cannot restore gundam.exe ---"
    $dir = New-Game "rollback"
    $env:GUNDAM_WIN11PATCH_TEST_FAIL_AFTER_APP_COMPAT = "1"
    $env:GUNDAM_WIN11PATCH_TEST_FAIL_ROLLBACK = "gundam.exe"
    try { $result = Invoke-Script "install.ps1" @("-Mode", "install", "-GameDir", $dir, "-Yes") }
    finally { Remove-Item Env:GUNDAM_WIN11PATCH_TEST_FAIL_AFTER_APP_COMPAT, Env:GUNDAM_WIN11PATCH_TEST_FAIL_ROLLBACK }
    Assert ($result.Code -eq 1) "install fails"
    Assert ($result.Text.Contains("一部のファイルを元に戻せませんでした")) "install.ps1 says some files are not restored"
    Assert (-not $result.Text.Contains("実行前の状態のままです")) "install.ps1 does not claim the files are unchanged"
    $shown = (Join-Path $dir "gundam.exe") -replace '\s', ''
    Assert ($result.Text.Contains($shown)) "the message names gundam.exe"
    Assert ($result.Text.Contains("testfailureinjectedafterAppCompatcommit")) "the message keeps the original error"
    Assert ((Get-Hash (Join-Path $dir "gundam.exe.orig")) -eq $original["gundam.exe"]) "the backup of the patched gundam.exe is kept"
    Assert ((Get-Hash (Join-Path $dir "QTIM32.DLL")) -eq $original["QTIM32.DLL"]) "QTIM32.DLL is restored in spite of the failure"
    Assert ((Get-Hash (Join-Path $dir "CMGR32.DLL")) -eq $original["CMGR32.DLL"]) "CMGR32.DLL is restored in spite of the failure"
    Assert ((Invoke-Script "apply.ps1" @("-InstallPath", $dir)).Code -eq 0) "running the patch again repairs the folder"
    Assert ((Invoke-Script "revert.ps1" @("-InstallPath", $dir)).Code -eq 0) "and it can be reverted"
    Assert-Original $dir "repaired"

    Write-Host "--- the compatibility setting cannot be removed ---"
    $exe = Join-Path $dir "gundam.exe"
    Assert ((Invoke-Script "apply.ps1" @("-InstallPath", $dir, "-RegisterAppCompat")).Code -eq 0) "apply -RegisterAppCompat"
    $rule = New-Object Security.AccessControl.RegistryAccessRule([Security.Principal.WindowsIdentity]::GetCurrent().User, "SetValue", "Deny")
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($layersKey.Substring(6), "ReadWriteSubTree", "ChangePermissions, ReadPermissions")
    $acl = $key.GetAccessControl(); $acl.AddAccessRule($rule); $key.SetAccessControl($acl)
    try { $result = Invoke-Script "revert.ps1" @("-InstallPath", $dir) }
    finally { [void]$acl.RemoveAccessRule($rule); $key.SetAccessControl($acl); $key.Dispose() }
    Assert ($result.Code -ne 0) "revert reports the failure"
    Assert ((Get-Layer $exe) -eq "~ WIN95") "the setting is still there"
    Assert (Test-Path -LiteralPath (Join-Path $dir "gundam_win11patch.state.json")) "the sidecar is kept"
    Assert ((Get-Hash $exe) -eq $patchedExe) "the game is still patched"
    Assert ((Invoke-Script "revert.ps1" @("-InstallPath", $dir)).Code -eq 0) "revert once the key is writable"
    Assert ($null -eq (Get-Layer $exe)) "the setting is gone"
    Assert-Original $dir "after the registry failure"

    }
    if ($Case -in "all", "brackets") {
    Write-Host "--- folder names with [ ] ---"
    $dir = New-Game "br [1] [x"
    $exe = Join-Path $dir "gundam.exe"
    Assert ((Invoke-Script "apply.ps1" @("-InstallPath", $dir, "-RegisterAppCompat")).Code -eq 0) "apply -RegisterAppCompat"
    Assert ((Get-Content -LiteralPath (Join-Path $dir "gundam_win11patch.state.json") -Raw | ConvertFrom-Json).before.hasValue -eq $false) "the missing value is recorded as missing"
    Assert ((Invoke-Script "revert.ps1" @("-InstallPath", $dir)).Code -eq 0) "revert"
    Assert ($null -eq (Get-Layer $exe)) "the value is removed again"
    Assert-Original $dir "bracket folder"
    # The package inside the game folder. Balanced brackets only: Windows PowerShell
    # cannot start any script from a folder with a lone "[" in its path.
    $dir = New-Game "in [1]"
    $exe = Join-Path $dir "gundam.exe"
    $inside = Join-Path $dir "patch [2]"
    New-Item -ItemType Directory -Path $inside -Force | Out-Null
    Get-ChildItem -LiteralPath $package -Force | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $inside -Recurse -Force }
    Set-Layer $exe "~ 16BITCOLOR WIN95"
    $result = Invoke-Script "install.ps1" @("-Mode", "install", "-Yes") $inside $inside
    if ($result.Code -ne 0) { Write-Host $result.Text }
    Assert ($result.Code -eq 0) "install.ps1 inside the bracket folder"
    Assert ($null -eq (Get-Layer $exe)) "it clears the user's value"
    Assert ((Get-Hash $exe) -eq $patchedExe) "the game is patched"
    Assert ((Invoke-Script "install.ps1" @("-Mode", "uninstall", "-Yes") $inside $inside).Code -eq 0) "uninstall inside the bracket folder"
    Assert ((Get-Layer $exe) -eq "~ 16BITCOLOR WIN95") "the user's value is back"
    Remove-Item -LiteralPath $inside -Recurse -Force
    Assert-Original $dir "bracket folder after uninstall"
    # The elevated restart: Start-Process fails without -WorkingDirectory in such a folder.
    $install = [IO.File]::ReadAllText((Join-Path $package "patch_files\install.ps1"))
    Assert ($install -match 'Start-Process [^\r\n]*-WorkingDirectory \$env:SystemRoot -Verb RunAs') "the elevated restart sets its working folder"

    }
    Write-Host "PASS: installer recovery ($Case)"
} finally {
    $env:GUNDAM_WIN11PATCH_TEST_LAYERS_KEY = $savedKey
    if (Test-Path -LiteralPath $keyRoot) { Remove-Item -LiteralPath $keyRoot -Recurse -Force }
    if (Test-Path -LiteralPath $testRoot) { Remove-Item -LiteralPath $testRoot -Recurse -Force }
}
