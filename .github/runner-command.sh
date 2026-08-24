#!/usr/bin/env bash
set -Eeuo pipefail
# latest-only deploy command
chmod +x .github/scripts/deploy-frappe.sh
exec .github/scripts/deploy-frappe.sh
