#!/bin/bash
# analyse-logs.sh: summarise the Cloudbyte application log into a report.
# Author: Yuehai Sun
# Created: 2026-12-02
# Purpose: Build a three-section report from /logs/cloudbyte-app.log, saved to
#          /logs/reports/log-analysis-<timestamp>.txt and printed to screen.
# Usage: sudo bash analyse-logs.sh   (no arguments; run log-generator.sh first)

set -eo pipefail

# --- Sudo guard -----------------------------------------------------------
if [ "$EUID" -ne 0 ]; then
    echo "Error: analyse-logs.sh must be run as root."
    echo "Hint: sudo bash $0"
    exit 1
fi

# --- Config ---
LOG=/logs/cloudbyte-app.log
REPORT="/logs/reports/log-analysis-$(date +%F_%H-%M-%S).txt"

# --- Report ---
{
    echo "Source log: $LOG"
    echo "Total entries: $(wc -l < "$LOG")"
    echo ""
    echo "--- Entries by severity ---"
    awk '{ print $3 }' "$LOG" | sort | uniq -c | sort -rn
    echo "--- Busiest hour ---"
    awk '{ print $2 }' "$LOG" | cut -c1-2 | sort | uniq -c | sort -rn | head -1
    echo ""
    echo "--- CRITICAL entries ---"
    grep '\[CRITICAL]' "$LOG"
} | tee "$REPORT"
