#!/bin/bash
# disk-usage-tracker.sh: CloudByte Solutions per-team disk usage tracker
# Author: Yuehai Sun
# Created: 2026-11-30
# Purpose: Append one row of per-team byte totals to
# /shared/company-docs/disk-usage.csv.
# Usage: sudo bash disk-usage-tracker.sh

set -eo pipefail

# --- Sudo guard -----------------------------------------------------------
if [ "$EUID" -ne 0 ]; then
    echo "Error: disk-usage-tracker.sh must be run as root."
    echo "Hint: sudo bash $0"
    exit 1
fi

CSV_FILE="/shared/company-docs/disk-usage.csv"

if [ ! -f "$CSV_FILE" ]; then
    echo "timestamp,engineering,marketing,operations,total" > "$CSV_FILE"
fi

timestamp=$(date '+%Y-%m-%d %H:%M:%S' )
engineering=$(du -sb /shared/engineering | cut -f 1)
marketing=$(du -sb /shared/marketing | cut -f 1)
operations=$(du -sb /shared/operations | cut -f 1)
total=$((engineering+marketing+operations))

echo "$timestamp,$engineering,$marketing,$operations,$total" >> "$CSV_FILE"