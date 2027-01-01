class_name StreetArea
extends RefCounted
## An area of the city where something is going on that the roads and the traffic have to know of: a jam, a race and its route, a blackout, a
## flood, closed roads (RoadClosure). RoadState lists them. What it is about is the game's business (NewsEvent extends this).

## The outline takes in the roads along its edge, metres.
const FLT_GROW: float = 12.0
## The race's route is looked up in squares this size, and is this near a road it goes along, metres.
const FLT_RACE_SQUARE: float = 16.0
const FLT_RACE_NEAR: float = 8.0
## How far in from the edge a flood reaches its full depth, metres.
const FLT_RIM: float = 30.0
## Where. Its districts and their outline, metres from (fltBaseX, fltBaseZ); empty for the whole city.
var bolPlaced: bool = false
var arrCells: Array[Vector2i] = []
var fltBaseX: float = 0.0
var fltBaseZ: float = 0.0
var arrOutlines: Array[PackedVector2Array] = []
## Its middle in the world.
var fltX: float = 0.0
var fltZ: float = 0.0
var strPlace: String = ""
var arrClosures: Array[RoadClosure] = []
## A race's route, there and round again, metres from the base, and its points by square: [point, way].
var pckRoute: PackedVector2Array = PackedVector2Array()
var dicRoute: Dictionary[Vector2i, Array] = {}


## Whether a world position is in it. NewsEvent has more to say about that.
func holds(fltAtX: float, fltAtZ: float) -> bool:
	return is_inside(fltAtX, fltAtZ)


## Whether it is inside the outline of its districts.
func is_inside(fltAtX: float, fltAtZ: float) -> bool:
	var vc2At: Vector2 = Vector2(fltAtX - fltBaseX, fltAtZ - fltBaseZ)
	for pckOutline: PackedVector2Array in arrOutlines:
		if Geometry2D.is_point_in_polygon(vc2At, pckOutline):
			return true
	return false


## Whether the race goes along a road here, the way it runs.
func is_race_way(fltAtX: float, fltAtZ: float, vc2Way: Vector2) -> bool:
	var vc2At: Vector2 = Vector2(fltAtX - fltBaseX, fltAtZ - fltBaseZ)
	var vc2iAt: Vector2i = Vector2i((vc2At / FLT_RACE_SQUARE).floor())
	for intZ: int in range(-1, 2):
		for intX: int in range(-1, 2):
			for arrPoint: Array in dicRoute.get(vc2iAt + Vector2i(intX, intZ), []):
				if vc2Way.dot(arrPoint[1]) > 0.85 and absf((vc2At - (arrPoint[0] as Vector2)).cross(arrPoint[1])) < FLT_RACE_NEAR \
						and absf((vc2At - (arrPoint[0] as Vector2)).dot(arrPoint[1])) < FLT_RACE_SQUARE:
					return true
	return false


## Metres from a world position to it, 0 inside.
func distance(fltAtX: float, fltAtZ: float) -> float:
	var vc2At: Vector2 = Vector2(fltAtX - fltBaseX, fltAtZ - fltBaseZ)
	if not pckRoute.is_empty():
		var fltNearest: float = INF
		for intI: int in range(pckRoute.size() - 1):
			fltNearest = minf(fltNearest, CityGeom.closest_on_segment(vc2At, pckRoute[intI], pckRoute[intI + 1]).distance_to(vc2At))
		return fltNearest
	if arrOutlines.is_empty():
		var objClosure: RoadClosure = arrClosures[0]
		var vc2Half: Vector2 = objClosure.vc2Way * objClosure.fltLong * 0.5
		var vc2Mid: Vector2 = Vector2(objClosure.fltX - fltBaseX, objClosure.fltZ - fltBaseZ)
		return CityGeom.closest_on_segment(vc2At, vc2Mid - vc2Half, vc2Mid + vc2Half).distance_to(vc2At)
	if holds(fltAtX, fltAtZ):
		return 0.0
	var fltBest: float = INF
	for pckOutline: PackedVector2Array in arrOutlines:
		fltBest = minf(fltBest, CityGeom.closest_on_boundary(pckOutline, vc2At).distance_to(vc2At))
	return fltBest


## How much of its full depth the flood has at a spot, 0 (outside) to 1, metres from its base.
static func share_at(objOf: StreetArea, vc2At: Vector2) -> float:
	for pckOutline: PackedVector2Array in objOf.arrOutlines:
		if Geometry2D.is_point_in_polygon(vc2At, pckOutline):
			return clampf(CityGeom.closest_on_boundary(pckOutline, vc2At).distance_to(vc2At) / FLT_RIM, 0.01, 1.0)
	return 0.0
