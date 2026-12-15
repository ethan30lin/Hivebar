# Development

SwiftPM tools version 6.0, Swift 5 language mode, deployment target macOS 14. Use a macOS runner. The initial distribution target is Apple Silicon.

- `swift test`: logic tests. No live drag or permission prompt is necessary.
- `make debug` / `make build`: assemble a debug/release app. Launch via `open build/Hivebar.app` rather than running the bare executable so permissions belong to the app. Keep one copy running at a time.
- `make icon`: regenerate `Support/AppIcon.icns` using AppKit and `iconutil`.
- `make release`: run tests, package the ARM64 build as a ZIP and DMG, verify the disk image and compute SHA-256 checksums. Beta packaging always uses an ad-hoc signature. It never imports keys or changes trust settings.
- `INSTALL_DIR="$HOME/Applications" ./install.sh`: install to an existing user-writable directory. The script refuses to overwrite an unrelated app. `--replace` allows updating a stopped Hivebar installation.

## Architecture

`HivebarApp` runs an AppKit accessory application. Its status item owns the menu, while SwiftUI drives Settings and the secondary panel. `HivebarCore` reads Accessibility menu extras and correlates them with WindowServer metadata by process, row and location. Two status items change length to shift items offscreen. The layout engine ignores stale scans after visibility changes. A move is checked against a fresh scan rather than assumed successful. See [testing](Testing.md) for limitations. Dynamic system UI is not a stable public contract.

`AXProbe` is a separate developer CLI, not packaged in Hivebar. Its output may contain sensitive metadata; do not attach it unredacted to issues. Avoid running the push test during screen sharing. Release builds do not write activity logs to a user file.

## Publishing a beta

Update `HivebarVersion`, `CFBundleShortVersionString` and `CFBundleVersion` in `Support/Info.plist`, the changelog, release notes and download links. Tag the reviewed main commit with `v` plus `HivebarVersion`. The optional manual release workflow requires that exact tag at main HEAD and creates a draft prerelease only. Inspect the packaged files and download integrity before publishing. Do not advertise ad-hoc signatures as notarized or verified publisher identities.
