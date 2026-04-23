# Dice A Million — Co-op Mod

Unofficial 2-player co-op modification for [Dice A Million](https://store.steampowered.com/app/3430340)
(a single-player roguelike dice deckbuilder built in GameMaker Studio 2).

Russian version: [README.ru.md](README.ru.md).

---

## How it works

- Each player runs the game locally. Game state (the hand, the shop, the map) is
  simulated independently on both clients from a shared RNG seed — the TCP relay
  only forwards short JSON frames between paired peers, it never parses game logic.
- Peer dice are injected into the local deckctrl as real `obj_dice` instances with
  a `coop_peer=true` tag, so the vanilla scoring / physics / ring effects run
  unchanged.
- Scoring, pips and cubes use bilateral **DELTA** sync: every pip change on one
  side broadcasts a signed delta, the other side applies it. Deterministic
  symmetric events (round-end quota, menu reset) call `coop_rebase()` right after
  the local mutation to suppress the broadcast, so the cost is only paid once.
- Round-end and shop-exit use explicit barriers (both players must click before
  either one advances). Board-path pick and the map's ROLL/SKIP decision go
  through a vote — matching votes pass, mismatched votes are resolved by a
  deterministic RNG seeded from `runctrl.seed + level` so both clients agree
  without an extra message.
- The co-op round target is **x4** vs. solo (compensates for both players'
  rings contributing to the shared pool).

---

## Repository layout

```
mod/       — GameMaker-side source: patch.csx, gml/*.gml, build.sh
relay/     — Python 3 TCP relay: server.py, systemd unit, smoke test
```

Release builds (`dice-a-million-coop-v*.zip`) are produced by
`mod/build.sh dist` and attached to GitHub Releases.

---

## Quick start for players

You need:

1. A legitimate Steam copy of Dice A Million.
2. Windows 10/11 (the distribution is a .bat-driven installer).
3. Both players on the same mod version.
4. A running relay server — either yours or a public one
   (address is hard-coded into the released build — ask your host, or
   build your own, see below).

Steps:

1. Download the latest `dice-a-million-coop-v*.zip` from the Releases page.
2. Extract anywhere (e.g. `C:\Games\DiceAMillionCoop\`).
3. Double-click `install.bat`. It auto-detects the Steam install of Dice
   A Million and creates a side-by-side "game" folder with the mod
   applied. The original Steam install is not touched.
4. Launch with `run_coop.bat` inside the generated "game" folder.
5. In the main menu: **CO-OP → CREATE ROOM** shows a 6-character code;
   your friend picks **CO-OP → JOIN ROOM** and enters the code (or
   browses open lobbies).
6. Both pick a character, click READY, run starts.

If something crashes, use `run_coop_debug.bat` instead — it captures
stdout/stderr into `coop_log.txt` for bug reports.

---

## Building the mod from source (client side)

### Prerequisites

1. A Steam install of Dice A Million. The build script reads `data.win`
   from it (a backup `data.win.orig` is created on first `install` run).
2. [UndertaleModTool CLI](https://github.com/UnderminersTeam/UndertaleModTool)
   — `UndertaleModCli.exe`. Put it at `tools/utmt_cli/UndertaleModCli.exe`
   or point `UTMT_CLI` at it via env var.
3. Git Bash / MSYS2 (the build script is bash and uses Unix-style paths).
4. PowerShell (only for `build.sh dist`, which uses `Compress-Archive`).

### Configure your relay

Edit [mod/gml/gml_GlobalScript_scr_coop_net.gml](mod/gml/gml_GlobalScript_scr_coop_net.gml)
and replace the placeholder in `coop_relay_host()` with the address of
your relay (hostname or IPv4):

```gml
function coop_relay_host() { return "relay.your-domain.tld"; }
function coop_relay_port() { return 7777; }
```

### Build commands

```bash
cd mod

# Just patch and write build/data.win.patched:
./build.sh

# Patch + mirror the Steam install to a side-by-side folder (default:
# ~/DiceAMillionCoop) with the patched data.win and a launcher:
./build.sh coop

# Package a shippable zip (mod/dist/* + generated data.win + steam_appid.txt):
./build.sh dist

# Paths can be overridden via env vars:
GAME_DIR="/d/Steam/steamapps/common/Dice A Million" \
COOP_DIR="/d/Games/DiceCoop" \
./build.sh coop
```

`build.sh install` overwrites the real Steam install's `data.win`
(creates `data.win.orig` backup first). Only use for local testing.

---

## Running the relay server

The relay is a standalone Python 3 asyncio TCP server. Zero-config: by default
it listens on `0.0.0.0:7777`.

### Direct run (testing)

```bash
cd relay
python3 server.py
```

### systemd unit (production Linux)

```bash
# One-off setup as root:
sudo mkdir -p /opt/multidice-relay
sudo cp relay/server.py /opt/multidice-relay/
sudo cp relay/multidice-relay.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now multidice-relay
sudo systemctl status multidice-relay
```

The unit logs to the journal (`journalctl -u multidice-relay -f`).

Open TCP port **7777** on your firewall / cloud provider.

### Smoke test

With a relay running (locally or remote), verify the pairing flow:

```bash
RELAY_HOST=your.relay.example RELAY_PORT=7777 python3 relay/test_relay.py
```

It opens two connections, creates and joins a room, exchanges a couple
of frames and checks PEER_LEFT on disconnect. Prints `all relay checks
passed` on success.

### Protocol in a nutshell

Length-prefixed framing: `uint32 little-endian` length + UTF-8 JSON
payload. See the docstring at the top of [relay/server.py](relay/server.py)
for the message catalog (HELLO, ROOM, PEER_JOINED, PEER_LEFT, LIST_REQUEST,
LOBBIES, JOIN, ERROR). Anything else is forwarded verbatim between the
two paired peers — the relay is deliberately ignorant of the game layer.

---

## License / credits

- Mod source in this repository is MIT unless stated otherwise.
- The game itself (`data.win`, assets, `dice a million.exe`) is not
  redistributed — users must own the game on Steam. The mod just patches
  their own copy of `data.win` locally.
- Decompilation tooling: [UndertaleModTool](https://github.com/UnderminersTeam/UndertaleModTool).
- Thanks to Everest Games and the Dice A Million community.
