class_name CitySeaWall
extends RefCounted
## The giant sea wall (docs/DESIGN.md "Highways and walls", CitySettings.bolSeaWall): in a
## walled city, a wall as big as the others that follows the coast, standing in the water just
## off it. Pure data, safe on worker threads; CityWallMesh draws it.
##
## The wall is a band between two contour lines of a blurred map of the sea, so it is smooth,
## about as thick everywhere, and the same whichever district asks. The blur makes the contours
## distances from the coast: FLT_NEAR is about 14 m out, FLT_FAR about 44 m. Bodies of water
## under INT_SEA_MIN lattice squares count as land (lakes get no wall) and islands that small
## count as sea (the wall doesn't wrap round them).
##
## It is worked out on a world grid of FLT_STEP squares, each cut into two triangles; a
## district draws the squares whose middle is inside it.

const FLT_STEP: float = 20.0
## The blur, in grid steps (35 m), and how far it reaches.
const FLT_SIGMA: float = 1.75
const INT_BLUR: int = 4
const FLT_NEAR: float = 0.655
const FLT_FAR: float = 0.896
## Lakes and islands are told by flooding a coarser grid of this many metres: smaller than
## INT_SEA_MIN squares (9 square km) and they don't count.
const FLT_BODY_STEP: float = 50.0
const INT_SEA_MIN: int = 3600
## A loop wall runs on this far past the shore to join the sea wall, metres.
const FLT_REACH: float = 45.0
## Openings: this much room over a bridge's deck, and either side of it, metres.
const FLT_HEADROOM: float = 9.5
const FLT_SIDEROOM: float = 2.0
const INT_CACHE_MAX: int = 200000


## One flat piece of the wall.
class Piece:
	extends RefCounted
	## Its outline in the district's metres, each corner's height at the top, and how far up
	## the sea map it is there (FLT_NEAR on the face to the land, FLT_FAR on the one to the sea).
	var pckPoly: PackedVector2Array = PackedVector2Array()
	var pckTop: PackedFloat32Array = PackedFloat32Array()
	var pckSea: PackedFloat32Array = PackedFloat32Array()
	## Its underside where a bridge passes through (-INF: it stands on the sea bed).
	var fltUnder: float = -INF
	## Out to sea.
	var vc2Out: Vector2
	## Its grid square, for things spaced out along the wall.
	var vc2iSquare: Vector2i


## A way through for a bridge: its outline (convex), and the height kept clear under the wall.
class Opening:
	extends RefCounted
	var pckPoly: PackedVector2Array
	var fltUnder: float = 0.0


var objHighways: CityHighways
var objMutex: Mutex = Mutex.new()
## Coarse grid point -> 1: in a small lake or on a small island, 2: in something bigger.
var dicBody: Dictionary[Vector2i, int] = {}


func _init(objHighwaysIn: CityHighways) -> void:
	objHighways = objHighwaysIn


func enabled() -> bool:
	return objHighways.walled() and objHighways.resSettings.bolSeaWall


# ---------------------------------------------------------------- sea and land

## True if a world point is sea: water, but not a lake, or an island too small to count.
func is_sea(fltX: float, fltZ: float) -> bool:
	var bolWet: bool = objHighways.objRegion.is_water(fltX, fltZ)
	# The nearest coarse grid point of the same kind tells what it belongs to.
	var intX: int = floori(fltX / FLT_BODY_STEP)
	var intZ: int = floori(fltZ / FLT_BODY_STEP)
	var fltBest: float = INF
	var vc2iBest: Vector2i = Vector2i.ZERO
	for intDz: int in range(2):
		for intDx: int in range(2):
			var vc2iAt: Vector2i = Vector2i(intX + intDx, intZ + intDz)
			var fltD: float = Vector2(float(vc2iAt.x) * FLT_BODY_STEP - fltX, float(vc2iAt.y) * FLT_BODY_STEP - fltZ).length()
			if fltD < fltBest and _wet(vc2iAt) == bolWet:
				fltBest = fltD
				vc2iBest = vc2iAt
	if fltBest < INF and _small_body(vc2iBest, bolWet):
		return not bolWet
	return bolWet


func _wet(vc2iAt: Vector2i) -> bool:
	return objHighways.objRegion.is_water(float(vc2iAt.x) * FLT_BODY_STEP, float(vc2iAt.y) * FLT_BODY_STEP)


## Floods the lake or island a coarse grid point is part of until it ends or is big enough.
func _small_body(vc2iAt: Vector2i, bolWet: bool) -> bool:
	objMutex.lock()
	var intKnown: int = dicBody.get(vc2iAt, 0)
	objMutex.unlock()
	if intKnown != 0:
		return intKnown == 1
	var dicSeen: Dictionary[Vector2i, bool] = {vc2iAt: true}
	var arrIn: Array[Vector2i] = [vc2iAt]
	var intNext: int = 0
	var intKind: int = 1
	while intNext < arrIn.size() and intKind == 1:
		var vc2iHere: Vector2i = arrIn[intNext]
		intNext += 1
		if arrIn.size() > INT_SEA_MIN:
			intKind = 2
		for vc2iStep: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var vc2iTo: Vector2i = vc2iHere + vc2iStep
			if dicSeen.has(vc2iTo):
				continue
			dicSeen[vc2iTo] = true
			if _wet(vc2iTo) != bolWet:
				continue
			arrIn.append(vc2iTo)
			objMutex.lock()
			var intThere: int = dicBody.get(vc2iTo, 0)
			objMutex.unlock()
			if intThere == 2:
				intKind = 2 # Part of something already known to be big.
				break
	objMutex.lock()
	if dicBody.size() > INT_CACHE_MAX:
		dicBody.clear()
	for vc2iIn: Vector2i in arrIn:
		dicBody[vc2iIn] = intKind
	objMutex.unlock()
	return intKind == 1


# ---------------------------------------------------------------- the wall in one district

## The pieces of wall a district draws. arrOpenings is filled with the ways through it.
func pieces(objData: CityCellData, arrOpenings: Array[Opening]) -> Array[Piece]:
	var arrOut: Array[Piece] = []
	var rctBox: Rect2 = CityHighwayStreets.box(objData.pckPolygon)
	var intX0: int = floori((objData.fltOriginX + rctBox.position.x) / FLT_STEP)
	var intX1: int = floori((objData.fltOriginX + rctBox.end.x) / FLT_STEP)
	var intZ0: int = floori((objData.fltOriginZ + rctBox.position.y) / FLT_STEP)
	var intZ1: int = floori((objData.fltOriginZ + rctBox.end.y) / FLT_STEP)
	if not _coast_near(intX0 - INT_BLUR, intX1 + INT_BLUR + 1, intZ0 - INT_BLUR, intZ1 + INT_BLUR + 1):
		return arrOut
	# The sea map, blurred along x then z.
	var intW: int = intX1 - intX0 + 2
	var intH: int = intZ1 - intZ0 + 2
	var intWide: int = intW + INT_BLUR * 2
	var intTall: int = intH + INT_BLUR * 2
	var pckRaw: PackedFloat32Array = PackedFloat32Array()
	for intZ: int in range(intTall):
		for intX: int in range(intWide):
			pckRaw.append(1.0 if is_sea(float(intX0 - INT_BLUR + intX) * FLT_STEP, float(intZ0 - INT_BLUR + intZ) * FLT_STEP) else 0.0)
	var pckWeight: PackedFloat32Array = PackedFloat32Array()
	var fltTotal: float = 0.0
	for intK: int in range(-INT_BLUR, INT_BLUR + 1):
		pckWeight.append(exp(-0.5 * float(intK * intK) / (FLT_SIGMA * FLT_SIGMA)))
		fltTotal += pckWeight[pckWeight.size() - 1]
	var pckRows: PackedFloat32Array = PackedFloat32Array()
	for intZ: int in range(intTall):
		for intX: int in range(intW):
			var fltSum: float = 0.0
			for intK: int in range(INT_BLUR * 2 + 1):
				fltSum += pckRaw[intZ * intWide + intX + intK] * pckWeight[intK]
			pckRows.append(fltSum / fltTotal)
	var pckSea: PackedFloat32Array = PackedFloat32Array()
	for intZ: int in range(intH):
		for intX: int in range(intW):
			var fltSum: float = 0.0
			for intK: int in range(INT_BLUR * 2 + 1):
				fltSum += pckRows[(intZ + intK) * intW + intX] * pckWeight[intK]
			pckSea.append(fltSum / fltTotal)
	var bolLooked: bool = false
	for intZ: int in range(intH - 1):
		for intX: int in range(intW - 1):
			var arrSea: Array[float] = [pckSea[intZ * intW + intX], pckSea[intZ * intW + intX + 1], pckSea[(intZ + 1) * intW + intX + 1], pckSea[(intZ + 1) * intW + intX]]
			if arrSea.max() <= FLT_NEAR or arrSea.min() >= FLT_FAR:
				continue
			var arrAt: Array[Vector2] = []
			var arrTop: Array[float] = []
			for vc2iStep: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				arrAt.append(Vector2(float(intX0 + intX + vc2iStep.x) * FLT_STEP - objData.fltOriginX, float(intZ0 + intZ + vc2iStep.y) * FLT_STEP - objData.fltOriginZ))
			if not CityGeom.contains_convex(objData.pckPolygon, (arrAt[0] + arrAt[2]) * 0.5):
				continue
			if not bolLooked:
				bolLooked = true
				arrOpenings.append_array(openings(objData))
			for vc2At: Vector2 in arrAt:
				arrTop.append(top_at(objData.fltOriginX + vc2At.x, objData.fltOriginZ + vc2At.y))
			for arrTri: Array in [[0, 1, 2], [0, 2, 3]]:
				_triangle(arrAt, arrSea, arrTop, arrTri, Vector2i(intX0 + intX, intZ0 + intZ), arrOpenings, arrOut)
	return arrOut


## How high the wall stands at a world point (the loop walls' height, so they meet).
func top_at(fltX: float, fltZ: float) -> float:
	return objHighways.wall_base(fltX, fltZ) + objHighways.wall_height(fltX, fltZ)


## A quick look at every fifth grid point: true if some are wet and some dry.
func _coast_near(intX0: int, intX1: int, intZ0: int, intZ1: int) -> bool:
	var bolWet: bool = false
	var bolDry: bool = false
	for intZ: int in range(intZ0, intZ1 + 5, 5):
		for intX: int in range(intX0, intX1 + 5, 5):
			if objHighways.objRegion.is_water(float(intX) * FLT_STEP, float(intZ) * FLT_STEP):
				bolWet = true
			else:
				bolDry = true
			if bolWet and bolDry:
				return true
	return false


## The part of a triangle between the two contours, cut up where bridges pass.
func _triangle(arrAt: Array[Vector2], arrSea: Array[float], arrTop: Array[float], arrTri: Array, vc2iSquare: Vector2i, arrOpenings: Array[Opening], arrOut: Array[Piece]) -> void:
	# Corners as Vector4(x, z, sea, top): all of it changes evenly over the triangle.
	var arrPoly: Array[Vector4] = []
	for intC: int in arrTri:
		arrPoly.append(Vector4(arrAt[intC].x, arrAt[intC].y, arrSea[intC], arrTop[intC]))
	var vc2Ab: Vector2 = Vector2(arrPoly[1].x - arrPoly[0].x, arrPoly[1].y - arrPoly[0].y)
	var vc2Ac: Vector2 = Vector2(arrPoly[2].x - arrPoly[0].x, arrPoly[2].y - arrPoly[0].y)
	var fltDet: float = vc2Ab.cross(vc2Ac)
	var vc4B: Vector4 = arrPoly[1] - arrPoly[0]
	var vc4C: Vector4 = arrPoly[2] - arrPoly[0]
	var vc4First: Vector4 = arrPoly[0]
	arrPoly = _clip(_clip(arrPoly, FLT_NEAR, 1.0), FLT_FAR, -1.0)
	if arrPoly.size() < 3:
		return
	var pckPoly: PackedVector2Array = PackedVector2Array()
	for vc4P: Vector4 in arrPoly:
		pckPoly.append(Vector2(vc4P.x, vc4P.y))
	# [outline, underside]
	var arrParts: Array = [[pckPoly, -INF]]
	for objOpening: Opening in arrOpenings:
		var arrNext: Array = []
		for arrPart: Array in arrParts:
			var arrInside: Array[PackedVector2Array] = Geometry2D.intersect_polygons(arrPart[0], objOpening.pckPoly)
			if arrInside.is_empty():
				arrNext.append(arrPart)
				continue
			for pckIn: PackedVector2Array in arrInside:
				arrNext.append([pckIn, maxf(arrPart[1], objOpening.fltUnder)])
			for pckOut: PackedVector2Array in Geometry2D.clip_polygons(arrPart[0], objOpening.pckPoly):
				for pckConvex: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(pckOut):
					arrNext.append([pckConvex, arrPart[1]])
		arrParts = arrNext
	# The way the sea map rises.
	var vc2Out: Vector2 = Vector2(vc4B.z * vc2Ac.y - vc4C.z * vc2Ab.y, vc4C.z * vc2Ab.x - vc4B.z * vc2Ac.x) / fltDet
	for arrPart: Array in arrParts:
		var pckPart: PackedVector2Array = arrPart[0]
		if pckPart.size() < 3 or absf(CityGeom.area(pckPart)) < 0.01:
			continue
		var objPiece: Piece = Piece.new()
		objPiece.pckPoly = pckPart
		objPiece.fltUnder = arrPart[1]
		objPiece.vc2Out = vc2Out.normalized()
		objPiece.vc2iSquare = vc2iSquare
		for vc2P: Vector2 in pckPart:
			var vc2D: Vector2 = vc2P - Vector2(vc4First.x, vc4First.y)
			var fltB: float = vc2D.cross(vc2Ac) / fltDet
			var fltC: float = vc2Ab.cross(vc2D) / fltDet
			objPiece.pckSea.append(vc4First.z + vc4B.z * fltB + vc4C.z * fltC)
			objPiece.pckTop.append(vc4First.w + vc4B.w * fltB + vc4C.w * fltC)
		arrOut.append(objPiece)


## The part of a polygon where the sea map (z) is over fltLevel (fltSign 1) or under it (-1).
static func _clip(arrPoly: Array[Vector4], fltLevel: float, fltSign: float) -> Array[Vector4]:
	var arrOut: Array[Vector4] = []
	for intI: int in range(arrPoly.size()):
		var vc4A: Vector4 = arrPoly[intI]
		var vc4B: Vector4 = arrPoly[(intI + 1) % arrPoly.size()]
		var fltA: float = (vc4A.z - fltLevel) * fltSign
		var fltB: float = (vc4B.z - fltLevel) * fltSign
		if fltA >= 0.0:
			arrOut.append(vc4A)
		if (fltA > 0.0 and fltB < 0.0) or (fltA < 0.0 and fltB > 0.0):
			arrOut.append(vc4A.lerp(vc4B, fltA / (fltA - fltB)))
	return arrOut


# ---------------------------------------------------------------- ways through

## The openings bridges need in or near a district: the street bridges over its water and along
## its borders (whichever district draws them), and the highways with their ramps and interchanges.
func openings(objData: CityCellData) -> Array[Opening]:
	var arrOut: Array[Opening] = []
	for objRoad: CityCellData.Road in objHighways.objLayout.bridges_near(objData, 60.0):
		# In short lengths, as the deck climbs.
		var intParts: int = maxi(1, ceili(objRoad.length() / 16.0))
		for intI: int in range(intParts):
			var fltS0: float = objRoad.length() * float(intI) / float(intParts)
			var fltS1: float = objRoad.length() * float(intI + 1) / float(intParts)
			arrOut.append(_opening(objRoad.vc2A + objRoad.direction() * fltS0, objRoad.vc2A + objRoad.direction() * fltS1, objRoad.fltWidth * 0.5 + 3.0,
				maxf(objRoad.height_at(fltS0), objRoad.height_at(fltS1))))
	var rctNear: Rect2 = CityHighwayStreets.box(objData.pckPolygon).grow(60.0)
	for arrNear: Array in objData.arrRoutes:
		var objRoute: CityHighways.Route = arrNear[0]
		var vc2Shift: Vector2 = arrNear[1]
		if objRoute.bolWall:
			continue
		for intK: int in range(objRoute.pckC.size() - 1):
			if rctNear.has_point(objRoute.pckC[intK] + vc2Shift):
				var bolRamp: bool = objHighways.own_walls() and objRoute.ramp_u(objRoute.pckS[intK]) < CityHighways.FLT_RAMP_ZONE
				arrOut.append(_opening(objRoute.pckC[intK] + vc2Shift, objRoute.pckC[intK + 1] + vc2Shift, objRoute.fltHalf + (CityHighways.FLT_RAMP_WIDTH + 2.0 if bolRamp else 0.0),
					maxf(maxf(objRoute.pckTopR[intK], objRoute.pckTopL[intK]), maxf(objRoute.pckTopR[intK + 1], objRoute.pckTopL[intK + 1]))))
	if not objHighways.own_walls():
		return arrOut
	for arrNear: Array in objData.arrInterchanges:
		var objX: CityHighways.Interchange = arrNear[0]
		var vc2Shift: Vector2 = arrNear[1]
		if objX.bolWall:
			continue
		for objLink: CityHighways.Link in objX.arrLinks:
			for intK: int in range(objLink.pckC.size() - 1):
				if rctNear.has_point(objLink.pckC[intK] + vc2Shift):
					arrOut.append(_opening(objLink.pckC[intK] + vc2Shift, objLink.pckC[intK + 1] + vc2Shift, objLink.fltWidth * 0.5 + CityHighways.FLT_PARAPET, maxf(objLink.pckTop[intK], objLink.pckTop[intK + 1])))
	return arrOut


static func _opening(vc2A: Vector2, vc2B: Vector2, fltHalf: float, fltDeck: float) -> Opening:
	var objOpening: Opening = Opening.new()
	# A bit over its ends: on a bend the next one would leave a sliver of wall between them.
	var vc2D: Vector2 = (vc2B - vc2A).normalized() * 0.6
	var vc2N: Vector2 = CityHighways.right_of(vc2D.normalized()) * (fltHalf + FLT_SIDEROOM)
	objOpening.pckPoly = CityGeom.positive(PackedVector2Array([vc2A - vc2D - vc2N, vc2B + vc2D - vc2N, vc2B + vc2D + vc2N, vc2A - vc2D + vc2N]))
	objOpening.fltUnder = fltDeck + FLT_HEADROOM
	return objOpening


## Takes away the piers on the sea: the wall stands where they would be.
func clear_piers(objData: CityCellData) -> void:
	var arrPiers: Array[CityCellData.Pier] = []
	for objPier: CityCellData.Pier in objData.arrPiers:
		var vc2At: Vector2 = objPier.vc2Root + objPier.vc2Dir * objPier.fltLength * 0.5
		if not is_sea(objData.fltOriginX + vc2At.x, objData.fltOriginZ + vc2At.y):
			arrPiers.append(objPier)
	objData.arrPiers = arrPiers
