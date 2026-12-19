class_name CityOrigin
extends Node
## The floating origin (DESIGN.md 5): when the camera gets more than fltShiftDistance from the
## scene's origin, everything shifts back so it is near zero again, and origin_shifted is
## emitted (the same shape as NoisyTerrain's, so in M4 one can hand over to the other). The
## origin itself is kept in whole metres (64-bit ints), so a spot a thousand kilometres out
## is as exact as one at the start: world position = origin + scene position.
##
## Shifts are whole multiples of INT_STEP (400 m), which the blockout's window pattern repeats
## on, so nothing visibly jumps.

signal origin_shifted(vc3Offset: Vector3)

const INT_STEP: int = 400

## Shift once the camera is this far from the scene origin (horizontally), metres.
@export var fltShiftDistance: float = 2000.0
## The node that is kept near the origin (the camera). Moved with each shift.
@export var nodTarget: Node3D

## The scene origin's world position, whole metres.
var intOriginX: int = 0
var intOriginZ: int = 0
var intShifts: int = 0


func _ready() -> void:
	# Before the camera's followers (streaming) look at it this frame.
	process_priority = -10


func _process(_fltDelta: float) -> void:
	if nodTarget == null:
		return
	var vc3At: Vector3 = nodTarget.global_position
	if Vector2(vc3At.x, vc3At.z).length() > fltShiftDistance:
		var intDx: int = roundi(vc3At.x / float(INT_STEP)) * INT_STEP
		var intDz: int = roundi(vc3At.z / float(INT_STEP)) * INT_STEP
		_shift(intDx, intDz)


## The world position (metres, 64-bit) of a scene position.
func world_x(fltSceneX: float) -> float:
	return float(intOriginX) + fltSceneX


func world_z(fltSceneZ: float) -> float:
	return float(intOriginZ) + fltSceneZ


## The scene position of a world position.
func scene_x(fltWorldX: float) -> float:
	return fltWorldX - float(intOriginX)


func scene_z(fltWorldZ: float) -> float:
	return fltWorldZ - float(intOriginZ)


## Moves the target to world x, z (keeping its height), with the origin moved to the nearest
## step so the target lands near zero.
func teleport(fltWorldX: float, fltWorldZ: float) -> void:
	var intNewX: int = roundi(fltWorldX / float(INT_STEP)) * INT_STEP
	var intNewZ: int = roundi(fltWorldZ / float(INT_STEP)) * INT_STEP
	var fltY: float = nodTarget.global_position.y if nodTarget != null else 0.0
	_shift(intNewX - intOriginX, intNewZ - intOriginZ)
	if nodTarget != null:
		nodTarget.global_position = Vector3(fltWorldX - float(intOriginX), fltY, fltWorldZ - float(intOriginZ))


func _shift(intDx: int, intDz: int) -> void:
	if intDx == 0 and intDz == 0:
		return
	intOriginX += intDx
	intOriginZ += intDz
	intShifts += 1
	if nodTarget != null:
		nodTarget.global_position -= Vector3(float(intDx), 0.0, float(intDz))
	print("[CityOrigin] Origin moved to (%d, %d)" % [intOriginX, intOriginZ])
	origin_shifted.emit(Vector3(float(intDx), 0.0, float(intDz)))
