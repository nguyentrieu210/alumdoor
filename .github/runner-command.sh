#!/usr/bin/env bash
set -Eeuo pipefail
# dispatch: runner-reconnected-20260824-1323
chmod +x .github/scripts/deploy-frappe.sh
exec .github/scripts/deploy-frappe.sh
