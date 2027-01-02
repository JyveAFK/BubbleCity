class_name TransitLine
extends RefCounted
## A line that something travels by a timetable: to and fro between two stops, or round several and back to the first.
## Pure data: ask at() where a craft is at any time on the line's own clock. It knows no boat: whatever keeps to a path
## over the map at one cruising speed can run on it (the ferries do, FerryBoats).
##
## Leg i goes from stop i to stop i + 1, the last one back to stop 0. So to and fro is two legs, and a round is as many
## as it has stops. The craft are spread evenly over the timetable, so two on a to and fro line are always at, or on the
## way to, opposite ends.
##
## A craft never turns round at a stop: it comes in with the one end and leaves with the other, so it goes bow first and
## stern first by turns (Spot.bolBowFirst), also from one round to the next.


## From one stop to the next.
class Leg:
	extends RefCounted
	## World metres (x, z), and how far along each point is.
	var pckPoints: PackedVector2Array = PackedVector2Array()
	var pckAlong: PackedFloat32Array = PackedFloat32Array()
	## For what flies: how high each point is, metres. Empty: it all stays level.
	var pckHigh: PackedFloat32Array = PackedFloat32Array()

	func set_points(pckPointsIn: PackedVector2Array, pckHighIn: PackedFloat32Array = PackedFloat32Array()) -> void:
		pckPoints = pckPointsIn
		pckHigh = pckHighIn
		pckAlong.clear()
		var fltAlong: float = 0.0
		for intI: int in range(pckPoints.size()):
			if intI > 0:
				var fltStep: float = pckPoints[intI - 1].distance_to(pckPoints[intI])
				fltAlong += fltStep if pckHigh.is_empty() else Vector2(fltStep, pckHigh[intI] - pckHigh[intI - 1]).length()
			pckAlong.append(fltAlong)

	func length() -> float:
		return pckAlong[pckAlong.size() - 1]

	## How high it is so far along, metres: 0 on a level one.
	func high(fltAlong: float) -> float:
		if pckHigh.is_empty():
			return 0.0
		var intI: int = clampi(pckAlong.bsearch(fltAlong), 1, pckAlong.size() - 1)
		return lerpf(pckHigh[intI - 1], pckHigh[intI], clampf(inverse_lerp(pckAlong[intI - 1], pckAlong[intI], fltAlong), 0.0, 1.0))

	## [where, which way it goes there] so far along.
	func at(fltAlong: float) -> PackedVector2Array:
		var intI: int = clampi(pckAlong.bsearch(fltAlong), 1, pckAlong.size() - 1)
		var fltShare: float = clampf(inverse_lerp(pckAlong[intI - 1], pckAlong[intI], fltAlong), 0.0, 1.0)
		# The way is that between the middles of the pieces, so it turns smoothly.
		var vc2Here: Vector2 = (pckPoints[intI] - pckPoints[intI - 1]).normalized()
		var vc2Before: Vector2 = (pckPoints[intI - 1] - pckPoints[intI - 2]).normalized() if intI > 1 else vc2Here
		var vc2After: Vector2 = (pckPoints[intI + 1] - pckPoints[intI]).normalized() if intI + 1 < pckPoints.size() else vc2Here
		var vc2Way: Vector2 = (vc2Before + vc2Here).lerp(vc2Here + vc2After, fltShare).normalized()
		return PackedVector2Array([pckPoints[intI - 1].lerp(pckPoints[intI], fltShare), vc2Way])


## Where a craft is.
class Spot:
	extends RefCounted
	var vc2At: Vector2
	## How high, for what flies (Leg.pckHigh).
	var fltHigh: float = 0.0
	## Where its bow points.
	var vc2Bow: Vector2
	## It goes, or will leave, bow first: the stop it is at is at its stern.
	var bolBowFirst: bool = true
	## At a stop (intStop), or on its way from there to the next.
	var bolStopped: bool = true
	var intStop: int = 0
	## Seconds until it leaves, or gets there; and since it came, or left.
	var fltLeft: float = 0.0
	var fltSince: float = 0.0


var strName: String = ""
var arrStops: Array[String] = []
var arrLegs: Array[Leg] = []
var intCraft: int = 1
## Metres a second, and how fast it gets there and stops again, metres a second each second.
var fltSpeed: float = 12.5
var fltPush: float = 0.5
## Seconds at each stop.
var fltStay: float = 60.0


## Adds a leg along these points, and for what flies how high each is. The line must have its speed by now.
func add_leg(pckPoints: PackedVector2Array, pckHigh: PackedFloat32Array = PackedFloat32Array()) -> void:
	var objLeg: Leg = Leg.new()
	objLeg.set_points(pckPoints, pckHigh)
	arrLegs.append(objLeg)


## How long a leg takes: getting up to speed, along, and slowing down again.
func leg_time(intLeg: int) -> float:
	var fltFar: float = arrLegs[intLeg].length()
	var fltRamp: float = fltSpeed * fltSpeed / fltPush
	return 2.0 * sqrt(fltFar / fltPush) if fltFar < fltRamp else fltFar / fltSpeed + fltSpeed / fltPush


## How far along a leg it is fltTime after leaving.
func _along(intLeg: int, fltTime: float) -> float:
	var fltFar: float = arrLegs[intLeg].length()
	var fltAll: float = leg_time(intLeg)
	var fltUp: float = minf(fltSpeed / fltPush, fltAll * 0.5)
	if fltTime < fltUp:
		return 0.5 * fltPush * fltTime * fltTime
	if fltTime > fltAll - fltUp:
		var fltEnd: float = maxf(fltAll - fltTime, 0.0)
		return fltFar - 0.5 * fltPush * fltEnd * fltEnd
	return 0.5 * fltPush * fltUp * fltUp + (fltTime - fltUp) * fltSpeed


## Once through the whole timetable, seconds.
func period() -> float:
	var fltOut: float = 0.0
	for intLeg: int in range(arrLegs.size()):
		fltOut += fltStay + leg_time(intLeg)
	return fltOut


## Where craft intWhich is at fltClock seconds on the line's clock.
func at(intWhich: int, fltClock: float) -> Spot:
	var fltRounds: float = fltClock / period() + float(intWhich) / float(intCraft)
	var fltTime: float = (fltRounds - floorf(fltRounds)) * period()
	var objSpot: Spot = Spot.new()
	for intLeg: int in range(arrLegs.size()):
		var objLeg: Leg = arrLegs[intLeg]
		var fltGo: float = leg_time(intLeg)
		if fltTime >= fltStay + fltGo and intLeg < arrLegs.size() - 1:
			fltTime -= fltStay + fltGo
			continue
		objSpot.intStop = intLeg
		objSpot.bolBowFirst = posmod(floori(fltRounds) * arrLegs.size() + intLeg, 2) == 0
		objSpot.bolStopped = fltTime < fltStay
		objSpot.fltSince = fltTime if objSpot.bolStopped else fltTime - fltStay
		objSpot.fltLeft = fltStay - fltTime if objSpot.bolStopped else fltStay + fltGo - fltTime
		var fltAlong: float = 0.0 if objSpot.bolStopped else _along(intLeg, objSpot.fltSince)
		var pckAt: PackedVector2Array = objLeg.at(fltAlong)
		objSpot.fltHigh = objLeg.high(fltAlong)
		objSpot.vc2At = pckAt[0]
		objSpot.vc2Bow = pckAt[1] if objSpot.bolBowFirst else -pckAt[1]
		break
	return objSpot


## How long a ride from one stop to another takes once it has left the first, with the stays at those between, seconds.
func ride_time(intFrom: int, intTo: int) -> float:
	var fltOut: float = leg_time(intFrom)
	var intStop: int = next_stop(intFrom)
	while intStop != intTo and intStop != intFrom:
		fltOut += fltStay + leg_time(intStop)
		intStop = next_stop(intStop)
	return fltOut


## The longest anybody waits for a craft, seconds.
func longest_wait() -> float:
	return period() / float(intCraft)


func next_stop(intStop: int) -> int:
	return (intStop + 1) % arrStops.size()


## Seconds until the next craft leaves this stop, or 0 if it is none of the line's.
func until_leaves(intStop: int, fltClock: float) -> float:
	var fltBest: float = INF
	var fltOwn: float = 0.0
	for intLeg: int in range(intStop):
		fltOwn += fltStay + leg_time(intLeg)
	for intWhich: int in range(intCraft):
		var fltTime: float = fltClock + period() * float(intWhich) / float(intCraft)
		fltBest = minf(fltBest, fposmod(fltOwn + fltStay - fltTime, period()))
	return fltBest if fltBest < INF else 0.0
