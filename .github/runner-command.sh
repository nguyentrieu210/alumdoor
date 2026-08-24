#!/usr/bin/env bash
set -Eeuo pipefail
# dispatch: docker-access-ok-20260824-1329
chmod +x .github/scripts/deploy-frappe.sh
exec .github/scripts/deploy-frappe.sh
