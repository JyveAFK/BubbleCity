class_name CityHighways
extends RefCounted
## The big loops (docs/DESIGN.md "Highways and walls"): huge ring routes that follow district
## borders, smoothed. Pure data, no nodes, safe on worker threads.
##
## How every district agrees on a route, whichever is built first:
## - Coarse "regions" come from a jittered grid of sites (like the districts' own sites), one
##   grid about fltLoopSize across for the main loops and a finer one for the downtown loops.
##   A district belongs to the region whose site is nearest its own site.
## - A border between two districts is on a route when the two districts are in different
##   regions (main loops), or in different downtown regions of which one is dense enough to
##   count as downtown (downtown loops). That needs only the two districts' ids.
## - Region outlines are closed, so routes are closed loops that never dead-end. Where three
##   regions meet three routes join: those corners are the junction points of the route
##   network (the route is not smoothed through them).
## - Smoothing: the route is a chain of district corners. Each corner moves to the weighted
##   average of the corners FLT steps either side of it along the chain (all worked out from
##   world positions, so every district gets the same curve with no seams).
## - Each border edge on a route is drawn by the lower-numbered of its two districts (a Piece).
##   Every district also asks for the pieces drawn by itself and its neighbours (pieces_near)
##   to clear its blocks and cut its roads.
## - On/off ramps ("junctions"): one anchor per pair of neighbouring regions, thinned so no two
##   anchors are closer than fltJunctionMinDistance (0 turns them off). The anchor is moved to
##   the nearest route edge between those two regions.

enum Level { NONE, MAIN, DOWNTOWN }

const VC2I_NONE: Vector2i = Vector2i(-2147483647, -2147483647)
## Region sites move this far from their grid square's middle, as a share of the square.
const FLT_SITE_JITTER: float = 0.3
## Ramps are looked for this many districts around an anchor.
const INT_RAMP_SEARCH: int = 3
## The deck's girder is this thick under its surface where it stands on pillars, metres.
const FLT_DECK_THICKNESS: float = 2.5
## A stretch of deck this long, metres, is left clear of pillars and open to a crossing road.
const FLT_UNDERPASS_LENGTH: float = 36.0
## The frontage road beside the deck: its centre line's distance from the deck's edge, its
## width, and the pavement each side of it, metres.
const FLT_FRONTAGE_OFFSET: float = 9.0
const FLT_FRONTAGE_WIDTH: float = 11.0
const FLT_FRONTAGE_PAVEMENT: float = 3.0
## Water is felt this far from a point (the water field's blur), metres, and sampled every
## FLT_WET_STEP.
const FLT_WET_STEP: float = 150.0
const INT_WET_RADIUS: int = 5
## Most entries kept in a cache before it is cleared.
const INT_CACHE_MAX: int = 40000

## One border edge on a route, in local metres from the cell that draws it (vc2iOwner).
class Piece:
	extends RefCounted
	var vc2iOwner: Vector2i
	var vc2iOther: Vector2i
	var intLevel: int = 1 # Level.MAIN
	var vc2A: Vector2
	var vc2B: Vector2
	## The smoothed route's direction at each end (unit, pointing along A to B).
	var vc2TanA: Vector2 = Vector2.RIGHT
	var vc2TanB: Vector2 = Vector2.RIGHT
	## A stable id for the border (road names, hashes).
	var intId: int = 0
	## True if an on/off ramp for this route is here.
	var bolRamp: bool = false
	## True at the ends where three routes meet (the route is not smoothed there).
	var bolJunctionA: bool = false
	var bolJunctionB: bool = false
	## The third cell at each end (the corner is shared by owner, other and this one).
	var vc2iThirdA: Vector2i
	var vc2iThirdB: Vector2i
	## True at a junction end where this piece is the branch that peels off the through route
	## (the other two pieces there carry on as one route).
	var bolBranchA: bool = false
	var bolBranchB: bool = false

	func length() -> float:
		return vc2A.distance_to(vc2B)


var objLayout: CityLayout
var resSettings: CitySettings
var objRegion: CityRegion
var intSeed: int = 0
var fltCell: float = 400.0
var objMutex: Mutex = Mutex.new()
## Cell -> [main region, downtown region].
var dicRegions: Dictionary[Vector2i, Array] = {}
## Downtown region -> whether it counts as downtown.
var dicDowntown: Dictionary[Vector2i, bool] = {}
## A cell's polygon and labels (CityLayout.voronoi), kept because chains ask for them a lot.
var dicVor: Dictionary[Vector2i, Array] = {}
## Smoothed corners by sorted corner key: Vector2 in the frame of the lowest cell of the three.
var dicSmooth: Dictionary[String, Vector2] = {}
## Pieces drawn by a cell (Array[Piece]).
var dicOwned: Dictionary[Vector2i, Array] = {}
## Ramp anchors: "level,rx,ry,rx,ry" -> bool (kept after thinning).
var dicAnchorKept: Dictionary[String, bool] = {}
## Ramp edge for a pair of regions: key -> [Vector2i cell, Vector2i cell] or [].
var dicRampEdge: Dictionary[String, Array] = {}
## The water field at a lattice point (see wet_at).
var dicWet: Dictionary[Vector2i, float] = {}


func _init(objLayoutIn: CityLayout, resSettingsIn: CitySettings, objRegionIn: CityRegion, intSeedIn: int) -> void:
	objLayout = objLayoutIn
	resSettings = resSettingsIn
	objRegion = objRegionIn
	intSeed = intSeedIn
	fltCell = maxf(resSettings.fltCellSize, 50.0)


func enabled() -> bool:
	return resSettings.intRouteKind != CitySettings.RouteKind.NONE


# ---------------------------------------------------------------- regions

func _loop_size(intLevel: int) -> float:
	if intLevel == Level.DOWNTOWN:
		return maxf(resSettings.fltDowntownLoopSize, 800.0)
	return maxf(resSettings.fltLoopSize, 2000.0)


## A region's site in world metres [x, z] (64-bit).
func region_site(intLevel: int, vc2iRegion: Vector2i) -> Array[float]:
	var fltS: float = _loop_size(intLevel)
	var fltJx: float = (CitySettings.rand01([intSeed, 71, intLevel, vc2iRegion.x, vc2iRegion.y]) - 0.5) * 2.0 * FLT_SITE_JITTER
	var fltJz: float = (CitySettings.rand01([intSeed, 72, intLevel, vc2iRegion.x, vc2iRegion.y]) - 0.5) * 2.0 * FLT_SITE_JITTER
	var arrOut: Array[float] = [(float(vc2iRegion.x) + 0.5 + fltJx) * fltS, (float(vc2iRegion.y) + 0.5 + fltJz) * fltS]
	return arrOut


## The region (of the given level) a world point belongs to: the nearest site.
func region_at(intLevel: int, fltX: float, fltZ: float) -> Vector2i:
	var fltS: float = _loop_size(intLevel)
	var vc2iSquare: Vector2i = Vector2i(floori(fltX / fltS), floori(fltZ / fltS))
	var vc2iBest: Vector2i = vc2iSquare
	var fltBest: float = INF
	for intDy: int in range(-2, 3):
		for intDx: int in range(-2, 3):
			var vc2iR: Vector2i = vc2iSquare + Vector2i(intDx, intDy)
			var arrSite: Array[float] = region_site(intLevel, vc2iR)
			var fltDx: float = arrSite[0] - fltX
			var fltDz: float = arrSite[1] - fltZ
			var fltD: float = fltDx * fltDx + fltDz * fltDz
			if fltD < fltBest:
				fltBest = fltD
				vc2iBest = vc2iR
	return vc2iBest


## [main region, downtown region] of a district, from its site. Cached.
func regions_of(vc2iCell: Vector2i) -> Array:
	objMutex.lock()
	if dicRegions.has(vc2iCell):
		var arrKnown: Array = dicRegions[vc2iCell]
		objMutex.unlock()
		return arrKnown
	objMutex.unlock()
	var arrSite: Array[float] = objLayout.site_world(vc2iCell)
	var arrOut: Array = [region_at(Level.MAIN, arrSite[0], arrSite[1]), region_at(Level.DOWNTOWN, arrSite[0], arrSite[1])]
	objMutex.lock()
	if dicRegions.size() > INT_CACHE_MAX:
		dicRegions.clear()
	dicRegions[vc2iCell] = arrOut
	objMutex.unlock()
	return arrOut


## True if a downtown region is dense enough (city land at its site).
func is_downtown(vc2iRegion: Vector2i) -> bool:
	objMutex.lock()
	if dicDowntown.has(vc2iRegion):
		var bolKnown: bool = dicDowntown[vc2iRegion]
		objMutex.unlock()
		return bolKnown
	objMutex.unlock()
	var arrSite: Array[float] = region_site(Level.DOWNTOWN, vc2iRegion)
	var vc4S: Vector4 = objRegion.sample_packed(arrSite[0], arrSite[1])
	var bolDown: bool = vc4S.x < 0.5 and int(vc4S.y) == CityRegion.Band.CITY and vc4S.w >= resSettings.fltDowntownDensity
	objMutex.lock()
	dicDowntown[vc2iRegion] = bolDown
	objMutex.unlock()
	return bolDown


## Which route (Level) the border between two districts is on, the same from either side.
func edge_level(vc2iA: Vector2i, vc2iB: Vector2i) -> int:
	if not enabled():
		return Level.NONE
	var arrA: Array = regions_of(vc2iA)
	var arrB: Array = regions_of(vc2iB)
	if arrA[0] != arrB[0]:
		return Level.MAIN
	if resSettings.fltDowntownLoopSize > 0.0 and arrA[1] != arrB[1]:
		if is_downtown(arrA[1]) or is_downtown(arrB[1]):
			return Level.DOWNTOWN
	return Level.NONE


# ---------------------------------------------------------------- corners and chains

## A district's [polygon, labels] (CityLayout.voronoi), cached.
func _vor(vc2iCell: Vector2i) -> Array:
	objMutex.lock()
	if dicVor.has(vc2iCell):
		var arrKnown: Array = dicVor[vc2iCell]
		objMutex.unlock()
		return arrKnown
	objMutex.unlock()
	var arrNew: Array = objLayout.voronoi(vc2iCell)
	objMutex.lock()
	if dicVor.size() > INT_CACHE_MAX:
		dicVor.clear()
	dicVor[vc2iCell] = arrNew
	objMutex.unlock()
	return arrNew


static func _less(vc2iA: Vector2i, vc2iB: Vector2i) -> bool:
	return vc2iA.y < vc2iB.y or (vc2iA.y == vc2iB.y and vc2iA.x < vc2iB.x)


## The three cells of a corner, lowest first.
static func _sorted3(vc2iA: Vector2i, vc2iB: Vector2i, vc2iC: Vector2i) -> Array[Vector2i]:
	var arrIds: Array[Vector2i] = [vc2iA, vc2iB, vc2iC]
	arrIds.sort_custom(func(vc2iX: Vector2i, vc2iY: Vector2i) -> bool: return _less(vc2iX, vc2iY))
	return arrIds


static func _key3(arrIds: Array[Vector2i]) -> String:
	return "%d,%d,%d,%d,%d,%d" % [arrIds[0].x, arrIds[0].y, arrIds[1].x, arrIds[1].y, arrIds[2].x, arrIds[2].y]


## The metres from cell vc2iFrom's square corner to vc2iTo's.
func _shift(vc2iTo: Vector2i, vc2iFrom: Vector2i) -> Vector2:
	return Vector2(float(vc2iTo.x - vc2iFrom.x), float(vc2iTo.y - vc2iFrom.y)) * fltCell


## The corner shared by cells P, Q and R, in P's local metres (INF if not found).
func _corner_local(vc2iP: Vector2i, vc2iQ: Vector2i, vc2iR: Vector2i) -> Vector2:
	var arrVor: Array = _vor(vc2iP)
	var pckPoly: PackedVector2Array = arrVor[0]
	var arrLabels: Array = arrVor[1]
	var intCount: int = pckPoly.size()
	for intI: int in range(intCount):
		var vc2iPrev: Vector2i = arrLabels[(intI + intCount - 1) % intCount]
		var vc2iHere: Vector2i = arrLabels[intI]
		if (vc2iPrev == vc2iQ and vc2iHere == vc2iR) or (vc2iPrev == vc2iR and vc2iHere == vc2iQ):
			return pckPoly[intI]
	return Vector2.INF


## Walking along the border P|Q away from the corner it shares with R: the corner at its other
## end, as [Vector2i S (the third cell there), Vector2 position in P's local metres], or []
## if it can't be found.
func _far_corner(vc2iP: Vector2i, vc2iQ: Vector2i, vc2iR: Vector2i) -> Array:
	var arrVor: Array = _vor(vc2iP)
	var pckPoly: PackedVector2Array = arrVor[0]
	var arrLabels: Array = arrVor[1]
	var intCount: int = pckPoly.size()
	for intJ: int in range(intCount):
		if arrLabels[intJ] != vc2iQ:
			continue
		var vc2iL0: Vector2i = arrLabels[(intJ + intCount - 1) % intCount]
		var vc2iL1: Vector2i = arrLabels[(intJ + 1) % intCount]
		if vc2iL0 == vc2iR:
			return [vc2iL1, pckPoly[(intJ + 1) % intCount]]
		if vc2iL1 == vc2iR:
			return [vc2iL0, pckPoly[intJ]]
	return []


## Follows the route from the corner (P, Q, R) along the border P|Q, up to intSteps corners.
## Positions are in the frame of vc2iFrame. Returns {"pts": Array[Vector2] (each corner
## passed, the last one included), "stop": bool (the last one is a junction or an end, so the
## chain doesn't go on)}.
func _trail(vc2iFrame: Vector2i, vc2iP: Vector2i, vc2iQ: Vector2i, vc2iR: Vector2i, intSteps: int) -> Dictionary:
	var arrPts: Array[Vector2] = []
	var bolStop: bool = false
	var vc2iCurP: Vector2i = vc2iP
	var vc2iCurQ: Vector2i = vc2iQ
	var vc2iCurR: Vector2i = vc2iR
	for intStep: int in range(intSteps):
		var arrFar: Array = _far_corner(vc2iCurP, vc2iCurQ, vc2iCurR)
		if arrFar.is_empty():
			bolStop = true
			break
		var vc2iS: Vector2i = arrFar[0]
		var vc2Pos: Vector2 = (arrFar[1] as Vector2) + _shift(vc2iCurP, vc2iFrame)
		arrPts.append(vc2Pos)
		var bolQS: bool = edge_level(vc2iCurQ, vc2iS) != Level.NONE
		var bolPS: bool = edge_level(vc2iCurP, vc2iS) != Level.NONE
		if bolQS and bolPS:
			bolStop = true
			break
		if not bolQS and not bolPS:
			bolStop = true
			break
		if bolQS:
			vc2iCurR = vc2iCurP
			vc2iCurP = vc2iCurQ
			vc2iCurQ = vc2iS
		else:
			vc2iCurR = vc2iCurQ
			vc2iCurQ = vc2iS
	return {"pts": arrPts, "stop": bolStop}


## How many of the three borders at a corner are on a route.
func corner_degree(vc2iA: Vector2i, vc2iB: Vector2i, vc2iC: Vector2i) -> int:
	var intN: int = 0
	if edge_level(vc2iA, vc2iB) != Level.NONE:
		intN += 1
	if edge_level(vc2iB, vc2iC) != Level.NONE:
		intN += 1
	if edge_level(vc2iA, vc2iC) != Level.NONE:
		intN += 1
	return intN


## The smoothed position of the corner (A, B, C), in the local metres of cell vc2iFrame.
func smooth_corner(vc2iA: Vector2i, vc2iB: Vector2i, vc2iC: Vector2i, vc2iFrame: Vector2i) -> Vector2:
	var arrIds: Array[Vector2i] = _sorted3(vc2iA, vc2iB, vc2iC)
	var strKey: String = _key3(arrIds)
	objMutex.lock()
	var bolKnown: bool = dicSmooth.has(strKey)
	var vc2Known: Vector2 = dicSmooth[strKey] if bolKnown else Vector2.ZERO
	objMutex.unlock()
	if not bolKnown:
		vc2Known = _smooth_in_owner_frame(arrIds)
		objMutex.lock()
		if dicSmooth.size() > INT_CACHE_MAX:
			dicSmooth.clear()
		dicSmooth[strKey] = vc2Known
		objMutex.unlock()
	return vc2Known + _shift(arrIds[0], vc2iFrame)


## The smoothed corner of three sorted cells, in the first one's local metres.
func _smooth_in_owner_frame(arrIds: Array[Vector2i]) -> Vector2:
	var vc2iO: Vector2i = arrIds[0]
	var vc2P0: Vector2 = _corner_local(vc2iO, arrIds[1], arrIds[2])
	if not vc2P0.is_finite():
		return Vector2.ZERO
	if corner_degree(arrIds[0], arrIds[1], arrIds[2]) != 2:
		return vc2P0
	# The two borders of the route at this corner: each is a pair, the third cell is the other.
	var arrEdges: Array = []
	for arrPick: Array in [[0, 1, 2], [1, 2, 0], [0, 2, 1]]:
		var vc2iX: Vector2i = arrIds[int(arrPick[0])]
		var vc2iY: Vector2i = arrIds[int(arrPick[1])]
		if edge_level(vc2iX, vc2iY) != Level.NONE:
			arrEdges.append([vc2iX, vc2iY, arrIds[int(arrPick[2])]])
	var intK: int = maxi(resSettings.intRouteSmoothing, 0)
	if intK == 0 or arrEdges.size() != 2:
		return vc2P0
	var arrTrail1: Dictionary = _trail(vc2iO, arrEdges[0][0], arrEdges[0][1], arrEdges[0][2], intK)
	var arrTrail2: Dictionary = _trail(vc2iO, arrEdges[1][0], arrEdges[1][1], arrEdges[1][2], intK)
	var arrPts1: Array[Vector2] = arrTrail1["pts"]
	var arrPts2: Array[Vector2] = arrTrail2["pts"]
	var intM: int = mini(intK, mini(arrPts1.size(), arrPts2.size()))
	if intM <= 0:
		return vc2P0
	var vc2Sum: Vector2 = vc2P0 * float(intM + 1)
	var fltTotal: float = float(intM + 1)
	for intD: int in range(1, intM + 1):
		var fltW: float = float(intM + 1 - intD)
		vc2Sum += (arrPts1[intD - 1] + arrPts2[intD - 1]) * fltW
		fltTotal += fltW * 2.0
	return vc2Sum / fltTotal


# ---------------------------------------------------------------- pieces

## The pieces this cell draws (its route borders to a neighbour with a higher id: of the two
## districts the lower id draws a border), local to the cell. Cached.
func pieces_owned(vc2iCell: Vector2i) -> Array:
	if not enabled():
		return []
	objMutex.lock()
	if dicOwned.has(vc2iCell):
		var arrKnown: Array = dicOwned[vc2iCell]
		objMutex.unlock()
		return arrKnown
	objMutex.unlock()
	var arrOut: Array = []
	var arrVor: Array = _vor(vc2iCell)
	var pckPoly: PackedVector2Array = arrVor[0]
	var arrLabels: Array = arrVor[1]
	var intCount: int = pckPoly.size()
	for intI: int in range(intCount):
		var vc2iOther: Vector2i = arrLabels[intI]
		if vc2iOther == VC2I_NONE or not _less(vc2iCell, vc2iOther):
			continue
		var intLevel: int = edge_level(vc2iCell, vc2iOther)
		if intLevel == Level.NONE:
			continue
		var vc2iPrev: Vector2i = arrLabels[(intI + intCount - 1) % intCount]
		var vc2iNext: Vector2i = arrLabels[(intI + 1) % intCount]
		var objPiece: Piece = Piece.new()
		objPiece.vc2iOwner = vc2iCell
		objPiece.vc2iOther = vc2iOther
		objPiece.intLevel = intLevel
		objPiece.intId = CitySettings.hash_ints([intSeed, 73, vc2iCell.x, vc2iCell.y, vc2iOther.x, vc2iOther.y])
		objPiece.vc2A = smooth_corner(vc2iCell, vc2iOther, vc2iPrev, vc2iCell)
		objPiece.vc2B = smooth_corner(vc2iCell, vc2iOther, vc2iNext, vc2iCell)
		objPiece.bolJunctionA = corner_degree(vc2iCell, vc2iOther, vc2iPrev) == 3
		objPiece.bolJunctionB = corner_degree(vc2iCell, vc2iOther, vc2iNext) == 3
		objPiece.vc2iThirdA = vc2iPrev
		objPiece.vc2iThirdB = vc2iNext
		var vc2Dir: Vector2 = (objPiece.vc2B - objPiece.vc2A).normalized()
		if objPiece.bolJunctionA:
			var dicA: Dictionary = _junction_out(vc2iCell, vc2iOther, vc2iPrev, vc2iCell, vc2Dir)
			objPiece.vc2TanA = dicA["tan"]
			objPiece.bolBranchA = dicA["branch"]
		else:
			objPiece.vc2TanA = _tangent(vc2iCell, vc2iOther, vc2iPrev, vc2iCell, vc2Dir)
		if objPiece.bolJunctionB:
			var dicB: Dictionary = _junction_out(vc2iCell, vc2iOther, vc2iNext, vc2iCell, -vc2Dir)
			objPiece.vc2TanB = -(dicB["tan"] as Vector2)
			objPiece.bolBranchB = dicB["branch"]
		else:
			objPiece.vc2TanB = _tangent(vc2iCell, vc2iOther, vc2iNext, vc2iCell, vc2Dir)
		objPiece.bolRamp = _is_ramp_edge(vc2iCell, vc2iOther)
		arrOut.append(objPiece)
	objMutex.lock()
	if dicOwned.size() > INT_CACHE_MAX:
		dicOwned.clear()
	dicOwned[vc2iCell] = arrOut
	objMutex.unlock()
	return arrOut


## A three-way corner (P, Q, R), seen from a piece on the border P|Q: the direction the piece
## leaves it in (a unit vector, pointing out of the corner), and whether the piece is the
## branch there. Of the three routes the two that are closest to a straight line carry on as
## one smooth route (their shared direction is the line through the corner); the third peels
## off tangentially to it (a gentle split rather than a T). vc2Self is the piece's own
## direction out of the corner.
func _junction_out(vc2iP: Vector2i, vc2iQ: Vector2i, vc2iR: Vector2i, vc2iFrame: Vector2i, vc2Self: Vector2) -> Dictionary:
	var dicFallback: Dictionary = {"tan": vc2Self, "branch": false}
	var vc2V: Vector2 = smooth_corner(vc2iP, vc2iQ, vc2iR, vc2iFrame)
	var arrU: Array[Vector2] = [vc2Self]
	for arrPick: Array in [[vc2iQ, vc2iR, vc2iP], [vc2iP, vc2iR, vc2iQ]]:
		var arrFar: Array = _far_corner(arrPick[0], arrPick[1], arrPick[2])
		if arrFar.is_empty():
			return dicFallback
		var vc2D: Vector2 = smooth_corner(arrPick[0], arrPick[1], arrFar[0], vc2iFrame) - vc2V
		if vc2D.length_squared() < 1.0:
			return dicFallback
		arrU.append(vc2D.normalized())
	var arrBest: Array = [0, 1]
	var fltBest: float = 2.0
	for arrPair: Array in [[0, 1], [0, 2], [1, 2]]:
		var fltDot: float = arrU[int(arrPair[0])].dot(arrU[int(arrPair[1])])
		if fltDot < fltBest:
			fltBest = fltDot
			arrBest = arrPair
	var vc2T: Vector2 = (arrU[int(arrBest[1])] - arrU[int(arrBest[0])]).normalized()
	if int(arrBest[0]) == 0 or int(arrBest[1]) == 0:
		# On the through route: out of the corner along the line, towards our own side.
		var vc2Out: Vector2 = vc2T if int(arrBest[1]) == 0 else -vc2T
		return {"tan": vc2Out, "branch": false}
	# The branch leaves along the line too, on the side it already leans to.
	var vc2BranchOut: Vector2 = vc2T if vc2T.dot(vc2Self) > 0.0 else -vc2T
	return {"tan": vc2BranchOut, "branch": true}


## The route's direction at the corner (P, Q, R), the end of the piece on the border P|Q: from
## the smoothed corner on one side along the chain to the one on the other, turned to point
## the same way as vc2Dir (the piece's own direction). Where three routes meet it is vc2Dir.
func _tangent(vc2iP: Vector2i, vc2iQ: Vector2i, vc2iR: Vector2i, vc2iFrame: Vector2i, vc2Dir: Vector2) -> Vector2:
	if corner_degree(vc2iP, vc2iQ, vc2iR) != 2:
		return vc2Dir
	# One neighbour along the chain is the piece's other end: the far corner of P|Q.
	var arrFar: Array = _far_corner(vc2iP, vc2iQ, vc2iR)
	if arrFar.is_empty():
		return vc2Dir
	var vc2Along: Vector2 = smooth_corner(vc2iP, vc2iQ, arrFar[0], vc2iFrame)
	# The other is along the corner's second route border: Q|R, or P|R.
	var vc2iX: Vector2i = vc2iQ
	var vc2iThird: Vector2i = vc2iP
	if edge_level(vc2iQ, vc2iR) == CityHighways.Level.NONE:
		vc2iX = vc2iP
		vc2iThird = vc2iQ
	var arrFar2: Array = _far_corner(vc2iX, vc2iR, vc2iThird)
	if arrFar2.is_empty():
		return vc2Dir
	var vc2Other: Vector2 = smooth_corner(vc2iX, vc2iR, arrFar2[0], vc2iFrame)
	var vc2T: Vector2 = vc2Along - vc2Other
	if vc2T.length_squared() < 0.01:
		return vc2Dir
	vc2T = vc2T.normalized()
	if vc2T.dot(vc2Dir) < 0.0:
		vc2T = -vc2T
	# A kink sharper than about 60 degrees from the piece's own direction isn't smoothed out.
	if vc2T.dot(vc2Dir) < 0.5:
		return vc2Dir
	return vc2T


## The pieces that matter to a cell: those it draws and those its neighbours draw, as the
## pieces themselves (positions are local to each piece's owner) with their owner's shift to
## this cell's frame: [Piece, Vector2 shift].
func pieces_near(vc2iCell: Vector2i, arrNeighbours: Array[Vector2i]) -> Array:
	var arrOut: Array = []
	if not enabled():
		return arrOut
	var arrOwners: Array[Vector2i] = [vc2iCell]
	for vc2iN: Vector2i in arrNeighbours:
		if vc2iN != VC2I_NONE and not arrOwners.has(vc2iN):
			arrOwners.append(vc2iN)
	for vc2iOwner: Vector2i in arrOwners:
		var vc2Shift: Vector2 = _shift(vc2iOwner, vc2iCell)
		for varPiece: Variant in pieces_owned(vc2iOwner):
			arrOut.append([varPiece, vc2Shift])
	return arrOut


# ---------------------------------------------------------------- ramps

## True if the border cell|other holds the on/off ramp of its region pair. Only the border
## chosen for the pair, nearest the pair's anchor, does.
func _is_ramp_edge(vc2iCell: Vector2i, vc2iOther: Vector2i) -> bool:
	if resSettings.fltJunctionMinDistance <= 0.0:
		return false
	var intLevel: int = edge_level(vc2iCell, vc2iOther)
	var arrRegA: Array = regions_of(vc2iCell)
	var arrRegB: Array = regions_of(vc2iOther)
	var intIdx: int = 0 if intLevel == Level.MAIN else 1
	var vc2iRA: Vector2i = arrRegA[intIdx]
	var vc2iRB: Vector2i = arrRegB[intIdx]
	if vc2iRA == vc2iRB:
		return false
	var arrEdge: Array = _ramp_edge(intLevel, vc2iRA, vc2iRB)
	if arrEdge.is_empty():
		return false
	return arrEdge[0] == vc2iCell and arrEdge[1] == vc2iOther


static func _pair_key(intLevel: int, vc2iA: Vector2i, vc2iB: Vector2i) -> String:
	var vc2iLo: Vector2i = vc2iA if _less(vc2iA, vc2iB) else vc2iB
	var vc2iHi: Vector2i = vc2iB if _less(vc2iA, vc2iB) else vc2iA
	return "%d,%d,%d,%d,%d" % [intLevel, vc2iLo.x, vc2iLo.y, vc2iHi.x, vc2iHi.y]


## The anchor of a region pair: halfway between the two sites, world metres [x, z].
func _anchor(intLevel: int, vc2iA: Vector2i, vc2iB: Vector2i) -> Array[float]:
	var arrSa: Array[float] = region_site(intLevel, vc2iA)
	var arrSb: Array[float] = region_site(intLevel, vc2iB)
	var arrOut: Array[float] = [(arrSa[0] + arrSb[0]) * 0.5, (arrSa[1] + arrSb[1]) * 0.5]
	return arrOut


func _anchor_hash(intLevel: int, vc2iA: Vector2i, vc2iB: Vector2i) -> int:
	var vc2iLo: Vector2i = vc2iA if _less(vc2iA, vc2iB) else vc2iB
	var vc2iHi: Vector2i = vc2iB if _less(vc2iA, vc2iB) else vc2iA
	return CitySettings.hash_ints([intSeed, 74, intLevel, vc2iLo.x, vc2iLo.y, vc2iHi.x, vc2iHi.y])


## The minimum spacing between ramps of one level, metres (downtown loops are smaller).
func _spacing(intLevel: int) -> float:
	var fltD: float = resSettings.fltJunctionMinDistance
	return fltD if intLevel == Level.MAIN else fltD * 0.5


## True if no neighbouring region pair's anchor within the spacing has a lower hash. Neighbour
## region pairs are the pairs of regions within reach of the anchor.
func _anchor_kept(intLevel: int, vc2iA: Vector2i, vc2iB: Vector2i) -> bool:
	var strKey: String = _pair_key(intLevel, vc2iA, vc2iB)
	objMutex.lock()
	if dicAnchorKept.has(strKey):
		var bolKnown: bool = dicAnchorKept[strKey]
		objMutex.unlock()
		return bolKnown
	objMutex.unlock()
	var arrMine: Array[float] = _anchor(intLevel, vc2iA, vc2iB)
	var intMyHash: int = _anchor_hash(intLevel, vc2iA, vc2iB)
	var fltSpacing: float = _spacing(intLevel)
	var fltS: float = _loop_size(intLevel)
	var intReach: int = ceili((fltSpacing + fltS) / fltS) + 1
	var vc2iBase: Vector2i = Vector2i(floori(arrMine[0] / fltS), floori(arrMine[1] / fltS))
	var bolKeep: bool = true
	for intDy: int in range(-intReach, intReach + 1):
		for intDx: int in range(-intReach, intReach + 1):
			var vc2iR1: Vector2i = vc2iBase + Vector2i(intDx, intDy)
			# Each of its neighbours (the four grid neighbours and diagonals are enough to
			# cover every pair of touching regions).
			for arrStep: Array in [[1, 0], [0, 1], [1, 1], [1, -1]]:
				var vc2iR2: Vector2i = vc2iR1 + Vector2i(int(arrStep[0]), int(arrStep[1]))
				if _pair_key(intLevel, vc2iR1, vc2iR2) == strKey:
					continue
				if not _regions_touch(intLevel, vc2iR1, vc2iR2):
					continue
				var arrOther: Array[float] = _anchor(intLevel, vc2iR1, vc2iR2)
				var fltDx: float = arrOther[0] - arrMine[0]
				var fltDz: float = arrOther[1] - arrMine[1]
				if fltDx * fltDx + fltDz * fltDz >= fltSpacing * fltSpacing:
					continue
				if _anchor_hash(intLevel, vc2iR1, vc2iR2) < intMyHash:
					bolKeep = false
					break
			if not bolKeep:
				break
		if not bolKeep:
			break
	objMutex.lock()
	if dicAnchorKept.size() > INT_CACHE_MAX:
		dicAnchorKept.clear()
	dicAnchorKept[strKey] = bolKeep
	objMutex.unlock()
	return bolKeep


## True if two regions are close enough to share a border (their sites are within about two
## region sizes), and, for downtown loops, one of them is downtown.
func _regions_touch(intLevel: int, vc2iR1: Vector2i, vc2iR2: Vector2i) -> bool:
	if intLevel == Level.DOWNTOWN and not (is_downtown(vc2iR1) or is_downtown(vc2iR2)):
		return false
	var arrSa: Array[float] = region_site(intLevel, vc2iR1)
	var arrSb: Array[float] = region_site(intLevel, vc2iR2)
	var fltDx: float = arrSa[0] - arrSb[0]
	var fltDz: float = arrSa[1] - arrSb[1]
	var fltR: float = _loop_size(intLevel) * 2.1
	return fltDx * fltDx + fltDz * fltDz < fltR * fltR


## The border between two regions where their ramp goes: [cell, other cell] (the cell with
## the lower id first), or [] if they have none (the regions don't touch, or the ramp was
## thinned away). With bolIgnoreThinning the spacing rule is skipped (unused by callers now).
func _ramp_edge(intLevel: int, vc2iR1: Vector2i, vc2iR2: Vector2i, bolIgnoreThinning: bool = false) -> Array:
	var strKey: String = _pair_key(intLevel, vc2iR1, vc2iR2)
	var strCacheKey: String = strKey + (",t" if bolIgnoreThinning else "")
	objMutex.lock()
	if dicRampEdge.has(strCacheKey):
		var arrKnown: Array = dicRampEdge[strCacheKey]
		objMutex.unlock()
		return arrKnown
	objMutex.unlock()
	var arrOut: Array = []
	var bolOk: bool = _regions_touch(intLevel, vc2iR1, vc2iR2) and (bolIgnoreThinning or _anchor_kept(intLevel, vc2iR1, vc2iR2))
	if bolOk:
		var arrAnchor: Array[float] = _anchor(intLevel, vc2iR1, vc2iR2)
		var vc2iCentre: Vector2i = objLayout.cell_at(arrAnchor[0], arrAnchor[1])
		var intIdx: int = 0 if intLevel == Level.MAIN else 1
		var fltBest: float = INF
		for intDy: int in range(-INT_RAMP_SEARCH, INT_RAMP_SEARCH + 1):
			for intDx: int in range(-INT_RAMP_SEARCH, INT_RAMP_SEARCH + 1):
				var vc2iC: Vector2i = vc2iCentre + Vector2i(intDx, intDy)
				var arrRegC: Array = regions_of(vc2iC)
				if arrRegC[intIdx] != vc2iR1 and arrRegC[intIdx] != vc2iR2:
					continue
				var arrVor: Array = _vor(vc2iC)
				var arrLabels: Array = arrVor[1]
				var pckPoly: PackedVector2Array = arrVor[0]
				for intI: int in range(pckPoly.size()):
					var vc2iN: Vector2i = arrLabels[intI]
					if vc2iN == VC2I_NONE or not _less(vc2iC, vc2iN):
						continue
					var arrRegN: Array = regions_of(vc2iN)
					var bolPair: bool = (arrRegC[intIdx] == vc2iR1 and arrRegN[intIdx] == vc2iR2) or (arrRegC[intIdx] == vc2iR2 and arrRegN[intIdx] == vc2iR1)
					if not bolPair or edge_level(vc2iC, vc2iN) != intLevel:
						continue
					var vc2Mid: Vector2 = (pckPoly[intI] + pckPoly[(intI + 1) % pckPoly.size()]) * 0.5
					var fltMx: float = float(vc2iC.x) * fltCell + vc2Mid.x - arrAnchor[0]
					var fltMz: float = float(vc2iC.y) * fltCell + vc2Mid.y - arrAnchor[1]
					# Ramps need dry land.
					if objRegion.is_water(fltMx + arrAnchor[0], fltMz + arrAnchor[1]):
						continue
					var fltD: float = fltMx * fltMx + fltMz * fltMz
					# Ties (never in practice) go to the lower cell, so the answer is unique.
					if fltD < fltBest:
						fltBest = fltD
						arrOut = [vc2iC, vc2iN]
	objMutex.lock()
	if dicRampEdge.size() > INT_CACHE_MAX:
		dicRampEdge.clear()
	dicRampEdge[strCacheKey] = arrOut
	objMutex.unlock()
	return arrOut


# ---------------------------------------------------------------- shape

## The centre line of a piece at fraction fltT: a cubic curve from one end to the other with
## each end's direction, so neighbouring pieces meet smoothly (same position and direction).
static func curve_point(objPiece: Piece, fltT: float) -> Vector2:
	var fltL: float = objPiece.length()
	var fltT2: float = fltT * fltT
	var fltT3: float = fltT2 * fltT
	var fltH00: float = 2.0 * fltT3 - 3.0 * fltT2 + 1.0
	var fltH10: float = fltT3 - 2.0 * fltT2 + fltT
	var fltH01: float = -2.0 * fltT3 + 3.0 * fltT2
	var fltH11: float = fltT3 - fltT2
	return objPiece.vc2A * fltH00 + objPiece.vc2TanA * (fltL * fltH10) + objPiece.vc2B * fltH01 + objPiece.vc2TanB * (fltL * fltH11)


## The curve's direction at fltT (unit).
static func curve_tangent(objPiece: Piece, fltT: float) -> Vector2:
	var fltL: float = objPiece.length()
	var fltT2: float = fltT * fltT
	var fltD00: float = 6.0 * fltT2 - 6.0 * fltT
	var fltD10: float = 3.0 * fltT2 - 4.0 * fltT + 1.0
	var fltD01: float = -6.0 * fltT2 + 6.0 * fltT
	var fltD11: float = 3.0 * fltT2 - 2.0 * fltT
	var vc2D: Vector2 = objPiece.vc2A * fltD00 + objPiece.vc2TanA * (fltL * fltD10) + objPiece.vc2B * fltD01 + objPiece.vc2TanB * (fltL * fltD11)
	if vc2D.length_squared() < 0.0001:
		return (objPiece.vc2B - objPiece.vc2A).normalized()
	return vc2D.normalized()


## How many straight stretches a piece's curve is cut into for strips and sections.
const INT_SEGMENTS: int = 12


## A piece's strip, fltHalf either side of its curve, as INT_SEGMENTS convex quads in the
## owner's local metres plus vc2Shift. Neighbouring pieces' strips meet without a gap.
static func strips(objPiece: Piece, vc2Shift: Vector2, fltHalf: float) -> Array[PackedVector2Array]:
	var arrOut: Array[PackedVector2Array] = []
	var vc2P0: Vector2 = objPiece.vc2A
	var vc2T0: Vector2 = objPiece.vc2TanA
	for intI: int in range(1, INT_SEGMENTS + 1):
		var fltT: float = float(intI) / float(INT_SEGMENTS)
		var vc2P1: Vector2 = curve_point(objPiece, fltT)
		var vc2T1: Vector2 = curve_tangent(objPiece, fltT) if intI < INT_SEGMENTS else objPiece.vc2TanB
		var vc2N0: Vector2 = Vector2(-vc2T0.y, vc2T0.x) * fltHalf
		var vc2N1: Vector2 = Vector2(-vc2T1.y, vc2T1.x) * fltHalf
		arrOut.append(PackedVector2Array([vc2P0 + vc2N0 + vc2Shift, vc2P1 + vc2N1 + vc2Shift, vc2P1 - vc2N1 + vc2Shift, vc2P0 - vc2N0 + vc2Shift]))
		vc2P0 = vc2P1
		vc2T0 = vc2T1
	return arrOut


## The part of a piece (as a range of fraction t, [from, to], or [] for none) where a road may
## cross under the deck: about every third piece, at its middle, where the deck is high
## enough over the ground. The same for every district.
func underpass(objPiece: Piece) -> Array[float]:
	var arrNone: Array[float] = []
	if CitySettings.rand01([intSeed, 76, objPiece.intId]) >= resSettings.fltUnderpassChance or objPiece.bolRamp:
		return arrNone
	var vc2Mid: Vector2 = curve_point(objPiece, 0.5)
	var fltWx: float = float(objPiece.vc2iOwner.x) * fltCell + vc2Mid.x
	var fltWz: float = float(objPiece.vc2iOwner.y) * fltCell + vc2Mid.y
	if raise_at(fltWx, fltWz) - FLT_DECK_THICKNESS < resSettings.fltHighwayClearance + 0.5:
		return arrNone
	var fltHalfT: float = clampf(FLT_UNDERPASS_LENGTH * 0.5 / maxf(objPiece.length(), 1.0), 0.04, 0.3)
	var arrOut: Array[float] = [0.5 - fltHalfT, 0.5 + fltHalfT]
	return arrOut


# ---------------------------------------------------------------- height

## How much water is near a world point, 0 to 1: the share of a window (about 1.5 km across)
## round it that is water, blended between a lattice of points so it changes smoothly. Used to
## raise a deck gradually towards open water.
func wet_at(fltX: float, fltZ: float) -> float:
	var fltGx: float = fltX / FLT_WET_STEP
	var fltGz: float = fltZ / FLT_WET_STEP
	var intIx: int = floori(fltGx)
	var intIz: int = floori(fltGz)
	var fltTx: float = fltGx - float(intIx)
	var fltTz: float = fltGz - float(intIz)
	var fltA: float = _wet_lattice(intIx, intIz)
	var fltB: float = _wet_lattice(intIx + 1, intIz)
	var fltC: float = _wet_lattice(intIx, intIz + 1)
	var fltD: float = _wet_lattice(intIx + 1, intIz + 1)
	return lerpf(lerpf(fltA, fltB, fltTx), lerpf(fltC, fltD, fltTx), fltTz)


func _wet_lattice(intIx: int, intIz: int) -> float:
	var vc2iKey: Vector2i = Vector2i(intIx, intIz)
	objMutex.lock()
	if dicWet.has(vc2iKey):
		var fltKnown: float = dicWet[vc2iKey]
		objMutex.unlock()
		return fltKnown
	objMutex.unlock()
	var intWet: int = 0
	var intAll: int = 0
	for intDz: int in range(-INT_WET_RADIUS, INT_WET_RADIUS + 1):
		for intDx: int in range(-INT_WET_RADIUS, INT_WET_RADIUS + 1):
			intAll += 1
			if objRegion.is_water((float(intIx + intDx)) * FLT_WET_STEP, (float(intIz + intDz)) * FLT_WET_STEP):
				intWet += 1
	var fltOut: float = float(intWet) / float(intAll)
	objMutex.lock()
	if dicWet.size() > INT_CACHE_MAX:
		dicWet.clear()
	dicWet[vc2iKey] = fltOut
	objMutex.unlock()
	return fltOut


## How far the deck stands above the ground at a world point, metres: slow noise from 0 (at
## grade) up to fltHighwayRaise, raised towards three quarters of that in dense city (downtown)
## and, gradually, towards open water (a bridge), so every district gets the same height there
## and the same for every loop.
func raise_at(fltX: float, fltZ: float) -> float:
	var fltScale: float = maxf(resSettings.fltRaiseScale, 200.0)
	var fltGx: float = fltX / fltScale
	var fltGz: float = fltZ / fltScale
	var intIx: int = floori(fltGx)
	var intIz: int = floori(fltGz)
	var fltTx: float = fltGx - float(intIx)
	var fltTz: float = fltGz - float(intIz)
	fltTx = fltTx * fltTx * (3.0 - 2.0 * fltTx)
	fltTz = fltTz * fltTz * (3.0 - 2.0 * fltTz)
	var fltA: float = CitySettings.rand01([intSeed, 75, intIx, intIz])
	var fltB: float = CitySettings.rand01([intSeed, 75, intIx + 1, intIz])
	var fltC: float = CitySettings.rand01([intSeed, 75, intIx, intIz + 1])
	var fltD: float = CitySettings.rand01([intSeed, 75, intIx + 1, intIz + 1])
	var fltN: float = lerpf(lerpf(fltA, fltB, fltTx), lerpf(fltC, fltD, fltTx), fltTz)
	var fltMax: float = resSettings.fltHighwayRaise
	var fltRaise: float = smoothstep(resSettings.fltRaiseLow, resSettings.fltRaiseHigh, fltN) * fltMax
	# Downtown: dense city keeps the deck up.
	var vc4S: Vector4 = objRegion.sample_packed(fltX, fltZ)
	if vc4S.x < 0.5 and int(vc4S.y) == CityRegion.Band.CITY:
		fltRaise = maxf(fltRaise, smoothstep(0.35, 0.75, vc4S.w) * fltMax * 0.75)
	# Water: rises well before the shore and stays up out over it.
	fltRaise = maxf(fltRaise, smoothstep(0.04, 0.55, wet_at(fltX, fltZ)) * fltMax * 0.75)
	return fltRaise
