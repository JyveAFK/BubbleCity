class_name NewsEvent
extends RefCounted
## One thing in the news: which kind (NewsKind), when, and where. CityNews makes and runs them. NewsPlace
## fills in where on a worker thread; after that the place never changes, so other threads may read it.

enum State { PLANNED, SOON, ON, OVER }

## The outline takes in the roads along its edge, metres.
const FLT_GROW: float = 12.0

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
## Said instead of the kind's own words, or "".
var strShortNow: String = ""
var strTitleNow: String = ""
var strWhatNow: String = ""

## The food critic's order is out, or has been taken.
var bolOrdered: bool = false


func is_on() -> bool:
	return intState == State.ON


func short_name() -> String:
	return resKind.strShort if strShortNow == "" else strShortNow


func title() -> String:
	return _fill(resKind.strTitle if strTitleNow == "" else strTitleNow)


func what() -> String:
	return _fill(resKind.strWhat if strWhatNow == "" else strWhatNow)


func banner() -> String:
	return _fill(resKind.strBanner)


func _fill(strText: String) -> String:
	return strText.format({"place": strPlace, "road": arrClosures[0].strRoad if not arrClosures.is_empty() else ""})


## Whether it has a spot on the map.
func has_place() -> bool:
	return bolPlaced and not resKind.is_city_wide()


## Whether a world position is in its area. Never for one that only closes a road; always for the whole city.
func holds(fltAtX: float, fltAtZ: float) -> bool:
	if resKind.is_city_wide():
		return true
	var vc2At: Vector2 = Vector2(fltAtX - fltBaseX, fltAtZ - fltBaseZ)
	for pckOutline: PackedVector2Array in arrOutlines:
		if Geometry2D.is_point_in_polygon(vc2At, pckOutline):
			return true
	return false


## Metres from a world position to it, 0 inside.
func distance(fltAtX: float, fltAtZ: float) -> float:
	var vc2At: Vector2 = Vector2(fltAtX - fltBaseX, fltAtZ - fltBaseZ)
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
