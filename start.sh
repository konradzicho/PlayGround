#!/usr/bin/env bash
set -euo pipefail
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"
PORT="${PORT:-3000}"
[[ "$PORT" =~ ^[0-9]+$ ]] || { echo "PORT must be numeric: $PORT" >&2; exit 1; }

# This project is dependency-free static HTML. Building publishes the source page
# into a project-local static directory; no worker temp directory holds app files.
/usr/bin/time -p mkdir -p "$PROJECT_DIR/dist"
/usr/bin/time -p cp "$PROJECT_DIR/app/index.html" "$PROJECT_DIR/dist/index.html"

WEB_META_DIR="${OPENCODE_WEB_DIR:-/home/runner/work/_temp/omgithub-web}"
/usr/bin/time -p mkdir -p "$WEB_META_DIR"
PROJECT_DIR="$PROJECT_DIR" WEB_META_DIR="$WEB_META_DIR" /usr/bin/time -p node -e 'const fs=require("node:fs"); const path=require("node:path"); const data={project:process.env.PROJECT_DIR,directory:path.resolve(process.env.PROJECT_DIR,"dist")}; fs.writeFileSync(path.join(process.env.WEB_META_DIR,"deployment-output.json"),JSON.stringify(data));'

# Keep the server in the foreground for the controller-owned tmux lifecycle.
cd "$PROJECT_DIR/dist"
exec /usr/bin/time -p python3 -m http.server "$PORT" --bind 0.0.0.0
