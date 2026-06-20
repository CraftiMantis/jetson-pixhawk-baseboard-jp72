#!/usr/bin/env bash
# Confirm uXRCE-DDS from the Jetson: the agent is running and PX4 topics are present.
# Usage: ./dds-status.sh
set -euo pipefail
echo "agent service : $(systemctl is-active xrce-agent 2>/dev/null || echo unknown)"

if command -v ros2 >/dev/null 2>&1; then
  echo "PX4 DDS topics:"
  ros2 topic list 2>/dev/null | grep -E '^/fmu/' | head -20 || echo "  (none - is the FC connected?)"
else
  echo "ros2 not installed; checking the agent log for an established session..."
  n=$(journalctl --no-pager --since "5 min ago" 2>/dev/null | grep -c "topic created" || true)
  echo "  DDS topics created (last 5 min): ${n:-0}"
  echo "  authoritative check is FC-side:"
  echo "    flightcontroller/fc_console.py \"uxrce_dds_client status\"  ->  'Running, connected'"
fi
