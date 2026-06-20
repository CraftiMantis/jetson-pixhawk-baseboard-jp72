# Findings

The non-obvious parts of getting Jetson↔Pixhawk ethernet working on this baseboard.

## 1. PX4 ethernet stays at 0.0.0.0 — `net.cfg` defaults to `fallback`

PX4 brings up `eth0` from `/fs/microsd/net.cfg` on the SD card. The shipped default is
`BOOTPROTO=fallback`: try DHCP first, fall back to the static `IPADDR` only after a
timeout. On a point-to-point Jetson↔FC link there is no DHCP server, so the interface
sits at `0.0.0.0` and never reaches the static `10.41.10.2`. `ifconfig` on the FC shows
`eth0 ... inet addr:0.0.0.0` with the link up — easy to misread as "configured".

Fix: set `BOOTPROTO=static`. Then `eth0` takes `10.41.10.2` immediately on boot.
`netman show` may print a cached config; trust `cat /fs/microsd/net.cfg` and a reboot.

## 2. The DDS agent must match the PX4 version — the snap is too old

PX4 v1.16's `uxrce_dds_client` speaks a newer Micro XRCE-DDS protocol than the Ubuntu
snap `micro-xrce-dds-agent` (v1.0.2, 2021 — and even the snap's `edge` channel is the
same era). With the snap, the FC sends `CREATE_CLIENT` repeatedly and the agent never
completes the handshake: the FC reads `Running, disconnected` forever.

Build a current agent from source (v2.4.3 here). After that the session establishes
immediately — topics and data writers appear in the agent log and the FC reads
`Running, connected`. This is what `jetson/02-xrce-agent.sh` does.

## 3. tcpdump does not capture on this Jetson kernel

On JetPack 7.2 (kernel `6.8.12-tegra`), `tcpdump`/AF_PACKET capture returns **zero
packets** on the ethernet interface while ordinary UDP sockets receive traffic fine.
It will send you chasing a phantom "no traffic" problem. Diagnose at the application
layer instead: the MAVLink heartbeat (a real socket) and the agent's own log are
reliable; packet capture here is not.

## 4. MAVLink worked before DDS — broadcast vs unicast

MAVLink-over-ethernet came up before DDS did, which is a useful signal but a misleading
one: PX4 MAVLink (`MAV_2_BROADCAST=1`) **broadcasts** to `10.41.10.255`, which needs no
ARP. The DDS client sends **unicast** to `10.41.10.1`, which does. So "MAVLink works"
does not prove unicast works. (Here unicast was fine once the agent version was right;
if you ever see broadcast-only working, check ARP between the two devices.)

## 5. Cold boot

With the agent installed as a boot service on the Jetson and the FC params saved, the
link re-establishes on its own after a cold boot of either device — the FC reaches
`Running, connected` once its `eth0` is up and the client has retried. No manual
restart is needed.
