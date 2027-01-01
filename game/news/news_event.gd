class_name NewsEvent
extends StreetArea
## One thing in the news: which kind (NewsKind), when, and where. CityNews makes and runs them. NewsPlace
## fills in where on a worker thread; after that the place never changes, so other threads may read it.

enum State { PLANNED, SOON, ON, OVER }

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

## For the maps, in pairs of points: stripes across it, the outline's dashes, and bars across jammed roads.
var pckStripes: PackedVector2Array = PackedVector2Array()
var pckDashes: PackedVector2Array = PackedVector2Array()
var pckBars: PackedVector2Array = PackedVector2Array()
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
