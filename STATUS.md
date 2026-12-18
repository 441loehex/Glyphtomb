# Development status

Updated: 2026-12-18

## Current build

- Project: Godot 4.7.2 stable, Compatibility renderer, GDScript, one custom-drawn `Node2D` glyph grid.
- Local revision: see `git rev-parse HEAD` after committing.
- State: early playable alpha vertical slice. Not a complete game and not ready to describe as stable.
- Verified on this Cloud Linux environment: project parses, the headless scene starts, 58 game-logic assertions pass, and a live desktop run showed the title, generated hamlet, player movement, an NPC interaction, and pause overlay.
- Windows status: GitHub Actions has repeatedly passed the project checks but Godot's export command returned without creating `build/windows/Glyphtomb.exe`. Latest observed run: [50308168600](https://github.com/441loehex/Glyphtomb/actions/runs/50308168600). No Windows executable, installer, portable package, or GitHub prerelease has been produced.
- Not verified: Windows install/upgrade/uninstall, offline play on Windows, i7-1065G7 performance, long-session stability, or a public release asset.

## Implemented systems

- Glyph-only title, map, sidebar, menu overlays, log, inventory, atlas, journal, and help in a single bundled DejaVu Sans Mono face and one screen-cell grid.
- Seeded six-biome surface palette; a small hamlet, road links, landmarks, residents, two underground floors, cache, limited enemy pursuit, simple turn combat, and two bell resolutions with a small local consequence.
- Discrete world-action clock, pause/menu time freeze, diagonal corner blocking, symmetric shadowcasting, remembered static glyphs, known-safe click travel with a nearby-hostile interrupt, fixed-seed testing, and settings kept apart from run state.
- Versioned typed binary saves with SHA-256 integrity check, temporary write and backup recovery; death replaces the run with an ended-life record.
- Tests for map dimensions, FOV symmetry and wall occlusion, turn freeze, movement corners, 20 seeded starts, seed repeatability, dungeon link persistence, saves, and death.

## Major gaps against the master prompt

The current maps are small and generated from six palette regions, but the history, settlements, quests, NPC simulation, and distant-world generation are shallow. The game has one short mystery, very few enemies and objects, no complete inventory/equipment rules, no substantial faction/economy model, no reusable interaction registry, no extensive crafting or spell system, and no mature streaming or broad exploration loop. The candidate glyph audit has 1,608 accepted codepoints and 1,559 distinct Pillow masks, but role assignment, exact Godot mask reconstruction, Windows behavior, and visual recognition study remain incomplete. The grid renderer redraws the entire visible buffer and has no benchmark proving target-hardware performance. Only one visual capture has been reviewed.

The Windows packaging scripts and workflow are checked in, but the workflow is currently blocked because export creates no executable. An action run is not evidence that a package installs correctly on a clean Windows machine. This alpha remains unreleased until that export issue, the installation flows, and the missing game requirements are materially addressed and tested.

## Next concrete work

1. Assign semantic roles to audited glyphs and test mask reconstruction in the Godot renderer.
2. Diagnose why Godot exits the Windows export command without creating the requested executable in GitHub Actions.
3. Add fixture-driven world topology and quest reachability tests; correct remaining soft-locks.
4. Expand persistence/visibility tests and the generated world systems; review fresh game captures at native 720p and 1080p.
5. Test Windows installer/portable release on a clean ordinary-user Windows host before considering a stable tag.
