# Architecture

The project is intentionally small at this stage.

- `project.godot`: Godot 4.7.2, 2D Compatibility renderer, 1280×720 starting viewport.
- `src/game.gd`: action clock, generated data, FOV, movement/combat, interactions, overlays, cell buffer construction, and persistence.
- `game.tscn`: one `Node2D`; all game content is drawn by the glyph renderer, not Godot Controls or sprite assets.
- `content/fonts/DejaVuSansMono.ttf`: the sole text and world face. Its license notice is adjacent.
- `tests/test_runner.gd`: headless regression checks for the currently implemented systems.
- `scripts/`: Windows bootstrap, project test, export, and packaging commands.

Each display buffer position contains one Unicode string glyph and a foreground/background color. A complete window grid is initialized per redraw; world information is then composed into that buffer. This is simple and auditable for the small visible region, but it does not yet implement dirty chunk caching, glyph atlases, or a performance budget. The present implementation redraws a small complete buffer on each state change. World generation uses integer arithmetic derived from a fixed seed and generator version. Presentation-only random streams are not implemented yet.

Persistence stores Godot typed Variants in a binary payload, wraps it with a SHA-256 digest, writes a temporary record, and retains a backup around replacement. The save includes the current area, surface area while underground, entities, remembered cells, player values, and journal. Settings use a separate `ConfigFile`.
