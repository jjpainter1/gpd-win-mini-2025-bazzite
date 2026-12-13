#!/usr/bin/env bash
# Remove hibernate and power tweaks. Image defaults return.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

for script in revert-hibernate.sh revert-power.sh; do
  if [[ ! -f "${SCRIPT_DIR}/scripts/${script}" ]]; then
    echo "Missing script: ${SCRIPT_DIR}/scripts/${script}" >&2
    exit 1
  fi
done

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root: sudo ${SCRIPT_DIR}/revert-all.sh" >&2
  exit 1
fi

echo "==> Always-hibernate"
bash "${SCRIPT_DIR}/scripts/revert-hibernate.sh"
echo
echo "==> Power and thermal tuning"
bash "${SCRIPT_DIR}/scripts/revert-power.sh"
echo
echo "Tweaks reverted."
echo "The OpenGamepadUI controller target is a Gaming Mode setting. Switch it back to Steam Deck (deck-uhid) there to undo Xbox Elite. See README.md."
