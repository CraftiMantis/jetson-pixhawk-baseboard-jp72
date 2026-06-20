#!/usr/bin/env bash
# Build and install the eProsima Micro-XRCE-DDS-Agent, then run it as a boot
# service listening on UDP 8888 for the PX4 uXRCE-DDS client.
#
# Why build from source: PX4 v1.16's client speaks a newer XRCE protocol than the
# Ubuntu snap (v1.0.2, 2021), so with the snap the session never establishes. A
# current agent (v2.4.3) completes the handshake.
#
# Usage: ./02-xrce-agent.sh
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AGENT_TAG="v2.4.3"
SRC="$HOME/Micro-XRCE-DDS-Agent"

if ! command -v MicroXRCEAgent >/dev/null 2>&1; then
  sudo apt-get update -y
  sudo apt-get install -y cmake g++ git libssl-dev libasio-dev libtinyxml2-dev
  rm -rf "$SRC"
  git clone -b "$AGENT_TAG" --depth 1 https://github.com/eProsima/Micro-XRCE-DDS-Agent.git "$SRC"
  cmake -S "$SRC" -B "$SRC/build" -DUAGENT_BUILD_TESTS=OFF
  cmake --build "$SRC/build" -j"$(nproc)"
  sudo cmake --install "$SRC/build"
  sudo ldconfig /usr/local/lib/
fi
command -v MicroXRCEAgent >/dev/null || { echo "agent build/install failed" >&2; exit 1; }

sudo cp "$HERE/xrce-agent.service" /etc/systemd/system/xrce-agent.service
sudo systemctl daemon-reload
sudo systemctl enable --now xrce-agent
echo "agent: $(systemctl is-active xrce-agent) / $(systemctl is-enabled xrce-agent) on udp4 :8888"
