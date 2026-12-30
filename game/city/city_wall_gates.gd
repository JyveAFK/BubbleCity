class_name CityWallGates
extends RefCounted
## The gates in the giant walls (CityHighways.Route.pckCross) and the ways through and up them: what each gate is, whose
## guards stand at it, the ramp up inside the round tower beside it, the guards' posts, and where the walls' big towers are
## open. Plain sums, no drawing: CityWallMesh builds it, WallGates (game/world/) works the doors and the guards, the
## traffic asks each Gate for its door, and missions and the maps find them here.
##
## The ramp: a round tower stands FLT_CLIMB_OFF along the wall from the gate. A doorway in the side of the gate's passage
## leads into it, where a ramp winds up round a core and comes out on the walkway through a hole in the tower's top.

## The round tower with the ramp: how far along the wall from the gate its middle is, its outside, the ramp's outer and inner
## edge, and the floor on top (to the parapet), metres.
const FLT_CLIMB_OFF: float = 27.0
const FLT_CLIMB_OUT: float = 17.0
const FLT_CLIMB_LEDGE: float = 17.8
const FLT_CLIMB_IN: float = 15.2
const FLT_CLIMB_CORE: float = 8.0
const FLT_CLIMB_FLOOR: float = 16.6
## The wall beside it runs on to this far from its middle.
const FLT_CLIMB_WALL: float = 8.0
## Its doorway: half the width, and the height.
const FLT_DOORWAY: float = 2.5
const FLT_DOORWAY_HIGH: float = 4.6
## About how steep the ramp is, as a share.
const FLT_CLIMB_GRADE: float = 0.18
## Radians: the level floor by the doorway goes this far round to either side, and the ramp's slope starts and stops over this much.
const FLT_FLAT_BACK: float = 0.6
const FLT_FLAT_ON: float = 0.45
const FLT_EASE: float = 0.35
## Room over the ramp where it comes out on top, metres.
const FLT_HEADROOM: float = 3.8
## The hole in the top goes on until there is this much room under it.
const FLT_TOP_THICK: float = 0.5
## The door's place in the passage, from the wall's middle: just inside the face on the route's right.
const FLT_DOOR_IN: float = 4.0

## The big towers' halls, from the wall's height up: inside radius, half the width of the archways, how far from the middle the wall
## runs on to, and the floor's radius. For the corners, and for where a wall ends.
const FLT_ARCH: float = 5.0
const FLT_HALL_CORNER: float = 22.5
const FLT_HALL_END: float = 17.5
const FLT_WALL_TO_CORNER: float = 18.5
const FLT_WALL_TO_END: float = 11.0
const FLT_FLOOR_CORNER: float = 25.0
const FLT_FLOOR_END: float = 20.9
## Over this many metres from a round tower's floor the walkway comes to that floor's height.
const FLT_LEVELS: float = 80.0


## One gate, in the metres of the district its middle is in. The traffic, the doors and the guards share it: the door is in two leaves,
## leaf 0 for those who go vc2N's way and leaf 1 for the others.
class Gate:
	extends RefCounted
	var objRoute: CityHighways.Route
	var vc2Shift: Vector2
	## Metres along the route.
	var fltAt: float = 0.0
	## Its middle, along the wall, and the way through (the route's right).
	var vc2Mid: Vector2
	var vc2T: Vector2
	var vc2N: Vector2
	## 1 or -1: which way along the wall the tower with the ramp is, and its middle.
	var fltClimb: float = 1.0
	var vc2Climb: Vector2
	var fltOriginX: float = 0.0
	var fltOriginZ: float = 0.0
	## Whose guards they are (CityFactions.Faction).
	var intFaction: int = 0
	## The walkway's height at the ramp's tower.
	var fltTop: float = 0.0
	## All the round towers along its wall.
	var arrBreaks: Array[Break] = []
	## Seconds each leaf still stays up, how far up it is (1: open, as it is while nobody is near to see), and whether the guards
	## keep it down whoever comes. Only for the main thread.
	var pckUp: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
	var pckOpen: PackedFloat32Array = PackedFloat32Array([1.0, 1.0])
	var pckShut: PackedByteArray = PackedByteArray([0, 0])

	func world_x(vc2At: Vector2) -> float:
		return fltOriginX + vc2At.x

	func world_z(vc2At: Vector2) -> float:
		return fltOriginZ + vc2At.y

	## A spot fltAlong the wall from the gate and fltAcross its middle line.
	func spot(fltAlong: float, fltAcross: float) -> Vector2:
		var fltS: float = fltAt + fltAlong
		return objRoute.point_at(fltS) + vc2Shift + objRoute.right_at(fltS) * fltAcross

	## In the passage, straight through rather than along the wall's curve.
	func inside(fltAlong: float, fltAcross: float) -> Vector2:
		return vc2Mid + vc2T * fltAlong + vc2N * fltAcross

	func door() -> Vector2:
		return inside(0.0, objRoute.fltHalf - CityWallGates.FLT_DOOR_IN)

	func key() -> Vector2i:
		return Vector2i(roundi(world_x(vc2Mid)), roundi(world_z(vc2Mid)))

	## "The Elves' gate".
	func title() -> String:
		return "The %s' gate" % CityFactions.STR_NAMES[intFaction] if intFaction != CityFactions.Faction.UNDEAD else "The Undead's gate"


## The ramp inside a gate's tower. Angles go from the doorway in the way it climbs.
class Climb:
	extends RefCounted
	var vc2Mid: Vector2
	## The doorway's angle.
	var fltDoor: float = 0.0
	## The floor by the doorway, the top, and the ramp's whole angle.
	var fltFloor: float = 0.0
	var fltTop: float = 0.0
	var fltEnd: float = 0.0
	## Metres up for each radian.
	var fltRise: float = 1.0

	func at(fltAngle: float, fltRadius: float) -> Vector2:
		return vc2Mid + Vector2.from_angle(fltDoor + fltAngle) * fltRadius

	## How high the ramp is that far round.
	func height(fltAngle: float) -> float:
		var fltLong: float = fltEnd - CityWallGates.FLT_FLAT_ON
		var fltX: float = clampf(fltAngle - CityWallGates.FLT_FLAT_ON, 0.0, fltLong)
		var fltEase: float = CityWallGates.FLT_EASE
		if fltX < fltEase:
			return fltFloor + fltRise * fltX * fltX / (2.0 * fltEase)
		if fltX > fltLong - fltEase:
			return fltTop - fltRise * (fltLong - fltX) * (fltLong - fltX) / (2.0 * fltEase)
		return fltFloor + fltRise * (fltX - fltEase * 0.5)

	## Where the hole in the top starts; it goes on to the ramp's end.
	func hole_from() -> float:
		return fltEnd - (CityWallGates.FLT_HEADROOM + fltRise * CityWallGates.FLT_EASE * 0.5) / fltRise


## Where a guard stands: metres of the gate's district, the height of the floor there, and which way they look out.
class Post:
	extends RefCounted
	var vc2At: Vector2
	var fltY: float = 0.0
	var vc2Look: Vector2
	var bolTop: bool = false


## Somewhere the plain wall gives way to a round tower's own floor: metres along the route, how far to each side the wall's body
## is left out, and how far its walkway is.
class Break:
	extends RefCounted
	var fltAt: float = 0.0
	var fltBody: float = 0.0
	var fltFloor: float = 0.0
	## The tower's floor's height; and before and after it along the wall, how much that is over the walkway's own height at the
	## floor's edge, and over how many metres that is evened out.
	var fltTop: float = 0.0
	var pckOver: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
	var pckReach: PackedFloat32Array = PackedFloat32Array([FLT_LEVELS, FLT_LEVELS])


## The gates whose middle is in a district. From its arrRoutes.
static func plan(objData: CityCellData, objHighways: CityHighways) -> void:
	for arrNear: Array in objData.arrRoutes:
		var objRoute: CityHighways.Route = arrNear[0]
		if not objRoute.bolWall:
			continue
		for fltGate: float in objRoute.pckCross:
			if CityGeom.contains_convex(objData.pckPolygon, objRoute.point_at(fltGate) + (arrNear[1] as Vector2)):
				objData.arrWallGates.append(make_gate(objHighways, objRoute, arrNear[1], fltGate, objData.fltOriginX, objData.fltOriginZ))


## vc2Shift: from the route's metres to those of the spot at fltOriginX, fltOriginZ in the world.
static func make_gate(objHighways: CityHighways, objRoute: CityHighways.Route, vc2Shift: Vector2, fltGate: float, fltOriginX: float, fltOriginZ: float) -> Gate:
	var objOut: Gate = Gate.new()
	objOut.arrBreaks = breaks(objHighways, objRoute)
	objOut.objRoute = objRoute
	objOut.vc2Shift = vc2Shift
	objOut.fltAt = fltGate
	objOut.fltOriginX = fltOriginX
	objOut.fltOriginZ = fltOriginZ
	objOut.vc2Mid = objRoute.point_at(fltGate) + vc2Shift
	objOut.vc2T = objRoute.tangent_at(fltGate)
	objOut.vc2N = CityHighways.right_of(objOut.vc2T)
	objOut.fltClimb = climb_side(objRoute, fltGate)
	objOut.vc2Climb = objRoute.point_at(fltGate + objOut.fltClimb * FLT_CLIMB_OFF) + vc2Shift
	objOut.fltTop = walk_height(objHighways, objOut.world_x(objOut.vc2Climb), objOut.world_z(objOut.vc2Climb))
	# Where nobody lives (out in the farmland) one of them has taken it on.
	var vc2Out: Vector2 = objOut.inside(0.0, objRoute.fltHalf + 40.0)
	if CityGen.objLayout != null and objHighways.objLayout.cell_builds(objHighways.objLayout.cell_at(objOut.world_x(vc2Out), objOut.world_z(vc2Out))):
		objOut.intFaction = CityFactions.of_people(CityGen.people_at(objOut.world_x(vc2Out), objOut.world_z(vc2Out)))
	else:
		objOut.intFaction = CitySettings.hash_ints([objRoute.intId, 95, roundi(fltGate)]) % CityFactions.STR_NAMES.size()
	return objOut


## The tower is on the side with more wall before the next gate or the wall's end.
static func climb_side(objRoute: CityHighways.Route, fltGate: float) -> float:
	var fltBack: float = fltGate
	var fltOn: float = objRoute.fltLength - fltGate
	for fltOther: float in objRoute.pckCross:
		if fltOther < fltGate:
			fltBack = minf(fltBack, fltGate - fltOther)
		elif fltOther > fltGate:
			fltOn = minf(fltOn, fltOther - fltGate)
	return 1.0 if fltOn >= fltBack else -1.0


## How high a wall's top is fltAt metres along it, at that spot in the world. arrBreaks: from breaks().
static func top_at(objHighways: CityHighways, arrBreaks: Array[Break], fltAt: float, fltX: float, fltZ: float) -> float:
	var fltOut: float = walk_height(objHighways, fltX, fltZ)
	for objBreak: Break in arrBreaks:
		var fltGap: float = absf(fltAt - objBreak.fltAt) - objBreak.fltFloor
		if fltGap <= 0.0:
			return objBreak.fltTop
		var intSide: int = 0 if fltAt < objBreak.fltAt else 1
		fltOut += objBreak.pckOver[intSide] * maxf(1.0 - fltGap / objBreak.pckReach[intSide], 0.0)
	return fltOut


## The same before the towers' floors are taken into account.
static func walk_height(objHighways: CityHighways, fltX: float, fltZ: float) -> float:
	return objHighways.wall_base(fltX, fltZ) + objHighways.wall_height(fltX, fltZ)


## The ramp of a gate. cbGround(Vector2): the ground's height at a spot of the gate's district.
static func climb_of(objGate: Gate, cbGround: Callable) -> Climb:
	var objOut: Climb = Climb.new()
	objOut.vc2Mid = objGate.vc2Climb
	objOut.fltTop = objGate.fltTop
	objOut.fltDoor = (objGate.inside(objGate.fltClimb * CityHighways.FLT_GATE_HALF, 0.0) - objGate.vc2Climb).angle()
	objOut.fltFloor = -INF
	for fltRadius: float in [FLT_CLIMB_CORE, FLT_CLIMB_IN]:
		for intK: int in range(-3, 4):
			objOut.fltFloor = maxf(objOut.fltFloor, float(cbGround.call(objOut.at(FLT_FLAT_BACK * float(intK) / 3.0, fltRadius))) + 0.16)
	# It ends a quarter or three quarters of the way round, where it runs along the wall, at whichever comes nearest to the grade.
	var fltMiddle: float = (FLT_CLIMB_IN + FLT_CLIMB_CORE) * 0.5
	var fltHigh: float = objOut.fltTop - objOut.fltFloor
	var fltWant: float = fltHigh / (FLT_CLIMB_GRADE * fltMiddle) + FLT_EASE + FLT_FLAT_ON
	objOut.fltEnd = PI * 0.5 + PI * maxf(roundf((fltWant - PI * 0.5) / PI), 1.0)
	objOut.fltRise = fltHigh / (objOut.fltEnd - FLT_FLAT_ON - FLT_EASE)
	return objOut


## Where along a wall its body makes way for a round tower: the ramps by the gates, the corners, and wherever it stops.
static func breaks(objHighways: CityHighways, objRoute: CityHighways.Route) -> Array[Break]:
	var arrOut: Array[Break] = []
	for fltGate: float in objRoute.pckCross:
		arrOut.append(_break(fltGate + climb_side(objRoute, fltGate) * FLT_CLIMB_OFF, FLT_CLIMB_WALL, FLT_CLIMB_FLOOR + 0.2))
	if objRoute.bolTie0:
		arrOut.append(_break(0.0, FLT_WALL_TO_CORNER, FLT_FLOOR_CORNER + 0.2))
	if objRoute.bolTie1:
		arrOut.append(_break(objRoute.fltLength, FLT_WALL_TO_CORNER, FLT_FLOOR_CORNER + 0.2))
	for intK: int in ends(objRoute):
		arrOut.append(_break(objRoute.pckS[intK], FLT_WALL_TO_END, FLT_FLOOR_END + 0.2))
	arrOut.sort_custom(func(objA: Break, objB: Break) -> bool: return objA.fltAt < objB.fltAt)
	for intI: int in range(arrOut.size()):
		var objBreak: Break = arrOut[intI]
		objBreak.fltTop = _own_height(objHighways, objRoute, objBreak.fltAt)
		for intSide: int in range(2):
			objBreak.pckOver[intSide] = objBreak.fltTop - _own_height(objHighways, objRoute, objBreak.fltAt + objBreak.fltFloor * (1.0 if intSide > 0 else -1.0))
			var intNext: int = intI + (1 if intSide > 0 else -1)
			if intNext >= 0 and intNext < arrOut.size():
				var fltRoom: float = absf(arrOut[intNext].fltAt - objBreak.fltAt) - objBreak.fltFloor - arrOut[intNext].fltFloor
				objBreak.pckReach[intSide] = clampf(fltRoom * 0.5, 0.5, FLT_LEVELS)
	return arrOut


static func _own_height(objHighways: CityHighways, objRoute: CityHighways.Route, fltAt: float) -> float:
	var vc2At: Vector2 = objRoute.point_at(fltAt)
	return walk_height(objHighways, float(objRoute.vc2iFrame.x) * objHighways.fltCell + vc2At.x, float(objRoute.vc2iFrame.y) * objHighways.fltCell + vc2At.y)


static func _break(fltAt: float, fltBody: float, fltFloor: float) -> Break:
	var objOut: Break = Break.new()
	objOut.fltAt = fltAt
	objOut.fltBody = fltBody
	objOut.fltFloor = fltFloor
	return objOut


## The points of a wall (their number in pckS) where it stops, away from the corners.
static func ends(objRoute: CityHighways.Route) -> PackedInt32Array:
	var pckOut: PackedInt32Array = PackedInt32Array()
	for intK: int in range(objRoute.pckS.size()):
		if objRoute.stands(intK) and not (goes_on(objRoute, intK, -1) and goes_on(objRoute, intK, 1)):
			pckOut.append(intK)
	return pckOut


## Whether the wall goes on from its point intK, one step back (-1) or on (1).
static func goes_on(objRoute: CityHighways.Route, intK: int, intStep: int) -> bool:
	var intTo: int = intK + intStep
	if intTo < 0:
		return objRoute.bolTie0
	return objRoute.bolTie1 if intTo >= objRoute.pckS.size() else objRoute.stands(intTo)


## The top of a giant wall a spot in a district is over, for putting the player down on it: [local x, local z, height, heading], clear
## of the towers; empty if there is none below fltY.
static func top_below(objHighways: CityHighways, objData: CityCellData, vc2At: Vector2, fltY: float) -> Array[float]:
	for arrNear: Array in objData.arrRoutes:
		var objRoute: CityHighways.Route = arrNear[0]
		if not objRoute.bolWall:
			continue
		var vc2P: Vector2 = vc2At - (arrNear[1] as Vector2)
		for intK: int in range(objRoute.pckC.size() - 1):
			var fltF: float = CityHighways._along(objRoute.pckC[intK], objRoute.pckC[intK + 1], vc2P)
			if fltF < 0.0 or not objRoute.stands(intK) or not objRoute.stands(intK + 1):
				continue
			var fltS: float = lerpf(objRoute.pckS[intK], objRoute.pckS[intK + 1], fltF)
			var fltSide: float = (vc2P - objRoute.point_at(fltS)).dot(objRoute.right_at(fltS))
			if absf(fltSide) > objRoute.fltHalf:
				continue
			var arrBreaks: Array[Break] = breaks(objHighways, objRoute)
			for objBreak: Break in arrBreaks:
				if absf(fltS - objBreak.fltAt) < objBreak.fltFloor + 3.0:
					var fltOn: float = objBreak.fltAt + (objBreak.fltFloor + 3.0) * (1.0 if fltS > objBreak.fltAt else -1.0)
					# Not off the end of the wall.
					fltS = fltOn if _stands_at(objRoute, fltOn) else 2.0 * objBreak.fltAt - fltOn
			var vc2Spot: Vector2 = objRoute.point_at(fltS) + objRoute.right_at(fltS) * clampf(fltSide, -objRoute.fltHalf + 4.0, objRoute.fltHalf - 4.0) + (arrNear[1] as Vector2)
			var fltTop: float = top_at(objHighways, arrBreaks, fltS, objData.fltOriginX + vc2Spot.x, objData.fltOriginZ + vc2Spot.y)
			var vc2Go: Vector2 = objRoute.tangent_at(fltS)
			if fltTop < fltY:
				return [vc2Spot.x, vc2Spot.y, fltTop, atan2(-vc2Go.x, -vc2Go.y)]
	return []


# ---------------------------------------------------------------- the guards' posts

## On the ground at the door, two a side: the first is outside it, on the ramp's side.
static func door_posts(objGate: Gate) -> Array[Post]:
	var arrOut: Array[Post] = []
	var fltDoor: float = objGate.objRoute.fltHalf - FLT_DOOR_IN
	for vc2Off: Vector2 in [Vector2(6.9, 2.4), Vector2(-6.9, 2.4), Vector2(6.9, -2.4), Vector2(-6.9, -2.4)]:
		var objPost: Post = Post.new()
		objPost.vc2At = objGate.inside(vc2Off.x * objGate.fltClimb, fltDoor + vc2Off.y)
		objPost.fltY = CityGen.ground_height(objGate.world_x(objPost.vc2At), objGate.world_z(objPost.vc2At)) + CityStreets.Y_KERB
		objPost.vc2Look = objGate.vc2N * signf(vc2Off.y)
		arrOut.append(objPost)
	return arrOut


## Along the top of the wall either side of the gate, wherever it stands: at most four.
static func top_posts(objHighways: CityHighways, objGate: Gate) -> Array[Post]:
	var arrOut: Array[Post] = []
	var objRoute: CityHighways.Route = objGate.objRoute
	var fltSide: float = 1.0
	for fltAlong: float in [70.0, -45.0, 130.0, -105.0]:
		var fltS: float = objGate.fltAt + fltAlong * objGate.fltClimb
		if fltS < 0.0 or fltS > objRoute.fltLength or not _stands_at(objRoute, fltS - 12.0) or not _stands_at(objRoute, fltS + 12.0):
			continue
		if objGate.arrBreaks.any(func(objBreak: Break) -> bool: return absf(objBreak.fltAt - fltS) < objBreak.fltFloor + 4.0):
			continue
		var objPost: Post = Post.new()
		objPost.bolTop = true
		objPost.vc2At = objGate.spot(fltAlong * objGate.fltClimb, fltSide * (objRoute.fltHalf - 3.0))
		var vc2On: Vector2 = objGate.spot(fltAlong * objGate.fltClimb, 0.0)
		objPost.fltY = top_at(objHighways, objGate.arrBreaks, fltS, objGate.world_x(vc2On), objGate.world_z(vc2On))
		objPost.vc2Look = objRoute.right_at(fltS) * fltSide
		arrOut.append(objPost)
		fltSide = -fltSide
	return arrOut


static func _stands_at(objRoute: CityHighways.Route, fltS: float) -> bool:
	var intLast: int = objRoute.pckS.size() - 1
	if fltS <= objRoute.pckS[0]:
		return objRoute.bolTie0
	if fltS >= objRoute.pckS[intLast]:
		return objRoute.bolTie1
	var intK: int = clampi(floori((fltS - objRoute.pckS[0]) / (objRoute.pckS[1] - objRoute.pckS[0])), 0, intLast - 1)
	return objRoute.stands(intK) and objRoute.stands(intK + 1)


# ---------------------------------------------------------------- finding them

## The gates nearest to a spot in the world, no further than fltFar metres, nearest first and at most intMost; from the walls
## alone, without laying out any district. Slow the first time: for a worker thread. cbStop: gives up once it returns true.
static func near(objLayout: CityLayout, fltX: float, fltZ: float, fltFar: float, intMost: int, cbStop: Callable = Callable()) -> Array[Gate]:
	var arrOut: Array[Gate] = []
	var objHighways: CityHighways = objLayout.objHighways
	if not objHighways.walled():
		return arrOut
	var vc2iHere: Vector2i = objLayout.cell_at(fltX, fltZ)
	var dicSeen: Dictionary[String, bool] = {}
	for intRing: int in range(ceili(fltFar / objLayout.fltCell) + 3):
		# A wall runs within about two districts of the borders it follows.
		if arrOut.size() >= intMost and _away(arrOut[intMost - 1], fltX, fltZ) < float(intRing - 3) * objLayout.fltCell:
			break
		for vc2iCell: Vector2i in CityFinder._ring(vc2iHere, intRing):
			if cbStop.is_valid() and bool(cbStop.call()):
				return []
			for vc2iOther: Vector2i in objLayout.voronoi(vc2iCell)[1]:
				if vc2iOther == CityHighways.VC2I_NONE or objHighways.region_of(vc2iCell) == objHighways.region_of(vc2iOther):
					continue
				var objRoute: CityHighways.Route = objHighways.route_of(vc2iCell, vc2iOther)
				if objRoute == null or not objRoute.bolWall or dicSeen.has(objRoute.strKey):
					continue
				dicSeen[objRoute.strKey] = true
				var fltFrameX: float = float(objRoute.vc2iFrame.x) * objLayout.fltCell
				var fltFrameZ: float = float(objRoute.vc2iFrame.y) * objLayout.fltCell
				for fltGate: float in objRoute.pckCross:
					var vc2At: Vector2 = objRoute.point_at(fltGate)
					if Vector2(fltFrameX + vc2At.x - fltX, fltFrameZ + vc2At.y - fltZ).length() <= fltFar:
						arrOut.append(make_gate(objHighways, objRoute, Vector2.ZERO, fltGate, fltFrameX, fltFrameZ))
		arrOut.sort_custom(func(objA: Gate, objB: Gate) -> bool: return _away(objA, fltX, fltZ) < _away(objB, fltX, fltZ))
	return arrOut.slice(0, intMost)


static func _away(objGate: Gate, fltX: float, fltZ: float) -> float:
	return Vector2(objGate.world_x(objGate.vc2Mid) - fltX, objGate.world_z(objGate.vc2Mid) - fltZ).length()
