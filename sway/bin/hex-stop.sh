#!/bin/sh
# Stop Hex dictation and type the transcript into the focused app.
# Ghostty/opencode ignores Hex's Wayland clipboard paste, so use wtype
# (virtual keyboard) instead of relying on the clipboard.
HEX=/home/ia/.local/bin/hex
WTYPE=/home/ia/.local/bin/wtype
WLCOPY=/usr/bin/wl-copy

text=$($HEX dictation stop --print 2>/dev/null) || exit 0
[ -n "$text" ] || exit 0

# Keep the transcript available for the re-paste binding.
printf '%s' "$text" | "$WLCOPY"
# Newlines would submit chat inputs; type them as spaces.
printf '%s' "$text" | tr '\n' ' ' | "$WTYPE" -
