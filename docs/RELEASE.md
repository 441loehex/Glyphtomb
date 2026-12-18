# Release process

## Prerelease build

The Windows workflow uses the official Godot 4.7.2 executable and matching template archive. `scripts/bootstrap.ps1` checks both vendor-provided SHA-512 values. `scripts/build.ps1` validates the project and runs the test suite before exporting an embedded-PCK Windows x64 executable. `scripts/package.ps1` creates an Inno Setup 6 per-user installer, a portable ZIP, and `SHA256SUMS.txt`.

Pushing `work` or `main` runs the Windows build and retains packages as a short-lived workflow artifact. The current workflow is blocked: Godot's export command returns without creating the requested executable, even though project checks pass. The latest run is [50308168600](https://github.com/441loehex/Glyphtomb/actions/runs/50308168600). No release tag has been published. Once export works, manually dispatch `Windows build and release`, enter a `v*` tag such as `v0.1.0-alpha.1`, and let the dependent publish job create a GitHub **prerelease** from the exact successful build commit. The generated release notes disclose the incomplete feature scope and unsigned status. A release must not be reported until the workflow is green, the release exists, assets are present, checksums verify, and anonymous downloads have been checked. Installer/uninstaller flows still require separate Windows verification.

## Stable release gate

Do not call the current prototype stable. Before a stable release, materially implement the full game loop, expand procedural history/content, complete accessibility and persistence coverage, review visual captures in all key regions and UI states, benchmark a representative target Windows machine, build and test installation/upgrade/uninstall/offline behavior, and independently verify release downloads and checksums.
