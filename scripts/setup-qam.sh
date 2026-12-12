#!/usr/bin/env bash
# Map Menu+A to the Quick Access button without changing the 2025 touchpad profile.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
MAP_SRC="${REPO_ROOT}/configs/gpd_winmini_2025_qam.yaml"
DEVICE_SRC="${REPO_ROOT}/configs/50-gpd_winmini_2025.yaml"
# InputPlumber 0.84 reads these drop-in directories, not /etc/inputplumber/*.yaml.
# The device filename matches the stock Bazzite profile so the /etc copy wins.
MAP_DEST="/etc/inputplumber/capability_maps.d/gpd_winmini_2025_qam.yaml"
DEVICE_DEST="/etc/inputplumber/devices.d/50-gpd_winmini_2025.yaml"

if [[ ! -f "${MAP_SRC}" ]]; then
  echo "Missing config: ${MAP_SRC}" >&2
  exit 1
fi
if [[ ! -f "${DEVICE_SRC}" ]]; then
  echo "Missing config: ${DEVICE_SRC}" >&2
  exit 1
fi

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root: sudo ${REPO_ROOT}/scripts/setup-qam.sh" >&2
  exit 1
fi

install -D -m 0644 "${MAP_SRC}" "${MAP_DEST}"
install -D -m 0644 "${DEVICE_SRC}" "${DEVICE_DEST}"
echo "Installed ${MAP_DEST}."
echo "Installed ${DEVICE_DEST}."

systemctl restart inputplumber.service
state="$(systemctl is-active inputplumber.service || true)"
echo "inputplumber.service is ${state}."
if [[ "${state}" != "active" ]]; then
  exit 1
fi
echo "Menu+A is mapped to QuickAccess. Menu alone stays the Steam menu."
