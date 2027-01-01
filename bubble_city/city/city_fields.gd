class_name CityFields
extends RefCounted
## The fields of one district out in the farmland (docs/DESIGN.md "Farmland"): what grows where, and the hedges,
## fences and walls between them. CityFieldsMesh draws them.
##
## The land is cut up by a turned, uneven grid of the world, some of its squares in two, so every district finds
## the same fields. A square is farmed where its middle lies in the farmland, or in the plains near a village. Also
## says where there is room: clear of roads, tracks, villages, farms and highways.
## Made while the district is meshed (worker thread), and thrown away after.

enum Kind { NONE, PASTURE, PLOUGHED, STUBBLE, WHEAT, GREENS, RAPE, MAIZE, ORCHARD, SOLAR, GLASS, WOOD }
enum Edge { NONE, HEDGE, TREES, FENCE, WALL }

## The grid's squares, how uneven they are as a share of that, and how far it is turned.
const FLT_SQUARE: float = 150.0
const FLT_UNEVEN: float = 0.36
const FLT_TURN: float = 0.31
## The share of squares that are two fields.
const FLT_HALVED: float = 0.4
## In the plains there are fields only this near a village, metres.
const FLT_PLAINS_REACH: float = 750.0
## How likely each kind is, in the farmland and in the plains, one after another as in Kind from PASTURE to GLASS.
const ARR_FARMLAND: Array[float] = [0.24, 0.13, 0.11, 0.16, 0.12, 0.07, 0.07, 0.05, 0.03, 0.02]
const ARR_PLAINS: Array[float] = [0.62, 0.05, 0.08, 0.1, 0.03, 0.02, 0.0, 0.05, 0.05, 0.0]
## A hedge, fence or wall is made of pieces about this long, metres.
const FLT_PIECE: float = 11.0
## The room map's squares, and how far past the district it goes, metres.
const FLT_ROOM: float = 3.0
const FLT_ROOM_MARGIN: float = 66.0
## Kept clear either side of a road's or track's edge, and round a lone farm's yard.
const FLT_VERGE: float = 2.0
const FLT_YARD: float = 40.0


class Field:
	extends RefCounted
	var intKind: int = 0
	var intSeed: int = 0
	var pckPolygon: PackedVector2Array
	var rctBox: Rect2
	var vc2Middle: Vector2
	## Which way its rows run.
	var vc2Rows: Vector2 = Vector2.RIGHT


class Border:
	extends RefCounted
	var intKind: int = 0
	var intSeed: int = 0
	var vc2A: Vector2
	var vc2B: Vector2


var objData: CityCellData
var objLayout: CityLayout
var objRoads: CityCountryRoads
var intSeed: int = 0
var arrFields: Array[Field] = []
var arrBorders: Array[Border] = []
## The lone farms near, in this district's metres, and the villages.
var arrYards: Array[Vector2] = []
var arrVillages: Array[CityCountryRoads.Stop] = []
var fltVillageOut: float = 0.0
var dicFarmed: Dictionary[Vector2i, int] = {}
## 1 where nothing may stand, in squares of FLT_ROOM from vc2Room.
var pckTaken: PackedByteArray = PackedByteArray()
var vc2Room: Vector2
var intRoomW: int = 0
var intRoomH: int = 0
var arrKeep: Array[PackedVector2Array] = []
var arrKeepBoxes: Array[Rect2] = []


## The fields of a district with no city, or null if there are none (or CitySettings.bolFields is off).
static func of_cell(objDataIn: CityCellData, objLayoutIn: CityLayout) -> CityFields:
	if objDataIn.bolBuilt or not objLayoutIn.resSettings.bolFields:
		return null
	var objOut: CityFields = CityFields.new()
	objOut.objData = objDataIn
	objOut.objLayout = objLayoutIn
	objOut.objRoads = objLayoutIn.objCountry.objRoads
	objOut.intSeed = CitySettings.hash_ints([objLayoutIn.resSettings.system_seed("villages"), 96])
	return objOut if objOut._lay_out() else null


func _lay_out() -> bool:
	var rctCell: Rect2 = CityHighwayStreets.box(objData.pckPolygon)
	var bolAny: bool = false
	for intBand: int in objData.pckGroundBands:
		if intBand == CityRegion.Band.FARMLAND or intBand == CityRegion.Band.PLAINS:
			bolAny = true
			break
	if not bolAny and objData.pckGroundBands.size() > 0:
		return false
	var fltFar: float = FLT_PLAINS_REACH + FLT_SQUARE * 2.0
	if objLayout.objRegion.resPreset.fltVillageSpacing > 0.0:
		arrVillages = objRoads.villages_near(objData.fltOriginX + rctCell.position.x - fltFar, objData.fltOriginZ + rctCell.position.y - fltFar,
			objData.fltOriginX + rctCell.end.x + fltFar, objData.fltOriginZ + rctCell.end.y + fltFar)
	fltVillageOut = maxf(objLayout.objRegion.resPreset.fltVillageSize, 60.0)
	# The grid squares under the district: its box in the turned grid's own numbers.
	var fltU0: float = INF
	var fltV0: float = INF
	var fltU1: float = -INF
	var fltV1: float = -INF
	for vc2P: Vector2 in [rctCell.position, rctCell.end, Vector2(rctCell.position.x, rctCell.end.y), Vector2(rctCell.end.x, rctCell.position.y)]:
		var fltX: float = objData.fltOriginX + vc2P.x
		var fltZ: float = objData.fltOriginZ + vc2P.y
		var fltU: float = (fltX * cos(FLT_TURN) + fltZ * sin(FLT_TURN)) / FLT_SQUARE
		var fltV: float = (fltZ * cos(FLT_TURN) - fltX * sin(FLT_TURN)) / FLT_SQUARE
		fltU0 = minf(fltU0, fltU)
		fltV0 = minf(fltV0, fltV)
		fltU1 = maxf(fltU1, fltU)
		fltV1 = maxf(fltV1, fltV)
	var rctNear: Rect2 = rctCell.grow(4.0)
	bolAny = false
	var arrSquares: Array[Vector2i] = []
	for intV: int in range(floori(fltV0) - 1, floori(fltV1) + 2):
		for intU: int in range(floori(fltU0) - 1, floori(fltU1) + 2):
			var vc2iAt: Vector2i = Vector2i(intU, intV)
			if rctNear.intersects(CityHighwayStreets.box(_square(vc2iAt))):
				arrSquares.append(vc2iAt)
				bolAny = bolAny or _farmed(vc2iAt) > 0
	if not bolAny:
		return false
	_find_yards(rctCell)
	for vc2iAt: Vector2i in arrSquares:
		_add_square(vc2iAt)
	_fill_room(rctCell)
	return true


# ---------------------------------------------------------------- the grid

func _corner(intU: int, intV: int) -> Vector2:
	var fltU: float = (float(intU) + (CitySettings.rand01([intSeed, 1, intU, intV]) - 0.5) * FLT_UNEVEN) * FLT_SQUARE
	var fltV: float = (float(intV) + (CitySettings.rand01([intSeed, 2, intU, intV]) - 0.5) * FLT_UNEVEN) * FLT_SQUARE
	return Vector2(fltU * cos(FLT_TURN) - fltV * sin(FLT_TURN) - objData.fltOriginX, fltU * sin(FLT_TURN) + fltV * cos(FLT_TURN) - objData.fltOriginZ)


func _square(vc2iAt: Vector2i) -> PackedVector2Array:
	return PackedVector2Array([_corner(vc2iAt.x, vc2iAt.y), _corner(vc2iAt.x + 1, vc2iAt.y), _corner(vc2iAt.x + 1, vc2iAt.y + 1),
		_corner(vc2iAt.x, vc2iAt.y + 1)])


## 0: not farmed, 1: in the farmland, 2: in the plains by a village.
func _farmed(vc2iAt: Vector2i) -> int:
	if not dicFarmed.has(vc2iAt):
		var pckSquare: PackedVector2Array = _square(vc2iAt)
		var vc2Mid: Vector2 = (pckSquare[0] + pckSquare[1] + pckSquare[2] + pckSquare[3]) * 0.25
		var vc4S: Vector4 = objLayout.objRegion.sample_packed(objData.fltOriginX + vc2Mid.x, objData.fltOriginZ + vc2Mid.y)
		var intFarmed: int = 0
		if vc4S.x <= 0.5:
			if int(vc4S.y) == CityRegion.Band.FARMLAND:
				intFarmed = 1
			elif int(vc4S.y) == CityRegion.Band.PLAINS and _village_gap(vc2Mid) < FLT_PLAINS_REACH:
				intFarmed = 2
		dicFarmed[vc2iAt] = intFarmed
	return dicFarmed[vc2iAt]


## How far a spot is from the nearest village's middle, metres.
func _village_gap(vc2At: Vector2) -> float:
	var fltBest: float = INF
	for objVillage: CityCountryRoads.Stop in arrVillages:
		fltBest = minf(fltBest, Vector2(objVillage.fltX - objData.fltOriginX - vc2At.x, objVillage.fltZ - objData.fltOriginZ - vc2At.y).length())
	return fltBest


func _find_yards(rctCell: Rect2) -> void:
	const FLT_FAR: float = 260.0
	for vc2iSquare: Vector2i in CityCountryRoads._farm_squares(objData.fltOriginX + rctCell.position.x - FLT_FAR, objData.fltOriginZ + rctCell.position.y - FLT_FAR,
			objData.fltOriginX + rctCell.end.x + FLT_FAR, objData.fltOriginZ + rctCell.end.y + FLT_FAR):
		var varFarm: Variant = objRoads.farm_at(vc2iSquare)
		if varFarm != null:
			arrYards.append(Vector2((varFarm as Vector3).x - objData.fltOriginX, (varFarm as Vector3).y - objData.fltOriginZ))


func _add_square(vc2iAt: Vector2i) -> void:
	var pckSquare: PackedVector2Array = _square(vc2iAt)
	var intMine: int = CitySettings.hash_ints([intSeed, 3, vc2iAt.x, vc2iAt.y])
	var intFarmed: int = _farmed(vc2iAt)
	# The two borders at its first corner; its neighbours bring the others.
	_add_border(vc2iAt, vc2iAt + Vector2i(0, -1), pckSquare[0], pckSquare[1], 0)
	_add_border(vc2iAt, vc2iAt + Vector2i(-1, 0), pckSquare[0], pckSquare[3], 1)
	if intFarmed == 0 or CitySettings.rand01([intMine, 1]) >= FLT_HALVED:
		_add_field(pckSquare, intMine, intFarmed)
		return
	var fltShare: float = lerpf(0.36, 0.64, CitySettings.rand01([intMine, 2]))
	var bolAcross: bool = CitySettings.rand01([intMine, 3]) < 0.5
	var pckTurned: PackedVector2Array = pckSquare if bolAcross else PackedVector2Array([pckSquare[1], pckSquare[2], pckSquare[3], pckSquare[0]])
	var vc2P: Vector2 = pckTurned[0].lerp(pckTurned[1], fltShare)
	var vc2Q: Vector2 = pckTurned[3].lerp(pckTurned[2], fltShare)
	_add_field(PackedVector2Array([pckTurned[0], vc2P, vc2Q, pckTurned[3]]), CitySettings.hash_ints([intMine, 4]), intFarmed)
	_add_field(PackedVector2Array([vc2P, pckTurned[1], pckTurned[2], vc2Q]), CitySettings.hash_ints([intMine, 5]), intFarmed)
	_new_border(vc2P, vc2Q, CitySettings.hash_ints([intMine, 6]), intFarmed)


func _add_border(vc2iAt: Vector2i, vc2iOther: Vector2i, vc2A: Vector2, vc2B: Vector2, intWhich: int) -> void:
	var intFarmed: int = maxi(_farmed(vc2iAt), _farmed(vc2iOther))
	if intFarmed > 0:
		_new_border(vc2A, vc2B, CitySettings.hash_ints([intSeed, 7 + intWhich, vc2iAt.x, vc2iAt.y]), intFarmed)


func _new_border(vc2A: Vector2, vc2B: Vector2, intMine: int, intFarmed: int) -> void:
	var fltRoll: float = CitySettings.rand01([intMine, 1])
	var objBorder: Border = Border.new()
	if intFarmed == 1:
		objBorder.intKind = Edge.HEDGE if fltRoll < 0.36 else (Edge.TREES if fltRoll < 0.58 else (Edge.FENCE if fltRoll < 0.76 else (Edge.WALL if fltRoll < 0.86 else Edge.NONE)))
	else:
		objBorder.intKind = Edge.FENCE if fltRoll < 0.4 else (Edge.WALL if fltRoll < 0.65 else (Edge.HEDGE if fltRoll < 0.72 else Edge.NONE))
	if objBorder.intKind == Edge.NONE:
		return
	objBorder.intSeed = intMine
	objBorder.vc2A = vc2A
	objBorder.vc2B = vc2B
	arrBorders.append(objBorder)


func _add_field(pckPolygon: PackedVector2Array, intMine: int, intFarmed: int) -> void:
	var objField: Field = Field.new()
	objField.intSeed = intMine
	objField.pckPolygon = CityGeom.positive(pckPolygon)
	objField.rctBox = CityHighwayStreets.box(pckPolygon)
	objField.vc2Middle = (pckPolygon[0] + pckPolygon[1] + pckPolygon[2] + pckPolygon[3]) * 0.25
	# Along its longer side.
	var vc2S: Vector2 = pckPolygon[1] - pckPolygon[0]
	var vc2T: Vector2 = pckPolygon[3] - pckPolygon[0]
	objField.vc2Rows = (vc2S if vc2S.length() > vc2T.length() else vc2T).normalized()
	objField.intKind = _pick(objField, intFarmed)
	arrFields.append(objField)


func _pick(objField: Field, intFarmed: int) -> int:
	if intFarmed == 0:
		return Kind.NONE
	# Grass round the houses.
	if _village_gap(objField.vc2Middle) < fltVillageOut + 40.0:
		return Kind.PASTURE
	for vc2Yard: Vector2 in arrYards:
		if objField.rctBox.grow(20.0).has_point(vc2Yard) and (CityGeom.contains_convex(objField.pckPolygon, vc2Yard)
				or CityGeom.closest_on_boundary(objField.pckPolygon, vc2Yard).distance_to(vc2Yard) < 20.0):
			return Kind.PASTURE
	if CityGen.objTerrain != null and CityGen.objTerrain.tree_moisture(objData.fltOriginX + objField.vc2Middle.x, objData.fltOriginZ + objField.vc2Middle.y) \
			> CityForest.FLT_MOISTURE_FULL and CitySettings.rand01([objField.intSeed, 1]) < 0.7:
		return Kind.WOOD
	var fltRoll: float = CitySettings.rand01([objField.intSeed, 2])
	var arrShares: Array[float] = ARR_FARMLAND if intFarmed == 1 else ARR_PLAINS
	for intI: int in range(arrShares.size()):
		fltRoll -= arrShares[intI]
		if fltRoll < 0.0:
			return Kind.PASTURE + intI
	return Kind.PASTURE


## The field a spot of the district is in, or null.
func field_at(vc2At: Vector2) -> Field:
	for objField: Field in arrFields:
		if objField.rctBox.has_point(vc2At) and CityGeom.contains_convex(objField.pckPolygon, vc2At):
			return objField
	return null


# ---------------------------------------------------------------- where there is room

func _fill_room(rctCell: Rect2) -> void:
	vc2Room = rctCell.position - Vector2.ONE * FLT_ROOM_MARGIN
	intRoomW = ceili((rctCell.size.x + FLT_ROOM_MARGIN * 2.0) / FLT_ROOM) + 1
	intRoomH = ceili((rctCell.size.y + FLT_ROOM_MARGIN * 2.0) / FLT_ROOM) + 1
	pckTaken.resize(intRoomW * intRoomH)
	for objWay: CityCountryRoads.Way in objData.arrWays:
		var vc2Base: Vector2 = Vector2(objWay.fltBaseX - objData.fltOriginX, objWay.fltBaseZ - objData.fltOriginZ)
		var fltR: float = (CityCountryRoads.FLT_TRACK_WIDTH if objWay.bolTrack else CityCountryRoads.FLT_WIDTH) * 0.5 + FLT_VERGE
		for intI: int in range(objWay.pckLine.size() - 1):
			_take_line(objWay.pckLine[intI] + vc2Base, objWay.pckLine[intI + 1] + vc2Base, fltR)
	for objRoad: CityCellData.Road in objData.arrVillageRoads:
		if objRoad.intRoadId == 0:
			_take_line(objRoad.vc2A, objRoad.vc2B, objRoad.fltWidth * 0.5 + FLT_VERGE)
	for objVillage: CityCountryRoads.Stop in arrVillages:
		var vc2Mid: Vector2 = Vector2(objVillage.fltX - objData.fltOriginX, objVillage.fltZ - objData.fltOriginZ)
		for intI: int in range(objVillage.arrExits.size()):
			# Room for the houses and their gardens, and the farmsteads out at the main lane's ends.
			_take_line(vc2Mid, vc2Mid + (objVillage.arrExits[intI][0] as Vector2), 24.0)
	for vc2Yard: Vector2 in arrYards:
		take(vc2Yard, FLT_YARD)
	for objB: CityCellData.RuralBuilding in objData.arrRural:
		take(objB.vc2Position, 11.0)
	var fltOut: float = 220.0
	for objStation: CityCountry.Station in objLayout.objCountry.stations_in(objData.fltOriginX + rctCell.position.x - fltOut, objData.fltOriginZ + rctCell.position.y - fltOut,
			objData.fltOriginX + rctCell.end.x + fltOut, objData.fltOriginZ + rctCell.end.y + fltOut):
		take(Vector2(objStation.fltX - objData.fltOriginX, objStation.fltZ - objData.fltOriginZ), 72.0)
	for pckArea: PackedVector2Array in CityHighwayStreets.keep_out(objData, objLayout.objHighways):
		arrKeep.append(pckArea)
		arrKeepBoxes.append(CityHighwayStreets.box(pckArea))


## Nothing else may stand within fltR of a spot from now on.
func take(vc2At: Vector2, fltR: float) -> void:
	var vc2P: Vector2 = (vc2At - vc2Room) / FLT_ROOM
	var fltIn: float = fltR / FLT_ROOM
	for intY: int in range(maxi(ceili(vc2P.y - fltIn), 0), mini(floori(vc2P.y + fltIn), intRoomH - 1) + 1):
		for intX: int in range(maxi(ceili(vc2P.x - fltIn), 0), mini(floori(vc2P.x + fltIn), intRoomW - 1) + 1):
			if Vector2(float(intX), float(intY)).distance_squared_to(vc2P) <= fltIn * fltIn:
				pckTaken[intY * intRoomW + intX] = 1


func _take_line(vc2A: Vector2, vc2B: Vector2, fltR: float) -> void:
	if not Rect2(vc2Room, Vector2(float(intRoomW), float(intRoomH)) * FLT_ROOM).grow(fltR).intersects(Rect2(vc2A.min(vc2B), (vc2A - vc2B).abs()).grow(0.1)):
		return
	var intSteps: int = maxi(ceili(vc2A.distance_to(vc2B) / minf(fltR, 6.0)), 1)
	for intI: int in range(intSteps + 1):
		take(vc2A.lerp(vc2B, float(intI) / float(intSteps)), fltR)


## True by a road, house or yard, and past the edge of what is known.
func is_taken(vc2At: Vector2) -> bool:
	var intX: int = roundi((vc2At.x - vc2Room.x) / FLT_ROOM)
	var intY: int = roundi((vc2At.y - vc2Room.y) / FLT_ROOM)
	return intX < 0 or intY < 0 or intX >= intRoomW or intY >= intRoomH or pckTaken[intY * intRoomW + intX] == 1


## True if a spot is clear of roads, houses, yards and highways, and on dry land.
func is_free(vc2At: Vector2) -> bool:
	if is_taken(vc2At):
		return false
	for intI: int in range(arrKeep.size()):
		if arrKeepBoxes[intI].has_point(vc2At) and Geometry2D.is_point_in_polygon(vc2At, arrKeep[intI]):
			return false
	return not objLayout.objRegion.is_water(objData.fltOriginX + vc2At.x, objData.fltOriginZ + vc2At.y)
