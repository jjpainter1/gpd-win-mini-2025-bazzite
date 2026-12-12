#!/usr/bin/env bash
# Remove the lid-close and suspend-to-hibernate overrides.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
LOGIND_DEST="/etc/systemd/logind.conf.d/99-winmini-hibernate.conf"
SUSPEND_DEST="/etc/systemd/system/systemd-suspend.service.d/override.conf"

if [[ ! -d "${REPO_ROOT}/configs" ]]; then
  echo "Missing configs directory: ${REPO_ROOT}/configs" >&2
  exit 1
fi

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root: sudo ${REPO_ROOT}/scripts/revert-hibernate.sh" >&2
  exit 1
fi

rm -f "${LOGIND_DEST}"
rm -f "${SUSPEND_DEST}"
rmdir /etc/systemd/logind.conf.d 2>/dev/null || true
rmdir /etc/systemd/system/systemd-suspend.service.d 2>/dev/null || true
systemctl daemon-reload
systemctl kill -s HUP systemd-logind

echo "Removed ${LOGIND_DEST}."
echo "Removed ${SUSPEND_DEST}."
echo "Reloaded systemd and systemd-logind. Lid close and suspend use the image defaults again."
