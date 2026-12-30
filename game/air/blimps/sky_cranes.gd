class_name SkyCranes
extends Node3D
## Flying cranes at the container yards and quays round you: skycranes, and now and then a blimp. They hover over a stack, let the hook down,
## lift a container, carry it to another stack and set it down there. Each keeps to a few stacks near one another, high enough that nothing
## under it is in the way. The places come from CityCellData.pckStacks. How many and how fast: BlimpSettings.

## Seconds between looks for a place to work, and how near and far from you one may be, metres.
const FLT_LOOK: float = 1.5
const FLT_NEAREST: float = 160.0
const FLT_FURTHEST: float = 1100.0
const FLT_DROP: float = 1450.0
const FLT_FADE: float = 1.5
const INT_SPOTS: int = 5
const INT_BOXES: int = 3
## Between its spots, and from one crane's place to another's, metres.
const FLT_SPOTS_APART: float = 13.0
const FLT_SPOTS_REACH: float = 75.0
const FLT_PLACES_APART: float = 170.0
## The hook's rope is never shorter than this, and its load comes down no nearer you than this, metres.
const FLT_ROPE_LEAST: float = 2.5
const FLT_YOU: float = 9.0
const ARR_BOXES: Array[int] = [3, 4, 5, 6, 8, 13, 15]

var nodBlimps: Blimps
var nodAir: AirTraffic
var arrCranes: Array[SkyCrane] = []

var _objDice: RandomNumberGenerator = RandomNumberGenerator.new()
var _fltLook: float = 0.0
var _mmsCrane: MultiMesh
var _mmsBlimp: MultiMesh
var _arrHanging: Array[MultiMesh] = []


func setup(nodBlimpsIn: Blimps) -> void:
	nodBlimps = nodBlimpsIn
	nodAir = nodBlimps.nodAir
	process_priority = nodAir.process_priority
	_objDice.seed = nodAir.intSeed + 13
	var matCar: ShaderMaterial = nodAir.nodDraw.matCar
	_mmsCrane = Blimps.copies(self, "Skycranes", BlimpModels.skycrane(nodAir.intSeed * 10, matCar), 8)
	_mmsBlimp = Blimps.copies(self, "Cranes", BlimpModels.cargo(nodAir.intSeed * 10 + 5, nodBlimps.matFar), 4)
	_arrHanging = [Blimps.copies(self, "Ropes", BlimpModels.rope(matCar), 12), Blimps.copies(self, "Spreaders", BlimpModels.spreader(matCar), 12),
		Blimps.copies(self, "Containers", BlimpModels.container(matCar), 48)]


func _process(fltDelta: float) -> void:
	if nodBlimps == null:
		return
	_fltLook -= fltDelta
	if _fltLook <= 0.0 and nodBlimps.objMap != null:
		_fltLook = FLT_LOOK
		_look_round()
	for mmsEach: MultiMesh in _arrHanging + [_mmsCrane, _mmsBlimp]:
		mmsEach.visible_instance_count = 0
	for intI: int in range(arrCranes.size() - 1, -1, -1):
		var objCrane: SkyCrane = arrCranes[intI]
		if _distance(objCrane) > FLT_DROP or nodAir.share() <= 0.0:
			objCrane.bolLeaving = true
		_work(objCrane, fltDelta)
		_show(objCrane, fltDelta)
		if objCrane.bolLeaving and (objCrane.fltShown <= 0.0 or _distance(objCrane) > FLT_DROP * 1.5):
			nodAir.arrGiants.erase(objCrane.objGiant)
			arrCranes.remove_at(intI)


func _distance(objCrane: SkyCrane) -> float:
	return Vector2(objCrane.fltBaseX - nodAir.camera_x(), objCrane.fltBaseZ - nodAir.camera_z()).length()


# ---------------------------------------------------------------- where they work

func _look_round() -> void:
	var intMany: int = ceili(float(nodBlimps.resSettings.intCranes) * (0.5 if GameSettings.is_light() else 1.0) * nodAir.share() - 0.2)
	if arrCranes.size() >= intMany:
		return
	# The first ones may be close by: you have only just come here.
	var fltNearest: float = 40.0 if arrCranes.is_empty() else FLT_NEAREST
	var arrCells: Array[CityCellData] = []
	for vc2iCell: Vector2i in nodAir.nodStreamer.dicChunks:
		var objData: CityCellData = nodAir.nodStreamer.dicChunks[vc2iCell].objData
		if objData.pckStacks.size() >= CityCellData.INT_STACK * 12 \
				and Vector2(objData.fltOriginX + 200.0 - nodAir.camera_x(), objData.fltOriginZ + 200.0 - nodAir.camera_z()).length() < FLT_FURTHEST + 400.0:
			arrCells.append(objData)
	if arrCells.is_empty():
		return
	for intTry: int in range(6):
		var objTry: SkyCrane = _place_in(arrCells[_objDice.randi() % arrCells.size()], fltNearest)
		if objTry != null:
			arrCranes.append(objTry)
			nodAir.arrGiants.append(objTry.objGiant)
			return


## A crane with a few stacks of a district to work on, or null if there is no room round the one picked.
func _place_in(objData: CityCellData, fltNearest: float) -> SkyCrane:
	@warning_ignore("integer_division")
	var intStacks: int = objData.pckStacks.size() / CityCellData.INT_STACK
	var intMid: int = (_objDice.randi() % intStacks) * CityCellData.INT_STACK
	var objNew: SkyCrane = SkyCrane.new()
	objNew.fltBaseX = objData.fltOriginX + objData.pckStacks[intMid]
	objNew.fltBaseZ = objData.fltOriginZ + objData.pckStacks[intMid + 1]
	var fltFar: float = _distance(objNew)
	if fltFar < fltNearest or fltFar > FLT_FURTHEST:
		return null
	for objOther: SkyCrane in arrCranes:
		if Vector2(objOther.fltBaseX - objNew.fltBaseX, objOther.fltBaseZ - objNew.fltBaseZ).length() < FLT_PLACES_APART:
			return null
	# Not where a massive blimp lowers its hooks.
	for objMassive: MassivePlan.Massive in nodBlimps.arrMassive:
		if objMassive.fltPause < INF:
			var vc3Stop: Vector3 = objMassive.objFlight.at(objMassive.fltPause + 2.0)
			if Vector2(objMassive.objFlight.fltBaseX + vc3Stop.x - objNew.fltBaseX, objMassive.objFlight.fltBaseZ + vc3Stop.z - objNew.fltBaseZ).length() < 200.0:
				return null
	var fltHighest: float = -INF
	for intTry: int in range(60):
		var intAt: int = (_objDice.randi() % intStacks) * CityCellData.INT_STACK if intTry > 0 else intMid
		var vc3Spot: Vector3 = Vector3(objData.pckStacks[intAt] - objData.pckStacks[intMid], objData.pckStacks[intAt + 2] + objData.pckStacks[intAt + 5] * CityPlaceholders.VC3_CONTAINER.y,
			objData.pckStacks[intAt + 1] - objData.pckStacks[intMid + 1])
		if objData.pckStacks[intAt + 5] > 3.0 or Vector2(vc3Spot.x, vc3Spot.z).length() > FLT_SPOTS_REACH:
			continue
		var bolClose: bool = false
		for vc3Other: Vector3 in objNew.arrSpots:
			bolClose = bolClose or Vector2(vc3Other.x - vc3Spot.x, vc3Other.z - vc3Spot.z).length() < FLT_SPOTS_APART
		if bolClose:
			continue
		objNew.arrSpots.append(vc3Spot)
		objNew.pckLie.append(atan2(-objData.pckStacks[intAt + 4], objData.pckStacks[intAt + 3]))
		if objNew.arrSpots.size() >= INT_SPOTS:
			break
	if objNew.arrSpots.size() < 3:
		return null
	# Over everything on the ways between them.
	for vc3A: Vector3 in objNew.arrSpots:
		for vc3B: Vector3 in objNew.arrSpots:
			for intI: int in range(9):
				var vc3P: Vector3 = vc3A.lerp(vc3B, float(intI) / 8.0)
				fltHighest = maxf(fltHighest, nodBlimps.objMap.wide(nodBlimps.objMap.spot(objNew.fltBaseX + vc3P.x, objNew.fltBaseZ + vc3P.z)))
	if fltHighest > objNew.arrSpots[0].y + 85.0:
		return null # Between towers, or not known.
	objNew.bolBlimp = _objDice.randf() < 0.25 and fltHighest < objNew.arrSpots[0].y + 60.0
	objNew.fltHigh = fltHighest + nodBlimps.resSettings.fltCraneOver + FLT_ROPE_LEAST + BlimpModels.FLT_SLING + CityPlaceholders.VC3_CONTAINER.y * 2.0
	objNew.intPaint = [8, 11, 13, 0, 3][_objDice.randi() % 5]
	objNew.fltBeat = _objDice.randf() * 10.0
	for intI: int in range(mini(INT_BOXES, objNew.arrSpots.size() - 1)):
		var objBox: SkyCrane.Box = SkyCrane.Box.new()
		objBox.intPaint = ARR_BOXES[_objDice.randi() % ARR_BOXES.size()]
		objBox.intSpot = intI
		objNew.arrBoxes.append(objBox)
	# It begins over one of them.
	objNew.vc3At = Vector3(objNew.arrSpots[0].x, objNew.fltHigh, objNew.arrSpots[0].z)
	objNew.vc3Was = objNew.vc3At
	objNew.fltYaw = _objDice.randf() * TAU
	_keep_clear(objNew)
	_send(objNew, _objDice.randi() % objNew.arrBoxes.size())
	return objNew


## The everyday craft keep out of all the air it works in.
func _keep_clear(objNew: SkyCrane) -> void:
	var aabbAll: AABB = AABB(objNew.arrSpots[0], Vector3.ZERO)
	for vc3Spot: Vector3 in objNew.arrSpots:
		aabbAll = aabbAll.expand(vc3Spot)
	aabbAll = aabbAll.expand(Vector3(0.0, objNew.fltHigh + (12.0 if objNew.bolBlimp else 0.0), 0.0)).grow(32.0 if objNew.bolBlimp else 14.0)
	objNew.objGiant.vc3Size = aabbAll.size
	var objStill: AirFlight = AirFlight.new()
	objStill.fltBaseX = objNew.fltBaseX
	objStill.fltBaseZ = objNew.fltBaseZ
	for fltTime: float in [0.0, 1.0]:
		objStill.add(fltTime, aabbAll.get_center(), Vector3.ZERO)
	objStill.finish()
	objNew.objGiant.fly(objStill, nodAir.fltClock)


# ---------------------------------------------------------------- what they do

## Off to a spot, turning on the way to face where it goes.
func _send(objCrane: SkyCrane, intSpot: int) -> void:
	objCrane.intGoal = intSpot
	objCrane.vc3From = objCrane.vc3At
	objCrane.vc3To = Vector3(objCrane.arrSpots[intSpot].x, objCrane.fltHigh, objCrane.arrSpots[intSpot].z)
	var vc3Way: Vector3 = objCrane.vc3To - objCrane.vc3From
	objCrane.fltYawFrom = objCrane.fltYaw
	objCrane.fltYawTo = objCrane.fltYaw
	if Vector2(vc3Way.x, vc3Way.z).length() > 5.0:
		objCrane.fltYawTo = objCrane.fltYaw + angle_difference(objCrane.fltYaw, BlimpPlan.yaw_of(Vector2(vc3Way.x, vc3Way.z)))
	var fltFast: float = nodBlimps.resSettings.fltCraneSpeed * (0.45 if objCrane.bolBlimp else 1.0)
	objCrane.begin(SkyCrane.Doing.FLY, maxf(vc3Way.length() * 1.5 / fltFast, absf(objCrane.fltYawTo - objCrane.fltYawFrom) * (9.0 if objCrane.bolBlimp else 3.5)) + 2.0)


func _work(objCrane: SkyCrane, fltDelta: float) -> void:
	var fltWinch: float = nodBlimps.resSettings.fltWinch
	# Nothing comes down on you: it waits.
	if objCrane.intDoing == SkyCrane.Doing.LOWER and _is_you_at(objCrane):
		return
	objCrane.fltSince += fltDelta
	var fltDone: float = clampf(objCrane.fltSince / objCrane.fltLong, 0.0, 1.0)
	var fltEase: float = smoothstep(0.0, 1.0, fltDone)
	match objCrane.intDoing:
		SkyCrane.Doing.FLY:
			objCrane.vc3At = objCrane.vc3From.lerp(objCrane.vc3To, fltEase)
			objCrane.fltYaw = lerpf(objCrane.fltYawFrom, objCrane.fltYawTo, smoothstep(0.0, 0.7, fltDone))
			# What hangs turns to lie as the stack it goes to does.
			var fltGoal: float = objCrane.pckLie[objCrane.intGoal]
			objCrane.fltLie = rotate_toward(objCrane.fltLie, fltGoal if absf(angle_difference(objCrane.fltLie, fltGoal)) < PI * 0.5 else fltGoal + PI, fltDelta * 0.4)
			if fltDone >= 1.0:
				var fltBottom: float = objCrane.top_of(objCrane.intGoal) + CityPlaceholders.VC3_CONTAINER.y + BlimpModels.FLT_SLING
				objCrane.fltRopeFull = maxf(objCrane.fltHigh - fltBottom, FLT_ROPE_LEAST)
				if objCrane.objBox == null:
					# (An own container stands there, and counts in top_of.)
					objCrane.fltRopeFull += CityPlaceholders.VC3_CONTAINER.y
				objCrane.begin(SkyCrane.Doing.LOWER, (objCrane.fltRopeFull - FLT_ROPE_LEAST) * 1.5 / fltWinch + 1.5)
		SkyCrane.Doing.LOWER:
			objCrane.fltRope = lerpf(FLT_ROPE_LEAST, objCrane.fltRopeFull, fltEase)
			if fltDone >= 1.0:
				objCrane.begin(SkyCrane.Doing.HOLD, _objDice.randf_range(3.0, 5.0))
		SkyCrane.Doing.HOLD:
			if fltDone >= 1.0:
				if objCrane.objBox == null:
					for objBox: SkyCrane.Box in objCrane.arrBoxes:
						if objBox.intSpot == objCrane.intGoal:
							objCrane.objBox = objBox
							objCrane.fltLie = objCrane.pckLie[objCrane.intGoal]
				else:
					objCrane.objBox.intSpot = objCrane.intGoal
					objCrane.objBox = null
				objCrane.begin(SkyCrane.Doing.RAISE, (objCrane.fltRopeFull - FLT_ROPE_LEAST) * 1.5 / fltWinch + 1.5)
		SkyCrane.Doing.RAISE:
			objCrane.fltRope = lerpf(objCrane.fltRopeFull, FLT_ROPE_LEAST, fltEase)
			if fltDone >= 1.0:
				_send(objCrane, _next_spot(objCrane))


## With a container on the hook, a free spot; else one with a container, not the one just set down.
func _next_spot(objCrane: SkyCrane) -> int:
	var arrFit: Array[int] = []
	for intI: int in range(objCrane.arrSpots.size()):
		if intI != objCrane.intGoal and objCrane.is_free(intI) == (objCrane.objBox != null):
			arrFit.append(intI)
	return arrFit[_objDice.randi() % arrFit.size()] if not arrFit.is_empty() else objCrane.intGoal


func _is_you_at(objCrane: SkyCrane) -> bool:
	if not nodAir.nodPlayer.bolPlaying:
		return false
	var vc3You: Vector3 = nodAir.nodPlayer.body().global_position
	return Vector2(nodAir.nodOrigin.world_x(vc3You.x) - objCrane.fltBaseX - objCrane.vc3At.x, nodAir.nodOrigin.world_z(vc3You.z) - objCrane.fltBaseZ - objCrane.vc3At.z).length() < FLT_YOU \
		and vc3You.y < objCrane.vc3At.y - objCrane.fltRope


## The hook swings behind as it gets going and ahead as it stops, and comes to rest.
func _swing(objCrane: SkyCrane, fltDelta: float) -> void:
	var fltStep: float = clampf(fltDelta, 0.001, 0.05)
	var vc3Fast: Vector3 = (objCrane.vc3At - objCrane.vc3Was) / maxf(fltDelta, 0.001)
	var vc3Push: Vector3 = (vc3Fast - objCrane.vc3FastWas) / maxf(fltDelta, 0.001)
	objCrane.vc3Was = objCrane.vc3At
	objCrane.vc3FastWas = vc3Fast
	var fltLongRope: float = objCrane.fltRope + BlimpModels.FLT_SLING
	objCrane.vc2SwingFast += (-objCrane.vc2Swing * 9.8 / fltLongRope - objCrane.vc2SwingFast * 0.7 - Vector2(vc3Push.x, vc3Push.z).limit_length(4.0)) * fltStep
	objCrane.vc2Swing = (objCrane.vc2Swing + objCrane.vc2SwingFast * fltStep).limit_length(fltLongRope * 0.3)


func _show(objCrane: SkyCrane, fltDelta: float) -> void:
	_swing(objCrane, fltDelta)
	objCrane.fltShown = move_toward(objCrane.fltShown, 0.0 if objCrane.bolLeaving else 1.0, fltDelta / FLT_FADE)
	objCrane.fltBlades = fposmod(objCrane.fltBlades + fltDelta * nodAir.resSettings.fltBladeTurns * (0.5 if objCrane.bolBlimp else 1.0), 1.0)
	var vc3Base: Vector3 = Vector3(nodAir.nodOrigin.scene_x(objCrane.fltBaseX), 0.0, nodAir.nodOrigin.scene_z(objCrane.fltBaseZ))
	for objBox: SkyCrane.Box in objCrane.arrBoxes:
		if objBox == objCrane.objBox:
			continue
		var vc3Foot: Vector3 = vc3Base + objCrane.arrSpots[objBox.intSpot]
		Blimps.draw_copy(_arrHanging[2], Transform3D(Basis(Vector3.UP, objCrane.pckLie[objBox.intSpot]), vc3Foot), Color(float(objBox.intPaint), 0.0, objCrane.fltShown, 0.0))
	# It bobs a little, nose down as it gets going.
	var fltTime: float = nodAir.fltClock + objCrane.fltBeat
	var vc3Bob: Vector3 = Vector3(sin(fltTime * 0.7), sin(fltTime * 1.1) * 0.6, cos(fltTime * 0.6)) * 0.25
	var basTurn: Basis = Basis(Vector3.UP, objCrane.fltYaw) * Basis(Vector3.RIGHT, 0.0 if objCrane.bolBlimp else clampf(-objCrane.vc3FastWas.length() * 0.008, -0.12, 0.0))
	var vc3Rope: Vector3 = vc3Base + objCrane.vc3At + vc3Bob
	var trnAt: Transform3D = Transform3D(basTurn, vc3Rope - basTurn * (BlimpModels.VC3_BLIMP_ROPE if objCrane.bolBlimp else BlimpModels.VC3_CRANE_ROPE))
	var fltFlash: float = 1.0 if fmod(fltTime, 1.15) < 0.14 else 0.0
	Blimps.draw_copy(_mmsBlimp if objCrane.bolBlimp else _mmsCrane, trnAt, Color(float(objCrane.intPaint), fltFlash, objCrane.fltShown, -objCrane.fltBlades))
	var vc3Hook: Vector3 = vc3Base + objCrane.vc3At + Vector3(objCrane.vc2Swing.x, -objCrane.fltRope, objCrane.vc2Swing.y)
	Blimps.show_rope(_arrHanging, vc3Rope, vc3Hook, objCrane.fltLie, objCrane.objBox.intPaint if objCrane.objBox != null else 0, 1.0 if objCrane.objBox != null else 0.0, objCrane.fltShown)
