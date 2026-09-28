class_name RacketStringTexture
extends RefCounted























const TEXTURE_WIDTH: int = 512
const TEXTURE_HEIGHT: int = 768



const MAIN_SPACING: float = 0.0133
const CROSS_SPACING: float = 0.0152


const WEAVE_SHADE: float = 0.68



const EDGE_SHADE: float = 0.72






static func create(half_width: float, half_height: float) -> ImageTexture:
	var radius: float = CourtVisualConstants.RACKET_STRING_RADIUS
	var texel_x: float = 2.0 * half_width / float(TEXTURE_WIDTH)
	var texel_y: float = 2.0 * half_height / float(TEXTURE_HEIGHT)

	var main_count: int = CourtVisualConstants.RACKET_MAIN_STRING_COUNT
	var cross_count: int = CourtVisualConstants.RACKET_CROSS_STRING_COUNT
	var main_centre: float = float(main_count - 1) * 0.5
	var cross_centre: float = float(cross_count - 1) * 0.5

	var pixels := PackedByteArray()
	pixels.resize(TEXTURE_WIDTH * TEXTURE_HEIGHT * 4)

	for row in range(TEXTURE_HEIGHT):
		var world_y: float = half_height - (float(row) + 0.5) * texel_y
		var cross_index: int = clampi(int(round(world_y / CROSS_SPACING + cross_centre)), 0, cross_count - 1)
		var cross_distance: float = absf(world_y - (float(cross_index) - cross_centre) * CROSS_SPACING)
		var cross_coverage: float = _coverage(cross_distance, radius, texel_y)
		var cross_shade: float = _round_shade(cross_distance, radius)
		var row_base: int = row * TEXTURE_WIDTH * 4

		for column in range(TEXTURE_WIDTH):
			var world_x: float = (float(column) + 0.5) * texel_x - half_width
			var main_index: int = clampi(int(round(world_x / MAIN_SPACING + main_centre)), 0, main_count - 1)
			var main_distance: float = absf(world_x - (float(main_index) - main_centre) * MAIN_SPACING)
			var main_coverage: float = _coverage(main_distance, radius, texel_x)
			var main_shade: float = _round_shade(main_distance, radius)

			
			var main_on_top: bool = (main_index + cross_index) % 2 == 0
			var top_coverage: float = main_coverage if main_on_top else cross_coverage
			var top_shade: float = main_shade if main_on_top else cross_shade
			var under_coverage: float = cross_coverage if main_on_top else main_coverage
			var under_shade: float = cross_shade if main_on_top else main_shade

			
			
			var top_distance: float = main_distance if main_on_top else cross_distance
			var shadow: float = 1.0 - smoothstep(radius, radius * 3.5, top_distance)
			var under_visible: float = under_coverage * (1.0 - top_coverage)
			var alpha: float = top_coverage + under_visible
			var luminance: float = 1.0
			if alpha > 0.0001:
				var under_lit: float = under_shade * lerpf(1.0, WEAVE_SHADE, shadow)
				luminance = (top_coverage * top_shade + under_visible * under_lit) / alpha

			
			var nx: float = world_x / half_width
			var ny: float = world_y / half_height
			if nx * nx + ny * ny > 1.0:
				alpha = 0.0

			var offset: int = row_base + column * 4
			var level: int = clampi(int(round(luminance * 255.0)), 0, 255)
			pixels[offset] = level
			pixels[offset + 1] = level
			pixels[offset + 2] = level
			pixels[offset + 3] = clampi(int(round(alpha * 255.0)), 0, 255)

	var image := Image.create_from_data(TEXTURE_WIDTH, TEXTURE_HEIGHT, false, Image.FORMAT_RGBA8, pixels)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)




static func _coverage(distance: float, radius: float, texel: float) -> float:
	var soft: float = maxf(texel * 0.5, 0.00001)
	return 1.0 - smoothstep(radius - soft, radius + soft, distance)



static func _round_shade(distance: float, radius: float) -> float:
	var t: float = clampf(distance / radius, 0.0, 1.0)
	return EDGE_SHADE + (1.0 - EDGE_SHADE) * sqrt(maxf(0.0, 1.0 - t * t))
