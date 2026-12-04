#!/usr/bin/env bash
# Concise Bluetooth state for the status bar.
command -v bluetoothctl >/dev/null 2>&1 || exit 0

if bluetoothctl show 2>/dev/null | grep -q 'Powered: yes'; then
  dev="$(bluetoothctl devices Connected 2>/dev/null | head -n1 | sed -E 's/^Device [0-9A-Fa-f:]+ //')"
  if [[ -n "$dev" ]]; then
    (( ${#dev} > 12 )) && dev="${dev:0:11}…"
    printf 'BT %s\n' "$dev"
  else
    printf 'BT on\n'
  fi
else
  printf 'BT off\n'
fi
