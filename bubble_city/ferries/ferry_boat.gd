class_name FerryBoat
extends Node3D
## One of a ferry line's boats (which kind: FerryHull): drawn where the timetable has it, its ramps, its horn, and its deck, which carries along
## whoever and whatever is on it. FerryBoats runs them all: tick() every physics tick, before anybody else moves.
##
## How it carries is BlimpDeck's way: every tick what is aboard is moved by as much as the boat has moved, outside its own
## speed, so walking on deck is just walking. What stands there with nobody on it keeps its place in the boat's frame, also
## once you are far away. The boat is solid on a layer of its own (INT_LAYER): ground to what the player rides, but not a
## platform to Godot, which would carry a second time.
##
## The ramp at the land is down while it stays, but for the first and last seconds. What still stands on it then is taken
## aboard; for you, the line's clock waits (is_on_ramp).

## The same as the massive blimp's (BlimpDeck): what rides on the one rides on the other.
const INT_LAYER: int = BlimpDeck.INT_LAYER
## The car deck, over the world's zero: level with the port's and the dock's.
const FLT_DECK: float = CityBuildings.Y_DECK + 0.01
## Seconds after it comes in until the ramp is down, and before it leaves that it goes up.
const FLT_OPENS: float = 4.0
const FLT_CLOSES: float = 5.0
## How far up a ramp stands, radians.
const FLT_UP: float = 1.35
## The horn goes this long before the ramp goes up, seconds.
const FLT_HORN: float = 10.0
## Anybody up to this high over the deck is aboard, metres; and what stands on the car deck itself is under this.
const FLT_TALL: float = 14.0
const FLT_ON_DECK: float = 1.6
## Nearer than this to you it is solid; nearer than this to the camera it is drawn, metres.
const FLT_SOLID: float = 220.0
const FLT_SEEN: float = 3500.0
## A vehicle that is this far from where it was left has been taken elsewhere, metres.
const FLT_MOVED: float = 0.5
## Vehicles on deck are kept this share of its half length apart when they are moved off the ramp.
const FLT_APART: float = 0.19


## A vehicle that stands on board: where, in the boat's frame, and where it was put last, in the scene.
class Parked:
	extends RefCounted
	var trnLocal: Transform3D
	var vc3Last: Vector3


var nodPlayer: Rider
var nodOrigin: CityOrigin
var objLine: TransitLine
var intWhich: int = 0
var objHull: FerryHull
## Where it is, by the timetable.
var objSpot: TransitLine.Spot
## Where it is in the scene: a tick ago, now as the physics have it, and where it goes next (a body that is moved gets
## there at the end of the tick).
var trnWas: Transform3D
var trnNow: Transform3D
var trnNext: Transform3D
## How far down the ramp at the stop is, 0 to 1. Solid, it is either down or a wall.
var fltDown: float = 0.0
var dicParked: Dictionary[int, Parked] = {}
var nodBody: AnimatableBody3D
var nodHorn: AudioStreamPlayer3D
var _arrRamps: Array[Node3D] = []
## The ramps' shapes, lying down and standing up: the stern's, then the bow's.
var _arrFlat: Array[CollisionShape3D] = []
var _arrWall: Array[CollisionShape3D] = []
var _nodWash: Node3D = null
var _bolSolid: bool = true
var _bolShifted: bool = false
var _bolHorn: bool = false


func setup(nodPlayerIn: Rider, nodOriginIn: CityOrigin, objLineIn: TransitLine, intWhichIn: int, objHullIn: FerryHull, fltClock: float) -> void:
	nodPlayer = nodPlayerIn
	nodOrigin = nodOriginIn
	objLine = objLineIn
	intWhich = intWhichIn
	objHull = objHullIn
	_add_mesh(objHull.boat(), self)
	for fltWay: float in [1.0, -1.0]:
		var nodHinge: Node3D = Node3D.new()
		nodHinge.transform = Transform3D(Basis(Vector3.UP, 0.0 if fltWay > 0.0 else PI), Vector3(0.0, 0.0, objHull.fltLong * fltWay))
		add_child(nodHinge)
		_arrRamps.append(_add_mesh(objHull.ramp(), nodHinge))
	var mshWash: ArrayMesh = objHull.wash()
	if mshWash != null:
		_nodWash = _add_mesh(mshWash, self)
	nodBody = AnimatableBody3D.new()
	nodBody.name = "Solid"
	nodBody.sync_to_physics = false
	nodBody.top_level = true
	nodBody.collision_layer = INT_LAYER
	nodBody.collision_mask = 0
	objHull.add_solid(nodBody)
	for fltWay: float in [1.0, -1.0]:
		_arrFlat.append(FerryMesh.add_box(nodBody, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03 - 0.25, (objHull.fltLong + objHull.fltRamp * 0.5) * fltWay)),
			Vector3(objHull.fltLanes * 2.0, 0.5, objHull.fltRamp)))
		_arrWall.append(FerryMesh.add_box(nodBody, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, (objHull.fltLong + 0.2) * fltWay)),
			Vector3(objHull.fltEnd * 2.0, 3.0, 0.4)))
	add_child(nodBody)
	nodHorn = AudioStreamPlayer3D.new()
	nodHorn.name = "Horn"
	nodHorn.stream = FerryHorn.stream()
	nodHorn.pitch_scale = objHull.fltPitch
	nodHorn.bus = CitySound.STR_BUS
	nodHorn.unit_size = 30.0
	nodHorn.max_distance = 900.0
	nodHorn.position = Vector3(0.0, objHull.fltHorn, 0.0)
	add_child(nodHorn)
	nodOrigin.origin_shifted.connect(_on_shifted)
	_look_up(fltClock)
	trnNext = _place()
	trnNow = trnNext
	trnWas = trnNext
	_show_now()


func _add_mesh(mshIn: Mesh, nodInto: Node3D) -> Node3D:
	var nodMesh: MeshInstance3D = MeshInstance3D.new()
	nodMesh.mesh = mshIn
	nodMesh.material_override = CityChunk.matBlockout
	nodMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodInto.add_child(nodMesh)
	return nodMesh


func _on_shifted(vc3Offset: Vector3) -> void:
	trnWas.origin -= vc3Offset
	trnNow.origin -= vc3Offset
	trnNext.origin -= vc3Offset
	_bolShifted = true
	for objParked: Parked in dicParked.values():
		objParked.vc3Last -= vc3Offset


# ---------------------------------------------------------------- where it is

func _look_up(fltClock: float) -> void:
	objSpot = objLine.at(intWhich, fltClock)
	fltDown = 0.0
	if objSpot.bolStopped:
		fltDown = minf(smoothstep(0.0, FLT_OPENS, objSpot.fltSince), smoothstep(0.0, FLT_CLOSES, objSpot.fltLeft))


func _place() -> Transform3D:
	return Transform3D(Basis.looking_at(Vector3(objSpot.vc2Bow.x, 0.0, objSpot.vc2Bow.y)),
		Vector3(nodOrigin.scene_x(objSpot.vc2At.x), FLT_DECK, nodOrigin.scene_z(objSpot.vc2At.y)))


## Whether you can drive on and off now.
func is_open() -> bool:
	return objSpot.bolStopped and objSpot.fltSince >= FLT_OPENS and objSpot.fltLeft > FLT_CLOSES


## Seconds until the ramp goes up, while it is open.
func closes_in() -> float:
	return objSpot.fltLeft - FLT_CLOSES


## 1: the land it is at, or has left, is at its stern, -1: at its bow.
func _land_way() -> float:
	return 1.0 if objSpot.bolBowFirst else -1.0


func _local(vc3At: Vector3) -> Vector3:
	return trnNow.affine_inverse() * vc3At


## Whether a scene position is on board: on a deck or anywhere over one.
func is_aboard(vc3At: Vector3) -> bool:
	var vc3In: Vector3 = _local(vc3At)
	var fltLong: float = objHull.fltLong + (objHull.fltRamp if is_open() and vc3In.z * _land_way() > 0.0 else 0.3)
	return absf(vc3In.x) < objHull.fltWide + 0.1 and absf(vc3In.z) < fltLong and vc3In.y > -0.5 and vc3In.y < FLT_TALL


## Whether a vehicle there is held in its place: on the car deck, with the ramp up.
func holds(vc3At: Vector3) -> bool:
	return not is_open() and is_aboard(vc3At) and _local(vc3At).y < FLT_ON_DECK


## Whether something this long (half its length) is on the ramp, or sticks out over it.
func is_on_ramp(vc3At: Vector3, fltHalf: float) -> bool:
	var vc3In: Vector3 = _local(vc3At)
	var fltOut: float = vc3In.z * _land_way()
	return absf(vc3In.x) < objHull.fltLanes + 0.5 and fltOut > objHull.fltLong - fltHalf and fltOut < objHull.fltLong + objHull.fltRamp \
		and vc3In.y > -0.5 and vc3In.y < FLT_TALL


# ---------------------------------------------------------------- every physics tick

func tick(fltClock: float) -> void:
	var bolWasOpen: bool = is_open()
	trnWas = trnNow
	trnNow = trnNext
	var arrAll: Array[int] = nodPlayer.all_of()
	for intI: int in arrAll:
		_note_parked(intI)
	_look_up(fltClock)
	if bolWasOpen and not is_open():
		_clear_ramp()
	trnNext = _place()
	for intI: int in arrAll:
		_move(intI)
	var bolNear: bool = nodPlayer.bolPlaying and nodPlayer.body() != null and nodPlayer.body().global_position.distance_to(trnNow.origin) < FLT_SOLID
	nodBody.transform = trnNext
	# A body moved across the map in one step would hit like a train: not solid for that one.
	_set_solid(bolNear and not _bolShifted)
	_bolShifted = false
	var bolHorn: bool = objSpot.bolStopped and closes_in() < FLT_HORN
	if bolHorn and not _bolHorn:
		nodHorn.play()
	_bolHorn = bolHorn


func _set_solid(bolOn: bool) -> void:
	if bolOn != _bolSolid:
		_bolSolid = bolOn
		for nodShape: Node in nodBody.get_children():
			(nodShape as CollisionShape3D).disabled = not bolOn
	for intEnd: int in range(2):
		var bolFlat: bool = is_open() and (intEnd == 0) == (_land_way() > 0.0)
		_arrFlat[intEnd].disabled = not (bolOn and bolFlat)
		_arrWall[intEnd].disabled = not bolOn or bolFlat


## Takes down what has been left standing on board, and forgets what has been taken away or is ridden again.
func _note_parked(intVehicle: int) -> void:
	var nodWho: Node3D = nodPlayer.body_of(intVehicle)
	if nodWho == null or not nodWho.has_method("carry"):
		return
	var bolStands: bool = nodPlayer.is_out(intVehicle) and not nodWho.is_physics_processing()
	if not bolStands or (dicParked.has(intVehicle) and nodWho.global_position.distance_to(dicParked[intVehicle].vc3Last) > FLT_MOVED):
		dicParked.erase(intVehicle)
	if bolStands and not dicParked.has(intVehicle) and is_aboard(nodWho.global_position):
		_park(intVehicle, trnNow.affine_inverse() * nodWho.global_transform)


func _park(intVehicle: int, trnLocal: Transform3D) -> void:
	var objNew: Parked = Parked.new()
	objNew.trnLocal = trnLocal
	objNew.vc3Last = (trnNow * trnLocal).origin
	dicParked[intVehicle] = objNew


## Vehicles left on the ramp go up it, to the first free place behind.
func _clear_ramp() -> void:
	for intVehicle: int in dicParked:
		var objParked: Parked = dicParked[intVehicle]
		var fltWay: float = signf(objParked.trnLocal.origin.z)
		if absf(objParked.trnLocal.origin.z) < objHull.fltLong - 3.0:
			continue
		var fltZ: float = objHull.fltLong - 4.0
		while fltZ > -objHull.fltLong + 4.0:
			var vc3To: Vector3 = Vector3(objParked.trnLocal.origin.x, objParked.trnLocal.origin.y, fltZ * fltWay)
			if dicParked.values().all(func(objOther: Parked) -> bool: return objOther == objParked or objOther.trnLocal.origin.distance_to(vc3To) > FLT_APART * objHull.fltLong):
				objParked.trnLocal.origin = vc3To
				break
			fltZ -= 1.0


## Moves a body along: one that moves by itself by what the boat did since the last tick, one that stands there to its place.
func _move(intVehicle: int) -> void:
	var nodWho: Node3D = nodPlayer.body_of(intVehicle)
	var bolYours: bool = intVehicle == nodPlayer.intMode
	if dicParked.has(intVehicle):
		var objParked: Parked = dicParked[intVehicle]
		var trnTo: Transform3D = trnNow * objParked.trnLocal
		var fltTo: float = angle_difference(nodWho.global_basis.get_euler().y, trnTo.basis.get_euler().y)
		if trnTo.origin.distance_squared_to(nodWho.global_position) > 0.0000001 or absf(fltTo) > 0.00001:
			nodWho.call("carry", trnTo.origin - nodWho.global_position, fltTo)
			if bolYours:
				nodPlayer.turn_view(fltTo)
		objParked.vc3Last = nodWho.global_position
		return
	if trnWas.is_equal_approx(trnNow) or nodWho == null or not nodWho.has_method("carry") or not nodWho.is_physics_processing() \
			or not nodPlayer.is_out(intVehicle):
		return
	var vc3At: Vector3 = nodWho.global_position
	if not is_aboard(vc3At + trnNow.origin - trnWas.origin):
		return
	var fltTurn: float = angle_difference(trnWas.basis.get_euler().y, trnNow.basis.get_euler().y)
	nodWho.call("carry", trnNow * (trnWas.affine_inverse() * vc3At) - vc3At, fltTurn)
	if bolYours:
		nodPlayer.turn_view(fltTurn)


# ---------------------------------------------------------------- every frame

func _process(_fltDelta: float) -> void:
	_show_now()


## Drawn between two ticks, as you are yourself.
func _show_now() -> void:
	transform = trnWas.interpolate_with(trnNow, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0))
	var nodCamera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	visible = nodCamera == null or nodCamera.global_position.distance_to(global_position) < FLT_SEEN
	for intEnd: int in range(2):
		var bolLand: bool = (intEnd == 0) == (_land_way() > 0.0)
		_arrRamps[intEnd].rotation.x = -FLT_UP * (1.0 - (fltDown if bolLand else 0.0))
	if _nodWash == null:
		return
	# The foam is behind it, whichever way it goes, and grows with its speed.
	var vc3Going: Vector3 = (trnNow.origin - trnWas.origin) * float(Engine.physics_ticks_per_second)
	var fltShare: float = clampf(vc3Going.length() / objLine.fltSpeed, 0.0, 1.0)
	_nodWash.visible = fltShare > 0.03
	_nodWash.transform = Transform3D(Basis(Vector3.UP, 0.0 if vc3Going.dot(-trnNow.basis.z) >= 0.0 else PI).scaled_local(Vector3(1.0, 1.0, lerpf(0.5, 1.0, fltShare))),
		Vector3(0.0, CityGen.objLayout.objRegion.resPreset.fltWaterLevel - FLT_DECK + 0.06 if CityGen.objLayout != null else -1.58, 0.0))
