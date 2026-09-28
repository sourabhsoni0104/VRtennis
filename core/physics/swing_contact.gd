class_name SwingContact
extends RefCounted







enum Region { MISS, SWEET_SPOT, OUTER_STRINGS, FRAME }

var region: Region
var point: Vector3
var offset: Vector2
var fraction: float
var bed_velocity: Vector3
var pose: RacketPose


func _init(
	contact_region: Region = Region.MISS,
	contact_point: Vector3 = Vector3.ZERO,
	bed_offset: Vector2 = Vector2.ZERO,
	step_fraction: float = 0.0,
	contact_bed_velocity: Vector3 = Vector3.ZERO,
	contact_pose: RacketPose = null
) -> void:
	region = contact_region
	point = contact_point
	offset = bed_offset
	fraction = step_fraction
	bed_velocity = contact_bed_velocity
	pose = contact_pose


func occurred() -> bool:
	return region != Region.MISS


static func miss() -> SwingContact:
	return SwingContact.new()
