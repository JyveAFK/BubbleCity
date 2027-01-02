class_name TrafficDriver
extends RefCounted
## What the traffic's drivers decide, for one TrafficCar at a time, a few times a second: which way to
## go, which lane, how hard to pull or brake for bends, for whatever is in front and for the junction
## ahead, and when to overtake. CityTraffic calls think(); TrafficCar.move() carries it out.
##
## You are one of the cars here (CityTraffic.objYou), so they brake for you, give way to you and drive
## round you like any other.

## Sideways room to something in the way, metres.
const FLT_CLEARANCE: float = 0.35
## The gap left to the one in front when standing, metres.
const FLT_GAP: float = 2.2
## Things this far above or below are on another road, metres.
const FLT_LEVEL: float = 3.0
## Someone it was overtaking who has got this far ahead has got away, metres.
const FLT_PASS_LOST: float = 60.0
## Cars behind each other are a row, to be passed all at once, if the gap between them is no longer than its own car and this, metres.
const FLT_ROW_GAP: float = 8.0
## Moving out and back in again takes about this long, seconds.
const FLT_PASS_SIDEWAYS: float = 2.5
## It only pulls out if at least this much road would be left between it and whoever comes the other way, metres.
const FLT_PASS_SPARE: float = 30.0
## Turns this close to each other can't both be driven at once, metres.
const FLT_CONFLICT: float = 2.7
## Added for each lorry: its trailer cuts the corner, metres.
const FLT_CONFLICT_TRAILER: float = 1.6
## A bus starts to look out for a stop this far off, moves over to the kerb this far off, and counts as at it
## within this, metres.
const FLT_STOP_SEEN: float = 90.0
const FLT_STOP_PULLS_IN: float = 38.0
const FLT_STOP_THERE: float = 1.5
## Having left one, it passes any other this near, metres.
const FLT_STOP_NEXT: float = 25.0
## The hardest anyone brakes, metres a second squared.
const FLT_BRAKE_MAX: float = 9.0
## About how fast cars go round a roundabout, radians a second.
const FLT_RING_PACE: float = 0.4
## A road with a police checkpoint is taken this many times as often, or there would hardly be a queue.
const FLT_TO_CHECK: float = 3.0
## A gate's door goes up for a car this near, metres, and stays up this long after it, seconds.
const FLT_GATE_SEES: float = 26.0
const FLT_GATE_AFTER: float = 1.6
## How far a car looks in this many stretches.
const INT_STRETCHES: int = 7


static func think(objCar: TrafficCar, nodTraffic: CityTraffic, fltSince: float) -> void:
	var objGraph: TrafficGraph = nodTraffic.objGraph
	if objCar.fltHurt > 0.0:
		objCar.fltHurt -= fltSince
		objCar.fltAccel = -FLT_BRAKE_MAX
		return
	objCar.fltStood = objCar.fltStood + fltSince if objCar.fltSpeed < 0.3 else 0.0
	objCar.fltPushes = maxf(objCar.fltPushes - fltSince, 0.0)
	_plan(objCar, objGraph)
	if not objCar.bolTurning:
		_keep_lane(objCar, nodTraffic)
	_weave(objCar, fltSince)
	var fltStop: float = _for_stop(objCar, nodTraffic, fltSince)
	var fltV: float = objCar.fltSpeed
	var fltWish: float = _wish(objCar, objGraph)
	var fltPull: float = objCar.fltPull * (1.0 - pow(fltV / maxf(fltWish, 0.5), 4.0)) if fltV <= fltWish else -minf(objCar.fltBrake, (fltV - fltWish) * 1.5)
	fltPull = minf(fltPull, minf(fltStop, _for_cars(objCar, nodTraffic, fltSince)))
	if not objCar.bolTurning and not objCar.bolGoing:
		fltPull = minf(fltPull, _for_junction(objCar, nodTraffic, fltSince))
	if not objCar.bolTurning and not objCar.objPath.arrChecks.is_empty():
		fltPull = minf(fltPull, _for_check(objCar, nodTraffic, fltSince))
	if objGraph.bolGates:
		fltPull = minf(fltPull, _for_gate(objCar, objGraph))
	objCar.fltAccel = clampf(fltPull, -FLT_BRAKE_MAX, objCar.fltPull)
	if objCar.fltStood > 20.0 and objCar.fltPushes <= 0.0 and (objCar.bolTurning or objCar.bolGoing):
		objCar.fltPushes = 3.0
		objCar.fltStood = 10.0


# ---------------------------------------------------------------- where to

## Fills in the road after this one, the one after that, and the turn between.
static func _plan(objCar: TrafficCar, objGraph: TrafficGraph) -> void:
	if objCar.intNext < 0:
		objCar.intNext = _choose(objCar, objGraph, objCar.intEdge)
		objCar.bolRoadEnds = objCar.intNext < 0
		if objCar.intNext < 0:
			return
	if objCar.intAfter < 0:
		objCar.intAfter = _choose(objCar, objGraph, objCar.intNext)
	if objCar.objTurn != null or objCar.bolTurning:
		return
	var objEdge: TrafficGraph.Edge = objGraph.arrEdges[objCar.intEdge]
	var objNext: TrafficGraph.Edge = objGraph.arrEdges[objCar.intNext]
	objCar.intTurns = _turns(objEdge, objNext)
	var intLast: int = objNext.pckLanes.size() - 1
	objCar.intNextLane = clampi(objCar.intLane, 0, intLast)
	if objNext.bolHighway:
		# Through an interchange each lane has its own link.
		objCar.intNextLane = clampi(objCar.intLane if objEdge.pckLanes.size() > 1 else 2, 0, intLast)
	elif objGraph.arrJunctions[objEdge.intTo].fltRing > 0.0:
		# Off a roundabout into the lane on the same side, so two can leave side by side.
		objCar.intNextLane = 0 if objGraph.ring_inside(objCar.intEdge, objCar.intNext) else intLast
	elif objCar.intAfter >= 0:
		objCar.intNextLane = _lane_wanted(objGraph, objCar.intNext, objCar.intAfter, objCar.intNextLane)
	if objCar.objTrailer != null and float(objCar.intTurns) * objGraph.fltKeep > 0.0 and objGraph.arrJunctions[objEdge.intTo].fltRing <= 0.0:
		objCar.intNextLane = 0 # Round a tight corner a lorry swings out into the inside lane.
	objCar.objTurn = objGraph.turn(objCar.intEdge, objEdge.pckLanes[objCar.intLane], objCar.intNext, objNext.pckLanes[objCar.intNextLane], objCar.is_long())


## 1: right, -1: left, 0: straight on.
static func _turns(objFrom: TrafficGraph.Edge, objTo: TrafficGraph.Edge) -> int:
	var fltAngle: float = objFrom.way(objFrom.fltLeave).angle_to(objTo.way(objTo.fltStart))
	return 0 if absf(fltAngle) < 0.6 else (1 if fltAngle > 0.0 else -1)


## The lane of a street to be in for the road after it: at a roundabout the inside one to go far round,
## the outside one for the first exits.
static func _lane_wanted(objGraph: TrafficGraph, intEdge: int, intNext: int, intNow: int) -> int:
	var objEdge: TrafficGraph.Edge = objGraph.arrEdges[intEdge]
	var intLast: int = objEdge.pckLanes.size() - 1
	if objGraph.arrJunctions[objEdge.intTo].fltRing > 0.0:
		return 0 if objGraph.ring_inside(intEdge, intNext) else intLast
	return _lane_for(_turns(objEdge, objGraph.arrEdges[intNext]), intLast, intNow, objGraph.fltKeep)


static func _lane_for(intTurns: int, intLast: int, intNow: int, fltKeep: float) -> int:
	if intTurns == 0:
		return intNow
	return intLast if float(intTurns) * fltKeep > 0.0 else 0


## The road to take at the end of an Edge, or -1 if it ends there.
static func _choose(objCar: TrafficCar, objGraph: TrafficGraph, intFrom: int) -> int:
	var objFrom: TrafficGraph.Edge = objGraph.arrEdges[intFrom]
	var objHere: TrafficGraph.Junction = objGraph.arrJunctions[objFrom.intTo]
	if objCar.objChased != null:
		var intTrail: int = _on_trail(objCar.objChased, objHere, intFrom)
		if intTrail >= 0:
			return intTrail
	if objCar.bolRacing:
		for intOut: int in objHere.pckOut:
			if intOut != objFrom.intTwin and objGraph.arrEdges[intOut].bolRace and not objGraph.arrEdges[intOut].bolClosed:
				return intOut
	var arrWeights: Array[float] = []
	var fltTotal: float = 0.0
	for intOut: int in objHere.pckOut:
		var objOut: TrafficGraph.Edge = objGraph.arrEdges[intOut]
		var fltWeight: float = 0.0
		if intOut != objFrom.intTwin and (objOut.bolWide or not objCar.is_long()) and (objOut.bolHighway or not objCar.bolHighwayOnly):
			fltWeight = 3.0 if _turns(objFrom, objOut) == 0 else 1.0
			if not objOut.bolHighway:
				if objOut.fltSpeed > 11.0:
					fltWeight *= 6.0 if objCar.bolOvertakes else 2.0
				if objCar.enmRole == TrafficFleet.Role.BUS and not objOut.pckStops.is_empty():
					fltWeight *= 4.0
				if objGraph.arrJunctions[objOut.intTo].pckOut.size() < 2:
					fltWeight *= 0.02 # A dead end.
		if objOut.bolClosed:
			fltWeight = 0.0
		elif objOut.bolJam and not objFrom.bolJam:
			fltWeight *= 0.04
		elif not objOut.arrChecks.is_empty():
			fltWeight *= FLT_TO_CHECK
		# Rather not into a queue.
		fltWeight /= 1.0 + 30.0 * float(objOut.intCars) / objOut.fltLength
		arrWeights.append(fltWeight)
		fltTotal += fltWeight
	if fltTotal <= 0.0:
		if objCar.bolHighwayOnly:
			return -1 # CityTraffic takes it off the road.
		if objCar.is_long() and objHere.fltRing <= 0.0:
			return _least_turn(objGraph, objFrom, objHere)
		return objFrom.intTwin
	var fltPick: float = randf() * fltTotal
	for intI: int in range(arrWeights.size()):
		fltPick -= arrWeights[intI]
		if fltPick <= 0.0 and arrWeights[intI] > 0.0:
			return objHere.pckOut[intI]
	return objFrom.intTwin


## No wide road goes on from here: for a bus or a lorry the straightest way on that is not a dead end, or
## -1. It never turns round in the road.
static func _least_turn(objGraph: TrafficGraph, objFrom: TrafficGraph.Edge, objHere: TrafficGraph.Junction) -> int:
	var intBest: int = -1
	var fltBest: float = 1.0
	for intOut: int in objHere.pckOut:
		var objOut: TrafficGraph.Edge = objGraph.arrEdges[intOut]
		var fltAngle: float = absf(objFrom.way(objFrom.fltLeave).angle_to(objOut.way(objOut.fltStart)))
		if intOut != objFrom.intTwin and not objOut.bolClosed and fltAngle < fltBest and objGraph.arrJunctions[objOut.intTo].pckOut.size() > 1:
			fltBest = fltAngle
			intBest = intOut
	return intBest


## The way the one it chases went at a junction, or -1.
static func _on_trail(objAhead: TrafficCar, objHere: TrafficGraph.Junction, intFrom: int) -> int:
	var pckWay: PackedInt32Array = objAhead.pckTrail.duplicate()
	pckWay.append(objAhead.intEdge)
	pckWay.append(objAhead.intNext)
	pckWay.append(objAhead.intAfter)
	for intI: int in range(pckWay.size() - 2, -1, -1):
		if pckWay[intI] == intFrom and pckWay[intI + 1] >= 0 and objHere.pckOut.has(pckWay[intI + 1]):
			return pckWay[intI + 1]
	return -1


## Moves over to the lane its next turn is from, when there is room.
static func _keep_lane(objCar: TrafficCar, nodTraffic: CityTraffic) -> void:
	var objEdge: TrafficGraph.Edge = objCar.objPath
	var intLast: int = objEdge.pckLanes.size() - 1
	if intLast < 1 or objCar.bolGoing or objCar.bolPassing or objCar.intNext < 0:
		return
	var objNext: TrafficGraph.Edge = nodTraffic.objGraph.arrEdges[objCar.intNext]
	var intWant: int = objCar.intLane
	if not objEdge.bolHighway:
		intWant = _lane_wanted(nodTraffic.objGraph, objCar.intEdge, objCar.intNext, objCar.intLane)
		if objCar.enmRole == TrafficFleet.Role.BUS and _stop_ahead(objCar, objEdge) >= 0:
			intWant = intLast # The kerb first, then the lane it turns from.
	elif objNext.pckLanes.size() == 1:
		intWant = intLast
	elif objNext.pckLanes.size() == 2:
		intWant = mini(objCar.intLane, 1)
	if intWant == objCar.intLane or objEdge.fltLeave - objCar.fltS > 250.0:
		return
	var intStep: int = objCar.intLane + signi(intWant - objCar.intLane)
	if _room(objCar, nodTraffic, objEdge.pckLanes[intStep]):
		_take_lane(objCar, intStep)


static func _take_lane(objCar: TrafficCar, intLane: int) -> void:
	objCar.intLane = intLane
	objCar.fltSideTo = objCar.objPath.pckLanes[intLane]
	objCar.objTurn = null


## Whether it can move over to fltSide without cutting anyone up.
static func _room(objCar: TrafficCar, nodTraffic: CityTraffic, fltSide: float) -> bool:
	var fltOver: float = fltSide - objCar.fltSide
	for objOther: TrafficCar in nodTraffic.near(objCar.vc2At):
		if objOther.driver() == objCar or absf(objOther.fltHeight - objCar.fltHeight) > FLT_LEVEL:
			continue
		var vc2To: Vector2 = objOther.vc2At - objCar.vc2At
		if absf(objCar.vc2Way.cross(vc2To) - fltOver) > objCar.fltHalfWide + objOther.half_across() + 0.5:
			continue
		var fltAhead: float = objCar.vc2Way.dot(vc2To)
		var fltFaster: float = objOther.fltSpeed * objCar.vc2Way.dot(objOther.vc2Way) - objCar.fltSpeed
		var fltLong: float = objCar.fltHalf + objOther.fltHalf + 2.0
		if fltAhead > -fltLong - (objCar.fltTail - objCar.fltHalf) - maxf(fltFaster, 0.0) * 2.0 and fltAhead < fltLong + maxf(-fltFaster, 0.0) * 1.2:
			return false
	return true


# ---------------------------------------------------------------- bus stops

## The number of the next stop on this road, or -1.
static func _stop_ahead(objCar: TrafficCar, objEdge: TrafficGraph.Edge) -> int:
	for intI: int in range(objEdge.pckStops.size()):
		if objEdge.pckStops[intI].x > objCar.fltS and objCar.fltDriven > objCar.fltLeftStop + FLT_STOP_NEXT:
			return intI
	return -1


## How hard to pull with a stop ahead: over to the kerb, and stand there a while. Call it after
## _weave(), which keeps to the lane.
static func _for_stop(objCar: TrafficCar, nodTraffic: CityTraffic, fltSince: float) -> float:
	if objCar.enmRole != TrafficFleet.Role.BUS:
		return objCar.fltPull
	if objCar.fltAtStop > 0.0:
		objCar.fltAtStop -= fltSince
		objCar.fltSideTo = objCar.fltSide
		if objCar.fltAtStop > 0.0:
			return -objCar.fltBrake
		var fltLane: float = objCar.objPath.pckLanes[objCar.intLane] if not objCar.bolTurning else 0.0
		if not _room(objCar, nodTraffic, fltLane):
			objCar.fltAtStop = 0.5 # Waits for a gap.
			return -objCar.fltBrake
		objCar.fltLeftStop = objCar.fltDriven
	objCar.bolStopping = false
	if objCar.bolTurning or objCar.intLane < objCar.objPath.pckLanes.size() - 1:
		return objCar.fltPull
	var intStop: int = _stop_ahead(objCar, objCar.objPath)
	if intStop < 0:
		return objCar.fltPull
	var vc2Stop: Vector2 = objCar.objPath.pckStops[intStop]
	var fltTo: float = vc2Stop.x - objCar.fltS
	if fltTo > FLT_STOP_SEEN:
		return objCar.fltPull
	objCar.bolStopping = true
	if fltTo < FLT_STOP_PULLS_IN:
		objCar.fltSideTo = vc2Stop.y
	if fltTo < FLT_STOP_THERE and objCar.fltSpeed < 2.6:
		objCar.fltAtStop = randf_range(nodTraffic.resSettings.vc2StopSeconds.x, nodTraffic.resSettings.vc2StopSeconds.y)
		return -objCar.fltBrake
	# Slows evenly, to walking pace just before it.
	var fltWish: float = sqrt(1.0 + 2.0 * 1.3 * maxf(fltTo - 1.0, 0.0))
	return clampf((fltWish - objCar.fltSpeed) * 2.0, -FLT_BRAKE_MAX, objCar.fltPull)


# ---------------------------------------------------------------- how

## Drunks weave about, criminals twitch; everyone else drives down the middle of the lane.
static func _weave(objCar: TrafficCar, fltSince: float) -> void:
	objCar.fltWander += fltSince
	var fltLane: float = 0.0 if objCar.bolTurning else objCar.objPath.pckLanes[mini(objCar.intLane, objCar.objPath.pckLanes.size() - 1)]
	if objCar.bolPassing:
		return
	var fltOff: float = 0.0
	if objCar.fltWeave > 0.0:
		fltOff = objCar.fltWeave * (2.4 * sin(objCar.fltWander * 0.8) + 1.2 * sin(objCar.fltWander * 2.1 + 1.0))
	if objCar.fltTwitch > 0.0:
		objCar.fltTwitchWait -= fltSince
		objCar.fltTwitchLeft = maxf(objCar.fltTwitchLeft - fltSince, 0.0)
		if objCar.fltTwitchWait <= 0.0:
			objCar.fltTwitchWait = randf_range(1.0, 5.0) / objCar.fltTwitch
			objCar.fltTwitchLeft = randf_range(0.3, 0.9)
			objCar.fltTwitchSide = randf_range(0.5, 1.2) * (1.0 if randf() < 0.5 else -1.0) * objCar.fltTwitch
			objCar.fltTwitchPace = randf_range(0.3, 0.8) if randf() < 0.6 else randf_range(1.4, 1.9)
		if objCar.fltTwitchLeft > 0.0:
			fltOff += objCar.fltTwitchSide
	if objCar.bolTurning:
		fltOff *= 0.4
	objCar.fltSideTo = clampf(fltLane + fltOff, minf(objCar.objPath.fltLeast, fltLane), maxf(objCar.objPath.fltMost, fltLane))


## The speed it would like: the road's, less for the bends coming up.
static func _wish(objCar: TrafficCar, objGraph: TrafficGraph) -> float:
	var fltPace: float = objCar.fltPace * (objCar.fltTwitchPace if objCar.fltTwitchLeft > 0.0 else 1.0)
	if objCar.fltWeave > 0.5:
		fltPace *= 1.0 + 0.2 * sin(objCar.fltWander * 0.5)
	if objCar.objChased != null and not objCar.objChased.bolGone:
		# Hangs on behind.
		if objCar.vc2At.distance_to(objCar.objChased.vc2At) < 22.0:
			fltPace = minf(fltPace, objCar.objChased.fltPace)
	var fltOut: float = objCar.objPath.fltSpeed * fltPace
	if objCar.objPath.bolFlood:
		fltOut = minf(fltOut, objGraph.fltFloodSpeed)
	var fltFar: float = clampf(objCar.fltSpeed * objCar.fltSpeed / (2.0 * objCar.fltBrake) + 8.0, 12.0, 90.0)
	fltOut = _bends(objCar, objCar.objPath, objCar.intStretch + 1, -objCar.fltS, fltFar, fltOut)
	if objCar.bolTurning:
		if objCar.intNext >= 0:
			var objNext: TrafficGraph.Edge = objGraph.arrEdges[objCar.intNext]
			fltOut = _bends(objCar, objNext, 1, objCar.objPath.fltLength - objCar.fltS - objNext.fltStart, fltFar, fltOut)
	elif objCar.objTurn != null:
		fltOut = _bends(objCar, objCar.objTurn, 1, objCar.objPath.fltLeave - objCar.fltS, fltFar, fltOut)
	elif objCar.intNext < 0:
		fltOut = minf(fltOut, sqrt(2.0 * objCar.fltBrake * maxf(objCar.objPath.fltLength - objCar.fltS - 2.0, 0.0)) + 0.6)
	return fltOut


## Less for each bend of a path from point intFrom on; its start is fltTo metres ahead.
static func _bends(objCar: TrafficCar, objPath: TrafficGraph.Edge, intFrom: int, fltTo: float, fltFar: float, fltWish: float) -> float:
	var fltOut: float = fltWish
	for intK: int in range(intFrom, objPath.pckP.size()):
		var fltAhead: float = objPath.pckS[intK] + fltTo
		if fltAhead > fltFar:
			break
		var fltBend: float = objPath.pckBend[intK] * objCar.fltDaring
		if fltAhead > -2.0 and fltBend < fltOut:
			fltOut = minf(fltOut, sqrt(fltBend * fltBend + 1.6 * objCar.fltBrake * maxf(fltAhead, 0.0)))
	return fltOut


## Where it will be fltAhead metres on.
static func _ahead(objCar: TrafficCar, objGraph: TrafficGraph, fltAhead: float) -> Vector2:
	var fltSide: float = lerpf(objCar.fltSide, objCar.fltSideTo, minf(fltAhead / maxf(objCar.fltSpeed * 1.4, 7.0), 1.0))
	var fltOn: float = objCar.fltS + fltAhead
	var intNext: int = objCar.intNext
	if objCar.bolTurning:
		if fltOn <= objCar.objPath.fltLength or intNext < 0:
			return objCar.objPath.point(minf(fltOn, objCar.objPath.fltLength), fltSide)
		fltOn -= objCar.objPath.fltLength
	else:
		if fltOn <= objCar.objPath.fltLeave or objCar.objTurn == null:
			return objCar.objPath.point(minf(fltOn, objCar.objPath.fltLength), fltSide)
		fltOn -= objCar.objPath.fltLeave
		if fltOn <= objCar.objTurn.fltLength:
			return objCar.objTurn.point(fltOn)
		fltOn -= objCar.objTurn.fltLength
	var objNext: TrafficGraph.Edge = objGraph.arrEdges[intNext]
	return objNext.point(minf(objNext.fltStart + fltOn, objNext.fltLength), objNext.pckLanes[mini(objCar.intNextLane, objNext.pckLanes.size() - 1)])


## How hard to pull to follow something fltGap ahead that goes the same way at fltTheirs.
static func _follow(objCar: TrafficCar, fltGap: float, fltTheirs: float) -> float:
	if fltGap < 0.4:
		return -FLT_BRAKE_MAX
	var fltV: float = objCar.fltSpeed
	var fltWant: float = FLT_GAP + maxf(0.0, fltV * objCar.fltHeadway + fltV * (fltV - fltTheirs) / (2.0 * sqrt(objCar.fltPull * objCar.fltBrake)))
	return objCar.fltPull * (1.0 - fltWant * fltWant / (fltGap * fltGap))


## How hard to pull with the cars about, and you, in the way ahead.
static func _for_cars(objCar: TrafficCar, nodTraffic: CityTraffic, fltSince: float) -> float:
	var fltOut: float = objCar.fltPull
	var fltFar: float = clampf(objCar.fltSpeed * 3.0 + 12.0, 16.0, 95.0)
	var pckWay: PackedVector2Array = PackedVector2Array()
	var fltStep: float = fltFar / float(INT_STRETCHES)
	var objSlow: TrafficCar = null
	var bolOncoming: bool = false
	for objOther: TrafficCar in nodTraffic.near(objCar.vc2At):
		if objOther.driver() == objCar or absf(objOther.fltHeight - objCar.fltHeight) > FLT_LEVEL:
			continue
		var vc2To: Vector2 = objOther.vc2At - objCar.vc2At
		if vc2To.length_squared() > fltFar * fltFar or objCar.vc2Way.dot(vc2To) < -1.0:
			continue
		var fltAlike: float = objCar.vc2Way.dot(objOther.vc2Way)
		# On the same road the other way, each keeping to its side.
		if pckWay.is_empty():
			pckWay.append(objCar.vc2At)
			for intK: int in range(1, INT_STRETCHES + 1):
				pckWay.append(_ahead(objCar, nodTraffic.objGraph, fltStep * float(intK)))
		var arrSpots: Array[Vector2] = [objOther.vc2At]
		if absf(fltAlike) < 0.8:
			var vc2Long: Vector2 = objOther.vc2Way * (objOther.fltHalf - objOther.fltHalfWide)
			arrSpots.append(objOther.vc2At + vc2Long)
			arrSpots.append(objOther.vc2At - vc2Long)
		var fltFound: float = INF
		var vc2There: Vector2 = objCar.vc2Way
		for vc2Spot: Vector2 in arrSpots:
			for intK: int in range(INT_STRETCHES):
				var vc2On: Vector2 = CityGeom.closest_on_segment(vc2Spot, pckWay[intK], pckWay[intK + 1])
				if vc2On.distance_to(vc2Spot) < objCar.fltHalfWide + objOther.half_across() + FLT_CLEARANCE:
					var fltAt: float = fltStep * float(intK) + pckWay[intK].distance_to(vc2On)
					if fltAt < fltFound:
						fltFound = fltAt
						vc2There = (pckWay[intK + 1] - pckWay[intK]).normalized()
					break
		if fltFound == INF:
			continue
		var fltSame: float = vc2There.dot(objOther.vc2Way)
		var fltGap: float = fltFound - objCar.fltHalf - (objOther.fltHalf if absf(fltSame) > 0.7 else objOther.fltHalfWide)
		if objCar.bolTurning and objOther != nodTraffic.objYou:
			if objCar.fltPushes > 0.0:
				continue
			# Side by side in a junction, or crossing in it: only one of them waits.
			if (absf(fltSame) < 0.7 or fltGap < 0.0) and objOther.bolTurning and objOther.objPuller == null and objCar.get_instance_id() < objOther.get_instance_id():
				continue
		if fltSame < -0.7 and objOther.fltSpeed > 0.5:
			bolOncoming = true
			if fltGap > (objCar.fltSpeed + objOther.fltSpeed) * 1.6 + 4.0:
				continue
		var fltTheirs: float = maxf(objOther.fltSpeed * fltSame, 0.0)
		fltOut = minf(fltOut, _follow(objCar, fltGap, fltTheirs))
		if fltTheirs < objCar.objPath.fltSpeed * objCar.fltPace * 0.8 and fltGap < 40.0 and fltSame > -0.7:
			objSlow = objOther
	if bolOncoming:
		_swerve(objCar, nodTraffic)
	else:
		_overtake(objCar, nodTraffic, objSlow, fltSince)
	return fltOut


## Someone is coming the other way on its side of the road, or it is on theirs: over to the side.
static func _swerve(objCar: TrafficCar, nodTraffic: CityTraffic) -> void:
	if objCar.bolTurning:
		return
	var fltLane: float = objCar.objPath.pckLanes[mini(objCar.intLane, objCar.objPath.pckLanes.size() - 1)]
	if objCar.bolPassing and not _room(objCar, nodTraffic, fltLane):
		return # Not into the one beside it: it brakes, and goes in behind that one.
	objCar.bolPassing = false
	objCar.objPassed = null
	objCar.fltSideTo = clampf(fltLane + signf(fltLane) * 1.3, objCar.objPath.fltLeast, objCar.objPath.fltMost)


static func _overtake(objCar: TrafficCar, nodTraffic: CityTraffic, objSlow: TrafficCar, fltSince: float) -> void:
	if objCar.bolTurning or objCar.bolGoing:
		return
	var objEdge: TrafficGraph.Edge = objCar.objPath
	var fltLane: float = objEdge.pckLanes[objCar.intLane]
	if objCar.bolPassing:
		objCar.fltPassing -= fltSince
		# Once it has steered out nothing is in its way any more, but it isn't past until the other is behind it.
		if (objCar.fltPassing <= 0.0 or _is_past(objCar, objCar.objPassed)) and _room(objCar, nodTraffic, fltLane):
			objCar.bolPassing = false
			objCar.objPassed = null
			objCar.fltSideTo = fltLane
		return
	# The others only go round what stands in the road.
	if objSlow == null or not (objCar.bolOvertakes or (objCar.fltStood > 3.0 and objSlow.fltSpeed < 0.3 and not _queues(objSlow))):
		return
	if objEdge.fltLine - objCar.fltS < objCar.fltSpeed * 2.0 + 14.0:
		return
	for intStep: int in [-1, 1]:
		var intLane: int = objCar.intLane + intStep
		if intLane >= 0 and intLane < objEdge.pckLanes.size() and _room(objCar, nodTraffic, objEdge.pckLanes[intLane]):
			_take_lane(objCar, intLane)
			return
	# Out onto the other side of the road, if it is clear for long enough.
	if objCar.is_long() or objEdge.intTwin < 0 or objCar.intLane != 0:
		return
	# It has to pass the whole row, and none that is as fast as it is once it gets going. And be past before the next junction.
	var objFirst: TrafficCar = _first_of_row(objCar, nodTraffic, objSlow)
	if objFirst.fltSpeed > 0.5 and objFirst.driver().fltPace > objCar.fltPace * 0.85:
		return
	var fltTakes: float = _pass_seconds(objCar, objFirst) + FLT_PASS_SIDEWAYS
	var fltDrives: float = _pass_metres(objCar, objFirst) + objFirst.fltSpeed * fltTakes
	if objEdge.fltLine - objCar.fltS < fltDrives + objCar.fltSpeed + 20.0:
		return
	var fltOut: float = -fltLane
	if fltOut < objEdge.fltLeast or fltOut > objEdge.fltMost or not _room(objCar, nodTraffic, fltOut):
		return
	for objOther: TrafficCar in nodTraffic.near(objCar.vc2At):
		var vc2To: Vector2 = objOther.vc2At - objCar.vc2At
		var fltAhead: float = objCar.vc2Way.dot(vc2To)
		if objOther != objCar and fltAhead > 0.0 and objCar.vc2Way.dot(objOther.vc2Way) < -0.7 and absf(objCar.vc2Way.cross(vc2To)) < 9.0 \
				and fltAhead < (maxf(objCar.fltSpeed, 6.0) + objOther.fltSpeed) * fltTakes + 10.0:
			return
	# Those further off than near() looks, all along this road: a racer can come from there in time to meet it.
	for objOther: TrafficCar in nodTraffic.arrCars:
		if objOther.intEdge != objEdge.intTwin or objOther.bolTurning or objOther.bolLeaving:
			continue
		var fltApart: float = objEdge.fltLength - objOther.fltS - objCar.fltS
		if fltApart > 0.0 and fltApart < fltDrives + maxf(objOther.fltSpeed, objEdge.fltSpeed * objOther.fltPace) * fltTakes + FLT_PASS_SPARE:
			return
	objCar.bolPassing = true
	objCar.objPassed = objFirst
	objCar.fltPassing = 8.0
	objCar.fltSideTo = fltOut


## Whether it is done with the one it set out to overtake: that one is behind it, far ahead or off the road, or it had to brake and is
## left behind.
static func _is_past(objCar: TrafficCar, objPassed: TrafficCar) -> bool:
	if objPassed == null or objPassed.bolGone or objPassed.bolLeaving:
		return true
	var fltAhead: float = objCar.vc2Way.dot(objPassed.vc2At - objCar.vc2At)
	var bolLeft: bool = fltAhead > 0.0 and objCar.fltSpeed < objPassed.fltSpeed * 0.5
	return bolLeft or fltAhead < -objCar.fltTail - objPassed.fltHalf or fltAhead > FLT_PASS_LOST


## The first of the row that objSlow drives in, with no gaps in it to go in at: the one it has to be past.
static func _first_of_row(objCar: TrafficCar, nodTraffic: CityTraffic, objSlow: TrafficCar) -> TrafficCar:
	var objFirst: TrafficCar = objSlow
	var fltRoom: float = 2.0 * objCar.fltHalf + FLT_ROW_GAP
	var bolMore: bool = true
	while bolMore:
		bolMore = false
		for objOther: TrafficCar in nodTraffic.near(objCar.vc2At):
			if objOther == objCar or objOther == objFirst or objOther.intEdge != objCar.intEdge or objOther.bolTurning or objOther.intLane != objCar.intLane:
				continue
			var fltOn: float = objCar.vc2Way.dot(objOther.vc2At - objFirst.vc2At)
			if fltOn > 0.1 and fltOn - objFirst.fltHalf - objOther.fltTail < fltRoom:
				objFirst = objOther
				bolMore = true
				break
	return objFirst


## How much further than the other it has to drive to be past it, metres.
static func _pass_metres(objCar: TrafficCar, objPassed: TrafficCar) -> float:
	return maxf(objCar.vc2Way.dot(objPassed.vc2At - objCar.vc2At), 0.0) + objCar.fltTail + objPassed.fltHalf


## About how long that takes it, seconds, pulling a bit less than it can.
static func _pass_seconds(objCar: TrafficCar, objPassed: TrafficCar) -> float:
	var fltPull: float = objCar.fltPull * 0.6
	var fltFaster: float = objCar.fltSpeed - objPassed.fltSpeed
	return (sqrt(maxf(fltFaster * fltFaster + 2.0 * fltPull * _pass_metres(objCar, objPassed), 0.0)) - fltFaster) / fltPull


## Whether a standing car is only waiting its turn at a junction.
static func _queues(objOther: TrafficCar) -> bool:
	var objDriver: TrafficCar = objOther.driver()
	return objDriver.intEdge >= 0 and objDriver.fltHurt <= 0.0 and objDriver.fltAtStop <= 0.0


# ---------------------------------------------------------------- the junction ahead

## How hard to pull with the junction ahead not its own yet. Asks for it once it is near.
static func _for_junction(objCar: TrafficCar, nodTraffic: CityTraffic, fltSince: float) -> float:
	if objCar.objTurn == null:
		return objCar.fltPull
	var objGraph: TrafficGraph = nodTraffic.objGraph
	var objEdge: TrafficGraph.Edge = objCar.objPath
	var fltTo: float = objEdge.fltLine - objCar.fltS - objCar.fltHalf
	var fltV: float = objCar.fltSpeed
	if fltTo > fltV * fltV / 4.0 + 10.0:
		return objCar.fltPull
	var objHere: TrafficGraph.Junction = objGraph.arrJunctions[objEdge.intTo]
	if objHere.bolHighway or (objHere.pckOut.size() < 3 and objHere.fltRing <= 0.0) or _may_go(objCar, nodTraffic, objHere, fltTo, fltSince):
		objCar.bolGoing = true
		return objCar.fltPull
	return _follow(objCar, maxf(fltTo, 0.0) + FLT_GAP - 0.3, 0.0)


## How hard to pull with a police checkpoint ahead: up to it, wait for the arm, and on.
static func _for_check(objCar: TrafficCar, nodTraffic: CityTraffic, fltSince: float) -> float:
	for arrCheck: Array in objCar.objPath.arrChecks:
		var objCheck: RoadClosure = arrCheck[1]
		var fltTo: float = float(arrCheck[0]) - 1.5 - objCar.fltS - objCar.fltHalf
		if fltTo < -1.5 or fltTo > 90.0 or objCar.objCheck == objCheck:
			continue
		if fltTo < 4.0 and objCar.fltSpeed < 0.5:
			objCar.fltChecked += fltSince
			if objCar.fltChecked > nodTraffic.nodNews.check_seconds():
				objCar.fltChecked = 0.0
				objCar.objCheck = objCheck
				objCheck.pckUp[0 if objCar.objPath.way(float(arrCheck[0])).dot(objCheck.vc2Way) > 0.0 else 1] = RoadClosure.FLT_ARM_UP
				return objCar.fltPull
		return _follow(objCar, maxf(fltTo, 0.0) + FLT_GAP - 0.3, 0.0)
	return objCar.fltPull


## How hard to pull with a giant wall's gate ahead: up to its door, which opens as you come, and on. Where the guards keep it shut it
## waits. A roundabout can be so near the door that the turn off it, or onto it, goes through the gate: so it looks at the road it is on
## and at the next one.
static func _for_gate(objCar: TrafficCar, objGraph: TrafficGraph) -> float:
	var fltPull: float = objCar.fltPull
	var objEdge: TrafficGraph.Edge = objGraph.arrEdges[objCar.intEdge]
	if not objEdge.arrGates.is_empty():
		fltPull = _at_gates(objCar, objEdge, -objEdge.fltLeave - objCar.fltS if objCar.bolTurning else -objCar.fltS)
	var objTurn: TrafficGraph.Edge = objCar.objPath if objCar.bolTurning else objCar.objTurn
	if objTurn != null and objCar.intNext >= 0:
		var objNext: TrafficGraph.Edge = objGraph.arrEdges[objCar.intNext]
		if not objNext.arrGates.is_empty():
			fltPull = minf(fltPull, _at_gates(objCar, objNext, objTurn.fltLength - objNext.fltStart - objCar.fltS + (0.0 if objCar.bolTurning else objEdge.fltLeave)))
	return fltPull


## fltFrom: how far off the beginning of the Edge is, metres.
static func _at_gates(objCar: TrafficCar, objEdge: TrafficGraph.Edge, fltFrom: float) -> float:
	for arrGate: Array in objEdge.arrGates:
		var objGate: CityWallGates.Gate = arrGate[1]
		var intLeaf: int = arrGate[2]
		var fltTo: float = fltFrom + float(arrGate[0]) - 1.6 - objCar.fltHalf
		if fltTo > 90.0 or fltTo < -objCar.fltHalf - objCar.fltTail - 4.0:
			continue
		if fltTo < FLT_GATE_SEES and objGate.pckShut[intLeaf] == 0:
			objGate.pckUp[intLeaf] = maxf(objGate.pckUp[intLeaf], FLT_GATE_AFTER)
		if fltTo > -1.0 and objGate.pckOpen[intLeaf] < 0.62:
			return _follow(objCar, maxf(fltTo, 0.0) + FLT_GAP - 0.3, 0.0)
	return objCar.fltPull


static func _may_go(objCar: TrafficCar, nodTraffic: CityTraffic, objHere: TrafficGraph.Junction, fltTo: float, fltSince: float) -> bool:
	var objGraph: TrafficGraph = nodTraffic.objGraph
	var objEdge: TrafficGraph.Edge = objCar.objPath
	var bolRed: bool = objEdge.intSign == TrafficGraph.Sign.LIGHTS and TrafficLights.state(objEdge.fltTurn, objEdge.intGroups) == TrafficLights.Lamp.RED
	if fltTo < 4.0 and objCar.fltSpeed < 1.0 and not bolRed:
		objCar.fltWaited += fltSince
	var bolRuns: bool = objCar.resBand != null and float(hash(objCar.intEdge + objCar.get_instance_id()) % 100) < objCar.resBand.fltRunsLights * 100.0
	if objEdge.intSign == TrafficGraph.Sign.LIGHTS:
		if bolRed and not bolRuns:
			return false
		if TrafficLights.state(objEdge.fltTurn, objEdge.intGroups) == TrafficLights.Lamp.AMBER and not bolRuns and objCar.fltSpeed * objCar.fltSpeed / 8.0 < fltTo:
			return false
	elif objEdge.intSign == TrafficGraph.Sign.STOP and objCar.fltWaited < 0.6 and not bolRuns:
		return false
	var fltWaited: float = objCar.fltWaited
	var fltClear: float = (maxf(fltTo, 0.0) + objCar.objTurn.fltLength + objCar.fltTail) / maxf(objCar.fltSpeed, 5.0) + 0.8
	if objEdge.intSign == TrafficGraph.Sign.RING:
		return _ring_clear(objCar, nodTraffic, objHere, maxf(fltTo, 0.0) / maxf(objCar.fltSpeed, 3.0)) or fltWaited > 30.0
	for objOther: TrafficCar in nodTraffic.near(objHere.vc2At):
		if objOther == objCar or absf(objOther.fltHeight - objCar.fltHeight) > FLT_LEVEL:
			continue
		if objOther.objPuller != null:
			continue # The lorry speaks for it.
		if objOther == nodTraffic.objYou:
			if fltWaited < 6.0 and _in_the_way(objCar.objTurn, objOther):
				return false
			continue
		# No room beyond: not into the middle of the junction.
		if objOther.intEdge == objCar.intNext and not objOther.bolTurning and objOther.fltSpeed < 1.5 and fltWaited < 25.0 \
				and objOther.fltS - objOther.fltTail < objGraph.arrEdges[objCar.intNext].fltStart + objCar.fltHalf + objCar.fltTail + 1.5:
			return false
		# Someone is in it, or has been promised it; or is in the next one along, close enough to touch.
		if objOther.objBehind != null and fltWaited < 40.0 and _conflict(objCar.objTurn, objOther.objBehind, _spare(objCar) + _spare(objOther)):
			return false
		if objOther.objTurn == null or objOther.intEdge < 0 or (objOther.intEdge == objCar.intEdge and (objOther.intLane == objCar.intLane or not objOther.bolGoing)):
			continue
		if objOther.bolGoing:
			if fltWaited < 40.0 and _conflict(objCar.objTurn, objOther.objTurn, _spare(objCar) + _spare(objOther)):
				return false
			continue
		if fltWaited > 20.0 or objGraph.arrEdges[objOther.intEdge].intTo != objEdge.intTo or not _before(objOther, objCar, objGraph):
			continue
		var fltComes: float = (objGraph.arrEdges[objOther.intEdge].fltLeave - objOther.fltS) / maxf(objOther.fltSpeed, 2.0)
		if fltComes < (fltClear if fltWaited < 9.0 else 1.5) and _conflict(objCar.objTurn, objOther.objTurn, _spare(objCar) + _spare(objOther)):
			return false
	return true


## Whether objOther, coming to the same junction, goes before objCar.
static func _before(objOther: TrafficCar, objCar: TrafficCar, objGraph: TrafficGraph) -> bool:
	var objTheirs: TrafficGraph.Edge = objGraph.arrEdges[objOther.intEdge]
	if objTheirs.intSign == TrafficGraph.Sign.LIGHTS and TrafficLights.state(objTheirs.fltTurn, objTheirs.intGroups) == TrafficLights.Lamp.RED:
		return false
	var intMine: int = _rank(objCar.objPath.intSign)
	var intTheirs: int = _rank(objTheirs.intSign)
	if intMine != intTheirs:
		return intTheirs < intMine
	if objTheirs.intSign == TrafficGraph.Sign.STOP:
		return objOther.fltWaited > objCar.fltWaited # Whoever stopped first.
	# Turning across the road waits for those coming the other way.
	return float(objCar.intTurns) * objGraph.fltKeep < 0.0 and float(objOther.intTurns) * objGraph.fltKeep >= 0.0


static func _rank(intSign: int) -> int:
	if intSign == TrafficGraph.Sign.GIVE_WAY:
		return 1
	return 2 if intSign == TrafficGraph.Sign.STOP else 0


## How much more room than a car it needs in a junction, metres.
static func _spare(objCar: TrafficCar) -> float:
	return FLT_CONFLICT_TRAILER if objCar.objTrailer != null else 0.0


static func _conflict(objA: TrafficGraph.Edge, objB: TrafficGraph.Edge, fltSpare: float = 0.0) -> bool:
	var fltApart: float = FLT_CONFLICT + fltSpare
	for vc2A: Vector2 in objA.pckP:
		for vc2B: Vector2 in objB.pckP:
			if vc2A.distance_squared_to(vc2B) < fltApart * fltApart:
				return true
	return false


## Whether you are on a turn, or will be in a moment.
static func _in_the_way(objTurn: TrafficGraph.Edge, objYou: TrafficCar) -> bool:
	for fltSoon: float in [0.0, 0.7, 1.4]:
		var vc2There: Vector2 = objYou.vc2At + objYou.vc2Way * objYou.fltSpeed * fltSoon
		for vc2P: Vector2 in objTurn.pckP:
			if vc2P.distance_to(vc2There) < objYou.fltHalfWide + 2.2:
				return true
	return false


## Whether nobody on a roundabout's ring is about to come past, in either lane, and nobody from the
## next lane of the same road is setting off across its way. fltUntil: seconds until objCar is there.
static func _ring_clear(objCar: TrafficCar, nodTraffic: CityTraffic, objHere: TrafficGraph.Junction, fltUntil: float) -> bool:
	var fltKeep: float = nodTraffic.objGraph.fltKeep
	var fltMine: float = (objCar.objTurn.pckP[0] - objHere.vc2At).angle()
	for objOther: TrafficCar in nodTraffic.near(objHere.vc2At):
		if objOther == objCar or objOther.vc2At.distance_to(objHere.vc2At) > objHere.fltRing + 3.0 or absf(objOther.fltHeight - objCar.fltHeight) > FLT_LEVEL:
			continue
		if objOther != nodTraffic.objYou and not objOther.bolTurning:
			if objOther.intEdge == objCar.intEdge and objOther.bolGoing and objOther.objTurn != null and _conflict(objCar.objTurn, objOther.objTurn, _spare(objCar) + _spare(objOther)):
				return false
			continue
		var fltUp: float = fposmod(((objOther.vc2At - objHere.vc2At).angle() - fltMine) * fltKeep + 0.4, TAU) - 0.4
		if fltUp > 1.3 + minf(fltUntil * FLT_RING_PACE, 1.3):
			continue
		# Off before it gets here.
		if objOther.bolTurning and objOther.objPuller == null and objOther.objPath.round_left(objOther.fltS) < fltUp - 0.2:
			continue
		return false
	return true
