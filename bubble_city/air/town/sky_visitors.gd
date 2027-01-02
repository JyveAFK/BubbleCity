class_name SkyVisitors
extends Node3D
## The craft that come and go at the neighbourhood in the sky (SkyTown), so that it is never quiet there: each flies in from far off, comes down on a
## free pad, stands there for a while and leaves the way it came. They are drawn as far off as the neighbourhood itself, they keep clear of the
## blimps, and the city's other craft keep clear of them (AirTraffic.arrGiants). One waits in the air while you, or something of yours, is on its pad.

## Kinds of craft that come here, and how many designs of them.
const ARR_ROLES: Array[int] = [FlyerRoles.Role.PERSONAL, FlyerRoles.Role.TAXI, FlyerRoles.Role.LARGE, FlyerRoles.Role.COURIER, FlyerRoles.Role.LIMO]
## They appear and vanish this far off, and come in this much higher than the deck, metres.
const FLT_FAR: float = 1400.0
const VC2_OVER: Vector2 = Vector2(25.0, 110.0)
const FLT_FAST: float = 34.0
## Metres a second each second.
const FLT_PUSH: float = 2.2
## It comes straight down the last of it, metres and seconds.
const FLT_DROP: float = 13.0
const FLT_DROP_TIME: float = 8.0
## Its way lies within this much of straight out from the pad, radians.
const FLT_SWING: float = 0.3
## Seconds on the pad, and until the next one comes.
const VC2_STAY: Vector2 = Vector2(25.0, 80.0)
const VC2_EMPTY: Vector2 = Vector2(4.0, 35.0)
const FLT_FADE: float = 3.0
## Nobody comes down with you this near the middle of the pad, metres.
const FLT_YOU: float = 15.0
## Solid while you are this near, metres.
const FLT_SOLID: float = 200.0

enum Stage { AWAY, COMING, STANDING, GOING }


## What goes on at a pad.
class Visit:
	extends RefCounted
	var intStage: int = Stage.AWAY
	var vc3Pad: Vector3
	## Straight out from the middle of the town.
	var fltOut: float = 0.0
	var intDesign: int = 0
	var objFlight: AirFlight = null
	var fltStart: float = 0.0
	## When it leaves, or the next one comes (AirTraffic.fltClock).
	var fltUntil: float = 0.0
	var fltBeat: float = 0.0
	var objGiant: AirGiant = AirGiant.new()
	var nodBody: AnimatableBody3D


var nodTown: SkyTown
var nodAir: AirTraffic
var arrVisits: Array[Visit] = []
var _objDice: RandomNumberGenerator = RandomNumberGenerator.new()
var _arrDesigns: Array[MultiMesh] = []
var _arrBoxes: Array[AABB] = []
var _fltBlades: float = 0.0


func setup(nodTownIn: SkyTown, matFar: ShaderMaterial) -> void:
	nodTown = nodTownIn
	nodAir = nodTown.nodAir
	_objDice.seed = nodAir.intSeed + 11
	process_priority = nodAir.process_priority
	for intI: int in range(2 if ViewOptions.is_light() else ARR_ROLES.size()):
		var mshCraft: ArrayMesh = SkyFleet.objNow.craft(ARR_ROLES[intI], nodAir.intSeed + 3 + intI).mesh(matFar)
		_arrDesigns.append(Blimps.copies(self, "Visitors%d" % intI, mshCraft, SkyTownModel.ARR_VISITS.size()))
		_arrBoxes.append(mshCraft.get_aabb())


## The town's place is known.
func begin() -> void:
	for intEighth: int in SkyTownModel.ARR_VISITS:
		var objVisit: Visit = Visit.new()
		objVisit.vc3Pad = SkyTownModel.pad_at(intEighth)
		objVisit.fltOut = float(intEighth) * PI * 0.25
		objVisit.nodBody = AnimatableBody3D.new()
		objVisit.nodBody.collision_layer = CarLook.INT_LAYER
		objVisit.nodBody.collision_mask = 0
		objVisit.nodBody.sync_to_physics = false
		var nodShape: CollisionShape3D = CollisionShape3D.new()
		nodShape.shape = BoxShape3D.new()
		nodShape.disabled = true
		objVisit.nodBody.add_child(nodShape)
		add_child(objVisit.nodBody)
		# Some are there already when you come.
		if _objDice.randf() < 0.65:
			_pick(objVisit)
			_stand(objVisit, _objDice.randf() * TAU)
		else:
			objVisit.fltUntil = nodAir.fltClock + _objDice.randf_range(0.0, 20.0)
		arrVisits.append(objVisit)


func _pick(objVisit: Visit) -> void:
	objVisit.intDesign = _objDice.randi() % _arrDesigns.size()
	objVisit.fltBeat = _objDice.randf() * 10.0
	var aabbCraft: AABB = _arrBoxes[objVisit.intDesign]
	objVisit.objGiant.vc3Size = aabbCraft.size
	objVisit.objGiant.vc3Middle = aabbCraft.get_center()
	var nodShape: CollisionShape3D = objVisit.nodBody.get_child(0) as CollisionShape3D
	(nodShape.shape as BoxShape3D).size = aabbCraft.size * Vector3(0.8, 0.9, 0.9)
	nodShape.position = aabbCraft.get_center()


func _stand(objVisit: Visit, fltYaw: float) -> void:
	objVisit.intStage = Stage.STANDING
	objVisit.objFlight = _new_flight(objVisit)
	for fltTime: float in [0.0, 1.0]:
		objVisit.objFlight.add(fltTime, _pad(objVisit), Vector3(0.0, fltYaw, 0.0))
	objVisit.objFlight.finish()
	objVisit.fltStart = nodAir.fltClock
	objVisit.fltUntil = nodAir.fltClock + _objDice.randf_range(VC2_STAY.x, VC2_STAY.y)


## From the town's middle.
func _pad(objVisit: Visit) -> Vector3:
	return nodTown.trnTown.basis * objVisit.vc3Pad + Vector3(0.0, nodTown.objPlace.fltDeck + 0.06, 0.0)


func _new_flight(_objVisit: Visit) -> AirFlight:
	var objOut: AirFlight = AirFlight.new()
	objOut.fltBaseX = nodTown.objPlace.fltX
	objOut.fltBaseZ = nodTown.objPlace.fltZ
	return objOut


## The whole way in, or with bolOut the whole way away.
func _plan(objVisit: Visit, bolOut: bool) -> AirFlight:
	var vc3Pad: Vector3 = _pad(objVisit)
	var vc3Way: Vector3 = nodTown.trnTown.basis * Vector3.FORWARD.rotated(Vector3.UP, -objVisit.fltOut + _objDice.randf_range(-FLT_SWING, FLT_SWING))
	var vc3Side: Vector3 = vc3Way.cross(Vector3.UP) * _objDice.randf_range(-90.0, 90.0)
	var fltOver: float = _objDice.randf_range(VC2_OVER.x, VC2_OVER.y)
	var fltYawIn: float = atan2(vc3Way.x, vc3Way.z)
	# Made from the pad outwards: [seconds from the pad, where, how far its nose is up, which way it goes].
	var arrOut: Array[Array] = []
	for intI: int in range(5):
		arrOut.append([FLT_DROP_TIME * float(intI) / 4.0, vc3Pad + Vector3(0.0, FLT_DROP * smoothstep(0.0, 1.0, float(intI) / 4.0), 0.0), 0.0])
	var fltUp: float = FLT_FAST / FLT_PUSH
	var fltTime: float = 0.0
	var fltFar: float = 0.0
	while fltFar < FLT_FAR:
		fltTime += 1.0
		fltFar = 0.5 * FLT_PUSH * fltTime * fltTime if fltTime < fltUp else 0.5 * FLT_PUSH * fltUp * fltUp + (fltTime - fltUp) * FLT_FAST
		var fltShare: float = fltFar / FLT_FAR
		var fltLean: float = (0.16 if not bolOut else -0.12) * clampf(1.0 - absf(fltTime - fltUp * 0.5) / (fltUp * 0.5), 0.0, 1.0)
		arrOut.append([FLT_DROP_TIME + fltTime, vc3Pad + vc3Way * fltFar + vc3Side * sin(PI * 0.5 * fltShare) ** 2 + Vector3(0.0, FLT_DROP + fltOver * smoothstep(0.0, 0.7, fltShare), 0.0), fltLean])
	var objOut: AirFlight = _new_flight(objVisit)
	if bolOut:
		var fltStood: float = objVisit.objFlight.pckTurn[-1].y
		var fltTurn: float = angle_difference(fltStood, fltYawIn + PI)
		for arrAt: Array in arrOut:
			objOut.add(arrAt[0], arrAt[1], Vector3(arrAt[2], fltStood + fltTurn * smoothstep(FLT_DROP_TIME * 0.4, FLT_DROP_TIME + 5.0, arrAt[0]), 0.0))
	else:
		var fltLong: float = arrOut[-1][0]
		arrOut.reverse()
		for arrAt: Array in arrOut:
			objOut.add(fltLong - float(arrAt[0]), arrAt[1], Vector3(arrAt[2], fltYawIn, 0.0))
	objOut.finish()
	return objOut


## Whether a flight would come too near something big, but for the town itself.
func _meets(objFlight: AirFlight, objVisit: Visit) -> bool:
	for objGiant: AirGiant in nodAir.arrGiants:
		if objGiant != nodTown.objGiant and objGiant != objVisit.objGiant and objGiant.is_hit_by(objFlight, nodAir.fltClock, 22.0):
			return true
	return false


## Whether you, or something of yours, is on a pad.
func _is_taken(objVisit: Visit) -> bool:
	var vc3Pad: Vector3 = nodTown.trnTown * objVisit.vc3Pad
	for intWhich: int in nodAir.nodPlayer.all_of():
		if nodAir.nodPlayer.is_out(intWhich) and nodAir.nodPlayer.body_of(intWhich) != null:
			var vc3Off: Vector3 = nodAir.nodPlayer.body_of(intWhich).global_position - vc3Pad
			if Vector2(vc3Off.x, vc3Off.z).length() < FLT_YOU and absf(vc3Off.y) < 30.0:
				return true
	return false


func _process(fltDelta: float) -> void:
	if arrVisits.is_empty():
		return
	for mmsEach: MultiMesh in _arrDesigns:
		mmsEach.visible_instance_count = 0
	_fltBlades = fposmod(_fltBlades + fltDelta * 2.7, 1.0)
	for objVisit: Visit in arrVisits:
		_step(objVisit, fltDelta)
		_show(objVisit)


func _step(objVisit: Visit, fltDelta: float) -> void:
	var fltTime: float = nodAir.fltClock - objVisit.fltStart
	match objVisit.intStage:
		Stage.AWAY:
			if nodAir.fltClock < objVisit.fltUntil:
				return
			objVisit.fltUntil = nodAir.fltClock + 5.0
			if nodAir.share() <= 0.0 or _is_taken(objVisit):
				return
			_pick(objVisit)
			_go(objVisit, false)
		Stage.COMING:
			var fltLeft: float = objVisit.objFlight.seconds() - fltTime
			if fltLeft < FLT_DROP_TIME + 1.0 and fltLeft > FLT_DROP_TIME * 0.4 and _is_taken(objVisit):
				objVisit.fltStart += fltDelta # It waits over the pad.
			if fltTime >= objVisit.objFlight.seconds():
				_stand(objVisit, objVisit.objFlight.pckTurn[-1].y)
		Stage.STANDING:
			if nodAir.fltClock >= objVisit.fltUntil:
				objVisit.fltUntil = nodAir.fltClock + 4.0
				_go(objVisit, true)
		Stage.GOING:
			if fltTime >= objVisit.objFlight.seconds():
				objVisit.intStage = Stage.AWAY
				objVisit.fltUntil = nodAir.fltClock + _objDice.randf_range(VC2_EMPTY.x, VC2_EMPTY.y)
				nodAir.arrGiants.erase(objVisit.objGiant)


## Sets off, if the air is clear.
func _go(objVisit: Visit, bolOut: bool) -> void:
	var objFlight: AirFlight = _plan(objVisit, bolOut)
	if _meets(objFlight, objVisit):
		return
	objVisit.objFlight = objFlight
	objVisit.fltStart = nodAir.fltClock
	objVisit.intStage = Stage.GOING if bolOut else Stage.COMING
	if not objVisit.objGiant in nodAir.arrGiants:
		nodAir.arrGiants.append(objVisit.objGiant)


func _show(objVisit: Visit) -> void:
	var nodShape: CollisionShape3D = objVisit.nodBody.get_child(0) as CollisionShape3D
	if objVisit.intStage == Stage.AWAY:
		if not nodShape.disabled:
			nodShape.disabled = true
		return
	objVisit.objGiant.fly(objVisit.objFlight, objVisit.fltStart)
	var fltTime: float = nodAir.fltClock - objVisit.fltStart
	var trnAt: Transform3D = objVisit.objFlight.placed(clampf(fltTime, 0.0, objVisit.objFlight.seconds()))
	trnAt.origin += Vector3(nodAir.nodOrigin.scene_x(nodTown.objPlace.fltX), 0.0, nodAir.nodOrigin.scene_z(nodTown.objPlace.fltZ))
	var fltShown: float = 1.0
	if objVisit.intStage == Stage.COMING:
		fltShown = clampf(fltTime / FLT_FADE, 0.0, 1.0)
	elif objVisit.intStage == Stage.GOING:
		fltShown = clampf((objVisit.objFlight.seconds() - fltTime) / FLT_FADE, 0.0, 1.0)
	var fltFlash: float = 1.0 if fmod(nodAir.fltClock + objVisit.fltBeat, 1.15) < 0.14 else 0.0
	Blimps.draw_copy(_arrDesigns[objVisit.intDesign], trnAt, Color(0.0, fltFlash, fltShown, 0.0 if objVisit.intStage == Stage.STANDING else -_fltBlades))
	var bolNear: bool = nodAir.nodPlayer.bolPlaying and nodAir.nodPlayer.body() != null and nodAir.nodPlayer.body().global_position.distance_to(trnAt.origin) < FLT_SOLID
	objVisit.nodBody.global_transform = trnAt
	if nodShape.disabled == bolNear:
		nodShape.disabled = not bolNear
