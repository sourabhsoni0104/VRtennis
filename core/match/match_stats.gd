class_name MatchStats
extends RefCounted

## What happened in a match, counted from the same events the umpire sees.

const MPS_TO_KMH: float = 3.6

var points: Array[int] = [0, 0]
var aces: Array[int] = [0, 0]
var double_faults: Array[int] = [0, 0]
var fastest_serve_kmh: Array[float] = [0.0, 0.0]
var longest_rally: int = 0
var rally_hits: int = 0

var _server: int = CourtConstants.NO_PLAYER


func record_serve(side: int, speed: float) -> void:
	_server = side
	rally_hits = 1
	fastest_serve_kmh[side] = maxf(fastest_serve_kmh[side], speed * MPS_TO_KMH)


func record_hit() -> void:
	rally_hits += 1


func record_point(winner: int) -> void:
	points[winner] += 1
	longest_rally = maxi(longest_rally, rally_hits)
	if rally_hits == 1 and winner == _server:
		aces[winner] += 1
	rally_hits = 0


func record_double_fault(server: int) -> void:
	double_faults[server] += 1
	rally_hits = 0


## Rows of [label, host value, guest value] for the end screen.
func rows() -> Array:
	return [
		["Points won", str(points[0]), str(points[1])],
		["Aces", str(aces[0]), str(aces[1])],
		["Double faults", str(double_faults[0]), str(double_faults[1])],
		["Fastest serve", _speed(0), _speed(1)],
	]


func _speed(side: int) -> String:
	return "%d km/h" % roundi(fastest_serve_kmh[side]) if fastest_serve_kmh[side] > 0.0 else "None"
