#!/usr/bin/env bash
# Give the Jetson a static address on the flight-controller subnet so it can reach
# the Pixhawk over the baseboard's internal ethernet switch (RTL8367S). Persistent
# via NetworkManager and never-default, so it cannot take over the WiFi/internet
# route (or your SSH session on it).
#
# Usage: ./01-ethernet.sh [interface]   (auto-detects the wired NIC if omitted)
set -euo pipefail
JETSON_IP="10.41.10.1/24"
CON="fc-eth"

ETH="${1:-}"
if [ -z "$ETH" ]; then
  for i in /sys/class/net/*; do
    n="$(basename "$i")"
    [ -e "$i/device" ] || continue          # physical NIC only
    [ -d "$i/wireless" ] && continue         # skip WiFi
    case "$n" in lo|docker*|veth*|br*|l4tbr*|usb*|can*) continue;; esac
    ETH="$n"; break
  done
fi
[ -n "$ETH" ] || { echo "could not auto-detect a wired interface; pass it explicitly" >&2; exit 1; }
echo "wired interface: $ETH"

sudo nmcli connection delete "$CON" 2>/dev/null || true
sudo nmcli connection add type ethernet ifname "$ETH" con-name "$CON" \
  ipv4.method manual ipv4.addresses "$JETSON_IP" ipv4.never-default yes ipv6.method ignore
sudo nmcli connection up "$CON"

ip -br addr show "$ETH"
echo "done: $ETH = $JETSON_IP. The FC should answer at 10.41.10.2 (try: ping -c2 10.41.10.2)."
