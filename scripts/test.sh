#!/usr/bin/env bash
# Runs the unit tests. With only the Command Line Tools installed (no Xcode),
# SwiftPM can't find the Swift Testing macro plugin on its own, so point at it.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

PLUGIN_DIR="$(xcode-select -p)/usr/lib/swift/host/plugins/testing"
if [[ -d "$PLUGIN_DIR" ]]; then
    swift test -Xswiftc -plugin-path -Xswiftc "$PLUGIN_DIR" "$@"
else
    swift test "$@"
fi
