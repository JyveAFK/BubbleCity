class_name RoadState
extends RefCounted
## What is up with the roads just now: the closed stretches and the areas where the main roads
## are jammed. Whoever closes or jams them (CityNews) makes a new one whenever that changes and never touches it again, so the routes
## and the traffic can read it on worker threads: current() gives the latest.

static var _objNow: RoadState = RoadState.new()
static var _objMutex: Mutex = Mutex.new()

var arrClosures: Array[RoadClosure] = []
var arrJams: Array[StreetArea] = []
var arrRaces: Array[StreetArea] = []
var arrDark: Array[StreetArea] = []
var arrFloods: Array[StreetArea] = []
var fltJamCost: float = 6.0
## The traffic goes no faster than this through a flood, metres a second.
var fltFloodSpeed: float = 3.5
## Goes up with each new one.
var intVersion: int = 0


static func current() -> RoadState:
	_objMutex.lock()
	var objOut: RoadState = _objNow
	_objMutex.unlock()
	return objOut


static func set_current(objNew: RoadState) -> void:
	_objMutex.lock()
	objNew.intVersion = _objNow.intVersion + 1
	_objNow = objNew
	_objMutex.unlock()


## Whether nothing has changed on the roads.
func is_quiet() -> bool:
	return arrClosures.is_empty() and arrJams.is_empty() and arrRaces.is_empty() and arrDark.is_empty() and arrFloods.is_empty()


## Whether the way depends on what you ride.
func minds_cars() -> bool:
	for objClosure: RoadClosure in arrClosures:
		if objClosure.intKind == RoadClosure.Kind.ROW:
			return true
	return not arrJams.is_empty()


## Whether the road from vc2A to vc2B (metres from fltBaseX, fltBaseZ) is closed, to a car or to a bike.
func is_closed(vc2A: Vector2, vc2B: Vector2, fltBaseX: float, fltBaseZ: float, bolCar: bool) -> bool:
	for objClosure: RoadClosure in arrClosures:
		if objClosure.intKind == RoadClosure.Kind.CHECK or (objClosure.intKind == RoadClosure.Kind.ROW and not bolCar):
			continue
		if objClosure.is_on(vc2A, vc2B, fltBaseX, fltBaseZ):
			return true
	return false


## Whether a piece of road of this class is jammed, by its middle in the world.
func is_jammed(intClass: int, fltX: float, fltZ: float) -> bool:
	if arrJams.is_empty() or not is_main(intClass):
		return false
	for objArea: StreetArea in arrJams:
		if objArea.holds(fltX, fltZ):
			return true
	return false


## Whether a race goes along a road, by a world position on it and the way it runs there.
func is_race(fltX: float, fltZ: float, vc2Way: Vector2) -> bool:
	for objArea: StreetArea in arrRaces:
		if objArea.is_race_way(fltX, fltZ, vc2Way):
			return true
	return false


## Whether the traffic lights at a junction there are out.
func is_dark(fltX: float, fltZ: float) -> bool:
	for objArea: StreetArea in arrDark:
		if objArea.holds(fltX, fltZ):
			return true
	return false


func is_flooded(fltX: float, fltZ: float) -> bool:
	for objArea: StreetArea in arrFloods:
		if objArea.holds(fltX, fltZ):
			return true
	return false


## The roads a jam is on: arterials and the avenues.
static func is_main(intClass: int) -> bool:
	return intClass == CityCellData.RoadClass.ARTERIAL or intClass == CityCellData.RoadClass.DIAGONAL
