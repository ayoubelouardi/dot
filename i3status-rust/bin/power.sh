#!/usr/bin/env bash
# Power draw in watts: RAPL (from rapl-power.service), then UPower, then a
# CPU-load estimate. Prints nothing if no source is available.
set -uo pipefail

if [[ -r /tmp/sway-power ]]; then
  read -r ts rest < /tmp/sway-power || true
  now=$(date +%s)
  if [[ "$ts" =~ ^[0-9]+$ ]] && (( now - ts < 10 )); then
    for kv in $rest; do
      case "$kv" in
        psys=*) printf '%sW\n' "${kv#psys=}"; exit 0 ;;
      esac
    done
    for kv in $rest; do
      case "$kv" in
        package=*) printf '%sW\n' "${kv#package=}"; exit 0 ;;
      esac
    done
  fi
fi

if command -v upower >/dev/null 2>&1; then
  total=0
  found=false
  while IFS= read -r dev; do
    info="$(upower --show-info "$dev" 2>/dev/null || true)"
    state="$(awk -F': *' '/state/ {print $2}' <<<"$info" | head -n1)"
    rate="$(awk -F': *' '/energy-rate/ {gsub(/,/,".",$2); print $2}' <<<"$info" | head -n1)"
    if [[ "$state" == "discharging" && -n "$rate" ]]; then
      total="$(awk -v t="$total" -v r="$rate" 'BEGIN { printf "%.1f", t + r }')"
      found=true
    fi
  done < <(upower --enumerate 2>/dev/null | grep -E 'battery' || true)
  $found && { printf '%sW\n' "$total"; exit 0; }
fi

load="$(awk '{print $1}' /proc/loadavg)"
cores="$(nproc)"
awk -v l="$load" -v c="$cores" 'BEGIN { if (c > 0) printf "%.1fW\n", (l / c) * 15 }'
