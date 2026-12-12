#!/usr/bin/env bash
# Hibernate on lid close, and turn suspend requests into hibernate.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
LOGIND_SRC="${REPO_ROOT}/configs/99-winmini-hibernate.conf"
SUSPEND_SRC="${REPO_ROOT}/configs/systemd-suspend-override.conf"
LOGIND_DEST="/etc/systemd/logind.conf.d/99-winmini-hibernate.conf"
SUSPEND_DEST="/etc/systemd/system/systemd-suspend.service.d/override.conf"

if [[ ! -f "${LOGIND_SRC}" ]]; then
  echo "Missing config: ${LOGIND_SRC}" >&2
  exit 1
fi
if [[ ! -f "${SUSPEND_SRC}" ]]; then
  echo "Missing config: ${SUSPEND_SRC}" >&2
  exit 1
fi

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root: sudo ${REPO_ROOT}/scripts/setup-hibernate.sh" >&2
  exit 1
fi

install -D -m 0644 "${LOGIND_SRC}" "${LOGIND_DEST}"
install -D -m 0644 "${SUSPEND_SRC}" "${SUSPEND_DEST}"
systemctl daemon-reload
systemctl kill -s HUP systemd-logind

if [[ ! -e /var/swap/swapfile ]]; then
  echo "warning: /var/swap/swapfile is not present. Bazzite normally creates this 47 GB hibernate swapfile. Lid and sleep hibernate will fail until it exists." >&2
fi

echo "Installed ${LOGIND_DEST}."
echo "Installed ${SUSPEND_DEST}."
echo "Reloaded systemd and systemd-logind. Lid close and suspend now hibernate."
