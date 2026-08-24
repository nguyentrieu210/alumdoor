#!/usr/bin/env bash
set -Eeuo pipefail
# dispatch: self-hosted-only-20260824-1324
chmod +x .github/scripts/deploy-frappe.sh
exec .github/scripts/deploy-frappe.sh
