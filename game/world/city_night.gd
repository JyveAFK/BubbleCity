class_name CityNight
extends RefCounted
## The night look shared by the title and the world: a dark sky with a city glow on the
## horizon, the moon (or the last or first light low down), and haze, for each time of night
## (GameSettings.intTimeOfNight: dusk, midnight, just before dawn). The title eases between
## them as the picker changes; the world sets the chosen one as it loads.
## Adapted from SolarPunkGlider's time of day (world.gd TIMES / time_values / blend_times /
## apply_time). A placeholder until M9 (atmosphere: neon, wet roads, fog, the dawn end).

enum TimeOfNight { DUSK, MIDNIGHT, BEFORE_DAWN }

const STR_TIME_NAMES: Array[String] = ["Dusk: the last light going, the city waking up",
	"Midnight: moonlight and haze", "Just before dawn: a grey glow in the east"]
const STR_TIME_SHORT: Array[String] = ["Dusk", "Midnight", "Before dawn"]

## For each time of night: the sky's top and horizon colours, fog colour, ambient colour and
## energy, and the light (the moon, or the sun's glow below the horizon at dusk and dawn): its
## angle (pitch, yaw degrees), colour and energy.
const DIC_TIME_ARRAY: Array[Dictionary] = [
	{"top": Color(0.05, 0.06, 0.16), "horizon": Color(0.55, 0.22, 0.3), "fog": Color(0.25, 0.13, 0.2),
		"ambient": Color(0.42, 0.33, 0.5), "ambient_energy": 0.5,
		"light": Vector3(-6.0, -100.0, 0.0), "light_colour": Color(1.0, 0.5, 0.35), "light_energy": 0.35},
	{"top": Color(0.01, 0.008, 0.03), "horizon": Color(0.22, 0.07, 0.2), "fog": Color(0.09, 0.05, 0.12),
		"ambient": Color(0.25, 0.22, 0.4), "ambient_energy": 0.35,
		"light": Vector3(-38.0, 150.0, 0.0), "light_colour": Color(0.6, 0.7, 1.0), "light_energy": 0.25},
	{"top": Color(0.03, 0.05, 0.12), "horizon": Color(0.36, 0.31, 0.44), "fog": Color(0.2, 0.2, 0.28),
		"ambient": Color(0.35, 0.38, 0.52), "ambient_energy": 0.45,
		"light": Vector3(-5.0, 80.0, 0.0), "light_colour": Color(0.78, 0.72, 0.88), "light_energy": 0.18},
]


## Everything for one time of night (TimeOfNight).
static func time_values(intWhich: int) -> Dictionary:
	return DIC_TIME_ARRAY[clampi(intWhich, 0, DIC_TIME_ARRAY.size() - 1)].duplicate()


## A mix of two time_values() dictionaries, fltF from 0 (dicA) to 1 (dicB).
static func blend_times(dicA: Dictionary, dicB: Dictionary, fltF: float) -> Dictionary:
	var dicOut: Dictionary = {}
	for varKey: Variant in dicB:
		dicOut[varKey] = lerp(dicA[varKey], dicB[varKey], fltF)
	return dicOut


## Sets the light, the environment's ambient and fog, and the sky colours for time_values().
## Either may be null.
static func apply_time(dicTime: Dictionary, nodLight: DirectionalLight3D, resEnv: Environment) -> void:
	if nodLight != null:
		nodLight.rotation_degrees = dicTime["light"]
		nodLight.light_color = dicTime["light_colour"]
		nodLight.light_energy = dicTime["light_energy"]
	if resEnv == null:
		return
	resEnv.ambient_light_color = dicTime["ambient"]
	resEnv.ambient_light_energy = dicTime["ambient_energy"]
	resEnv.fog_light_color = dicTime["fog"]
	var matSky: ProceduralSkyMaterial = null
	if resEnv.sky != null:
		matSky = resEnv.sky.sky_material as ProceduralSkyMaterial
	if matSky != null:
		matSky.sky_top_color = dicTime["top"]
		matSky.sky_horizon_color = dicTime["horizon"]
		matSky.ground_horizon_color = dicTime["horizon"]


## A night Environment: procedural sky, filmic tonemap, glow for the neon, and fog that ends
## the view at fltViewDistance metres. Colours from the time of night intWhich.
static func make_environment(fltViewDistance: float, intWhich: int) -> Environment:
	var matSky: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	matSky.ground_bottom_color = Color(0.0, 0.0, 0.0)
	matSky.sun_angle_max = 1.0
	var resSky: Sky = Sky.new()
	resSky.sky_material = matSky
	var resEnv: Environment = Environment.new()
	resEnv.background_mode = Environment.BG_SKY
	resEnv.sky = resSky
	resEnv.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	resEnv.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	resEnv.glow_enabled = true
	resEnv.glow_intensity = 0.9
	resEnv.glow_bloom = 0.05
	resEnv.fog_enabled = true
	resEnv.fog_density = 3.0 / maxf(fltViewDistance, 100.0)
	resEnv.fog_sky_affect = 0.25
	apply_time(time_values(intWhich), null, resEnv)
	return resEnv


## The night's light (moon, or the low glow at dusk and dawn), set for the time intWhich.
static func make_moon(intWhich: int) -> DirectionalLight3D:
	var nodMoon: DirectionalLight3D = DirectionalLight3D.new()
	nodMoon.name = "Moon"
	nodMoon.shadow_enabled = true
	nodMoon.directional_shadow_max_distance = 400.0
	apply_time(time_values(intWhich), nodMoon, null)
	return nodMoon
