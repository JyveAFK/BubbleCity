class_name VehicleWear
extends Node3D
## What driving does to your vehicles: crashes damage them (and spoil the pizzas you carry), damage
## slows them down but never stops them, a crash leaves a badly damaged one smoking for a few minutes, and
## engines burn fuel. Garages put it right (GarageService). How bad a hit is and what it does is in HitFeel (the
## options card's "Crashes"), the other numbers are in WearSettings, and the options card can turn either
## half of a crash off (GameSettings.bolCrashPizzas, bolCrashDamage).
##
## It belongs to the vehicle, not to where it stands: one called with the phone comes as it was left.
## CityPlayer passes the throttle through drive(), so the controllers know nothing of this; only the
## microlight keeps its own fuel, and has its engine's pull turned down here.
##
## What is fitted to the vehicle (VehicleUpgrade) can make crashes milder and a tank last longer, and a mission can change what they
## do to it (Mission.fltVehicleDamage).
##
## A crash is a hit against something solid that the vehicle reports (hit_wall), one with the traffic
## (CityPlayer.knocked), or coming down too fast.

signal crashed(objHit: VehicleHit)
## Any knock against something solid or hard landing, also the small ones that cost nothing (GameJuice). The
## traffic's: CityTraffic.you_hit.
signal bumped(objHit: VehicleHit)

## Seconds after a crash before another counts, so that one wall is one crash.
const FLT_QUIET: float = 0.6
## Where each one smokes from, by CityPlayer.Mode, in its own frame (the rest: PlayerVehicles.engine_at).
const ARR_ENGINE: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3(0.0, 0.2, -0.6), Vector3(0.0, 1.0, -1.7), Vector3(0.0, 0.5, 0.5),
	Vector3(0.0, 1.0, 0.9), Vector3(0.0, 1.0, -1.7), Vector3(0.0, 1.0, 1.6), Vector3(0.0, 1.3, -2.3), Vector3(0.0, 1.5, -2.2)]
const FLT_NONE: float = 0.0001
## A bump sends this much speed at least into what it hits, metres a second.
const FLT_BUMP: float = 2.0

var resSettings: WearSettings
var nodPlayer: CityPlayer
## The orders whose pizzas a crash spoils, or null.
var nodDelivery: CityDelivery

## All by CityPlayer.Mode: percent, the share of a full tank, and seconds of smoke left.
var arrDamage: Array[float] = []
var arrFuel: Array[float] = []
var arrSmoke: Array[float] = []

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


func _init() -> void:
	for arrOf: Array[float] in [arrDamage, arrFuel, arrSmoke]:
		arrOf.resize(PlayerVehicles.count())
	arrDamage.fill(0.0)
	arrFuel.fill(1.0)
	arrSmoke.fill(0.0)


func setup(resNewSettings: WearSettings, nodPlayerIn: CityPlayer, nodDeliveryIn: CityDelivery, nodOrigin: CityOrigin) -> void:
	resSettings = resNewSettings
	nodPlayer = nodPlayerIn
	nodDelivery = nodDeliveryIn
	nodPlayer.nodWear = self
	nodPlayer.knocked.connect(_on_knocked)
	nodOrigin.origin_shifted.connect(_on_origin_shifted)


# ---------------------------------------------------------------- for the dials, the phone and the garages

static func has_engine(intMode: int) -> bool:
	if PlayerVehicles.is_own(intMode) and PlayerVehicles.recipe(intMode).intDrive == VehicleRecipe.Drive.BICYCLE:
		return false
	return intMode != CityPlayer.Mode.FOOT and intMode != CityPlayer.Mode.BICYCLE


## Percent.
func damage(intMode: int) -> float:
	return arrDamage[intMode]


## Minutes flat out on a full tank.
func minutes(intMode: int) -> float:
	return PlayerVehicles.minutes(intMode) if PlayerVehicles.has(intMode) else resSettings.pckMinutes[intMode]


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


## The microlight's tank has another size now (CityPlayer.fit_upgrades): as full as it was.
func fit_tank() -> void:
	if bolSynced:
		nodPlayer.nodMicrolight.fltFuel = arrFuel[CityPlayer.Mode.MICROLIGHT] * nodPlayer.nodMicrolight.fltFuelSeconds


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
	# Yours from the vehicle editor by their files: their numbers change.
	var dicOwn: Dictionary = {}
	var dicFiles: Dictionary[int, String] = PlayerVehicles.own_files()
	for intMode: int in dicFiles:
		dicOwn[dicFiles[intMode]] = [arrDamage[intMode], arrFuel[intMode]]
	return {"damage": arrDamage.slice(0, CityPlayer.Mode.size()), "fuel": arrFuel.slice(0, CityPlayer.Mode.size()), "own": dicOwn}


func restore(dicSaved: Dictionary) -> void:
	_read(dicSaved.get("damage", []), arrDamage, 100.0)
	_read(dicSaved.get("fuel", []), arrFuel, 1.0)
	var dicOwn: Dictionary = dicSaved.get("own", {})
	for varFile: Variant in dicOwn:
		var intMode: int = PlayerVehicles.own_by_file(str(varFile))
		if intMode >= 0:
			arrDamage[intMode] = clampf(float(dicOwn[varFile][0]), 0.0, 100.0)
			arrFuel[intMode] = clampf(float(dicOwn[varFile][1]), 0.0, 1.0)


static func _read(arrFrom: Array, arrInto: Array[float], fltMost: float) -> void:
	for intI: int in range(mini(arrFrom.size(), arrInto.size())):
		arrInto[intI] = clampf(float(arrFrom[intI]), 0.0, fltMost)


# ---------------------------------------------------------------- driving

## The throttle a vehicle really gets for the one asked for. Brakes always work.
func drive(fltWanted: float, bolBoost: bool, bolThrust: bool) -> float:
	var intMode: int = nodPlayer.intMode
	var bolExtra: bool = can_boost(intMode) and (bolBoost and fltWanted > 0.0 or bolThrust and CityPlayer.is_hover(intMode))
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
		for intVehicle: int in CityPlayer.vehicles():
			if nodPlayer._body(intVehicle) != null:
				nodPlayer._body(intVehicle).connect("hit_wall", _on_hit_wall)
		nodPlayer.vehicle_made.connect(func(intMade: int) -> void: nodPlayer._body(intMade).connect("hit_wall", _on_hit_wall))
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
	elif has_engine(intMode) and minutes(intMode) > 0.0:
		var resEngine: VehicleUpgrade = nodPlayer.engine_on(intMode)
		arrFuel[intMode] = maxf(fltWas - fltWorking * (resEngine.fltBurns if resEngine != null else 1.0) * fltDelta / (minutes(intMode) * 60.0), 0.0)
	if fltWas > FLT_NONE and arrFuel[intMode] <= FLT_NONE:
		nodPlayer.say("Out of fuel: running on the last drops. Find a garage", 6.0)
	elif fltWas * 100.0 > resSettings.fltLow and arrFuel[intMode] * 100.0 <= resSettings.fltLow:
		nodPlayer.say("Fuel is low: a garage can fill it up", 5.0)


## Looks for a hard landing in how the speed has changed since the last tick.
func _feel(intMode: int) -> void:
	var vc3Now: Vector3 = nodPlayer.velocity()
	if intMode == CityPlayer.Mode.MICROLIGHT:
		vc3Now = nodPlayer.nodMicrolight.get_real_velocity() # Its own goes on pushing into the ground.
	var fltStopped: float = vc3Now.y - vc3Last.y
	var bolSame: bool = intLast == intMode
	vc3Last = vc3Now
	intLast = intMode
	if not bolSame or nodPlayer.fltSink > 0.0 or intMode == CityPlayer.Mode.JETSKI: # Water gives.
		return
	var fltLanding: float = maxf(fltStopped - resSettings.fltLandingFrom, 0.0) * resSettings.fltLandingShare
	if fltLanding <= 0.0:
		return
	_take(intMode, VehicleHit.make(HitFeel.current(), Vector3.DOWN * fltLanding, Vector3.UP, _underneath(intMode)))


## The vehicle you are on has run into something. The traffic's cars come by way of CityPlayer.knocked.
func _on_hit_wall(objHit: VehicleHit) -> void:
	if nodPlayer.is_driving() and nodPlayer.fltSink <= 0.0 and not objHit.bolTraffic:
		_take(nodPlayer.intMode, objHit)


func _take(intMode: int, objHit: VehicleHit) -> void:
	if fltQuiet > 0.0:
		return
	if objHit.into() >= FLT_BUMP:
		bumped.emit(objHit)
	if objHit.fltHardness >= HitFeel.FLT_CRASH:
		_crash(intMode, objHit)


## The ground right under a vehicle.
func _underneath(intMode: int) -> Vector3:
	var nodCar: CarController = nodPlayer.body() as CarController
	if nodCar != null:
		return nodCar.nodBall.global_position + Vector3.DOWN * nodCar.fltBallRadius
	return nodPlayer.body().global_position + (Vector3.DOWN * 0.4 if CityPlayer.is_hover(intMode) else Vector3.ZERO)


func _on_knocked(objHit: VehicleHit) -> void:
	intLast = -1 # That change of speed has been counted.
	if fltQuiet <= 0.0 and objHit.fltHardness >= HitFeel.FLT_CRASH and nodPlayer.is_driving():
		_crash(nodPlayer.intMode, objHit, true)


## bolTraffic: with one of the other cars, which a ram bar takes.
func _crash(intMode: int, objHit: VehicleHit, bolTraffic: bool = false) -> void:
	fltQuiet = FLT_QUIET
	var resFeel: HitFeel = HitFeel.current()
	var arrWords: Array[String] = []
	var resGadget: VehicleUpgrade = nodPlayer.gadget_on(intMode)
	var fltShare: float = resGadget.fltRam if resGadget != null and bolTraffic else 1.0
	var fltJob: float = MissionRunner.vehicle_damage_times()
	if GameSettings.bolCrashDamage:
		arrDamage[intMode] = minf(arrDamage[intMode] + resFeel.fltDamageMost * objHit.fltHardness * fltShare * (resGadget.fltDamage if resGadget != null else 1.0) * fltJob, 100.0)
		fltStall = resFeel.stall_from(objHit.fltHardness) if fltShare >= 1.0 and fltJob >= 0.5 else 0.0
		if has_engine(intMode) and arrDamage[intMode] > resSettings.fltSmokeFrom:
			arrSmoke[intMode] = resSettings.fltSmoke
		arrWords.append("%s damage %.0f%%" % [CityPlayer.name_of(intMode), arrDamage[intMode]])
	if GameSettings.bolCrashPizzas and nodDelivery != null:
		var fltSpoilt: float = resFeel.fltPizzaMost * objHit.fltHardness * fltShare
		var strSpoilt: String = nodDelivery.spoil(fltSpoilt, objHit)
		if strSpoilt != "":
			arrWords.append(strSpoilt)
	print("[Wear] Crash at %.0f km/h, %.0f degrees, hardness %.2f, on the %s: damage %.0f%%" % [objHit.fltSpeed * 3.6, objHit.fltAngle, objHit.fltHardness,
		CityPlayer.name_of(intMode), arrDamage[intMode]])
	if not arrWords.is_empty():
		nodPlayer.say("Crash!  %s" % ", ".join(arrWords), 4.0)
	crashed.emit(objHit)


# ---------------------------------------------------------------- smoke

func _process(fltDelta: float) -> void:
	if nodPlayer == null or nodPlayer.nodWalker == null:
		return
	for intMode: int in CityPlayer.vehicles():
		if nodPlayer._body(intMode) == null:
			continue
		if arrSmoke[intMode] <= 0.0 and not dicPuffs.has(intMode):
			continue
		arrSmoke[intMode] = maxf(arrSmoke[intMode] - fltDelta, 0.0)
		if not dicPuffs.has(intMode):
			dicPuffs[intMode] = _make_puff()
		var nodPuff: GPUParticles3D = dicPuffs[intMode]
		var nodBody: Node3D = nodPlayer._body(intMode)
		nodPuff.emitting = arrSmoke[intMode] > 0.0 and nodBody.is_visible_in_tree() and GameSettings.bolCrashDamage
		nodPuff.amount_ratio = clampf(arrSmoke[intMode] / maxf(resSettings.fltSmoke, 1.0), 0.05, 1.0)
		nodPuff.global_position = nodBody.global_transform * (PlayerVehicles.engine_at(intMode) if PlayerVehicles.has(intMode) else ARR_ENGINE[intMode])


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
