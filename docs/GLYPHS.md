# Glyph font and audit

Font: DejaVu Sans Mono from the DejaVu Fonts project, bundled at `content/fonts/DejaVuSansMono.ttf`.

- File SHA-256: `54bf827eb99404e8f430c330ad30f063334f637eba0109b6a18d4f566a8e9dd8`
- License notice: `content/fonts/LICENSE-DejaVu.txt`
- Source URL: https://dejavu-fonts.github.io/
- Rendering in the running Godot build: one `FontFile`, size 16, one monospace cell grid.

`python3 scripts/glyph_audit.py` was run on 2026-12-18 with fontTools 4.61.1 and Pillow 13.0.0. It audited the requested neutral candidate ranges at the one size used in-game. The output under `docs/evidence/` records 1,608 accepted candidate codepoints and 1,559 distinct 16 px Pillow/FreeType masks in 10×21 px cells, with codepoint, glyph ID, advance, pixel bounds, density, centroid, four-neighbor connected components, rough ports, symmetry, reject counts, contact-sheet pages, and font hash. Role assignments remain zero. These are candidate masks, not 1,559 proven useful game motifs or 1,559 masks observed during play. Unicode roles, Windows/Godot per-frame mask reconstruction, OS fallback exclusion, and visual quality remain **not verified**; the count does not prove the art target. The renderer currently delegates glyph rasterization to Godot's font renderer and uses per-cell flat colors; it has not yet been validated against a binary pixel reconstruction of every frame.
