<p align="center"><img src="Assets/Hivebar.png" width="108" alt="Hivebar app icon"></p>
<h1 align="center">Hivebar</h1>
<p align="center">A native, open-source menu bar manager for macOS.</p>
<p align="center"><a href="README.zh-CN.md">简体中文</a> · <a href="https://github.com/ethan30lin/Hivebar/releases/tag/v0.1.0-beta.1">Download beta</a> · <a href="PRIVACY.md">Privacy</a> · <a href="https://github.com/ethan30lin/Hivebar/issues">Feedback</a></p>

![macOS CI](https://github.com/ethan30lin/Hivebar/actions/workflows/ci.yml/badge.svg)
![License: MIT](https://img.shields.io/badge/license-MIT-blue)

Keep everyday controls visible and tuck away the rest. Click **● ● ●** to reveal your hidden icons. When they are open the dots turn hollow. No Dock icon, account or third-party Swift packages.

![Illustrated example: click the three dots to reveal more menu bar items](Assets/reveal.gif)

*Illustration with sample icons. Actual menu items and available space depend on your Mac.*

## Install

**Public beta · Apple Silicon · macOS 14 deployment target.** Primarily tested on macOS 15.8.3. Other releases, including macOS 26 and later, are unverified. The interface follows the system language (English or Simplified Chinese).

> The downloadable beta is **ad-hoc signed**, not signed with an Apple Developer ID or notarized. Gatekeeper may block it. Do not disable system security or install a certificate. If you prefer to inspect the code, [build from source](#build-from-source).

1. Download **either** the DMG or the ZIP from [Releases](https://github.com/ethan30lin/Hivebar/releases/tag/v0.1.0-beta.1). Compare `shasum -a 256 <download>` with the matching line in `SHA256SUMS.txt`.
2. Quit other menu bar managers. Drag Hivebar to Applications from the DMG, or unzip and move the app there. Launch Hivebar from Finder or Spotlight.
3. Review [what Hivebar can access](PRIVACY.md). To manage icons, allow Hivebar in **System Settings → Privacy & Security → Accessibility**, then refresh Layout. Rebuilding or replacing an ad-hoc signed app may require renewed permission.

## Everyday controls

| Action | Result |
| --- | --- |
| Click the dots or press **⌃⌥H** | Toggle hidden items, inline or in a separate strip |
| Right-click the dots | Open Settings, search, show all or quit |
| Double-click empty space immediately left of the dots | Open a strip containing both hidden sections |
| Settings → Layout → Edit Layout | Drag before or after another icon, or right-click to change sections |
| Settings → General | Choose hover, strip mode, login and timer behavior |

**Shown** stays to the right of Hivebar. **Hidden** appears on normal reveal. **Always Hidden** stays out of normal reveal, but is available in Show All, search and the combined strip. This is visual organization, not a privacy boundary.

By default, items collapse after five seconds or two seconds after the pointer leaves the bar and strip, whichever comes first. Returning cancels the leave delay only. Editing suspends auto-hide.

### Shortcuts and automation

Change the shortcut in Settings. For Shortcuts or scripts, open `hivebar://toggle`, `hivebar://show`, `hivebar://hide-all`, `hivebar://show-all`, `hivebar://panel`, `hivebar://search` or `hivebar://settings`. For example:

```sh
open 'hivebar://toggle'
```

## Build from source

Install a Swift 6 toolchain and the macOS SDK (Xcode or compatible Command Line Tools). No Apple developer account is necessary. On an Apple Silicon Mac:

```sh
git clone https://github.com/ethan30lin/Hivebar.git
cd Hivebar
swift test
./build.sh
./install.sh
open /Applications/Hivebar.app
```

`./build.sh` creates `build/Hivebar.app`. For a local development identity you already own, set `SIGN_IDENTITY` to its name; the default is ad-hoc. To replace a previous installation, quit it first and run `./install.sh --replace`. `make release` tests and creates ARM64 packages in `dist/`. See [development notes](Docs/Development.md).

## Limitations

- macOS owns the actual menu bar order. Some system icons cannot be moved. The hiding technique depends on undocumented layout behavior and can change between OS versions.
- If a notch obstructs a source or destination, try a larger external display. Activate the settings window on that display first. After changing displays, refresh Layout and verify the actual menu bar.
- The strip shows app icons or symbols, not live screenshots. Some third-party menus may not respond to simulated clicks. Dynamic titles and apps exposing multiple items can affect matching.
- Avoid running multiple menu bar managers simultaneously. If the dots are hard to find, reopen Hivebar from Applications to reach Settings, or use `hivebar://settings`.

## Uninstall

Disable launch at login, quit Hivebar from its right-click menu, revoke Accessibility, then move the app to Trash. Optional local files are listed in [Privacy](PRIVACY.md). Previously rearranged icons may retain their macOS positions.

## Project

[Contributing](CONTRIBUTING.md) · [Test plan](Docs/Testing.md) · [Roadmap](ROADMAP.md) · [Changelog](CHANGELOG.md) · [Security](SECURITY.md) · [MIT license](LICENSE)

Hivebar is an independent project, inspired by the menu bar utilities community. It is not affiliated with Apple, Barbee or Ice.
