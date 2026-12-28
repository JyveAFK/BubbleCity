class_name NewsRoads
extends RefCounted
## What the news has done to the roads just now: the closed stretches and the areas where the main roads
## are jammed. CityNews makes a new one whenever that changes and never touches it again, so the routes
## and the traffic can read it on worker threads: current() gives the latest.

static var _objNow: NewsRoads = NewsRoads.new()
static var _objMutex: Mutex = Mutex.new()

var arrClosures: Array[NewsClosure] = []
var arrJams: Array[NewsEvent] = []
var fltJamCost: float = 6.0
## Goes up with each new one.
var intVersion: int = 0


static func current() -> NewsRoads:
	_objMutex.lock()
	var objOut: NewsRoads = _objNow
	_objMutex.unlock()
	return objOut


static func set_current(objNew: NewsRoads) -> void:
	_objMutex.lock()
	objNew.intVersion = _objNow.intVersion + 1
	_objNow = objNew
	_objMutex.unlock()


## Whether the road from vc2A to vc2B (metres from fltBaseX, fltBaseZ) is closed.
func is_closed(vc2A: Vector2, vc2B: Vector2, fltBaseX: float, fltBaseZ: float) -> bool:
	for objClosure: NewsClosure in arrClosures:
		if objClosure.is_on(vc2A, vc2B, fltBaseX, fltBaseZ):
			return true
	return false


## Whether a piece of road of this class is jammed, by its middle in the world.
func is_jammed(intClass: int, fltX: float, fltZ: float) -> bool:
	if arrJams.is_empty() or not is_main(intClass):
		return false
	for objEvent: NewsEvent in arrJams:
		if objEvent.holds(fltX, fltZ):
			return true
	return false


## The roads a jam is on: arterials and the avenues.
static func is_main(intClass: int) -> bool:
	return intClass == CityCellData.RoadClass.ARTERIAL or intClass == CityCellData.RoadClass.DIAGONAL
