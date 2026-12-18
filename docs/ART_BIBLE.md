# Art bible

## Visual intent

The game should feel like an old hand-colored field map: deep ink grounds, quiet mineral colors, small warm points of attention, and glyph textures that distinguish place before fine detail. The surface uses six restrained regional palettes. The tomb uses muted sandstone and violet; the deeper salt archive uses blue-green crystal and colder backgrounds. These are original color choices and procedural glyph compositions.

## Glyph contract

Every game-visible cell uses one character from the bundled DejaVu Sans Mono face at one face size and baseline. The cell has a flat foreground and background RGB color. Game world, menus, help, title, and journal share that grid; the OS window chrome and independently built installer are outside it. No sprites, emoji, or runtime font fallback are intentionally used. Actual mask reconstruction and all-cmap coverage checks remain pending.

## Shape language in the slice

- `@`: the traveler; bright and distinct from place detail.
- `R`, `F`, `P`, `S`, `A`: residents and travelers.
- `Y`, `♧`, `♣`: tree canopy and reed forms.
- `~`: blocking deep water; `·`, `,`, `'`, `˙`, `∗`: open ground and regional texture.
- `╬`, `▦`, `▤`, `⌂`: house walls, roof, doorway, and ruin marks.
- `⌄`, `⌃`: stairs; `▣`: an old niche; `†`, `v`, `χ`, `Ж`: threats.

The map uses no text label as a substitute for an entity shape. Name and action context appear in the sidebar, journal, and interaction feedback. The glyphs have not all been audited for equivalent appearance across Windows fonts because only the included face is intended to render the game.

## Review criteria

At normal window size, the player should be the first focus, paths and blocking shapes should read quickly, and one local point of interest should stand out. At grayscale and contrast settings, collision-relevant shapes must remain distinguishable. The current screenshot is a first live review, not a complete art pass. Materials are not yet all independently recognizable in equal light.
