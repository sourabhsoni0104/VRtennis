class_name LandingMarker
extends MeshInstance3D

## A ring where the incoming ball will bounce. It turns yellow when the ball can be hit.

const LOOK_AHEAD_TICKS: int = 480
const LIFT: float = 0.012

var _material: StandardMaterial3D


func _ready() -> void:
	name = "LandingMarker"
	var ring := TorusMesh.new()
	ring.inner_radius = 0.27
	ring.outer_radius = 0.34
	ring.rings = 40
	ring.ring_segments = 6
	mesh = ring
	scale.y = 0.08
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_override = _material
	visible = false


## Where the ball will first bounce, or Vector3.INF when it will not reach the given end.
static func predict(ball: BallState, court: CourtGeometry, end_sign: float) -> Vector3:
	var sim: BallState = ball.duplicate_state()
	for tick in range(LOOK_AHEAD_TICKS):
		var event: BallEvent = BallSim.step(sim, CourtConstants.FIXED_DT, court)
		if event.type == BallEvent.Type.BOUNCE:
			return event.pos if signf(event.pos.z) == signf(end_sign) else Vector3.INF
		if event.type in [BallEvent.Type.OUT_OF_PLAY, BallEvent.Type.FENCE, BallEvent.Type.NET_STOP]:
			break
	return Vector3.INF


func aim(ball: BallState, court: CourtGeometry, end_sign: float) -> void:
	var spot: Vector3 = predict(ball, court, end_sign)
	visible = spot.is_finite()
	if visible:
		position = Vector3(spot.x, LIFT, spot.z)
		set_hittable(false)


func set_hittable(ready_to_hit: bool) -> void:
	_material.albedo_color = Color(UiKit.BALL, 1.0) if ready_to_hit else Color(1.0, 1.0, 1.0, 0.75)
