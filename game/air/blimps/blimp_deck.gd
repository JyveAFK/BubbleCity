class_name BlimpDeck
extends Node3D
## The top of the massive blimp near you, as a place to be (Jyve, 2026-12-31): its runway, its apron and the back of its hull carry along
## whatever is on or close over them, so you can land there, get off, walk about and find your vehicle where you left it, all while the blimp
## drifts on. It also knows the door at the foot of the control tower (an address that moves, for MissionRunner), the pad with the fuel post
## (for GarageService), and whether you have fallen off.
##
## How it carries: every physics tick you are moved by as much as the blimp has moved, outside your own speed. So a speed up there is one over the
## deck, and getting off, stopping at the pump and hard landings need to know nothing of the blimp. Over the deck and beside it the
## carrying fades out, as if the air there were dragged along, so there is no jolt on the way in or out. The deck is solid on a layer of
## its own (INT_LAYER): ground to what the player rides, but not a platform to Godot, which would carry a second time.

## You have fallen off it, on foot.
signal fell

## The physics layer of the massive blimp.
const INT_LAYER: int = 8
## What it carries fully, in the blimp's own metres on one ten times a cargo blimp's size: this far to each side of its middle, over its runway
## and under it, and past the runway's ends; and how far outside that it fades out.
const FLT_WIDE: float = 80.0
const FLT_OVER: float = 14.0
const FLT_UNDER: float = 48.0
const FLT_PAST: float = 15.0
const FLT_FADE: float = 24.0
## This far under the runway you are no longer on your way down its back: you have fallen off.
const FLT_FALLEN: float = 66.0
## So long after your feet were on it, seconds.
const FLT_FALL_TIME: float = 20.0
## You are at the door this near to it, metres.
const FLT_DOOR_NEAR: float = 3.5
const FLT_DOOR_UP: float = 2.5
## It serves what stands this near the middle of the pad, metres.
const FLT_PAD_NEAR: float = 14.0
## How quickly its own clock makes up for a slow frame, a share each tick.
const FLT_CATCH_UP: float = 0.1
## A vehicle that is this far from where it was left has been taken elsewhere, metres.
const FLT_MOVED: float = 0.5
const STR_DOOR: String = "The control tower on the massive blimp"


## A vehicle that stands on a massive blimp.
class Parked:
	extends RefCounted
	var objOn: MassivePlan.Massive
	## Where it stands in the blimp's frame, and where it was put last, in the scene.
	var trnLocal: Transform3D
	var vc3Last: Vector3


var nodBlimps: Blimps
var nodAir: AirTraffic
var nodPlayer: CityPlayer
var nodOrigin: CityOrigin
var fltScale: float = 1.0
## The massive blimp near you that is solid, or null, and where it is, in the scene: a tick ago, now as the physics have it, and where it goes next
## (a body that is moved gets there at the end of the tick).
var objOf: MassivePlan.Massive = null
var trnWas: Transform3D
var trnNow: Transform3D
var trnNext: Transform3D
var fltClock: float = 0.0
## By CityPlayer.Mode.
var dicParked: Dictionary[int, Parked] = {}
## The doors somebody has asked for.
var dicDoors: Dictionary[MassivePlan.Massive, CityAddresses.Address] = {}
## Seconds since your feet were on it.
var fltSinceDeck: float = INF
var nodSigns: Node3D


func setup(nodBlimpsIn: Blimps) -> void:
	nodBlimps = nodBlimpsIn
	nodAir = nodBlimps.nodAir
	nodPlayer = nodAir.nodPlayer
	nodOrigin = nodAir.nodOrigin
	fltScale = nodBlimps.resSettings.fltMassive * 0.1
	nodOrigin.origin_shifted.connect(_on_shifted)
	nodPlayer.nodDeck = self
	nodSigns = Node3D.new()
	nodSigns.name = "Signs"
	nodSigns.visible = false
	add_child(nodSigns)
	var vc3Door: Vector3 = BlimpModels.VC3_DOOR * fltScale
	GarageService._text(nodSigns, "DELIVERIES", vc3Door + Vector3(-0.35, 3.5, 0.0), 100, -PI * 0.5)
	GarageService._light(nodSigns, vc3Door + Vector3(-2.5, 3.2, 0.0))
	var vc3Post: Vector3 = BlimpModels.VC3_POST * fltScale
	for fltSide: float in [-1.0, 1.0]:
		GarageService._text(nodSigns, "FUEL + REPAIRS", vc3Post + Vector3(fltSide * 0.13 * fltScale, 3.35 * fltScale, 0.0), roundi(74.0 * fltScale), fltSide * PI * 0.5)
	GarageService._light(nodSigns, vc3Post + Vector3(-3.0, 3.6, 0.0))


func _on_shifted(vc3Offset: Vector3) -> void:
	trnWas.origin -= vc3Offset
	trnNow.origin -= vc3Offset
	trnNext.origin -= vc3Offset
	for objParked: Parked in dicParked.values():
		objParked.vc3Last -= vc3Offset


# ---------------------------------------------------------------- where it is

func _place_at(objMassive: MassivePlan.Massive, fltWhen: float) -> Transform3D:
	return nodBlimps.scene_place(objMassive.objFlight, objMassive.objFlight.placed(objMassive.time_at(fltWhen)))


## Where a massive blimp is drawn, in the scene: the one near you between two ticks, as you are yourself.
func shown_at(objMassive: MassivePlan.Massive) -> Transform3D:
	if objMassive != objOf:
		return _place_at(objMassive, nodAir.fltClock)
	return trnWas.interpolate_with(trnNow, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0))


## Every physics tick, before anybody else moves: objNear is the massive blimp you are near, or null.
func tick(fltDelta: float, objNear: MassivePlan.Massive) -> void:
	var arrAll: Array[int] = []
	if nodPlayer.nodWalker != null:
		arrAll.append(int(CityPlayer.Mode.FOOT))
		arrAll.append_array(CityPlayer.vehicles())
	for intI: int in arrAll:
		_note_parked(intI)
	if objNear != objOf:
		objOf = objNear
		fltSinceDeck = INF
		fltClock = nodAir.fltClock
		if objOf != null:
			trnNext = _place_at(objOf, fltClock)
			trnNow = trnNext
			trnWas = trnNext
	elif objOf != null:
		fltClock += fltDelta
		fltClock += (nodAir.fltClock - fltClock) * FLT_CATCH_UP
		trnWas = trnNow
		trnNow = trnNext
		trnNext = _place_at(objOf, fltClock)
	for intI: int in arrAll:
		_move(intI)
	if not arrAll.is_empty():
		_watch_fall(fltDelta)


## How much a spot is carried along with the blimp near you, 0 to 1.
func _share(vc3At: Vector3) -> float:
	if objOf == null:
		return 0.0
	var vc3In: Vector3 = trnNow.affine_inverse() * vc3At / fltScale
	var vc3Out: Vector3 = Vector3(maxf(absf(vc3In.x) - FLT_WIDE, 0.0),
		maxf(vc3In.y - BlimpModels.FLT_RUNWAY - FLT_OVER, BlimpModels.FLT_RUNWAY - FLT_UNDER - vc3In.y),
		maxf(vc3In.z - BlimpModels.VC2_RUNWAY.y - FLT_PAST, BlimpModels.VC2_RUNWAY.x - FLT_PAST - vc3In.z))
	return 1.0 - smoothstep(0.0, FLT_FADE, vc3Out.max(Vector3.ZERO).length())


## Whether a scene position is on it, or right over it.
func is_aboard(vc3At: Vector3) -> bool:
	return _share(vc3At) >= 1.0


# ---------------------------------------------------------------- carrying

## Whether a body is somewhere in the world just now: you on foot, or a vehicle, ridden or not.
func _is_out(intWhich: int) -> bool:
	return nodPlayer.arrPlaced[intWhich] and (intWhich != CityPlayer.Mode.FOOT or nodPlayer.intMode == CityPlayer.Mode.FOOT)


## Takes down what has been left standing on the blimp, and forgets what has been taken away or is ridden again.
func _note_parked(intWhich: int) -> void:
	var nodBody: Node3D = nodPlayer._body(intWhich)
	if nodBody == null or not nodBody.has_method("carry"):
		return
	if not _is_out(intWhich) or nodBody.is_physics_processing() \
			or (dicParked.has(intWhich) and nodBody.global_position.distance_to(dicParked[intWhich].vc3Last) > FLT_MOVED):
		dicParked.erase(intWhich)
	if dicParked.has(intWhich) or not _is_out(intWhich) or nodBody.is_physics_processing() or not is_aboard(nodBody.global_position):
		return
	var objNew: Parked = Parked.new()
	objNew.objOn = objOf
	objNew.trnLocal = trnNow.affine_inverse() * nodBody.global_transform
	dicParked[intWhich] = objNew


## Moves a body along with the blimp: one that moves by itself by its share of what the blimp did since the last tick, one that stands there to
## its place on it, also once you are far away.
func _move(intWhich: int) -> void:
	var nodBody: Node3D = nodPlayer._body(intWhich)
	if dicParked.has(intWhich):
		var objParked: Parked = dicParked[intWhich]
		var trnTo: Transform3D = (trnNow if objParked.objOn == objOf else _place_at(objParked.objOn, nodAir.fltClock)) * objParked.trnLocal
		nodBody.call("carry", trnTo.origin - nodBody.global_position, angle_difference(nodBody.global_basis.get_euler().y, trnTo.basis.get_euler().y))
		objParked.vc3Last = trnTo.origin
		return
	if nodBody == null or not nodBody.has_method("carry") or not nodBody.is_physics_processing():
		return
	var vc3At: Vector3 = nodBody.global_position
	var fltShare: float = _share(vc3At)
	if fltShare <= 0.0:
		return
	var fltTurn: float = angle_difference(trnWas.basis.get_euler().y, trnNow.basis.get_euler().y) * fltShare
	nodBody.call("carry", (trnNow * (trnWas.affine_inverse() * vc3At) - vc3At) * fltShare, fltTurn)
	if intWhich == nodPlayer.intMode:
		nodPlayer.turn_view(fltTurn)


func _watch_fall(fltDelta: float) -> void:
	fltSinceDeck += fltDelta
	var nodWalker: WalkController = nodPlayer.nodWalker
	if objOf == null or nodPlayer.intMode != CityPlayer.Mode.FOOT or not nodWalker.is_physics_processing():
		return
	if nodWalker.is_on_floor():
		fltSinceDeck = 0.0 if _share(nodWalker.global_position) > 0.0 else INF # Also on the round of its sides.
	elif fltSinceDeck < FLT_FALL_TIME and (trnNow.affine_inverse() * nodWalker.global_position).y < (BlimpModels.FLT_RUNWAY - FLT_FALLEN) * fltScale:
		fltSinceDeck = INF
		fell.emit()


# ---------------------------------------------------------------- its door and its pad

## The door of each massive blimp there is, the nearest to world x, z first. They move: whoever has one sees where it is now.
func doors(fltX: float, fltZ: float) -> Array[CityAddresses.Address]:
	var arrOut: Array[CityAddresses.Address] = []
	if nodAir.share() <= 0.0:
		return arrOut
	for objMassive: MassivePlan.Massive in nodBlimps.arrMassive:
		if not dicDoors.has(objMassive):
			var objDoor: CityAddresses.Address = CityAddresses.Address.new()
			objDoor.strAddress = STR_DOOR
			objDoor.bolMoves = true
			dicDoors[objMassive] = objDoor
			_move_door(objMassive)
		arrOut.append(dicDoors[objMassive])
	arrOut.sort_custom(func(objA: CityAddresses.Address, objB: CityAddresses.Address) -> bool:
		return Vector2(objA.fltX - fltX, objA.fltZ - fltZ).length_squared() < Vector2(objB.fltX - fltX, objB.fltZ - fltZ).length_squared())
	return arrOut


func _move_door(objMassive: MassivePlan.Massive) -> void:
	var objDoor: CityAddresses.Address = dicDoors[objMassive]
	var trnAt: Transform3D = shown_at(objMassive)
	var vc3Door: Vector3 = trnAt * (BlimpModels.VC3_DOOR * fltScale)
	objDoor.fltX = nodOrigin.world_x(vc3Door.x)
	objDoor.fltZ = nodOrigin.world_z(vc3Door.z)
	objDoor.fltRise = vc3Door.y - CityGen.ground_height(objDoor.fltX, objDoor.fltZ)
	objDoor.vc2iCell = nodBlimps.objLayout.cell_at(objDoor.fltX, objDoor.fltZ)
	objDoor.vc2Out = Vector2(-trnAt.basis.x.x, -trnAt.basis.x.z).normalized()


## Whether you stand at the door of the massive blimp near you, and that is this one.
func is_at_door(objDoor: CityAddresses.Address) -> bool:
	if objOf == null or dicDoors.get(objOf) != objDoor or nodPlayer.intMode != CityPlayer.Mode.FOOT:
		return false
	var vc3Off: Vector3 = trnNow.affine_inverse() * nodPlayer.nodWalker.global_position - BlimpModels.VC3_DOOR * fltScale
	return Vector2(vc3Off.x, vc3Off.z).length() < FLT_DOOR_NEAR and absf(vc3Off.y) < FLT_DOOR_UP


## The middle of its pad, and the end of the hose at its post, in the scene. Only with a blimp near (objOf).
func pad_at() -> Vector3:
	return trnNow * (BlimpModels.VC3_PAD * fltScale)


func hose_at() -> Vector3:
	return trnNow * ((BlimpModels.VC3_POST + Vector3(-0.7, 1.3, 0.0)) * fltScale)


func _process(_fltDelta: float) -> void:
	if nodBlimps == null:
		return
	for objMassive: MassivePlan.Massive in dicDoors:
		_move_door(objMassive)
	nodSigns.visible = objOf != null
	if objOf != null:
		nodSigns.global_transform = shown_at(objOf)
