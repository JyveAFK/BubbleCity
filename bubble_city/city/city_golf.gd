class_name CityGolf
extends RefCounted
## What is where on one golf course (Jyve, 2026-12-28): nine holes, ponds, bunkers, cart paths, a driving range and
## the clubhouse, from the course's seed alone. CityAirports says where the course is (Kind.GOLF, a rectangle
## over two or three districts in a row); CityGolfMesh builds it. Plain data, safe on worker threads.
##
## Everything is in the site's own frame, metres: x along the course, y towards its front, where the
## clubhouse is; 0, 0 the middle; heights over the site's level.
##
## The holes lie in six lanes along the course. 1 to 5 go out and back in the lanes on the right, 6 comes home
## along the whole back, and 7 to 9 go to and fro on the left, below the driving range. Between every other pair
## of lanes runs a cart path, and between the rest are the ponds and the woods.
##
## The ground is a lattice of FLT_STEP squares, each two flat triangles. The mesh, the collision, height() and
## what lies on top (the paths) all use it, so nothing floats or sinks.

const FLT_STEP: float = 5.0
## The pavement round the course: from the hedge (the site's edge) out to the road.
const FLT_BAND: float = CityAirports.FLT_ROAD_OUT - CityAirports.FLT_ROAD_WIDTH * 0.5
## The course stops this short of each corner, where the road bends round it.
const FLT_CORNER: float = 5.0
## The ground is level this far in from the edge, so the road outside has no bumps (the ground's grid is
## CityMeshBuilder.FLT_HEIGHT_GRID wide), then the hills start over the next stretch.
const FLT_EDGE_FLAT: float = 16.0
const FLT_EDGE_EASE: float = 16.0
const FLT_LANE: float = 51.7
const FLT_FAIRWAY: float = 12.5
const FLT_GREEN: float = 11.0
const VC2_TEE: Vector2 = Vector2(5.0, 3.6)
const FLT_PATH: float = 3.0
## How deep a pond is, and how far its water is under the lowest of its bank, metres.
const FLT_POND_DEEP: float = 1.7
## The clubhouse: the middle of its front along the course, its size, and how far its forecourt goes to each side.
const FLT_CLUB_AT: float = -40.0
const VC2_CLUB: Vector2 = Vector2(52.0, 17.0)
const FLT_CLUB_FRONT: float = 144.0
const FLT_FORECOURT: float = 45.0
## The driving range: the tees' line, and its two sides.
const FLT_RANGE_TEE: float = -98.0
const FLT_RANGE_NEAR: float = 148.0
const FLT_RANGE_FAR: float = 58.0
## A way in from the road, half its width.
const FLT_GATE: float = 3.0
## The clubhouse's block: no street grid has one like it.
const VC2I_BLOCK: Vector2i = Vector2i(9001, 0)

## What the ground is made of at a spot.
enum Ground { ROUGH, FAIRWAY, GREEN, TEE, SAND, POND, RANGE }


class Hole:
	extends RefCounted
	var intNumber: int = 1
	var vc2Tee: Vector2
	var vc2Green: Vector2
	## How far the middle of its fairway is off the straight line, metres.
	var fltBend: float = 0.0
	## Its fairway's middle, every few metres.
	var pckLine: PackedVector2Array = PackedVector2Array()

	func direction() -> Vector2:
		return (vc2Green - vc2Tee).normalized()


## A pond or a bunker: an oval, its half sizes along and across the course.
class Oval:
	extends RefCounted
	var vc2Mid: Vector2
	var vc2Half: Vector2
	## Ponds: the water's height.
	var fltWater: float = 0.0

	func _init(vc2MidIn: Vector2, vc2HalfIn: Vector2) -> void:
		vc2Mid = vc2MidIn
		vc2Half = vc2HalfIn

	## 0 in the middle, 1 at the edge, more outside.
	func reach(vc2At: Vector2) -> float:
		return ((vc2At - vc2Mid) / vc2Half).length()


## Held while a course is being made.
static var objMutex: Mutex = Mutex.new()

var vc2Half: Vector2
var intSeed: int = 0
var arrHoles: Array[Hole] = []
var arrPonds: Array[Oval] = []
var arrBunkers: Array[Oval] = []
var arrPaths: Array[PackedVector2Array] = []
## Ways in from the road: the spot on the edge, for CityGolfMesh (the forecourt is one more).
var arrGates: Array[Vector2] = []
## The lattice: how many squares each way, and the corners' heights, row by row.
var intCols: int = 0
var intRows: int = 0
var pckHeights: PackedFloat32Array = PackedFloat32Array()
## The paths' points by 10 m square, for near_path().
var dicPaths: Dictionary[Vector2i, PackedVector2Array] = {}


## The course of a site (made when first asked for).
static func of(objSite: CityAirports.Site) -> CityGolf:
	if objSite.objCourse != null:
		return objSite.objCourse
	objMutex.lock()
	if objSite.objCourse == null:
		objSite.objCourse = CityGolf.new(objSite.vc2Half, objSite.intSeed)
	objMutex.unlock()
	return objSite.objCourse


func _init(vc2HalfIn: Vector2, intSeedIn: int) -> void:
	vc2Half = vc2HalfIn
	intSeed = intSeedIn
	_lay_holes()
	_lay_paths()
	_lay_ponds()
	_lay_bunkers()
	_shape()


func roll(intSalt: int, intMore: int = 0) -> float:
	return CitySettings.rand01([intSeed, 700, intSalt, intMore])


# ---------------------------------------------------------------- the layout

## The middle of a lane (0 at the front, 5 at the back) across the course.
static func lane_at(intLane: int) -> float:
	return (2.5 - float(intLane)) * FLT_LANE


func _lay_holes() -> void:
	var fltFar: float = vc2Half.x - 44.0
	# From the middle out to the right and back, five times.
	for intLane: int in range(5):
		var fltTo: float = fltFar - roll(1, intLane) * 25.0
		if intLane % 2 == 0:
			_add_hole(intLane, 32.0, fltTo)
		else:
			_add_hole(intLane, fltTo, 34.0)
	# Home along the back: no longer than a long hole is.
	_add_hole(5, minf(fltFar, 560.0 - fltFar), -fltFar)
	for intLane: int in [4, 3, 2]:
		var fltTo: float = -fltFar + roll(1, 10 + intLane) * 25.0
		if intLane % 2 == 0:
			_add_hole(intLane, fltTo, -34.0)
		else:
			_add_hole(intLane, -32.0, fltTo)


func _add_hole(intLane: int, fltFrom: float, fltTo: float) -> void:
	const INT_PARTS: int = 24
	var objHole: Hole = Hole.new()
	objHole.intNumber = arrHoles.size() + 1
	objHole.vc2Tee = Vector2(fltFrom, lane_at(intLane) + (roll(2, objHole.intNumber) - 0.5) * 8.0)
	objHole.vc2Green = Vector2(fltTo, lane_at(intLane) + (roll(3, objHole.intNumber) - 0.5) * 8.0)
	objHole.fltBend = (roll(4, objHole.intNumber) - 0.5) * 16.0
	for intI: int in range(INT_PARTS + 1):
		var fltT: float = float(intI) / float(INT_PARTS)
		objHole.pckLine.append(objHole.vc2Tee.lerp(objHole.vc2Green, fltT) + Vector2(0.0, sin(fltT * PI) * objHole.fltBend))
	arrHoles.append(objHole)


func _lay_paths() -> void:
	var fltEnd: float = vc2Half.x - 14.0
	# Down the middle from the forecourt to the back gate.
	_add_path([Vector2(2.0, vc2Half.y - 8.0), Vector2(9.0, 140.0), Vector2(8.0, 103.4), Vector2(5.0, 52.0), Vector2(5.0, 0.0), Vector2(5.0, -52.0),
		Vector2(4.0, -103.4), Vector2(0.0, -146.0), Vector2(0.0, -vc2Half.y - FLT_BAND)], 0.0)
	_add_path([Vector2(8.0, 103.4), Vector2(fltEnd, 103.4)], 3.0)
	_add_path([Vector2(5.0, 0.0), Vector2(fltEnd, 0.0)], 3.0)
	_add_path([Vector2(4.0, -103.4), Vector2(fltEnd, -103.4)], 3.0)
	_add_path([Vector2(fltEnd, 103.4), Vector2(fltEnd, -103.4)], 0.0)
	_add_path([Vector2(5.0, 0.0), Vector2(-fltEnd, 0.0)], 3.0)
	_add_path([Vector2(4.0, -103.4), Vector2(-fltEnd, -103.4)], 3.0)
	_add_path([Vector2(-fltEnd, 0.0), Vector2(-fltEnd, -103.4)], 0.0)
	# Out to the road at each end, and to the driving range.
	_add_path([Vector2(fltEnd, 0.0), Vector2(vc2Half.x + FLT_BAND, 0.0)], 0.0)
	_add_path([Vector2(-fltEnd, 0.0), Vector2(-vc2Half.x - FLT_BAND, 0.0)], 0.0)
	_add_path([Vector2(FLT_CLUB_AT - FLT_FORECOURT + 2.0, 152.0), Vector2(FLT_RANGE_TEE + 8.0, 145.0), Vector2(FLT_RANGE_TEE + 8.0, FLT_RANGE_FAR + 6.0)], 0.0)
	arrGates = [Vector2(vc2Half.x, 0.0), Vector2(-vc2Half.x, 0.0), Vector2(0.0, -vc2Half.y)]


## A path through some spots, swinging fltSwing metres to either side on the way.
func _add_path(arrSpots: Array[Vector2], fltSwing: float) -> void:
	var pckLine: PackedVector2Array = PackedVector2Array()
	for intI: int in range(arrSpots.size() - 1):
		var vc2A: Vector2 = arrSpots[intI]
		var vc2B: Vector2 = arrSpots[intI + 1]
		var fltLong: float = vc2A.distance_to(vc2B)
		var intParts: int = maxi(ceili(fltLong / 5.0), 1)
		var vc2Side: Vector2 = (vc2B - vc2A).orthogonal().normalized() * fltSwing
		for intK: int in range(intParts if intI < arrSpots.size() - 2 else intParts + 1):
			var fltT: float = float(intK) / float(intParts)
			pckLine.append(vc2A.lerp(vc2B, fltT) + vc2Side * minf(sin(fltT * PI) * 3.0, 1.0) * sin(fltT * fltLong / 28.0))
	arrPaths.append(pckLine)
	for vc2P: Vector2 in pckLine:
		var vc2iKey: Vector2i = Vector2i((vc2P / 10.0).floor())
		if not dicPaths.has(vc2iKey):
			dicPaths[vc2iKey] = PackedVector2Array()
		dicPaths[vc2iKey].append(vc2P)


## In the strips between lanes that have no path: right 1|2, right 3|4 and left 3|4, clear of tees and greens.
func _lay_ponds() -> void:
	var fltFrom: float = 92.0
	var fltTo: float = vc2Half.x - 128.0
	var intEach: int = 1 if fltTo - fltFrom < 200.0 else 2
	for intStrip: int in range(3):
		for intI: int in range(intEach):
			var intId: int = intStrip * 4 + intI
			if roll(10, intId) > 0.88:
				continue
			var fltAlong: float = lerpf(fltFrom, fltTo, (float(intI) + 0.2 + 0.6 * roll(11, intId)) / float(intEach))
			var fltAcross: float = (lane_at(1) + lane_at(2)) * 0.5 if intStrip == 0 else (lane_at(3) + lane_at(4)) * 0.5
			if intStrip == 2:
				fltAlong = -fltAlong
			arrPonds.append(Oval.new(Vector2(fltAlong, fltAcross), Vector2(lerpf(26.0, 42.0, roll(12, intId)), lerpf(14.0, 19.0, roll(13, intId)))))


## Two by each green, and one or two beside the fairway where drives come down.
func _lay_bunkers() -> void:
	for objHole: Hole in arrHoles:
		var vc2D: Vector2 = objHole.direction()
		var vc2Side: Vector2 = vc2D.orthogonal()
		var intN: int = objHole.intNumber
		var arrTry: Array[Vector2] = [objHole.vc2Green + vc2Side * 17.5 - vc2D * lerpf(0.0, 9.0, roll(20, intN)),
			objHole.vc2Green - vc2Side * 17.0 - vc2D * lerpf(2.0, 12.0, roll(21, intN))]
		for intI: int in range(2):
			var intAt: int = roundi(lerpf(9.0, 17.0, roll(22 + intI, intN)))
			arrTry.append(objHole.pckLine[intAt] + vc2Side * (15.0 if (intI + intN) % 2 == 0 else -15.0))
		for intI: int in range(arrTry.size()):
			if intI > 1 and roll(24 + intI, intN) < 0.35:
				continue
			var vc2Size: Vector2 = Vector2(lerpf(5.5, 8.5, roll(30 + intI, intN)), lerpf(4.5, 6.0, roll(34 + intI, intN)))
			if near_path(arrTry[intI], vc2Size.x + 2.5) or arrPonds.any(func(objPond: Oval) -> bool: return objPond.reach(arrTry[intI]) < 1.6):
				continue
			arrBunkers.append(Oval.new(arrTry[intI], vc2Size))


## True within fltR metres (up to 10) of a cart path's middle.
func near_path(vc2At: Vector2, fltR: float) -> bool:
	var vc2iLow: Vector2i = Vector2i(((vc2At - Vector2.ONE * fltR) / 10.0).floor())
	var vc2iHigh: Vector2i = Vector2i(((vc2At + Vector2.ONE * fltR) / 10.0).floor())
	for intX: int in range(vc2iLow.x, vc2iHigh.x + 1):
		for intY: int in range(vc2iLow.y, vc2iHigh.y + 1):
			for vc2P: Vector2 in dicPaths.get(Vector2i(intX, intY), PackedVector2Array()):
				if vc2P.distance_squared_to(vc2At) < fltR * fltR:
					return true
	return false


# ---------------------------------------------------------------- the ground's shape

func _shape() -> void:
	intCols = roundi(vc2Half.x * 2.0 / FLT_STEP)
	intRows = roundi(vc2Half.y * 2.0 / FLT_STEP)
	pckHeights.resize((intCols + 1) * (intRows + 1))
	for objPond: Oval in arrPonds:
		var fltLow: float = INF
		for intI: int in range(12):
			fltLow = minf(fltLow, _hills(objPond.vc2Mid + objPond.vc2Half * 1.3 * Vector2.RIGHT.rotated(TAU * float(intI) / 12.0)))
		objPond.fltWater = fltLow - 0.45
	for intJ: int in range(intRows + 1):
		for intI: int in range(intCols + 1):
			var vc2At: Vector2 = Vector2(float(intI), float(intJ)) * FLT_STEP - vc2Half
			pckHeights[intJ * (intCols + 1) + intI] = _hills(vc2At)
	# Then only the ground round each thing is gone over again.
	for objPond: Oval in arrPonds:
		_reshape(objPond.vc2Mid, objPond.vc2Half * 1.7, func(vc2At: Vector2, fltWas: float) -> float: return _pond_height(objPond, vc2At, fltWas))
	for objHole: Hole in arrHoles:
		var fltTop: float = _hills(objHole.vc2Green) + 0.55
		_reshape(objHole.vc2Green, Vector2.ONE * FLT_GREEN * 1.7, func(vc2At: Vector2, fltWas: float) -> float:
			return lerpf(fltTop, fltWas, smoothstep(FLT_GREEN * 1.05, FLT_GREEN * 1.7, vc2At.distance_to(objHole.vc2Green))))
		var fltTee: float = _hills(objHole.vc2Tee) + 0.4
		_reshape(objHole.vc2Tee, Vector2.ONE * 15.0, func(vc2At: Vector2, fltWas: float) -> float:
			return lerpf(fltTee, fltWas, smoothstep(8.0, 15.0, vc2At.distance_to(objHole.vc2Tee))))
	for objBunker: Oval in arrBunkers:
		_reshape(objBunker.vc2Mid, objBunker.vc2Half * 1.2, func(vc2At: Vector2, fltWas: float) -> float:
			return fltWas - 0.75 * smoothstep(1.1, 0.4, objBunker.reach(vc2At)))


func _reshape(vc2Mid: Vector2, vc2Reach: Vector2, calHeight: Callable) -> void:
	var vc2Low: Vector2 = (vc2Mid - vc2Reach + vc2Half) / FLT_STEP
	var vc2High: Vector2 = (vc2Mid + vc2Reach + vc2Half) / FLT_STEP
	for intJ: int in range(maxi(floori(vc2Low.y), 0), mini(ceili(vc2High.y), intRows) + 1):
		for intI: int in range(maxi(floori(vc2Low.x), 0), mini(ceili(vc2High.x), intCols) + 1):
			var intAt: int = intJ * (intCols + 1) + intI
			pckHeights[intAt] = calHeight.call(Vector2(float(intI), float(intJ)) * FLT_STEP - vc2Half, pckHeights[intAt])


func _pond_height(objPond: Oval, vc2At: Vector2, fltWas: float) -> float:
	var fltQ: float = objPond.reach(vc2At)
	var fltBowl: float = objPond.fltWater + clampf((fltQ - 1.0) * 4.0, -FLT_POND_DEEP, 0.45)
	return lerpf(fltBowl, maxf(fltWas, objPond.fltWater + 0.3), smoothstep(1.05, 1.6, fltQ))


## The gentle ups and downs, before anything is dug or raised: none by the edge, the clubhouse and the range.
func _hills(vc2At: Vector2) -> float:
	var fltIn: float = minf(vc2Half.x - absf(vc2At.x), vc2Half.y - absf(vc2At.y))
	var fltShare: float = smoothstep(FLT_EDGE_FLAT, FLT_EDGE_FLAT + FLT_EDGE_EASE, fltIn)
	# Everything from the range's far end to the forecourt's right-hand side.
	var vc2Off: Vector2 = Vector2(maxf(vc2At.x - (FLT_CLUB_AT + FLT_FORECOURT), 0.0), maxf(FLT_RANGE_FAR - 4.0 - vc2At.y, 0.0))
	fltShare *= smoothstep(0.0, 24.0, vc2Off.length() - 18.0)
	if fltShare <= 0.0:
		return 0.0
	return fltShare * (1.3 * sin(vc2At.x / 47.0 + roll(40) * TAU) * cos(vc2At.y / 36.0 + roll(41) * TAU)
		+ 0.6 * sin((vc2At.x + vc2At.y) / 25.0 + roll(42) * TAU) + 0.3 * sin((vc2At.x - vc2At.y * 1.4) / 17.0 + roll(43) * TAU))


## The ground's height at a spot (0 outside the course).
func height(vc2At: Vector2) -> float:
	var vc2G: Vector2 = (vc2At + vc2Half) / FLT_STEP
	var intI: int = clampi(floori(vc2G.x), 0, intCols - 1)
	var intJ: int = clampi(floori(vc2G.y), 0, intRows - 1)
	var fltU: float = clampf(vc2G.x - float(intI), 0.0, 1.0)
	var fltV: float = clampf(vc2G.y - float(intJ), 0.0, 1.0)
	var intAt: int = intJ * (intCols + 1) + intI
	var fltA: float = pckHeights[intAt]
	var fltC: float = pckHeights[intAt + intCols + 2]
	# Two triangles, cut from the low corner to the high one.
	if fltU >= fltV:
		var fltB: float = pckHeights[intAt + 1]
		return fltA + (fltB - fltA) * fltU + (fltC - fltB) * fltV
	var fltD: float = pckHeights[intAt + intCols + 1]
	return fltA + (fltD - fltA) * fltV + (fltC - fltD) * fltU


## The height of a pond's water at a spot, or NAN where it is dry.
func water_at(vc2At: Vector2) -> float:
	for objPond: Oval in arrPonds:
		if objPond.reach(vc2At) < 1.3 and height(vc2At) < objPond.fltWater:
			return objPond.fltWater
	return NAN


# ---------------------------------------------------------------- what the ground is

## How far a spot is outside a hole's fairway, metres (under 0: on it).
static func off_fairway(objHole: Hole, vc2At: Vector2) -> float:
	var vc2D: Vector2 = objHole.vc2Green - objHole.vc2Tee
	var fltT: float = (vc2At.x - objHole.vc2Tee.x) / vc2D.x
	var fltLong: float = absf(vc2D.x)
	var fltMid: float = lerpf(objHole.vc2Tee.y, objHole.vc2Green.y, clampf(fltT, 0.0, 1.0)) + sin(clampf(fltT, 0.0, 1.0) * PI) * objHole.fltBend
	var fltWide: float = FLT_FAIRWAY + 1.8 * sin(vc2At.x / 19.0 + float(objHole.intNumber))
	# It starts well in front of the tee and runs up to the green.
	var fltEnds: float = maxf(36.0 - fltT * fltLong, fltT * fltLong - fltLong + 4.0)
	var fltSide: float = absf(vc2At.y - fltMid) - fltWide
	return fltSide if fltEnds < 0.0 else maxf(fltSide, 0.0) + fltEnds


## What a spot is: Vector2(Ground, how far it is inside that, metres, at most 3).
func ground_at(vc2At: Vector2) -> Vector2:
	for objPond: Oval in arrPonds:
		var fltQ: float = objPond.reach(vc2At)
		if fltQ < 1.06:
			return Vector2(Ground.POND, minf((1.06 - fltQ) * objPond.vc2Half.y, 3.0))
	for objBunker: Oval in arrBunkers:
		var fltQ: float = objBunker.reach(vc2At)
		if fltQ < 1.0:
			return Vector2(Ground.SAND, minf((1.0 - fltQ) * objBunker.vc2Half.y, 3.0))
	var vc2Out: Vector2 = Vector2(Ground.ROUGH, 3.0)
	for objHole: Hole in arrHoles:
		if absf(vc2At.y - objHole.vc2Tee.y) > FLT_LANE:
			continue
		var fltGreen: float = FLT_GREEN - vc2At.distance_to(objHole.vc2Green)
		if fltGreen > 0.0:
			return Vector2(Ground.GREEN, minf(fltGreen, 3.0))
		var vc2Tee: Vector2 = VC2_TEE - (vc2At - objHole.vc2Tee).abs()
		if minf(vc2Tee.x, vc2Tee.y) > 0.0:
			return Vector2(Ground.TEE, minf(minf(vc2Tee.x, vc2Tee.y), 3.0))
		var fltOff: float = off_fairway(objHole, vc2At)
		if fltOff < 0.0:
			vc2Out = Vector2(Ground.FAIRWAY, minf(-fltOff, 3.0))
	if vc2At.x < FLT_RANGE_TEE and vc2At.x > -vc2Half.x + 24.0 and vc2At.y > FLT_RANGE_FAR and vc2At.y < FLT_RANGE_NEAR:
		vc2Out = Vector2(Ground.RANGE, 3.0)
	return vc2Out


## True where a tree may stand: in the rough, clear of the holes, paths, range and clubhouse.
func is_wooded(vc2At: Vector2) -> bool:
	if absf(vc2At.x) > vc2Half.x - 3.0 or absf(vc2At.y) > vc2Half.y - 3.0 or near_path(vc2At, 4.5):
		return false
	if absf(vc2At.x - FLT_CLUB_AT) < FLT_FORECOURT + 4.0 and vc2At.y > FLT_CLUB_FRONT - VC2_CLUB.y - 10.0:
		return false
	if vc2At.x < FLT_RANGE_TEE + 14.0 and vc2At.y > FLT_RANGE_FAR - 6.0 and vc2At.y < FLT_RANGE_NEAR + 6.0 and vc2At.x > -vc2Half.x + 18.0:
		return false
	for objPond: Oval in arrPonds:
		if objPond.reach(vc2At) < 1.35:
			return false
	for objBunker: Oval in arrBunkers:
		if objBunker.reach(vc2At) < 1.6:
			return false
	for objHole: Hole in arrHoles:
		if vc2At.distance_to(objHole.vc2Green) < FLT_GREEN + 6.0 or vc2At.distance_to(objHole.vc2Tee) < 10.0 or off_fairway(objHole, vc2At) < 3.5:
			return false
		# Nobody can play through a wood: clear from the tee to where the fairway starts.
		var fltPast: float = (vc2At - objHole.vc2Tee).dot(objHole.direction())
		if fltPast > 0.0 and fltPast < 45.0 and absf(vc2At.y - objHole.vc2Tee.y) < 8.0:
			return false
	return true


# ---------------------------------------------------------------- its part of a district

## Takes the ground out from under the course in one of its districts, and puts the clubhouse's lot in the one
## it is in, so it has an address. Called by CityAirports.apply once the streets end at the course.
func fit(objData: CityCellData, objSite: CityAirports.Site) -> void:
	var vc2Mid: Vector2 = objSite.in_cell(objData, Vector2.ZERO)
	# Two rectangles over each other leave out the corners.
	for vc2Hole: Vector2 in [vc2Half + Vector2(FLT_BAND, -FLT_CORNER), vc2Half + Vector2(-FLT_CORNER, FLT_BAND)]:
		var objHole: CitySewer.Entrance = CitySewer.Entrance.new()
		objHole.vc2Centre = vc2Mid
		objHole.vc2U = objSite.vc2Along
		objHole.vc2V = objSite.vc2Front
		objHole.fltHalfLength = vc2Hole.x
		objHole.fltHalfWidth = vc2Hole.y
		objData.arrSiteHoles.append(objHole)
	var vc2Club: Vector2 = objSite.in_cell(objData, Vector2(FLT_CLUB_AT, FLT_CLUB_FRONT - VC2_CLUB.y * 0.5))
	if not CityGeom.contains_convex(objData.pckPolygon, vc2Club):
		return
	var objLot: CityCellData.Lot = CityCellData.Lot.new()
	objLot.intIndex = CityLandmarkAreas.INT_FIRST_LOT
	objLot.intPart = CityLandmarkAreas.Part.CLUBHOUSE
	objLot.intType = CityCellData.LotType.LANDMARK
	objLot.fltHeight = CityLandmarkAreas.ARR_HEIGHT[objLot.intPart]
	objLot.fltLit = 0.8
	objLot.vc2Size = VC2_CLUB
	objLot.vc2Front = objSite.vc2Front
	objLot.vc2Door = objSite.in_cell(objData, Vector2(FLT_CLUB_AT, FLT_CLUB_FRONT))
	objLot.pckPolygon = CityLandmarkAreas._outline(vc2Club, objSite.vc2Front, VC2_CLUB)
	var objBlock: CityCellData.Block = CityCellData.Block.new()
	objBlock.vc2iBlock = VC2I_BLOCK
	objBlock.pckPolygon = objLot.pckPolygon
	objBlock.arrLots = [objLot]
	objData.arrBlocks.append(objBlock)
