class_name CityNight
extends RefCounted
## The night look shared by the title and the world: a dark sky with a city glow on the
## horizon, the light (the moon, or the sun low down at dusk and dawn), and haze, for each time
## of night (GameSettings.intTimeOfNight: dusk, midnight, just before dawn, or the middle of
## the day), or for the time of
## day on the machine's own clock (CLOCK), which follows the real hour round all 24.
## The title eases between them as the picker changes; the world sets the chosen one as it
## loads, and with CLOCK keeps following the clock.
##
## The WorldEnvironment and the Sun (DirectionalLight3D) are nodes in the scenes
## (game/world.tscn, game/title.tscn), with the shared environment in
## game/world/night_environment.tres, so they can be edited in the editor. apply_time() only
## sets the colours and angle that change with the time (listed below); everything else
## (fog density, glow, tonemap, shadows, the sky's curves...) is as edited.
## Adapted from SolarPunkGlider's time of day. A placeholder until M9 (atmosphere).

## MIDDAY is last so saved choices keep their numbers.
enum TimeOfNight { DUSK, MIDNIGHT, BEFORE_DAWN, CLOCK, MIDDAY }

const STR_TIME_NAMES: Array[String] = ["Dusk: the last light going, the city waking up",
	"Midnight: moonlight and haze", "Just before dawn: a grey glow in the east",
	"The machine's clock: the time of day where you are", "Middle of the day: overcast daylight"]
const STR_TIME_SHORT: Array[String] = ["Dusk", "Midnight", "Before dawn", "Clock", "Midday"]

## For each fixed time of night (DUSK, MIDNIGHT, BEFORE_DAWN), then the two extra looks the
## clock passes through (SUNRISE, DAY): the sky's top and horizon colours, fog colour, ambient
## colour and energy, and the light: its angle (pitch, yaw degrees), colour and energy.
## These are what apply_time() sets on the scene's Sun and environment. "windows" is how
## much the lit building windows glow (1 at night, 0 in daylight), set by set_windows().
const DIC_TIME_ARRAY: Array[Dictionary] = [
	{"top": Color(0.05, 0.06, 0.16), "horizon": Color(0.55, 0.22, 0.3), "fog": Color(0.25, 0.13, 0.2),
		"ambient": Color(0.42, 0.33, 0.5), "ambient_energy": 0.5,
		"light": Vector3(-6.0, -100.0, 0.0), "light_colour": Color(1.0, 0.5, 0.35), "light_energy": 0.35, "windows": 1.0},
	{"top": Color(0.01, 0.008, 0.03), "horizon": Color(0.22, 0.07, 0.2), "fog": Color(0.09, 0.05, 0.12),
		"ambient": Color(0.25, 0.22, 0.4), "ambient_energy": 0.35,
		"light": Vector3(-38.0, 150.0, 0.0), "light_colour": Color(0.6, 0.7, 1.0), "light_energy": 0.25, "windows": 1.0},
	{"top": Color(0.03, 0.05, 0.12), "horizon": Color(0.36, 0.31, 0.44), "fog": Color(0.2, 0.2, 0.28),
		"ambient": Color(0.35, 0.38, 0.52), "ambient_energy": 0.45,
		"light": Vector3(-5.0, 80.0, 0.0), "light_colour": Color(0.78, 0.72, 0.88), "light_energy": 0.18, "windows": 1.0},
	# SUNRISE (clock only).
	{"top": Color(0.2, 0.32, 0.55), "horizon": Color(0.95, 0.6, 0.45), "fog": Color(0.6, 0.5, 0.5),
		"ambient": Color(0.6, 0.55, 0.6), "ambient_energy": 0.6,
		"light": Vector3(-8.0, 95.0, 0.0), "light_colour": Color(1.0, 0.7, 0.5), "light_energy": 0.7, "windows": 0.35},
	# DAY (the clock, and MIDDAY): overcast city daylight.
	{"top": Color(0.35, 0.5, 0.75), "horizon": Color(0.7, 0.75, 0.82), "fog": Color(0.62, 0.66, 0.72),
		"ambient": Color(0.75, 0.78, 0.85), "ambient_energy": 0.8,
		"light": Vector3(-55.0, 20.0, 0.0), "light_colour": Color(1.0, 0.97, 0.9), "light_energy": 1.1, "windows": 0.0},
]
const INT_SUNRISE: int = 3
const INT_DAY: int = 4
## The clock's day: [hour, look] pairs in order (look = an index into DIC_TIME_ARRAY), eased
## between. The day wraps from the last back to the first.
const ARR_CLOCK_KEYS: Array[Vector2] = [
	Vector2(0.0, TimeOfNight.MIDNIGHT), Vector2(4.5, TimeOfNight.BEFORE_DAWN), Vector2(6.5, INT_SUNRISE),
	Vector2(9.0, INT_DAY), Vector2(16.5, INT_DAY), Vector2(19.0, TimeOfNight.DUSK), Vector2(21.5, TimeOfNight.MIDNIGHT),
]


## Everything for one time of night (TimeOfNight). CLOCK gives the look for the machine's
## time now.
static func time_values(intWhich: int) -> Dictionary:
	if intWhich == TimeOfNight.CLOCK:
		return time_values_at_hour(clock_hour())
	if intWhich == TimeOfNight.MIDDAY:
		return DIC_TIME_ARRAY[INT_DAY].duplicate()
	return DIC_TIME_ARRAY[clampi(intWhich, 0, TimeOfNight.BEFORE_DAWN)].duplicate()


## The look at a time of day (fltHour from 0 to 24), eased between the clock's keys.
static func time_values_at_hour(fltHour: float) -> Dictionary:
	var fltH: float = fposmod(fltHour, 24.0)
	var intCount: int = ARR_CLOCK_KEYS.size()
	for intI: int in range(intCount):
		var vc2From: Vector2 = ARR_CLOCK_KEYS[intI]
		var vc2To: Vector2 = ARR_CLOCK_KEYS[(intI + 1) % intCount]
		var fltEnd: float = vc2To.x if intI + 1 < intCount else vc2To.x + 24.0
		if fltH >= vc2From.x and fltH < fltEnd:
			var fltF: float = smoothstep(0.0, 1.0, (fltH - vc2From.x) / maxf(fltEnd - vc2From.x, 0.001))
			return blend_times(DIC_TIME_ARRAY[int(vc2From.y)], DIC_TIME_ARRAY[int(vc2To.y)], fltF)
	return DIC_TIME_ARRAY[TimeOfNight.MIDNIGHT].duplicate()


## The machine's local time of day, in hours (0 to 24).
static func clock_hour() -> float:
	var dicNow: Dictionary = Time.get_time_dict_from_system()
	return float(dicNow["hour"]) + float(dicNow["minute"]) / 60.0 + float(dicNow["second"]) / 3600.0


## A short name for the time of night, e.g. for the HUD ("Clock 05:12" when on the clock).
static func short_name(intWhich: int) -> String:
	if intWhich == TimeOfNight.CLOCK:
		var dicNow: Dictionary = Time.get_time_dict_from_system()
		return "Clock %02d:%02d" % [int(dicNow["hour"]), int(dicNow["minute"])]
	return STR_TIME_SHORT[clampi(intWhich, 0, STR_TIME_SHORT.size() - 1)]


## How much the lit building windows glow (0 to 1) for time_values(): 0 in the day, so the
## windows' emission is off. Sets the shared building material's window_on (CityChunk).
static func set_windows(dicTime: Dictionary) -> void:
	CityChunk.set_windows(float(dicTime.get("windows", 1.0)))


## A mix of two time_values() dictionaries, fltF from 0 (dicA) to 1 (dicB).
static func blend_times(dicA: Dictionary, dicB: Dictionary, fltF: float) -> Dictionary:
	var dicOut: Dictionary = {}
	for varKey: Variant in dicB:
		dicOut[varKey] = lerp(dicA[varKey], dicB[varKey], fltF)
	return dicOut


## Sets the light, the environment's ambient and fog colour, and the sky colours for
## time_values(). Either may be null.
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
