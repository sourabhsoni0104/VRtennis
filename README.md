# CourtSide

A tennis game for the desktop and for Meta Quest, built with Godot 4.3 and typed
GDScript. The ball obeys real drag, spin and bounce, so topspin dips and kicks,
slice stays low, and clay plays slower than grass.

![Serving on the hard court](docs/images/serve.png)

![The same match on clay](docs/images/clay.png)

The full specification is in [`Tennis.md`](Tennis.md).

## What works now

A full singles match against five levels of opponent, on hard, clay or grass, in
a headset or on a desktop. The desktop version has a menu, pause, a score strip,
match statistics and a marker that shows where the ball will land.

- **Ball physics** (`core/physics/`): gravity, drag, Magnus lift, spin decay,
  a solid-sphere bounce model that makes topspin skid and slice check, net cord
  and net stop. Deterministic, fixed 120 Hz, no wall clock.
- **Scoring** (`core/rules/`): points, deuce and advantage, no-ad, games, sets,
  tiebreaks including the 1-2-2 serve pattern, super tiebreak final set, lets,
  faults and double faults, change of ends.
- **Swing** (`core/physics/racket_swing.gd`): the racket you are holding is
  swept against the ball each tick. Head speed sets power, distance from the
  sweet spot sets miss-hit error, the face sets direction, and the path of the
  swing decides whether the ball comes off flat, with topspin, or sliced.
- **Bot** (`tools/bot_player.gd`): difficulty 1 to 5. It predicts the ball
  through the real integrator, moves, serves, and picks shots.
- **Sound** (`presentation/audio/`): hits, bounces, net, fence, calls and a crowd
  that gets louder in long rallies, all generated in code.
- **Presentation** (`presentation/`): court, net, racket, ball, fence and
  scoreboard, all generated in code at ITF dimensions.

## Playing

```bash
godot                     # open the editor and run game/main.tscn
```

**Desktop.** `W`/`A`/`S`/`D` move, left click hits topspin when the
ball is within reach. `E` hits a slice, `F` a lob and `C` a drop shot. Hold `space`
to build pace on a serve and let go to hit it: past the mark on the bar the serve
can miss. Move the mouse to position the racket and aim: left/right
steers the return or places the serve, up adds loft. Hold `shift` to sprint
(7 m/s instead of a 5.2 m/s jog); it drains the stamina bar in the bottom-left,
which recovers slowly in play and fully between points, and an emptied bar
locks sprint until it has partly refilled. Tap `Q` or right click as the
opponent strikes the ball to split step: within a quarter second either side of
their contact you get 15% more acceleration for 0.4 s. `escape` pauses.

**Headset.** Move with the left thumbstick (push forward to approach the net),
swing and angle the tracked racket to return, and press either trigger when the
scoreboard prompts you to serve. Hold the right thumbstick left/right while
serving to place the ball inside the service box. The racket flexes briefly on
contact, and a blocked ball rebounds even from a short swing. With hand tracking, the racket follows your
right hand, pinch right thumb and index finger to serve, and pinch the left hand
to walk in the direction you are looking. Press B or Y to switch racket hands
when using controllers. After the headset gains focus, hold your usual playing
posture briefly: the game calibrates your eye height to 1.65 m from a second of
stable head tracking. Head movement remains physical afterward. Use the Quest's
recenter command to recalibrate after changing between seated and standing play. Set
`XRPlayerRig.racket_grip_rotation_degrees` in the inspector if the controller
grip angle needs adjustment.

The scoreboard stands beside the court and prompts you when it is your serve.
In a headset, change the opponent with `Main.bot_level` (1 to 5) in the inspector.

## Tests

```bash
godot --headless -s addons/gdUnit4/bin/GdUnitCmdTool.gd \
  --ignoreHeadlessMode -a tests
```

More than 280 cases across physics, rules, the swing solver, the bot, the built geometry,
and an end-to-end suite that drives the real scene and checks that points are
actually scored.

## Looking at it

Rendering is verified by capturing stills, since the dummy headless renderer
draws nothing:

```bash
godot --path . --resolution 1280x720 --rendering-driver opengl3 \
  -s tools/capture_shot.gd
```

## Quest build

```bash
mkdir -p builds
godot --headless --path . --export-debug "Meta Quest" \
  builds/CourtSide-Quest-debug.apk
```

With developer mode and USB debugging enabled on a connected Quest:

```bash
./tools/install_quest.sh
```

## Not built yet

LAN multiplayer (`net/` in Section 4.3 of the spec) is the next slice: discovery,
session, replication and prediction. The pieces it depends on are in place: the
simulation is deterministic and integer-ticked, the scoring engine is pure and
serialisable, and the human end of the court is already the host end.
