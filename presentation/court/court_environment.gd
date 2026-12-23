class_name CourtEnvironment
extends RefCounted

















const SKY_TOP := Color(0.184, 0.365, 0.647)
const SKY_HORIZON := Color(0.639, 0.737, 0.820)
const GROUND_HORIZON := Color(0.576, 0.588, 0.573)
const GROUND_BOTTOM := Color(0.318, 0.325, 0.310)
const SKY_CURVE: float = 0.14
const GROUND_CURVE: float = 0.06




const SUN_PITCH_DEGREES: float = -52.0
const SUN_YAW_DEGREES: float = -37.0
const SUN_ENERGY: float = 1.35
const SUN_COLOUR := Color(1.0, 0.973, 0.925)
const SUN_ANGULAR_DIAMETER: float = 0.55
const SUN_SPECULAR: float = 0.6




const SHADOW_MAX_DISTANCE: float = 45.0
const SHADOW_SPLIT_FIRST: float = 0.08
const SHADOW_SPLIT_SECOND: float = 0.20
const SHADOW_SPLIT_THIRD: float = 0.55
const SHADOW_FADE_START: float = 0.85
const SHADOW_NORMAL_BIAS: float = 1.4
const SHADOW_BIAS: float = 0.05



const AMBIENT_SKY_CONTRIBUTION: float = 1.0
const AMBIENT_ENERGY: float = 0.62
const SKY_REFLECTION_CONTRIBUTION: float = 1.0




const TONEMAP_WHITE: float = 2.4
const TONEMAP_EXPOSURE: float = 1.0




const FOG_LIGHT := Color(0.678, 0.741, 0.804)
const FOG_SKY_AFFECT: float = 0.30
const FOG_LIGHT_ENERGY: float = 0.05
const FOG_DENSITY: float = 0.0026
const FOG_HEIGHT: float = 12.0
const FOG_HEIGHT_DENSITY: float = 0.010
const FOG_AERIAL_PERSPECTIVE: float = 0.20



static func create_environment() -> Environment:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = _create_sky()

	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_sky_contribution = AMBIENT_SKY_CONTRIBUTION
	environment.ambient_light_energy = AMBIENT_ENERGY
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = TONEMAP_WHITE
	environment.tonemap_exposure = TONEMAP_EXPOSURE

	
	
	
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_light_color = FOG_LIGHT
	environment.fog_light_energy = FOG_LIGHT_ENERGY
	environment.fog_sun_scatter = FOG_SKY_AFFECT
	environment.fog_density = FOG_DENSITY
	environment.fog_sky_affect = FOG_SKY_AFFECT
	environment.fog_aerial_perspective = FOG_AERIAL_PERSPECTIVE
	environment.fog_height = FOG_HEIGHT
	environment.fog_height_density = FOG_HEIGHT_DENSITY

	
	
	environment.ssao_enabled = false
	environment.ssil_enabled = false
	environment.ssr_enabled = false
	environment.sdfgi_enabled = false
	environment.glow_enabled = false
	environment.volumetric_fog_enabled = false

	return environment




static func create_sun() -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.name = &"Sun"
	configure_sun(sun)
	return sun





static func configure_sun(sun: DirectionalLight3D) -> void:
	sun.rotation_degrees = Vector3(SUN_PITCH_DEGREES, SUN_YAW_DEGREES, 0.0)
	sun.light_color = SUN_COLOUR
	sun.light_energy = SUN_ENERGY
	sun.light_specular = SUN_SPECULAR
	sun.light_angular_distance = SUN_ANGULAR_DIAMETER

	sun.shadow_enabled = true
	sun.shadow_bias = SHADOW_BIAS
	sun.shadow_normal_bias = SHADOW_NORMAL_BIAS
	
	
	
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_split_1 = SHADOW_SPLIT_FIRST
	sun.directional_shadow_split_2 = SHADOW_SPLIT_SECOND
	sun.directional_shadow_split_3 = SHADOW_SPLIT_THIRD
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = SHADOW_MAX_DISTANCE
	sun.directional_shadow_fade_start = SHADOW_FADE_START
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY


static func _create_sky() -> Sky:
	var material := ProceduralSkyMaterial.new()
	material.sky_top_color = SKY_TOP
	material.sky_horizon_color = SKY_HORIZON
	material.sky_curve = SKY_CURVE
	material.sky_energy_multiplier = 1.0
	material.ground_horizon_color = GROUND_HORIZON
	material.ground_bottom_color = GROUND_BOTTOM
	material.ground_curve = GROUND_CURVE
	material.ground_energy_multiplier = 1.0
	
	
	material.sun_angle_max = 8.0
	material.sun_curve = 0.18
	material.use_debanding = true

	var sky := Sky.new()
	sky.sky_material = material
	
	
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	return sky
