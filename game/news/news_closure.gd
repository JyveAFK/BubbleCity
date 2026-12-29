class_name NewsClosure
extends RefCounted
## A place where the news stops you: a stretch of road closed at both ends (a bridge, or a piece of a main road),
## one row of barriers with a gap at each side that a bike fits through, or a police checkpoint, which has
## those gaps too and lifts its arms for a car after a while. NewsRoads tells the routes and the traffic,
## NewsBarriers puts it up, and the maps mark it (NewsMapMarks).

enum Kind { SHUT, ROW, CHECK }

## The barriers stand this far in from the ends of a bridge, metres, where there is a parapet at each side.
const FLT_IN: float = 6.0

## The gap beside the kerb, metres: a bike fits, a car doesn't.
const FLT_GAP: float = 1.7
## An arm stays up this long, seconds.
const FLT_ARM_UP: float = 4.0

var intKind: int = Kind.SHUT
## The sign on it.
var strSign: String = "ROAD CLOSED"
## Fires burn in drums beside it.
var bolFires: bool = false
## A checkpoint's two arms, the one for those who go vc2Way's way first: seconds each still stays up. Only for the
## main thread, unlike the rest.
var pckUp: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
## Its middle in the world, the way it runs, how long it is between the barriers and how wide, metres.
var fltX: float = 0.0
var fltZ: float = 0.0
var vc2Way: Vector2 = Vector2.RIGHT
var fltLong: float = 40.0
var fltWide: float = 14.0
var bolBridge: bool = false
## How high the road is at the two ends; on the ground (not a bridge) that is looked up.
var fltHeightA: float = 0.0
var fltHeightB: float = 0.0
var strRoad: String = ""


## Where the barriers stand: at vc2Way * -fltLong / 2 from the middle, and the other end.
func end_x(intEnd: int) -> float:
	return fltX + float(vc2Way.x) * fltLong * (0.5 if intEnd > 0 else -0.5)


func end_z(intEnd: int) -> float:
	return fltZ + float(vc2Way.y) * fltLong * (0.5 if intEnd > 0 else -0.5)


func end_height(intEnd: int) -> float:
	if bolBridge:
		return fltHeightB if intEnd > 0 else fltHeightA
	return CityGen.ground_height(end_x(intEnd), end_z(intEnd))


## How many rows of barriers: one at each end, or one across the middle.
func rows() -> int:
	return 2 if intKind == Kind.SHUT else 1


## Whether a world position is on the closed stretch, or within fltRoom of it.
func holds(fltAtX: float, fltAtZ: float, fltRoom: float = 0.0) -> bool:
	var vc2To: Vector2 = Vector2(fltAtX - fltX, fltAtZ - fltZ)
	return absf(vc2To.dot(vc2Way)) < fltLong * 0.5 + fltRoom and absf(vc2To.cross(vc2Way)) < fltWide * 0.5 + fltRoom


## Whether a piece of road from vc2A to vc2B (metres from fltBaseX, fltBaseZ) goes over it.
func is_on(vc2A: Vector2, vc2B: Vector2, fltBaseX: float, fltBaseZ: float) -> bool:
	var vc2Mid: Vector2 = Vector2(fltX - fltBaseX, fltZ - fltBaseZ)
	if CityGeom.closest_on_segment(vc2Mid, vc2A, vc2B).distance_to(vc2Mid) > 4.0:
		return false
	return absf((vc2B - vc2A).normalized().dot(vc2Way)) > 0.9
