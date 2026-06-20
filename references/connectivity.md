# Jetson ↔ Flight-Controller connectivity — Holybro Pixhawk Jetson Baseboard

How the onboard Jetson and the Pixhawk 6X (PX4 FMU v6X) are wired on the baseboard.
Values are from vendor documentation (see Sources) and confirmed on hardware.

## Links

The baseboard carries three independent Jetson↔FC links, plus an external Gigabit
port, and isolates FC power from the Jetson rail.

| Link | Jetson side | FC side | Notes |
|---|---|---|---|
| Ethernet | wired NIC, static `10.41.10.1/24` | `eth0` static `10.41.10.2/24` | via the **RTL8367S** switch (Jetson + FC + external RJ45) |
| Serial | UART1 (`/dev/ttyTHS*`) | **Tel2**, 921600 | direct MAVLink; not used by this repo (ethernet only) |
| CAN | CAN | **CAN2** (4-pin JST-GH) | DroneCAN/UAVCAN; not used here |

Power: XT30, 7–24 V (2S–5S); FC supply separated from the Jetson.

## Addressing used by this repo (ethernet)

| Endpoint | Address |
|---|---|
| Flight controller `eth0` | `10.41.10.2/24` |
| Jetson wired NIC | `10.41.10.1/24` |
| MAVLink (PX4 broadcast) | UDP `14550` |
| MAVLink (offboard / ROS 2) | UDP `14540` |
| uXRCE-DDS (agent on Jetson) | UDP `8888` |

`10.41.10.2` is the PX4 default ethernet address. `10.41.10.1` is the Jetson, chosen
to match — it is also the `UXRCE_DDS_AG_IP` the FC's DDS client connects to.

## Sources

- Holybro — Pixhawk Jetson Baseboard, Overview & Specification:
  https://docs.holybro.com/autopilot/pixhawk-baseboards/pixhawk-jetson-baseboard/overview-and-specification
- PX4 User Guide — Holybro Pixhawk Jetson Baseboard:
  https://docs.px4.io/main/en/companion_computer/holybro_pixhawk_jetson_baseboard.html
- PX4 User Guide — uXRCE-DDS middleware / ROS 2:
  https://docs.px4.io/main/en/middleware/uxrce_dds.html
