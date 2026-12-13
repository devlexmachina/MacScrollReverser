#!/usr/bin/env bash
# Reverts what ScrollReverser set up, for when the app was dragged to the Trash
# without using its own "Uninstall ScrollReverser…" menu item.
#   - quits the app if running
#   - removes its Accessibility permission entry
#   - removes its stored preferences
# The Login Item disappears by itself once the app is gone. The app never
# changes the macOS "Natural scrolling" setting, so there is nothing to restore.
set -uo pipefail

BUNDLE_ID="io.github.alexandru2882.ScrollReverser"

echo "Quitting ScrollReverser (if running)…"
osascript -e 'tell application id "'"$BUNDLE_ID"'" to quit' 2>/dev/null || true

echo "Resetting Accessibility permission…"
tccutil reset Accessibility "$BUNDLE_ID" || echo "  (could not reset — remove it in System Settings ▸ Privacy & Security ▸ Accessibility)"

echo "Removing preferences…"
defaults delete "$BUNDLE_ID" 2>/dev/null || echo "  (no preferences stored)"

echo "Done. If ScrollReverser.app is still in Applications, drag it to the Trash."
