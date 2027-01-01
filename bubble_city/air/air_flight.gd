class_name AirFlight
extends RefCounted
## One flight, worked out in full before it starts (AirPlan): where the craft is, which way it faces and how it leans at each moment. It never
## changes afterwards, so a worker thread can plan other flights round it while it is flown.

## track() has a place for each of these steps, seconds.
const FLT_STEP: float = 0.5

## What the places are measured from, world metres (64-bit).
var fltBaseX: float = 0.0
var fltBaseZ: float = 0.0
## Seconds from the start, in order, and at each: the place (y: height), and the turn (x: nose up, y: to the left, z: lean to the left), radians.
var pckTimes: PackedFloat32Array = PackedFloat32Array()
var pckAt: PackedVector3Array = PackedVector3Array()
var pckTurn: PackedVector3Array = PackedVector3Array()
## Where it is every FLT_STEP seconds.
var pckTrack: PackedVector3Array = PackedVector3Array()
## The pads it goes between; null: it comes in or leaves at the edge of the map.
var objFrom: RoofPads.Pad = null
var objTo: RoofPads.Pad = null
## When it starts to come down on objTo.
var fltDown: float = INF
## At its end the craft hangs in the air there until it has another flight: an escort.
var bolHolds: bool = false
## Its speed at the end, metres a second, for one that flies on from there.
var fltEndSpeed: float = 0.0


func seconds() -> float:
	return pckTimes[-1]


func add(fltTime: float, vc3At: Vector3, vc3Turn: Vector3) -> void:
	pckTimes.append(fltTime)
	pckAt.append(vc3At)
	pckTurn.append(vc3Turn)


func finish() -> void:
	pckTrack.resize(ceili(seconds() / FLT_STEP) + 1)
	for intI: int in range(pckTrack.size()):
		pckTrack[intI] = at(float(intI) * FLT_STEP)


## The last sample at or before a time.
func _index(fltTime: float) -> int:
	return clampi(pckTimes.bsearch(fltTime, false) - 1, 0, pckTimes.size() - 2)


func at(fltTime: float) -> Vector3:
	return _at(_index(fltTime), fltTime)


func _at(intI: int, fltTime: float) -> Vector3:
	var fltT0: float = pckTimes[intI]
	var fltLong: float = maxf(pckTimes[intI + 1] - fltT0, 0.001)
	var intPre: int = maxi(intI - 1, 0)
	var intPost: int = mini(intI + 2, pckAt.size() - 1)
	# Before the first and after the last it would go on as it was: a place mirrored there.
	var vc3Pre: Vector3 = pckAt[intPre] if intPre < intI else pckAt[intI] * 2.0 - pckAt[intI + 1]
	var vc3Post: Vector3 = pckAt[intPost] if intPost > intI + 1 else pckAt[intI + 1] * 2.0 - pckAt[intI]
	return pckAt[intI].cubic_interpolate_in_time(pckAt[intI + 1], vc3Pre, vc3Post, clampf((fltTime - fltT0) / fltLong, 0.0, 1.0), fltLong,
		pckTimes[intPre] - fltT0 if intPre < intI else -fltLong, pckTimes[intPost] - fltT0 if intPost > intI + 1 else fltLong * 2.0)


func turn(fltTime: float) -> Vector3:
	var intI: int = _index(fltTime)
	return pckTurn[intI].lerp(pckTurn[intI + 1], clampf((fltTime - pckTimes[intI]) / maxf(pckTimes[intI + 1] - pckTimes[intI], 0.001), 0.0, 1.0))


## The craft at a moment, from the flight's base.
func placed(fltTime: float) -> Transform3D:
	return Transform3D(Basis.from_euler(turn(fltTime)), at(fltTime))
