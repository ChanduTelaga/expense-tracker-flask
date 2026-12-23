#!/bin/bash
# Paste this whole file into "User data" when launching the Ubuntu EC2 instance.
set -euo pipefail
apt-get update
apt-get install -y docker.io curl
systemctl enable --now docker
mkdir -p /var/lib/expense

cat > /usr/local/bin/app-run <<'RUN'
#!/bin/bash
# Usage: app-run IMAGE. Starts the image and waits until /health reports its version.
set -uo pipefail
PORT=${PORT:-80}
docker rm -f expense >/dev/null 2>&1
docker run -d --name expense --restart unless-stopped -p "$PORT:8000" \
  -v expense-data:/data "$1" >/dev/null || exit 1
for _ in $(seq 20); do
  sleep 2
  curl -fsS "http://localhost:$PORT/health" 2>/dev/null | grep -q "\"version\":\"${1##*:}\"" && exit 0
done
docker logs --tail 20 expense 2>&1
exit 1
RUN

cat > /usr/local/bin/app-deploy <<'DEPLOY'
#!/bin/bash
set -euo pipefail
STATE=${STATE:-/var/lib/expense}
NEW=$1
OLD=$(cat "$STATE/current" 2>/dev/null || true)
docker image inspect "$NEW" >/dev/null 2>&1 || docker pull -q "$NEW"

if /usr/local/bin/app-run "$NEW"; then
  echo "$NEW" > "$STATE/current"
  if [ -n "$OLD" ]; then echo "$OLD" > "$STATE/previous"; fi
  echo "Deployed ${NEW##*:}"
  # keep only the running and previous images so the disk does not fill up
  docker images "${NEW%:*}" --format '{{.Repository}}:{{.Tag}}' \
    | grep -vxF -e "$NEW" -e "${OLD:-$NEW}" | xargs -r docker rmi >/dev/null 2>&1 || true
else
  echo "Health check FAILED for ${NEW##*:}"
  if [ -n "$OLD" ]; then /usr/local/bin/app-run "$OLD" && echo "Rolled back to ${OLD##*:}"; fi
  exit 1
fi
DEPLOY

cat > /usr/local/bin/app-rollback <<'ROLLBACK'
#!/bin/bash
set -euo pipefail
STATE=${STATE:-/var/lib/expense}
if [ ! -s "$STATE/previous" ]; then echo "No previous release"; exit 1; fi
PREVIOUS=$(cat "$STATE/previous")
CURRENT=$(cat "$STATE/current")
if /usr/local/bin/app-run "$PREVIOUS"; then
  echo "$PREVIOUS" > "$STATE/current"
  echo "$CURRENT" > "$STATE/previous"
  echo "Now serving ${PREVIOUS##*:}"
else
  echo "Previous release failed; restoring ${CURRENT##*:}"
  /usr/local/bin/app-run "$CURRENT"
  exit 1
fi
ROLLBACK

chmod +x /usr/local/bin/app-run /usr/local/bin/app-deploy /usr/local/bin/app-rollback
