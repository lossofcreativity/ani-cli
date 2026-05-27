# AniStream — ani-cli Web Frontend

A HiAnime-style anime streaming website that uses **ani-cli** as the backend to fetch real stream URLs.

## Features
- 🎌 HiAnime-inspired dark UI
- ⏭ Auto-skip intro (first 90 seconds, toggleable)
- 📋 Episode sidebar with filter
- 🎬 Server selector (SUB / DUB / RAW)
- 🔍 Anime search
- ⬅️➡️ Prev / Next episode navigation
- 📺 Demo mode when proxy isn't running (uses Big Buck Bunny)

---

## Setup

### 1. Install ani-cli

```bash
# macOS
brew install ani-cli

# Arch Linux
yay -S ani-cli

# Manual (all platforms)
git clone https://github.com/pystardust/ani-cli
cd ani-cli
sudo make install
```

### 2. Start the proxy

```bash
chmod +x proxy.sh
./proxy.sh
# Listens on http://localhost:7999
```

### 3. Open the site

Open `index.html` in your browser directly (file://) or serve it:

```bash
# Simple Python server
python3 -m http.server 8080
# Then open http://localhost:8080
```

---

## How It Works

1. You click an anime card → `openAnime()` is called
2. The frontend fetches `http://localhost:7999/stream?anime=<title>&ep=<ep>`
3. The proxy runs `ani-cli "<title>" -e <ep> -q 0 --stdout` to get the direct `.m3u8` / `.mp4` stream URL
4. The URL is set as `<video src="...">` and playback starts
5. Auto-skip fires at `t >= 5s` and jumps to `t = 95s` (90-second intro window)

---

## Auto-Skip Intro

The toggle in the UI controls whether intro skip is automatic or manual.

- **ON** (default): intro is skipped at the 5-second mark automatically
- **OFF**: a "⏭ Skip Intro" button appears during the intro window; you click it

The intro window (`introStart` / `introEnd`) can be adjusted in `index.html`:

```js
let introStart = 5;   // seconds when intro begins
let introEnd   = 95;  // seconds when intro ends (skip to here)
```

---

## Proxy API

| Endpoint | Params | Returns |
|---|---|---|
| `GET /stream` | `anime=<str>`, `ep=<int>` | `{ url, anime, ep }` or `{ error }` |

---

## Notes

- ani-cli pulls streams from various providers (gogoanime, etc.) — availability varies
- Use a VPN if streams are geo-blocked in your region
- The frontend works standalone with demo video if no proxy is running
