#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
#  AniStream ani-cli Proxy
#  Wraps ani-cli to expose a tiny HTTP API consumed by the frontend.
#
#  Requirements:
#    - ani-cli  (https://github.com/pystardust/ani-cli)
#    - mpv      (ani-cli dependency)
#    - nc / ncat  OR  python3  (for the HTTP server)
#
#  Usage:
#    chmod +x proxy.sh
#    ./proxy.sh
#
#  The proxy listens on http://localhost:7999
#  Endpoint:  GET /stream?anime=<name>&ep=<number>
#  Returns:   { "url": "<stream-url>", "title": "<title>", "ep": <ep> }
# ─────────────────────────────────────────────────────────────────────────────

PORT=7999

# Check ani-cli exists
if ! command -v ani-cli &>/dev/null; then
  echo "❌  ani-cli not found. Install it: https://github.com/pystardust/ani-cli"
  exit 1
fi

echo "🎌  AniStream Proxy starting on http://localhost:${PORT}"
echo "    Ctrl+C to stop."
echo

# ── Python-based HTTP proxy (more reliable cross-platform) ──
python3 - <<'PYEOF'
import http.server, urllib.parse, subprocess, json, sys, os

PORT = 7999

class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        print(f"  → {self.path}")

    def send_cors(self):
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")

    def do_OPTIONS(self):
        self.send_response(200)
        self.send_cors()
        self.end_headers()

    def do_GET(self):
        parsed = urllib.parse.urlparse(self.path)
        params = urllib.parse.parse_qs(parsed.query)

        if parsed.path != "/stream":
            self.send_response(404)
            self.end_headers()
            return

        anime = params.get("anime", [""])[0]
        ep    = params.get("ep",    ["1"])[0]

        if not anime:
            self._json(400, {"error": "Missing anime param"})
            return

        print(f"  🔍  Fetching: '{anime}' ep {ep}")

        # Run ani-cli to get direct stream URL
        # -q 0 = best quality, --dub or --sub flag can be added
        try:
            result = subprocess.run(
                ["ani-cli", anime, "-e", ep, "--skip-title", "-q", "0", "--stdout"],
                capture_output=True, text=True, timeout=30
            )
            url = result.stdout.strip().split("\n")[0]
            if url.startswith("http"):
                self._json(200, {"url": url, "anime": anime, "ep": int(ep)})
            else:
                # Fallback: try getting mpv-readable URL
                result2 = subprocess.run(
                    ["ani-cli", anime, "-e", ep, "-q", "0", "--mp4"],
                    capture_output=True, text=True, timeout=30
                )
                url2 = result2.stdout.strip().split("\n")[0]
                if url2.startswith("http"):
                    self._json(200, {"url": url2, "anime": anime, "ep": int(ep)})
                else:
                    self._json(502, {"error": "Could not extract stream URL", "raw": result.stdout[:200]})
        except subprocess.TimeoutExpired:
            self._json(504, {"error": "ani-cli timed out"})
        except FileNotFoundError:
            self._json(500, {"error": "ani-cli not found in PATH"})
        except Exception as e:
            self._json(500, {"error": str(e)})

    def _json(self, code, data):
        body = json.dumps(data).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", len(body))
        self.send_cors()
        self.end_headers()
        self.wfile.write(body)

with http.server.HTTPServer(("localhost", PORT), Handler) as srv:
    srv.serve_forever()
PYEOF
