class_name VehicleWear
extends Node3D
## What driving does to your vehicles: crashes damage them (and spoil the pizzas you carry), damage
## slows them down but never stops them, a crash leaves a badly damaged one smoking for a few minutes, and
## engines burn fuel. Garages put it right (GarageService). The numbers are in WearSettings, and the options
## card can turn either half of a crash off (GameSettings.bolCrashPizzas, bolCrashDamage).
##
## It belongs to the vehicle, not to where it stands: one called with the phone comes as it was left.
## CityPlayer passes the throttle through drive(), so the controllers know nothing of this; only the
## microlight keeps its own fuel, and has its engine's pull turned down here.
##
## A crash is a sudden change of speed: against something solid, not a kerb or a landing on its
## wheels, or a knock from the traffic (CityPlayer.knocked).

signal crashed(fltHit: float)
## Any knock against something solid or hard landing, also the small ones that cost nothing: the speed lost,
## metres a second, where it touched, and the way it pushed you (GameJuice). The traffic's: CityTraffic.you_hit.
signal bumped(fltHit: float, vc3At: Vector3, vc3Out: Vector3)

## Seconds after a crash before another counts, so that one wall is one crash.
const FLT_QUIET: float = 0.6
## Whatever stops the rolling ball must be there at one of these heights over the ground, metres: a
## kerb isn't. And how far it is looked for past the ball.
const ARR_WALL_HEIGHTS: Array[float] = [0.5, 1.4]
const FLT_WALL_REACH: float = 0.8
## Where each one smokes from, by CityPlayer.Mode, in its own frame.
const ARR_ENGINE: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3(0.0, 0.2, -0.6), Vector3(0.0, 1.0, -1.7), Vector3(0.0, 0.5, 0.5),
	Vector3(0.0, 1.0, 0.9)]
const FLT_NONE: float = 0.0001
## Losing this much speed at once against something solid is a bump, metres a second.
const FLT_BUMP: float = 2.0

var resSettings: WearSettings
var nodPlayer: CityPlayer
## The orders whose pizzas a crash spoils, or null.
var nodDelivery: CityDelivery

## All by CityPlayer.Mode: percent, the share of a full tank, and seconds of smoke left.
var arrDamage: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var arrFuel: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
var arrSmoke: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

## The engine is out after a crash, seconds left.
var fltStall: float = 0.0
var fltQuiet: float = 0.0
var vc3Last: Vector3 = Vector3.ZERO
## The vehicle vc3Last is of; -1 for none, after anything that moves you about.
var intLast: int = -1
## How hard the engine is working, as a share of flat out.
var fltWorking: float = 0.0
var dicPuffs: Dictionary[int, GPUParticles3D] = {}
## The microlight has been given its fuel, and its engine as it was built.
var bolSynced: bool = false
var fltClimb: float = 0.0
var fltPull: float = 0.0


func setup(resNewSettings: WearSettings, nodPlayerIn: CityPlayer, nodDeliveryIn: CityDelivery, nodOrigin: CityOrigin) -> void:
	resSettings = resNewSettings
	nodPlayer = nodPlayerIn
	nodDelivery = nodDeliveryIn
	nodPlayer.nodWear = self
	nodPlayer.knocked.connect(_on_knocked)
	nodOrigin.origin_shifted.connect(_on_origin_shifted)


# ---------------------------------------------------------------- for the dials, the phone and the garages

static func has_engine(intMode: int) -> bool:
	return intMode != CityPlayer.Mode.FOOT and intMode != CityPlayer.Mode.BICYCLE


## Percent.
func damage(intMode: int) -> float:
	return arrDamage[intMode]


## The share of a full tank, 0 to 1.
func fuel(intMode: int) -> float:
	return arrFuel[intMode]


## "62%", "14% LOW" or "EMPTY".
func fuel_text(intMode: int) -> String:
	if arrFuel[intMode] <= FLT_NONE:
		return "EMPTY"
	return "%d%%%s" % [ceili(arrFuel[intMode] * 100.0), " LOW" if arrFuel[intMode] * 100.0 <= resSettings.fltLow else ""]


func fill(intMode: int, fltShare: float) -> void:
	arrFuel[intMode] = clampf(arrFuel[intMode] + fltShare, 0.0, 1.0)
	if intMode == CityPlayer.Mode.MICROLIGHT and bolSynced:
		nodPlayer.nodMicrolight.fltFuel = arrFuel[intMode] * nodPlayer.nodMicrolight.fltFuelSeconds


func mend(intMode: int, fltPercent: float) -> void:
	arrDamage[intMode] = maxf(arrDamage[intMode] - fltPercent, 0.0)
	if arrDamage[intMode] <= FLT_NONE:
		arrDamage[intMode] = 0.0
	if arrDamage[intMode] <= resSettings.fltSmokeFrom:
		arrSmoke[intMode] = 0.0


## How much of its speed a vehicle has left, 0 to 1: less with damage, and on the last drops.
func power(intMode: int) -> float:
	var fltSlowest: float = resSettings.fltSlowestFlying if intMode == CityPlayer.Mode.MICROLIGHT else resSettings.fltSlowest
	var fltOut: float = lerpf(1.0, fltSlowest, arrDamage[intMode] * 0.01) if GameSettings.bolCrashDamage else 1.0
	if has_engine(intMode) and arrFuel[intMode] <= FLT_NONE:
		fltOut = minf(fltOut, resSettings.fltReserve)
	return fltOut


func can_boost(intMode: int) -> bool:
	return fltStall <= 0.0 and (not has_engine(intMode) or arrFuel[intMode] > FLT_NONE)


func to_save() -> Dictionary:
	return {"damage": arrDamage.duplicate(), "fuel": arrFuel.duplicate()}


func restore(dicSaved: Dictionary) -> void:
	_read(dicSaved.get("damage", []), arrDamage, 100.0)
	_read(dicSaved.get("fuel", []), arrFuel, 1.0)


static func _read(arrFrom: Array, arrInto: Array[float], fltMost: float) -> void:
	for intI: int in range(mini(arrFrom.size(), arrInto.size())):
		arrInto[intI] = clampf(float(arrFrom[intI]), 0.0, fltMost)


# ---------------------------------------------------------------- driving

## The throttle a vehicle really gets for the one asked for. Brakes always work.
func drive(fltWanted: float, bolBoost: bool, bolThrust: bool) -> float:
	var intMode: int = nodPlayer.intMode
	var bolExtra: bool = can_boost(intMode) and (bolBoost and fltWanted > 0.0 or bolThrust and intMode == CityPlayer.Mode.HOVERBIKE)
	fltWorking = maxf(absf(fltWanted), 1.0 if bolExtra else 0.0) * (resSettings.fltBoostBurns if bolExtra else 1.0)
	if fltStall > 0.0 and fltWanted > 0.0:
		fltWorking = 0.0
		return 0.0
	return fltWanted * power(intMode)


func _physics_process(fltDelta: float) -> void:
	if nodPlayer == null or nodPlayer.nodWalker == null:
		return
	if not bolSynced:
		bolSynced = true
		nodPlayer.nodMicrolight.fltFuel = arrFuel[CityPlayer.Mode.MICROLIGHT] * nodPlayer.nodMicrolight.fltFuelSeconds
		fltClimb = nodPlayer.nodMicrolight.fltEngineClimb
		fltPull = nodPlayer.nodMicrolight.fltEngineSpeed
	fltStall = maxf(fltStall - fltDelta, 0.0)
	fltQuiet = maxf(fltQuiet - fltDelta, 0.0)
	var intMode: int = nodPlayer.intMode
	if not nodPlayer.is_driving():
		intLast = -1
		fltWorking = 0.0
		return
	_burn(intMode, fltDelta)
	_feel(intMode)


func _burn(intMode: int, fltDelta: float) -> void:
	var fltWas: float = arrFuel[intMode]
	if intMode == CityPlayer.Mode.MICROLIGHT:
		var nodMicrolight: MicrolightController = nodPlayer.nodMicrolight
		arrFuel[intMode] = nodMicrolight.fltFuel / maxf(nodMicrolight.fltFuelSeconds, 1.0)
		nodMicrolight.fltEngineClimb = fltClimb * power(intMode)
		nodMicrolight.fltEngineSpeed = fltPull * power(intMode)
	elif has_engine(intMode) and resSettings.pckMinutes[intMode] > 0.0:
		arrFuel[intMode] = maxf(fltWas - fltWorking * fltDelta / (resSettings.pckMinutes[intMode] * 60.0), 0.0)
	if fltWas > FLT_NONE and arrFuel[intMode] <= FLT_NONE:
		nodPlayer.say("Out of fuel: running on the last drops. Find a garage", 6.0)
	elif fltWas * 100.0 > resSettings.fltLow and arrFuel[intMode] * 100.0 <= resSettings.fltLow:
		nodPlayer.say("Fuel is low: a garage can fill it up", 5.0)


## Looks for a crash in how the speed has changed since the last tick.
func _feel(intMode: int) -> void:
	var vc3Now: Vector3 = nodPlayer.velocity()
	if intMode == CityPlayer.Mode.MICROLIGHT:
		vc3Now = nodPlayer.nodMicrolight.get_real_velocity() # Its own goes on pushing into the wall.
	var vc3Change: Vector3 = vc3Now - vc3Last
	var bolSame: bool = intLast == intMode
	vc3Last = vc3Now
	intLast = intMode
	if not bolSame or fltQuiet > 0.0 or nodPlayer.fltSink > 0.0:
		return
	var vc3Flat: Vector3 = Vector3(vc3Change.x, 0.0, vc3Change.z)
	var fltHit: float = vc3Flat.length()
	var varTouch: Variant = _wall_touched(intMode, vc3Flat) if fltHit >= minf(FLT_BUMP, resSettings.fltHitFrom) else null
	if varTouch != null:
		bumped.emit(fltHit, varTouch, vc3Flat.normalized())
	if fltHit < resSettings.fltHitFrom or varTouch == null:
		fltHit = 0.0
	var fltLanding: float = maxf(vc3Change.y - resSettings.fltLandingFrom, 0.0) * resSettings.fltLandingShare
	if intMode != CityPlayer.Mode.JETSKI: # Water gives.
		fltHit += fltLanding
		if fltLanding > 0.0:
			bumped.emit(fltLanding, _underneath(intMode), nodPlayer.body().global_basis.z)
	if fltHit > resSettings.fltHitFrom:
		_crash(intMode, fltHit)


## The ground right under a vehicle.
func _underneath(intMode: int) -> Vector3:
	var nodCar: CarController = nodPlayer.body() as CarController
	if nodCar != null:
		return nodCar.nodBall.global_position + Vector3.DOWN * nodCar.fltBallRadius
	return nodPlayer.body().global_position + (Vector3.DOWN * 0.4 if intMode == CityPlayer.Mode.HOVERBIKE else Vector3.ZERO)


## Where something solid, not just a kerb, has pushed the vehicle along vc3Push, or null.
func _wall_touched(intMode: int, vc3Push: Vector3) -> Variant:
	var nodCar: CarController = nodPlayer.body() as CarController
	if nodCar == null:
		var nodBody: CharacterBody3D = nodPlayer.body() as CharacterBody3D
		for intI: int in range(nodBody.get_slide_collision_count()):
			if absf(nodBody.get_slide_collision(intI).get_normal().y) < 0.7:
				return nodBody.get_slide_collision(intI).get_position()
		if intMode == CityPlayer.Mode.MICROLIGHT and nodBody.is_on_wall():
			return nodBody.global_position + Vector3.UP - vc3Push.normalized() * 1.5
		return null
	var vc3Foot: Vector3 = _underneath(intMode)
	var vc3Reach: Vector3 = -vc3Push.normalized() * (nodCar.fltBallRadius + FLT_WALL_REACH)
	for fltHeight: float in ARR_WALL_HEIGHTS:
		var vc3From: Vector3 = vc3Foot + Vector3.UP * fltHeight
		var prmRay: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(vc3From, vc3From + vc3Reach, 1 | TrafficDraw.INT_LAYER, [nodCar.nodBall.get_rid()])
		var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(prmRay)
		if not dicHit.is_empty() and absf((dicHit["normal"] as Vector3).y) < 0.7:
			return dicHit["position"]
	return null


func _on_knocked(vc3Change: Vector3) -> void:
	var fltHit: float = Vector2(vc3Change.x, vc3Change.z).length()
	intLast = -1 # That change of speed has been counted.
	if fltQuiet <= 0.0 and fltHit > resSettings.fltHitFrom and nodPlayer.is_driving():
		_crash(nodPlayer.intMode, fltHit)


func _crash(intMode: int, fltHit: float) -> void:
	fltQuiet = FLT_QUIET
	var arrWords: Array[String] = []
	if GameSettings.bolCrashDamage:
		arrDamage[intMode] = minf(arrDamage[intMode] + resSettings.damage_from(fltHit), 100.0)
		fltStall = resSettings.stall_from(fltHit)
		if has_engine(intMode) and arrDamage[intMode] > resSettings.fltSmokeFrom:
			arrSmoke[intMode] = resSettings.fltSmoke
		arrWords.append("%s damage %.0f%%" % [CityPlayer.STR_NAMES[intMode], arrDamage[intMode]])
	if GameSettings.bolCrashPizzas and nodDelivery != null:
		var fltSpoilt: float = resSettings.pizza_from(fltHit)
		if nodDelivery.spoil(fltSpoilt) > 0:
			arrWords.append("pizza -%.0f%%" % fltSpoilt)
	print("[Wear] Crash at %.1f m/s on the %s: damage %.0f%%" % [fltHit, CityPlayer.STR_NAMES[intMode], arrDamage[intMode]])
	if not arrWords.is_empty():
		nodPlayer.say("Crash!  %s" % ", ".join(arrWords), 4.0)
	crashed.emit(fltHit)


# ---------------------------------------------------------------- smoke

func _process(fltDelta: float) -> void:
	if nodPlayer == null or nodPlayer.nodWalker == null:
		return
	for intMode: int in CityPlayer.ARR_VEHICLES:
		if arrSmoke[intMode] <= 0.0 and not dicPuffs.has(intMode):
			continue
		arrSmoke[intMode] = maxf(arrSmoke[intMode] - fltDelta, 0.0)
		if not dicPuffs.has(intMode):
			dicPuffs[intMode] = _make_puff()
		var nodPuff: GPUParticles3D = dicPuffs[intMode]
		var nodBody: Node3D = nodPlayer._body(intMode)
		nodPuff.emitting = arrSmoke[intMode] > 0.0 and nodBody.is_visible_in_tree() and GameSettings.bolCrashDamage
		nodPuff.amount_ratio = clampf(arrSmoke[intMode] / maxf(resSettings.fltSmoke, 1.0), 0.05, 1.0)
		nodPuff.global_position = nodBody.global_transform * ARR_ENGINE[intMode]


## Makes the first smoke before it is needed (CityWarmup).
func make_ready() -> void:
	if not dicPuffs.has(CityPlayer.Mode.CAR):
		dicPuffs[CityPlayer.Mode.CAR] = _make_puff()
		dicPuffs[CityPlayer.Mode.CAR].emitting = false


func _make_puff() -> GPUParticles3D:
	var matPuff: StandardMaterial3D = StandardMaterial3D.new()
	matPuff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matPuff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matPuff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	matPuff.vertex_color_use_as_albedo = true
	matPuff.albedo_texture = CarController._puff_texture()
	var mshQuad: QuadMesh = QuadMesh.new()
	mshQuad.size = Vector2(1.0, 1.0)
	mshQuad.material = matPuff
	var matFlow: ParticleProcessMaterial = ParticleProcessMaterial.new()
	matFlow.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	matFlow.emission_sphere_radius = 0.25
	matFlow.direction = Vector3.UP
	matFlow.spread = 18.0
	matFlow.gravity = Vector3(0.3, 0.6, 0.0)
	matFlow.initial_velocity_min = 0.8
	matFlow.initial_velocity_max = 1.6
	matFlow.scale_min = 0.7
	matFlow.scale_max = 1.3
	matFlow.scale_curve = CarController._curve_texture([Vector2(0.0, 0.35), Vector2(1.0, 2.0)])
	matFlow.alpha_curve = CarController._curve_texture([Vector2(0.0, 0.0), Vector2(0.15, 1.0), Vector2(1.0, 0.0)])
	matFlow.color = Color(0.34, 0.34, 0.37, 0.4)
	var nodPuff: GPUParticles3D = GPUParticles3D.new()
	nodPuff.amount = 40
	nodPuff.lifetime = 2.4
	nodPuff.process_material = matFlow
	nodPuff.draw_pass_1 = mshQuad
	nodPuff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodPuff.visibility_aabb = AABB(Vector3(-40.0, -4.0, -40.0), Vector3(80.0, 14.0, 80.0))
	add_child(nodPuff)
	return nodPuff


func _on_origin_shifted(_vc3Offset: Vector3) -> void:
	for intMode: int in dicPuffs:
		dicPuffs[intMode].restart()
