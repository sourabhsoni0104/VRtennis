class_name CourtMaterials
extends RefCounted











const COURT_BLUE := Color(0.118, 0.290, 0.490)
const APRON_GREEN := Color(0.176, 0.318, 0.235)
const COURT_CLAY := Color(0.640, 0.300, 0.170)
const APRON_CLAY := Color(0.560, 0.255, 0.145)
const COURT_GRASS := Color(0.330, 0.460, 0.200)
const APRON_GRASS := Color(0.235, 0.360, 0.155)
const LINE_WHITE := Color(0.925, 0.937, 0.925)
const NET_CORD_BLACK := Color(0.045, 0.051, 0.055)
const NET_TAPE_WHITE := Color(0.902, 0.914, 0.906)
const POST_GREEN := Color(0.078, 0.149, 0.114)
const FENCE_GREEN := Color(0.063, 0.118, 0.094)
const BALL_YELLOW := Color(0.831, 0.902, 0.180)
const BALL_SEAM_WHITE := Color(0.941, 0.949, 0.933)
const RACKET_GRAPHITE := Color(0.055, 0.059, 0.068)
const RACKET_ACCENT := Color(0.804, 0.161, 0.098)
const RACKET_STRING_WHITE := Color(0.878, 0.886, 0.867)
const GRIP_BLACK := Color(0.086, 0.086, 0.094)




static func hard_court(albedo_texture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.WHITE
	material.albedo_texture = albedo_texture
	material.roughness = 0.82
	material.metallic = 0.0
	material.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.uv1_triplanar = false
	return material


static func court_color(surface: CourtGeometry.Surface) -> Color:
	match surface:
		CourtGeometry.Surface.CLAY:
			return COURT_CLAY
		CourtGeometry.Surface.GRASS:
			return COURT_GRASS
		_:
			return COURT_BLUE


static func apron(surface: CourtGeometry.Surface = CourtGeometry.Surface.HARD) -> StandardMaterial3D:
	match surface:
		CourtGeometry.Surface.CLAY:
			return opaque(APRON_CLAY, 0.96, 0.0)
		CourtGeometry.Surface.GRASS:
			return opaque(APRON_GRASS, 0.96, 0.0)
		_:
			return opaque(APRON_GREEN, 0.88, 0.0)




static func line_paint() -> StandardMaterial3D:
	return opaque(LINE_WHITE, 0.62, 0.0)





static func cut_out(albedo_texture: Texture2D, tint: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = albedo_texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.5
	material.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = roughness
	material.metallic = 0.0
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material












static func fine_mesh(albedo_texture: Texture2D, tint: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = albedo_texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = roughness
	material.metallic = 0.0
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material


static func net_tape() -> StandardMaterial3D:
	return opaque(NET_TAPE_WHITE, 0.70, 0.0)




static func painted_metal(color: Color) -> StandardMaterial3D:
	return opaque(color, 0.38, 0.85)




static func ball_felt(albedo_texture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.WHITE
	material.albedo_texture = albedo_texture
	material.roughness = 0.96
	material.metallic = 0.0
	material.specular_mode = BaseMaterial3D.SPECULAR_TOON
	material.backlight_enabled = true
	material.backlight = BALL_YELLOW * 0.18
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return material



static func racket_frame(color: Color) -> StandardMaterial3D:
	var material := opaque(color, 0.28, 0.25)
	material.clearcoat_enabled = true
	material.clearcoat = 0.65
	material.clearcoat_roughness = 0.12
	return material



static func grip() -> StandardMaterial3D:
	return opaque(GRIP_BLACK, 0.92, 0.0)




static func racket_string() -> StandardMaterial3D:
	return opaque(RACKET_STRING_WHITE, 0.24, 0.0)


static func opaque(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	material.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	return material
