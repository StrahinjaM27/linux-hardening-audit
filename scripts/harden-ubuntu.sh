#!/usr/bin/env bash
# Idempotent Ubuntu Server 24.04 LTS Hardening Script
# Usage:
#   sudo ./scripts/harden-ubuntu.sh [--ssh-port 22] [--allow-password-ssh]

set -euo pipefail

SSH_PORT="22"
ALLOW_PASSWORD_SSH="false"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$(cd "${SCRIPT_DIR}/../configs" && pwd)"
BACKUP_DIR="/var/backups/linux-hardening-$(date +%Y%m%d-%H%M%S)"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --ssh-port)
      SSH_PORT="${2:?Missing value for --ssh-port}"
      shift 2
      ;;
    --allow-password-ssh)
      ALLOW_PASSWORD_SSH="true"
      shift
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run this script as root (sudo)." >&2
  exit 1
fi

echo "=== Linux Hardening & Automated Audit Lab ==="
echo "[*] Backup directory: ${BACKUP_DIR}"
mkdir -p "${BACKUP_DIR}"

echo "[1/7] Installing security packages..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq ufw fail2ban auditd audispd-plugins lynis

echo "[2/7] Hardening OpenSSH..."
mkdir -p /etc/ssh/sshd_config.d
cp -a /etc/ssh/sshd_config "${BACKUP_DIR}/sshd_config.bak"
cp "${CONFIG_DIR}/sshd_hardening.conf" /etc/ssh/sshd_config.d/99-hardening.conf
if [[ "${SSH_PORT}" != "22" ]]; then
  printf '\nPort %s\n' "${SSH_PORT}" >> /etc/ssh/sshd_config.d/99-hardening.conf
fi
if [[ "${ALLOW_PASSWORD_SSH}" == "true" ]]; then
  sed -i 's/^PasswordAuthentication no$/PasswordAuthentication yes/' /etc/ssh/sshd_config.d/99-hardening.conf
fi
sshd -t
systemctl reload ssh || systemctl restart ssh
echo "[OK] OpenSSH validated and reloaded."

echo "[3/7] Configuring sudoers hardening..."
cat > /etc/sudoers.d/99-hardening <<'EOF'
Defaults use_pty
Defaults logfile="/var/log/sudo.log"
Defaults log_input, log_output
Defaults timestamp_timeout=5
EOF
chmod 440 /etc/sudoers.d/99-hardening
visudo -cf /etc/sudoers.d/99-hardening
echo "[OK] sudoers drop-in validated."

echo "[4/7] Configuring UFW firewall..."
ufw --force default deny incoming
ufw --force default allow outgoing
ufw limit "${SSH_PORT}/tcp" comment 'Rate-limited SSH'
ufw --force enable
echo "[OK] UFW enabled."

echo "[5/7] Configuring Fail2Ban..."
cp "${CONFIG_DIR}/fail2ban-sshd.local" /etc/fail2ban/jail.d/sshd-hardening.local
if [[ "${SSH_PORT}" != "22" ]]; then
  sed -i "s/^port     = ssh$/port     = ${SSH_PORT}/" /etc/fail2ban/jail.d/sshd-hardening.local
fi
systemctl enable --now fail2ban
systemctl restart fail2ban
echo "[OK] Fail2Ban active."

echo "[6/7] Applying sysctl kernel hardening and umask 027..."
cp "${CONFIG_DIR}/99-hardening.conf" /etc/sysctl.d/99-hardening.conf
sysctl --system >/dev/null
cat > /etc/profile.d/99-umask.sh <<'EOF'
umask 027
EOF
chmod 644 /etc/profile.d/99-umask.sh
if grep -qE '^UMASK\s+' /etc/login.defs; then
  cp -a /etc/login.defs "${BACKUP_DIR}/login.defs.bak"
  sed -i 's/^UMASK\s\+.*/UMASK\t\t027/' /etc/login.defs
fi
echo "[OK] sysctl and umask 027 applied."

echo "[7/7] Configuring auditd rules..."
cp "${CONFIG_DIR}/auditd-hardening.rules" /etc/audit/rules.d/99-hardening.rules
augenrules --load
systemctl enable --now auditd
echo "[OK] auditd rules loaded."

echo "=== Hardening complete ==="
echo "Next step: sudo ./scripts/run-lynis-audit.sh hardened"
