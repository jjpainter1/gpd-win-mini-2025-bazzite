#!/usr/bin/env bash
# Remove the Menu+A Quick Access override and reload InputPlumber.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
MAP_DEST="/etc/inputplumber/capability_maps.d/gpd_winmini_2025_qam.yaml"
DEVICE_DEST="/etc/inputplumber/devices.d/50-gpd_winmini_2025.yaml"

if [[ ! -d "${REPO_ROOT}/configs" ]]; then
  echo "Missing configs directory: ${REPO_ROOT}/configs" >&2
  exit 1
fi

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root: sudo ${REPO_ROOT}/scripts/revert-qam.sh" >&2
  exit 1
fi

rm -f "${MAP_DEST}"
rm -f "${DEVICE_DEST}"
rmdir /etc/inputplumber/capability_maps.d 2>/dev/null || true
rmdir /etc/inputplumber/devices.d 2>/dev/null || true
echo "Removed ${MAP_DEST}."
echo "Removed ${DEVICE_DEST}."

systemctl restart inputplumber.service
state="$(systemctl is-active inputplumber.service || true)"
echo "inputplumber.service is ${state}."
if [[ "${state}" != "active" ]]; then
  exit 1
fi
echo "Quick Access override removed. InputPlumber is using the image profile again."
