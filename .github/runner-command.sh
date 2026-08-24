#!/usr/bin/env bash
set -Eeuo pipefail
# dispatch: dynamic-bench-discovery-20260824-1334
chmod +x .github/scripts/deploy-frappe.sh
exec .github/scripts/deploy-frappe.sh
