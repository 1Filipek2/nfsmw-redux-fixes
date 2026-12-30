# nfsmw-redux-fixes

Byte patches for three mods in the Need for Speed Most Wanted (2005) Redux V3 modpack that waste CPU time. More FPS and steadier frame times, the game looks the same.

> **Known issue in v1.2.0:** with dgVoodoo the game can freeze for a long time while textures load. This affects Redux V3.04, which ships with it, and V3.03 with the "AMD FIX" installed. Use [v1.1.0](https://github.com/1Filipek2/nfsmw-redux-fixes/releases/tag/v1.1.0) there until this is fixed.

## Results

| | v1.1.0 | v1.2.0 | Change |
|---|---|---|---|
| Average FPS | 102.0 | **118.0** | +16% |
| 1% low FPS | 62.0 | **72.6** | +17% |
| 99th percentile frame time | 14.7 ms | **12.5 ms** | -15% |
| CPU time per frame | 9.4 ms | **8.0 ms** | -15% |

- i5-11300H, RTX 3060 Laptop, 1080p at 144 Hz, same sprint race, average of 3 runs per version, PresentMon
- Redux V3 without any patches ran at 20-40 FPS in races on the same laptop, read from the in-game counter
- Every run and the conditions are in [TECHNICAL.md](TECHNICAL.md#measurements)

## What gets fixed

The GPU mostly waits, the CPU is the bottleneck.

| Mod | Problem | Patch | Since |
|---|---|---|---|
| `NFSMWGraphics.asi` | Hotkey thread never sleeps, one core at 100% | Sleeps 10 ms between checks | v1.0.0 |
| `NextGenGraphics.MostWanted.asi` | Worker thread never sleeps, another core at 100% | Sleeps 1 ms when idle | v1.0.0 |
| `MW360Tweaks.asi` | Tries to load 4 missing PNG files every frame, about a third of the main thread | Load skipped, they never loaded anyway | v1.0.0 |
| `NextGenGraphics.MostWanted.asi` | Walks every material of every model each frame, about 8% of the main thread | Runs every 8th frame | v1.1.0 |
| `NextGenGraphics.MostWanted.asi` | Direct3D takes a lock on every call, about 11% of the main thread | Textures are decoded on a separate device, no lock needed | v1.2.0 |
| `NextGenGraphics.MostWanted.asi` | Searches texture parameters by name on every texture change | Reads them from the table the game already has | v1.2.0 |

## Usage

Needs Redux V3 (v3.03) and Windows 10 or 11.

1. Close the game
2. Run `patch.bat`, it asks for the game folder (the one that contains `scripts`) if it can't find it
3. To undo everything, run `restore.bat`

```
patch.bat -GameDir "D:\Games\NFSMW"
```

```
game folder: D:\Games\NFSMW
patched  NFSMWGraphics.asi (hotkey thread Sleep(0) -> Sleep(10))
patched  NextGenGraphics.MostWanted.asi (worker thread sleeps 1 ms when idle, material fixup every 8th frame, no texture parameter lookups, no device lock)
patched  MW360Tweaks.asi (no more per-frame loading of missing png textures)
```

- Updating from v1.0.0 or v1.1.0: just run the new `patch.bat`
- Only files with a known SHA-256 are touched, anything else is skipped
- The original of each patched file is kept next to it as `.orig`
- If the patcher says the game is running after you closed it, the process hangs, end `speed.exe` in Task Manager

## Recommended settings

Not changed by the patcher.

- `scripts\NFSMostWanted.WidescreenFix.ini`
  - `SimRate = -1` instead of `60`: 84 to 146 FPS on a 144 Hz display, measured with v1.0.0, gameplay speed unchanged
  - `WindowedMode = 0`: a frame reaches the display in 3.7 ms instead of 8.9 ms
- `SAVE\NFS Most Wanted\Settings.ini`, edit it with the game closed
  - `g_CarEnvironmentMapEnable= 1` and `g_RoadReflectionEnable= 2`: slightly simpler reflections, frames over 33 ms went from 237 to 0 in a 2 min race
- DXVK made it worse with this modpack

## More

- [TECHNICAL.md](TECHNICAL.md): measurements, offsets, disassembly, hashes
- [bench/README.md](bench/README.md): how to measure it yourself

The mods belong to their authors, this only patches performance bugs in them.
