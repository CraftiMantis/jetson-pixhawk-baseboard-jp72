#!/usr/bin/env python3
# PX4 NuttShell (nsh) console over MAVLink SERIAL_CONTROL.
#
# Runs the given commands on a PX4 flight controller's console non-interactively
# and prints their output. Works over the FC's USB (/dev/ttyACM0) or any MAVLink
# serial link. Read or write commands — it is a console, not a filter.
#
# Examples:
#   ./fc_console.py "ls /fs/microsd" "netman show" "ifconfig"
#   ./fc_console.py /dev/ttyACM0 "uxrce_dds_client status"
#
# Requires: pip3 install pymavlink
import sys, time
from pymavlink import mavutil
from pymavlink.dialects.v20 import common as mav

port = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1].startswith("/dev") else "/dev/ttyACM0"
cmds = [a for a in sys.argv[1:] if not a.startswith("/dev")]
if not cmds:
    print("usage: fc_console.py [/dev/ttyACMx] \"cmd\" [\"cmd\" ...]", file=sys.stderr)
    sys.exit(64)

m = mavutil.mavlink_connection(port, baud=57600)
if not m.wait_heartbeat(timeout=8):
    print("no MAVLink heartbeat on %s" % port, file=sys.stderr)
    sys.exit(1)

SHELL = mav.SERIAL_CONTROL_DEV_SHELL
FLAGS = mav.SERIAL_CONTROL_FLAG_RESPOND | mav.SERIAL_CONTROL_FLAG_EXCLUSIVE

def write(data):
    data = bytearray(data)
    while True:
        n = min(len(data), 70)
        chunk, data = data[:n], data[n:]
        m.mav.serial_control_send(SHELL, FLAGS, 0, 0, n, bytearray(chunk) + bytearray(70 - n))
        if n < 70 and not data:
            return

def drain(timeout=2.5):
    out, deadline = b"", time.time() + timeout
    while time.time() < deadline:
        write(b"")  # poll for pending output
        msg = m.recv_match(type="SERIAL_CONTROL", blocking=True, timeout=0.3)
        if msg and msg.count:
            out += bytes(bytearray(msg.data[:msg.count]))
            deadline = time.time() + timeout
    return out

drain(1.0)
for c in cmds:
    write((c + "\n").encode())
    time.sleep(0.3)
    sys.stdout.write(drain().decode(errors="replace"))
    sys.stdout.write("\n")
