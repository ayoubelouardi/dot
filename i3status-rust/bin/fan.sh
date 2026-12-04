#!/usr/bin/env bash
# ThinkPad fan speed in RPM (empty when thinkpad_acpi is unavailable).
fan="/proc/acpi/ibm/fan"
[[ -r "$fan" ]] && awk '/^speed:/ {print $2}' "$fan"
