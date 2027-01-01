class_name CityFlora
extends RefCounted
## Placeholder trees and bushes (M4b, bubble_city/docs/DESIGN.md 3.6), put into the cell's MultiMeshes
## (CityInstances) on a worker thread. Where each one goes comes from the city seed and its
## place only, so it is the same on every visit.
##
## In the city, each green area (a park or courtyard lot, an 80 m stretch of the shore park, a
## 50 m patch of shore district lawn) picks a mix: full, edges only, one or two trees, or none.
## Out past the city, CityForest's rules (moisture, height, tree line, slope) decide.
## Trees keep off roads, footpaths, car parks, highways, stair holes and buildings, and stand on
## the ground (CityMeshBuilder.instance lifts them). They have no collision.

enum Mix { NONE, FEW, EDGES, FULL }

## Shares of green areas that are bare, have one or two trees, or have trees round the edges
## (the rest are full).
const FLT_SHARE_NONE: float = 0.2
const FLT_SHARE_FEW: float = 0.25
const FLT_SHARE_EDGES: float = 0.3
## Spacing of the planting grid in full areas and along edges, metres.
const FLT_SPACING: float = 6.0
## How far trees and bushes keep inside a park or courtyard lot's edge, metres.
const FLT_TREE_INSET: float = 2.2
const FLT_BUSH_INSET: float = 0.9
const FLT_SHORE_PATCH: float = 80.0
const FLT_LAWN_PATCH: float = 50.0
const FLT_LAWN_SPACING: float = 8.0
## Out in the country: the planting grid, and how far from the cell's outline (a built
## neighbour draws its half of a border road there), metres.
const FLT_WILD_SPACING: float = 11.0
const FLT_WILD_MARGIN: float = 14.0


## One cell's planting: where nothing may grow, and the builder the instances go through.
class Plot:
	extends RefCounted
	var objData: CityCellData
	var objOut: CityMeshBuilder
	var intSeed: int = 0
	var arrHighways: Array[PackedVector2Array] = []


static func build(objData: CityCellData, objOut: CityMeshBuilder) -> void:
	if objOut.objInstances == null or CityGen.objLayout == null:
		return
	var objPlot: Plot = Plot.new()
	objPlot.objData = objData
	objPlot.objOut = objOut
	objPlot.intSeed = CityGen.objLayout.intLayoutSeed
	objPlot.arrHighways = CityHighwayStreets.keep_out(objData, CityGen.objLayout.objHighways)
	if objData.bolBuilt:
		_lots(objPlot)
		CityGraveyardMesh.trees(objData, objOut)
		if objData.bolShore:
			_shore_park(objPlot)
			_lawns(objPlot)
	else:
		_wild(objPlot)
		if objData.objFields != null:
			for vc2At: Vector2 in CityFieldsMesh.tree_spots(objData.objFields):
				_plant(objPlot, vc2At, 0.0, false)


static func _roll(objPlot: Plot, intSalt: int, vc2At: Vector2) -> float:
	var intX: int = roundi((objPlot.objData.fltOriginX + vc2At.x) * 4.0)
	var intZ: int = roundi((objPlot.objData.fltOriginZ + vc2At.y) * 4.0)
	return CitySettings.rand01([objPlot.intSeed, intSalt, intX, intZ])


static func _mix(fltRoll: float) -> Mix:
	if fltRoll < FLT_SHARE_NONE:
		return Mix.NONE
	if fltRoll < FLT_SHARE_NONE + FLT_SHARE_FEW:
		return Mix.FEW
	if fltRoll < FLT_SHARE_NONE + FLT_SHARE_FEW + FLT_SHARE_EDGES:
		return Mix.EDGES
	return Mix.FULL


## The mix of the fltPatch metre square of the world that vc2At is in.
static func _patch_mix(objPlot: Plot, intSalt: int, vc2At: Vector2, fltPatch: float) -> Mix:
	var intX: int = floori((objPlot.objData.fltOriginX + vc2At.x) / fltPatch)
	var intZ: int = floori((objPlot.objData.fltOriginZ + vc2At.y) / fltPatch)
	return _mix(CitySettings.rand01([objPlot.intSeed, intSalt, intX, intZ]))


## One plant at vc2At, fltY over the ground: a bush, or a broadleaf or pine tree, with its own
## size, turn and shade.
static func _plant(objPlot: Plot, vc2At: Vector2, fltY: float, bolBush: bool) -> void:
	var fltSize: float = 0.75 + _roll(objPlot, 71, vc2At) * 0.5
	var fltTurn: float = _roll(objPlot, 72, vc2At) * TAU
	var fltShade: float = 0.8 + _roll(objPlot, 73, vc2At) * 0.35
	var strKind: String = CityInstanceKinds.BUSH
	if not bolBush:
		strKind = CityInstanceKinds.PINE if _roll(objPlot, 74, vc2At) < 0.3 else CityInstanceKinds.BROADLEAF
	var xfAt: Transform3D = Transform3D(Basis(Vector3.UP, fltTurn).scaled(Vector3.ONE * fltSize), Vector3(vc2At.x, fltY, vc2At.y))
	objPlot.objOut.instance(strKind, xfAt, Color(fltShade, fltShade, fltShade, 1.0))


static func _in_any(vc2At: Vector2, arrAreas: Array[PackedVector2Array]) -> bool:
	for pckArea: PackedVector2Array in arrAreas:
		if Geometry2D.is_point_in_polygon(vc2At, pckArea):
			return true
	return false


## True where a drain trench or a subway stair comes up (or right beside it).
static func _on_hole(objPlot: Plot, vc2At: Vector2) -> bool:
	var pckSpot: PackedVector2Array = CityGeom.circle(vc2At, 1.5, 4)
	var arrLeft: Array[PackedVector2Array] = CitySewer.carve(objPlot.objData, [pckSpot] as Array[PackedVector2Array])
	return arrLeft.size() != 1 or arrLeft[0] != pckSpot


# ---------------------------------------------------------------- parks and courtyards

static func _lots(objPlot: Plot) -> void:
	var intBlock: int = 0
	for objBlock: CityCellData.Block in objPlot.objData.arrBlocks:
		intBlock += 1
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.intType == CityCellData.LotType.HOUSE:
				_yard(objPlot, objLot)
				continue
			if objLot.bolTrench or objLot.fltHeight > 0.0:
				continue
			if objLot.intType != CityCellData.LotType.PARK and objLot.intType != CityCellData.LotType.COURTYARD:
				continue
			var intMix: Mix = _mix(CitySettings.rand01([objPlot.objData.intSeed, 81, intBlock, objLot.intIndex]))
			# Courtyards are small and shut in: never a solid wood.
			if objLot.intType == CityCellData.LotType.COURTYARD and intMix == Mix.FULL:
				intMix = Mix.EDGES
			_lot(objPlot, objBlock, objLot, intMix)


## A house's yard: a tree or two in front, more at the back, and bushes under the front windows.
static func _yard(objPlot: Plot, objLot: CityCellData.Lot) -> void:
	var objHome: CityHomes.Home = CityHomes.home(objPlot.objData, objLot)
	if objHome == null:
		return
	# [x, z, how far it keeps from the house and the drive, whether it is a bush].
	var arrTry: Array[Array] = []
	for intI: int in range(2):
		arrTry.append([lerpf(objHome.fltX0 - 1.0, objHome.fltX1 + 1.0, objHome.roll(50 + intI)), lerpf(1.8, 3.2, objHome.roll(52 + intI)), 1.3, false])
	for intI: int in range(3):
		arrTry.append([lerpf(objHome.fltX0 - 1.0, objHome.fltX1 + 1.0, objHome.roll(54 + intI)), lerpf(objHome.fltRear + 1.9, objHome.depth() - 0.9, objHome.roll(57 + intI)), 1.5,
			objHome.roll(60 + intI) < 0.35])
	for fltX: float in [objHome.fltX0 - 1.9, objHome.fltX1 + 1.9]:
		arrTry.append([fltX, lerpf(objHome.fltFront + 1.0, objHome.fltRear, objHome.roll(63)), 1.0, true])
	for intI: int in range(4):
		var fltBy: float = objHome.fltFront + (CityHomes.FLT_WING if not objHome.bolKeys else 0.0) - 0.9
		arrTry.append([lerpf(objHome.fltX0, objHome.fltX1, (float(intI) + 0.5) / 4.0), minf(fltBy, objHome.fltFront - 0.8), 0.7, true])
	var arrDone: Array[Vector2] = []
	for arrOne: Array in arrTry:
		var fltX: float = arrOne[0]
		var fltZ: float = arrOne[1]
		var bolBush: bool = arrOne[3]
		var vc2At: Vector2 = objHome.spot(fltX, fltZ)
		if not objHome.is_clear(fltX, fltZ, float(arrOne[2])) or objHome.roll(roundi(fltX * 10.0) + 1000) < 0.25:
			continue
		if arrDone.any(func(vc2Other: Vector2) -> bool: return vc2Other.distance_to(vc2At) < (1.6 if bolBush else 4.0)):
			continue
		if _in_any(vc2At, objPlot.arrHighways) or _on_hole(objPlot, vc2At):
			continue
		arrDone.append(vc2At)
		_plant(objPlot, vc2At, CityBlockout.Y_SLAB + 0.05, bolBush)


static func _lot(objPlot: Plot, objBlock: CityCellData.Block, objLot: CityCellData.Lot, intMix: Mix) -> void:
	if intMix == Mix.NONE:
		return
	var pckTrees: PackedVector2Array = CityGeom.inset_convex(objLot.pckPolygon, FLT_TREE_INSET)
	var pckBushes: PackedVector2Array = CityGeom.inset_convex(objLot.pckPolygon, FLT_BUSH_INSET)
	var fltY: float = CityBlockout.Y_SLAB + 0.05
	var bolWet: bool = objBlock.bolWet and objPlot.objData.bolShore
	var arrSpots: Array[Vector2] = []
	var arrBushes: Array[bool] = []
	if intMix == Mix.FEW:
		if pckTrees.size() >= 3:
			var vc2Mid: Vector2 = CityGeom.centroid(pckTrees)
			var intCount: int = 1 if _roll(objPlot, 82, vc2Mid) < 0.5 else 2
			for intI: int in range(intCount):
				var intCorner: int = int(_roll(objPlot, 83 + intI, vc2Mid) * float(pckTrees.size())) % pckTrees.size()
				arrSpots.append(vc2Mid.lerp(pckTrees[intCorner], 0.2 + 0.6 * _roll(objPlot, 85 + intI, vc2Mid)))
				arrBushes.append(false)
	elif intMix == Mix.EDGES:
		var pckRing: PackedVector2Array = pckTrees
		for intI: int in range(pckRing.size()):
			var vc2A: Vector2 = pckRing[intI]
			var vc2B: Vector2 = pckRing[(intI + 1) % pckRing.size()]
			var intSteps: int = floori(vc2A.distance_to(vc2B) / FLT_SPACING)
			for intK: int in range(intSteps):
				var vc2At: Vector2 = vc2A.lerp(vc2B, (float(intK) + 0.5) / float(intSteps))
				arrSpots.append(vc2At)
				arrBushes.append(_roll(objPlot, 87, vc2At) < 0.35)
	else:
		var rctLot: Rect2 = CityHighwayStreets.box(pckBushes) if pckBushes.size() >= 3 else Rect2()
		var fltZ: float = rctLot.position.y + FLT_SPACING * 0.5
		while fltZ < rctLot.end.y:
			var fltX: float = rctLot.position.x + FLT_SPACING * 0.5
			while fltX < rctLot.end.x:
				var vc2At: Vector2 = Vector2(fltX, fltZ)
				vc2At += Vector2(_roll(objPlot, 88, vc2At) - 0.5, _roll(objPlot, 89, Vector2(fltZ, fltX)) - 0.5) * FLT_SPACING * 0.7
				var bolBush: bool = _roll(objPlot, 90, vc2At) < 0.3 or pckTrees.size() < 3 or not Geometry2D.is_point_in_polygon(vc2At, pckTrees)
				if Geometry2D.is_point_in_polygon(vc2At, pckBushes):
					arrSpots.append(vc2At)
					arrBushes.append(bolBush)
				fltX += FLT_SPACING
			fltZ += FLT_SPACING
	for intI: int in range(arrSpots.size()):
		var vc2At: Vector2 = arrSpots[intI]
		if _in_any(vc2At, objPlot.arrHighways) or _on_hole(objPlot, vc2At):
			continue
		if bolWet and not _in_any(vc2At, objPlot.objData.arrLandPieces):
			continue
		_plant(objPlot, vc2At, fltY, arrBushes[intI])


# ---------------------------------------------------------------- the shore

## How far vc2At is from the nearest stretch of shoreline, metres.
static func _shore_distance(objData: CityCellData, vc2At: Vector2) -> float:
	var fltBest: float = INF
	for intI: int in range(0, objData.pckShore.size() - 1, 2):
		fltBest = minf(fltBest, CityGeom.closest_on_segment(vc2At, objData.pckShore[intI], objData.pckShore[intI + 1]).distance_to(vc2At))
	return fltBest


## True where something stands on the shore park band: the band is laid over the roads' ends and
## the car parks' edges, so only what crosses or stands on it counts.
static func _on_band(objPlot: Plot, vc2At: Vector2) -> bool:
	var objData: CityCellData = objPlot.objData
	if objData.near_bridge_corridor(vc2At, vc2At, 2.0) or _in_any(vc2At, objPlot.arrHighways) or _in_any(vc2At, objData.arrVerges):
		return true
	for objPier: CityCellData.Pier in objData.arrPiers:
		if objPier.vc2Root.distance_to(vc2At) < objPier.fltWidth * 0.5 + 5.0:
			return true
	for objWay: CityShoreWays.WayOut in objData.arrWaysOut:
		if objWay.keeps_clear(vc2At):
			return true
	return _on_hole(objPlot, vc2At)


## True where a lawn spot is taken: anything on the band, a road or junction, a block, a car
## park or a traffic island.
static func _taken(objPlot: Plot, vc2At: Vector2) -> bool:
	var objData: CityCellData = objPlot.objData
	if _on_band(objPlot, vc2At):
		return true
	for arrRoads: Array[CityCellData.Road] in [objData.arrRoads, objData.arrVirtualRoads]:
		for objRoad: CityCellData.Road in arrRoads:
			if CityGeom.closest_on_segment(vc2At, objRoad.vc2A, objRoad.vc2B).distance_to(vc2At) < objRoad.fltWidth * 0.5 + 2.0:
				return true
	for arrJunctions: Array[CityCellData.Junction] in [objData.arrJunctions, objData.arrNearJunctions]:
		for objJunction: CityCellData.Junction in arrJunctions:
			if objJunction.vc2Position.distance_to(vc2At) < maxf(objJunction.fltRadius, 9.0) + 3.0:
				return true
	for objBlock: CityCellData.Block in objData.arrBlocks:
		if CityGeom.contains_convex(objBlock.pckPolygon, vc2At):
			return true
	for objPark: CityCellData.Parking in objData.arrParking:
		if Geometry2D.is_point_in_polygon(vc2At, objPark.pckPolygon):
			return true
	for pckIsland: PackedVector2Array in objData.arrIslands:
		if Geometry2D.is_point_in_polygon(vc2At, pckIsland):
			return true
	return false


## The park band along the water, inland of its footpath.
static func _shore_park(objPlot: Plot) -> void:
	var objData: CityCellData = objPlot.objData
	var fltNear: float = minf(CityStreets.FLT_FOOTPATH, objData.fltShoreParkWidth) + 1.2
	var fltFar: float = objData.fltShoreParkWidth - 0.8
	if fltFar <= fltNear:
		return
	for intI: int in range(0, objData.pckShore.size() - 1, 2):
		var vc2P: Vector2 = objData.pckShore[intI]
		var vc2Q: Vector2 = objData.pckShore[intI + 1]
		var fltLen: float = vc2P.distance_to(vc2Q)
		if fltLen < 0.01:
			continue
		var vc2Dir: Vector2 = (vc2Q - vc2P) / fltLen
		# Land is on the left of P -> Q, as in CityStreets._shore.
		var vc2In: Vector2 = Vector2(-vc2Dir.y, vc2Dir.x)
		var fltS: float = FLT_SPACING * 0.5
		while fltS < fltLen:
			var vc2On: Vector2 = vc2P + vc2Dir * fltS
			fltS += FLT_SPACING
			var intMix: Mix = _patch_mix(objPlot, 91, vc2On, FLT_SHORE_PATCH)
			if intMix == Mix.NONE or (intMix == Mix.FEW and _roll(objPlot, 92, vc2On) > 0.12):
				continue
			# Edges only: a single row along the inland kerb. Full: anywhere across the band.
			var fltIn: float = fltFar
			if intMix != Mix.EDGES:
				fltIn = lerpf(fltNear, fltFar, _roll(objPlot, 93, vc2On))
			var vc2At: Vector2 = vc2On + vc2In * fltIn
			if _shore_distance(objData, vc2At) < fltNear - 0.1 or not _in_any(vc2At, objData.arrLandPieces) or _on_band(objPlot, vc2At):
				continue
			_plant(objPlot, vc2At, CityStreets.Y_PARK, intMix == Mix.FULL and _roll(objPlot, 94, vc2At) < 0.35)


## The lawns left over in a shore district, between the paving and the park band.
static func _lawns(objPlot: Plot) -> void:
	var objData: CityCellData = objPlot.objData
	for pckPiece: PackedVector2Array in objData.arrLandPieces:
		var rctPiece: Rect2 = CityHighwayStreets.box(pckPiece)
		# A grid fixed to the cell, so pieces side by side share it and nothing is planted twice.
		var fltZ: float = ceilf(rctPiece.position.y / FLT_LAWN_SPACING) * FLT_LAWN_SPACING
		while fltZ < rctPiece.end.y:
			var fltX: float = ceilf(rctPiece.position.x / FLT_LAWN_SPACING) * FLT_LAWN_SPACING
			while fltX < rctPiece.end.x:
				var vc2Grid: Vector2 = Vector2(fltX, fltZ)
				fltX += FLT_LAWN_SPACING
				var intMix: Mix = _patch_mix(objPlot, 95, vc2Grid, FLT_LAWN_PATCH)
				if intMix == Mix.NONE or (intMix == Mix.FEW and _roll(objPlot, 96, vc2Grid) > 0.04):
					continue
				var vc2At: Vector2 = vc2Grid + Vector2(_roll(objPlot, 97, vc2Grid) - 0.5, _roll(objPlot, 98, vc2Grid) - 0.5) * FLT_LAWN_SPACING * 0.7
				if not Geometry2D.is_point_in_polygon(vc2At, pckPiece) or _taken(objPlot, vc2At):
					continue
				if _shore_distance(objData, vc2At) < objData.fltShoreParkWidth + 1.0:
					continue
				# Edges only: keep those with paving or a block within a few metres.
				if intMix == Mix.EDGES and not (_taken(objPlot, vc2At + Vector2(5.0, 0.0)) or _taken(objPlot, vc2At - Vector2(5.0, 0.0))
						or _taken(objPlot, vc2At + Vector2(0.0, 5.0)) or _taken(objPlot, vc2At - Vector2(0.0, 5.0))):
					continue
				_plant(objPlot, vc2At, CityStreets.Y_GRASS, _roll(objPlot, 99, vc2At) < 0.3)
			fltZ += FLT_LAWN_SPACING


# ---------------------------------------------------------------- out past the city

## Forest where NoisyTerrain's rules (CityForest) allow it: farmland, plains and mountains.
static func _wild(objPlot: Plot) -> void:
	var objData: CityCellData = objPlot.objData
	var objS: CityTerrainSettings = CityGen.objTerrain
	if objS == null:
		return
	var objRegion: CityRegion = CityGen.objLayout.objRegion
	var rctCell: Rect2 = CityHighwayStreets.box(objData.pckPolygon)
	var fltZ: float = ceilf(rctCell.position.y / FLT_WILD_SPACING) * FLT_WILD_SPACING
	while fltZ < rctCell.end.y:
		var fltX: float = ceilf(rctCell.position.x / FLT_WILD_SPACING) * FLT_WILD_SPACING
		while fltX < rctCell.end.x:
			var vc2Grid: Vector2 = Vector2(fltX, fltZ)
			fltX += FLT_WILD_SPACING
			var vc2At: Vector2 = vc2Grid + Vector2(_roll(objPlot, 101, vc2Grid) - 0.5, _roll(objPlot, 102, vc2Grid) - 0.5) * FLT_WILD_SPACING * 0.8
			# The cheap tests first (CityForest): moisture, the dice, then height and slope.
			var fltWorldX: float = objData.fltOriginX + vc2At.x
			var fltWorldZ: float = objData.fltOriginZ + vc2At.y
			var fltMoist: float = objS.tree_moisture(fltWorldX, fltWorldZ)
			if fltMoist <= CityForest.FLT_MOISTURE_MIN:
				continue
			var fltDice: float = _roll(objPlot, 103, vc2Grid)
			if fltDice > CityForest.keep_limit(CityForest.moisture_cover(fltMoist)):
				continue
			if not _wild_clear(objPlot, vc2At) or _in_crops(objPlot, vc2At):
				continue
			var vc4S: Vector4 = objRegion.sample_packed(fltWorldX, fltWorldZ)
			if vc4S.x > 0.5 or int(vc4S.y) == CityRegion.Band.DESERT:
				continue
			if not is_nan(CityGen.mountain_lake_at(fltWorldX, fltWorldZ, 4.0)):
				continue
			var fltSpan: float = CityForest.FLT_SLOPE_SPAN
			var fltH: float = objPlot.objOut.ground_at(vc2At.x, vc2At.y)
			var fltDx: float = objPlot.objOut.ground_at(vc2At.x + fltSpan, vc2At.y) - fltH
			var fltDz: float = objPlot.objOut.ground_at(vc2At.x, vc2At.y + fltSpan) - fltH
			var fltNormalY: float = fltSpan / sqrt(fltDx * fltDx + fltDz * fltDz + fltSpan * fltSpan)
			if fltDice > CityForest.keep_limit(CityForest.cover(objS, fltMoist, fltH, fltNormalY)):
				continue
			_plant(objPlot, vc2At, 0.0, _roll(objPlot, 104, vc2At) < 0.25)
		fltZ += FLT_WILD_SPACING


## True in a field where no tree would be left standing: only woods and some of the grass have any.
static func _in_crops(objPlot: Plot, vc2At: Vector2) -> bool:
	if objPlot.objData.objFields == null:
		return false
	var objField: CityFields.Field = objPlot.objData.objFields.field_at(vc2At)
	return objField != null and objField.intKind != CityFields.Kind.NONE and objField.intKind != CityFields.Kind.WOOD \
		and (objField.intKind != CityFields.Kind.PASTURE or _roll(objPlot, 105, vc2At) < 0.75)


## Inside the cell, on land, and clear of its edges, roads, lanes, buildings and highways.
static func _wild_clear(objPlot: Plot, vc2At: Vector2) -> bool:
	var objData: CityCellData = objPlot.objData
	var pckP: PackedVector2Array = objData.pckPolygon
	if not Geometry2D.is_point_in_polygon(vc2At, pckP):
		return false
	for intI: int in range(pckP.size()):
		if CityGeom.closest_on_segment(vc2At, pckP[intI], pckP[(intI + 1) % pckP.size()]).distance_to(vc2At) < FLT_WILD_MARGIN:
			return false
	if objData.bolCoast and (not _in_any(vc2At, objData.arrLandPieces) or _shore_distance(objData, vc2At) < 3.0):
		return false
	for arrRoads: Array[CityCellData.Road] in [objData.arrRoads, objData.arrVillageRoads]:
		for objRoad: CityCellData.Road in arrRoads:
			if CityGeom.closest_on_segment(vc2At, objRoad.vc2A, objRoad.vc2B).distance_to(vc2At) < objRoad.fltWidth * 0.5 + 3.0:
				return false
	for objB: CityCellData.RuralBuilding in objData.arrRural:
		if objB.vc2Position.distance_to(vc2At) < 14.0:
			return false
	return not _in_any(vc2At, objPlot.arrHighways)
