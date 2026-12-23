class_name CourtLineTexture
extends RefCounted





















const DEFAULT_IMAGE_WIDTH: int = 2048
const DEFAULT_IMAGE_HEIGHT: int = 4096




const CENTRE_MARK_LENGTH: float = 0.10





const VARIATION_CELLS_X: int = 24
const VARIATION_CELLS_Z: int = 46
const VARIATION_AMPLITUDE: float = 0.022

var field_color: Color = CourtMaterials.COURT_BLUE
## Mown stripes, in metres. Zero leaves the field plain.
var stripe_width: float = 0.0

var _painted_half_width: float
var _painted_half_length: float
var _image_width: int
var _image_height: int


func _init(
	painted_half_width: float = CourtConstants.DOUBLES_HALF_WIDTH + CourtVisualConstants.PAINTED_MARGIN,
	painted_half_length: float = CourtConstants.HALF_COURT_LENGTH + CourtVisualConstants.PAINTED_MARGIN,
	image_width: int = DEFAULT_IMAGE_WIDTH,
	image_height: int = DEFAULT_IMAGE_HEIGHT
) -> void:
	_painted_half_width = painted_half_width
	_painted_half_length = painted_half_length
	_image_width = image_width
	_image_height = image_height



static func create() -> ImageTexture:
	return CourtLineTexture.new().build()


func build() -> ImageTexture:
	var image: Image = _paint_field()
	_draw_markings(image)
	
	
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)





func pixels_per_metre_x() -> float:
	return float(_image_width) / (_painted_half_width * 2.0)


func pixels_per_metre_z() -> float:
	return float(_image_height) / (_painted_half_length * 2.0)




func to_pixel_x(x_metres: float) -> float:
	return (x_metres + _painted_half_width) * pixels_per_metre_x()


func to_pixel_z(z_metres: float) -> float:
	return (z_metres + _painted_half_length) * pixels_per_metre_z()








func _paint_field() -> Image:
	var cells := Image.create(VARIATION_CELLS_X, VARIATION_CELLS_Z, false, Image.FORMAT_RGB8)
	for cell_z in range(VARIATION_CELLS_Z):
		for cell_x in range(VARIATION_CELLS_X):
			var drift: float = (_hash_unit(cell_x, cell_z) - 0.5) * 2.0 * VARIATION_AMPLITUDE
			var shade := field_color
			shade.v = clampf(shade.v * (1.0 + drift), 0.0, 1.0)
			cells.set_pixel(cell_x, cell_z, shade)

	cells.resize(_image_width, _image_height, Image.INTERPOLATE_BILINEAR)
	if stripe_width > 0.0:
		_mow(cells)
	return cells


func _mow(image: Image) -> void:
	var step: int = maxi(1, int(stripe_width * pixels_per_metre_z()))
	var shade := Image.create(_image_width, step, false, Image.FORMAT_RGBA8)
	shade.fill(Color(0.0, 0.0, 0.0, 0.13))
	image.convert(Image.FORMAT_RGBA8)
	for top in range(0, _image_height, step * 2):
		image.blend_rect(shade, Rect2i(0, 0, _image_width, step), Vector2i(0, top))
	image.convert(Image.FORMAT_RGB8)


func _draw_markings(image: Image) -> void:
	var line: float = CourtConstants.LINE_WIDTH
	var doubles: float = CourtConstants.DOUBLES_HALF_WIDTH
	var singles: float = CourtConstants.SINGLES_HALF_WIDTH
	var baseline: float = CourtConstants.HALF_COURT_LENGTH
	var service: float = CourtConstants.SERVICE_LINE_DISTANCE

	
	
	for side in [-1.0, 1.0]:
		_fill_metres(image, side * doubles - side * line, side * doubles, -baseline, baseline)
		_fill_metres(image, side * singles - side * line, side * singles, -baseline, baseline)

	for end in [-1.0, 1.0]:
		
		_fill_metres(image, -doubles, doubles, end * baseline - end * line, end * baseline)
		
		_fill_metres(image, -singles, singles, end * service - end * line, end * service)
		
		
		var mark_outer: float = end * (baseline - line)
		var mark_inner: float = end * (baseline - line - CENTRE_MARK_LENGTH)
		_fill_metres(image, -line * 0.5, line * 0.5, mark_inner, mark_outer)

	
	
	_fill_metres(image, -line * 0.5, line * 0.5, -service, service)




func _fill_metres(
	image: Image, x_a: float, x_b: float, z_a: float, z_b: float
) -> void:
	var x0: int = int(roundf(to_pixel_x(minf(x_a, x_b))))
	var x1: int = int(roundf(to_pixel_x(maxf(x_a, x_b))))
	var z0: int = int(roundf(to_pixel_z(minf(z_a, z_b))))
	var z1: int = int(roundf(to_pixel_z(maxf(z_a, z_b))))
	var rect := Rect2i(x0, z0, maxi(x1 - x0, 1), maxi(z1 - z0, 1))
	image.fill_rect(rect, CourtMaterials.LINE_WHITE)




static func _hash_unit(x: int, z: int) -> float:
	var hashed: int = x * CourtConstants.CONTACT_TICK_HASH + z * CourtConstants.CONTACT_TYPE_HASH
	hashed = (hashed * CourtConstants.RNG_MULTIPLIER + CourtConstants.RNG_INCREMENT) & CourtConstants.RNG_MASK
	return float(hashed) / CourtConstants.RNG_DIVISOR
