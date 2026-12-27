class_name TrafficCar
extends RefCounted
## One car of the traffic: where it is on the TrafficGraph, what it is doing and how it drives.
## It follows its road (or its turn through a junction) at a distance along it and a distance to
## the side. TrafficDriver decides what it does a few times a second; move() carries it out
## every frame. No physics: TrafficDraw gives the ones near you something solid.

## How quickly it moves over sideways, metres a second, and at most this share of its speed.
const FLT_SIDEWAYS: float = 2.4
const FLT_SIDEWAYS_SHARE: float = 0.22
## Knocked (knock()): how fast its spin and its slide die away, radians and metres a second squared.
const FLT_SPIN_SLOWS: float = 5.0
const FLT_SLIDE_SLOWS: float = 8.0
## It ends up at most this far off the way it was going, radians, so it can drive on from there.
const FLT_YAW_LEFT: float = 0.95
## Driving on it straightens out over about this many metres for each radian.
const FLT_STRAIGHTENS: float = 3.0

var intKind: int = 0
var intPaint: int = 0
var fltHalf: float = 2.2
var fltHalfWide: float = 0.9
## The band it belongs to (TrafficSettings.arrBands), or null and -1 for ordinary traffic.
var resBand: TrafficBand = null
var intBand: int = -1

# How this driver drives.
## A multiple of the road's speed.
var fltPace: float = 1.0
## Metres a second squared.
var fltPull: float = 1.9
var fltBrake: float = 3.0
## Seconds kept to the one in front.
var fltHeadway: float = 1.3
## 0 to 1: see TrafficBand.
var fltWeave: float = 0.0
var fltTwitch: float = 0.0
## How much faster than an ordinary driver it takes a bend.
var fltDaring: float = 1.0
var bolOvertakes: bool = false

# Where it is.
## Its road, an Edge's number. While it turns through a junction: the one it is coming from.
var intEdge: int = -1
## What it follows: that Edge, or its turn.
var objPath: TrafficGraph.Edge = null
var bolTurning: bool = false
var intStretch: int = 0
var fltS: float = 0.0
## To the right of its path. While turning it is from the turn's own line.
var fltSide: float = 0.0
var fltSpeed: float = 0.0
## From the graph's corner, and the way it points.
var vc2At: Vector2
var vc2Way: Vector2 = Vector2(0.0, -1.0)
var fltHeight: float = 0.0

# What it is up to.
var fltAccel: float = 0.0
## The lane it keeps to, and where it wants to be sideways just now.
var intLane: int = 0
var fltSideTo: float = 0.0
## The road after this one and the one after that (-1: none), and the turn between.
var intNext: int = -1
var intAfter: int = -1
var intNextLane: int = 0
var objTurn: TrafficGraph.Edge = null
## 1 turning right, -1 left, 0 straight on.
var intTurns: int = 0
## It has the junction ahead to itself, or is in it.
var bolGoing: bool = false
## The turn it has just come out of, while its tail is still in it.
var objBehind: TrafficGraph.Edge = null
## Seconds it has waited at the line, and stood still.
var fltWaited: float = 0.0
var fltStood: float = 0.0
## Seconds it still ignores the ones crossing in front, to get out of a tangle.
var fltPushes: float = 0.0
## Which side it is overtaking on (0: it isn't), seconds left of it.
var bolPassing: bool = false
var fltPassing: float = 0.0
## Seconds it still stands with its hazard lights on after being hit.
var fltHurt: float = 0.0
## After knock(): sliding (fltSpeed may be below 0: backwards) and spinning, until both have died away.
var bolKnocked: bool = false
var fltSlide: float = 0.0
var fltSpin: float = 0.0
## How far its nose is turned off its way, radians, left is positive.
var fltYaw: float = 0.0
## Seconds before the same car can be hit again.
var fltHitWait: float = 0.0
## The one it chases (cops), and the roads it has taken lately, newest last.
var objChased: TrafficCar = null
var pckTrail: PackedInt32Array = PackedInt32Array()
## Its own clock for weaving, and the twitch it is in the middle of.
var fltWander: float = 0.0
var fltTwitchWait: float = 2.0
var fltTwitchLeft: float = 0.0
var fltTwitchSide: float = 0.0
var fltTwitchPace: float = 1.0
var fltThink: float = 0.0
## How much of it is there, 0 to 1, and whether it is on its way out.
var fltShown: float = 0.0
var bolLeaving: bool = false
var bolGone: bool = false


## Sets it down on an Edge.
func put_on(objGraph: TrafficGraph, intOnto: int, fltAt: float, fltSideways: float) -> void:
	intEdge = intOnto
	objPath = objGraph.arrEdges[intOnto]
	bolTurning = false
	bolGoing = false
	objTurn = null
	objBehind = null
	intNext = -1
	intAfter = -1
	intStretch = 0
	fltS = fltAt
	fltSide = fltSideways
	pose()


## Works out vc2At, vc2Way and fltHeight.
func pose() -> void:
	intStretch = objPath.stretch(fltS, intStretch)
	var vc2A: Vector2 = objPath.pckP[intStretch]
	var vc2B: Vector2 = objPath.pckP[intStretch + 1]
	var fltLong: float = maxf(objPath.pckS[intStretch + 1] - objPath.pckS[intStretch], 0.001)
	var vc2D: Vector2 = (vc2B - vc2A) / fltLong
	var fltF: float = (fltS - objPath.pckS[intStretch]) / fltLong
	vc2At = vc2A + (vc2B - vc2A) * fltF + Vector2(-vc2D.y, vc2D.x) * fltSide
	# Round the corner between two stretches it turns over a few metres, not at once.
	var fltIn: float = fltS - objPath.pckS[intStretch]
	var fltBlend: float = minf(fltLong * 0.5, 4.0)
	if fltIn < fltBlend and intStretch > 0:
		vc2D = (vc2D * (0.5 + 0.5 * fltIn / fltBlend) + (vc2A - objPath.pckP[intStretch - 1]).normalized() * (0.5 - 0.5 * fltIn / fltBlend)).normalized()
	elif fltLong - fltIn < fltBlend and intStretch < objPath.pckP.size() - 2:
		var fltLeft: float = maxf(fltLong - fltIn, 0.0)
		vc2D = (vc2D * (0.5 + 0.5 * fltLeft / fltBlend) + (objPath.pckP[intStretch + 2] - vc2B).normalized() * (0.5 - 0.5 * fltLeft / fltBlend)).normalized()
	vc2Way = vc2D
	fltHeight = objPath.height(fltS, fltSide)


## Its transform from the graph's corner: sat on the road, nose along its way, turned a little while
## it moves over.
func placed(fltSideways: float) -> Transform3D:
	var vc3Front: Vector3 = Vector3(vc2Way.x, 0.0, vc2Way.y)
	var fltReach: float = fltHalf * 0.6
	var fltRise: float = (objPath.height(minf(fltS + fltReach, objPath.fltLength), fltSide) - objPath.height(maxf(fltS - fltReach, 0.0), fltSide)) \
		/ maxf(minf(fltS + fltReach, objPath.fltLength) - maxf(fltS - fltReach, 0.0), 0.5)
	var fltLean: float = (objPath.pckR[intStretch] - objPath.pckL[intStretch]) / (2.0 * objPath.fltTilt)
	var vc3Right: Vector3 = Vector3(-vc2Way.y, fltLean, vc2Way.x)
	vc3Front = (vc3Front + Vector3(0.0, fltRise, 0.0) + vc3Right * clampf(fltSideways / maxf(fltSpeed, 4.0), -0.35, 0.35)).normalized()
	var vc3Up: Vector3 = vc3Right.cross(vc3Front).normalized()
	vc3Right = vc3Front.cross(vc3Up)
	return Transform3D(Basis(vc3Right, vc3Up, -vc3Front) * Basis(Vector3.UP, fltYaw), Vector3(vc2At.x, fltHeight, vc2At.y))


## Which way its nose points: vc2Way, unless it has been spun round.
func nose() -> Vector2:
	return vc2Way.rotated(-fltYaw)


## Hit by something: changes its speed (m/s) and sets it spinning (radians a second, left is positive).
## It keeps to the width of its road.
func knock(vc2Change: Vector2, fltSpinIn: float) -> void:
	bolKnocked = true
	bolPassing = false
	fltSpeed += vc2Change.dot(vc2Way)
	fltSlide = vc2Change.dot(Vector2(-vc2Way.y, vc2Way.x))
	# Spun just hard enough to come to rest pointing roughly along the road.
	var fltTurn: float = fltYaw + signf(fltSpinIn) * fltSpinIn * fltSpinIn / (2.0 * FLT_SPIN_SLOWS)
	var fltRest: float = wrapf(fltTurn, -PI, PI)
	fltTurn += clampf(fltRest, -FLT_YAW_LEFT, FLT_YAW_LEFT) - fltRest - fltYaw
	fltSpin = signf(fltTurn) * sqrt(2.0 * FLT_SPIN_SLOWS * absf(fltTurn))


func _slide_on(fltDelta: float) -> void:
	fltAccel = 0.0
	fltSpeed = move_toward(fltSpeed, 0.0, FLT_SLIDE_SLOWS * fltDelta)
	fltSlide = move_toward(fltSlide, 0.0, FLT_SLIDE_SLOWS * fltDelta)
	fltS = maxf(fltS + fltSpeed * fltDelta, minf(fltS, objPath.fltStart))
	fltSide = clampf(fltSide + fltSlide * fltDelta, minf(objPath.fltLeast, fltSide), maxf(objPath.fltMost, fltSide))
	fltSideTo = fltSide
	fltYaw += fltSpin * fltDelta
	fltSpin = move_toward(fltSpin, 0.0, FLT_SPIN_SLOWS * fltDelta)
	bolKnocked = fltSpeed != 0.0 or fltSlide != 0.0 or fltSpin != 0.0
	if not bolKnocked:
		fltYaw = wrapf(fltYaw, -PI, PI)


## Half the width of road it takes up as it stands, turned across it or not: what the others keep clear of.
func half_across() -> float:
	if fltYaw == 0.0:
		return fltHalfWide
	return fltHalfWide * absf(cos(fltYaw)) + fltHalf * absf(sin(fltYaw))


## Drives on for a frame. Returns how fast it moved sideways.
func move(objGraph: TrafficGraph, fltDelta: float) -> float:
	fltHitWait = maxf(fltHitWait - fltDelta, 0.0)
	if bolKnocked:
		_slide_on(fltDelta)
		_pass_on(objGraph)
		return 0.0
	if fltYaw != 0.0:
		fltYaw = move_toward(fltYaw, 0.0, fltSpeed / FLT_STRAIGHTENS * fltDelta)
	fltSpeed = maxf(fltSpeed + fltAccel * fltDelta, 0.0)
	fltS += fltSpeed * fltDelta
	var fltMost: float = minf(FLT_SIDEWAYS * (1.0 + 2.0 * float(fltTwitchLeft > 0.0)) * (1.6 if bolOvertakes else 1.0), fltSpeed * FLT_SIDEWAYS_SHARE)
	var fltWas: float = fltSide
	# Eased, so it doesn't swing over like a gate.
	fltSide += clampf((fltSideTo - fltSide) * 1.8, -fltMost, fltMost) * fltDelta
	var fltSideways: float = (fltSide - fltWas) / maxf(fltDelta, 0.0001)
	_pass_on(objGraph)
	return fltSideways


## From its road into its turn, or out of that onto the next road, once it is there.
func _pass_on(objGraph: TrafficGraph) -> void:
	if objBehind != null and fltS > objPath.fltStart + fltHalf + 0.5:
		objBehind = null
	if bolTurning:
		if fltS >= objPath.fltLength:
			_leave_turn(objGraph)
	elif fltS >= objPath.fltLeave:
		_enter_turn(objGraph)
	pose()


func _enter_turn(objGraph: TrafficGraph) -> void:
	if objTurn == null or intNext < 0:
		# Nowhere to go: the end of the road.
		fltS = minf(fltS, objPath.fltLength)
		if fltS >= objPath.fltLength - 0.1:
			fltSpeed = 0.0
			bolLeaving = true
		return
	var fltOver: float = fltS - objPath.fltLeave
	fltSide -= objPath.pckLanes[mini(intLane, objPath.pckLanes.size() - 1)]
	fltSideTo = 0.0
	objPath = objTurn
	bolTurning = true
	bolGoing = true
	bolPassing = false
	intStretch = 0
	fltS = fltOver
	if fltS >= objPath.fltLength:
		_leave_turn(objGraph)


func _leave_turn(objGraph: TrafficGraph) -> void:
	var fltOver: float = fltS - objPath.fltLength
	pckTrail.append(intEdge)
	if pckTrail.size() > 24:
		pckTrail.remove_at(0)
	objBehind = objPath
	intEdge = intNext
	objPath = objGraph.arrEdges[intEdge]
	bolTurning = false
	bolGoing = false
	intLane = intNextLane
	intNext = intAfter
	intAfter = -1
	objTurn = null
	intTurns = 0
	fltWaited = 0.0
	intStretch = 0
	fltS = objPath.fltStart + fltOver
	var fltLane: float = objPath.pckLanes[intLane]
	fltSide += fltLane
	fltSideTo = fltLane
