#!/bin/sh
# Re-paste the last dictation by typing it with wtype, not via the clipboard.
WTYPE=/home/ia/.local/bin/wtype
WLPASTE=/usr/bin/wl-paste

text=$("$WLPASTE" 2>/dev/null) || exit 0
[ -n "$text" ] || exit 0

printf '%s' "$text" | tr '\n' ' ' | "$WTYPE" -
