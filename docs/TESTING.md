# Testing

## Local Linux checks performed

Godot: 4.7.2 stable official build.

```sh
godot4 --headless --path . --import
godot4 --headless --path . --editor --quit
godot4 --headless --path . --quit-after 1800 --script tests/test_runner.gd
```

Latest result: **58 assertions passed**, exit code 0. Coverage includes initial state, map size, starting visibility, open-field FOV symmetry, occluding wall behavior, paused menu clock, valid action clock, diagonal corner blocking, same-seed terrain/entities, different-seed terrain, 20 safe starts, two underground floors and return persistence, typed save/load restoration, checksum backup recovery, a two-choice mystery resolution, a lasting bridge consequence, and permanent-death refusal to continue. The font audit also accepted 1,608 mapped candidates and found 1,559 distinct masks in its 16 px Pillow/FreeType raster pass; none are yet assigned a semantic role.

The main scene also started in the shared Linux desktop. The title, new-life route, live hamlet, movement, Rowan interaction/help, and pause page were visually inspected. A genuine capture is stored in `docs/evidence/vertical-slice-paused.png`.

## Not covered

The suite is not the master prompt's 1,000 fast maps / 100 detailed maps / 20 full end-to-end seeds campaign. It does not test the entire quest on two solutions, attack LOS, every wall permutation, target leaks, alt-tab recovery, long-running memory, corrupt-save crash injection, grayscale interpretation, real user onboarding, or visual output reconstruction. Windows CI passed the suite but failed to produce its requested executable during export; no Windows installer result is available. Do not treat a headless pass as a visual or Windows installation pass.
