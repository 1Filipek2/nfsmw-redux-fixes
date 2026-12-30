param(
    [string]$GameDir,
    [switch]$Restore,
    [ValidateSet("hotkeys", "ngg-worker", "ngg-walk", "ngg-textures", "ngg-lock", "mw360-png")]
    [string]$Only
)

# each patch only applies to the exact file version it was made for
$patches = @(
    @{
        File     = "NFSMWGraphics.asi"
        Info     = "hotkey thread Sleep(0) -> Sleep(10)"
        Original = "9a62a02e2a5bd405549e6e12d737f8cea8982c94c3aa115a0bc862898a233619"
        Patched  = "9eb6b4da7adbb19524e1707bc28affcb2a18feda99bbc9613fb1518ebc589a3c"
        Older    = @("9d0f21454d77f0f41998819f2e76e5f3bb8d815be58fd95c8c92319969e07928")
        Bytes    = @(
            @{ Id = "hotkeys"; Offset = 0x17C8; Old = @(0x00); New = @(0x0A) },
            @{ Id = "hotkeys"; Offset = 0x1816; Old = @(0x00); New = @(0x0A) },
            @{ Id = "hotkeys"; Offset = 0x1924; Old = @(0x00); New = @(0x0A) }
        )
    },
    @{
        File     = "NextGenGraphics.MostWanted.asi"
        Info     = "worker thread sleeps 1 ms when idle, material fixup every 8th frame, no texture parameter lookups, no device lock"
        Original = "f9752191ba30e75e8ec489743f5a20a517b006e3f81e45efc5f0e29441d26cd0"
        Patched  = "e193a38408e334a1bf028be3936546b0d9b1dc84032f0d4300ad33a89510c4be"
        Older    = @("73eef80cb79cc3f8b58ad4babf65aec72ada80f7b3fd16fd36a5d1a540c81bcc", "403faf38ab2dbd3be3a66a622f399d147a9876daf292da140e7d914529f20e69", "f8053e02759f0b6fad47e20d3f64e0cdb79624055d252ce01f8fe63421898b74")
        Bytes    = @(
            @{ Id = "ngg-worker"; Offset = 0x7E043; Old = @(0xD2); New = @(0x0A) },
            @{ Id = "ngg-worker"; Offset = 0x7E04E; Old = @(0x5E, 0xCC, 0xCC, 0xCC, 0xCC, 0xCC, 0xCC, 0xCC, 0xCC); New = @(0x6A, 0x01, 0xE8, 0xEB, 0x88, 0x05, 0x00, 0xEB, 0xBF) },
            @{ Id = "ngg-walk"; Offset = 0x6FAB0; Old = @(0xCC) * 27; New = @(0xE8, 0x00, 0x00, 0x00, 0x00, 0x58, 0xFF, 0x80, 0x47, 0xA9, 0x0A, 0x00, 0xF6, 0x80, 0x47, 0xA9, 0x0A, 0x00, 0x07, 0x75, 0x05, 0xE9, 0xE6, 0xFE, 0xFF, 0xFF, 0xC3) },
            @{ Id = "ngg-walk"; Offset = 0x6FAFE; Old = @(0xFE); New = @(0xFF) },
            @{ Id = "ngg-textures"; Offset = 0x5E4E7; Old = @(0x0F, 0x45, 0xC8); New = @(0x8B, 0xC8, 0x90) },
            @{ Id = "ngg-textures"; Offset = 0x5E54A; Old = @(0x8B, 0x4E, 0x48, 0x68); New = @(0x8B, 0x46, 0x44, 0xB9) },
            @{ Id = "ngg-textures"; Offset = 0x5E552; Old = @(0x6A, 0x00, 0x51, 0x8B, 0x01, 0xFF, 0x50, 0x28); New = @(0x8B, 0x80, 0x2C, 0x02, 0x00, 0x00, 0x66, 0x90) },
            @{ Id = "ngg-textures"; Offset = 0x5E576; Old = @(0x8B, 0x4E, 0x48, 0x68); New = @(0x8B, 0x46, 0x44, 0xB9) },
            @{ Id = "ngg-textures"; Offset = 0x5E57E; Old = @(0x6A, 0x00, 0x51, 0x8B, 0x01, 0xFF, 0x50, 0x28); New = @(0x8B, 0x80, 0xAC, 0x09, 0x00, 0x00, 0x66, 0x90) },
            @{ Id = "ngg-textures"; Offset = 0x5E5A2; Old = @(0x8B, 0x4E, 0x48, 0x68); New = @(0x8B, 0x46, 0x44, 0xB9) },
            @{ Id = "ngg-textures"; Offset = 0x5E5AA; Old = @(0x6A, 0x00, 0x51, 0x8B, 0x01, 0xFF, 0x50, 0x28); New = @(0x8B, 0x80, 0xA4, 0x0C, 0x00, 0x00, 0x66, 0x90) },
            @{ Id = "ngg-lock"; Offset = 0xBE00; Old = @(0xCC) * 1378; New = @(('
                55 89 E5 83 EC 40 53 56 57 E8 00 00 00 00 5B 81 EB 0E CA 00 10 8B 45 08 89 83 28 AF 11 10 83 BB
                20 AF 11 10 00 75 05 E8 CB 01 00 00 83 BB 20 AF 11 10 FF 0F 84 32 01 00 00 8D 45 FC C7 00 00 00
                00 00 50 6A 00 6A 00 6A 00 6A FF 6A FF 6A 02 6A 00 6A 00 6A FF 6A FF 6A FF FF 75 0C FF B3 20 AF
                11 10 FF 93 24 AF 11 10 85 C0 0F 88 35 01 00 00 8B 75 FC 8B 0E 56 FF 51 34 89 83 0C AF 11 10 83
                F8 10 0F 87 DE 00 00 00 8D 45 D0 50 6A 00 56 8B 0E FF 51 44 8B 45 D0 89 83 18 AF 11 10 3D FF FF
                00 00 76 10 25 FF FF FF 00 3D 44 58 54 00 0F 85 B2 00 00 00 8B 45 E8 89 83 10 AF 11 10 8B 45 EC
                89 83 14 AF 11 10 B8 01 00 00 00 E8 0C 01 00 00 83 BB 00 AF 11 10 02 0F 85 82 00 00 00 31 FF 6A
                10 6A 00 8D 45 C8 50 57 FF 75 FC 8B 4D FC 8B 09 FF 51 4C 85 C0 78 55 57 89 F9 8B 93 14 AF 11 10
                D3 EA 75 01 42 81 BB 18 AF 11 10 FF FF 00 00 76 06 83 C2 03 C1 EA 02 8B 75 CC 8B 84 FB 30 AF 11
                10 8B BC FB 34 AF 11 10 56 57 8B 4D C8 39 C1 76 02 89 C1 F3 A4 5F 5E 03 75 C8 01 C7 4A 75 E9 5F
                57 FF 75 FC 8B 4D FC 8B 09 FF 51 50 47 3B BB 0C AF 11 10 72 8A B8 03 00 00 00 E8 7D 00 00 00 E8
                6E 00 00 00 EB 24 E8 67 00 00 00 8B 83 68 B7 11 10 89 83 2C AF 11 10 8B 45 0C 89 83 04 AF 11 10
                B8 05 00 00 00 E8 52 00 00 00 8B 83 08 AF 11 10 8B 4D 10 89 01 8B 83 1C AF 11 10 C7 83 00 AF 11
                10 00 00 00 00 5F 5E 5B C9 C2 0C 00 55 89 E5 83 EC 40 53 56 57 E8 00 00 00 00 5B 81 EB BA CB 00
                10 8B 45 08 89 83 28 AF 11 10 8B 83 64 B7 11 10 EB 9F 8B 45 FC 8B 08 50 FF 51 08 C3 56 89 C6 89
                83 00 AF 11 10 6A 01 FF 93 D8 B0 11 10 39 B3 00 AF 11 10 74 F0 5E C3 55 89 E5 83 EC 38 57 C7 83
                20 AF 11 10 FF FF FF FF 8D 83 18 CF 00 10 50 FF 93 1C B1 11 10 85 C0 0F 84 A9 00 00 00 8D 8B B9
                CE 00 10 51 50 FF 93 20 B1 11 10 85 C0 0F 84 93 00 00 00 89 83 24 AF 11 10 8D 83 32 CF 00 10 50
                FF 93 1C B1 11 10 85 C0 74 7C 8D 8B D6 CE 00 10 51 50 FF 93 20 B1 11 10 85 C0 74 6A FF D0 89 C2
                8D 7D C8 B9 0E 00 00 00 31 C0 F3 AB C7 45 C8 40 00 00 00 C7 45 CC 40 00 00 00 C7 45 D0 16 00 00
                00 C7 45 D4 01 00 00 00 C7 45 E0 01 00 00 00 89 55 E4 C7 45 E8 01 00 00 00 8B 0D D8 2B 98 00 85
                C9 74 09 E8 21 00 00 00 85 C0 75 14 E8 3A 00 00 00 85 C0 74 11 89 C1 E8 0D 00 00 00 85 C0 74 06
                89 83 20 AF 11 10 5F C9 C3 6A 00 89 E0 50 8D 45 C8 50 6A 46 FF 75 E4 6A 04 6A 00 51 8B 09 FF 51
                40 59 85 C0 89 C8 79 02 31 C0 C3 55 89 E5 81 EC 08 01 00 00 56 8D 83 48 CF 00 10 50 FF 93 1C B1
                11 10 85 C0 0F 84 86 00 00 00 89 C6 8D 8B E7 CE 00 10 51 56 FF 93 20 B1 11 10 85 C0 74 72 68 F0
                00 00 00 8D 8D F8 FE FF FF 51 FF D0 85 C0 74 60 3D F0 00 00 00 73 57 C7 84 05 F8 FE FF FF 5C 64
                33 64 C7 84 05 FC FE FF FF 39 2E 64 6C 66 C7 84 05 00 FF FF FF 6C 00 8D 8B FB CE 00 10 51 56 FF
                93 20 B1 11 10 85 C0 74 27 8D 8D F8 FE FF FF 51 FF D0 85 C0 74 1A 8D 8B 08 CF 00 10 51 50 FF 93
                20 B1 11 10 85 C0 74 08 6A 20 FF D0 EB 02 31 C0 5E C9 C3 60 E8 00 00 00 00 5B 81 EB 99 CD 00 10
                8B 83 00 AF 11 10 83 F8 01 74 1E 83 F8 03 0F 84 B3 00 00 00 83 F8 05 0F 84 C4 00 00 00 61 55 89
                E5 83 E4 F0 E9 1D 39 06 00 C7 83 08 AF 11 10 00 00 00 00 8D 83 08 AF 11 10 6A 00 50 6A 01 FF B3
                18 AF 11 10 6A 00 FF B3 0C AF 11 10 FF B3 14 AF 11 10 FF B3 10 AF 11 10 8B 8B 28 AF 11 10 51 8B
                09 FF 51 5C 89 83 1C AF 11 10 85 C0 0F 88 98 00 00 00 31 FF 6A 00 6A 00 8D 84 FB 30 AF 11 10 50
                57 8B 8B 08 AF 11 10 51 8B 09 FF 51 4C 85 C0 78 18 47 3B BB 0C AF 11 10 72 DA C7 83 00 AF 11 10
                02 00 00 00 E9 74 FF FF FF 89 83 1C AF 11 10 8B 8B 08 AF 11 10 51 8B 09 FF 51 08 C7 83 08 AF 11
                10 00 00 00 00 EB 43 31 FF 57 8B 8B 08 AF 11 10 51 8B 09 FF 51 50 47 3B BB 0C AF 11 10 72 EA EB
                29 C7 83 08 AF 11 10 00 00 00 00 8D 83 08 AF 11 10 50 FF B3 04 AF 11 10 FF B3 28 AF 11 10 FF 93
                2C AF 11 10 89 83 1C AF 11 10 C7 83 00 AF 11 10 04 00 00 00 E9 04 FF FF FF 44 33 44 58 43 72 65
                61 74 65 54 65 78 74 75 72 65 46 72 6F 6D 46 69 6C 65 45 78 41 00 47 65 74 44 65 73 6B 74 6F 70
                57 69 6E 64 6F 77 00 47 65 74 53 79 73 74 65 6D 44 69 72 65 63 74 6F 72 79 41 00 4C 6F 61 64 4C
                69 62 72 61 72 79 41 00 44 69 72 65 63 74 33 44 43 72 65 61 74 65 39 00 64 00 33 00 64 00 78 00
                39 00 5F 00 34 00 33 00 2E 00 64 00 6C 00 6C 00 00 00 75 00 73 00 65 00 72 00 33 00 32 00 2E 00
                64 00 6C 00 6C 00 00 00 6B 00 65 00 72 00 6E 00 65 00 6C 00 33 00 32 00 2E 00 64 00 6C 00 6C 00
                00 00
            ' -split '\s+' -ne '') | ForEach-Object { [Convert]::ToByte($_, 16) }) },
            @{ Id = "ngg-lock"; Offset = 0x79E59; Old = @(0xC9, 0xC9, 0x05, 0x00); New = @(0xA3, 0x1F, 0xF9, 0xFF) },
            @{ Id = "ngg-lock"; Offset = 0x79FB9; Old = @(0x6F, 0xC8, 0x05, 0x00); New = @(0xEF, 0x1F, 0xF9, 0xFF) },
            @{ Id = "ngg-lock"; Offset = 0x6FAE0; Old = @(0x55, 0x8B, 0xEC, 0x83, 0xE4, 0xF0); New = @(0xE9, 0xAE, 0xC6, 0xF9, 0xFF, 0x90) },
            @{ Id = "ngg-lock"; Offset = 0x51D98; Old = @(0x44); New = @(0x40) }
        )
    },
    @{
        File     = "MW360Tweaks.asi"
        Info     = "no more per-frame loading of missing png textures"
        Original = "7784a333b1e1e8765ce788ce1f97c5ccec7c4e602ac813485eb4f6d8b4cb5ca4"
        Patched  = "c15364f2c3c267b2fd33ab415207a9864669ec1cc6da3ab081eac6e1a9572c06"
        Bytes    = @(
            @{ Id = "mw360-png"; Offset = 0x9D5; Old = @(0x75); New = @(0xEB) },
            @{ Id = "mw360-png"; Offset = 0xA11; Old = @(0x75); New = @(0xEB) },
            @{ Id = "mw360-png"; Offset = 0xA3F; Old = @(0x75); New = @(0xEB) },
            @{ Id = "mw360-png"; Offset = 0xA6D; Old = @(0x75); New = @(0xEB) }
        )
    }
)

function Get-Sha256 {
    param([byte[]]$Data)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $hash = ($sha.ComputeHash($Data) | ForEach-Object { $_.ToString("x2") }) -join ""
    $sha.Dispose()
    return $hash
}

function Find-GameDir {
    param([string]$Dir)
    $candidates = if ($Dir) { @($Dir) } else { @((Get-Location).Path, (Split-Path $PSScriptRoot -Parent)) }
    foreach ($c in $candidates) {
        if (Test-Path (Join-Path $c "scripts\*.asi")) { return (Resolve-Path $c).Path }
    }
    $answer = (Read-Host "game folder not found, enter the path to it").Trim('"', ' ')
    if (-not $answer -or -not (Test-Path (Join-Path $answer "scripts\*.asi"))) { return $null }
    return (Resolve-Path $answer).Path
}

function Invoke-Patch {
    param($Patch, [string]$Path)
    $data = [IO.File]::ReadAllBytes($Path)
    $hash = Get-Sha256 $data

    if ($hash -eq $Patch.Patched) { Write-Host "skip     $($Patch.File) (already patched)"; return $true }
    $older = $Patch.Older -contains $hash
    if ($hash -ne $Patch.Original -and -not $older) { Write-Host "skip     $($Patch.File) (unknown version, not touched)"; return $true }

    foreach ($b in $Patch.Bytes) {
        for ($i = 0; $i -lt $b.Old.Count; $i++) {
            if (-not $older -and $data[$b.Offset + $i] -ne $b.Old[$i]) {
                Write-Host "error    $($Patch.File): unexpected byte at offset 0x$('{0:X}' -f ($b.Offset + $i))"
                return $false
            }
            $data[$b.Offset + $i] = [byte]$b.New[$i]
        }
    }
    if ((Get-Sha256 $data) -ne $Patch.Patched) {
        Write-Host "error    $($Patch.File): patched file hash mismatch, nothing written"
        return $false
    }

    if (-not $older -and -not (Test-Path "$Path.orig")) { Copy-Item $Path "$Path.orig" }
    [IO.File]::WriteAllBytes($Path, $data)
    $action = if ($older) { "updated " } else { "patched " }
    Write-Host "$action $($Patch.File) ($($Patch.Info))"
    return $true
}

# for measuring one patch at a time, there is no known hash for a partly patched file
function Invoke-PatchOnly {
    param($Patch, [string]$Path, [string]$Id)
    $data = [IO.File]::ReadAllBytes($Path)
    $original = (Get-Sha256 $data) -eq $Patch.Original
    $bytes = @($Patch.Bytes | Where-Object { $_.Id -eq $Id })

    if (-not $bytes) {
        $state = if ($original) { "original" } else { "not the original version" }
        Write-Host "skip     $($Patch.File) (not selected, $state)"
        return $true
    }
    if (-not $original) {
        Write-Host "error    $($Patch.File): -Only needs the original version, run restore first"
        return $false
    }

    foreach ($b in $bytes) {
        for ($i = 0; $i -lt $b.Old.Count; $i++) {
            if ($data[$b.Offset + $i] -ne $b.Old[$i]) {
                Write-Host "error    $($Patch.File): unexpected byte at offset 0x$('{0:X}' -f ($b.Offset + $i))"
                return $false
            }
            $data[$b.Offset + $i] = [byte]$b.New[$i]
        }
    }

    if (-not (Test-Path "$Path.orig")) { Copy-Item $Path "$Path.orig" }
    [IO.File]::WriteAllBytes($Path, $data)
    Write-Host "patched  $($Patch.File) (only $Id)"
    return $true
}

function Invoke-Restore {
    param($Patch, [string]$Path)
    $backup = "$Path.orig"
    if (Test-Path $backup) {
        if ((Get-Sha256 ([IO.File]::ReadAllBytes($backup))) -ne $Patch.Original) {
            Write-Host "skip     $($Patch.File) (backup is not the original version)"
            return $true
        }
        Copy-Item $backup $Path -Force
        Remove-Item $backup
        Write-Host "restored $($Patch.File)"
        return $true
    }

    $data = [IO.File]::ReadAllBytes($Path)
    $hash = Get-Sha256 $data
    if ($hash -eq $Patch.Original) { Write-Host "skip     $($Patch.File) (not patched)"; return $true }
    $known = $hash -eq $Patch.Patched -or $Patch.Older -contains $hash

    # an unknown hash can still be a file patched with -Only, the original hash check decides
    foreach ($b in $Patch.Bytes) {
        for ($i = 0; $i -lt $b.Old.Count; $i++) {
            if ($known -or $data[$b.Offset + $i] -eq $b.New[$i]) { $data[$b.Offset + $i] = [byte]$b.Old[$i] }
        }
    }
    if ((Get-Sha256 $data) -ne $Patch.Original) {
        if (-not $known) {
            Write-Host "skip     $($Patch.File) (no backup, unknown version)"
            return $true
        }
        Write-Host "error    $($Patch.File): reverted file hash mismatch, nothing written"
        return $false
    }

    [IO.File]::WriteAllBytes($Path, $data)
    Write-Host "restored $($Patch.File) (no backup, patch bytes reverted)"
    return $true
}

if ($Only -and $Restore) {
    Write-Host "-Only can't be combined with -Restore, restore always reverts the whole file"
    exit 1
}

$game = Find-GameDir $GameDir
if (-not $game) {
    Write-Host "no scripts folder with .asi files found there"
    exit 1
}
Write-Host "game folder: $game"

# patching a loaded asi fails or gets overwritten, so the game has to be closed
$running = Get-Process -ErrorAction SilentlyContinue | Where-Object {
    $_.Path -and $_.Path.StartsWith("$game\", [StringComparison]::OrdinalIgnoreCase)
}
if ($running) {
    Write-Host "the game is running, close it first (check task manager if it hangs on exit)"
    exit 1
}

$failed = $false
foreach ($p in $patches) {
    $path = Join-Path $game "scripts\$($p.File)"
    if (-not (Test-Path $path)) { Write-Host "skip     $($p.File) (not installed)"; continue }
    $ok = if ($Restore) { Invoke-Restore $p $path } elseif ($Only) { Invoke-PatchOnly $p $path $Only } else { Invoke-Patch $p $path }
    if (-not $ok) { $failed = $true }
}

if ($failed) { exit 1 }
exit 0
