extends SceneTree

## Saves stills of the court, the menu and each surface to the user folder.

const SHOTS: Array[Dictionary] = [
	{"at": 60, "name": "01_serve", "open": "_hold_serve"},
	{"at": 75, "name": "10_rally", "open": "_return"},
	{"at": 90, "name": "02_baseline_eye", "pos": Vector3(0.4, 1.65, 12.6), "rot": Vector3(-6, 0, 0)},
	{"at": 120, "name": "03_net_detail", "pos": Vector3(1.6, 1.15, 3.2), "rot": Vector3(-8, 14, 0)},
	{"at": 150, "name": "04_court_wide", "pos": Vector3(12.0, 9.0, 20.0), "rot": Vector3(-24, 26, 0)},
	{"at": 180, "name": "05_clay", "surface": CourtGeometry.Surface.CLAY},
	{"at": 210, "name": "06_grass", "surface": CourtGeometry.Surface.GRASS},
	{"at": 240, "name": "07_menu", "open": "_open_menu"},
	{"at": 270, "name": "08_result", "open": "_show_result"},
	{"at": 300, "name": "09_pause", "open": "_pause"},
]

var _frames: int = 0
var _main: Node


func _initialize() -> void:
	_main = load("res://game/main.tscn").instantiate()
	root.add_child(_main)


func _hold_serve() -> void:
	_main.get("_desktop_player").serve_charge = 0.1


func _return() -> void:
	var ball := BallState.new(Vector3(1.0, 1.2, -9.0), Vector3(1.4, 6.0, 21.0), Vector3(60.0, 0.0, 0.0), 500)
	_main.set("ball", ball)
	_main.set("phase", 2)
	_main.call("_aim_marker")


func _process(_delta: float) -> bool:
	_frames += 1
	var camera: Camera3D = _main.get_node("DesktopCamera")
	for shot in SHOTS:
		if _frames == int(shot["at"]) - 20:
			_main.camera_is_free = shot.has("pos")
			if shot.has("pos"):
				camera.position = shot["pos"]
				camera.rotation_degrees = shot["rot"]
			if shot.has("surface"):
				_main.start_match(3, shot["surface"], 1)
			if shot.has("open"):
				(self if has_method(shot["open"]) else _main).call(shot["open"])
		if _frames == int(shot["at"]):
			root.get_texture().get_image().save_png("user://%s.png" % shot["name"])
			print("saved ", shot["name"])
	return _frames > 310
