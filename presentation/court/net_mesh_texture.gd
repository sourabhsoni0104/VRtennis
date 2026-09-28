class_name NetMeshTexture
extends RefCounted





















const CELLS_PER_TILE: int = 4
const PIXELS_PER_CELL: int = 64
const TILE_PIXELS: int = CELLS_PER_TILE * PIXELS_PER_CELL



const CORD_THICKNESS: float = 0.0025
const KNOT_THICKNESS: float = 0.0042



const CORD_SHADE: float = 1.0
const KNOT_SHADE: float = 0.74

const BYTES_PER_TEXEL: int = 4



static func tile_size_metres() -> float:
	return float(CELLS_PER_TILE) * CourtVisualConstants.NET_SQUARE_SIZE



static func tiling_for_panel(panel_width: float, panel_height: float) -> Vector2:
	var tile: float = tile_size_metres()
	return Vector2(panel_width / tile, panel_height / tile)









static func create_texture() -> ImageTexture:
	var data := PackedByteArray()
	var size: int = TILE_PIXELS
	var target_coverage: float = -1.0
	while size >= 1:
		var level: PackedByteArray = _rasterise_level(size)
		if target_coverage < 0.0:
			target_coverage = _mean_alpha(level)
		else:
			_rescale_alpha(level, target_coverage)
		data.append_array(level)
		size >>= 1
	var image: Image = Image.create_from_data(
		TILE_PIXELS,
		TILE_PIXELS,
		true,
		Image.FORMAT_RGBA8,
		data
	)
	return ImageTexture.create_from_image(image)





static func _rasterise_level(size: int) -> PackedByteArray:
	var texels_per_cell: float = float(size) / float(CELLS_PER_TILE)
	var cord_half: float = _half_width_texels(CORD_THICKNESS, texels_per_cell)
	var knot_half: float = _half_width_texels(KNOT_THICKNESS, texels_per_cell)

	var bytes := PackedByteArray()
	bytes.resize(size * size * BYTES_PER_TEXEL)
	var offset: int = 0
	for row in range(size):
		var cell_v: float = (float(row) + 0.5) / texels_per_cell
		var distance_v: float = absf(cell_v - roundf(cell_v)) * texels_per_cell
		for column in range(size):
			var cell_u: float = (float(column) + 0.5) / texels_per_cell
			var distance_u: float = absf(cell_u - roundf(cell_u)) * texels_per_cell
			
			
			var cord: float = maxf(
				_coverage(distance_u, cord_half),
				_coverage(distance_v, cord_half)
			)
			var knot: float = minf(
				_coverage(distance_u, knot_half),
				_coverage(distance_v, knot_half)
			)
			var alpha: float = maxf(cord, knot)
			var shade: float = lerpf(CORD_SHADE, KNOT_SHADE, knot)
			var level: int = int(roundf(clampf(shade, 0.0, 1.0) * 255.0))
			bytes[offset] = level
			bytes[offset + 1] = level
			bytes[offset + 2] = level
			bytes[offset + 3] = int(roundf(clampf(alpha, 0.0, 1.0) * 255.0))
			offset += BYTES_PER_TEXEL
	return bytes


static func _mean_alpha(level: PackedByteArray) -> float:
	var total: int = 0
	var index: int = 3
	while index < level.size():
		total += level[index]
		index += BYTES_PER_TEXEL
	var texels: int = level.size() / BYTES_PER_TEXEL
	return float(total) / float(texels * 255) if texels > 0 else 0.0





static func _rescale_alpha(level: PackedByteArray, target_coverage: float) -> void:
	for pass_index in range(3):
		var current: float = _mean_alpha(level)
		if current <= 0.0 or absf(current - target_coverage) < 0.002:
			return
		var gain: float = target_coverage / current
		var index: int = 3
		while index < level.size():
			level[index] = int(clampf(float(level[index]) * gain, 0.0, 255.0))
			index += BYTES_PER_TEXEL












static func _half_width_texels(thickness: float, texels_per_cell: float) -> float:
	var cells: float = thickness / CourtVisualConstants.NET_SQUARE_SIZE
	return 0.5 * cells * texels_per_cell






static func _coverage(distance: float, half_width: float) -> float:
	return clampf(half_width + 0.5 - distance, 0.0, 1.0)
