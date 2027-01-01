class_name CityNight
extends RefCounted
## The look of the sky, light, haze and neon, shared by the title and the world, for each time of
## night (CityOptions.intTimeOfNight). FULL_NIGHT and CLOCK (the machine's own time) move on:
## black, then over the last minutes deep blue, a thin orange line in the east and the sun, while the
## haze thins and the neon goes off street by street (dawn_values()). The others are frozen.
## NightClock runs them in the world; how long they last is in NightSettings.
##
## The WorldEnvironment and the Sun (DirectionalLight3D) are nodes in the scenes
## (game/world.tscn, game/title.tscn), with the shared environment in
## bubble_city/world/night_environment.tres, so they can be edited in the editor. apply_time() only
## sets what changes with the time (listed below); everything else (glow, tonemap, shadows, the
## sky's curves...) is as edited. The fog hides the city's far edge: it is depth fog, from
## fog_depth_begin to fog_depth_end metres and fog_density at its thickest, and set_fog() moves
## the two distances with the haze and the built ring.
## Adapted from SolarPunkGlider's time of day.

## New ones go last so saved choices keep their numbers.
enum TimeOfNight { DUSK, MIDNIGHT, BEFORE_DAWN, CLOCK, MIDDAY, FULL_NIGHT }

## By TimeOfNight.
const STR_TIME_NAMES: Array[String] = ["Frozen at dusk", "Frozen at midnight", "Frozen just before dawn",
	"Machine time: your own clock, nights only", "Middle of the day, for testing", "Full night: 9 pm to 6 am, in shifts"]
const STR_TIME_SHORT: Array[String] = ["Dusk", "Midnight", "Before dawn", "Machine time", "Midday", "Full night"]
## The order they are listed in on the title screen.
const ARR_TITLE_ORDER: Array[int] = [TimeOfNight.FULL_NIGHT, TimeOfNight.MIDNIGHT, TimeOfNight.CLOCK, TimeOfNight.DUSK,
	TimeOfNight.BEFORE_DAWN, TimeOfNight.MIDDAY]

## The looks: first the fixed times (DUSK, MIDNIGHT, BEFORE_DAWN), then the ones the dawn and the
## machine's day pass through (INT_SUNRISE...). Each has the sky's top and horizon colours (the
## fog takes the horizon's), "fog" the tint of the air in the rain (CityRain), ambient colour and
## energy, and the light: its angle (pitch, yaw degrees), colour and energy. "windows" is how much
## the lit building windows glow (1 at night, 0 in daylight), "neon" the share of streets whose
## neon is on (set_windows()), "haze" how thick the fog is (1: as edited, less: it starts further
## out; set_fog()), "east" the light along the horizon in the east, and "moon" whether the light is the
## moon (1) or the sun (0).
const DIC_TIME_ARRAY: Array[Dictionary] = [
	{"top": Color(0.05, 0.06, 0.16), "horizon": Color(0.55, 0.22, 0.3), "fog": Color(0.25, 0.13, 0.2),
		"ambient": Color(0.42, 0.33, 0.5), "ambient_energy": 0.5,
		"light": Vector3(-6.0, -100.0, 0.0), "light_colour": Color(1.0, 0.5, 0.35), "light_energy": 0.35, "windows": 1.0, "neon": 1.0, "haze": 1.0, "east": Color.BLACK, "moon": 0.0},
	{"top": Color(0.01, 0.008, 0.03), "horizon": Color(0.22, 0.07, 0.2), "fog": Color(0.09, 0.05, 0.12),
		"ambient": Color(0.25, 0.22, 0.4), "ambient_energy": 0.35,
		"light": Vector3(-38.0, 150.0, 0.0), "light_colour": Color(0.6, 0.7, 1.0), "light_energy": 0.25, "windows": 1.0, "neon": 1.0, "haze": 1.0, "east": Color.BLACK, "moon": 1.0},
	{"top": Color(0.03, 0.05, 0.12), "horizon": Color(0.36, 0.31, 0.44), "fog": Color(0.2, 0.2, 0.28),
		"ambient": Color(0.35, 0.38, 0.52), "ambient_energy": 0.45,
		"light": Vector3(-5.0, 80.0, 0.0), "light_colour": Color(0.78, 0.72, 0.88), "light_energy": 0.18, "windows": 1.0, "neon": 1.0, "haze": 1.0, "east": Color.BLACK, "moon": 1.0},
	# SUNRISE: the sun a little way up.
	{"top": Color(0.2, 0.32, 0.55), "horizon": Color(0.95, 0.6, 0.45), "fog": Color(0.6, 0.5, 0.5),
		"ambient": Color(0.6, 0.55, 0.6), "ambient_energy": 0.6,
		"light": Vector3(-8.0, 95.0, 0.0), "light_colour": Color(1.0, 0.7, 0.5), "light_energy": 0.7, "windows": 0.35, "neon": 0.0, "haze": 0.55, "east": Color(0.6, 0.25, 0.08), "moon": 0.0},
	# DAY (MIDDAY, and machine time by day): overcast city daylight.
	{"top": Color(0.35, 0.5, 0.75), "horizon": Color(0.7, 0.75, 0.82), "fog": Color(0.62, 0.66, 0.72),
		"ambient": Color(0.75, 0.78, 0.85), "ambient_energy": 0.8,
		"light": Vector3(-55.0, 20.0, 0.0), "light_colour": Color(1.0, 0.97, 0.9), "light_energy": 1.1, "windows": 0.0, "neon": 0.0, "haze": 1.0, "east": Color.BLACK, "moon": 0.0},
	# DEEP_BLUE: the first light. The moon has gone, and the sun waits under the horizon.
	{"top": Color(0.012, 0.03, 0.12), "horizon": Color(0.09, 0.13, 0.32), "fog": Color(0.07, 0.09, 0.2),
		"ambient": Color(0.28, 0.34, 0.6), "ambient_energy": 0.4,
		"light": Vector3(-38.0, 150.0, 0.0), "light_colour": Color(0.6, 0.7, 1.0), "light_energy": 0.0,
		"windows": 1.0, "neon": 1.0, "haze": 0.8, "east": Color(0.05, 0.03, 0.05), "moon": 0.0},
	# ORANGE_LINE: a thin orange line in the east.
	{"top": Color(0.05, 0.12, 0.32), "horizon": Color(0.2, 0.22, 0.34), "fog": Color(0.2, 0.2, 0.32),
		"ambient": Color(0.42, 0.45, 0.62), "ambient_energy": 0.48,
		"light": Vector3(3.0, 93.0, 0.0), "light_colour": Color(1.0, 0.5, 0.25), "light_energy": 0.0,
		"windows": 0.8, "neon": 0.15, "haze": 0.5, "east": Color(1.7, 0.75, 0.0), "moon": 0.0},
	# FIRST_SUN: the sun breaks the horizon, and the night is over.
	{"top": Color(0.1, 0.2, 0.45), "horizon": Color(0.5, 0.42, 0.5), "fog": Color(0.36, 0.32, 0.4),
		"ambient": Color(0.52, 0.5, 0.6), "ambient_energy": 0.54,
		"light": Vector3(-0.4, 93.0, 0.0), "light_colour": Color(1.0, 0.55, 0.3), "light_energy": 0.4,
		"windows": 0.65, "neon": 0.0, "haze": 0.45, "east": Color(2.0, 0.95, 0.15), "moon": 0.0},
]
const INT_SUNRISE: int = 3
const INT_DAY: int = 4
const INT_DEEP_BLUE: int = 5
const INT_ORANGE_LINE: int = 6
const INT_FIRST_SUN: int = 7
## Dawn: [how far it has come, look] pairs in order, blended between. 1 is the sun breaking the
## horizon; it goes on to FLT_MORNING, one more dawn's length.
const FLT_MORNING: float = 2.0
const ARR_DAWN_KEYS: Array[Vector2] = [Vector2(0.0, TimeOfNight.MIDNIGHT), Vector2(0.45, INT_DEEP_BLUE),
	Vector2(0.85, INT_ORANGE_LINE), Vector2(1.0, INT_FIRST_SUN), Vector2(FLT_MORNING, INT_SUNRISE)]
## The rest of the machine's day, as shares of the time from sunrise until night.
const ARR_DAY_KEYS: Array[Vector2] = [Vector2(0.0, INT_SUNRISE), Vector2(0.18, INT_DAY), Vector2(0.75, INT_DAY),
	Vector2(0.93, TimeOfNight.DUSK), Vector2(1.0, TimeOfNight.MIDNIGHT)]
## The fog starts no further out than this share of the way to its end, so it is never a wall.
const FLT_FOG_BEGIN_MAX: float = 0.6
## The light fades in over the sun's first this many degrees above the horizon.
const FLT_SUN_FADE: float = 0.4

## The glow along the eastern horizon, white, laid over the sky in the look's "east" colour.
static var texEast: ImageTexture


## Everything for one time of night (TimeOfNight), as it starts; CLOCK gives the look for the
## machine's time now.
static func time_values(intWhich: int, resNight: NightSettings) -> Dictionary:
	match intWhich:
		TimeOfNight.CLOCK:
			return machine_values(clock_hour(), resNight)
		TimeOfNight.MIDDAY:
			return DIC_TIME_ARRAY[INT_DAY].duplicate()
		TimeOfNight.FULL_NIGHT:
			return dawn_values(0.0)
	return DIC_TIME_ARRAY[clampi(intWhich, 0, TimeOfNight.BEFORE_DAWN)].duplicate()


## The look when dawn has come this far: 0 the night, 1 the sun breaking the horizon, up to
## FLT_MORNING.
static func dawn_values(fltDawn: float) -> Dictionary:
	var dicOut: Dictionary = _between(ARR_DAWN_KEYS, fltDawn)
	if fltDawn > ARR_DAWN_KEYS[1].x:
		# No light from a sun that is still under the horizon.
		dicOut["light_energy"] = float(dicOut["light_energy"]) * clampf(-(dicOut["light"] as Vector3).x / FLT_SUN_FADE, 0.0, 1.0)
	return dicOut


## The look at an hour of the machine's day (0 to 24).
static func machine_values(fltHour: float, resNight: NightSettings) -> Dictionary:
	var fltDawn: float = dawn_at_hour(fltHour, resNight)
	if fltDawn < FLT_MORNING:
		return dawn_values(fltDawn)
	var fltMorning: float = (FLT_MORNING - 1.0) * _dawn_hours(resNight)
	var fltSince: float = resNight.hours_into_night(fltHour) - resNight.night_hours() - fltMorning
	return _between(ARR_DAY_KEYS, fltSince / maxf(24.0 - resNight.night_hours() - fltMorning, 0.001))


## How far dawn has come (as in dawn_values()) at an hour of the machine's day.
static func dawn_at_hour(fltHour: float, resNight: NightSettings) -> float:
	return maxf(1.0 + (resNight.hours_into_night(fltHour) - resNight.night_hours()) / _dawn_hours(resNight), 0.0)


static func _dawn_hours(resNight: NightSettings) -> float:
	return clampf(resNight.fltDawnMinutes / 60.0, 0.001, resNight.night_hours())


## The look at fltAt along [position, look] keys.
static func _between(arrKeys: Array[Vector2], fltAt: float) -> Dictionary:
	for intI: int in range(arrKeys.size() - 1):
		var vc2From: Vector2 = arrKeys[intI]
		var vc2To: Vector2 = arrKeys[intI + 1]
		if fltAt < vc2To.x:
			return blend_times(DIC_TIME_ARRAY[int(vc2From.y)], DIC_TIME_ARRAY[int(vc2To.y)],
				clampf((fltAt - vc2From.x) / (vc2To.x - vc2From.x), 0.0, 1.0))
	return DIC_TIME_ARRAY[int(arrKeys[-1].y)].duplicate()


## The machine's local time of day, in hours (0 to 24).
static func clock_hour() -> float:
	var dicNow: Dictionary = Time.get_time_dict_from_system()
	return float(dicNow["hour"]) + float(dicNow["minute"]) / 60.0 + float(dicNow["second"]) / 3600.0


## A short name for the time of night, e.g. for the HUD ("Machine time 05:12").
static func short_name(intWhich: int) -> String:
	if intWhich == TimeOfNight.CLOCK:
		var dicNow: Dictionary = Time.get_time_dict_from_system()
		return "Machine time %02d:%02d" % [int(dicNow["hour"]), int(dicNow["minute"])]
	return STR_TIME_SHORT[clampi(intWhich, 0, STR_TIME_SHORT.size() - 1)]


## How much the lit building windows glow (0 to 1) for time_values(): 0 in the day, so the
## windows' emission is off; and the share of streets whose neon is on. Sets the shared building
## materials (CityChunk).
static func set_windows(dicTime: Dictionary) -> void:
	CityChunk.set_windows(float(dicTime.get("windows", 1.0)))
	CityChunk.set_neon(float(dicTime.get("neon", 1.0)))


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
		# With no energy it would still be drawn in the sky, as a black disc.
		nodLight.visible = nodLight.light_energy > 0.0001
	if resEnv == null:
		return
	resEnv.ambient_light_color = dicTime["ambient"]
	resEnv.ambient_light_energy = dicTime["ambient_energy"]
	# The horizon's own colour, so the far city melts into the sky behind it. (Not Godot's aerial
	# perspective: it reads the sky's reflections, which lag behind the dawn and show seams.)
	resEnv.fog_light_color = dicTime["horizon"]
	set_fog(resEnv, float(dicTime["haze"]), 1.0)
	var matSky: ShaderMaterial = null
	if resEnv.sky != null:
		matSky = resEnv.sky.sky_material as ShaderMaterial
	# night_sky.gdshader. The moon's size and brightness are left as edited.
	if matSky != null:
		matSky.set_shader_parameter("sky_top_color", dicTime["top"])
		matSky.set_shader_parameter("sky_horizon_color", dicTime["horizon"])
		# The same all the way down, so the fogged ground's far edge does not show.
		matSky.set_shader_parameter("ground_color", dicTime["horizon"])
		matSky.set_shader_parameter("moon_show", dicTime["moon"])
		# A sky cover of your own is left alone.
		if matSky.get_shader_parameter("sky_cover") == null:
			matSky.set_shader_parameter("sky_cover", _east_texture())
		if matSky.get_shader_parameter("sky_cover") == texEast:
			matSky.set_shader_parameter("sky_cover_modulate", dicTime["east"])


## Where the fog starts and ends, from the distances edited in the environment. fltHaze over 1
## brings both nearer; under 1 only the start moves out, as the end must keep hiding where the city
## stops. fltReach stretches both with the built ring (1: the ring at street level).
static func set_fog(resEnv: Environment, fltHaze: float, fltReach: float) -> void:
	if not resEnv.has_meta("edited_fog"):
		resEnv.set_meta("edited_fog", Vector2(resEnv.fog_depth_begin, resEnv.fog_depth_end))
	var vc2Edited: Vector2 = resEnv.get_meta("edited_fog")
	var fltEnd: float = vc2Edited.y * fltReach / sqrt(maxf(fltHaze, 1.0))
	var fltBegin: float = vc2Edited.x * fltReach / maxf(fltHaze, 0.01)
	resEnv.fog_depth_end = fltEnd
	resEnv.fog_depth_begin = minf(fltBegin, fltEnd * FLT_FOG_BEGIN_MAX)


## What the wet roads mirror, by CityOptions.Reflections: nothing but the sky, or the streets round them
## as seen on the screen, at half size (LOW) or full. Only Forward+ can do that: elsewhere (web, phones) they
## keep to the sky and the shine.
static func set_reflections(resEnv: Environment, intQuality: int) -> void:
	if resEnv == null or RenderingServer.get_current_rendering_method() != "forward_plus":
		return
	resEnv.ssr_enabled = intQuality != CityOptions.Reflections.OFF
	resEnv.ssr_max_steps = 96 if intQuality == CityOptions.Reflections.HIGH else 48
	RenderingServer.environment_set_ssr_half_size(intQuality != CityOptions.Reflections.HIGH)


## A panorama of the sky with a thin line of light on the horizon in the east (+x), under a
## fainter, taller glow.
static func _east_texture() -> ImageTexture:
	if texEast != null:
		return texEast
	var intW: int = 128
	var intH: int = 512
	var imgOut: Image = Image.create_empty(intW, intH, false, Image.FORMAT_RGBA8)
	imgOut.fill(Color.BLACK)
	@warning_ignore("integer_division")
	for intY: int in range(intH / 2 + 1):
		var fltUp: float = 90.0 - 180.0 * (float(intY) + 0.5) / float(intH)
		if fltUp > 40.0:
			continue
		for intX: int in range(intW):
			# Degrees round from the east (a sky panorama starts at north, -z, and goes round by east).
			var fltRound: float = absf(360.0 * (float(intX) + 0.5) / float(intW) - 90.0)
			fltRound = minf(fltRound, 360.0 - fltRound)
			var fltSide: float = exp(-pow(fltRound / 55.0, 2.0))
			var fltGlow: float = fltSide * (0.8 * exp(-maxf(fltUp, 0.0) / 2.2) + 0.2 * exp(-maxf(fltUp, 0.0) / 9.0))
			imgOut.set_pixel(intX, intY, Color(fltGlow, fltGlow, fltGlow))
	texEast = ImageTexture.create_from_image(imgOut)
	return texEast
