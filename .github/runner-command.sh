#!/usr/bin/env bash
set -u

echo '=== RUNNER ==='
echo "user=$(id -un)"
echo "host=$(hostname)"
echo "pwd=$(pwd)"

echo '=== TOP-LEVEL PATHS ==='
ls -la / 2>&1 || true
for p in /home /workspace /workspaces /frappe /opt /srv /var/lib /runner; do
  if [ -e "$p" ]; then
    echo "--- $p ---"
    ls -la "$p" 2>&1 | head -120 || true
  fi
done

echo '=== BENCH SEARCH ==='
find / -maxdepth 5 -type d -name frappe-bench 2>/dev/null | head -40 || true
find / -maxdepth 6 -type f -path '*/sites/common_site_config.json' 2>/dev/null | head -40 || true

echo '=== BENCH COMMAND ==='
command -v bench || true
bench version 2>&1 || true

echo '=== MOUNTS ==='
mount 2>&1 | head -200 || true

echo '=== DOCKER SOCKET ==='
ls -l /var/run/docker.sock 2>&1 || true
