# Hardening Checklist & Rollback Notes

| Kontrola | Fajl / Podešavanje | Verifikacija |
| :--- | :--- | :--- |
| SSH bez root/lozinki | `/etc/ssh/sshd_config.d/99-hardening.conf` | `sudo sshd -T` |
| `sudo` PTY i logovanje | `/etc/sudoers.d/99-hardening` | `sudo visudo -cf /etc/sudoers.d/99-hardening` |
| UFW firewall | `default deny incoming`, `limit 22/tcp` | `sudo ufw status verbose` |
| Fail2Ban SSH jail | `/etc/fail2ban/jail.d/sshd-hardening.local` | `sudo fail2ban-client status sshd` |
| Kernel `sysctl` | `/etc/sysctl.d/99-hardening.conf` | `sudo sysctl net.ipv4.tcp_syncookies` |
| Default `umask 027` | `/etc/profile.d/99-umask.sh`, `/etc/login.defs` | `umask` |
| `auditd` pravila | `/etc/audit/rules.d/99-hardening.rules` | `sudo auditctl -l` |

## Rollback

Skripta čuva backup izmenjenih fajlova u `/var/backups/linux-hardening-<timestamp>/`. Za povratak:
1. Ukloni drop-in fajlove (`99-hardening.conf`, `99-hardening`, `99-umask.sh`, `99-hardening.rules`).
2. Vrati backup `sshd_config.bak` i `login.defs.bak`.
3. Pokreni `sudo systemctl reload ssh && sudo sysctl --system && sudo augenrules --load`.
