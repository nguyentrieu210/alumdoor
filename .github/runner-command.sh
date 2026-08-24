#!/usr/bin/env bash
set -Eeuo pipefail

echo '=== ID ==='
id

echo '=== SOCKET ==='
ls -l /var/run/docker.sock

echo '=== DOCKER PING ==='
curl --fail --silent --show-error --unix-socket /var/run/docker.sock http://localhost/_ping
echo

echo '=== CONTAINERS ==='
curl --fail --silent --show-error --unix-socket /var/run/docker.sock 'http://localhost/containers/json?all=1' | tr ',' '\n' | grep -E '"Names"|"Image"|"State"|"Status"' | head -120
