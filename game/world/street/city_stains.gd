class_name CityStains
extends RefCounted
## The marks on one district's ground and the posters pasted on its walls (worker thread, by CityClutter): oil where cars wait,
## drips along the lanes, tar and cracks in the road, old skid marks before the junctions, now and then a burnt patch, gum and
## spills on the pavements, oil in the car parks. What each looks like is MarkTiles'.
##
## They take no room from anything, and have dice of their own (StreetPlot.rngMarks): more or fewer of them moves nothing else.

## How much there is by the district's style (CityDistrictStyle.Style), as CityClutter.ARR_SHARES.
const ARR_SHARES: Array[float] = [0.55, 0.9, 1.0, 1.3, 0.7, 1.0, 1.8, 0.5, 0.4]
## Tile -> [narrowest and widest, shortest and longest (zero: as long as wide), metres, darkest, whether it lies along the road].
const DIC_SIZES: Dictionary[int, Array] = {
	MarkTiles.Tile.OLD_SKID: [Vector2(1.9, 2.1), Vector2(5.0, 10.0), 0.5, true],
	MarkTiles.Tile.DRIPS: [Vector2(0.8, 1.7), Vector2.ZERO, 0.75, false],
	MarkTiles.Tile.OIL: [Vector2(1.0, 2.4), Vector2.ZERO, 0.7, false],
	MarkTiles.Tile.SMEAR: [Vector2(0.9, 1.6), Vector2(3.0, 6.0), 0.5, true],
	MarkTiles.Tile.TAR: [Vector2(1.0, 2.2), Vector2(1.4, 4.5), 0.75, true],
	MarkTiles.Tile.CRACKS: [Vector2(1.8, 3.6), Vector2.ZERO, 0.75, false],
	MarkTiles.Tile.SEAM: [Vector2(1.2, 2.0), Vector2(5.0, 9.0), 0.75, true],
	MarkTiles.Tile.SCORCH_A: [Vector2(2.2, 4.0), Vector2.ZERO, 0.85, false],
	MarkTiles.Tile.SCORCH_B: [Vector2(2.2, 4.0), Vector2.ZERO, 0.85, false],
	MarkTiles.Tile.GUM: [Vector2(1.2, 2.0), Vector2.ZERO, 0.5, false],
	MarkTiles.Tile.SPILL: [Vector2(0.6, 1.1), Vector2.ZERO, 0.5, false],
}
## What lies along a road, and how often.
const DIC_ROAD: Dictionary[int, float] = {
	MarkTiles.Tile.DRIPS: 0.24, MarkTiles.Tile.SMEAR: 0.1, MarkTiles.Tile.OIL: 0.06, MarkTiles.Tile.TAR: 0.13, MarkTiles.Tile.CRACKS: 0.11,
	MarkTiles.Tile.SEAM: 0.08, MarkTiles.Tile.OLD_SKID: 0.05, MarkTiles.Tile.SCORCH_A: 0.01, MarkTiles.Tile.SCORCH_B: 0.01,
}
## One place for a mark about every so many metres of a road, and of a pavement's edge.
const FLT_ROAD_STEP: float = 9.0
const FLT_PAVEMENT_STEP: float = 11.0
## Over the surface, metres: over the painted lines (CityStreets.Y_MARK) too.
const FLT_OVER: float = 0.02
## In from the kerb, metres.
const FLT_IN: float = 1.7
## Square metres of car park to each mark.
const FLT_PARK_AREA: float = 45.0
const INT_PARK_MOST: int = 40
## Posters in a row stand this far apart, middle to middle, metres, and their middles are this high.
const FLT_ROW: float = 0.84
const FLT_POSTER_HIGH: float = 1.65


## arrRoads: CityRoadSigns.roads().
static func build(objPlot: StreetPlot, arrRoads: Array[CityCellData.Road]) -> void:
	var fltAmount: float = objPlot.resSettings.fltStains * ARR_SHARES[clampi(objPlot.objData.intStyle, 0, ARR_SHARES.size() - 1)]
	if fltAmount <= 0.0:
		return
	objPlot.bolInAlleys = true
	for objStretch: CityCellData.Stretch in objPlot.objData.arrStretches:
		if _takes_marks(objStretch.objRoad):
			_along(objPlot, objStretch, fltAmount)
	for objApproach: CityCellData.Approach in objPlot.objData.arrApproaches:
		if _takes_marks(objApproach.objRoad) and objApproach.fltRoom > 20.0:
			_before_junction(objPlot, objApproach, fltAmount)
	for objBlock: CityCellData.Block in objPlot.objData.arrBlocks:
		_pavement(objPlot, objBlock, arrRoads, fltAmount)
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.intType == CityCellData.LotType.PARKING and not objLot.bolTrench:
				_car_park(objPlot, objLot, fltAmount)
	objPlot.bolInAlleys = false


static func _takes_marks(objRoad: CityCellData.Road) -> bool:
	return objRoad.intDeck == CityCellData.Deck.GROUND and not objRoad.bolDirt and not objRoad.bolCurved


static func _roll(objPlot: StreetPlot, fltChance: float) -> bool:
	return objPlot.rngMarks.randf() < fltChance


static func _range(objPlot: StreetPlot, vc2Range: Vector2) -> float:
	return objPlot.rngMarks.randf_range(vc2Range.x, vc2Range.y)


## The middle of a lane from the road's middle, for the traffic that goes the road's way (1) or back (-1).
static func _lane(objPlot: StreetPlot, objRoad: CityCellData.Road, fltWay: float) -> Vector2:
	var vc2D: Vector2 = objRoad.direction()
	var bolNarrow: bool = objRoad.intClass == CityCellData.RoadClass.STREET or objRoad.intClass == CityCellData.RoadClass.ALLEY
	var fltOut: float = 0.25 if bolNarrow else (0.125 if _roll(objPlot, 0.5) else 0.34)
	return Vector2(-vc2D.y, vc2D.x) * objRoad.fltWidth * fltOut * fltWay * (-1.0 if objPlot.objData.bolDriveOnLeft else 1.0)


static func _along(objPlot: StreetPlot, objStretch: CityCellData.Stretch, fltAmount: float) -> void:
	var objRoad: CityCellData.Road = objStretch.objRoad
	var vc2D: Vector2 = objRoad.direction()
	var fltS: float = objStretch.fltFrom + 6.0 + objPlot.rngMarks.randf() * FLT_ROAD_STEP
	while fltS < objStretch.fltTo - 6.0:
		var fltPick: float = objPlot.rngMarks.randf()
		var fltWay: float = 1.0 if _roll(objPlot, 0.5) else -1.0
		var vc2At: Vector2 = objRoad.vc2A + vc2D * fltS + _lane(objPlot, objRoad, fltWay)
		fltS += FLT_ROAD_STEP * objPlot.rngMarks.randf_range(0.7, 1.3)
		for intTile: int in DIC_ROAD:
			fltPick -= DIC_ROAD[intTile] * fltAmount
			if fltPick <= 0.0:
				_put(objPlot, intTile, vc2At, vc2D * fltWay, CityStreets.Y_MARK, objRoad.fltWidth * 0.45)
				break


## Oil where the first car waits, and the marks of those who braked late.
static func _before_junction(objPlot: StreetPlot, objApproach: CityCellData.Approach, fltAmount: float) -> void:
	var fltWay: float = float(objApproach.intSign)
	var vc2D: Vector2 = objApproach.objRoad.direction()
	var vc2Stop: Vector2 = objApproach.objRoad.vc2A + vc2D * objApproach.fltS + _lane(objPlot, objApproach.objRoad, fltWay)
	if _roll(objPlot, 0.55 * fltAmount):
		_put(objPlot, MarkTiles.Tile.OIL if _roll(objPlot, 0.5) else MarkTiles.Tile.DRIPS, vc2Stop - vc2D * fltWay * objPlot.rngMarks.randf_range(5.5, 9.0), vc2D * fltWay,
			CityStreets.Y_MARK, objApproach.objRoad.fltWidth * 0.45)
	if _roll(objPlot, 0.28 * fltAmount):
		_put(objPlot, MarkTiles.Tile.OLD_SKID, vc2Stop - vc2D * fltWay * objPlot.rngMarks.randf_range(8.0, 11.0), vc2D * fltWay, CityStreets.Y_MARK,
			objApproach.objRoad.fltWidth * 0.45)


static func _pavement(objPlot: StreetPlot, objBlock: CityCellData.Block, arrRoads: Array[CityCellData.Road], fltAmount: float) -> void:
	var pckEdge: PackedVector2Array = CityGeom.positive(objBlock.pckPolygon)
	for intI: int in range(pckEdge.size()):
		var vc2A: Vector2 = pckEdge[intI]
		var vc2D: Vector2 = pckEdge[(intI + 1) % pckEdge.size()] - vc2A
		var fltLong: float = vc2D.length()
		if fltLong < CityClutter.FLT_CORNER * 2.0 + 2.0:
			continue
		vc2D /= fltLong
		# Only by a road is it sure to be pavement.
		if CityClutter._road_at(vc2A + vc2D * fltLong * 0.5, vc2D, arrRoads) == null:
			continue
		var fltS: float = CityClutter.FLT_CORNER + objPlot.rngMarks.randf() * FLT_PAVEMENT_STEP
		while fltS < fltLong - CityClutter.FLT_CORNER:
			if _roll(objPlot, 0.4 * fltAmount):
				_put(objPlot, MarkTiles.Tile.GUM if _roll(objPlot, 0.7) else MarkTiles.Tile.SPILL, vc2A + vc2D * fltS - Vector2(vc2D.y, -vc2D.x) * FLT_IN, vc2D,
					CityBlockout.Y_SLAB, 2.0)
			fltS += FLT_PAVEMENT_STEP * objPlot.rngMarks.randf_range(0.7, 1.3)


static func _car_park(objPlot: StreetPlot, objLot: CityCellData.Lot, fltAmount: float) -> void:
	var rctLot: Rect2 = CityHighwayStreets.box(objLot.pckPolygon)
	for intI: int in range(mini(roundi(rctLot.get_area() / FLT_PARK_AREA * minf(fltAmount, 1.5)), INT_PARK_MOST)):
		var vc2At: Vector2 = rctLot.position + rctLot.size * Vector2(objPlot.rngMarks.randf(), objPlot.rngMarks.randf())
		var intTile: int = [MarkTiles.Tile.DRIPS, MarkTiles.Tile.OIL, MarkTiles.Tile.DRIPS, MarkTiles.Tile.CRACKS][objPlot.rngMarks.randi() % 4]
		if CityGeom.contains_convex(objLot.pckPolygon, vc2At) and CityGeom.closest_on_boundary(objLot.pckPolygon, vc2At).distance_to(vc2At) > 2.0:
			_put(objPlot, intTile, vc2At, Vector2.RIGHT, CityClutter.FLT_LOT_TOP, 3.0)


## One mark at vc2At, on a surface fltY over the ground, no wider than fltRoom metres; vc2Along is the way the traffic goes there.
static func _put(objPlot: StreetPlot, intTile: int, vc2At: Vector2, vc2Along: Vector2, fltY: float, fltRoom: float) -> void:
	if not objPlot.is_free(vc2At, 0.1):
		return
	var arrSize: Array = DIC_SIZES[intTile]
	var fltWide: float = minf(_range(objPlot, arrSize[0]), fltRoom)
	var fltLong: float = _range(objPlot, arrSize[1]) if arrSize[1] != Vector2.ZERO else fltWide
	var fltTurn: float = objPlot.rngMarks.randf_range(-0.04, 0.04) if bool(arrSize[3]) else objPlot.rngMarks.randf() * TAU
	var vc2Way: Vector2 = vc2Along.rotated(fltTurn)
	var basAt: Basis = Basis(Vector3(-vc2Way.y, 0.0, vc2Way.x), Vector3.UP, Vector3(-vc2Way.x, 0.0, -vc2Way.y))
	# The picture's bottom is the way they went: z is along that.
	basAt = basAt * Basis(Vector3.UP, PI)
	if objPlot.objOut.bolTerrain:
		basAt = Basis(Quaternion(Vector3.UP, objPlot._normal(vc2At))) * basAt
	objPlot.put_at(StreetKinds.STAIN, Transform3D(basAt.scaled_local(Vector3(fltWide, 1.0, fltLong)), Vector3(vc2At.x, fltY + FLT_OVER, vc2At.y)),
		MarkTiles.colour(intTile, float(arrSize[2]) * objPlot.rngMarks.randf_range(0.6, 1.0)))


# ---------------------------------------------------------------- on the walls

## Two to five posters in a row on a free piece of a wall, some of them the same. arrTaken: what the wall has already (CityClutter._on_wall).
static func paste(objPlot: StreetPlot, arrTaken: Array[Vector2], vc2A: Vector2, vc2D: Vector2, vc2N: Vector2, fltLong: float, bolStreet: bool, fltShare: float) -> void:
	var rngMarks: RandomNumberGenerator = objPlot.rngMarks
	if not _roll(objPlot, (0.22 if bolStreet else 0.3) * objPlot.resSettings.fltPasted * fltShare):
		return
	var intCount: int = 2 + rngMarks.randi() % 4
	var fltHalf: float = FLT_ROW * float(intCount) * 0.5
	var fltMid: float = CityClutter._wall_spot(rngMarks, arrTaken, fltLong, fltHalf)
	if fltMid < 0.0:
		return
	var intPoster: int = rngMarks.randi() % MarkTiles.INT_POSTERS
	for intI: int in range(intCount):
		if _roll(objPlot, 0.55):
			intPoster = rngMarks.randi() % MarkTiles.INT_POSTERS
		var vc2At: Vector2 = vc2A + vc2D * (fltMid - fltHalf + FLT_ROW * (float(intI) + 0.5))
		if objPlot.is_free(vc2At + vc2N * 0.3, 0.2):
			CityClutter._hang(objPlot, StreetKinds.PASTED, vc2At, CityBlockout.Y_SLAB + FLT_POSTER_HIGH + rngMarks.randf_range(-0.07, 0.07), vc2N,
				MarkTiles.poster_colour(intPoster, rngMarks.randf_range(0.6, 1.0)), rngMarks.randf_range(-0.035, 0.035))
