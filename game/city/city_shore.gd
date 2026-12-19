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
## edge found by halving to about 40 cm. Squares next to those are split too, so the park band
## is traced finely: a small square is park if water is within fltParkWidth of it (by the
## grid's own samples) and no bridge lands nearby. Everything is clipped to the district's
## outline, and each shoreline segment belongs to the district its middle is in.


## Fills objData.arrLandPieces, objData.arrParkPieces and objData.pckShore.
static func build(objData: CityCellData, objRegion: CityRegion, fltCoarse: float, intSub: int, fltParkWidth: float) -> void:
	var fltFine: float = fltCoarse / float(intSub)
	var pckPoly: PackedVector2Array = objData.pckPolygon
	var rctBox: Rect2 = Rect2(pckPoly[0], Vector2.ZERO)
	for vc2P: Vector2 in pckPoly:
		rctBox = rctBox.expand(vc2P)
	var intX0: int = floori((objData.fltOriginX + rctBox.position.x) / fltCoarse)
	var intX1: int = floori((objData.fltOriginX + rctBox.end.x) / fltCoarse)
	var intZ0: int = floori((objData.fltOriginZ + rctBox.position.y) / fltCoarse)
	var intZ1: int = floori((objData.fltOriginZ + rctBox.end.y) / fltCoarse)
	var objTracer: Tracer = Tracer.new(objData, objRegion, fltFine, intSub)
	objTracer.intParkCells = ceili(fltParkWidth / fltFine)
	# A coarse square near the shore is split even if it is all land, so the park band is
	# traced finely: as many squares out as the band is wide.
	var intNear: int = 1 + floori(fltParkWidth / fltCoarse)
	for intCz: int in range(intZ0, intZ1 + 1):
		for intCx: int in range(intX0, intX1 + 1):
			var intI0: int = intCx * intSub
			var intJ0: int = intCz * intSub
			# Skip squares wholly outside the outline.
			if not objTracer.square_touches(intI0, intJ0, intSub):
				continue
			var bolSplit: bool = false
			for intDz: int in range(-intNear, intNear + 1):
				for intDx: int in range(-intNear, intNear + 1):
					if objTracer.mixed(intCx + intDx, intCz + intDz):
						bolSplit = true
			if not bolSplit:
				if not objTracer.wet(intI0, intJ0):
					objTracer.add_land(objTracer.square(intI0, intJ0, intSub), false)
				continue
			for intB: int in range(intSub):
				for intA: int in range(intSub):
					objTracer.fine_square(intI0 + intA, intJ0 + intB)


## The grid samples (cached) and the output.
class Tracer:
	extends RefCounted
	var objData: CityCellData
	var objRegion: CityRegion
	var fltFine: float = 6.0
	var intSub: int = 4
	## A small square is park if water is within this many grid steps of its corners.
	var intParkCells: int = 2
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

	## True if a small square from fine point (i, j) is in the park band: water within
	## intParkCells grid steps, and no bridge landing close by.
	func is_park(intI: int, intJ: int) -> bool:
		var bolNear: bool = false
		for intDj: int in range(-intParkCells, intParkCells + 2):
			for intDi: int in range(-intParkCells, intParkCells + 2):
				if wet(intI + intDi, intJ + intDj):
					bolNear = true
					break
			if bolNear:
				break
		if not bolNear:
			return false
		var vc2Mid: Vector2 = point(intI, intJ) + Vector2(fltFine, fltFine) * 0.5
		for vc2End: Vector2 in objData.pckBridgeEnds:
			if vc2End.distance_to(vc2Mid) < 22.0:
				return false
		return true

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

	## A land piece (or park piece), clipped to the outline if it isn't wholly inside.
	func add_land(pckPiece: PackedVector2Array, bolPark: bool) -> void:
		var bolInside: bool = true
		for vc2P: Vector2 in pckPiece:
			if not CityGeom.contains_convex(objData.pckPolygon, vc2P):
				bolInside = false
				break
		var pckOut: PackedVector2Array = pckPiece if bolInside else CityGeom.clip_convex(pckPiece, objData.pckPolygon)
		if pckOut.size() >= 3 and absf(CityGeom.area(pckOut)) > 0.05:
			if bolPark:
				objData.arrParkPieces.append(pckOut)
			else:
				objData.arrLandPieces.append(pckOut)

	## One small square: its land part, and the shore across it.
	func fine_square(intI: int, intJ: int) -> void:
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
		var bolPark: bool = is_park(intI, intJ)
		if intWet == 0:
			add_land(square(intI, intJ, 1), bolPark)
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
		add_land(pckLand, bolPark)
		var intCount: int = pckLand.size()
		for intK: int in range(intCount):
			var intN: int = (intK + 1) % intCount
			if not (arrCross[intK] and arrCross[intN]):
				continue
			var vc2P: Vector2 = pckLand[intK]
			var vc2Q: Vector2 = pckLand[intN]
			if vc2P.distance_squared_to(vc2Q) < 0.0001:
				continue
			if CityGeom.contains_convex(objData.pckPolygon, (vc2P + vc2Q) * 0.5):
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
