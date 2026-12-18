# World generation (alpha)

The surface is a bounded 112×80 area. Six region centers assign visual identities: Mosswood, Amber Fen, Red Vale, Frost March, Copper Downs, and Ash Heath. A seed/version/coordinate integer hash selects stable per-cell variation. Hand-placed hamlet, roads, residents, landmarks, and a hostile pair give the opening a navigable place and a short lead. Two small cave layouts use different color families and share stairs.

This is not yet a historical world simulator. Biome placement is six distance fields; the seed changes glyph and obstacle details, not a generated history, settlement graph, faction state, or quest dependency graph. The bounds are finite. The visible regions have not been comprehensively checked for reachability across 1,000 seeds. `tests/test_runner.gd` checks 20 seeded safe starts and repeated-seed equality.

Dungeon floor construction is deterministic for the run's seed and floor index. Stairs have reciprocal movement rules. The surface map and cast are held in memory while the traveler descends and are included in saves.
