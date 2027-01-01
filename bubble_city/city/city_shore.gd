class_name CityShore
extends RefCounted
## Traces a shore district's coast (DESIGN.md 3.7, M2): the land inside its outline as convex
## pieces (the rest is water), the band of land along the water that is a park with a footpath
## rather than road (roads end there, except where bridges land), and the shoreline as short
## segments for the seawall. Runs on a worker thread from CityLayout.make_cell, for districts
## with water in or near them only.
##
## The coast is found on a world-aligned grid (so neighbouring districts trace the same coast
## and their pieces meet exactly): squares fltCoarse wide where the whole square edge is one
## kind are land or water as they are; squares the shore crosses are split intSub x intSub
## and each small square is cut along the shore (marching squares), with the crossing on each
## edge found by halving to about 40 cm. Everything is clipped to the district's outline, and
## each shoreline segment belongs to the district its middle is in.
## The park band is built from the shoreline itself (also the stretch just outside the
## outline, so it runs on smoothly into the next district): a strip fltParkWidth wide inland
## of each segment and a disc at each joint, clipped to the land, so its inland edge is a
## smooth curve rather than steps. It leaves a gap where a bridge lands.


## The coast tracer for a district, on the grid build() uses. fltStep: CitySettings.fltShoreStep.
static func tracer(objData: CityCellData, objRegion: CityRegion, fltStep: float) -> Tracer:
	return Tracer.new(objData, objRegion, maxf(fltStep, 8.0) / float(INT_SUB), INT_SUB)


## Fills objData.arrLandPieces, objData.arrParkPieces and objData.pckShore. Gives back the tracer, with all it
## has asked of the region, for CityBeach.
static func build(objData: CityCellData, objRegion: CityRegion, fltStep: float, fltParkWidth: float) -> Tracer:
	var objTracer: Tracer = tracer(objData, objRegion, fltStep)
	var intSub: int = objTracer.intSub
	var fltCoarse: float = maxf(fltStep, 8.0)
	var pckPoly: PackedVector2Array = objData.pckPolygon
	var rctBox: Rect2 = Rect2(pckPoly[0], Vector2.ZERO)
	for vc2P: Vector2 in pckPoly:
		rctBox = rctBox.expand(vc2P)
	var intX0: int = floori((objData.fltOriginX + rctBox.position.x) / fltCoarse)
	var intX1: int = floori((objData.fltOriginX + rctBox.end.x) / fltCoarse)
	var intZ0: int = floori((objData.fltOriginZ + rctBox.position.y) / fltCoarse)
	var intZ1: int = floori((objData.fltOriginZ + rctBox.end.y) / fltCoarse)
	# Coarse squares out past the outline by the band's width too: their shoreline (only)
	# feeds the band, so it doesn't stop short at the district's edge.
	var intPad: int = ceili(maxf(fltParkWidth, 0.0) / fltCoarse)
	for intCz: int in range(intZ0 - intPad, intZ1 + intPad + 1):
		for intCx: int in range(intX0 - intPad, intX1 + intPad + 1):
			var intI0: int = intCx * intSub
			var intJ0: int = intCz * intSub
			var bolTouches: bool = objTracer.square_touches(intI0, intJ0, intSub)
			var bolSplit: bool = objTracer.mixed(intCx, intCz) or objTracer.mixed(intCx - 1, intCz) or objTracer.mixed(intCx + 1, intCz) \
				or objTracer.mixed(intCx, intCz - 1) or objTracer.mixed(intCx, intCz + 1)
			if not bolTouches:
				if bolSplit:
					for intB: int in range(intSub):
						for intA: int in range(intSub):
							objTracer.fine_square(intI0 + intA, intJ0 + intB, false)
				continue
			if not bolSplit:
				if not objTracer.wet(intI0, intJ0):
					objTracer.add_land(objTracer.square(intI0, intJ0, intSub))
				continue
			for intB: int in range(intSub):
				for intA: int in range(intSub):
					objTracer.fine_square(intI0 + intA, intJ0 + intB, true)
	if fltParkWidth > 0.5:
		_make_band(objData, objTracer.pckAllShore, fltParkWidth)
		if not objData.arrCorridors.is_empty():
			_cut_band(objData)
	return objTracer


## Takes the highways' corridors out of the park band, so its kerb never crosses a frontage
## road, a road under the deck or a ramp's foot.
static func _cut_band(objData: CityCellData) -> void:
	var arrBoxes: Array[Rect2] = []
	for pckArea: PackedVector2Array in objData.arrCorridors:
		arrBoxes.append(_box(pckArea))
	var arrKept: Array[PackedVector2Array] = []
	for pckPiece: PackedVector2Array in objData.arrParkPieces:
		var rctPiece: Rect2 = _box(pckPiece)
		var arrNear: Array[PackedVector2Array] = []
		for intI: int in range(arrBoxes.size()):
			if arrBoxes[intI].intersects(rctPiece):
				arrNear.append(objData.arrCorridors[intI])
		if arrNear.is_empty():
			arrKept.append(pckPiece)
			continue
		for pckLeft: PackedVector2Array in CityHighwayStreets.subtract(pckPiece, arrNear, 0.05):
			for pckConvex: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(pckLeft):
				arrKept.append(CityGeom.positive(pckConvex))
	objData.arrParkPieces = arrKept


## The park band: for each shoreline segment (not where a bridge lands) a strip fltWidth
## wide on its land side, and a disc at each of its ends, each clipped to every land piece
## it overlaps.
static func _make_band(objData: CityCellData, pckSegments: PackedVector2Array, fltWidth: float) -> void:
	# Land pieces in buckets BUCKET metres square (by their box's corner), to find the ones
	# near a shape quickly. A piece is never wider than a coarse square.
	var arrLandBoxes: Array[Rect2] = []
	var dicBuckets: Dictionary[Vector2i, PackedInt32Array] = {}
	var fltMaxSize: float = 0.0
	for intK: int in range(objData.arrLandPieces.size()):
		var rctPiece: Rect2 = _box(objData.arrLandPieces[intK])
		arrLandBoxes.append(rctPiece)
		fltMaxSize = maxf(fltMaxSize, maxf(rctPiece.size.x, rctPiece.size.y))
		var vc2iB: Vector2i = Vector2i(floori(rctPiece.position.x / FLT_BUCKET), floori(rctPiece.position.y / FLT_BUCKET))
		if not dicBuckets.has(vc2iB):
			dicBuckets[vc2iB] = PackedInt32Array()
		dicBuckets[vc2iB].append(intK)
	var dicDiscs: Dictionary[Vector2i, bool] = {}
	for intI: int in range(0, pckSegments.size() - 1, 2):
		var vc2P: Vector2 = pckSegments[intI]
		var vc2Q: Vector2 = pckSegments[intI + 1]
		var vc2D: Vector2 = vc2Q - vc2P
		var fltLen: float = vc2D.length()
		if fltLen < 0.01:
			continue
		var vc2Mid: Vector2 = (vc2P + vc2Q) * 0.5
		var bolBridge: bool = false
		for vc2End: Vector2 in objData.pckBridgeEnds:
			if vc2End.distance_to(vc2Mid) < FLT_BRIDGE_CLEAR:
				bolBridge = true
				break
		if not bolBridge and objData.near_bridge_corridor(vc2P, vc2Q, fltWidth + 2.0):
			bolBridge = true
		if bolBridge:
			continue
		# Land is on the left of P -> Q, the water on the right.
		var vc2In: Vector2 = Vector2(-vc2D.y, vc2D.x) / fltLen * fltWidth
		var arrShapes: Array[PackedVector2Array] = [PackedVector2Array([vc2P, vc2Q, vc2Q + vc2In, vc2P + vc2In])]
		for vc2End: Vector2 in [vc2P, vc2Q]:
			# One disc per joint (both segments meeting there name it).
			var vc2iKey: Vector2i = Vector2i(roundi(vc2End.x * 4.0), roundi(vc2End.y * 4.0))
			if dicDiscs.has(vc2iKey):
				continue
			dicDiscs[vc2iKey] = true
			arrShapes.append(CityGeom.circle(vc2End, fltWidth, 16))
		for pckShape: PackedVector2Array in arrShapes:
			var rctShape: Rect2 = _box(pckShape)
			var intBx0: int = floori((rctShape.position.x - fltMaxSize) / FLT_BUCKET)
			var intBx1: int = floori(rctShape.end.x / FLT_BUCKET)
			var intBz0: int = floori((rctShape.position.y - fltMaxSize) / FLT_BUCKET)
			var intBz1: int = floori(rctShape.end.y / FLT_BUCKET)
			for intBz: int in range(intBz0, intBz1 + 1):
				for intBx: int in range(intBx0, intBx1 + 1):
					var vc2iB: Vector2i = Vector2i(intBx, intBz)
					if not dicBuckets.has(vc2iB):
						continue
					for intK: int in dicBuckets[vc2iB]:
						if not arrLandBoxes[intK].intersects(rctShape):
							continue
						var pckPart: PackedVector2Array = CityGeom.clip_convex(objData.arrLandPieces[intK], pckShape)
						if pckPart.size() >= 3 and absf(CityGeom.area(pckPart)) > 0.05:
							objData.arrParkPieces.append(pckPart)


## Small squares along each side of a coarse one.
const INT_SUB: int = 4
## Bucket size for finding land pieces near a band shape, metres.
const FLT_BUCKET: float = 24.0
## No park band within this distance of where a bridge lands (the road goes on there).
const FLT_BRIDGE_CLEAR: float = 22.0


static func _box(pckPoly: PackedVector2Array) -> Rect2:
	var rctOut: Rect2 = Rect2(pckPoly[0], Vector2.ZERO)
	for vc2P: Vector2 in pckPoly:
		rctOut = rctOut.expand(vc2P)
	return rctOut


## The grid samples (cached) and the output.
class Tracer:
	extends RefCounted
	var objData: CityCellData
	var objRegion: CityRegion
	var fltFine: float = 6.0
	var intSub: int = 4
	## Every shoreline segment found (also just outside the outline), as pairs of points.
	var pckAllShore: PackedVector2Array = PackedVector2Array()
	var dicWet: Dictionary[Vector2i, bool] = {}
	var dicMixed: Dictionary[Vector2i, bool] = {}

	func _init(objDataIn: CityCellData, objRegionIn: CityRegion, fltFineIn: float, intSubIn: int) -> void:
		objData = objDataIn
		objRegion = objRegionIn
		fltFine = fltFineIn
		intSub = intSubIn

	## True if the shore crosses the edge of coarse square (cx, cz) (cached).
	func mixed(intCx: int, intCz: int) -> bool:
		var vc2iKey: Vector2i = Vector2i(intCx, intCz)
		if dicMixed.has(vc2iKey):
			return dicMixed[vc2iKey]
		var intI0: int = intCx * intSub
		var intJ0: int = intCz * intSub
		var bolFirst: bool = wet(intI0, intJ0)
		var bolMixed: bool = false
		for intK: int in range(intSub):
			if wet(intI0 + intK, intJ0) != bolFirst or wet(intI0 + intSub, intJ0 + intK) != bolFirst \
					or wet(intI0 + intSub - intK, intJ0 + intSub) != bolFirst or wet(intI0, intJ0 + intSub - intK) != bolFirst:
				bolMixed = true
				break
		dicMixed[vc2iKey] = bolMixed
		return bolMixed

	## Fine grid point (i, j) in the cell's local metres.
	func point(intI: int, intJ: int) -> Vector2:
		return Vector2(float(intI) * fltFine - objData.fltOriginX, float(intJ) * fltFine - objData.fltOriginZ)

	func wet(intI: int, intJ: int) -> bool:
		var vc2iKey: Vector2i = Vector2i(intI, intJ)
		if dicWet.has(vc2iKey):
			return dicWet[vc2iKey]
		var bolWet: bool = objRegion.is_water(float(intI) * fltFine, float(intJ) * fltFine)
		dicWet[vc2iKey] = bolWet
		return bolWet

	## A square intSize fine steps wide from fine point (i, j), winding the CityGeom way.
	func square(intI: int, intJ: int, intSize: int) -> PackedVector2Array:
		return PackedVector2Array([point(intI, intJ), point(intI + intSize, intJ), point(intI + intSize, intJ + intSize), point(intI, intJ + intSize)])

	## True if the square may overlap the district (its box against the outline's box, then
	## a corner inside or an outline point inside).
	func square_touches(intI: int, intJ: int, intSize: int) -> bool:
		var pckSquare: PackedVector2Array = square(intI, intJ, intSize)
		for vc2P: Vector2 in pckSquare:
			if CityGeom.contains_convex(objData.pckPolygon, vc2P):
				return true
		var rctSquare: Rect2 = Rect2(pckSquare[0], pckSquare[2] - pckSquare[0])
		for vc2P: Vector2 in objData.pckPolygon:
			if rctSquare.has_point(vc2P):
				return true
		# Crossed by an edge with no corner inside either way.
		return CityGeom.clip_convex(pckSquare, objData.pckPolygon).size() >= 3

	## A land piece, clipped to the outline if it isn't wholly inside.
	func add_land(pckPiece: PackedVector2Array) -> void:
		var bolInside: bool = true
		for vc2P: Vector2 in pckPiece:
			if not CityGeom.contains_convex(objData.pckPolygon, vc2P):
				bolInside = false
				break
		var pckOut: PackedVector2Array = pckPiece if bolInside else CityGeom.clip_convex(pckPiece, objData.pckPolygon)
		if pckOut.size() >= 3 and absf(CityGeom.area(pckOut)) > 0.05:
			objData.arrLandPieces.append(pckOut)

	## One small square: its land part (bolLand), and the shore across it.
	func fine_square(intI: int, intJ: int, bolLand: bool) -> void:
		var arrCorners: Array[Vector2i] = [Vector2i(intI, intJ), Vector2i(intI + 1, intJ), Vector2i(intI + 1, intJ + 1), Vector2i(intI, intJ + 1)]
		var arrWet: Array[bool] = []
		var intWet: int = 0
		for vc2iC: Vector2i in arrCorners:
			var bolWet: bool = wet(vc2iC.x, vc2iC.y)
			arrWet.append(bolWet)
			if bolWet:
				intWet += 1
		if intWet == 4:
			return
		if intWet == 0:
			if bolLand:
				add_land(square(intI, intJ, 1))
			return
		# Walk round the square: dry corners, and the shore where an edge changes.
		var pckLand: PackedVector2Array = PackedVector2Array()
		var arrCross: Array[bool] = []
		for intK: int in range(4):
			var intN: int = (intK + 1) % 4
			if not arrWet[intK]:
				pckLand.append(point(arrCorners[intK].x, arrCorners[intK].y))
				arrCross.append(false)
			if arrWet[intK] != arrWet[intN]:
				pckLand.append(crossing(arrCorners[intK], arrCorners[intN]))
				arrCross.append(true)
		if bolLand:
			add_land(pckLand)
		var intCount: int = pckLand.size()
		for intK: int in range(intCount):
			var intN: int = (intK + 1) % intCount
			if not (arrCross[intK] and arrCross[intN]):
				continue
			var vc2P: Vector2 = pckLand[intK]
			var vc2Q: Vector2 = pckLand[intN]
			if vc2P.distance_squared_to(vc2Q) < 0.0001:
				continue
			pckAllShore.append(vc2P)
			pckAllShore.append(vc2Q)
			if bolLand and CityGeom.contains_convex(objData.pckPolygon, (vc2P + vc2Q) * 0.5):
				objData.pckShore.append(vc2P)
				objData.pckShore.append(vc2Q)

	## Where the shore crosses the edge between two neighbouring grid points (one wet, one
	## dry), found by halving. Always worked from the lower point, so both squares sharing
	## the edge get exactly the same point.
	func crossing(vc2iA: Vector2i, vc2iB: Vector2i) -> Vector2:
		var vc2iLo: Vector2i = vc2iA
		var vc2iHi: Vector2i = vc2iB
		if vc2iB.y < vc2iA.y or (vc2iB.y == vc2iA.y and vc2iB.x < vc2iA.x):
			vc2iLo = vc2iB
			vc2iHi = vc2iA
		var bolLoWet: bool = wet(vc2iLo.x, vc2iLo.y)
		var fltLoX: float = float(vc2iLo.x) * fltFine
		var fltLoZ: float = float(vc2iLo.y) * fltFine
		var fltDx: float = float(vc2iHi.x - vc2iLo.x) * fltFine
		var fltDz: float = float(vc2iHi.y - vc2iLo.y) * fltFine
		var fltA: float = 0.0
		var fltB: float = 1.0
		for intStep: int in range(4):
			var fltMid: float = (fltA + fltB) * 0.5
			var bolMidWet: bool = objRegion.is_water(fltLoX + fltDx * fltMid, fltLoZ + fltDz * fltMid)
			if bolMidWet == bolLoWet:
				fltA = fltMid
			else:
				fltB = fltMid
		var fltT: float = (fltA + fltB) * 0.5
		return Vector2(fltLoX + fltDx * fltT - objData.fltOriginX, fltLoZ + fltDz * fltT - objData.fltOriginZ)
