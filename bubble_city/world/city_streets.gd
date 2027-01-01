class_name CityStreets
extends RefCounted
## Roads in 3D (DESIGN.md 3.3, 3.7, M2): turns one cell's layout into the road, pavement,
## marking, signal, shore and bridge meshes that replace the M1 blockout's ribbons, plus the
## triangles for its collision. Runs on a worker thread: it only fills CityMeshBuilder
## arrays (CityMeshBuilder); CityChunk makes the meshes.
##
## How the pieces fit with no gaps and no overlaps:
## - The carriageway is one flat sheet over the district's land at height 0 (the whole
##   outline, or the shore tracer's land pieces), so junctions of any shape, chamfered
##   corners and the waterfront road are simply where no block stands. Neighbouring districts'
##   outlines meet exactly, so their sheets do too (a strip just under each border covers
##   any hairline left between them).
## - Blocks are raised slabs (the pavement) with kerbs, their corners rounded, split by their
##   alleys (alleys are down at road level, with no pavement).
## - Markings are painted 4 cm over the road along each road this cell draws, broken where
##   other roads cross, with stop lines, give-way lines and zebra crossings at junctions, and
##   signal heads at traffic lights. Border roads are painted by the cell that draws them,
##   which also knows where the other district's streets meet them (CityCellData.arrVirtualRoads).
## - On the shore (Jyve, 2026-12-19) a park band with a footpath and parapet runs along the
##   seawall; roads that reach the water end at it, except where a bridge lands. Blocks stand
##   just behind it, and anything partly in the water is drawn on the land only.
## - Traffic keeps to the right (the template city is Seattle), or to the left where
##   CitySettings.bolDriveOnLeft is on.

const Y_MARK: float = 0.04
const Y_OUTER: float = 0.03
const Y_DECK: float = 0.05
## The kerb (CityBlockout.Y_SLAB, where the lots stand).
const Y_KERB: float = 0.15

const COL_ASPHALT: Color = Color(0.075, 0.075, 0.085, 0.0)
const COL_PAVEMENT: Color = Color(0.33, 0.33, 0.34, 0.0)
const COL_KERB: Color = Color(0.52, 0.52, 0.5, 0.02)
const COL_WHITE: Color = Color(0.85, 0.85, 0.82, 0.18)
const COL_YELLOW: Color = Color(0.95, 0.72, 0.15, 0.22)
const COL_GRASS: Color = Color(0.1, 0.22, 0.1, 0.02)
const COL_SEAWALL: Color = Color(0.26, 0.26, 0.28, 0.0)
const COL_STONE: Color = Color(0.45, 0.44, 0.42, 0.02)
const COL_POLE: Color = Color(0.12, 0.12, 0.13, 0.0)
const COL_HEAD: Color = Color(0.04, 0.04, 0.04, 0.0)
const COL_STEEL: Color = Color(0.24, 0.26, 0.3, 0.02)
const COL_RAIL: Color = Color(0.5, 0.52, 0.55, 0.08)
const COL_PONTOON: Color = Color(0.2, 0.2, 0.2, 0.0)
const COL_WATER: Color = Color(0.03, 0.1, 0.22, 0.25)
const COL_POI: Color = Color(0.2, 0.95, 1.0, 3.0)
## Signal lamps, lit: red, amber, green (TrafficLights.Lamp; the shader darkens the others).
const COL_LAMPS_ON: Array[Color] = [Color(1.0, 0.08, 0.04, 4.0), Color(1.0, 0.6, 0.05, 4.0), Color(0.1, 1.0, 0.45, 4.0)]

## Roads crossing at less than this (the sine of the angle, 0.5 = 30 degrees) run alongside
## or merge rather than cross.
const FLT_SHALLOW: float = 0.5
## A stretch between two junctions shorter than this is part of the junction (unpainted).
const FLT_MIN_STRETCH: float = 15.0
## Zebra crossings need at least this much road between junctions.
const FLT_ZEBRA_ROOM: float = 25.0
## Road class (CityCellData.RoadClass order) to rank: who gives way to whom.
const INT_CLASS_RANK: Array[int] = [2, 3, 1, 0]
## The shore park stands this high (a little over the pavements, so it never fights them).
const Y_PARK: float = 0.17
## Shore districts: the paving on the grass (roads, junctions, car parks), level with the
## road sheet of the other districts.
const Y_PAVE: float = 0.0
## Shore districts: the grass lies this far under the paving. A centimetre was not enough:
## far from the camera the depth buffer could not tell them apart and the grass showed
## through the roads as green patches. The water is 1.5 m down, so there is room.
const Y_GRASS: float = -0.08
## The sealing strip under each district's border (_seal_borders): how far under the road
## sheet it lies (below the shore districts' grass too), how far it reaches each side of the
## border, and the length of the pieces it is cut into so it follows the hills closely, metres.
const Y_SEAL: float = -0.12
const FLT_SEAL_HALF: float = 0.5
const FLT_SEAL_PIECE: float = 4.0
## The seawall face stands this far out from the park's edge, so it never shares a plane
## with the park slab's own side.
const FLT_WALL_OUT: float = 0.03
## Car park bays: width and depth, metres.
const FLT_BAY_WIDTH: float = 2.6
const FLT_BAY_DEPTH: float = 5.0
## The footpath along the top of the seawall, metres.
const FLT_FOOTPATH: float = 3.0
## No shore park, footpath or parapet this close to where a bridge lands, metres.
const FLT_BRIDGE_CLEAR: float = 22.0
## How far into a road a block corner is rounded (the kerb radius), metres.
const FLT_KERB_RADIUS: float = 2.5
## The raised median down the middle of a diagonal avenue, metres.
const FLT_MEDIAN: float = 2.0
## An avenue's median stops this much further back from a highway's frontage road, so cars can
## turn in and out across its end, metres.
const FLT_MEDIAN_CLEAR: float = 14.0
## Roundabouts: the island's edge and the dashed line between the ring's two lanes, as shares of the ring's
## radius. The traffic drives down the middles of the lanes these leave (TrafficGraph).
const FLT_ISLAND: float = 0.42
const FLT_RING_LINE: float = 0.71


## A stretch of a road where its markings stop (another road crosses, or a roundabout), and
## what traffic meets at each end of it.
class Gap:
	extends RefCounted
	var fltFrom: float = 0.0
	var fltTo: float = 0.0
	## The junction met at fltFrom (coming from smaller distances) and at fltTo (coming back).
	var intTypeFrom: int = 0
	var intTypeTo: int = 0
	## True if this road gives way there.
	var bolMinorFrom: bool = false
	var bolMinorTo: bool = false


## A built cell: the road sheet, water, pavements, markings, signals, roundabout islands,
## shore, bridges and collision.
static func build(objData: CityCellData, dicB: Dictionary[String, CityMeshBuilder]) -> void:
	var objCol: CityMeshBuilder = dicB["collision"]
	_land(objData, dicB["roads"], dicB["water"], dicB["slabs"], objCol)
	_seal_borders(objData, dicB["roads"])
	_blocks(objData, dicB["slabs"], objCol)
	_islands(objData, dicB["slabs"], dicB["markings"], objCol)
	for pckIsland: PackedVector2Array in objData.arrIslands:
		for pckPart: PackedVector2Array in CityHighwayStreets.subtract(pckIsland, objData.arrCorridors):
			_slab(objData, rounded(pckPart, 1.2), false, COL_GRASS, dicB["slabs"], objCol)
	for intI: int in range(objData.arrVerges.size()):
		_slab(objData, objData.arrVerges[intI], objData.bolShore, COL_GRASS if objData.pckVergeGrass[intI] == 1 else COL_PAVEMENT, dicB["slabs"], objCol)
	_markings(objData, dicB["markings"], dicB["slabs"], dicB["street"], objCol)
	if objData.bolShore:
		_parking_bays(objData, dicB["markings"])
		_shore(objData, dicB["slabs"], dicB["street"], objCol)
	build_bridges(objData, dicB)
	if objData.strPoi != "":
		dicB["street"].prism(CityGeom.circle(objData.vc2Site, 3.0, 6), 0.0, 120.0, COL_POI, COL_POI, false, 0.0)


## Only the bridges (also for cells with no city that a bridge crosses).
static func build_bridges(objData: CityCellData, dicB: Dictionary[String, CityMeshBuilder]) -> void:
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intDeck != CityCellData.Deck.GROUND:
			_bridge(objData, objRoad, dicB["roads"], dicB["markings"], dicB["street"], dicB["collision"])


# ---------------------------------------------------------------- road sheet and water

static func _land(objData: CityCellData, objRoads: CityMeshBuilder, objWater: CityMeshBuilder, objSlabs: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	if objData.bolShore:
		# Shore districts: the land is grass, paved only where the roads, junctions and car
		# parks are (so what's left over by the water is lawn, not ragged open asphalt).
		# Every layer has holes where a subway or drain entrance's stair comes up (CitySewer.carve),
		# the water too, or the stair would run into the sea's surface.
		for pckPiece0: PackedVector2Array in objData.arrLandPieces:
			for pckPiece: PackedVector2Array in CitySewer.carve(objData, [pckPiece0] as Array[PackedVector2Array]):
				objSlabs.flat(pckPiece, Y_GRASS, COL_GRASS)
				objCol.flat(pckPiece, 0.0, COL_GRASS)
		for pckPave: PackedVector2Array in _shore_paving(objData):
			for pckDry0: PackedVector2Array in on_land(objData, pckPave):
				for pckDry: PackedVector2Array in CitySewer.carve(objData, [pckDry0] as Array[PackedVector2Array]):
					objRoads.flat(pckDry, Y_PAVE, COL_ASPHALT)
		# The park band along the water: roads that reach the shore end at its kerb.
		for pckPark0: PackedVector2Array in objData.arrParkPieces:
			for pckPiece: PackedVector2Array in CitySewer.carve(objData, [pckPark0] as Array[PackedVector2Array]):
				objSlabs.prism(pckPiece, 0.0, Y_PARK, COL_KERB, COL_GRASS, false, 0.0)
				objCol.prism(pckPiece, 0.0, Y_PARK, COL_KERB, COL_KERB, false, 0.0)
		# The water under the whole district; the land sheet and seawall cover it on land.
		for pckWater: PackedVector2Array in CitySewer.carve(objData, [objData.pckPolygon] as Array[PackedVector2Array]):
			objWater.flat(pckWater, objData.fltWaterLevel, COL_WATER)
	else:
		# The sheet has holes where a trench entrance to the drains is cut (CitySewer).
		for pckSheet: PackedVector2Array in CitySewer.carve(objData, [objData.pckPolygon] as Array[PackedVector2Array]):
			objRoads.flat(pckSheet, 0.0, COL_ASPHALT)
			objCol.flat(pckSheet, 0.0, COL_ASPHALT)
	# The far half of border roads whose other district has no city.
	for objRoad: CityCellData.Road in objData.arrRoads:
		if not objRoad.bolOuterHalf or objRoad.intDeck != CityCellData.Deck.GROUND:
			continue
		var vc2D: Vector2 = objRoad.direction()
		var vc2Out: Vector2 = Vector2(vc2D.y, -vc2D.x) * (objRoad.fltWidth * 0.5)
		var pckHalf: PackedVector2Array = PackedVector2Array([objRoad.vc2A, objRoad.vc2B, objRoad.vc2B + vc2Out, objRoad.vc2A + vc2Out])
		objRoads.flat(pckHalf, Y_OUTER, COL_ASPHALT)
		objCol.flat(pckHalf, Y_OUTER, COL_ASPHALT)


## Two neighbouring districts build their road sheets separately, and a hairline can open
## between them where the border road runs (Jyve, 2026-12-23). A narrow strip of asphalt
## lies just under each border, reaching both ways, so a gap shows road instead of sky or
## grid. It is only seen, never driven on: it is not part of the collision.
static func _seal_borders(objData: CityCellData, objRoads: CityMeshBuilder) -> void:
	var intCount: int = objData.pckPolygon.size()
	for intI: int in range(intCount):
		var vc2A: Vector2 = objData.pckPolygon[intI]
		var vc2B: Vector2 = objData.pckPolygon[(intI + 1) % intCount]
		var fltLen: float = vc2A.distance_to(vc2B)
		if fltLen < 0.01:
			continue
		var vc2D: Vector2 = (vc2B - vc2A) / fltLen
		var vc2Side: Vector2 = Vector2(vc2D.y, -vc2D.x) * FLT_SEAL_HALF
		var intPieces: int = ceili(fltLen / FLT_SEAL_PIECE)
		for intK: int in range(intPieces):
			var vc2P0: Vector2 = vc2A.lerp(vc2B, float(intK) / float(intPieces))
			var vc2P1: Vector2 = vc2A.lerp(vc2B, float(intK + 1) / float(intPieces))
			# No strip hanging over the water by the shore.
			if objData.bolShore and _near_wet(objData, (vc2P0 + vc2P1) * 0.5, vc2Side):
				continue
			# The strips of two edges run past their corner, so no notch is left there.
			if intK == 0:
				vc2P0 -= vc2D * FLT_SEAL_HALF
			if intK == intPieces - 1:
				vc2P1 += vc2D * FLT_SEAL_HALF
			var pckPiece: PackedVector2Array = PackedVector2Array([vc2P0 - vc2Side, vc2P1 - vc2Side, vc2P1 + vc2Side, vc2P0 + vc2Side])
			# Entrance stairs stay open (CitySewer.carve).
			for pckPart: PackedVector2Array in CitySewer.carve(objData, [pckPiece] as Array[PackedVector2Array]):
				objRoads.flat(pckPart, Y_SEAL, COL_ASPHALT)


## True if there is water at local vc2At or a few metres to either side of it.
static func _near_wet(objData: CityCellData, vc2At: Vector2, vc2Side: Vector2) -> bool:
	if CityGen.objLayout == null:
		return false
	for fltReach: float in [-6.0, 0.0, 6.0]:
		var vc2P: Vector2 = vc2At + vc2Side * fltReach
		if CityGen.objLayout.objRegion.is_water(objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y):
			return true
	return false


## Shore districts' paving (convex shapes, before clipping to the land): each ground road's
## ribbon (border roads only their own half; ends run on half a width into the junction
## unless they are dead ends), a disc at each junction to fill the corners, and the car parks.
static func _shore_paving(objData: CityCellData) -> Array[PackedVector2Array]:
	var arrOut: Array[PackedVector2Array] = []
	# A border road is drawn by the lower-numbered district only as its own half; this
	# district's half of the ones the neighbour draws are the virtual roads on its outline.
	var arrPaved: Array[CityCellData.Road] = objData.arrRoads.duplicate()
	for objVirtual: CityCellData.Road in objData.arrVirtualRoads:
		if objVirtual.intBorderEdge >= 0:
			arrPaved.append(objVirtual)
	for objRoad: CityCellData.Road in arrPaved:
		if objRoad.intDeck != CityCellData.Deck.GROUND:
			continue
		var fltLen: float = objRoad.length()
		if fltLen < 0.01:
			continue
		var vc2D: Vector2 = objRoad.direction()
		var fltHalf: float = objRoad.fltWidth * 0.5
		var vc2A: Vector2 = objRoad.vc2A - vc2D * (0.0 if objRoad.bolDeadA else fltHalf)
		var vc2B: Vector2 = objRoad.vc2B + vc2D * (0.0 if objRoad.bolDeadB else fltHalf)
		# CityGeom's outward side of the line (the far district's side for a border road).
		var vc2Out: Vector2 = Vector2(vc2D.y, -vc2D.x)
		var fltFar: float = fltHalf
		if objRoad.intBorderEdge >= 0 and not objRoad.bolOuterHalf:
			fltFar = 0.0
		arrOut.append(CityGeom.positive(PackedVector2Array([vc2A - vc2Out * fltHalf, vc2B - vc2Out * fltHalf,
			vc2B + vc2Out * fltFar, vc2A + vc2Out * fltFar])))
	var arrJunctions: Array[CityCellData.Junction] = objData.arrJunctions.duplicate()
	arrJunctions.append_array(objData.arrNearJunctions)
	for objJunction: CityCellData.Junction in arrJunctions:
		var fltR: float = maxf(objJunction.fltRadius, 0.0)
		for objRoad: CityCellData.Road in objData.arrRoads:
			if CityGeom.closest_on_segment(objJunction.vc2Position, objRoad.vc2A, objRoad.vc2B).distance_to(objJunction.vc2Position) <= objRoad.fltWidth * 0.5:
				# Out to the block corners (half the width each way) and their rounding.
				fltR = maxf(fltR, objRoad.fltWidth * 0.75 + FLT_KERB_RADIUS)
		if fltR > objJunction.fltRadius:
			arrOut.append(CityGeom.circle(objJunction.vc2Position, fltR, 16))
	for objPark: CityCellData.Parking in objData.arrParking:
		arrOut.append(objPark.pckPolygon)
	return arrOut


# ---------------------------------------------------------------- blocks and islands

## Each block's pavement: a slab with kerbs, its corners rounded, split by its alley.
static func _blocks(objData: CityCellData, objSlabs: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var arrAlleys: Array[CityCellData.Road] = []
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intClass == CityCellData.RoadClass.ALLEY:
			arrAlleys.append(objRoad)
	var colPavement: Color = COL_PAVEMENT.lerp(objData.colTint, 0.15)
	colPavement.a = 0.0
	for objBlock: CityCellData.Block in objData.arrBlocks:
		var arrParts: Array[PackedVector2Array] = [objBlock.pckPolygon]
		for objAlley: CityCellData.Road in arrAlleys:
			if not CityGeom.contains_convex(objBlock.pckPolygon, (objAlley.vc2A + objAlley.vc2B) * 0.5):
				continue
			var vc2D: Vector2 = objAlley.direction()
			var vc2N: Vector2 = Vector2(vc2D.y, -vc2D.x)
			var fltC: float = vc2N.dot(objAlley.vc2A)
			var fltHalf: float = objAlley.fltWidth * 0.5
			var arrSplit: Array[PackedVector2Array] = []
			for pckPart: PackedVector2Array in arrParts:
				var pckOne: PackedVector2Array = CityGeom.clip_half_plane(pckPart, vc2N, fltC - fltHalf)
				var pckTwo: PackedVector2Array = CityGeom.clip_half_plane(pckPart, -vc2N, -(fltC + fltHalf))
				if pckOne.size() >= 3:
					arrSplit.append(pckOne)
				if pckTwo.size() >= 3:
					arrSplit.append(pckTwo)
			arrParts = arrSplit
		for pckPart: PackedVector2Array in arrParts:
			# Cut back to the highways' frontage roads where they take part of the block.
			for pckLeft: PackedVector2Array in CityHighwayStreets.subtract(pckPart, objData.arrCorridors):
				_slab(objData, rounded(pckLeft, FLT_KERB_RADIUS), objBlock.bolWet and objData.bolShore, colPavement, objSlabs, objCol)


## A kerbed slab of any shape (bolClip: only its parts on land).
static func _slab(objData: CityCellData, pckPoly: PackedVector2Array, bolClip: bool, colTop: Color, objSlabs: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var arrConvex: Array[PackedVector2Array] = [pckPoly]
	if not is_convex(pckPoly):
		arrConvex = Geometry2D.decompose_polygon_in_convex(pckPoly)
		if arrConvex.is_empty():
			var pckTris: PackedInt32Array = Geometry2D.triangulate_polygon(pckPoly)
			for intI: int in range(0, pckTris.size() - 2, 3):
				arrConvex.append(PackedVector2Array([pckPoly[pckTris[intI]], pckPoly[pckTris[intI + 1]], pckPoly[pckTris[intI + 2]]]))
	for pckConvex: PackedVector2Array in arrConvex:
		var arrDry: Array[PackedVector2Array] = [pckConvex]
		if bolClip:
			arrDry = on_land(objData, pckConvex)
		for pckDry: PackedVector2Array in arrDry:
			# Holes where a trench entrance to the drains is cut.
			for pckCut: PackedVector2Array in CitySewer.carve(objData, [pckDry] as Array[PackedVector2Array]):
				objSlabs.prism(pckCut, 0.0, Y_KERB, COL_KERB, colTop, false, 0.0)
				objCol.prism(pckCut, 0.0, Y_KERB, COL_KERB, COL_KERB, false, 0.0)


static func is_convex(pckPoly: PackedVector2Array) -> bool:
	var pckP: PackedVector2Array = CityGeom.positive(pckPoly)
	var intCount: int = pckP.size()
	for intI: int in range(intCount):
		var vc2E: Vector2 = pckP[(intI + 1) % intCount] - pckP[intI]
		var vc2F: Vector2 = pckP[(intI + 2) % intCount] - pckP[(intI + 1) % intCount]
		if vc2E.cross(vc2F) < -0.001 * vc2E.length() * vc2F.length():
			return false
	return true


## A polygon with each corner rounded off fltRadius metres into its edges (less on
## short edges); nearly straight corners are left as they are.
static func rounded(pckPoly: PackedVector2Array, fltRadius: float) -> PackedVector2Array:
	var pckP: PackedVector2Array = CityGeom.positive(pckPoly)
	var intCount: int = pckP.size()
	var pckOut: PackedVector2Array = PackedVector2Array()
	for intI: int in range(intCount):
		var vc2V: Vector2 = pckP[intI]
		var vc2Prev: Vector2 = pckP[(intI + intCount - 1) % intCount]
		var vc2Next: Vector2 = pckP[(intI + 1) % intCount]
		var fltLp: float = vc2V.distance_to(vc2Prev)
		var fltLn: float = vc2V.distance_to(vc2Next)
		if fltLp < 0.01 or fltLn < 0.01:
			continue
		var vc2Dp: Vector2 = (vc2Prev - vc2V) / fltLp
		var vc2Dn: Vector2 = (vc2Next - vc2V) / fltLn
		var fltT: float = minf(fltRadius, 0.3 * minf(fltLp, fltLn))
		if vc2Dp.dot(vc2Dn) < -0.985 or fltT < 0.3:
			pckOut.append(vc2V)
			continue
		var vc2From: Vector2 = vc2V + vc2Dp * fltT
		var vc2To: Vector2 = vc2V + vc2Dn * fltT
		for intK: int in range(5):
			var fltU: float = float(intK) / 4.0
			pckOut.append(vc2From * (1.0 - fltU) * (1.0 - fltU) + vc2V * 2.0 * (1.0 - fltU) * fltU + vc2To * fltU * fltU)
	return pckOut


## Roundabouts this cell records: a grass island with a kerb, and the ring's lane line.
static func _islands(objData: CityCellData, objSlabs: CityMeshBuilder, objMarks: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	for objJunction: CityCellData.Junction in objData.arrJunctions:
		if objJunction.intType != CityCellData.JunctionType.ROUNDABOUT or objJunction.fltRadius <= 0.0:
			continue
		var pckIsland: PackedVector2Array = CityGeom.circle(objJunction.vc2Position, objJunction.fltRadius * FLT_ISLAND, 24)
		objSlabs.prism(pckIsland, 0.0, 0.25, COL_KERB, COL_GRASS, false, 0.0)
		objCol.prism(pckIsland, 0.0, 0.25, COL_KERB, COL_KERB, false, 0.0)
		_dashed_ring(objMarks, objJunction.vc2Position, objJunction.fltRadius * FLT_RING_LINE, COL_WHITE)


static func _dashed_ring(objMarks: CityMeshBuilder, vc2C: Vector2, fltR: float, colIn: Color) -> void:
	var intCount: int = maxi(12, int(TAU * fltR / 4.0))
	for intK: int in range(0, intCount, 2):
		var fltA0: float = TAU * float(intK) / float(intCount)
		var fltA1: float = TAU * (float(intK) + 0.8) / float(intCount)
		var vc2U0: Vector2 = Vector2(cos(fltA0), sin(fltA0))
		var vc2U1: Vector2 = Vector2(cos(fltA1), sin(fltA1))
		objMarks.quad_out(_v3(vc2C + vc2U0 * (fltR - 0.07), Y_MARK), _v3(vc2C + vc2U1 * (fltR - 0.07), Y_MARK),
			_v3(vc2C + vc2U1 * (fltR + 0.07), Y_MARK), _v3(vc2C + vc2U0 * (fltR + 0.07), Y_MARK), Vector3.UP, colIn)


# ---------------------------------------------------------------- markings and signals

static func _markings(objData: CityCellData, objMarks: CityMeshBuilder, objSlabs: CityMeshBuilder, objStreet: CityMeshBuilder,
		objCol: CityMeshBuilder) -> void:
	var arrCrossers: Array[CityCellData.Road] = []
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intDeck == CityCellData.Deck.GROUND and objRoad.intClass != CityCellData.RoadClass.ALLEY:
			arrCrossers.append(objRoad)
	for objRoad: CityCellData.Road in objData.arrVirtualRoads:
		arrCrossers.append(objRoad)
	var arrCircles: Array[Vector3] = []
	for objJunction: CityCellData.Junction in objData.arrNearJunctions:
		if objJunction.intType == CityCellData.JunctionType.ROUNDABOUT and objJunction.fltRadius > 0.0:
			arrCircles.append(Vector3(objJunction.vc2Position.x, objJunction.vc2Position.y, objJunction.fltRadius))
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intDeck != CityCellData.Deck.GROUND or objRoad.intClass == CityCellData.RoadClass.ALLEY:
			continue
		_mark_road(objData, objRoad, arrCrossers, arrCircles, objMarks, objSlabs, objStreet, objCol)


## One road's markings, broken at its junctions, with what each approach needs.
static func _mark_road(objData: CityCellData, objRoad: CityCellData.Road, arrCrossers: Array[CityCellData.Road], arrCircles: Array[Vector3],
		objMarks: CityMeshBuilder, objSlabs: CityMeshBuilder, objStreet: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltLen: float = objRoad.length()
	if fltLen < 2.0:
		return
	var vc2D: Vector2 = objRoad.direction()
	var vc2R: Vector2 = Vector2(-vc2D.y, vc2D.x)
	var arrGaps: Array[Gap] = []
	for objQ: CityCellData.Road in arrCrossers:
		if objQ == objRoad or (objQ.intRoadId == objRoad.intRoadId and objQ.intClass == objRoad.intClass):
			continue
		var vc2Q: Vector2 = objQ.direction()
		var fltSin: float = absf(vc2D.cross(vc2Q))
		if fltSin < FLT_SHALLOW:
			# Running alongside or merging at a shallow angle: where this road runs inside the
			# bigger one, only the bigger one is painted, and this one gives way as it joins.
			if _outranks(objQ, objRoad):
				var vc2Inside: Vector2 = _inside_stretch(objRoad, objQ)
				if vc2Inside.y > vc2Inside.x:
					if objQ.bolCurved and objRoad.intClass == CityCellData.RoadClass.DIAGONAL:
						vc2Inside += Vector2(-FLT_MEDIAN_CLEAR, FLT_MEDIAN_CLEAR)
					arrGaps.append(_gap(vc2Inside.x, vc2Inside.y, CityCellData.JunctionType.GIVE_WAY, true))
			continue
		var fltOver: float = 16.0 if objRoad.bolCurved else (2.5 if objQ.bolCurved else 0.5)
		var varCross: Variant = CityGeom.segment_cross(objRoad.vc2A - vc2D * fltOver, objRoad.vc2B + vc2D * fltOver, objQ.vc2A - vc2Q * 0.5, objQ.vc2B + vc2Q * 0.5)
		if varCross == null:
			continue
		var vc2X: Vector2 = varCross
		var fltS: float = (vc2X - objRoad.vc2A).dot(vc2D)
		var fltHalf: float = objQ.fltWidth * 0.5 / fltSin + objRoad.fltWidth * 0.5 * absf(vc2D.dot(vc2Q)) / fltSin + 1.0
		if objQ.bolCurved and objRoad.intClass == CityCellData.RoadClass.DIAGONAL:
			fltHalf += FLT_MEDIAN_CLEAR
		var intType: int = _junction_type_at(objData, vc2X)
		arrGaps.append(_gap(fltS - fltHalf, fltS + fltHalf, intType, _outranks(objQ, objRoad)))
	for vc3Circle: Vector3 in arrCircles:
		var vc2C: Vector2 = Vector2(vc3Circle.x, vc3Circle.y)
		var fltRing: float = vc3Circle.z + 1.0
		var fltPerp: float = absf(vc2R.dot(vc2C - objRoad.vc2A))
		if fltPerp >= fltRing:
			continue
		var fltSc: float = (vc2C - objRoad.vc2A).dot(vc2D)
		var fltChord: float = sqrt(fltRing * fltRing - fltPerp * fltPerp)
		arrGaps.append(_gap(fltSc - fltChord, fltSc + fltChord, CityCellData.JunctionType.ROUNDABOUT, true))
	# Merge overlapping gaps, keeping what is met at each outer end.
	arrGaps.sort_custom(func(objX: Gap, objY: Gap) -> bool: return objX.fltFrom < objY.fltFrom)
	var arrMerged: Array[Gap] = []
	for objGap: Gap in arrGaps:
		if objGap.fltTo < 0.0 or objGap.fltFrom > fltLen:
			continue
		if not arrMerged.is_empty() and objGap.fltFrom <= arrMerged[-1].fltTo:
			var objLast: Gap = arrMerged[-1]
			if objGap.fltTo > objLast.fltTo:
				objLast.fltTo = objGap.fltTo
				objLast.intTypeTo = objGap.intTypeTo
				objLast.bolMinorTo = objGap.bolMinorTo
			continue
		arrMerged.append(objGap)
	# Paint between the gaps.
	var fltCursor: float = 0.0
	var objBefore: Gap = null
	for intI: int in range(arrMerged.size() + 1):
		var objAfter: Gap = arrMerged[intI] if intI < arrMerged.size() else null
		var fltP0: float = fltCursor
		var fltP1: float = fltLen if objAfter == null else maxf(objAfter.fltFrom, fltCursor)
		var bolClosed0: bool = objBefore != null and objBefore.fltTo > 0.0
		var bolClosed1: bool = objAfter != null and objAfter.fltFrom < fltLen
		# A short stretch between two junctions is part of the junction: nothing painted, so
		# the two junctions' lines and crossings never double up.
		var bolInJunction: bool = bolClosed0 and bolClosed1 and fltP1 - fltP0 < FLT_MIN_STRETCH
		if fltP1 - fltP0 > 1.0 and not bolInJunction:
			objData.arrStretches.append(CityCellData.Stretch.new(objRoad, fltP0, fltP1))
			var fltBack0: float = 0.0
			var fltBack1: float = 0.0
			if bolClosed0:
				objData.arrApproaches.append(CityCellData.Approach.new(objRoad, fltP0, -1, objBefore.intTypeTo, objBefore.bolMinorTo,
					objBefore.fltTo - objBefore.fltFrom, fltP1 - fltP0))
				fltBack0 = _approach(objData, objRoad, fltP0, -1, objBefore.intTypeTo, objBefore.bolMinorTo, fltP1 - fltP0, arrCrossers,
					objMarks, objStreet, objCol)
			if bolClosed1:
				objData.arrApproaches.append(CityCellData.Approach.new(objRoad, fltP1, 1, objAfter.intTypeFrom, objAfter.bolMinorFrom,
					objAfter.fltTo - objAfter.fltFrom, fltP1 - fltP0))
				fltBack1 = _approach(objData, objRoad, fltP1, 1, objAfter.intTypeFrom, objAfter.bolMinorFrom, fltP1 - fltP0, arrCrossers,
					objMarks, objStreet, objCol)
			_lane_lines(objRoad, fltP0 + fltBack0, fltP1 - fltBack1, objMarks, objSlabs, objCol)
		if objAfter != null:
			fltCursor = maxf(fltCursor, objAfter.fltTo)
		objBefore = objAfter


## True if road A is the bigger road (diagonal avenue, then arterial, then street; then the
## wider; then by id), so road B gives way to it and stops its markings inside it. A
## highway's frontage road outranks all: every road that meets it ends there.
static func _outranks(objA: CityCellData.Road, objB: CityCellData.Road) -> bool:
	if objA.bolCurved != objB.bolCurved:
		return objA.bolCurved
	var fltA: float = float(INT_CLASS_RANK[objA.intClass]) * 1000.0 + objA.fltWidth
	var fltB: float = float(INT_CLASS_RANK[objB.intClass]) * 1000.0 + objB.fltWidth
	if absf(fltA - fltB) > 0.25:
		return fltA > fltB
	return objA.intRoadId > objB.intRoadId


## The stretch of road A (metres along it, as Vector2(from, to)) whose middle line runs inside
## road B's carriageway, sampled every 2 m (empty, from > to, if none).
static func _inside_stretch(objA: CityCellData.Road, objB: CityCellData.Road) -> Vector2:
	var fltLen: float = objA.length()
	var vc2D: Vector2 = objA.direction()
	var fltReach: float = objB.fltWidth * 0.5 + 0.5
	# Quick test: closest approach of the two segments.
	var fltNear: float = minf(minf(CityGeom.closest_on_segment(objA.vc2A, objB.vc2A, objB.vc2B).distance_to(objA.vc2A),
		CityGeom.closest_on_segment(objA.vc2B, objB.vc2A, objB.vc2B).distance_to(objA.vc2B)),
		minf(CityGeom.closest_on_segment(objB.vc2A, objA.vc2A, objA.vc2B).distance_to(objB.vc2A),
		CityGeom.closest_on_segment(objB.vc2B, objA.vc2A, objA.vc2B).distance_to(objB.vc2B)))
	if fltNear > fltReach and CityGeom.segment_cross(objA.vc2A, objA.vc2B, objB.vc2A, objB.vc2B) == null:
		return Vector2(1.0, 0.0)
	var fltFrom: float = INF
	var fltTo: float = -INF
	var intSteps: int = maxi(1, ceili(fltLen / 2.0))
	for intK: int in range(intSteps + 1):
		var fltS: float = fltLen * float(intK) / float(intSteps)
		var vc2P: Vector2 = objA.vc2A + vc2D * fltS
		if CityGeom.closest_on_segment(vc2P, objB.vc2A, objB.vc2B).distance_to(vc2P) < fltReach:
			fltFrom = minf(fltFrom, fltS)
			fltTo = maxf(fltTo, fltS)
	if fltFrom == INF:
		return Vector2(1.0, 0.0)
	return Vector2(fltFrom - 1.0, fltTo + 1.0)


static func _gap(fltFrom: float, fltTo: float, intType: int, bolMinor: bool) -> Gap:
	var objGap: Gap = Gap.new()
	objGap.fltFrom = fltFrom
	objGap.fltTo = fltTo
	objGap.intTypeFrom = intType
	objGap.intTypeTo = intType
	objGap.bolMinorFrom = bolMinor
	objGap.bolMinorTo = bolMinor
	return objGap


## The kind of junction at a spot: the nearest junction the cell knows of within 10 m, or
## give way (a street crossing a diagonal avenue, which records none).
static func _junction_type_at(objData: CityCellData, vc2At: Vector2) -> int:
	var intType: int = CityCellData.JunctionType.GIVE_WAY
	var fltBest: float = 10.0
	for objJunction: CityCellData.Junction in objData.arrNearJunctions:
		var fltD: float = objJunction.vc2Position.distance_to(vc2At)
		if fltD < fltBest:
			fltBest = fltD
			intType = objJunction.intType
	return intType


## What traffic meets as it comes up to a junction at fltS: intSign 1 for traffic going the
## road's way (the junction ahead at fltS, its lanes on the road's right), -1 for traffic
## coming back. A stop line (lights, all-way stop) with a zebra crossing in front, or a
## dashed give-way line (giving way, roundabouts), and a signal at lights. Returns how far
## back from fltS the lane markings stop.
static func _approach(objData: CityCellData, objRoad: CityCellData.Road, fltS: float, intSign: int, intType: int, bolMinor: bool, fltRoom: float,
		arrCrossers: Array[CityCellData.Road], objMarks: CityMeshBuilder, objStreet: CityMeshBuilder, objCol: CityMeshBuilder) -> float:
	var fltSign: float = float(intSign)
	# The side this traffic's lanes are on: the right of its way, or the left where the city
	# drives on the left.
	var fltSide: float = fltSign * (-1.0 if objData.bolDriveOnLeft else 1.0)
	var fltHalf: float = objRoad.fltWidth * 0.5
	var bolStop: bool = intType == CityCellData.JunctionType.LIGHTS or intType == CityCellData.JunctionType.ALL_WAY_STOP
	var bolGiveWay: bool = intType == CityCellData.JunctionType.ROUNDABOUT or (intType == CityCellData.JunctionType.GIVE_WAY and bolMinor)
	if not bolStop and not bolGiveWay:
		return 0.0
	if objRoad.bolOneWay and intSign < 0:
		return 0.0 # Nobody comes this way.
	var bolZebra: bool = bolStop and objRoad.fltWidth >= 8.0 and fltRoom >= FLT_ZEBRA_ROOM
	var fltLineAt: float = fltS - fltSign * (4.2 if bolZebra else 0.6)
	if bolZebra:
		# Bars along the road, across its whole width, between the junction and the stop line.
		var fltZ0: float = fltS - fltSign * 0.5
		var fltZ1: float = fltS - fltSign * 3.5
		var fltOff: float = -fltHalf + 0.6
		while fltOff + 0.5 <= fltHalf - 0.5:
			_road_rect(objMarks, objRoad, minf(fltZ0, fltZ1), maxf(fltZ0, fltZ1), fltOff, fltOff + 0.5, Y_MARK, COL_WHITE)
			fltOff += 1.1
	# The line across the lanes coming in.
	var fltIn0: float = fltSide * 0.15
	var fltIn1: float = fltSide * (fltHalf - 0.3)
	var fltL0: float = minf(fltIn0, fltIn1)
	var fltL1: float = maxf(fltIn0, fltIn1)
	var fltS0: float = minf(fltLineAt, fltLineAt - fltSign * 0.4)
	var fltS1: float = maxf(fltLineAt, fltLineAt - fltSign * 0.4)
	if bolStop:
		_road_rect(objMarks, objRoad, fltS0, fltS1, fltL0, fltL1, Y_MARK, COL_WHITE)
	else:
		var fltOff: float = fltL0
		while fltOff < fltL1:
			_road_rect(objMarks, objRoad, fltS0, fltS1, fltOff, minf(fltOff + 0.6, fltL1), Y_MARK, COL_WHITE)
			fltOff += 1.0
	if intType == CityCellData.JunctionType.LIGHTS:
		var vc2Turn: Vector2 = TrafficLights.turn_of(objData, objRoad, objRoad.vc2A + objRoad.direction() * (fltS + fltSign * 6.0), arrCrossers)
		var vc2Line: Vector2 = objRoad.vc2A + objRoad.direction() * fltLineAt
		objData.pckSignals.append_array(PackedFloat32Array([vc2Line.x, vc2Line.y, objRoad.direction().x * fltSign, objRoad.direction().y * fltSign, vc2Turn.x, vc2Turn.y]))
		_signal(objRoad, fltLineAt - fltSign * 0.6, intSign, fltSide, vc2Turn, arrCrossers, objStreet, objCol)
	return (fltS - fltLineAt) * fltSign + 1.0


## The lane lines on one painted stretch, by road class: a dashed centre line on streets;
## double yellow, lane lines and edge lines on arterials; a raised median, lane lines and edge
## lines on diagonal avenues (painted double yellow on their bridges).
static func _lane_lines(objRoad: CityCellData.Road, fltS0: float, fltS1: float, objMarks: CityMeshBuilder, objSlabs: CityMeshBuilder,
		objCol: CityMeshBuilder) -> void:
	if fltS1 - fltS0 < 0.5:
		return
	var fltHalf: float = objRoad.fltWidth * 0.5
	match objRoad.intClass:
		CityCellData.RoadClass.STREET:
			if objRoad.bolOneWay:
				for fltSide: float in [1.0, -1.0]:
					_paint(objMarks, objRoad, fltS0, fltS1, fltSide * (fltHalf - 1.3), 0.15, 0.0, 0.0, COL_WHITE)
				return
			_paint(objMarks, objRoad, fltS0, fltS1, 0.0, 0.12, 3.0, 5.0, COL_WHITE)
		CityCellData.RoadClass.ARTERIAL:
			_paint(objMarks, objRoad, fltS0, fltS1, 0.12, 0.1, 0.0, 0.0, COL_YELLOW)
			_paint(objMarks, objRoad, fltS0, fltS1, -0.12, 0.1, 0.0, 0.0, COL_YELLOW)
			for fltSide: float in [1.0, -1.0]:
				_paint(objMarks, objRoad, fltS0, fltS1, fltSide * (0.2 + (fltHalf - 0.2) * 0.5), 0.12, 3.0, 6.0, COL_WHITE)
				_paint(objMarks, objRoad, fltS0, fltS1, fltSide * (fltHalf - 0.45), 0.12, 0.0, 0.0, COL_WHITE)
		CityCellData.RoadClass.DIAGONAL:
			var fltMid: float = FLT_MEDIAN * 0.5
			if objRoad.intDeck == CityCellData.Deck.GROUND:
				var vc2D: Vector2 = objRoad.direction()
				var vc2R: Vector2 = Vector2(-vc2D.y, vc2D.x)
				var vc2A: Vector2 = objRoad.vc2A + vc2D * fltS0
				var vc2B: Vector2 = objRoad.vc2A + vc2D * fltS1
				var pckMedian: PackedVector2Array = PackedVector2Array([vc2A + vc2R * fltMid, vc2B + vc2R * fltMid, vc2B - vc2R * fltMid, vc2A - vc2R * fltMid])
				pckMedian = rounded(pckMedian, 0.9)
				objSlabs.prism(pckMedian, 0.0, Y_KERB, COL_KERB, COL_GRASS, false, 0.0)
				objCol.prism(pckMedian, 0.0, Y_KERB, COL_KERB, COL_KERB, false, 0.0)
			else:
				_paint(objMarks, objRoad, fltS0, fltS1, 0.15, 0.12, 0.0, 0.0, COL_YELLOW)
				_paint(objMarks, objRoad, fltS0, fltS1, -0.15, 0.12, 0.0, 0.0, COL_YELLOW)
			for fltSide: float in [1.0, -1.0]:
				_paint(objMarks, objRoad, fltS0, fltS1, fltSide * (fltMid + (fltHalf - fltMid) * 0.5), 0.12, 3.0, 6.0, COL_WHITE)
				_paint(objMarks, objRoad, fltS0, fltS1, fltSide * (fltHalf - 0.45), 0.12, 0.0, 0.0, COL_WHITE)


## One line along a road from fltS0 to fltS1, fltOff to the right of its middle, solid
## (fltDash 0) or dashed.
static func _paint(objMarks: CityMeshBuilder, objRoad: CityCellData.Road, fltS0: float, fltS1: float, fltOff: float, fltWidth: float,
		fltDash: float, fltGap: float, colIn: Color) -> void:
	var fltO0: float = fltOff - fltWidth * 0.5
	var fltO1: float = fltOff + fltWidth * 0.5
	var bolDeck: bool = objRoad.intDeck != CityCellData.Deck.GROUND
	# On the hills the paint sits a little higher, clear of the road sheet's triangles (M4).
	var fltPaintLift: float = Y_MARK + (0.02 if objMarks.bolTerrain else 0.0)
	if fltDash <= 0.0:
		# Solid; on a bridge or a hill in short pieces so it follows the surface.
		var fltPiece: float = 6.0 if bolDeck or objMarks.bolTerrain else 1.0e9
		var fltS: float = fltS0
		while fltS < fltS1 - 0.01:
			var fltNext: float = minf(fltS + fltPiece, fltS1)
			_road_rect(objMarks, objRoad, fltS, fltNext, fltO0, fltO1, fltPaintLift, colIn)
			fltS = fltNext
		return
	var fltDashS: float = fltS0 + fltGap * 0.5
	while fltDashS < fltS1:
		_road_rect(objMarks, objRoad, fltDashS, minf(fltDashS + fltDash, fltS1), fltO0, fltO1, fltPaintLift, colIn)
		fltDashS += fltDash + fltGap


## A flat rectangle on a road: from fltS0 to fltS1 along it, fltO0 to fltO1 to its right,
## fltLift over its surface (which rises over a bridge).
static func _road_rect(objOut: CityMeshBuilder, objRoad: CityCellData.Road, fltS0: float, fltS1: float, fltO0: float, fltO1: float,
		fltLift: float, colIn: Color) -> void:
	if fltS1 - fltS0 < 0.01 or fltO1 - fltO0 < 0.01:
		return
	var vc2D: Vector2 = objRoad.direction()
	var vc2R: Vector2 = Vector2(-vc2D.y, vc2D.x)
	var fltY0: float = _surface_y(objRoad, fltS0) + fltLift
	var fltY1: float = _surface_y(objRoad, fltS1) + fltLift
	var vc2P0: Vector2 = objRoad.vc2A + vc2D * fltS0
	var vc2P1: Vector2 = objRoad.vc2A + vc2D * fltS1
	if objOut.bolFacets and objOut.bolTerrain and objRoad.intDeck == CityCellData.Deck.GROUND:
		# Bent where the road under it bends, or it would be under a steep hill's crest.
		objOut.flat(PackedVector2Array([vc2P0 + vc2R * fltO0, vc2P1 + vc2R * fltO0, vc2P1 + vc2R * fltO1, vc2P0 + vc2R * fltO1]), fltLift, colIn)
		return
	objOut.quad_out(_v3(vc2P0 + vc2R * fltO0, fltY0), _v3(vc2P1 + vc2R * fltO0, fltY1), _v3(vc2P1 + vc2R * fltO1, fltY1),
		_v3(vc2P0 + vc2R * fltO1, fltY0), Vector3.UP, colIn)


## The road's surface height fltS along it (0 on the ground, the deck on a bridge).
static func _surface_y(objRoad: CityCellData.Road, fltS: float) -> float:
	if objRoad.intDeck == CityCellData.Deck.GROUND:
		return 0.0
	return objRoad.height_at(fltS) + Y_DECK


## A traffic signal for the traffic coming up to fltS (intSign as in _approach): a pole on
## the kerb on its lanes' side (fltSide: 1 right of the road's way, -1 left), an arm out over
## the lanes, and a head facing the traffic. No signal where the pole would stand in another
## road (where roads merge there is no kerb). vc2Turn is its turn (TrafficLights.turn_of): the
## shader lights the lamps by it.
static func _signal(objRoad: CityCellData.Road, fltS: float, intSign: int, fltSide: float, vc2Turn: Vector2, arrCrossers: Array[CityCellData.Road],
		objStreet: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltSign: float = float(intSign)
	var vc2D: Vector2 = objRoad.direction()
	var vc2R: Vector2 = Vector2(-vc2D.y, vc2D.x)
	var fltHalf: float = objRoad.fltWidth * 0.5
	var vc2Base: Vector2 = objRoad.vc2A + vc2D * fltS + vc2R * (fltSide * (fltHalf + 0.7))
	for objQ: CityCellData.Road in arrCrossers:
		if objQ == objRoad:
			continue
		if CityGeom.closest_on_segment(vc2Base, objQ.vc2A, objQ.vc2B).distance_to(vc2Base) < objQ.fltWidth * 0.5 + 0.6:
			return
	var vc3R: Vector3 = Vector3(vc2R.x, 0.0, vc2R.y)
	var vc3D: Vector3 = Vector3(vc2D.x, 0.0, vc2D.y)
	objStreet.box(_v3(vc2Base, 3.0), vc3R * 0.12, Vector3(0.0, 3.0, 0.0), vc3D * 0.12, COL_POLE)
	objCol.box(_v3(vc2Base, 3.0), vc3R * 0.12, Vector3(0.0, 3.0, 0.0), vc3D * 0.12, COL_POLE)
	var fltArm: float = minf(fltHalf, 6.5)
	var vc2ArmMid: Vector2 = vc2Base - vc2R * (fltSide * fltArm * 0.5)
	objStreet.box(_v3(vc2ArmMid, 5.85), vc3R * (fltArm * 0.5), Vector3(0.0, 0.08, 0.0), vc3D * 0.08, COL_POLE)
	var vc2Head: Vector2 = vc2Base - vc2R * (fltSide * (fltArm - 0.4))
	objStreet.box(_v3(vc2Head, 5.1), vc3R * 0.22, Vector3(0.0, 0.62, 0.0), vc3D * 0.2, COL_HEAD)
	# The lamps on the face towards the traffic (which drives along fltSign * D).
	var vc3Face: Vector3 = -vc3D * fltSign
	var vc3Front: Vector3 = _v3(vc2Head, 0.0) + vc3Face * 0.21
	for intLamp: int in range(3):
		var vc3C: Vector3 = vc3Front + Vector3(0.0, 5.5 - 0.4 * float(intLamp), 0.0)
		var vc3U: Vector3 = vc3R * 0.13
		var vc3V: Vector3 = Vector3(0.0, 0.13, 0.0)
		objStreet.vc2PlainUv = TrafficLights.lamp_uv(intLamp, vc2Turn)
		objStreet.quad_out(vc3C - vc3U - vc3V, vc3C + vc3U - vc3V, vc3C + vc3U + vc3V, vc3C - vc3U + vc3V, vc3Face, COL_LAMPS_ON[intLamp])
	objStreet.vc2PlainUv = Vector2.ZERO


# ---------------------------------------------------------------- shore

## Along the shoreline: the seawall's face down into the water, and (except where bridges
## land) a footpath on top of the shore park with a stone parapet at the edge, open where there is a
## way out of the water (CityShoreWays) or a beach (CityBeach).
static func _shore(objData: CityCellData, objSlabs: CityMeshBuilder, objStreet: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltLow: float = objData.fltWaterLevel - 2.5
	var fltWalk: float = minf(FLT_FOOTPATH, objData.fltShoreParkWidth)
	for intI: int in range(0, objData.pckShore.size() - 1, 2):
		var vc2P: Vector2 = objData.pckShore[intI]
		var vc2Q: Vector2 = objData.pckShore[intI + 1]
		var vc2D: Vector2 = vc2Q - vc2P
		var fltLen: float = vc2D.length()
		if fltLen < 0.01:
			continue
		var vc2Dir: Vector2 = vc2D / fltLen
		# Land is on the left of P -> Q (CityGeom's winding), the water on the right.
		var vc2In: Vector2 = Vector2(-vc2Dir.y, vc2Dir.x)
		var vc3Water: Vector3 = Vector3(-vc2In.x, 0.0, -vc2In.y)
		var vc2PW: Vector2 = vc2P - vc2In * FLT_WALL_OUT
		var vc2QW: Vector2 = vc2Q - vc2In * FLT_WALL_OUT
		# The wall opens where a bridge's road crosses the shore (it would stand up through the deck).
		var bolBridgeRoad: bool = objData.near_bridge_corridor(vc2P, vc2Q, 0.5)
		# No park band under a highway (CityShore): the wall ends at the ground there.
		var bolHighway: bool = CityHighwayStreets.covers(objData.arrCorridors, vc2P, vc2Q)
		var fltTop: float = 0.0 if bolHighway else Y_PARK
		if not bolBridgeRoad:
			objStreet.quad_out(_v3(vc2PW, fltTop), _v3(vc2QW, fltTop), _v3(vc2QW, fltLow), _v3(vc2PW, fltLow), vc3Water, COL_SEAWALL)
			objCol.quad_out(_v3(vc2P, fltTop), _v3(vc2Q, fltTop), _v3(vc2Q, fltLow), _v3(vc2P, fltLow), vc3Water, COL_SEAWALL)
		if bolBridgeRoad or _near_bridge(objData, (vc2P + vc2Q) * 0.5) or objData.near_bridge_corridor(vc2P, vc2Q, fltWalk + 1.0):
			continue
		if fltWalk > 0.5 and not bolHighway:
			var pckWalk: PackedVector2Array = PackedVector2Array([vc2P, vc2Q, vc2Q + vc2In * fltWalk, vc2P + vc2In * fltWalk])
			objSlabs.prism(pckWalk, Y_PARK, Y_PARK + 0.03, COL_KERB, COL_PAVEMENT, false, 0.0)
			# Where the shoreline turns away from the land the two strips part: fill the wedge.
			var vc2Next: Vector2 = Vector2.INF
			var intNext: int = _shore_next(objData.pckShore, intI)
			if intNext >= 0:
				vc2Next = objData.pckShore[intNext + 1] - objData.pckShore[intNext]
			if vc2Next.is_finite() and vc2Next.length() > 0.01 and not _near_bridge(objData, (objData.pckShore[intNext] + objData.pckShore[intNext + 1]) * 0.5):
				var vc2NextDir: Vector2 = vc2Next.normalized()
				if vc2Dir.cross(vc2NextDir) < -0.001:
					var vc2NextIn: Vector2 = Vector2(-vc2NextDir.y, vc2NextDir.x)
					var pckWedge: PackedVector2Array = PackedVector2Array([vc2Q, vc2Q + vc2NextIn * fltWalk, vc2Q + vc2In * fltWalk])
					objSlabs.prism(pckWedge, Y_PARK, Y_PARK + 0.03, COL_KERB, COL_PAVEMENT, false, 0.0)
		if _near_pier(objData, (vc2P + vc2Q) * 0.5):
			# The parapet opens where a pier (M3) starts.
			continue
		if bolHighway and CityHighwayStreets.covers(objData.arrLowRamps, vc2P, vc2Q):
			# And where a ramp comes down across the shore.
			continue
		# And at boat ramps, stairs and beaches.
		for vc2Span: Vector2 in CityShoreWays.kept_spans(objData, vc2P, vc2Q, intI):
			var vc2WallA: Vector2 = vc2P + vc2D * vc2Span.x - vc2Dir * (0.05 if vc2Span.x <= 0.0 else 0.0) + vc2In * 0.25
			var vc2WallB: Vector2 = vc2P + vc2D * vc2Span.y + vc2Dir * (0.05 if vc2Span.y >= 1.0 else 0.0) + vc2In * 0.25
			objStreet.wall(vc2WallA, vc2WallB, fltTop, fltTop, 0.9, 0.4, COL_STONE)
			objCol.wall(vc2WallA, vc2WallB, fltTop, fltTop, 0.9, 0.4, COL_STONE)


## The index (into pckShore, even) of the segment that starts where segment intI ends, or -1.
static func _shore_next(pckShore: PackedVector2Array, intI: int) -> int:
	var vc2End: Vector2 = pckShore[intI + 1]
	for intJ: int in range(0, pckShore.size() - 1, 2):
		if intJ != intI and pckShore[intJ].distance_squared_to(vc2End) < 0.0025:
			return intJ
	return -1


## Car parks' bays: a row of white lines along where the block was cut back (nose in to its
## kerb), and a line along the bays' ends, wherever they are on the land and in the car park.
static func _parking_bays(objData: CityCellData, objMarks: CityMeshBuilder) -> void:
	for objPark: CityCellData.Parking in objData.arrParking:
		var vc2N: Vector2 = objPark.vc2Normal
		var vc2T: Vector2 = Vector2(-vc2N.y, vc2N.x)
		var fltT0: float = INF
		var fltT1: float = -INF
		for vc2P: Vector2 in objPark.pckPolygon:
			fltT0 = minf(fltT0, vc2T.dot(vc2P))
			fltT1 = maxf(fltT1, vc2T.dot(vc2P))
		var vc2Base: Vector2 = vc2N * objPark.fltLine
		# Only the land and band pieces near this car park.
		var rctPark: Rect2 = _box(objPark.pckPolygon)
		var arrLand: Array[PackedVector2Array] = []
		for pckPiece: PackedVector2Array in objData.arrLandPieces:
			if _box(pckPiece).intersects(rctPark):
				arrLand.append(pckPiece)
		var arrBand: Array[PackedVector2Array] = []
		for pckPiece: PackedVector2Array in objData.arrParkPieces:
			if _box(pckPiece).intersects(rctPark):
				arrBand.append(pckPiece)
		var fltT: float = ceilf(fltT0 / FLT_BAY_WIDTH) * FLT_BAY_WIDTH
		while fltT <= fltT1:
			var vc2A: Vector2 = vc2Base + vc2T * fltT + vc2N * 0.3
			var vc2B: Vector2 = vc2A + vc2N * FLT_BAY_DEPTH
			if _parkable(objPark, arrLand, arrBand, vc2A) and _parkable(objPark, arrLand, arrBand, vc2B):
				objMarks.flat(CityGeom.ribbon(vc2A, vc2B, 0.12), Y_MARK, COL_WHITE)
				var vc2Next: Vector2 = vc2B + vc2T * FLT_BAY_WIDTH
				if _parkable(objPark, arrLand, arrBand, vc2Next):
					objMarks.flat(CityGeom.ribbon(vc2B, vc2Next, 0.12), Y_MARK, COL_WHITE)
			fltT += FLT_BAY_WIDTH


## True if a point is inside the car park, on the land, and clear of the shore park band.
static func _parkable(objPark: CityCellData.Parking, arrLand: Array[PackedVector2Array], arrBand: Array[PackedVector2Array], vc2P: Vector2) -> bool:
	if not CityGeom.contains_convex(objPark.pckPolygon, vc2P):
		return false
	var bolLand: bool = false
	for pckPiece: PackedVector2Array in arrLand:
		if CityGeom.contains_convex(pckPiece, vc2P):
			bolLand = true
			break
	if not bolLand:
		return false
	for pckBand: PackedVector2Array in arrBand:
		if CityGeom.contains_convex(pckBand, vc2P):
			return false
	return true


static func _box(pckPoly: PackedVector2Array) -> Rect2:
	var rctOut: Rect2 = Rect2(pckPoly[0], Vector2.ZERO)
	for vc2P: Vector2 in pckPoly:
		rctOut = rctOut.expand(vc2P)
	return rctOut


## True near where a bridge lands (no park, footpath or parapet there: the road goes on).
## True if a spot on the shoreline is where a pier (M3) meets it.
static func _near_pier(objData: CityCellData, vc2At: Vector2) -> bool:
	for objPier: CityCellData.Pier in objData.arrPiers:
		# Measured from where the pier meets the shoreline (its root is under the park).
		var vc2Rel: Vector2 = vc2At - (objPier.vc2Root + objPier.vc2Dir * CityPort.FLT_INLAND)
		var vc2Side: Vector2 = Vector2(-objPier.vc2Dir.y, objPier.vc2Dir.x)
		if absf(vc2Rel.dot(vc2Side)) < objPier.fltWidth * 0.5 + 0.5 and absf(vc2Rel.dot(objPier.vc2Dir)) < 6.0:
			return true
	return false


static func _near_bridge(objData: CityCellData, vc2At: Vector2) -> bool:
	for vc2End: Vector2 in objData.pckBridgeEnds:
		if vc2End.distance_to(vc2At) < FLT_BRIDGE_CLEAR:
			return true
	return false


## The parts of a convex polygon that are on land (the shore tracer's land pieces; the park
## band lies over those).
static func on_land(objData: CityCellData, pckPoly: PackedVector2Array) -> Array[PackedVector2Array]:
	var arrOut: Array[PackedVector2Array] = []
	var rctPoly: Rect2 = Rect2(pckPoly[0], Vector2.ZERO)
	for vc2P: Vector2 in pckPoly:
		rctPoly = rctPoly.expand(vc2P)
	for pckPiece: PackedVector2Array in objData.arrLandPieces:
		var rctPiece: Rect2 = Rect2(pckPiece[0], Vector2.ZERO)
		for vc2P: Vector2 in pckPiece:
			rctPiece = rctPiece.expand(vc2P)
		if not rctPiece.intersects(rctPoly):
			continue
		var pckPart: PackedVector2Array = CityGeom.clip_convex(pckPiece, pckPoly)
		if pckPart.size() >= 3 and absf(CityGeom.area(pckPart)) > 0.05:
			arrOut.append(pckPart)
	return arrOut


# ---------------------------------------------------------------- bridges

## One bridge piece: the deck (following the crossing's arch, or flat on the water for a
## floating bridge) with its sides and underside, railings, piers or pontoons, and markings.
## Where the crossing starts or ends in this piece the deck runs a little onto the land.
static func _bridge(objData: CityCellData, objRoad: CityCellData.Road, objRoads: CityMeshBuilder, objMarks: CityMeshBuilder,
		objStreet: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	# A bridge deck is at its own height over the water, not on the hills (M4).
	var arrOn: Array[bool] = [objRoads.bolTerrain, objMarks.bolTerrain, objStreet.bolTerrain, objCol.bolTerrain]
	objRoads.bolTerrain = false
	objMarks.bolTerrain = false
	objStreet.bolTerrain = false
	objCol.bolTerrain = false
	_bridge_deck(objData, objRoad, objRoads, objMarks, objStreet, objCol)
	objRoads.bolTerrain = arrOn[0]
	objMarks.bolTerrain = arrOn[1]
	objStreet.bolTerrain = arrOn[2]
	objCol.bolTerrain = arrOn[3]


static func _bridge_deck(objData: CityCellData, objRoad: CityCellData.Road, objRoads: CityMeshBuilder, objMarks: CityMeshBuilder,
		objStreet: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltLen: float = objRoad.length()
	if fltLen < 0.5:
		return
	var vc2D: Vector2 = objRoad.direction()
	var vc2R: Vector2 = Vector2(-vc2D.y, vc2D.x)
	var fltHalf: float = objRoad.fltWidth * 0.5
	var bolFloating: bool = objRoad.intDeck == CityCellData.Deck.FLOATING
	var fltThick: float = 0.7 if bolFloating else 1.2
	var fltS0: float = 0.0
	var fltS1: float = fltLen
	if absf(objRoad.fltSpanStart) < 0.05:
		fltS0 = -2.5
	if absf(objRoad.fltSpanStart + objRoad.fltSpanLength - fltLen) < 0.05:
		fltS1 = fltLen + 2.5
	var intSteps: int = maxi(1, ceili((fltS1 - fltS0) / 5.0))
	for intK: int in range(intSteps):
		var fltA: float = fltS0 + (fltS1 - fltS0) * float(intK) / float(intSteps)
		var fltB: float = fltS0 + (fltS1 - fltS0) * float(intK + 1) / float(intSteps)
		var fltYA: float = _surface_y(objRoad, fltA)
		var fltYB: float = _surface_y(objRoad, fltB)
		var vc2A: Vector2 = objRoad.vc2A + vc2D * fltA
		var vc2B: Vector2 = objRoad.vc2A + vc2D * fltB
		var vc3AL: Vector3 = _v3(vc2A - vc2R * fltHalf, fltYA)
		var vc3AR: Vector3 = _v3(vc2A + vc2R * fltHalf, fltYA)
		var vc3BL: Vector3 = _v3(vc2B - vc2R * fltHalf, fltYB)
		var vc3BR: Vector3 = _v3(vc2B + vc2R * fltHalf, fltYB)
		var vc3Down: Vector3 = Vector3(0.0, -fltThick, 0.0)
		objRoads.quad_out(vc3AL, vc3BL, vc3BR, vc3AR, Vector3.UP, COL_ASPHALT)
		objCol.quad_out(vc3AL, vc3BL, vc3BR, vc3AR, Vector3.UP, COL_ASPHALT)
		objStreet.quad_out(vc3AL + vc3Down, vc3BL + vc3Down, vc3BR + vc3Down, vc3AR + vc3Down, Vector3.DOWN, COL_STEEL)
		objStreet.quad_out(vc3AL, vc3BL, vc3BL + vc3Down, vc3AL + vc3Down, Vector3(-vc2R.x, 0.0, -vc2R.y), COL_STEEL)
		objStreet.quad_out(vc3AR, vc3BR, vc3BR + vc3Down, vc3AR + vc3Down, Vector3(vc2R.x, 0.0, vc2R.y), COL_STEEL)
		for fltSide: float in [1.0, -1.0]:
			var vc2Off: Vector2 = vc2R * (fltSide * (fltHalf - 0.15))
			objStreet.wall(vc2A + vc2Off, vc2B + vc2Off, fltYA, fltYB, 1.1, 0.3, COL_RAIL)
			objCol.wall(vc2A + vc2Off, vc2B + vc2Off, fltYA, fltYB, 1.1, 0.3, COL_RAIL)
	# Piers (arched bridges) or pontoons (floating bridges), spaced along the whole crossing
	# so they line up across cells.
	var fltSpacing: float = 18.0 if bolFloating else 40.0
	var intFirst: int = maxi(1, ceili((0.0 - objRoad.fltSpanStart) / fltSpacing))
	var intLast: int = floori((fltLen - objRoad.fltSpanStart) / fltSpacing)
	for intP: int in range(intFirst, intLast + 1):
		var fltRel: float = float(intP) * fltSpacing
		if fltRel >= objRoad.fltSpanLength - fltSpacing * 0.4:
			break
		var fltS: float = objRoad.fltSpanStart + fltRel
		var vc2At: Vector2 = objRoad.vc2A + vc2D * fltS
		var fltTop: float = _surface_y(objRoad, fltS) - fltThick
		var vc3Along: Vector3 = Vector3(vc2D.x, 0.0, vc2D.y)
		var vc3Across: Vector3 = Vector3(vc2R.x, 0.0, vc2R.y)
		if bolFloating:
			var fltBottom: float = objData.fltWaterLevel - 1.2
			objStreet.box(_v3(vc2At, (fltTop + fltBottom) * 0.5), vc3Along * 7.0, Vector3(0.0, (fltTop - fltBottom) * 0.5, 0.0), vc3Across * (fltHalf + 1.0), COL_PONTOON)
		else:
			var fltFoot: float = objData.fltWaterLevel - 4.0
			objStreet.box(_v3(vc2At, (fltTop + fltFoot) * 0.5), vc3Along * 1.2, Vector3(0.0, (fltTop - fltFoot) * 0.5, 0.0), vc3Across * (fltHalf * 0.7), COL_SEAWALL)
	_lane_lines(objRoad, fltS0, fltS1, objMarks, objStreet, objCol)


static func _v3(vc2P: Vector2, fltY: float) -> Vector3:
	return Vector3(vc2P.x, fltY, vc2P.y)
