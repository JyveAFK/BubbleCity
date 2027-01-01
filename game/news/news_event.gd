class_name NewsEvent
extends RefCounted
## One thing in the news: which kind (NewsKind), when, and where. CityNews makes and runs them. NewsPlace
## fills in where on a worker thread; after that the place never changes, so other threads may read it.

enum State { PLANNED, SOON, ON, OVER }

## The outline takes in the roads along its edge, metres.
const FLT_GROW: float = 12.0
## The race's route is looked up in squares this size, and is this near a road it goes along, metres.
const FLT_RACE_SQUARE: float = 16.0
const FLT_RACE_NEAR: float = 8.0
## Each CityFactions.Faction's things: "Elven festival".
const ARR_FACTION_OF: Array[String] = ["Human", "Shorts'", "Elven", "Greenskin", "Undead", "Others'"]

var resKind: NewsKind
var intState: int = State.PLANNED
## What its place is rolled from.
var intRoll: int = 0
## When it is announced, starts and ends: seconds on CityNews's clock.
var fltSaid: float = 0.0
var fltFrom: float = 0.0
var fltTo: float = 0.0

## Where. Its districts and their outline, metres from (fltBaseX, fltBaseZ); empty for the whole city.
var bolPlaced: bool = false
var arrCells: Array[Vector2i] = []
var fltBaseX: float = 0.0
var fltBaseZ: float = 0.0
var arrOutlines: Array[PackedVector2Array] = []
## For the maps, in pairs of points: stripes across it, the outline's dashes, and bars across jammed roads.
var pckStripes: PackedVector2Array = PackedVector2Array()
var pckDashes: PackedVector2Array = PackedVector2Array()
var pckBars: PackedVector2Array = PackedVector2Array()
## Its middle in the world.
var fltX: float = 0.0
var fltZ: float = 0.0
var strPlace: String = ""
var arrClosures: Array[NewsClosure] = []
## A race's route, there and round again, metres from the base, and its points by square: [point, way].
var pckRoute: PackedVector2Array = PackedVector2Array()
var dicRoute: Dictionary[Vector2i, Array] = {}
## A blackout's district by its edges, metres from the base: (x, y) points out of it, z is how far along that way it ends.
var pckEdges: PackedVector3Array = PackedVector3Array()
## A flood's sheet of water, as a mesh's arrays (NewsFlood.make_shape).
var arrSheet: Array = []
## Whose festival, or the two at odds (CityFactions.Faction), or -1.
var intFaction: int = -1
var intRival: int = -1
## Said instead of the kind's own words, or "".
var strShortNow: String = ""
var strTitleNow: String = ""
var strWhatNow: String = ""

## It is only there for a job (MissionRunner), which says when it is over.
var bolJob: bool = false
## The food critic's order is out, or has been taken.
var bolOrdered: bool = false


func is_on() -> bool:
	return intState == State.ON


func short_name() -> String:
	return resKind.strShort if strShortNow == "" else strShortNow


func title() -> String:
	var strUsual: String = resKind.strTitle
	if strUsual == "": # A job may have no news of its own written.
		strUsual = (resKind as Mission).strJobTitle if resKind is Mission and (resKind as Mission).strJobTitle != "" else resKind.strShort
	return _fill(strUsual if strTitleNow == "" else strTitleNow)


func what() -> String:
	return _fill(resKind.strWhat if strWhatNow == "" else strWhatNow)


func banner() -> String:
	return _fill(resKind.strBanner)


func _fill(strText: String) -> String:
	return strText.format({"place": strPlace, "road": arrClosures[0].strRoad if not arrClosures.is_empty() else "",
		"faction": "" if intFaction < 0 else (ARR_FACTION_OF[intFaction] if resKind.bolFestival else CityFactions.STR_NAMES[intFaction]),
		"rival": "" if intRival < 0 else CityFactions.STR_NAMES[intRival]})


## Whether it has a spot on the map.
func has_place() -> bool:
	return bolPlaced and not resKind.is_city_wide()


## Whether a world position is in its area. Never for one that only closes a road; always for the whole city.
func holds(fltAtX: float, fltAtZ: float) -> bool:
	if resKind.bolDesert and CityGen.terrain_at(fltAtX, fltAtZ) != CityTerrainType.Type.DESERT:
		return false
	return resKind.is_city_wide() or is_inside(fltAtX, fltAtZ)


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
		var objClosure: NewsClosure = arrClosures[0]
		var vc2Half: Vector2 = objClosure.vc2Way * objClosure.fltLong * 0.5
		var vc2Mid: Vector2 = Vector2(objClosure.fltX - fltBaseX, objClosure.fltZ - fltBaseZ)
		return CityGeom.closest_on_segment(vc2At, vc2Mid - vc2Half, vc2Mid + vc2Half).distance_to(vc2At)
	if holds(fltAtX, fltAtZ):
		return 0.0
	var fltBest: float = INF
	for pckOutline: PackedVector2Array in arrOutlines:
		fltBest = minf(fltBest, CityGeom.closest_on_boundary(pckOutline, vc2At).distance_to(vc2At))
	return fltBest
