#!/usr/bin/env bash
# Runs a Lynis system audit and stores a summary in reports/
# Usage: sudo ./scripts/run-lynis-audit.sh [baseline|hardened]

set -euo pipefail

LABEL="${1:-baseline}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPORT_DIR="$(cd "${SCRIPT_DIR}/../reports" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
RAW_REPORT="${REPORT_DIR}/lynis-raw-${LABEL}-${STAMP}.dat"
SUMMARY="${REPORT_DIR}/lynis-summary-${LABEL}.md"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run this script as root (sudo)." >&2
  exit 1
fi

if ! command -v lynis >/dev/null 2>&1; then
  echo "Installing lynis..."
  apt-get update -qq && apt-get install -y -qq lynis
fi

echo "[*] Running Lynis audit (${LABEL})..."
lynis audit system --quick --report-file "${RAW_REPORT}" >/dev/null || true

SCORE="$(grep '^hardening_index=' "${RAW_REPORT}" | cut -d= -f2 || echo 'N/A')"
WARNINGS="$(grep -c '^warning\[\]=' "${RAW_REPORT}" || true)"
SUGGESTIONS="$(grep -c '^suggestion\[\]=' "${RAW_REPORT}" || true)"

cat > "${SUMMARY}" <<EOF
# Lynis Audit Summary (${LABEL})

- **Date:** $(date -u '+%Y-%m-%d %H:%M UTC')
- **Host:** $(hostname)
- **Hardening Index:** **${SCORE}**
- **Warnings:** ${WARNINGS}
- **Suggestions:** ${SUGGESTIONS}
EOF

echo "[OK] Summary saved to ${SUMMARY}"
cat "${SUMMARY}"
