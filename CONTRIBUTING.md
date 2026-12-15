# Contributing

Use macOS with a Swift 6 toolchain and the macOS SDK. Run `swift test` and `./build.sh` before sending a focused pull request. Describe what changed, how you verified it and any relevant macOS or display constraints. Include a test for logic changes and both English and Simplified Chinese strings for UI changes. Keep screenshots free of personal data.

The app uses AppKit for status items and panels, SwiftUI for settings, and `HivebarCore` for scanning, geometry, configuration and input. Prefer small changes that can be verified without granting new privileges. Never add a certificate, signing key, developer profile, actual user configuration or build output. Do not copy code or assets without appropriate rights and attribution.

For changes to menu bar behavior, follow [the manual checklist](Docs/Testing.md). Please use the [security policy](SECURITY.md) for sensitive reports. By contributing you agree that your contributions may be distributed under the MIT license. Be respectful and constructive.
