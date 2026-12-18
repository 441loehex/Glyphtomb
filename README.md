# Glyphtomb

**Glyphtomb** is an early playable, silent exploration roguelike made from full-color Unicode glyph cells. Walk the old road, meet a few residents, and descend below the roots to find a bell whose history belongs to several communities.

> **Early prerelease:** This build is a playable vertical slice. It does not complete the full open-world RPG described in the master prompt. See [current status](STATUS.md) for what works and what remains.

## Play on Windows

When a Windows prerelease has finished building, download the real asset from [GitHub Releases](https://github.com/441loehex/Glyphtomb/releases). The installer is per-user and does not request administrator access. The portable ZIP needs no install. Both are unsigned; Windows SmartScreen may show a reputation notice. Verify the SHA-256 values in `SHA256SUMS.txt`.

There is no stable release yet. Do not use the `/releases/latest/download/` URL until a stable release is published.

## Controls

| Input | Action |
| --- | --- |
| WASD or arrow keys | Move one tile; valid moves use one world action |
| Q, C, Z, X | Move diagonally; blocked corners cannot be cut |
| E | Inspect, speak, interact, open a door, or use a stair |
| Space or `.` | Wait one world action |
| I | Open the pack without advancing time |
| M | Open the discovered atlas without advancing time |
| J | Open this life's journal |
| `?` | Show controls and a short field guide |
| Esc | Pause; the open pause page freezes the world |
| F5 | Save the current living run |
| F6 | Return the view to the player |
| Left click | Walk over a known safe route; nearby threats interrupt travel |

Begin a new life from the title screen. A different seed changes terrain and small details. The fixed-seed option is for reproducible testing. Death ends that life; the title screen cannot continue a dead save. Settings are separate from run data.

## Build and test

The checked-in project targets Godot 4.7.2 stable. Open `project.godot` in Godot 4.7.2 or run:

```sh
godot4 --headless --path . --import
godot4 --headless --path . --editor --quit
godot4 --headless --path . --quit-after 1800 --script tests/test_runner.gd
```

On Windows, `scripts/bootstrap.ps1` downloads the official Godot 4.7.2 executable and matching export templates and verifies their official SHA-512 hashes. `scripts/build.ps1` runs tests and exports a Windows x64 executable. `scripts/package.ps1` builds the Inno Setup per-user installer, portable ZIP, and checksum file. See [Release notes](docs/RELEASE.md).

## Current evidence

The gameplay capture below is from the running game, not a mockup. It shows the hamlet after a conversation, with the pause page open.

![Glyphtomb gameplay with pause overlay](docs/evidence/vertical-slice-paused.png)

## Third-party notices and project status

The bundled font's copyright and license are in [`content/fonts/LICENSE-DejaVu.txt`](content/fonts/LICENSE-DejaVu.txt). Glyphtomb source code has no license grant yet. See [sources and licenses](docs/SOURCES.md), [design](docs/DESIGN.md), [art bible](docs/ART_BIBLE.md), and the [requirement traceability table](REQUIREMENTS.md).
