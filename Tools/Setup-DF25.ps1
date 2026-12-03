<#
.SYNOPSIS
    Prepares DFRefactor's classic program for DataFlex 25: fetches the libraries and fills Programs25.

.DESCRIPTION
    DFRefactor is developed in DataFlex 26, whose package manager installs the libraries that
    DFRefactorFlexTron.sws names. DataFlex 25 has no package manager, so this script does that job for the
    DataFlex 25 workspace, DFRefactor25.0.sws:

      1. reads each library's repository and version from DFRefactorFlexTron.sws - the same versions the
         DataFlex 26 build uses;
      2. clones each library at exactly that version into Libraries25\<name>. A clone that is there already
         is moved to the version instead, so after a pull that moves a version, run this again. A clone with
         changes of its own is left as it is, with a warning;
      3. copies the DLLs the editor needs (Scintilla and TabControlShadow, 64-bit) from Programs into
         Programs25, where the DataFlex 25 programs are built;
      4. checks that every library DFRefactor25.0.sws and Programs25\Config.ws point at is there.

    The two DataAccess packages (Web UI FlexTron and its Material theme) are DataFlex 26 only and are
    skipped: only the FlexTron program, DFRefactorFT.src, needs them, and it does not run on DataFlex 25.

    Afterwards open DFRefactor25.0.sws in DataFlex Studio 25 and compile DUFUpdateProgram.src first, then
    DFRefactor.src. Needs: git.

.PARAMETER Root
    The DFRefactor checkout. Default: the folder above this script's Tools folder.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File Tools\Setup-DF25.ps1
#>
param(
    [string]$Root = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'

function Invoke-Git {
    param([string[]]$GitArgs)
    # a tag checkout is a detached HEAD by design - without git's advice about it
    & git -c advice.detachedHead=false @GitArgs
    if ($LASTEXITCODE -ne 0) {
        throw ("git " + ($GitArgs -join ' ') + " failed with exit code " + $LASTEXITCODE)
    }
}

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw "git is not on the PATH."
}
$swsFile = Join-Path $Root 'DFRefactorFlexTron.sws'
$sws25File = Join-Path $Root 'DFRefactor25.0.sws'
$programs = Join-Path $Root 'Programs'
$programs25 = Join-Path $Root 'Programs25'
foreach ($needed in $swsFile, $sws25File, (Join-Path $programs25 'Config.ws')) {
    if (-not (Test-Path $needed)) {
        throw "Not a DFRefactor checkout with the DataFlex 25 workspace: $needed is missing."
    }
}

# 1 + 2: the libraries, at the versions the DataFlex 26 workspace pins
$sws = Get-Content -Raw -Encoding UTF8 $swsFile | ConvertFrom-Json
$libRoot = Join-Path $Root 'Libraries25'
New-Item -ItemType Directory -Force -Path $libRoot | Out-Null
foreach ($dep in $sws.dependencies) {
    if ($dep -is [string]) {
        Write-Host ("skipped  {0}  (a DataFlex 26 package from DataAccess)" -f $dep)
        continue
    }
    $url = [string]$dep.source
    $version = [string]$dep.version
    if ($version -notmatch '^\d+(\.\d+)*$') {
        throw ("{0}: '{1}' is not an exact version - pin one in DFRefactorFlexTron.sws" -f $url, $version)
    }
    $name = (($url -replace '\.git$', '') -split '/')[-1] -replace '^Library-', ''
    $dir = Join-Path $libRoot $name
    if (-not (Test-Path (Join-Path $dir '.git'))) {
        Write-Host ("clone    {0} {1}" -f $name, $version)
        Invoke-Git @('clone', '--quiet', '--depth', '1', '--branch', $version, $url, $dir)
    }
    else {
        $dirty = & git -C $dir status --porcelain
        if ($dirty) {
            Write-Warning ("{0}: has changes of its own - left as it is, not moved to {1}" -f $name, $version)
            continue
        }
        Write-Host ("update   {0} -> {1}" -f $name, $version)
        Invoke-Git @('-C', $dir, 'fetch', '--quiet', '--depth', '1', 'origin', 'tag', $version)
        Invoke-Git @('-C', $dir, 'checkout', '--quiet', $version)
    }
}

# 3: the DLLs the editor needs, beside the DataFlex 25 programs
foreach ($dll in 'SciLexer64.dll', 'Scimage64.dll', 'TabControlShadow64.dll') {
    Copy-Item -Force (Join-Path $programs $dll) (Join-Path $programs25 $dll)
}
Write-Host "copied   the editor DLLs into Programs25"

# 4: everything the DataFlex 25 workspace points at
$missing = @()
foreach ($line in Get-Content $sws25File) {
    if ($line -match '^Lib\d+=(.+)$') {
        $path = Join-Path $Root $Matches[1].Trim()
        if (-not (Test-Path $path)) { $missing += $path }
    }
}
foreach ($line in Get-Content (Join-Path $programs25 'Config.ws')) {
    if ($line -match '^AppSrcPath=(.+)$') {
        foreach ($part in $Matches[1].Split(';')) {
            $path = Join-Path $Root $part.Trim()
            if (-not (Test-Path $path)) { $missing += $path }
        }
    }
}
if ($missing.Count -gt 0) {
    Write-Host ""
    Write-Host "MISSING - the DataFlex 25 workspace will not compile:"
    foreach ($path in $missing) { Write-Host ("  " + $path) }
    exit 1
}
Write-Host ""
Write-Host "Ready. Open DFRefactor25.0.sws in DataFlex Studio 25, then compile DUFUpdateProgram.src and DFRefactor.src."
