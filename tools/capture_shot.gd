extends SceneTree














var _frames: int = 0
var _main: Node
var _shots: Array = []


func _initialize() -> void:
	_main = load("res://game/main.tscn").instantiate()
	root.add_child(_main)
	_shots = [
		{"at": 90, "name": "01_broadcast", "pos": Vector3(0, 3.05, 17.3), "rot": Vector3(-14, 0, 0)},
		{"at": 120, "name": "02_baseline_eye", "pos": Vector3(0.4, 1.65, 12.6), "rot": Vector3(-6, 0, 0)},
		{"at": 150, "name": "03_net_detail", "pos": Vector3(1.6, 1.15, 3.2), "rot": Vector3(-8, 14, 0)},
		{"at": 180, "name": "04_court_wide", "pos": Vector3(12.0, 9.0, 20.0), "rot": Vector3(-24, 26, 0)},
		{"at": 210, "name": "05_racket_close", "pos": Vector3(0.0, 1.3, 12.0), "rot": Vector3(-10, 0, 0)},
		{"at": 240, "name": "06_far_end", "pos": Vector3(0, 2.2, -14.5), "rot": Vector3(-8, 180, 0)},
	]


func _process(_delta: float) -> bool:
	_frames += 1
	var camera: Camera3D = _main.get_node("DesktopCamera")
	for shot in _shots:
		if _frames == int(shot["at"]) - 2:
			camera.position = shot["pos"]
			camera.rotation_degrees = shot["rot"]
		if _frames == int(shot["at"]):
			var image: Image = root.get_texture().get_image()
			image.save_png("user://%s.png" % shot["name"])
			print("saved ", shot["name"], "  cam=", camera.position)
	return _frames > 260
