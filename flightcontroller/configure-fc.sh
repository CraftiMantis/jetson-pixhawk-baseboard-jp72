#!/usr/bin/env bash
# Configure a PX4 flight controller (Pixhawk 6X / FMUv6X) on the Holybro Pixhawk
# Jetson Baseboard for ethernet comms with the Jetson. Runs entirely over the FC's
# USB via the nsh console, then reboots the FC.
#
# Sets:
#   - eth0 static 10.41.10.2/24 (net.cfg). The PX4 default BOOTPROTO=fallback tries
#     DHCP first and never gets an address on a point-to-point link with no DHCP
#     server, so the interface stays at 0.0.0.0. static fixes that.
#   - MAVLink instance 2 on ethernet (MAV_2_CONFIG=1000), UDP 14550.
#   - uXRCE-DDS client over ethernet to the Jetson agent at 10.41.10.1:8888.
#
# Usage: ./configure-fc.sh [/dev/ttyACMx]   (default /dev/ttyACM0)
# Requires: pip3 install pymavlink
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEV="${1:-/dev/ttyACM0}"
JETSON_IP="10.41.10.1"     # the Jetson / DDS agent
FC_IP="10.41.10.2"         # this flight controller
DDS_PORT="8888"

console() { python3 "$HERE/fc_console.py" "$DEV" "$@"; }

# a.b.c.d -> PX4 UXRCE_DDS_AG_IP integer (a<<24 | b<<16 | c<<8 | d)
ip_to_int() { IFS=. read -r a b c d <<<"$1"; echo $(( (a<<24)|(b<<16)|(c<<8)|d )); }

echo "== writing static net.cfg (eth0 = $FC_IP) =="
console \
  "echo DEVICE=eth0 > /fs/microsd/net.cfg" \
  "echo BOOTPROTO=static >> /fs/microsd/net.cfg" \
  "echo IPADDR=$FC_IP >> /fs/microsd/net.cfg" \
  "echo NETMASK=255.255.255.0 >> /fs/microsd/net.cfg" \
  "echo ROUTER=10.41.10.254 >> /fs/microsd/net.cfg" \
  "echo DNS=10.41.10.254 >> /fs/microsd/net.cfg" \
  "cat /fs/microsd/net.cfg"

echo "== MAVLink-over-ethernet (instance 2) + uXRCE-DDS to $JETSON_IP:$DDS_PORT =="
console \
  "param set MAV_2_CONFIG 1000" \
  "param set UXRCE_DDS_CFG 1000" \
  "param set UXRCE_DDS_AG_IP $(ip_to_int "$JETSON_IP")" \
  "param set UXRCE_DDS_PRT $DDS_PORT" \
  "param save"

echo "== rebooting FC to apply =="
console "reboot" || true
echo "Done. On boot: eth0=$FC_IP, MAVLink broadcast on udp:14550, DDS client -> $JETSON_IP:$DDS_PORT."
