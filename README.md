<p align="center"><img src="docs/icon.png" width="128" alt="ScrollReverser icon"></p>

# ScrollReverser

A tiny macOS menu-bar app that reverses **mouse** scrolling while your **trackpad** keeps natural scrolling. You get both directions without toggling the system setting every time you switch devices.

## Features

Everything is in the menu-bar icon:

| Menu item | Default | What it does |
|---|---|---|
| **Mouse ▸ Reverse vertical scroll** | ✅ on | Wheel up/down goes the "classic" way |
| **Mouse ▸ Reverse horizontal scroll** | off | Tilt wheel / side-scroll reversed |
| **Trackpad ▸ Reverse vertical scroll** | off | Leave off to keep natural trackpad scrolling |
| **Launch at login** | ✅ on | Starts ScrollReverser when you log in |
| **Open Accessibility Settings…** | – | Opens System Settings ▸ Privacy & Security ▸ Accessibility directly |
| **Uninstall ScrollReverser…** | – | Reverts everything the app set up and moves it to the Trash |

- The menu-bar icon shows a ⚠︎ triangle when the app is missing permission.
- Settings take effect immediately and are kept across restarts.
- Requires macOS 13 Ventura or later. Universal build (Apple silicon + Intel).

## Install

1. Download `ScrollReverser.zip` from the [latest release](../../releases/latest), unzip it, and move **ScrollReverser.app** to **Applications**.
2. Open it. The app isn't notarized by Apple, so the first time macOS will block it:
   - open **System Settings ▸ Privacy & Security**, scroll down, and click **Open Anyway**, *or*
   - run this once in Terminal:
     ```bash
     xattr -dr com.apple.quarantine /Applications/ScrollReverser.app
     ```
3. **Grant permission.** On first launch ScrollReverser explains what it needs, then opens **System Settings ▸ Privacy & Security ▸ Accessibility**. Switch **ScrollReverser** on. It starts working right away with no restart. You can reopen that pane any time from the menu (**Open Accessibility Settings…**).

**Updating:** quit ScrollReverser, replace the app in Applications, then open it again. Each release is signed separately, so macOS treats the new version as a different app. ScrollReverser notices this, clears the old permission entry, and asks you to switch it on again.

### Why Accessibility?

Changing scroll events for other apps needs an *event tap*, and macOS only lets apps with Accessibility access create one. ScrollReverser reads nothing but scroll events. It doesn't log keystrokes, collect data or use the network.

## Uninstall

Use **Uninstall ScrollReverser…** in the menu. It:

1. stops the scroll reversal,
2. removes it from Login Items,
3. removes its Accessibility permission entry,
4. resets its preferences to defaults,
5. moves the app to the Trash.

ScrollReverser **never changes the macOS "Natural scrolling" setting**. Once it is gone, your mouse and trackpad behave exactly as System Settings says.

If you already dragged the app to the Trash, run the cleanup script from the project root:

```bash
./scripts/uninstall.sh
```

## How it works

ScrollReverser installs a session-level `CGEventTap` for scroll-wheel events. Each event is sorted by its source:

- **Trackpad** (and Magic Mouse) events always carry a gesture phase or a momentum phase.
- **Mouse wheel** events never do, even "smooth" free-spinning wheels.

For each axis you enabled, the line, fixed-point and pixel deltas are negated. Everything else passes through unchanged. If the Accessibility permission is revoked while the app runs, the tap shuts down at once so input never stalls.

> Note: the Magic Mouse has a touch surface, so it counts as a **trackpad**.

## Build from source

You need Xcode or just the Command Line Tools (`xcode-select --install`).

Run the unit tests:

```bash
./scripts/test.sh
```

Build `build/ScrollReverser.app` and `build/ScrollReverser.zip` (universal, ad-hoc signed):

```bash
./scripts/build-app.sh
```

To sign with your own Developer ID, set `SIGN_IDENTITY`:

```bash
SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" ./scripts/build-app.sh
```

Regenerate the app icon:

```bash
swift scripts/make-icon.swift
```

> When you rebuild an ad-hoc signed app, macOS treats it as a new app, and the old Accessibility entry stops matching. Remove the old entry in System Settings (or run `./scripts/uninstall.sh`), then grant permission again.

### Project layout

```
Sources/ScrollReverserCore/   pure, unit-tested logic (device classification, which axes to invert)
Sources/ScrollReverser/       the app: event tap, menu, permissions, login item, uninstall
Tests/                        Swift Testing unit tests
Resources/                    Info.plist, AppIcon.icns
scripts/                      build, test, icon and uninstall helpers
docs/                         README assets
```

## License

MIT. See [LICENSE](LICENSE).
