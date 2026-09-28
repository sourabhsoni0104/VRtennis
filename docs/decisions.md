# Engineering decisions

This log is append-only. The product specification remains `Tennis.md`.

## 2026-09-16 — Physics — solid-sphere bounce impulse

The bounce implementation computes the velocity of the ball surface at the
ground contact point, then applies the tangential impulse required for rolling,
capped by Coulomb friction. This makes topspin accelerate the bounce and
backspin check it without special-case trajectory code. Revisit after comparing
high-speed footage for each surface.

## 2026-09-16 — Physics — deterministic contact randomness

Mishit and net-cord randomness use a local seeded generator derived only from
simulation inputs and integer tick. This avoids Godot's global RNG and keeps
replays deterministic. Revisit if cross-platform replay tests expose floating
point drift in Gaussian contact error.

## 2026-09-16 — Physics — explicit serve context in swing input

`SwingParams` includes `contact_height` and `second_serve` in addition to the
minimum fields listed in the specification. Contact height is required by the
specified low-ball and overhead adjustments; serve context lets the 80 percent
second-serve power cap apply independently of flat or kick shot selection.

## 2026-09-16 — Physics — preserve specified force model over one reference claim

The specified 34 m/s, 9 degree, 3200 rpm topspin shot lands near the far
baseline when calculated with the specified drag and Magnus equations. It does
not land two metres inside the service line. The implementation preserves the
explicit equations and constants rather than adding an unlisted force. The
trajectory suite records the calculated landing as a regression anchor. Revisit
the reference claim or coefficients with measured trajectory data before tuning.

## 2026-09-16 — Physics — world-space spin vector remains the single spin model

Topspin, slice, and lateral curve all use the existing world-space angular
velocity and the same Magnus/contact equations. Shot types only set initial
velocity and spin; the integrator contains no type-specific trajectory branches.
This keeps arbitrary spin combinations possible for later serve and stroke
controls. Revisit sidespin input after the swing-control data model is defined.

## 2026-09-16 — Rules — PointEvent carries a cause and an offender id

Section 4.2 lists `BALL_DEAD` without parameters, but Section 6 requires the
engine to distinguish "nobody could reach it" from "a player touched the net",
"the ball hit a player's body", and "the serve hit the net and stopped". Those
four verdicts award the point to different sides, and the scoring core cannot
infer them from the physics events alone. `PointEvent` therefore adds a `cause`
StringName (`not_returned`, `net_stop`, `net_touch`, `body_touch`) and an
optional `player_id` naming the offender. Every other event in the frozen list
keeps its specified shape. Revisit if the line judge ends up classifying these
itself and can emit a richer event type instead.

## 2026-09-16 — Rules — RuleOutcome.player identifies the winning side

`POINT_TO(player)` and the GAME/SET/MATCH outcomes name a side, not an
individual, because in doubles a point is won by a pair. Side indices and
singles player ids share one numbering (0 = host side, 1 = guest side, and in
doubles even player ids are the host side), so in singles the field reads
exactly as the specification intends and in doubles it reads as the team.
Revisit if the HUD needs to credit an individual player with a winner.

## 2026-09-16 — Rules — court ends are tracked separately from teams

`CourtGeometry.landing_zone` names zones geometrically (`host_backcourt`,
`guest_service_left`, ...) but Section 6 changes ends after odd games, so a
team's own half of the court moves during a match. `MatchState.ends_swapped`
plus `end_of_side` / `side_at_end` map between the two, and the required
service box is derived from the end the server currently stands at rather than
from their team. This keeps the physics zone vocabulary as the single source of
truth instead of mirroring the world. Revisit if the presentation layer decides
to mirror the scene on a change of ends, which would make this mapping a no-op.

## 2026-09-16 — Rules — MatchState.serving_side is stored as a plain int

Godot 4.3 fails to resolve an exported class member typed with that same
class's own enum from another script (`Could not resolve external class member`).
`serving_side` and `no_ad_receiver_side` therefore hold `MatchState.Side`
values in `int` fields. Revisit when the engine version moves past the
resolver bug.

## 2026-09-16 — Rules — outcome ordering is fixed

One event can end a point, a game, a set and the match at once, so `apply`
returns outcomes in a fixed order: the serve verdict (FAULT, DOUBLE_FAULT or
LET_REPLAY) first, then POINT_TO, GAME, SET, MATCH, TIEBREAK_START, and finally
CHANGE_ENDS. Hosts and clients therefore read the same cascade and can drive
announcements straight from the array. CHANGE_ENDS is suppressed once the match
is over.

## 2026-09-16 — Rules — foot faults and line calls are inputs, not decisions

The scoring core treats a foot fault as a `SERVE_FAULT` event and a line call as
the `in`/`zone` fields of `BALL_BOUNCED`. Detecting either needs player pose or
ball geometry, which belongs to `LineJudge` and the player controller. The
close-call Hawk-Eye replay in Section 6 is presentation work and is not part of
this module.

## 2026-09-16 — Presentation — procedural scene, no binary art

Court, net, racket, ball, fence and surroundings are all generated in code from
`core/constants.gd` and `presentation/visual_constants.gd`, including their
textures. Nothing the player sees is authored as a binary asset. This keeps the
rendered geometry tied to the numbers the simulation uses — the court cannot
drift from the court the ball bounces on — and it keeps the repository free of
art whose licensing Section 8.6 would otherwise require tracking. Revisit if
real modelled player rigs arrive, which is the point where authored assets
start paying for themselves.

## 2026-09-16 — Presentation — the rendered net is derived from the physics net

`game/court_visuals.gd` sagged the net on a quadratic while
`CourtGeometry.net_height` interpolates linearly as Section 5.1 specifies, so
the drawn net and the colliding net disagreed by up to 39 mm mid-span. The
replacement builds its top edge by calling `CourtGeometry.net_height` directly
rather than re-deriving the curve, so the two cannot diverge again.
`tests/presentation/test_scene_assembly.gd` measures the built vertices against
that function as a guard.

## 2026-09-16 — Presentation — netting blends rather than scissors

Alpha-scissor cut-out cannot express a net seen from across a court: it is a
binary test, so as the mip chain averages the twine the net either pops fully
solid or disappears. Forcing the cord opaque in every mip level — the obvious
fix — turns the whole net into a black slab at distance. The webbing now uses
blended alpha (`CourtMaterials.fine_mesh`) with a mip chain rescaled to preserve
mean coverage, so a far net reads as the dark veil it actually is. The fence
windscreen keeps the cut-out material, where hard edges are correct.

## 2026-09-16 — Game — one shot model for VR, desktop and the bot

Section 4.4 describes a button-and-stick swing with timing and a power meter. A
tracked racket already supplies all of that more directly, so `RacketSwing`
measures it from the racket's motion instead of asking for it: head speed
becomes power, distance from the sweet spot becomes `timing_error_ms`, the face
becomes aim, and the swing path chooses the stroke. Desktop drives the same
racket node with the mouse, and the bot fills in the same `SwingParams`. All
three therefore go through `RacketContact.hit`, so there is one shot model and
it stays deterministic across machines, which Section 7 will need when the host
becomes authoritative. Revisit if a gamepad path is added, which would want the
literal Section 4.4 controls.

## 2026-09-16 — Game — racket poses hang off the grip pose, not the aim pose

Controllers were bound to the OpenXR `aim` pose, which points out along the
controller's nose the way a gun barrel does; a held racket follows the `grip`
pose, centred in the closed fist. The action map now binds `grip_pose` and the
rig parents the racket there with no positional offset, because
`TennisRacket`'s own origin is its grip point. The residual rotation between a
Touch controller's grip pose and a comfortable racket angle cannot be measured
without a headset, so it is exposed as
`XRPlayerRig.racket_grip_rotation_degrees` to be tuned on device.

## 2026-09-16 — Game — racket velocity is measured over a window

Physics runs at 120 Hz but a Quest reports hand poses at 72–90 Hz, so about a
third of physics ticks see an unchanged pose. Differencing consecutive ticks
reported zero head speed on those ticks, and since head speed sets shot power
that dropped roughly one swing in three to nothing. `RacketTracker` records only
poses that actually changed and measures velocity across a 40 ms window, with a
staleness cut-off so a released racket does not keep swinging.

## 2026-09-16 — Presentation — procedural audio, no sample files

Audio follows the no-binary-art rule. `CourtAudio` synthesises every effect —
racket contact (clean and mishit), bounce, net cord and net stop, post, fence,
body, umpire chimes, a looping crowd bed and applause — from damped sines and
seeded filtered noise into 16-bit 22.05 kHz mono `AudioStreamWAV`s, once per
process (static cache; about 8 s of audio, ~65 ms to build on a desktop CPU).
Loudness and pitch are varied per play instead of generating variants.
Positional effects share an 8-voice round-robin `AudioStreamPlayer3D` pool.
Calls are chimes first; spoken text via `DisplayServer.tts_speak` is only an
extra, used when the display server supports it, the
`audio/general/text_to_speech` project setting is on, and a voice exists —
Quest normally has none. Revisit if recorded umpire voice is wanted, which would
need an asset licence entry.

## 2026-09-16 — Game — desktop sprint, stamina and split step

Section 4.4's 7 m/s cap is kept as the sprint speed; an ordinary jog tops out
at 5.2 m/s so sprinting is a real choice. Stamina (0..1) drains at 0.25/s while
sprinting and moving, recovers at 0.05/s otherwise, and refills fully via
`DesktopPlayer.recover_stamina()` between points. Emptying it locks sprint until
it recovers past 0.35, so the key cannot be feathered on an empty bar. Split
step compares a ready tap (`Q` or right mouse) with
`notify_opponent_contact()` on a clock advanced by physics ticks, not wall
time, within ±0.25 s; one tap earns at most one +15% / 0.4 s bonus. Values are
first guesses to be tuned in play.
