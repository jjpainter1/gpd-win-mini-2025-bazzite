#!/usr/bin/env bash
# Install the AMD P-State EPP service and apply the 10W / boost-off profile.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
UNIT_SRC="${REPO_ROOT}/configs/winmini-power.service"
UNIT_DEST="/etc/systemd/system/winmini-power.service"

if [[ ! -f "${UNIT_SRC}" ]]; then
  echo "Missing config: ${UNIT_SRC}" >&2
  exit 1
fi

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root: sudo ${REPO_ROOT}/scripts/setup-power.sh" >&2
  exit 1
fi

install -D -m 0644 "${UNIT_SRC}" "${UNIT_DEST}"
systemctl daemon-reload
systemctl enable --now winmini-power.service

result="$(systemctl show -p Result --value winmini-power.service)"
if [[ "${result}" != "success" ]]; then
  echo "winmini-power.service result=${result}" >&2
  exit 1
fi
echo "Installed and enabled ${UNIT_DEST} (result=${result})."

# steamosctl talks to steamos-manager on the desktop user's session bus.
# Root has no session, so reach the user who invoked sudo when that bus exists.
STEAMOSCTL_UNREACHABLE_REASON=""

steamosctl_user() {
  STEAMOSCTL_UNREACHABLE_REASON=""
  local user="${SUDO_USER:-}"
  if [[ -z "${user}" || "${user}" == "root" ]]; then
    STEAMOSCTL_UNREACHABLE_REASON="no SUDO_USER desktop session"
    return 1
  fi

  local bin
  bin="$(command -v steamosctl 2>/dev/null || true)"
  if [[ -z "${bin}" ]]; then
    STEAMOSCTL_UNREACHABLE_REASON="steamosctl is not installed"
    return 1
  fi

  local uid runtime bus
  uid="$(id -u "${user}")" || {
    STEAMOSCTL_UNREACHABLE_REASON="cannot resolve uid for ${user}"
    return 1
  }
  runtime="/run/user/${uid}"
  bus="${runtime}/bus"
  if [[ ! -S "${bus}" ]]; then
    STEAMOSCTL_UNREACHABLE_REASON="no D-Bus session socket at ${bus}"
    return 1
  fi

  local -a runner
  if command -v runuser >/dev/null 2>&1; then
    runner=(runuser -u "${user}" --)
  else
    runner=(sudo -u "${user}")
  fi

  local status=0
  "${runner[@]}" env \
    XDG_RUNTIME_DIR="${runtime}" \
    DBUS_SESSION_BUS_ADDRESS="unix:path=${bus}" \
    PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
    "${bin}" "$@" || status=$?
  if [[ "${status}" -ne 0 ]]; then
    STEAMOSCTL_UNREACHABLE_REASON="steamosctl exited ${status}"
    return "${status}"
  fi
  return 0
}

apply_steamos_profile() {
  local boost="$1"
  local tdp="$2"
  if steamosctl_user set-cpu-boost-state "${boost}" \
    && steamosctl_user set-tdp-limit "${tdp}"; then
    echo "Applied steamosctl set-cpu-boost-state ${boost} and set-tdp-limit ${tdp} as ${SUDO_USER}."
    return 0
  fi
  echo "steamosctl isn't reachable under sudo (${STEAMOSCTL_UNREACHABLE_REASON}). Run these as your desktop user:"
  echo "  steamosctl set-cpu-boost-state ${boost}"
  echo "  steamosctl set-tdp-limit ${tdp}"
}

apply_steamos_profile 0 10
echo "Power profile installed. Default target: 10W TDP, CPU boost off, EPP=power."
