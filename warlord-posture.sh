#!/usr/bin/env bash
set -euo pipefail

echo "ts_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "kernel=$(uname -r)"
echo "ssh_service=$(systemctl is-enabled ssh 2>/dev/null | tr -d '\n')/$(systemctl is-active ssh 2>/dev/null | tr -d '\n')"
echo "ssh_socket=$(systemctl is-enabled ssh.socket 2>/dev/null || echo unknown)/$(systemctl is-active ssh.socket 2>/dev/null || echo unknown)"

if [[ -f /var/lib/systemd/linger/wils ]]; then
  echo "linger=enabled"
else
  echo "linger=disabled"
fi

if [[ -f /var/run/reboot-required ]]; then
  echo "reboot_required=yes"
else
  echo "reboot_required=no"
fi

ROOT_FS="$(findmnt -n -o FSTYPE / 2>/dev/null || echo unknown)"
echo "root_fstype=${ROOT_FS}"

MITI="$(grep -oE 'mitigations=[a-zA-Z0-9,_-]+' /proc/cmdline 2>/dev/null | head -n1 || true)"
echo "cmdline_mitigations=${MITI:-default}"

SOCK_COUNT="$(ss -tuln 2>/dev/null | awk 'NR>1{c++} END{print c+0}')"
echo "sockets_listening=${SOCK_COUNT}"

if command -v ufw >/dev/null 2>&1; then
  UFW_LINE="$(ufw status 2>/dev/null | head -n1 || true)"
  if [[ -n "$UFW_LINE" ]]; then
    echo "ufw=${UFW_LINE#Status: }"
  else
    echo "ufw=restricted_no_root"
  fi
else
  echo "ufw=missing"
fi
