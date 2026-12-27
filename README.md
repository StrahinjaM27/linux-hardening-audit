# Linux Hardening & Automated Audit Lab

![Ubuntu](https://img.shields.io/badge/OS-Ubuntu%2024.04%20LTS-E95420?logo=ubuntu&logoColor=white)
![Lynis](https://img.shields.io/badge/Audit-Lynis-0A66C2)
![Bash](https://img.shields.io/badge/Automation-Bash-4EAA25?logo=gnubash&logoColor=white)
![CIS](https://img.shields.io/badge/Focus-Linux%20Hardening-blue)

Praktični laboratorijski projekat za automatizovano učvršćivanje (**hardening**) Ubuntu Servera 24.04 LTS i merenje bezbednosnog napretka pomoću **Lynis** audita (**baseline → hardening → re-audit**).

---

## Tok rada

```mermaid
flowchart LR
    A["Svež Ubuntu Server 24.04<br/>(Baseline)"] --> B["Lynis Baseline Audit<br/>run-lynis-audit.sh baseline"]
    B --> C["Idempotentni Hardening<br/>harden-ubuntu.sh"]
    C --> D["Lynis Re-Audit<br/>run-lynis-audit.sh hardened"]
    D --> E["Poređenje rezultata<br/>reports/"]
```

## Struktura repozitorijuma

```text
linux-hardening-audit/
├── README.md
├── .gitignore
├── .github/workflows/lint.yml
├── scripts/
│   ├── harden-ubuntu.sh           # Idempotentna hardening skripta
│   └── run-lynis-audit.sh         # Pokretanje Lynis audita i čuvanje izveštaja
├── configs/
│   ├── sshd_hardening.conf        # Drop-in config za OpenSSH
│   ├── 99-hardening.conf          # Kernel sysctl parametri
│   ├── auditd-hardening.rules     # auditd pravila (passwd, shadow, sudo)
│   └── fail2ban-sshd.local        # Fail2Ban jail za SSH
├── docs/
│   └── hardening-checklist.md     # Pregled primenjenih kontrola i rollback
└── reports/
    └── .gitkeep                   # Izveštaji pre/posle (upisati stvarne rezultate)
```

---

## Poređenje Lynis Hardening Index (pre / posle)

Popuni stvarnim vrednostima nakon pokretanja na svom Ubuntu Serveru 24.04 VM:

| Metrika | Baseline (pre) | Hardened (posle) | Promena |
| :--- | :---: | :---: | :---: |
| **Lynis Hardening Index** | `TBD` | `TBD` | `TBD` |
| **Warnings** | `TBD` | `TBD` | `TBD` |
| **Suggestions** | `TBD` | `TBD` | `TBD` |
| **SSH root login** | `enabled / default` | `PermitRootLogin no` | Zaštićeno |
| **SSH password auth** | `enabled` | `PasswordAuthentication no` | Samo SSH ključevi |
| **Firewall (`ufw`)** | `inactive` | `default deny incoming` | Samo port `22/tcp` |
| **Fail2Ban (`sshd`)** | `not installed` | `active` | Auto-ban na brute-force |
| **auditd pravila** | `default` | `identity`, `sudoers`, `priv_esc` | Aktivan nadzor |

---

## Šta skripta `harden-ubuntu.sh` podešava

- **SSH (`/etc/ssh/sshd_config.d/99-hardening.conf`)**: zabranjen `root` login, isključene lozinke (obavezni SSH ključevi), `MaxAuthTries 3`, `X11Forwarding no`, `AllowAgentForwarding no`, `ClientAliveInterval 300`.
- **Firewall (`ufw`)**: `default deny incoming`, `default allow outgoing`, `limit 22/tcp` (ili custom `--ssh-port`).
- **Fail2Ban**: jail za `sshd` (`maxretry = 5`, `findtime = 10m`, `bantime = 1h`).
- **Kernel `sysctl` (`/etc/sysctl.d/99-hardening.conf`)**: zaštita od SYN flood-a, IP spoofing-a (`rp_filter`), ICMP redirect-a, ASLR (`randomize_va_space = 2`), restrikcija `dmesg`/`kptr`.
- **Sistemski `umask`**: `027` u `/etc/profile.d/99-umask.sh` i `/etc/login.defs`.
- **`auditd`**: praćenje izmena `/etc/passwd`, `/etc/shadow`, `/etc/group`, `/etc/sudoers`, `/etc/sudoers.d/` i `/etc/ssh/sshd_config`.
- **Pravila za `sudo`**: `/etc/sudoers.d/99-hardening` sa `use_pty` i logovanjem (`/var/log/sudo.log`).

---

## Brzi početak (na testnom Ubuntu Serveru)

> **Upozorenje:** Pre pokretanja skripte obavezno dodaj svoj javni SSH ključ u `~/.ssh/authorized_keys` (ili prosledi `--allow-password-ssh` ako testiraš samo u lokalnoj konzoli).

```bash
# 1. Baseline audit
chmod +x scripts/*.sh
sudo ./scripts/run-lynis-audit.sh baseline

# 2. Primena hardening-a (opciono: --ssh-port 2222 ili --allow-password-ssh)
sudo ./scripts/harden-ubuntu.sh

# 3. Ponovni audit posle hardening-a
sudo ./scripts/run-lynis-audit.sh hardened
```

### Brza verifikacija posle pokretanja

```bash
sudo sshd -T | grep -E "permitrootlogin|passwordauthentication|maxauthtries|x11forwarding"
sudo ufw status verbose
sudo fail2ban-client status sshd
sudo auditctl -l
sudo sysctl net.ipv4.tcp_syncookies kernel.randomize_va_space
```
