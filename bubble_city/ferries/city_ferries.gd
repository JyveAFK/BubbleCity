class_name CityFerries
extends RefCounted
## The city's car ferry (Jyve, 2027-01-02): one port on the mainland and one dock on a big island that no bridge and no
## highway reaches, with the boats' way over the water between them. Pure data, found once for each city from its seed
## alone, for CityLayout.make_cell (apply, keep_lanes) and for the boats (FerryBoats).
##
## How it is found: the land round the start on a coarse grid, in pieces with water between them. A big and near one that no
## bridge and no highway comes to is the island. Then the districts along its shore and along the mainland's, the nearest to
## each other first, for a place with a way in from a road, and a path over open water, clear of bridges and highways.
## Where there is no such island (Endless, Inland, Miami's bridged keys) there is no ferry.
##
## It lays out the districts it looks at (make_cell without ferries), so the first to ask waits for a second or two:
## on a worker thread. Later ones have it at once.

## The grid it looks over: this far apart, and this many steps each way from the start.
const FLT_STEP: float = 200.0
const INT_REACH: int = 40
## An island has at least this many built-up spots of that grid (0.04 sq km each), and no more than this many in all.
const INT_ISLAND_MIN: int = 4
const INT_ISLAND_MAX: int = 90
## Over this much water, metres.
const FLT_CROSSING_MIN: float = 600.0
const FLT_CROSSING_MAX: float = 4200.0
## The boats' speed, metres a second: on a long crossing faster, so that it takes no longer than this, seconds, up to the second speed.
const FLT_SPEED: float = 12.5
const FLT_SPEED_MOST: float = 20.0
const FLT_CROSSING_TIME: float = 170.0
## What an island is worth: metres nearer the start, for each built-up spot, up to this many.
const FLT_SPOT_WORTH: float = 130.0
const INT_SPOTS_WORTH: int = 24
## Islands tried, and districts on each side. A bridge or highway this near one of its spots on the grid comes to it, metres.
const INT_ISLANDS: int = 8
const INT_DISTRICTS: int = 8
const FLT_TOUCHES: float = 230.0
## No port nearer the start than this, metres: the first districts never wait for the search.
const FLT_NEAREST: float = 1000.0
## The port's and the dock's decks: how wide, and how far out from the shore, metres.
const FLT_PORT_WIDE: float = 40.0
const FLT_PORT_LONG: float = 62.0
const FLT_DOCK_WIDE: float = 15.0
const FLT_DOCK_LONG: float = 34.0
## A deck runs on this far in under the shore park.
const FLT_INLAND: float = 8.0
## Half the way in over the shore park, metres.
const FLT_PORT_WAY: float = 6.5
const FLT_DOCK_WAY: float = 4.5
## From a deck's end to the middle of a boat lying there, metres (FerryMesh: half its length and its ramp).
const FLT_BERTH: float = 33.5
## The boats' way: straight for this long at each end, so far from any land, and each way this far to the right.
const FLT_STRAIGHT: float = 110.0
const FLT_OFF_LAND: float = 45.0
const FLT_LANE: float = 17.0
const FLT_PATH_STEP: float = 10.0
const FLT_GRID: float = 100.0
const FLT_GRID_ROOM: float = 1200.0
## Piers and boat ramps keep this far from it, metres.
const FLT_KEEP: float = 40.0


## The port or the dock.
class Landing:
	extends RefCounted
	var bolPort: bool = false
	var vc2iCell: Vector2i
	## Its way in from the road, and its deck, both in the district's own metres.
	var objWay: CityShoreWays.WayOut
	var objPier: CityCellData.Pier
	## The middle of the deck's end, where the boats' ramp comes down, in world metres, and out over the water.
	var vc2End: Vector2
	var vc2Out: Vector2

	func berth() -> Vector2:
		return vc2End + vc2Out * FLT_BERTH


## One piece of land on the grid.
class Piece:
	extends RefCounted
	var arrSpots: Array[Vector2i] = []
	var intBuilt: int = 0
	var bolCut: bool = false
	var fltGap: float = INF
	var fltWorth: float = -INF


var objLayout: CityLayout
var resSettings: CitySettings
## The port and the dock, and the line between them. Empty and null where there is no ferry.
var arrLandings: Array[Landing] = []
var objLine: TransitLine = null
## How long it took to find, milliseconds.
var intTook: int = 0
## Set from another thread to give up.
var bolStop: bool = false
var _objMutex: Mutex = Mutex.new()
var _bolDone: bool = false
## What is on each spot of the grid: 2 built-up land, 1 other land; water is left out.
var _dicLand: Dictionary[Vector2i, int] = {}


func _init(objLayoutIn: CityLayout, resSettingsIn: CitySettings) -> void:
	objLayout = objLayoutIn
	resSettings = resSettingsIn


## Finds the ferry, unless it has been. Slow the first time: on a worker thread.
func make_ready() -> void:
	_objMutex.lock()
	if not _bolDone:
		var intStart: int = Time.get_ticks_msec()
		_find()
		_dicLand.clear()
		intTook = Time.get_ticks_msec() - intStart
		_bolDone = true
	_objMutex.unlock()


## Whether make_ready has nothing more to do. Never waits.
func is_ready() -> bool:
	if not _objMutex.try_lock():
		return false
	var bolOut: bool = _bolDone
	_objMutex.unlock()
	return bolOut


# ---------------------------------------------------------------- for the districts

func _may_reach(objData: CityCellData) -> bool:
	var fltFar: float = Vector2(objData.fltOriginX + objData.vc2Site.x, objData.fltOriginZ + objData.vc2Site.y).length()
	return fltFar > FLT_NEAREST and fltFar < float(INT_REACH) * FLT_STEP * 1.5


## Puts the port or the dock in its district: before the piers, which then keep clear of it.
func apply(objData: CityCellData) -> void:
	if not _may_reach(objData):
		return
	make_ready()
	for objLanding: Landing in arrLandings:
		if objLanding.vc2iCell == objData.vc2iCell:
			objData.arrPiers.append(objLanding.objPier)
			objData.arrWaysOut.append(objLanding.objWay)


## Takes away the piers and the ways out of the water that are in the boats' way.
func keep_lanes(objData: CityCellData) -> void:
	if not _may_reach(objData):
		return
	make_ready()
	if objLine == null:
		return
	var vc2Shift: Vector2 = Vector2(objData.fltOriginX, objData.fltOriginZ)
	var pckNear: PackedVector2Array = PackedVector2Array()
	for objLeg: TransitLine.Leg in objLine.arrLegs:
		for vc2P: Vector2 in objLeg.pckPoints:
			if (vc2P - vc2Shift - objData.vc2Site).length() < objLayout.fltCell * 1.5:
				pckNear.append(vc2P - vc2Shift)
	if pckNear.is_empty():
		return
	var arrPiers: Array[CityCellData.Pier] = []
	for objPier: CityCellData.Pier in objData.arrPiers:
		if objPier.is_ferrys() or not _is_in_way(objPier.pckPolygon, pckNear):
			arrPiers.append(objPier)
	objData.arrPiers = arrPiers
	var arrWays: Array[CityShoreWays.WayOut] = []
	for objWay: CityShoreWays.WayOut in objData.arrWaysOut:
		if objWay.intKind == CityShoreWays.Kind.LANDING or not _is_in_way(objWay.pckPolygon, pckNear):
			arrWays.append(objWay)
	objData.arrWaysOut = arrWays


static func _is_in_way(pckPoly: PackedVector2Array, pckPath: PackedVector2Array) -> bool:
	for intI: int in range(pckPoly.size()):
		for vc2P: Vector2 in pckPath:
			if CityGeom.closest_on_segment(vc2P, pckPoly[intI], pckPoly[(intI + 1) % pckPoly.size()]).distance_to(vc2P) < FLT_KEEP:
				return true
	return false


# ---------------------------------------------------------------- finding it

func _find() -> void:
	# Keys with bridges placed by value, and the giant sea wall: no ferry.
	if not resSettings.region_preset().arrRoadOverrides.is_empty() or objLayout.objWalls.objSeaWall.enabled():
		return
	for intZ: int in range(-INT_REACH, INT_REACH + 1):
		for intX: int in range(-INT_REACH, INT_REACH + 1):
			var vc4S: Vector4 = objLayout.objRegion.sample_packed(float(intX) * FLT_STEP, float(intZ) * FLT_STEP)
			if vc4S.x < 0.5:
				_dicLand[Vector2i(intX, intZ)] = 2 if int(vc4S.y) == CityRegion.Band.CITY and vc4S.w >= objLayout.fltMinDensity else 1
	if _dicLand.size() == (INT_REACH * 2 + 1) * (INT_REACH * 2 + 1) or not _dicLand.has(Vector2i.ZERO):
		return
	var dicSeen: Dictionary[Vector2i, bool] = {}
	var objMain: Piece = _piece_from(Vector2i.ZERO, dicSeen)
	var arrIslands: Array[Piece] = []
	for vc2iSpot: Vector2i in _dicLand:
		if dicSeen.has(vc2iSpot):
			continue
		var objPiece: Piece = _piece_from(vc2iSpot, dicSeen)
		if objPiece.bolCut or objPiece.intBuilt < INT_ISLAND_MIN or objPiece.arrSpots.size() > INT_ISLAND_MAX:
			continue
		_weigh(objPiece, objMain)
		if objPiece.fltGap > FLT_CROSSING_MIN and objPiece.fltGap < FLT_CROSSING_MAX:
			arrIslands.append(objPiece)
	arrIslands.sort_custom(func(objA: Piece, objB: Piece) -> bool: return objA.fltWorth > objB.fltWorth)
	for objPiece: Piece in arrIslands.slice(0, INT_ISLANDS):
		if bolStop:
			return
		if not _has_way(objPiece) and _join(objMain, objPiece):
			return


## The land that hangs together with a spot.
func _piece_from(vc2iFrom: Vector2i, dicSeen: Dictionary[Vector2i, bool]) -> Piece:
	var objOut: Piece = Piece.new()
	objOut.arrSpots.append(vc2iFrom)
	dicSeen[vc2iFrom] = true
	var intAt: int = 0
	while intAt < objOut.arrSpots.size():
		var vc2iHere: Vector2i = objOut.arrSpots[intAt]
		intAt += 1
		objOut.intBuilt += 1 if _dicLand[vc2iHere] == 2 else 0
		objOut.bolCut = objOut.bolCut or absi(vc2iHere.x) == INT_REACH or absi(vc2iHere.y) == INT_REACH
		for intDz: int in range(-1, 2):
			for intDx: int in range(-1, 2):
				var vc2iNext: Vector2i = vc2iHere + Vector2i(intDx, intDz)
				if _dicLand.has(vc2iNext) and not dicSeen.has(vc2iNext):
					dicSeen[vc2iNext] = true
					objOut.arrSpots.append(vc2iNext)
	return objOut


## Its gap to the mainland, and what it is worth: big and near.
func _weigh(objPiece: Piece, objMain: Piece) -> void:
	var fltBest: float = INF
	for vc2iA: Vector2i in objMain.arrSpots:
		for vc2iB: Vector2i in objPiece.arrSpots:
			var fltFar: float = Vector2(vc2iA - vc2iB).length() * FLT_STEP
			objPiece.fltGap = minf(objPiece.fltGap, fltFar)
			fltBest = minf(fltBest, fltFar + Vector2(vc2iA).length() * FLT_STEP)
	objPiece.fltWorth = float(mini(objPiece.intBuilt, INT_SPOTS_WORTH)) * FLT_SPOT_WORTH - fltBest


## Whether a bridge or a highway comes to it: that is a way there.
func _has_way(objPiece: Piece) -> bool:
	var rctBox: Rect2 = Rect2(Vector2(objPiece.arrSpots[0]) * FLT_STEP, Vector2.ZERO)
	for vc2iSpot: Vector2i in objPiece.arrSpots:
		rctBox = rctBox.expand(Vector2(vc2iSpot) * FLT_STEP)
	for pckBar: PackedVector2Array in _bars(rctBox.grow(FLT_STEP)):
		for vc2iSpot: Vector2i in objPiece.arrSpots:
			var vc2At: Vector2 = Vector2(vc2iSpot) * FLT_STEP
			if CityGeom.closest_on_segment(vc2At, pckBar[0], pckBar[1]).distance_to(vc2At) < FLT_TOUCHES:
				return true
	return false


## Every 40 metres of the highways (and giant walls) that come near a box, in world metres.
func _highway_points(rctBox: Rect2) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for objNet: CityHighways in [objLayout.objHighways, objLayout.objWalls]:
		for objRoute: CityHighways.Route in objNet.routes_in(rctBox.position.x, rctBox.position.y, rctBox.end.x, rctBox.end.y):
			var vc2Shift: Vector2 = Vector2(objRoute.vc2iFrame) * objLayout.fltCell
			var fltS: float = 0.0
			while fltS < objRoute.fltLength:
				var vc2P: Vector2 = objRoute.point_at(fltS) + vc2Shift
				if rctBox.has_point(vc2P):
					pckOut.append(vc2P)
				fltS += 40.0
	return pckOut


# ---------------------------------------------------------------- the port and the dock

func _join(objMain: Piece, objPiece: Piece) -> bool:
	# The mainland's shore nearest to the island, not too far from the start.
	var vc2Island: Vector2 = Vector2.ZERO
	for vc2iSpot: Vector2i in objPiece.arrSpots:
		vc2Island += Vector2(vc2iSpot) * FLT_STEP / float(objPiece.arrSpots.size())
	var arrPorts: Array[Landing] = _landings(objMain, vc2Island, 0.3, true, 2)
	for objPort: Landing in arrPorts:
		for objDock: Landing in _landings(objPiece, objPort.vc2End, 0.0, false, 3):
			var pckPath: PackedVector2Array = _path(objPort, objDock)
			if pckPath.is_empty():
				continue
			arrLandings = [objPort, objDock]
			objLine = TransitLine.new()
			objLine.strName = "Ferry"
			objLine.arrStops = ["the ferry port", "the island"]
			objLine.intCraft = 2
			objLine.fltSpeed = clampf(float(pckPath.size()) * FLT_PATH_STEP / FLT_CROSSING_TIME, FLT_SPEED, FLT_SPEED_MOST)
			objLine.add_leg(_lane(pckPath), false)
			pckPath.reverse()
			objLine.add_leg(_lane(pckPath), true)
			return true
	return false


## Places for a landing on a piece of land's shore, one in a district, the nearest to vc2To first (and fltStart times as far from the start).
func _landings(objPiece: Piece, vc2To: Vector2, fltStart: float, bolPort: bool, intMost: int) -> Array[Landing]:
	var arrSpots: Array[Vector3] = []
	for vc2iSpot: Vector2i in objPiece.arrSpots:
		if _dicLand[vc2iSpot] != 2:
			continue
		for vc2iSide: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not _dicLand.has(vc2iSpot + vc2iSide):
				# About where the shore is.
				var vc2At: Vector2 = (Vector2(vc2iSpot) + Vector2(vc2iSide) * 0.5) * FLT_STEP
				arrSpots.append(Vector3(vc2At.x, vc2At.y, vc2At.distance_to(vc2To) + vc2At.length() * fltStart))
	arrSpots.sort_custom(func(vc3A: Vector3, vc3B: Vector3) -> bool: return vc3A.z < vc3B.z)
	var dicDone: Dictionary[Vector2i, bool] = {}
	var arrOut: Array[Landing] = []
	for vc3Spot: Vector3 in arrSpots:
		if bolStop or dicDone.size() >= INT_DISTRICTS or arrOut.size() >= intMost:
			break
		var vc2iCell: Vector2i = objLayout.cell_at(vc3Spot.x, vc3Spot.y)
		if dicDone.has(vc2iCell) or Vector2(vc3Spot.x, vc3Spot.y).length() < FLT_NEAREST + objLayout.fltCell:
			continue
		dicDone[vc2iCell] = true
		var objLanding: Landing = _landing_in(vc2iCell, vc2To, bolPort)
		if objLanding != null:
			arrOut.append(objLanding)
	return arrOut


## The best place for one in a district, or null.
func _landing_in(vc2iCell: Vector2i, vc2To: Vector2, bolPort: bool) -> Landing:
	var objData: CityCellData = objLayout.make_cell(vc2iCell, false)
	if not objData.bolBuilt or objData.pckShore.size() < 2:
		return null
	# Ours goes in first: the others find their places round it.
	objData.arrPiers.clear()
	objData.arrWaysOut.clear()
	var arrAreas: Array[PackedVector2Array] = CityHighwayStreets.keep_out(objData, objLayout.objHighways)
	var vc2Shift: Vector2 = Vector2(objData.fltOriginX, objData.fltOriginZ)
	var objBest: Landing = null
	var fltBest: float = -0.3 # Turned away from where it goes more than this, it would be a long way round.
	for objChain: CityShoreWays.Chain in CityShoreWays.chains(objData.pckShore):
		var fltU: float = 12.0
		while fltU < objChain.length():
			var objWay: CityShoreWays.WayOut = CityShoreWays.landing(objData, objChain, fltU, FLT_PORT_WAY if bolPort else FLT_DOCK_WAY,
				FLT_PORT_LONG if bolPort else FLT_DOCK_LONG)
			fltU += 10.0
			if objWay == null:
				continue
			var fltFacing: float = objWay.vc2Out.dot((vc2To - vc2Shift - objWay.vc2At).normalized())
			if fltFacing <= fltBest + 0.02:
				continue
			var objPier: CityCellData.Pier = _deck_at(objWay, FLT_PORT_WIDE if bolPort else FLT_DOCK_WIDE, bolPort)
			if not _has_shore(objData, objWay, objPier) or not _has_water(objData, objPier) or not CityShoreWays.fits(objData, objLayout, objWay, arrAreas):
				continue
			objWay.intKind = CityShoreWays.Kind.LANDING
			objBest = Landing.new()
			objBest.bolPort = bolPort
			objBest.vc2iCell = vc2iCell
			objBest.objWay = objWay
			objBest.objPier = objPier
			objBest.vc2Out = objWay.vc2Out
			objBest.vc2End = vc2Shift + objPier.vc2Root + objPier.vc2Dir * objPier.fltLength
			fltBest = fltFacing
	return objBest


func _deck_at(objWay: CityShoreWays.WayOut, fltWide: float, bolPort: bool) -> CityCellData.Pier:
	var objPier: CityCellData.Pier = CityCellData.Pier.new()
	objPier.intKind = CityCellData.PierKind.PORT if bolPort else CityCellData.PierKind.DOCK
	objPier.vc2Dir = objWay.vc2Out
	objPier.vc2Root = objWay.vc2At - objWay.vc2Out * FLT_INLAND
	objPier.fltLength = objWay.fltLength + FLT_INLAND
	objPier.fltWidth = fltWide
	objPier.intSeed = CitySettings.hash_ints([objLayout.intLayoutSeed, 605, 1 if bolPort else 2])
	objPier.pckPolygon = CityPort._deck(objPier)
	return objPier


## Whether the shore runs straight enough along a deck: it must run in under the park all along, and no land over it.
func _has_shore(objData: CityCellData, objWay: CityShoreWays.WayOut, objPier: CityCellData.Pier) -> bool:
	var fltHalf: float = objPier.fltWidth * 0.5 + 1.0
	for intI: int in range(0, objData.pckShore.size() - 1, 2):
		for fltShare: float in [0.0, 0.5, 1.0]:
			var vc2F: Vector2 = objWay.to_frame(objData.pckShore[intI].lerp(objData.pckShore[intI + 1], fltShare))
			if absf(vc2F.x) < fltHalf and vc2F.y > -FLT_INLAND * 2.5 and (vc2F.y < -FLT_INLAND + 1.0 or vc2F.y > 2.5):
				return false
	return true


## Whether all of the deck is inside the district and over water, with no beach there.
func _has_water(objData: CityCellData, objPier: CityCellData.Pier) -> bool:
	var pckInside: PackedVector2Array = CityGeom.inset_convex(objData.pckPolygon, CityPort.FLT_BORDER_MARGIN)
	if pckInside.size() < 3 or CityBeach.touches(objData, objPier.pckPolygon):
		return false
	for vc2Corner: Vector2 in objPier.pckPolygon:
		if not CityGeom.contains_convex(pckInside, vc2Corner):
			return false
	var vc2Side: Vector2 = Vector2(-objPier.vc2Dir.y, objPier.vc2Dir.x)
	var fltS: float = FLT_INLAND + 6.0
	# And on where the boat lies, with room beside it.
	while fltS < objPier.fltLength + FLT_BERTH * 2.0 + 20.0:
		for fltO: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
			var vc2P: Vector2 = objPier.vc2Root + objPier.vc2Dir * fltS + vc2Side * ((maxf(objPier.fltWidth, 30.0) + 4.0) * fltO)
			if not objLayout.objRegion.is_water(objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y):
				return false
		fltS += 8.0
	return true


# ---------------------------------------------------------------- over the water

## The middle of the boats' way from berth to berth, a point every few metres, or empty if there is none.
func _path(objPort: Landing, objDock: Landing) -> PackedVector2Array:
	var vc2From: Vector2 = objPort.berth()
	var vc2To: Vector2 = objDock.berth()
	var vc2Off: Vector2 = vc2From + objPort.vc2Out * FLT_STRAIGHT
	var vc2On: Vector2 = vc2To + objDock.vc2Out * FLT_STRAIGHT
	var rctBox: Rect2 = Rect2(vc2Off, Vector2.ZERO).expand(vc2On).grow(FLT_GRID_ROOM)
	var vc2iSize: Vector2i = Vector2i((rctBox.size / FLT_GRID).ceil())
	var objGrid: AStarGrid2D = AStarGrid2D.new()
	objGrid.region = Rect2i(Vector2i.ZERO, vc2iSize)
	objGrid.cell_size = Vector2.ONE * FLT_GRID
	objGrid.offset = rctBox.position
	objGrid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	objGrid.update()
	var arrDry: Array[Vector2i] = []
	for intZ: int in range(vc2iSize.y):
		for intX: int in range(vc2iSize.x):
			var vc2P: Vector2 = objGrid.get_point_position(Vector2i(intX, intZ))
			if not objLayout.objRegion.is_water(vc2P.x, vc2P.y):
				arrDry.append(Vector2i(intX, intZ))
	# Right by the land is no way, a little further off is a poor one.
	for vc2iDry: Vector2i in arrDry:
		for intDz: int in range(-2, 3):
			for intDx: int in range(-2, 3):
				var vc2iNear: Vector2i = vc2iDry + Vector2i(intDx, intDz)
				if objGrid.is_in_boundsv(vc2iNear):
					objGrid.set_point_weight_scale(vc2iNear, 3.0)
	for vc2iDry: Vector2i in arrDry:
		objGrid.set_point_solid(vc2iDry)
	var arrBars: Array[PackedVector2Array] = _bars(rctBox)
	for pckBar: PackedVector2Array in arrBars:
		for intI: int in range(ceili(pckBar[0].distance_to(pckBar[1]) / 30.0) + 1):
			var vc2P: Vector2 = pckBar[0].move_toward(pckBar[1], float(intI) * 30.0)
			var vc2iAt: Vector2i = Vector2i(((vc2P - rctBox.position) / FLT_GRID).round())
			if objGrid.is_in_boundsv(vc2iAt):
				objGrid.set_point_solid(vc2iAt)
	var vc2iOff: Vector2i = Vector2i(((vc2Off - rctBox.position) / FLT_GRID).round())
	var vc2iOn: Vector2i = Vector2i(((vc2On - rctBox.position) / FLT_GRID).round())
	if objGrid.is_point_solid(vc2iOff) or objGrid.is_point_solid(vc2iOn):
		return PackedVector2Array()
	var pckWay: PackedVector2Array = objGrid.get_point_path(vc2iOff, vc2iOn)
	if pckWay.size() < 2:
		return PackedVector2Array()
	pckWay[0] = vc2Off
	pckWay[pckWay.size() - 1] = vc2On
	pckWay.insert(0, vc2From)
	pckWay.append(vc2To)
	var pckOut: PackedVector2Array = _smooth(pckWay)
	return pckOut if _is_open(pckOut, arrBars) else PackedVector2Array()


## The bridges and highways over the water in a box, as lines.
func _bars(rctBox: Rect2) -> Array[PackedVector2Array]:
	var arrOut: Array[PackedVector2Array] = []
	var vc2Last: Vector2 = Vector2.INF
	for vc2P: Vector2 in _highway_points(rctBox):
		if vc2P.distance_to(vc2Last) < 60.0:
			arrOut.append(PackedVector2Array([vc2Last, vc2P]))
		vc2Last = vc2P
	for intZ: int in range(floori(rctBox.position.y / objLayout.fltCell), floori(rctBox.end.y / objLayout.fltCell) + 1):
		for intX: int in range(floori(rctBox.position.x / objLayout.fltCell), floori(rctBox.end.x / objLayout.fltCell) + 1):
			var objData: CityCellData = CityCellData.new()
			objData.vc2iCell = Vector2i(intX, intZ)
			objData.fltOriginX = float(intX) * objLayout.fltCell
			objData.fltOriginZ = float(intZ) * objLayout.fltCell
			var arrVor: Array = objLayout.voronoi(objData.vc2iCell)
			objData.pckPolygon = arrVor[0]
			objData.arrNeighbours = arrVor[1]
			objData.bolBuilt = objLayout.cell_builds(objData.vc2iCell)
			for objRoad: CityCellData.Road in objLayout.bridges_near(objData, 1.0, true):
				if objRoad.intDeck != CityCellData.Deck.GROUND:
					var vc2Shift: Vector2 = Vector2(objData.fltOriginX, objData.fltOriginZ)
					arrOut.append(PackedVector2Array([objRoad.vc2A + vc2Shift, objRoad.vc2B + vc2Shift]))
	return arrOut


## The same way in even steps with its corners rounded off; both ends stay straight.
static func _smooth(pckWay: PackedVector2Array) -> PackedVector2Array:
	var pckOut: PackedVector2Array = _even(pckWay)
	var intEnds: int = floori(FLT_STRAIGHT * 0.6 / FLT_PATH_STEP)
	for intRound: int in range(400):
		var pckNext: PackedVector2Array = pckOut.duplicate()
		for intI: int in range(intEnds, pckOut.size() - intEnds):
			pckNext[intI] = pckOut[intI] * 0.5 + (pckOut[intI - 1] + pckOut[intI + 1]) * 0.25
		pckOut = pckNext
	return _even(pckOut)


static func _even(pckWay: PackedVector2Array) -> PackedVector2Array:
	var fltAll: float = 0.0
	for intI: int in range(1, pckWay.size()):
		fltAll += pckWay[intI - 1].distance_to(pckWay[intI])
	var intParts: int = maxi(ceili(fltAll / FLT_PATH_STEP), 1)
	var pckOut: PackedVector2Array = PackedVector2Array([pckWay[0]])
	var intAt: int = 1
	var fltDone: float = 0.0
	for intK: int in range(1, intParts):
		var fltWant: float = fltAll * float(intK) / float(intParts)
		while intAt < pckWay.size() - 1 and fltDone + pckWay[intAt - 1].distance_to(pckWay[intAt]) < fltWant:
			fltDone += pckWay[intAt - 1].distance_to(pckWay[intAt])
			intAt += 1
		pckOut.append(pckWay[intAt - 1].move_toward(pckWay[intAt], fltWant - fltDone))
	pckOut.append(pckWay[pckWay.size() - 1])
	return pckOut


## One way's own side of it: to the right, but for the ends.
static func _lane(pckPath: PackedVector2Array) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	var fltAll: float = float(pckPath.size() - 1) * FLT_PATH_STEP
	for intI: int in range(pckPath.size()):
		var vc2Way: Vector2 = (pckPath[mini(intI + 1, pckPath.size() - 1)] - pckPath[maxi(intI - 1, 0)]).normalized()
		var fltOff: float = minf(float(intI) * FLT_PATH_STEP, fltAll - float(intI) * FLT_PATH_STEP)
		pckOut.append(pckPath[intI] + Vector2(-vc2Way.y, vc2Way.x) * FLT_LANE * smoothstep(FLT_STRAIGHT * 0.5, FLT_STRAIGHT * 0.5 + 200.0, fltOff))
	return pckOut


## Whether the whole way is over open water, clear of the land, the bridges and the highways.
func _is_open(pckPath: PackedVector2Array, arrBars: Array[PackedVector2Array]) -> bool:
	var fltAll: float = float(pckPath.size() - 1) * FLT_PATH_STEP
	for intI: int in range(0, pckPath.size(), 2):
		var fltOff: float = minf(float(intI) * FLT_PATH_STEP, fltAll - float(intI) * FLT_PATH_STEP)
		var fltRoom: float = lerpf(14.0, FLT_OFF_LAND, clampf(fltOff / 150.0, 0.0, 1.0))
		for intK: int in range(8):
			var vc2P: Vector2 = pckPath[intI] + Vector2.from_angle(TAU * float(intK) / 8.0) * fltRoom
			if not objLayout.objRegion.is_water(vc2P.x, vc2P.y):
				return false
		for pckBar: PackedVector2Array in arrBars:
			if CityGeom.closest_on_segment(pckPath[intI], pckBar[0], pckBar[1]).distance_to(pckPath[intI]) < FLT_OFF_LAND + 25.0:
				return false
	return true
