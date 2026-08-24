#!/usr/bin/env bash
set -Eeuo pipefail
chmod +x .github/scripts/deploy-frappe.sh
exec .github/scripts/deploy-frappe.sh
