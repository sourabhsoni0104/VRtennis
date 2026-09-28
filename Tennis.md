# CourtSide — LAN Multiplayer Tennis

A realistic 3D tennis game where two to four players on the same Wi‑Fi network find each other automatically and play a full match with physically simulated ball flight, spin, bounce, and racket contact. No accounts, no servers, no internet.

This README is the source of truth for every agent working on the project. Read all of it before touching your module. If something here conflicts with your instinct, this document wins; if this document is silent, pick the simplest option that keeps the game feeling real and write it down in `docs/decisions.md`.

---

## 1. Non‑negotiables

1. **Real physics.** The ball is simulated, not animated. Gravity, air drag, Magnus lift from spin, restitution and friction on bounce, net cord contact. Numbers come from Section 5. Do not fake trajectories with curves or lerps.
2. **Same‑Wi‑Fi multiplayer, zero configuration.** One player taps *Host*, the others tap *Join* and see the host in a list within 2 seconds. No IP typing unless discovery fails.
3. **Feels like tennis.** Timing, footwork, shot selection, and rules all matter. A player who understands real tennis should be rewarded.
4. **Fair under network jitter.** Host is authoritative. Clients predict locally and reconcile. A 60 ms round‑trip must feel invisible; 150 ms must still be playable.
5. **60 FPS on a mid‑range phone from 2022 and any laptop.** Physics runs at a fixed 120 Hz tick; rendering is decoupled.

---

## 2. Stack (decided — do not relitigate)

| Concern | Choice | Why |
|---|---|---|
| Engine | **Godot 4.3+** | Free, built‑in high‑level multiplayer, exports to iOS/Android/macOS/Windows/Linux from one codebase |
| Language | **GDScript** (typed, `@static` where possible) | Fast iteration for agents; C# allowed only for the physics core if profiling proves GDScript too slow |
| Transport | **ENetMultiplayerPeer** (UDP) | Reliable + unreliable channels, built in |
| LAN discovery | Custom **UDP broadcast** on port `47474` | mDNS is flaky across mobile OSes; a 1 Hz JSON beacon is enough |
| Physics | **Custom ball integrator** in `physics/`; Godot's PhysicsServer only for player capsules and static court geometry | Godot's rigid body does not model Magnus/spin decay accurately enough |
| Rendering | Forward+ on desktop, Mobile renderer on phones | Auto‑selected at launch |
| Tests | GdUnit4 | Physics and rules must be unit‑tested |

---

## 3. Repository layout

```
courtside/
├── project.godot
├── README.md                  ← this file
├── docs/
│   ├── decisions.md           ← append‑only log of choices agents make
│   ├── physics.md             ← derivations + tuning notes
│   └── protocol.md            ← wire format, generated from net/messages.gd
├── core/                      ← engine‑agnostic pure logic (no Node inheritance)
│   ├── physics/               ← ball sim, collision, spin
│   ├── rules/                 ← scoring state machine, line calls
│   └── match/                 ← match config, serve rotation, player slots
├── net/                       ← discovery, session, replication, prediction
├── game/                      ← scenes, controllers, camera, input
├── presentation/              ← VFX, SFX, UI, HUD, animations
├── assets/                    ← models, textures, audio (see assets/LICENSES.md)
├── tests/                     ← GdUnit4 suites mirroring core/ and net/
└── tools/                     ← replay viewer, physics tuner, bot player
```

`core/` must never import from `game/`, `net/`, or `presentation/`. It is plain data + functions and must run headless in tests.

---

## 4. Module ownership and interfaces

Each module below is a unit of work for one agent. Build against the interface, not against another agent's in‑progress code. Interfaces are frozen unless the change is logged in `docs/decisions.md` and every dependent agent is notified.

### 4.1 `core/physics` — Ball simulation
**Owns:** `BallState`, `BallSim`, `CourtGeometry`, `RacketContact`.

```gdscript
class_name BallState
var pos: Vector3        # metres, court origin at net centre, +Z toward host baseline
var vel: Vector3        # m/s
var spin: Vector3       # rad/s, world axes (topspin = rotation about +X when hit toward +Z)
var tick: int

class_name BallSim
static func step(s: BallState, dt: float, court: CourtGeometry) -> BallEvent
# Returns NONE, BOUNCE(pos, in_bounds, zone), NET_CORD(pos), NET_STOP, OUT_OF_PLAY

class_name RacketContact
static func hit(ball: BallState, swing: SwingParams) -> BallState
# Deterministic. Same inputs → same output on every machine. Integer tick, no wall clock.
```

**Deliverables:** deterministic integrator (semi‑implicit Euler at 120 Hz), bounce model, net model, racket model, `tests/physics/` with ≥ 20 cases including known real‑world trajectories from `docs/physics.md`.

### 4.2 `core/rules` — Scoring and officiating
**Owns:** `MatchState`, `ScoreEngine`, `LineJudge`.

```gdscript
class_name ScoreEngine
func apply(event: PointEvent) -> Array[RuleOutcome]
# PointEvent: BALL_BOUNCED(zone, in), BALL_HIT(player_id, hit_count), BALL_DEAD, SERVE_FAULT, LET
# RuleOutcome: POINT_TO(player), FAULT, DOUBLE_FAULT, LET_REPLAY, GAME, SET, MATCH, CHANGE_ENDS, TIEBREAK_START
```

Handles 15/30/40/deuce/advantage, games, sets, 7‑point tiebreak at 6–6, serve rotation (including tiebreak's 1‑2‑2 pattern), change of ends on odd games, singles and doubles court width, doubles serving order. Configurable: best of 1/3/5, no‑ad scoring, super tiebreak final set.

### 4.3 `net/` — Discovery, session, replication
**Owns:** `LanDiscovery`, `Session`, `Replicator`, `Prediction`.

- `LanDiscovery`: host broadcasts `{ "cs":1, "name":..., "port":..., "players":n, "max":m, "version":"x.y" }` every second to `255.255.255.255:47474`. Clients listen and emit `host_found(info)` / `host_lost(info)` after 3 missed beacons. Manual IP entry fallback in UI.
- `Session`: host opens ENet on a random free port in `47500–47599`. Join handshake: `HELLO(version, display_name)` → `WELCOME(player_id, slot, match_config)` or `REJECT(reason)`. Version mismatch rejects.
- `Replicator`: host sends `Snapshot` every tick on the unreliable channel; rule events (`RuleOutcome`) and match config on the reliable channel. Snapshot: `tick, ball: BallState, players: [{id, pos, facing, anim_state, swing_phase}], last_processed_input[id]`.
- `Prediction`: clients send `Input{tick, move: Vector2, swing: SwingParams|null}` every tick. Client simulates its own player and the ball locally, keeps a 1‑second input ring buffer, reconciles on snapshot: rewind to `last_processed_input`, replay. Ball is **always** snapped to host state — never trust local ball on divergence > 5 cm. Remote players are interpolated 2 ticks behind.

Clock sync: on join, 10 ping samples; client offsets its tick counter to host tick + RTT/2. Re‑sync every 5 s.

### 4.4 `game/` — Player controller, camera, input
**Owns:** `PlayerController`, `SwingSystem`, `CameraRig`, `InputMap`.

- **Movement:** acceleration‑based, max speed 7 m/s, split‑step bonus (tap "ready" as the opponent hits → +15% acceleration for 400 ms). Sprint drains a stamina bar that recovers between points.
- **Swing:** one button press starts a swing; *timing* relative to ball arrival sets power and error, *stick direction at contact* sets aim, *modifier* selects flat / topspin / slice / lob / drop. Contact window is 120 ms; ±20 ms is "clean", outside 60 ms is a mishit (random spin, −40% pace). Missing entirely is a whiff.
- **Serve:** toss on press, hit on second press; a power meter with a sweet spot. Foot fault if the player crosses the baseline before contact.
- **Camera:** behind‑the‑player broadcast style, pitch 22°, follows the ball's Z with damping, never crosses the net. Optional overhead cam for spectators.
- **Input:** gamepad, keyboard, and touch (virtual stick + swing button + spin modifier). Touch layout must be usable one‑handed in landscape.

### 4.5 `presentation/` — VFX, SFX, UI
**Owns:** everything a player sees and hears that isn't the simulation.

- Player rig with blended animations (idle, run, forehand, backhand, serve, volley, overhead, dive) driven by `anim_state` + `swing_phase`; never authoritative.
- Ball trail, shadow, bounce dust, chalk puff on line hits, net shake on cord.
- Audio: racket contact varies by shot type and cleanliness, bounce by surface, crowd murmur that rises on long rallies, umpire voice for calls ("Out", "Let", "Fault", score announcements).
- HUD: score, serve indicator, ball speed on winners, stamina, ping indicator (green < 60 ms, yellow < 120, red above).
- Screens: Title → Host/Join → Lobby (name, slot, court surface, match format, ready) → Match → Result → Rematch.

### 4.6 `tools/`
- `bot_player.gd`: a hittable AI that returns balls and serves, for solo testing and for filling empty slots. Difficulty 1–5.
- `replay_viewer`: loads a `.csreplay` (sequence of inputs + seed) and re‑simulates. Used to reproduce desyncs.
- `physics_tuner`: scene with sliders for drag, lift, COR, friction; plots trajectory.

---

## 5. Physics specification

All units SI. Court coordinate origin at the centre of the net at ground level. +Y up, +Z toward the host's baseline, +X toward the host's right when facing the net.

### 5.1 Court (ITF)
| Item | Value |
|---|---|
| Baseline to net | 11.885 m (court length 23.77 m) |
| Singles width | 8.23 m (sidelines at x = ±4.115) |
| Doubles width | 10.97 m (x = ±5.485) |
| Service line from net | 6.40 m |
| Net height | 0.914 m centre, 1.07 m at posts (x = ±6.4 m for doubles); linear interpolation |
| Line width | 5 cm; ball is IN if any part of its footprint touches the line |

### 5.2 Ball
| Item | Value |
|---|---|
| Mass | 0.057 kg |
| Radius | 0.0335 m |
| Drag coefficient C_d | 0.55 (rises to 0.65 above 4000 rpm spin) |
| Lift coefficient C_l | `0.6 * S / (1 + 2.6 * S)` where `S = r·ω / |v|` (spin parameter) |
| Air density | 1.21 kg/m³ |
| Spin decay | ω decays 5% per second in flight, 30% at each bounce |

Force model per tick:
```
F_gravity = m · (0, -9.81, 0)
F_drag    = -0.5 · ρ · A · C_d · |v| · v
F_magnus  =  0.5 · ρ · A · C_l · |v|² · (ω̂ × v̂)
A = π r²
```
Integrate: `v += (F/m)·dt; pos += v·dt` at dt = 1/120.

### 5.3 Bounce
Detect when `pos.y − r ≤ 0` and `vel.y < 0`. Sub‑step to the exact contact time.

| Surface | Vertical COR e | Friction μ |
|---|---|---|
| Hard | 0.75 | 0.60 |
| Clay | 0.85 | 0.75 |
| Grass | 0.70 | 0.45 |

Bounce update (normal = +Y, tangential components x/z):
```
v_y'  = -e · v_y
v_t'  = v_t − μ · (1 + e) · |v_y| · sign(v_t − r·ω_perp)      # sliding
if sliding stops (v_t' changes sign): use rolling: v_t' = (3·v_t + 2·r·ω_perp) / 5
ω'    = rolling‑consistent, then × 0.7
```
Topspin skids lower and shoots forward; slice sits up and checks. Tests must confirm both.

### 5.4 Net
Segment collision at z = 0. If ball crosses z = 0 with `pos.y − r < net_height(x)`:
- Top 5 cm band → **net cord**: 40% chance dribble over (v_z *= 0.15, v_y = +1.5), 60% fall back. Deterministic via seeded RNG keyed on tick.
- Below band → **net stop**: ball drops on the hitter's side, point ends.

### 5.5 Racket contact
`SwingParams { type, timing_error_ms, aim: Vector2, power: 0..1, player_facing: Vector3 }`

```
base_speed  = { flat: 40, topspin: 34, slice: 28, lob: 18, drop: 10 } m/s × (0.6 + 0.4·power)
serve       = 45 m/s flat, 36 m/s kick (× power); first serve 1.0, second serve capped 0.8
spin_rpm    = { flat: 300, topspin: 3200, slice: -2400 (backspin), lob: 1500, drop: -1800 }
launch_deg  = { flat: 4, topspin: 9, slice: 6, lob: 38, drop: 20 }
timing      = clamp(1 − |timing_error_ms| / 60, 0, 1)
pace        = base_speed × (0.6 + 0.4·timing)
aim_yaw     = aim.x × 25° × (0.5 + 0.5·timing) + gaussian(0, (1−timing)·8°)
launch      = launch_deg + aim.y × 6° + gaussian(0, (1−timing)·4°)
```
Contact height matters: below 0.5 m, launch += 6° and pace −15% (digging it up); above 1.6 m for a non‑serve, treat as overhead: pace +20%, launch −5°.

Reference sanity checks (must pass in tests):
- A 40 m/s flat drive at 4° from the baseline at 1.0 m height lands ≈ 1 m inside the far baseline.
- A 34 m/s topspin at 9° from the same spot lands ≈ 2 m inside the service line and bounces past the baseline.
- A 45 m/s serve from 2.8 m height at −6° lands in the service box.

---

## 6. Game rules to implement

- Points: love, 15, 30, 40, deuce, advantage; no‑ad option (sudden‑death at deuce, receiver chooses side).
- Games and sets: 6 games with 2‑game margin; tiebreak at 6–6 (first to 7, win by 2); optional 10‑point super tiebreak in the final set.
- Serve: two serves; let on net cord that lands in the box (unlimited); fault on wrong box, net, or foot fault; double fault = point to receiver. Serve alternates deuce/ad court each point, server changes each game; tiebreak serves 1‑2‑2 with ends changed every 6 points.
- Change ends after odd games.
- Ball must bounce once maximum on each side; volleys allowed except on serve return.
- Player touching the net or ball touching a player's body = point lost.
- Doubles: wider court, either partner may hit, serving order fixed per set, receiving sides fixed per set.
- Line calls are automatic and final. Show a Hawk‑Eye‑style replay on close calls (< 3 cm from line).

---

## 7. Networking rules of thumb

- **Host is truth.** Only the host runs `ScoreEngine`. Clients render what they are told.
- **Never send floats you can derive.** Send inputs and ticks; snapshot the ball and player transforms only.
- **Bandwidth budget:** ≤ 20 KB/s per client at 120 Hz snapshots. Quantise positions to 1 mm as int32, velocities to 1 cm/s as int16, spin to 10 rpm as int16.
- **Host migration:** out of scope for v1. If the host leaves, everyone returns to the lobby with a clear message.
- **Determinism:** `core/` uses only integer ticks and the seeded RNG in `core/rng.gd`. No `randf()`, no `Time.get_ticks_msec()` inside `core/`.
- **Desync detection:** every 60 ticks the client sends a hash of its predicted local player state; the host logs mismatches > 3 in a row to `user://desync.log` with the replay for that window.

---

## 8. Definition of done (per module)

A module is done when all of these are true:

1. Unit tests in `tests/` pass headless: `godot --headless -s addons/gdUnit4/bin/GdUnitCmdTool.gd -a tests/<module>`.
2. No `core/` file imports from outside `core/`.
3. Public API matches Section 4 exactly, or the deviation is logged in `docs/decisions.md`.
4. A short `docs/<module>.md` exists: what it does, how to test it, known limitations.
5. For `net/` and `game/`: a 10‑minute two‑device session on real Wi‑Fi with no desync log entries and no frame drops below 55 FPS on the weaker device.
6. For `presentation/`: every asset listed in `assets/LICENSES.md` with a licence compatible with distribution.

---

## 9. Build order (dependencies)

```
core/physics ──┐
core/rules   ──┼──► game/ (single‑player vs bot on one device)
core/match   ──┘         │
                         ▼
net/ (discovery, session) ──► net/ (replication, prediction) ──► presentation/ polish
```

Agents on `core/*` and `net/discovery` can start immediately in parallel. `game/` starts once `core/physics` passes its reference checks. `net/replication` starts once `game/` has a playable bot match. Presentation can begin with placeholder capsules from day one and swap in rigs later.

---

## 10. Quick start

```bash
git clone <repo> courtside && cd courtside
# Godot 4.3+ must be on PATH
godot --headless --import            # first import of assets
godot --headless -s addons/gdUnit4/bin/GdUnitCmdTool.gd -a tests/   # all tests
godot                                 # open editor, run game/main.tscn
```

Two‑device test: run on device A, tap **Host**. On device B (same Wi‑Fi), tap **Join**; A appears in the list. Both tap **Ready**.

---

## 11. Conventions

- Typed GDScript everywhere. `snake_case` for functions and variables, `PascalCase` for classes, `SCREAMING_SNAKE` for constants.
- One class per file; file name matches `class_name`.
- No magic numbers in `core/` — every constant lives in `core/constants.gd` with a comment citing Section 5 or a source.
- Commit messages: `module: imperative summary` (e.g. `physics: add rolling-contact bounce model`).
- When you finish a task, append to `docs/decisions.md`: date, module, what you decided, why, what you'd revisit.

---

## 12. Out of scope for v1 (do not build)

Online play, matchmaking, accounts, ranked ladders, cosmetics store, host migration, replays shared between devices, spectator streaming, weather. If a task seems to need one of these, stop and log the question in `docs/decisions.md`.