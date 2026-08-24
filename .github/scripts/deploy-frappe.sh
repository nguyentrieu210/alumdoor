#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${GITHUB_WORKSPACE:-$(pwd)}"
SOCKET=/var/run/docker.sock
BENCH=/home/frappe/frappe-bench
APP=alumdoor

if [ ! -S "$SOCKET" ]; then
  echo "ERROR: Docker socket is not mounted at $SOCKET"
  echo "The GitHub runner can receive jobs, but it cannot control the Frappe containers yet."
  exit 42
fi

DOCKER_BIN="$(command -v docker || true)"
if [ -z "$DOCKER_BIN" ]; then
  TOOL_DIR="$ROOT/.runner-tools/docker"
  mkdir -p "$TOOL_DIR"
  arch="$(uname -m)"
  case "$arch" in
    x86_64|amd64) docker_arch=x86_64 ;;
    aarch64|arm64) docker_arch=aarch64 ;;
    *) echo "Unsupported architecture: $arch"; exit 43 ;;
  esac

  base="https://download.docker.com/linux/static/stable/$docker_arch"
  tarball="$(curl -fsSL "$base/" | grep -oE 'docker-[0-9]+\.[0-9]+\.[0-9]+\.tgz' | sort -Vu | tail -1)"
  [ -n "$tarball" ] || { echo "Unable to discover Docker CLI archive"; exit 44; }
  echo "Installing runner-local Docker CLI: $tarball"
  curl -fsSL "$base/$tarball" -o "$TOOL_DIR/docker.tgz"
  rm -rf "$TOOL_DIR/unpack"
  mkdir -p "$TOOL_DIR/unpack"
  tar -xzf "$TOOL_DIR/docker.tgz" -C "$TOOL_DIR/unpack"
  DOCKER_BIN="$TOOL_DIR/unpack/docker/docker"
fi

"$DOCKER_BIN" version

echo "=== Running containers ==="
"$DOCKER_BIN" ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}'

mapfile -t all_containers < <("$DOCKER_BIN" ps --format '{{.Names}}')
frappe_containers=()
for c in "${all_containers[@]}"; do
  if "$DOCKER_BIN" exec "$c" sh -lc "test -d '$BENCH' && test -x '$BENCH/env/bin/python'" >/dev/null 2>&1; then
    frappe_containers+=("$c")
  fi
done

if [ "${#frappe_containers[@]}" -eq 0 ]; then
  echo "ERROR: no running Frappe bench container found at $BENCH"
  exit 45
fi

printf 'Frappe containers: %s\n' "${frappe_containers[*]}"

# Put the exact GitHub revision into every Python/Frappe service so backend,
# scheduler and queue workers all see the same custom app code.
for c in "${frappe_containers[@]}"; do
  echo "=== Sync app into $c ==="
  owner="$("$DOCKER_BIN" exec -u 0 "$c" sh -lc "stat -c '%u:%g' '$BENCH'" | tr -d '\r')"
  "$DOCKER_BIN" exec -u 0 "$c" sh -lc 'rm -rf /tmp/alumdoor-deploy && mkdir -p /tmp/alumdoor-deploy'
  tar \
    --exclude='.git' \
    --exclude='.runner-tools' \
    --exclude='.github/runner-command-output.log' \
    -C "$ROOT" -cf - . | "$DOCKER_BIN" exec -i -u 0 "$c" tar -C /tmp/alumdoor-deploy -xf -

  "$DOCKER_BIN" exec -u 0 "$c" sh -lc "
    set -e
    rm -rf '$BENCH/apps/$APP'
    mkdir -p '$BENCH/apps/$APP'
    cp -a /tmp/alumdoor-deploy/. '$BENCH/apps/$APP/'
    chown -R '$owner' '$BENCH/apps/$APP'
    rm -rf /tmp/alumdoor-deploy
  "

  "$DOCKER_BIN" exec "$c" sh -lc "cd '$BENCH' && ./env/bin/pip install --no-deps -e 'apps/$APP'"
done

primary=""
for c in "${frappe_containers[@]}"; do
  if "$DOCKER_BIN" exec "$c" sh -lc "find '$BENCH/sites' -mindepth 2 -maxdepth 2 -name site_config.json -print -quit | grep -q ."; then
    primary="$c"
    break
  fi
done

[ -n "$primary" ] || { echo "ERROR: no Frappe site_config.json found"; exit 46; }
echo "Primary bench container: $primary"

"$DOCKER_BIN" exec "$primary" sh -lc "cd '$BENCH' && grep -qxF '$APP' sites/apps.txt || echo '$APP' >> sites/apps.txt"

mapfile -t sites < <("$DOCKER_BIN" exec "$primary" sh -lc "cd '$BENCH' && find sites -mindepth 2 -maxdepth 2 -name site_config.json -printf '%h\n' | sed 's#^sites/##'" | tr -d '\r')
[ "${#sites[@]}" -gt 0 ] || { echo "ERROR: no sites found"; exit 47; }

for site in "${sites[@]}"; do
  echo "=== Deploy site: $site ==="
  if "$DOCKER_BIN" exec "$primary" sh -lc "cd '$BENCH' && bench --site '$site' list-apps | awk '{print \\$1}' | grep -qx '$APP'"; then
    echo "$APP already installed; migrating"
    "$DOCKER_BIN" exec "$primary" sh -lc "cd '$BENCH' && bench --site '$site' migrate"
  else
    echo "Installing $APP"
    "$DOCKER_BIN" exec "$primary" sh -lc "cd '$BENCH' && bench --site '$site' install-app '$APP'"
  fi
  "$DOCKER_BIN" exec "$primary" sh -lc "cd '$BENCH' && bench --site '$site' clear-cache && bench --site '$site' clear-website-cache"
done

echo "=== Restart Frappe services ==="
"$DOCKER_BIN" restart "${frappe_containers[@]}"

echo "DEPLOY_OK app=$APP sites=${sites[*]} containers=${frappe_containers[*]}"
