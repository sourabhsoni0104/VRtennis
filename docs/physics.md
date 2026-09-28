# Ball physics

`BallSim.step` advances a mutable `BallState` with semi-implicit Euler. Production
simulation calls it with `CourtConstants.FIXED_DT` (1/120 second). The force model,
court dimensions, and material values come directly from Section 5 of
`Tennis.md`.

Air drag opposes velocity. Magnus force uses `spin × velocity`, so positive
X-axis topspin on a shot toward positive Z bends the ball downward. Spin decays
by 5 percent per second in flight.

Ground contact is sub-stepped to the interpolated contact point. The tangential
impulse uses the surface velocity at the bottom of a solid sphere and is capped
by the surface friction coefficient. Angular velocity retains 70 percent after
the contact impulse.

Spin is stored as a world-space angular-velocity vector. This supports all three
physical effects without shot-specific trajectory code: lateral spin curves the
ball sideways, topspin bends it down and reduces forward-speed loss at contact,
and slice backspin adds lift before checking against court friction. The racket
profiles currently create topspin or backspin around the horizontal axis normal
to shot direction; sidespin is already simulated but awaits an explicit swing
input once serve and stroke controls define it.

Net contact is tested on the segment traversed during a tick. The top five
centimetres use a tick-seeded deterministic 40/60 cord roll; lower contact stops
the ball on the hitter's side.

## Testing

Install GdUnit4 under `addons/gdUnit4`, then run:

```bash
godot --headless -s addons/gdUnit4/bin/GdUnitCmdTool.gd -a tests/physics
```

Known limitations: collision resolution handles one court or net impact per
tick; racket aerodynamics and court coefficients need empirical tuning; floating
point determinism still needs validation across mobile CPU architectures. Slice
and topspin behavior is physically distinct and regression-tested, but measured
court data is still needed to tune the friction values.

## Reference trajectories

At 120 Hz, the specified force model currently produces these first-contact
positions from the examples in `Tennis.md` (all shots travel toward positive Z):

| Shot | Start | First ground contact |
|---|---:|---:|
| 40 m/s flat, 4 degrees, 300 rpm | `(0, 1, -11.885)` | `z ≈ 11.5 m` |
| 34 m/s topspin, 9 degrees, 3200 rpm | `(0, 1, -11.885)` | `z ≈ 11.7 m` |
| 45 m/s serve, -6 degrees, 300 rpm | `(0, 2.8, -11.885)` | `z ≈ 5.1 m` |

The topspin result conflicts with the prose expectation that it lands two metres
inside the service line. This is tracked in `docs/decisions.md`; changing the
force model silently would violate the supplied constants.
