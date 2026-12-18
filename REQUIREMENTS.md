# Master prompt traceability

Status: `PASS` means only the narrow feature described in the evidence column passed; `PARTIAL` means a limited implementation exists; `NOT RUN` means no honest verification was performed; `FAIL` means a known requirement does not currently pass.

| Area | Status | Evidence / remaining work |
| --- | --- | --- |
| Godot 4.7.2, 2D Compatibility project | PASS | `project.godot`; 4.7.2 editor parse and headless startup |
| Full-color Unicode glyph-only display | PARTIAL | UI and visible map cells use bundled monospace glyphs with per-cell foreground/background; complete per-frame pixel reconstruction, mask audit, fallback audit, and every UI state not verified |
| Font source and license | PARTIAL | Bundled DejaVu Sans Mono, license included, SHA-256 documented; full-cmap glyph metrics/contact-sheet audit pending |
| Top-down turn-based movement | PARTIAL | WASD/arrows, four diagonal keys, blocked-corner checks, valid action clock; only simple action costs and combat |
| Field of view and memory | PARTIAL | Eight-octant shadowcasting, visible walls, hidden cells, static remembered glyphs; aiming/lighting/secret leakage fixtures incomplete |
| Seeded surface and underground | PARTIAL | Six palette regions, one hamlet, two linked underground levels, seed reproducibility; no deep causal history or lazy infinite frontier |
| Exploration and world history | PARTIAL | A few visible residents/landmarks and a short bell mystery; no broad causal civilization model |
| Quest resolution and consequences | PARTIAL | Two choices and bridge or marks consequence; only one short authored quest, alternatives and post-story state are narrow |
| NPC society, trade, combat | PARTIAL | Nearby interactions, simple shop, turn combat and enemy intent; no full schedules, social simulation, or broad item balance |
| Save, resume, permanent death | PARTIAL | Typed binary payload, SHA-256, temporary file and backup, death marker; crash-injection and broader corruption campaign not run |
| Accessible display settings | PARTIAL | Persistent high-contrast toggle; no color-blind simulation suite, rebinding, true font-density presets, or reduced-flash setting |
| Windows executable export | FAIL | GitHub Actions validated Godot and passed all 58 game checks, but the export command returned without creating the requested executable; see [latest run](https://github.com/441loehex/Glyphtomb/actions/runs/50308168600) |
| Offline Windows installer and portable ZIP | NOT RUN | Build scripts and Inno Setup recipe exist; the export failure prevented either package from being produced |
| Windows install/upgrade/uninstall/offline test | NOT RUN | No clean Windows host available in this task |
| Performance and soak benchmarks | NOT RUN | No target Windows hardware or representative workload benchmark |
| Complete requested research and source/license review | PARTIAL | Selected primary sources and exact included font/tool license recorded in `docs/SOURCES.md`; broader references pending |
| GitHub prerelease | NOT RUN | Only mark complete after the Windows workflow creates assets and anonymous downloads are verified |

This table intentionally keeps the full master prompt as the acceptance target. A playable slice does not turn unimplemented rows into passes.
