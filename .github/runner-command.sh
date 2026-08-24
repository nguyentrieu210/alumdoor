#!/usr/bin/env bash
set -Eeuo pipefail
# dispatch: docker-socket-ready-20260824-1319
chmod +x .github/scripts/deploy-frappe.sh
exec .github/scripts/deploy-frappe.sh
