# core/rules — scoring and officiating

## What it does

`ScoreEngine` is the authoritative tennis rulebook. The host feeds it
`PointEvent`s observed by the simulation and it returns `RuleOutcome`s and
mutates a `MatchState`. It is pure logic: no `Node`, no wall clock, no
randomness, and it imports nothing outside `core/`.

```gdscript
var engine := ScoreEngine.new(MatchConfig.new(3, false, true))
engine.apply(PointEvent.ball_hit(engine.state.current_server()))
engine.apply(PointEvent.ball_bounced(engine.required_service_zone(), true))
var outcomes := engine.apply(PointEvent.ball_dead(PointEvent.CAUSE_NOT_RETURNED))
```

Zone names are exactly the StringNames `CourtGeometry.landing_zone` emits.
`ScoreEngine.required_service_zone()` returns the single zone a legal serve may
land in right now.

## Outcome ordering

One event can cascade. `apply` always returns outcomes in this order:

1. the serve verdict — `FAULT`, `DOUBLE_FAULT` or `LET_REPLAY`
2. `POINT_TO`
3. `GAME`
4. `SET`
5. `MATCH`
6. `TIEBREAK_START`
7. `CHANGE_ENDS` (suppressed once the match is over)

## Sides, ends and player ids

Side 0 is the host side, side 1 the guest side. Even player ids belong to the
host side, odd ids to the guest side, so in singles a player id *is* a side
index. Zones are geometric, and teams swap halves on a change of ends;
`MatchState.ends_swapped` with `end_of_side()` / `side_at_end()` maps between
the two.

## Match state

`MatchState` is plain copyable data — points, games, sets, completed sets,
server and serving court, tiebreak flags, plus this rally's bounce and hit
counters. `copy()`, `to_dict()` and `from_dict()` exist so `net/` can replicate
it without reaching into the engine.

## How to test

```bash
godot --headless -s addons/gdUnit4/bin/GdUnitCmdTool.gd --ignoreHeadlessMode -a tests/rules
```

## Known limitations

- `LineJudge` (Section 4.2) is not implemented here; line calls arrive as the
  `zone` and `in` fields of `BALL_BOUNCED`, and foot faults as `SERVE_FAULT`.
- Doubles serving order and receiving sides are held in `MatchState.serve_order`
  and `MatchState.deuce_court_receiver`. The engine keeps them fixed for the
  whole match; letting a pair re-choose at the start of each set is a lobby/UI
  concern that has not been wired up.
- `no_ad_receiver_side` must be set by the caller before the sudden-death point
  is served; the engine has no way to ask the receiver.
- A best-of-one match configured with `super_tiebreak_final_set` starts directly
  in the super tiebreak, since its only set is the deciding one.
