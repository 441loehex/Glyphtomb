# Technical decisions

## 2026-12-18 — Godot 4.7.2 and GDScript

Use the installed stable official Godot 4.7.2 engine, 2D Compatibility renderer, and GDScript. This follows the requested stack and avoids adding an engine dependency. The official release includes a Windows x64 editor and export templates. Exact official SHA-512 digests are recorded in the bootstrap script. The templates archive is about 1.28 GB, so the Windows CI download is large; it was not downloaded to this workspace.

## 2026-12-18 — One custom glyph grid

Use a single `Node2D` that composes one character, foreground, and background per cell. This keeps the current output inside the glyph constraint and makes the title, world, and menus share a renderer. The present implementation redraws a small complete buffer on each state change. A batched atlas or dirty chunks should wait for a benchmark demonstrating a need.

## 2026-12-18 — Typed save payload

Use a Godot Variant binary payload plus SHA-256 wrapper because JSON does not preserve Color and Vector2i values. Write temp, retain a backup until the new record is in place, and reject a corrupted digest. This protects basic integrity but does not stop someone from manually editing save files.

## 2026-12-18 — Early prerelease only

The user's prompt requests a complete RPG and an actual Windows release. The blank repository and available Linux host support an honest runnable slice and a Windows CI build recipe, not a completed full-scale game or verified Windows installer. Release only as an explicitly limited prerelease if CI produces genuine artifacts; never label this version stable.
