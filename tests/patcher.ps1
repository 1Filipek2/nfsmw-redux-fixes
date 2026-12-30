$ErrorActionPreference = "Stop"

$source = Join-Path (Split-Path $PSScriptRoot -Parent) "scripts\nfsmw_fixes.ps1"
$text = [IO.File]::ReadAllText($source)
$work = Join-Path ([IO.Path]::GetTempPath()) ("nfsmw-test-" + [guid]::NewGuid())
$mods = Join-Path $work "game\scripts"
New-Item -ItemType Directory -Path $mods | Out-Null

$ast = [Management.Automation.Language.Parser]::ParseInput($text, [ref]$null, [ref]$null)
$table = $ast.Find({
    param($node)
    $node -is [Management.Automation.Language.AssignmentStatementAst] -and $node.Left.Extent.Text -eq '$patches'
}, $true)
. ([scriptblock]::Create($table.Extent.Text))

$script:failures = 0

function Assert-That {
    param([bool]$Condition, [string]$Message)
    if ($Condition) { Write-Host "ok       $Message"; return }
    Write-Host "FAILED   $Message"
    $script:failures++
}

function Get-Hash {
    param([byte[]]$Data)
    $sha = [Security.Cryptography.SHA256]::Create()
    return ([BitConverter]::ToString($sha.ComputeHash($Data)) -replace "-").ToLower()
}

function Get-PatchedCopy {
    param([byte[]]$Data, $Edits)
    $copy = [byte[]]$Data.Clone()
    foreach ($e in $Edits) { [Array]::Copy([byte[]]$e.New, 0, $copy, $e.Offset, $e.New.Count) }
    return , $copy
}

function Invoke-Patcher {
    param([string[]]$Options)
    $script:output = (& powershell -NoProfile -ExecutionPolicy Bypass -File $patcher -GameDir "$work\game" @Options) -join "`n"
    $script:code = $LASTEXITCODE
}

function Test-State {
    param([string]$Key)
    foreach ($f in $files) {
        if ((Get-Hash ([IO.File]::ReadAllBytes($f.Path))) -ne (Get-Hash $f[$Key])) { return $false }
    }
    return $true
}

function Initialize-Game {
    param([string]$Key = "Original")
    Remove-Item "$mods\*"
    foreach ($f in $files) { [IO.File]::WriteAllBytes($f.Path, $f[$Key]) }
}

# how many edits of the table each older release had, in the order of Older
$released = @{
    "NFSMWGraphics.asi"              = @(2)
    "NextGenGraphics.MostWanted.asi" = @(2, 4, 16)
}

try {
    # the mods can't be redistributed, so stand-ins with the same bytes at the patched offsets are used,
    # which means the real hashes in the table have to be swapped for theirs
    $files = foreach ($p in $patches) {
        foreach ($b in $p.Bytes) {
            Assert-That ($b.Old.Count -eq $b.New.Count) "$($p.File) 0x$('{0:X}' -f $b.Offset) old and new have the same length"
        }
        $size = ($p.Bytes | ForEach-Object { $_.Offset + $_.Old.Count } | Measure-Object -Maximum).Maximum + 16
        $original = New-Object byte[] $size
        foreach ($b in $p.Bytes) { [Array]::Copy([byte[]]$b.Old, 0, $original, $b.Offset, $b.Old.Count) }
        $patched = Get-PatchedCopy $original $p.Bytes
        $file = @{ Path = Join-Path $mods $p.File; Original = $original; Patched = $patched; Previous0 = $original; Previous1 = $original; Previous2 = $original }
        $text = $text.Replace($p.Original, (Get-Hash $original)).Replace($p.Patched, (Get-Hash $patched))
        for ($i = 0; $p.Older -and $i -lt $p.Older.Count; $i++) {
            $previous = Get-PatchedCopy $original @($p.Bytes | Select-Object -First $released[$p.File][$i])
            # v1.2.0 had different code in the same place
            if ($i -eq 2) { $previous[0xBE00 + 500] = $previous[0xBE00 + 500] -bxor 1 }
            $text = $text.Replace($p.Older[$i], (Get-Hash $previous))
            $file["Previous$i"] = $previous
        }
        $file
    }
    $patcher = Join-Path $work "patcher.ps1"
    [IO.File]::WriteAllText($patcher, $text)

    Initialize-Game
    Invoke-Patcher
    Assert-That ($code -eq 0 -and (Test-State "Patched")) "patch"
    Assert-That (@(Get-ChildItem "$mods\*.orig").Count -eq $files.Count) "patch creates backups"

    Invoke-Patcher
    Assert-That ($code -eq 0 -and (Test-State "Patched") -and $output -match "already patched") "second run changes nothing"

    Invoke-Patcher "-Restore"
    Assert-That ($code -eq 0 -and (Test-State "Original")) "restore from backup"
    Assert-That (-not (Test-Path "$mods\*.orig")) "restore removes backups"

    Initialize-Game "Patched"
    Invoke-Patcher "-Restore"
    Assert-That ($code -eq 0 -and (Test-State "Original")) "restore without backup"

    foreach ($i in 0, 1, 2) {
        Initialize-Game "Previous$i"
        Invoke-Patcher
        Assert-That ($code -eq 0 -and (Test-State "Patched") -and $output -match "updated") "update from older version $i"
        Initialize-Game "Previous$i"
        Invoke-Patcher "-Restore"
        Assert-That ($code -eq 0 -and (Test-State "Original")) "restore older version $i without backup"
    }

    foreach ($id in ($patches.Bytes.Id | Select-Object -Unique)) {
        Initialize-Game
        Invoke-Patcher "-Only", $id
        Assert-That ($code -eq 0 -and $output -match "only $id" -and -not (Test-State "Original")) "-Only $id"
        Remove-Item "$mods\*.orig"
        Invoke-Patcher "-Restore"
        Assert-That ($code -eq 0 -and (Test-State "Original")) "-Only $id restores without backup"
    }

    foreach ($f in $files) {
        $f.Modified = [byte[]]$f.Original.Clone()
        $f.Modified[0] = 1
    }
    Initialize-Game "Modified"
    Invoke-Patcher
    Assert-That ($code -eq 0 -and (Test-State "Modified") -and $output -match "unknown version") "modified files are not patched"
    Invoke-Patcher "-Restore"
    Assert-That ($code -eq 0 -and (Test-State "Modified")) "modified files are not restored"

    $technical = [IO.File]::ReadAllText((Join-Path (Split-Path $PSScriptRoot -Parent) "TECHNICAL.md"))
    foreach ($p in $patches) {
        Assert-That ($technical.Contains($p.Original) -and $technical.Contains($p.Patched)) "$($p.File) hashes match TECHNICAL.md"
    }
} finally {
    Remove-Item $work -Recurse -Force
}

if ($failures) { Write-Host "$failures failed"; exit 1 }
exit 0
