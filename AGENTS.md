# Glyphtomb project notes

- This is a silent single-player top-down Unicode exploration roguelike, built with Godot 4.7.2 and GDScript.
- All in-game and player-facing text is English. Use the bundled DejaVu Sans Mono font and glyph-cell renderer; do not add image sprites or a second UI font.
- Keep simulation actions deterministic for a fixed seed. Menus and inspection do not advance world time. Store game saves under `user://` and retain the independent settings file.
- Run `godot4 --headless --path . --editor --quit` and `godot4 --headless --path . --quit-after 1800 --script tests/test_runner.gd` after gameplay changes. The test runner must exit nonzero on failure.
- See `STATUS.md` and `REQUIREMENTS.md` before expanding scope. Never report the alpha as satisfying the full master prompt.
