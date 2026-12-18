# Design brief

## Identity

Glyphtomb is a silent, single-player dark-fantasy exploration roguelike. The protagonist is one traveler in a world whose bell, roads, and settlements predate them. The current slice follows a low-stakes lead: an old bell beneath the hill holds names shared across several communities. The player can return the names to the fen families or leave the bell with Rowan as a warning. Either choice leaves the current life open.

## Intended play rhythm

Notice a landmark or rumor, follow a safe known road, read the space, prepare for a visible threat, and decide whether to approach, fight, interact, or turn back. Exploration and the consequences of found knowledge should provide the reason to travel. Combat exists as an obstacle and carries a clear intent cue.

## Current slice

The title begins a random life, resumes a living local save, accepts an optional deterministic seed, changes a high-contrast setting, or exits. Surface travel begins in a hamlet. Rowan offers a rumor. A nearby standing stone identifies the names held by the bell. The hill stair leads to a burial passage and a second mineral-lit layer. The bell has two resolutions, and the world remains open afterward. The present code implements only this compact route and surrounding field.

## Rules

- Valid movement, waiting, successful interaction, and simple combat advance one world action.
- Menu, inspection overlays, journal, and title browsing do not advance the action clock.
- The field of view is geometry based. Remembered cells retain their last static glyph and are dimmed; hidden current entities are not drawn from memory.
- Movement and click travel do not cut blocked diagonal corners. Click travel uses remembered safe space and stops for nearby visible threats.
- A death writes an ended-life marker. There is no cross-life progression system.

## Out of scope for this alpha

Multiplayer, accounts, telemetry, mandatory network access, paid APIs, audio, mobile, and a first-person or isometric view are excluded. The promised deep history, large open world, extensive content, and multi-hour exploration remain future acceptance work, not claims about this build.
