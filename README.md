<p align="center"><img src="docs/icon.png" width="128" alt="ScrollReverser icon"></p>

# ScrollReverser

A tiny macOS menu-bar app that reverses **mouse** scrolling while your **trackpad** keeps natural scrolling. You get both directions without toggling the system setting every time you switch devices, and it needs **no privacy permissions**.

## Features

Everything is in the menu-bar icon:

| Menu item | Default | What it does |
|---|---|---|
| **Reverse mouse scrolling** | ✅ on | The wheel goes the "classic" way |
| **Reverse trackpad scrolling** | off | Leave off to keep natural trackpad scrolling |
| **Launch at login** | ✅ on | Starts ScrollReverser when you log in |
| **Uninstall ScrollReverser…** | – | Reverts everything the app set up and moves it to the Trash |

- Reversing applies to vertical and horizontal scrolling together.
- The menu-bar icon shows a ⚠︎ triangle if your macOS version isn't supported.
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

That's all: there is no permission to grant.

**Updating from 1.0:** quit ScrollReverser, replace the app in Applications, then open it again. Version 1.0 needed Accessibility access; this version doesn't, so you can remove ScrollReverser from that list in **System Settings ▸ Privacy & Security**.

## Uninstall

Use **Uninstall ScrollReverser…** in the menu. It:

1. stops the scroll reversal and puts your own scroll direction back,
2. removes it from Login Items,
3. resets its preferences to defaults,
4. removes the Accessibility entry left by version 1.0, if any,
5. moves the app to the Trash.

ScrollReverser **never changes your saved "Natural scrolling" setting**. When it quits, your mouse and trackpad behave exactly as System Settings says. If it is force-quit or crashes, the direction can stay flipped: open the app again, or toggle "Natural scrolling" in System Settings.

If you already dragged the app to the Trash, run the cleanup script from the project root:

```bash
./scripts/uninstall.sh
```

## How it works

macOS has a single scroll direction for all devices. ScrollReverser watches which device you are using and switches that direction to match:

- **Trackpad** (and Magic Mouse) movement is marked by macOS as coming from a touch surface, and its scrolling carries a gesture phase.
- **Mouse** movement and wheel scrolling have neither.

Moving the pointer is usually enough to switch before you scroll. If you go straight from one device to scrolling on the other without moving the pointer, the first bit of scrolling can go the old way.

Reversing scroll events directly would avoid that, but it requires Accessibility access, which macOS 27.3 presents as full control of your Mac and data. Watching mouse movement and scrolling needs no permission. ScrollReverser never sees keystrokes, collects no data and doesn't use the network.

The direction switch is the one System Settings uses, but Apple doesn't document it for apps, so a future macOS version could remove it. The menu tells you if that happens.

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

### Project layout

```
Sources/ScrollReverserCore/   pure, unit-tested logic (which device is in use, which direction it needs)
Sources/ScrollReverser/       the app: direction switching, menu, login item, uninstall
Tests/                        Swift Testing unit tests
Resources/                    Info.plist, AppIcon.icns
scripts/                      build, test, icon and uninstall helpers
docs/                         README assets
```

## License

MIT. See [LICENSE](LICENSE).
