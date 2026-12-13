#!/usr/bin/env bash
# Apply power and hibernate tweaks for the GPD Win Mini 2025.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

for script in setup-power.sh setup-hibernate.sh; do
  if [[ ! -f "${SCRIPT_DIR}/scripts/${script}" ]]; then
    echo "Missing script: ${SCRIPT_DIR}/scripts/${script}" >&2
    exit 1
  fi
done

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root: sudo ${SCRIPT_DIR}/install-all.sh" >&2
  exit 1
fi

echo "==> Power and thermal tuning"
bash "${SCRIPT_DIR}/scripts/setup-power.sh"
echo
echo "==> Always-hibernate"
bash "${SCRIPT_DIR}/scripts/setup-hibernate.sh"
echo
echo "Fresh-install tweaks are in place."
echo "Gaming Mode Quick Access (Menu+A) is a setting: Menu+B, OpenGamepadUI, Gamepad / Input, set the controller target to Xbox Elite (xbox-elite). See README.md."
echo "Desktop Mode is manual: create a blank-password kdewallet (Classic Blowfish) in KWalletManager, and dismiss the Fcitx5 removal popup if you only type English."
