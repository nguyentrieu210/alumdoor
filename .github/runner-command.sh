#!/usr/bin/env bash
set -u

echo '=== HOST RESOLUTION ==='
getent hosts host.docker.internal 2>&1 || true
getent hosts gateway.docker.internal 2>&1 || true

echo '=== SOCKET SEARCH ==='
find /run /var/run /mnt /host_mnt -maxdepth 4 -type s 2>/dev/null | head -100 || true

echo '=== DOCKER TCP PROBE ==='
python3 - <<'PY'
import socket
for host in ('host.docker.internal','gateway.docker.internal'):
    try:
        ip = socket.gethostbyname(host)
    except Exception as e:
        print(host, 'resolve_error', repr(e))
        continue
    print(host, ip)
    for port in (2375,2376):
        s=socket.socket(); s.settimeout(1.5)
        try:
            s.connect((ip,port)); print('OPEN',host,port)
        except Exception as e:
            print('CLOSED',host,port,type(e).__name__)
        finally:
            s.close()
PY

echo '=== HTTP _ping ==='
for url in http://host.docker.internal:2375/_ping http://gateway.docker.internal:2375/_ping; do
  echo "--- $url ---"
  if command -v curl >/dev/null 2>&1; then curl -fsS --max-time 2 "$url" 2>&1 || true; else wget -qO- -T 2 "$url" 2>&1 || true; fi
  echo
done
