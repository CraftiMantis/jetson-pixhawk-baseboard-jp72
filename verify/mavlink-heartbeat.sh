#!/usr/bin/env bash
# Confirm MAVLink-over-ethernet from the Jetson: listen for a PX4 heartbeat
# broadcast on UDP 14550 (sent by the FC over the switch).
#
# Usage: ./mavlink-heartbeat.sh [timeout_seconds]
# Requires: pip3 install pymavlink
set -euo pipefail
python3 - "${1:-12}" <<'PY'
import sys
from pymavlink import mavutil
m = mavutil.mavlink_connection("udpin:0.0.0.0:14550")
hb = m.wait_heartbeat(timeout=float(sys.argv[1]))
if not hb:
    print("FAIL: no heartbeat on udp:14550")
    print("  check: FC eth0 = 10.41.10.2 (ifconfig), MAV_2_CONFIG=1000, ping 10.41.10.2")
    sys.exit(3)
ap = {0: "GENERIC", 3: "ARDUPILOT", 12: "PX4"}.get(hb.autopilot, hb.autopilot)
print("OK: MAVLink over ethernet - autopilot=%s system_id=%d" % (ap, m.target_system))
PY
