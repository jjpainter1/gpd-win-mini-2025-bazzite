#!/usr/bin/env bash
# Apply power, hibernate, and Quick Access Menu tweaks for the GPD Win Mini 2025.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

for script in setup-power.sh setup-hibernate.sh setup-qam.sh; do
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
echo "==> Quick Access Menu (Menu+A)"
bash "${SCRIPT_DIR}/scripts/setup-qam.sh"
echo
echo "Fresh-install tweaks are in place."
echo "Desktop Mode is manual: create a blank-password kdewallet (Classic Blowfish) in KWalletManager, and dismiss the Fcitx5 removal popup if you only type English."
