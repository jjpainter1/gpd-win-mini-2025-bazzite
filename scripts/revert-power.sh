#!/usr/bin/env bash
# Remove the EPP service and restore boost-on / 28W / balance_performance.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
UNIT_DEST="/etc/systemd/system/winmini-power.service"

if [[ ! -d "${REPO_ROOT}/configs" ]]; then
  echo "Missing configs directory: ${REPO_ROOT}/configs" >&2
  exit 1
fi

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root: sudo ${REPO_ROOT}/scripts/revert-power.sh" >&2
  exit 1
fi

if systemctl cat winmini-power.service >/dev/null 2>&1; then
  systemctl disable --now winmini-power.service
fi
rm -f "${UNIT_DEST}"
systemctl daemon-reload
systemctl reset-failed winmini-power.service >/dev/null 2>&1 || true
echo "Removed ${UNIT_DEST}."

wrote=0
shopt -s nullglob
for f in /sys/devices/system/cpu/cpu*/cpufreq/energy_performance_preference; do
  if [[ -w "${f}" ]]; then
    printf '%s\n' balance_performance > "${f}"
    wrote=1
  fi
done
shopt -u nullglob
if [[ "${wrote}" -eq 0 ]]; then
  echo "warning: no writable energy_performance_preference files; EPP was not changed." >&2
else
  echo "Set energy_performance_preference=balance_performance."
fi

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

apply_steamos_profile 1 28
echo "Power profile reverted. Restore target: 28W TDP, CPU boost on, EPP=balance_performance."
