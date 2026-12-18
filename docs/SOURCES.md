# Sources, licenses, and design adaptation

Research checked on 2026-12-18. Sources inform high-level design only. No protected maps, code, prose, UI, characters, or game assets are copied. The project is not a full survey of every research source named in the master prompt.

| Source | License / rights checked | Idea considered | Glyphtomb use |
| --- | --- | --- | --- |
| [Caves of Qud press kit](https://cavesofqud.com/press-kit/) | Commercial game materials; not licensed for reuse by this project | Procedural histories can make geography and lore feel related | A bell story names more than one village. The current history is hand authored and shallow. No Qud assets/text are used. |
| [Brogue Community Edition source](https://github.com/tmewett/BrogueCE) and [license at pinned revision](https://github.com/tmewett/BrogueCE/blob/1ba4240b7a928ddf0ffb772717bf1d433cd63804/LICENSE.txt) | The repository is AGPL-3.0 at the inspected repository; no Brogue code/assets are included | Restrained color, readable terrain, explicit tactical glyphs | Glyphtomb uses its own palette, generator, and code. No Brogue map or glyph art is copied. |
| [Cogmind: ASCII Art](https://www.gridsagegames.com/blog/2014/03/ascii-art/) | Copyright remains with Grid Sage Games; viewed for design discussion only | Glyphs can be deliberately composed as art rather than used as a fallback display | Hand-authored glyph roles and multi-cell compositions are a future direction. No Cogmind art or font is included. |
| [Cogmind: Font Creation](https://www.gridsagegames.com/blog/2014/09/font-creation/) | Copyright remains with Grid Sage Games; viewed for design discussion only | Font cell dimensions and consistent glyph metrics affect composition | Glyphtomb measures a bundled monospace font before drawing. The font itself is DejaVu, not Cogmind's. |
| [Godot custom drawing in 2D](https://docs.godotengine.org/en/stable/tutorials/2d/custom_drawing_in_2d.html) and [Godot 4.7.2 release](https://github.com/godotengine/godot/releases/tag/4.7.2-stable) | Godot engine is MIT-licensed; see official repository license. The pinned Windows executable and export templates have official SHA-512 values in `scripts/bootstrap.ps1`. | Use a mature 2D canvas and pinned export toolchain | Godot 4.7.2 Compatibility renderer and `CanvasItem` glyph drawing. Windows export not yet run here. |
| [DejaVu Fonts project](https://dejavu-fonts.github.io/) | Included copyright notice describes the Bitstream Vera font license and public-domain DejaVu changes. See bundled notice verbatim. | Broad, redistributable Unicode coverage with a monospace face | Bundle an unmodified DejaVu Sans Mono TTF. SHA-256 is listed in `docs/GLYPHS.md`. |

## License boundaries

The DejaVu font's complete notice travels with the game in `content/fonts/LICENSE-DejaVu.txt`. Godot is MIT-licensed; it is not redistributed as a separate engine binary in the Windows export. The game source has no project license selected, so this repository does not grant a new source-code license. No Authenticode signing key is available in this environment; Windows build artifacts will be unsigned and labeled that way.
