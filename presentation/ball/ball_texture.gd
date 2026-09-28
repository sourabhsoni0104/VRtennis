class_name BallTexture
extends RefCounted




const WIDTH: int = 512
const HEIGHT: int = 256






const SEAM_A: float = 0.75
const SEAM_B: float = 0.25
const SEAM_C: float = 0.8660254


const SEAM_HALF_WIDTH_PIXELS: float = 3.5
const SEAM_STEPS: int = 3000



const FELT_NOISE_AMOUNT: float = 0.055
const FELT_NOISE_SEED: int = 0x62616c6c


static func create() -> ImageTexture:
	var image := Image.create(WIDTH, HEIGHT, true, Image.FORMAT_RGB8)
	_fill_felt(image)
	_draw_seam(image)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func _fill_felt(image: Image) -> void:
	var rng := DeterministicRng.new(FELT_NOISE_SEED)
	for y in range(HEIGHT):
		for x in range(WIDTH):
			var shade: float = 1.0 + (rng.next_float() - 0.5) * FELT_NOISE_AMOUNT
			image.set_pixel(x, y, CourtMaterials.BALL_YELLOW * shade)


static func _draw_seam(image: Image) -> void:
	for step in range(SEAM_STEPS):
		var t: float = TAU * float(step) / float(SEAM_STEPS)
		var point := Vector3(
			SEAM_A * cos(t) + SEAM_B * cos(3.0 * t),
			SEAM_C * sin(2.0 * t),
			SEAM_A * sin(t) - SEAM_B * sin(3.0 * t)
		)
		var u: float = atan2(point.z, point.x) / TAU + 0.5
		var v: float = acos(clampf(point.y, -1.0, 1.0)) / PI
		_stamp(image, u * float(WIDTH), v * float(HEIGHT))





static func _stamp(image: Image, centre_x: float, centre_y: float) -> void:
	var reach: int = int(ceil(SEAM_HALF_WIDTH_PIXELS))
	for offset_y in range(-reach, reach + 1):
		var y: int = int(round(centre_y)) + offset_y
		if y < 0 or y >= HEIGHT:
			continue
		for offset_x in range(-reach, reach + 1):
			var distance: float = Vector2(
				float(int(round(centre_x)) + offset_x) - centre_x,
				float(y) - centre_y
			).length()
			if distance > SEAM_HALF_WIDTH_PIXELS:
				continue
			
			var x: int = posmod(int(round(centre_x)) + offset_x, WIDTH)
			
			
			var edge: float = distance / SEAM_HALF_WIDTH_PIXELS
			image.set_pixel(
				x, y, CourtMaterials.BALL_SEAM_WHITE.lerp(CourtMaterials.BALL_YELLOW, edge * edge)
			)
