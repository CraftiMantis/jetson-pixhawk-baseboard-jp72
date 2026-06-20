# Jetson ↔ Pixhawk over Ethernet — Holybro Pixhawk Jetson Baseboard (JetPack 7.2)

Bring up high-rate communication between an NVIDIA Jetson and a Pixhawk flight
controller over the **baseboard's internal Ethernet switch** — both **MAVLink** and
**uXRCE-DDS** (PX4 uORB topics as ROS 2 / DDS), with no USB or UART link between them.

Verified on a Jetson Orin Nano 8GB (JetPack 7.2, Ubuntu 24.04) and a Pixhawk 6X
(PX4 v1.16, FMU v6X) on the Holybro Pixhawk Jetson Baseboard. The Jetson and FC are
wired together by the board's RTL8367S Ethernet switch.

## Addressing

| Endpoint | Address |
|---|---|
| Flight controller `eth0` | `10.41.10.2/24` |
| Jetson wired NIC | `10.41.10.1/24` |
| MAVLink (PX4 broadcast) | UDP `14550` |
| uXRCE-DDS agent (Jetson) | UDP `8888` |

## Quick start

The flight controller is configured over its USB (the script talks to PX4's console
over MAVLink — no QGroundControl needed). The Jetson is configured locally.

**1. Flight controller** — with the FC connected over USB to the machine running this:

```bash
pip3 install pymavlink
flightcontroller/configure-fc.sh            # writes static net.cfg + DDS params, reboots the FC
```

**2. Jetson** — on the Jetson:

```bash
jetson/01-ethernet.sh                       # static 10.41.10.1/24 on the wired NIC (persistent)
jetson/02-xrce-agent.sh                     # build + install the DDS agent, run it as a boot service
```

**3. Verify** — on the Jetson:

```bash
ping -c2 10.41.10.2                          # FC reachable over the switch
verify/mavlink-heartbeat.sh                  # MAVLink over ethernet  -> "autopilot=PX4"
verify/dds-status.sh                         # uXRCE-DDS session + PX4 topics
```

On the FC, `uxrce_dds_client status` reads `Running, connected`. The link comes up
automatically on cold boot of either device.

## What you get

- **MAVLink over ethernet** (UDP 14550) — MAVSDK, mavlink-router, a GCS.
- **uXRCE-DDS** — PX4 uORB topics (`/fmu/out/*`, `/fmu/in/*`) as DDS / ROS 2 at full
  loop rate. Run a ROS 2 stack with [`px4_msgs`](https://github.com/PX4/px4_msgs) against
  the agent on the Jetson.

## Layout

```
flightcontroller/
  fc_console.py        PX4 nsh console over MAVLink (used by the scripts; also handy standalone)
  configure-fc.sh      set static net.cfg + MAVLink/DDS params on the FC, over USB
  net.cfg              the static eth0 config written to the FC's SD card
jetson/
  01-ethernet.sh       static 10.41.10.1/24 on the wired NIC (NetworkManager, never-default)
  02-xrce-agent.sh     build + install Micro-XRCE-DDS-Agent + boot service
  xrce-agent.service   the agent systemd unit
verify/
  mavlink-heartbeat.sh confirm MAVLink over ethernet
  dds-status.sh        confirm the DDS session / PX4 topics
references/
  connectivity.md      the Jetson↔FC wiring and addressing, with vendor sources
```

## Notes

- The Jetson's ethernet profile is `never-default`: it only routes the `10.41.10.0/24`
  FC subnet and never becomes the default route, so WiFi/internet (and SSH on the
  Jetson) are untouched.
- `02-xrce-agent.sh` builds the agent from source on purpose — the Ubuntu snap
  (`micro-xrce-dds-agent`, v1.0.2) is too old for PX4 v1.16 and the DDS session never
  establishes with it.
- See [FINDINGS.md](FINDINGS.md) for the non-obvious parts (the `net.cfg` fix, the
  agent version, and what *not* to trust while debugging on Jetson).
