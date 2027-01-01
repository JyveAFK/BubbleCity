class_name NewsDust
extends Node3D
## A dust storm from the news, out in the desert only (NewsKind.fltStorm): sand streams past you, the air turns to sand until you see
## little more than a hundred metres, and the wind is heard. It builds up over some seconds and dies down the same way, and thins out as
## you leave the desert. World thickens the fog by thick(), sight() and tint(); this makes the sand and the sound.

## It takes this long to build up, seconds, and this long to follow you into or out of the desert.
const FLT_BUILDS: float = 14.0
const FLT_EDGE: float = 6.0
## In the thickest storm you see this share of the usual.
const FLT_SIGHT: float = 0.13
## The sand in the air, as light as the sky is: its red, green and blue.
const COL_SAND: Color = Color(1.0, 0.72, 0.43)
const FLT_SAND_LIGHT: float = 1.15
## How fast it blows, metres a second, and how far round you there is sand in the air, metres.
const FLT_SPEED: float = 19.0
const FLT_ROUND: float = 26.0

var nodNews: CityNews
var nodSound: CitySound = null
var objEvent: NewsEvent = null
## 0 still to 1 as thick as the event's gets, and 0 outside the desert to 1 in it.
var fltShare: float = 0.0
var fltHere: float = 0.0
var fltFull: float = 0.0
var bolOutThere: bool = false
var fltLook: float = 0.0
var fltTurn: float = 0.0
var arrSand: Array[GPUParticles3D] = []


func setup(nodNewsIn: CityNews) -> void:
	nodNews = nodNewsIn
	var fltMany: float = GameSettings.light().fltRain if GameSettings.is_light() else 1.0
	arrSand = [_make_streaks(fltMany), _make_clouds(fltMany)]
	for nodSand: GPUParticles3D in arrSand:
		nodSand.emitting = false
		nodSand.local_coords = true
		nodSand.visibility_aabb = AABB(Vector3.ONE * -FLT_ROUND * 2.0, Vector3.ONE * FLT_ROUND * 4.0)
		add_child(nodSand)
	nodNews.started.connect(_on_started)
	nodNews.ended.connect(func(objOld: NewsEvent) -> void:
		if objOld == objEvent:
			objEvent = null)


func _on_started(objNew: NewsEvent) -> void:
	if objNew.resKind.fltStorm <= 0.0:
		return
	objEvent = objNew
	fltFull = objNew.resKind.fltStorm
	fltTurn = CitySettings.rand01([objNew.intRoll, 78]) * TAU


## How thick it is where you are now, 0 to 1.
func thick() -> float:
	return smoothstep(0.0, 1.0, fltShare) * fltHere * fltFull


## How far you see, as a share of the usual.
static func sight(fltThick: float) -> float:
	# By far the most of it in the first half, as the eye has it.
	return pow(FLT_SIGHT, clampf(fltThick, 0.0, 1.0))


## The fog's colour in it: sand, as light as the fog was.
static func tint(colFog: Color, fltThick: float) -> Color:
	if fltThick <= 0.0:
		return colFog
	var fltLight: float = maxf(colFog.get_luminance(), 0.1) * FLT_SAND_LIGHT
	return colFog.lerp(Color(COL_SAND.r * fltLight, COL_SAND.g * fltLight, COL_SAND.b * fltLight), smoothstep(0.0, 0.5, fltThick) * 0.92)


func _process(fltDelta: float) -> void:
	if nodNews == null or (objEvent == null and fltShare <= 0.0):
		return
	fltLook -= fltDelta
	var vc3At: Vector3 = nodNews.nodCamera.global_position
	if fltLook <= 0.0:
		fltLook = 0.5
		var fltX: float = nodNews.nodOrigin.world_x(vc3At.x)
		var fltZ: float = nodNews.nodOrigin.world_z(vc3At.z)
		# Not down in a drain, nor far above it all.
		var fltUp: float = vc3At.y - CityGen.ground_height(fltX, fltZ)
		bolOutThere = CityGen.terrain_at(fltX, fltZ) == CityTerrainType.Type.DESERT and fltUp > -2.0 and fltUp < 400.0
	fltShare = move_toward(fltShare, 1.0 if objEvent != null else 0.0, fltDelta / FLT_BUILDS)
	fltHere = move_toward(fltHere, 1.0 if bolOutThere else 0.0, fltDelta / FLT_EDGE)
	var fltThick: float = thick()
	if nodSound != null:
		nodSound.fltDustWind = fltThick
	# Round the camera, but level and turned the way the wind blows: the sand comes past from upwind.
	global_transform = Transform3D(Basis(Vector3.UP, fltTurn), vc3At)
	for nodSand: GPUParticles3D in arrSand:
		nodSand.emitting = fltThick > 0.05
		nodSand.amount_ratio = clampf(fltThick, 0.05, 1.0)


# ---------------------------------------------------------------- the sand (+z is the way it blows)

## Grains that streak past close by.
static func _make_streaks(fltMany: float) -> GPUParticles3D:
	var matFlow: ParticleProcessMaterial = _flow(Vector2(FLT_SPEED, FLT_SPEED * 1.5), Vector3(FLT_ROUND * 0.8, 5.0, FLT_ROUND))
	matFlow.particle_flag_align_y = true
	matFlow.color_ramp = JuiceBursts._ramp([Color(0.75, 0.55, 0.33, 0.0), Color(0.75, 0.55, 0.33, 0.4), Color(0.75, 0.55, 0.33, 0.0)])
	var nodOut: GPUParticles3D = JuiceBursts._particles(matFlow, JuiceBursts._quad(Vector2(0.02, 0.85)), JuiceBursts._streak_look(), 1.3, 0.0)
	nodOut.name = "Streaks"
	nodOut.amount = maxi(roundi(700.0 * fltMany), 120)
	return nodOut


## Veils of dust that drift by.
static func _make_clouds(fltMany: float) -> GPUParticles3D:
	var matFlow: ParticleProcessMaterial = _flow(Vector2(FLT_SPEED * 0.5, FLT_SPEED * 0.9), Vector3(FLT_ROUND, 3.5, FLT_ROUND))
	matFlow.scale_min = 0.7
	matFlow.scale_max = 1.6
	matFlow.color_ramp = JuiceBursts._ramp([Color(0.4, 0.29, 0.18, 0.0), Color(0.4, 0.29, 0.18, 0.13), Color(0.4, 0.29, 0.18, 0.0)])
	var nodOut: GPUParticles3D = JuiceBursts._particles(matFlow, JuiceBursts._quad(Vector2(9.0, 5.0)), JuiceBursts._puff_look(), 2.6, 0.0)
	nodOut.name = "Veils"
	nodOut.amount = maxi(roundi(70.0 * fltMany), 20)
	return nodOut


static func _flow(vc2Speed: Vector2, vc3Box: Vector3) -> ParticleProcessMaterial:
	var matOut: ParticleProcessMaterial = ParticleProcessMaterial.new()
	matOut.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	matOut.emission_box_extents = vc3Box
	matOut.emission_shape_offset = Vector3(0.0, 0.0, -FLT_ROUND * 0.5)
	matOut.direction = Vector3(0.0, 0.03, 1.0)
	matOut.spread = 5.0
	matOut.initial_velocity_min = vc2Speed.x
	matOut.initial_velocity_max = vc2Speed.y
	matOut.gravity = Vector3.ZERO
	return matOut
