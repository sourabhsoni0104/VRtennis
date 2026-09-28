class_name CourtGeometry
extends RefCounted

enum Surface { HARD, CLAY, GRASS }

var surface: Surface
var doubles: bool


func _init(court_surface: Surface = Surface.HARD, use_doubles_lines: bool = false) -> void:
	surface = court_surface
	doubles = use_doubles_lines


func half_width() -> float:
	return CourtConstants.DOUBLES_HALF_WIDTH if doubles else CourtConstants.SINGLES_HALF_WIDTH


func vertical_cor() -> float:
	match surface:
		Surface.CLAY:
			return CourtConstants.CLAY_VERTICAL_COR
		Surface.GRASS:
			return CourtConstants.GRASS_VERTICAL_COR
		_:
			return CourtConstants.HARD_VERTICAL_COR


func friction() -> float:
	match surface:
		Surface.CLAY:
			return CourtConstants.CLAY_FRICTION
		Surface.GRASS:
			return CourtConstants.GRASS_FRICTION
		_:
			return CourtConstants.HARD_FRICTION


func rolling_deceleration() -> float:
	match surface:
		Surface.CLAY:
			return CourtConstants.CLAY_ROLLING_DECELERATION
		Surface.GRASS:
			return CourtConstants.GRASS_ROLLING_DECELERATION
		_:
			return CourtConstants.HARD_ROLLING_DECELERATION


func net_height(x: float) -> float:
	if absf(x) > CourtConstants.NET_POST_X:
		return 0.0
	var ratio: float = clampf(absf(x) / CourtConstants.NET_POST_X, 0.0, 1.0)
	return lerpf(CourtConstants.NET_CENTRE_HEIGHT, CourtConstants.NET_POST_HEIGHT, ratio)


func is_landing_in_bounds(point: Vector3) -> bool:
	
	var distance_past_x: float = maxf(absf(point.x) - half_width(), 0.0)
	var distance_past_z: float = maxf(
		absf(point.z) - CourtConstants.HALF_COURT_LENGTH,
		0.0
	)
	return Vector2(distance_past_x, distance_past_z).length() <= CourtConstants.BALL_RADIUS


func landing_zone(point: Vector3) -> StringName:
	if not is_landing_in_bounds(point):
		return &"out"
	if absf(point.z) <= CourtConstants.SERVICE_LINE_DISTANCE + CourtConstants.BALL_RADIUS:
		var end_name: String = "host" if point.z >= 0.0 else "guest"
		var side_name: String = "right" if point.x >= 0.0 else "left"
		return StringName(end_name + "_service_" + side_name)
	return &"host_backcourt" if point.z >= 0.0 else &"guest_backcourt"
