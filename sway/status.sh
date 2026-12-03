#!/usr/bin/env bash
set -uo pipefail

# Muted box-drawing separator: matches swaybar's #444444 separator color and
# stays one character wide while being easier to scan than a bare pipe.
SEP="<span foreground='#444444'>│</span>"
MAX_SSID_LEN=12
is_num() { [[ "$1" =~ ^[0-9]+$ ]]; }
has_cmd() { command -v "$1" &>/dev/null; }

main() {
has_internet=false
ip route show default &>/dev/null && has_internet=true

# clock
clock="<span foreground='#888888'>$(date "+%a %d/%m %H:%M")</span>"

# battery
battery_sum=0
battery_count=0
any_charging=false
any_low=false
battery_devices=""

if has_cmd upower; then
  battery_devices="$(upower --enumerate 2>/dev/null | grep -E 'battery' || true)"
  if [[ -n "$battery_devices" ]]; then
    while IFS= read -r dev; do
      info="$(upower --show-info "$dev" 2>/dev/null || true)"
      [[ -z "$info" ]] && continue
      percent="$(awk -F': *' '/percentage/ {gsub(/%/,"",$2); print $2}' <<<"$info" | head -n1)"
      state="$(awk -F': *' '/state/ {print $2}' <<<"$info" | head -n1)"

      if [[ -n "$percent" ]]; then
        battery_sum=$((battery_sum + percent))
        battery_count=$((battery_count + 1))
        (( percent <= 15 )) && any_low=true
      fi
      [[ "$state" == "charging" ]] && any_charging=true
    done <<< "$battery_devices"
  fi
fi

battery_part=""
if (( battery_count > 0 )); then
  battery_val="$((battery_sum / battery_count))%"
  if $any_low; then
    battery_val="<span foreground='#ff5555'>${battery_val}</span>"
  elif $any_charging; then
    battery_val="<span foreground='#50fa7b'>${battery_val}</span> ⚡"
  fi
  battery_part="B ${battery_val}"
fi

# cpu: load %, temp, frequency, fan
cores="$(nproc)"
load="$(uptime | awk -F'load average:' '{print $2}' | awk '{print $1}' | tr -d ',')"
cpu_usage="$(awk -v l="$load" -v c="$cores" 'BEGIN{ if(c>0) printf "%.0f%%", (l/c)*100; else print "N/A" }')"

cpu_temp="N/A"
cpu_zone="$(grep -lE '^x86_pkg_temp$' /sys/class/thermal/thermal_zone*/type 2>/dev/null | head -n1 || true)"
if [[ -z "$cpu_zone" ]]; then
  cpu_zone="$(ls -1 /sys/class/thermal/thermal_zone*/temp 2>/dev/null | head -n1 || true)"
  cpu_dir="$(dirname "${cpu_zone:-/sys/class/thermal/thermal_zone0/temp}")"
else
  cpu_dir="$(dirname "$cpu_zone")"
fi
if [[ -r "$cpu_dir/temp" ]]; then
  cpu_temp="$(awk '{printf "%.0f°", $1/1000}' "$cpu_dir/temp")"
fi

cpu_freq=""
freq_file="/sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq"
[[ -r "$freq_file" ]] && cpu_freq="$(awk '{printf "%.1fG", $1/1000000}' "$freq_file")"

fan_rpm=""
fan_file="/proc/acpi/ibm/fan"
if [[ -r "$fan_file" ]]; then
  fan_rpm="$(awk '/^speed:/ {print $2}' "$fan_file")"
  [[ -n "$fan_rpm" ]] && fan_rpm=" 🌀${fan_rpm}"
fi

cpu_part="C ${cpu_usage} ${cpu_temp} ${cpu_freq}${fan_rpm}"

# memory / disk (drop the "i" from GiB to save width)
mem_used="$(free -h | awk '/Mem:/ {print $3 "/" $2}')"
mem_used="${mem_used//Gi/G}"
storage_used="$(df -h / | awk 'NR==2 {print $3 "/" $2}')"

# network + throughput
net_str="❌"
if has_cmd nmcli; then
  ssid="$(nmcli -t -f active,ssid dev wifi 2>/dev/null | awk -F: '$1=="yes"{sub(/[[:space:]]+$/, "", $2); print $2; exit}')"
  if [[ -n "${ssid}" ]]; then
    net_str="${ssid:0:MAX_SSID_LEN}"
    net_str="${net_str%"${net_str##*[![:space:]]}"}"
  elif nmcli -t -f TYPE,STATE dev status 2>/dev/null | grep -q '^ethernet:connected$'; then
    net_str="eth"
  fi
fi

net_speed_str=""
net_iface="$(ip -o route get 1 2>/dev/null | awk '{print $5; exit}')"
if [[ -n "$net_iface" ]]; then
  rx_path="/sys/class/net/$net_iface/statistics/rx_bytes"
  tx_path="/sys/class/net/$net_iface/statistics/tx_bytes"
  if [[ -r "$rx_path" && -r "$tx_path" ]]; then
    rx_now=$(cat "$rx_path" 2>/dev/null || echo 0)
    tx_now=$(cat "$tx_path" 2>/dev/null || echo 0)
    now=$(date +%s)
    state_file="/tmp/sway-net-state"
    if [[ -r "$state_file" ]]; then
      read prev_ts prev_rx prev_tx < "$state_file" || true
      if is_num "$prev_ts" && is_num "$prev_rx" && is_num "$prev_tx"; then
        elapsed=$(( now - prev_ts ))
        if (( elapsed > 0 )) && (( rx_now >= prev_rx )) && (( tx_now >= prev_tx )); then
          rx_bps=$(( (rx_now - prev_rx) / elapsed ))
          tx_bps=$(( (tx_now - prev_tx) / elapsed ))
          read rx_fmt tx_fmt <<< $(awk -v r="$rx_bps" -v t="$tx_bps" '
            function f(b) { if(b>1073741824) return sprintf("%.1fG", b/1073741824); else if(b>1048576) return sprintf("%.1fM", b/1048576); else if(b>1024) return sprintf("%.0fK", b/1024); else return sprintf("%dB", b) }
            BEGIN { print f(r), f(t) }') || true
          net_speed_str="$(printf "↓%s ↑%s" "$rx_fmt" "$tx_fmt")"
        fi
      fi
    fi
    echo "$now $rx_now $tx_now" > "$state_file"
  fi
fi

net_part="N ${net_str}"
[[ -n "$net_speed_str" ]] && net_part+=" ${net_speed_str}"

# bluetooth
bt_part=""
if has_cmd bluetoothctl; then
  if bluetoothctl show 2>/dev/null | grep -q "Powered: yes"; then
    bt_dev="$(bluetoothctl devices Connected 2>/dev/null | head -n1 | sed -E 's/^Device [0-9A-Fa-f:]+ //')"
    if [[ -n "$bt_dev" ]]; then
      (( ${#bt_dev} > 12 )) && bt_dev="${bt_dev:0:11}…"
      bt_part="<span foreground='#50fa7b'>BT ${bt_dev}</span>"
    else
      bt_part="<span foreground='#888888'>BT on</span>"
    fi
  else
    bt_part="<span foreground='#ff5555'>BT off</span>"
  fi
fi

# power draw
power_str=""

if [[ -r /tmp/sway-power ]]; then
  read ts rest < /tmp/sway-power || true
  now=$(date +%s)
  if is_num "$ts" && (( now - ts < 10 )); then
    for kv in $rest; do
      case "$kv" in
        psys=*) power_str="${kv#psys=}W"; break ;;
      esac
    done
    [[ -z "$power_str" ]] && for kv in $rest; do
      case "$kv" in
        package=*) power_str="${kv#package=}W"; break ;;
      esac
    done
  fi
fi

if [[ -z "$power_str" && -n "$battery_devices" ]] && has_cmd upower; then
  total_rate=0
  any_discharging=false
  while IFS= read -r dev; do
    info="$(upower --show-info "$dev" 2>/dev/null || true)"
    state="$(awk -F': *' '/state/ {print $2}' <<<"$info" | head -n1)"
    rate="$(awk -F': *' '/energy-rate/ {gsub(/,/,".",$2); print $2}' <<<"$info" | head -n1)"
    if [[ "$state" == "discharging" && -n "$rate" ]]; then
      total_rate=$(awk -v t="$total_rate" -v r="$rate" 'BEGIN { printf "%.1f", t + r }')
      any_discharging=true
    fi
  done <<< "$battery_devices"
  $any_discharging && power_str="${total_rate}W"
fi

if [[ -z "$power_str" ]]; then
  load_pct=$(awk -v l="$load" -v c="$cores" 'BEGIN{ if(c>0) printf "%.2f", (l/c)*100; else print 0 }')
  est=$(awk -v l="$load_pct" -v t=15 'BEGIN{ printf "%.1f", (l/100) * t }')
  [[ "$est" != "0.0" ]] && power_str="${est}W"
fi

[[ -n "$power_str" ]] && power_str="P ${power_str}"

# next prayer countdown
salah_str=""
if $has_internet; then
  salah_str="$("$(dirname "$0")/bin/salah" 2>/dev/null || true)"
fi

# join only non-empty segments
parts=(
  "$cpu_part"
  "M ${mem_used}"
  "D ${storage_used}"
  "$battery_part"
  "$net_part"
  "$bt_part"
  "$power_str"
  "$salah_str"
  "$clock"
)

status=""
for part in "${parts[@]}"; do
  [[ -z "$part" ]] && continue
  if [[ -z "$status" ]]; then
    status="$part"
  else
    status+="${SEP}${part}"
  fi
done

printf '%s\n' "$status"
}

main || true
