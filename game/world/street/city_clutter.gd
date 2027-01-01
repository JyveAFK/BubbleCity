class_name CityClutter
extends RefCounted
## What stands on one district's pavements, in the gaps between its buildings, on their walls and round its
## parks (worker thread, at the end of CityBlockout.build): StreetKinds' things, placed by StreetPlot. The
## road signs go up first (CityRoadSigns), so nothing takes their place.
##
## Things keep clear of doors, junctions, crossings, garages, stairs and highways, and of each other.
## Every spot comes from the district's seed.

## How much there is by the district's style (CityDistrictStyle.Style): along the kerbs, trash, stalls and
## vending machines, on the walls, parked cars.
const ARR_SHARES: Array[Array] = [
	[1.1, 0.7, 1.0, 0.5, 0.6], # Corporate core
	[1.0, 1.0, 1.0, 1.0, 1.0], # Eixample
	[0.7, 1.0, 1.3, 1.3, 1.0], # Gothic
	[1.0, 1.2, 1.0, 1.0, 1.1], # Mixed fringe
	[0.6, 0.5, 0.8, 0.6, 0.6], # Open
	[0.9, 1.0, 1.0, 0.9, 0.9], # Waterfront
	[0.6, 1.6, 0.4, 1.2, 0.8], # Industrial
	[0.45, 0.3, 0.3, 0.5, 0.6], # Suburb
	[0.35, 0.3, 0.3, 0.5, 0.6], # Keys homes
]
enum Share { KERB, TRASH, STALLS, WALLS, CARS }

## Along a kerb: one place to stand about every so many metres, this far in from the edge, and none this
## near a corner of the block.
const FLT_STEP: float = 9.0
const FLT_KERB: float = 0.75
const FLT_CORNER: float = 7.0
## What stands at those places, and how often.
const DIC_KERB: Dictionary[String, float] = {
	"bin": 0.17, "hydrant": 0.09, "newspaper_box": 0.06, "junction_cabinet": 0.05, "bollard": 0.05, "phone_booth": 0.035,
}
## Parked cars stand with two wheels on the kerb, on streets at least this wide, metres. How often a
## run of them starts, for every place it could.
const FLT_CARS_WIDTH: float = 9.5
const FLT_CARS: float = 0.3
const FLT_CAR_STEP: float = 6.1
const FLT_CAR_LEAN: float = 0.085
## How often a house's car is at home.
const FLT_AT_HOME: float = 0.9
const ARR_CARS: Array[int] = [TrafficModels.Kind.SALOON, TrafficModels.Kind.HATCHBACK, TrafficModels.Kind.SALOON, TrafficModels.Kind.VAN,
	TrafficModels.Kind.HATCHBACK, TrafficModels.Kind.SPORTS]
## How often a side of a block has the pavement dug up.
const FLT_ROADWORKS: float = 0.045
const FLT_MANHOLES: float = 50.0
## A gap this wide has room for a dumpster, and one this wide for bags and boxes, metres.
const FLT_GAP_WIDE: float = 2.6
const FLT_GAP_THIN: float = 1.1
## A wall sees its neighbour, a street or an alley this far off, metres.
const FLT_LOOK: float = 7.0
## The police station's car stands this far in from the kerb, its middle: inside the lamps and the signs.
const FLT_PATROL: float = 2.0
## The paint of the traffic's police cars (CityTraffic), in TrafficModels.ARR_PAINT.
const INT_POLICE_PAINT: int = 1
## Storeys, for what hangs on walls: the first one up, and from one to the next, metres.
const FLT_FIRST_FLOOR: float = 3.4
const FLT_BENCH_STEP: float = 13.0
const FLT_LOT_TOP: float = CityBlockout.Y_SLAB + 0.05

const ARR_DUMPSTER_COLOURS: Array[Color] = [Color(0.16, 0.34, 0.2), Color(0.14, 0.24, 0.42), Color(0.42, 0.17, 0.1), Color(0.3, 0.3, 0.3)]
const ARR_VENDING_COLOURS: Array[Color] = [Color(1.0, 0.4, 0.35), Color(0.4, 0.65, 1.0), Color(0.45, 1.0, 0.75), Color(1.0, 0.5, 0.85), Color(1.0, 0.85, 0.6)]
## These tint the lamps too, so they are pale.
const ARR_STALL_COLOURS: Array[Color] = [Color(1.0, 0.55, 0.45), Color(0.6, 0.85, 1.0), Color(1.0, 0.85, 0.5), Color(0.75, 1.0, 0.7)]
const ARR_NEWS_COLOURS: Array[Color] = [Color(0.15, 0.3, 0.75), Color(0.8, 0.12, 0.08), Color(0.85, 0.6, 0.08), Color(0.7, 0.7, 0.7)]
const ARR_POSTER_COLOURS: Array[Color] = [Color(1.0, 0.45, 0.2), Color(0.35, 0.8, 0.9), Color(1.0, 0.9, 0.35), Color(0.95, 0.35, 0.65)]

## What a building's wall looks out on.
enum Side { SHUT, STREET, ALLEY, GAP, YARD }

## The settings in use, set by World before the city is made. None: no clutter (the title, the tools).
static var resSettings: StreetSettings = null


static func build(objData: CityCellData, objOut: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	if resSettings != null and objData.bolBuilt and objOut.objInstances != null:
		var objPlot: StreetPlot = StreetPlot.new(objData, objOut, objCol, resSettings)
		var arrRoads: Array[CityCellData.Road] = CityRoadSigns.roads(objData)
		_trees(objPlot)
		if resSettings.bolSigns:
			CityRoadSigns.build(objPlot)
		_steam(objPlot)
		if not _is_airport(objData):
			_drives(objPlot)
			_corners(objPlot)
			_kiosks(objPlot)
			_benches(objPlot)
			_shore_benches(objPlot)
			for objBlock: CityCellData.Block in objData.arrBlocks:
				_kerbs(objPlot, objBlock, arrRoads)
				objPlot.bolInAlleys = true
				_walls(objPlot, objBlock)
				objPlot.bolInAlleys = false
			_manholes(objPlot)
			CityStains.build(objPlot, arrRoads)
		CityGolfMesh.cars(objPlot)
		CityGraveyardMesh.furnish(objPlot)
	elif resSettings != null and objOut.objInstances != null:
		var objOpen: StreetPlot = StreetPlot.new(objData, objOut, objCol, resSettings)
		if objData.objFields != null:
			CityFieldsMesh.furnish(objOpen)
		CityDesertMesh.furnish(objOpen)
	objData.arrApproaches.clear()
	objData.arrStretches.clear()


## Takes the street things out of a cell's instances and sorts them by square (CityCellData.dicStreet), for StreetThings.
static func sort_out(objData: CityCellData, objInstances: CityInstances) -> void:
	for strKind: String in objInstances.dicBuffers.keys():
		if not StreetKinds.has(strKind):
			continue
		var pckAll: PackedFloat32Array = objInstances.dicBuffers[strKind]
		objInstances.dicBuffers.erase(strKind)
		for intI: int in range(0, pckAll.size(), CityInstances.INT_FLOATS):
			add_to(objData, strKind, pckAll.slice(intI, intI + CityInstances.INT_FLOATS))


## One more thing (CityInstances' floats) in its square.
static func add_to(objData: CityCellData, strKind: String, pckOne: PackedFloat32Array) -> void:
	var vc2iSquare: Vector2i = StreetThings.square_of(pckOne[3], pckOne[11])
	if not objData.dicStreet.has(vc2iSquare):
		objData.dicStreet[vc2iSquare] = {}
	var dicSquare: Dictionary = objData.dicStreet[vc2iSquare]
	var pckSquare: PackedFloat32Array = dicSquare.get(strKind, PackedFloat32Array())
	pckSquare.append_array(pckOne)
	dicSquare[strKind] = pckSquare


static func _share(objPlot: StreetPlot, intShare: Share) -> float:
	return float(ARR_SHARES[clampi(objPlot.objData.intStyle, 0, ARR_SHARES.size() - 1)][intShare])


static func _is_airport(objData: CityCellData) -> bool:
	for objSite: CityAirports.Site in objData.arrLowSites:
		if objSite.intKind != CityAirports.Kind.GOLF and objSite.dicCells.has(objData.vc2iCell):
			return true
	return false


static func _pick(objPlot: StreetPlot, arrFrom: Array[Color]) -> Color:
	return arrFrom[objPlot.rngRoll.randi() % arrFrom.size()]


## One of a colour that is a little lighter or darker each time.
static func _shade(objPlot: StreetPlot, colIn: Color = Color.WHITE, fltBy: float = 0.2) -> Color:
	var fltShade: float = 1.0 - objPlot.rngRoll.randf() * fltBy
	return Color(colIn.r * fltShade, colIn.g * fltShade, colIn.b * fltShade, 1.0)


# ---------------------------------------------------------------- what is there already

static func _trees(objPlot: StreetPlot) -> void:
	for strKind: String in [CityInstanceKinds.BROADLEAF, CityInstanceKinds.PINE, CityInstanceKinds.BUSH]:
		var pckTrees: PackedFloat32Array = objPlot.objOut.objInstances.dicBuffers.get(strKind, PackedFloat32Array())
		for intI: int in range(0, pckTrees.size(), CityInstances.INT_FLOATS):
			objPlot.take(Vector2(pckTrees[intI + 3], pckTrees[intI + 11]), 0.7)


## Keeps the ends of the crossings and the traffic lights' poles clear.
static func _corners(objPlot: StreetPlot) -> void:
	for objApproach: CityCellData.Approach in objPlot.objData.arrApproaches:
		var vc2D: Vector2 = objApproach.objRoad.direction()
		var vc2N: Vector2 = Vector2(-vc2D.y, vc2D.x) * (objApproach.objRoad.fltWidth * 0.5 + 1.0)
		var vc2At: Vector2 = objApproach.objRoad.vc2A + vc2D * (objApproach.fltS - float(objApproach.intSign) * 2.6)
		objPlot.take(vc2At + vc2N, 2.8)
		objPlot.take(vc2At - vc2N, 2.8)


# ---------------------------------------------------------------- along the kerbs

static func _kerbs(objPlot: StreetPlot, objBlock: CityCellData.Block, arrRoads: Array[CityCellData.Road]) -> void:
	var pckEdge: PackedVector2Array = CityGeom.positive(objBlock.pckPolygon)
	for intI: int in range(pckEdge.size()):
		var vc2A: Vector2 = pckEdge[intI]
		var vc2D: Vector2 = pckEdge[(intI + 1) % pckEdge.size()] - vc2A
		var fltLong: float = vc2D.length()
		if fltLong < FLT_CORNER * 2.0 + 2.0:
			continue
		vc2D /= fltLong
		var vc2N: Vector2 = Vector2(vc2D.y, -vc2D.x)
		var objRoad: CityCellData.Road = _road_at(vc2A + vc2D * fltLong * 0.5, vc2D, arrRoads)
		if objRoad == null:
			continue
		if fltLong > 24.0 and objPlot.roll(FLT_ROADWORKS, objPlot.resSettings.fltRoadworks):
			_roadworks(objPlot, vc2A + vc2D * objPlot.rngRoll.randf_range(11.0, fltLong - 11.0), vc2D, vc2N)
		if objRoad.intClass == CityCellData.RoadClass.STREET and objRoad.fltWidth >= FLT_CARS_WIDTH and not objRoad.bolOneWay and not objRoad.bolCurved:
			_parked(objPlot, vc2A, vc2D, vc2N, fltLong)
		_furniture(objPlot, vc2A, vc2D, vc2N, fltLong)


## The road that a block's edge runs along, or null.
static func _road_at(vc2At: Vector2, vc2D: Vector2, arrRoads: Array[CityCellData.Road]) -> CityCellData.Road:
	for objRoad: CityCellData.Road in arrRoads:
		if absf(objRoad.direction().dot(vc2D)) < 0.995:
			continue
		if absf(CityGeom.closest_on_segment(vc2At, objRoad.vc2A, objRoad.vc2B).distance_to(vc2At) - objRoad.fltWidth * 0.5) < 0.8:
			return objRoad
	return null


static func _furniture(objPlot: StreetPlot, vc2A: Vector2, vc2D: Vector2, vc2N: Vector2, fltLong: float) -> void:
	var rngRoll: RandomNumberGenerator = objPlot.rngRoll
	var fltAmount: float = objPlot.resSettings.fltKerb * _share(objPlot, Share.KERB)
	var fltS: float = FLT_CORNER + rngRoll.randf() * FLT_STEP * 0.5
	while fltS < fltLong - FLT_CORNER:
		var fltRoll: float = rngRoll.randf()
		var vc2At: Vector2 = vc2A + vc2D * fltS - vc2N * FLT_KERB
		fltS += FLT_STEP * rngRoll.randf_range(0.8, 1.2)
		for strKind: String in DIC_KERB:
			fltRoll -= DIC_KERB[strKind] * fltAmount
			if fltRoll > 0.0:
				continue
			_kerb_thing(objPlot, strKind, vc2At, vc2D, vc2N)
			break


static func _kerb_thing(objPlot: StreetPlot, strKind: String, vc2At: Vector2, vc2D: Vector2, vc2N: Vector2) -> void:
	match strKind:
		StreetKinds.BIN:
			_try(objPlot, strKind, vc2At, vc2N, 0.45, _shade(objPlot))
			if objPlot.roll(0.3, objPlot.resSettings.fltTrash):
				_bags(objPlot, vc2At + vc2D * 0.75, vc2D, 1 + objPlot.rngRoll.randi() % 2)
		StreetKinds.HYDRANT:
			_try(objPlot, strKind, vc2At, vc2N, 0.4)
		StreetKinds.NEWSPAPER:
			# One to three in a row, read from the pavement.
			for intI: int in range(1 + objPlot.rngRoll.randi() % 3):
				_try(objPlot, strKind, vc2At + vc2D * 0.62 * float(intI), -vc2N, 0.3, _pick(objPlot, ARR_NEWS_COLOURS))
		StreetKinds.CABINET:
			_try(objPlot, strKind, vc2At, -vc2N, 0.7, _shade(objPlot))
		StreetKinds.PHONE:
			_try(objPlot, strKind, vc2At - vc2N * 0.15, -vc2N, 0.95)
		StreetKinds.BOLLARD:
			for intI: int in range(4):
				_try(objPlot, strKind, vc2At + vc2D * 1.5 * float(intI) + vc2N * 0.35, vc2N, 0.35)


## Puts one on the pavement if there is room.
static func _try(objPlot: StreetPlot, strKind: String, vc2At: Vector2, vc2Front: Vector2, fltR: float, colIn: Color = Color.WHITE) -> bool:
	if not objPlot.is_free(vc2At, fltR):
		return false
	objPlot.put(strKind, vc2At, CityBlockout.Y_SLAB, vc2Front, colIn, fltR)
	return true


static func _parked(objPlot: StreetPlot, vc2A: Vector2, vc2D: Vector2, vc2N: Vector2, fltLong: float) -> void:
	var rngRoll: RandomNumberGenerator = objPlot.rngRoll
	var fltAmount: float = objPlot.resSettings.fltParkedCars * _share(objPlot, Share.CARS)
	# They face the way the traffic on this side goes.
	var fltHand: float = -1.0 if objPlot.objData.bolDriveOnLeft else 1.0
	var vc2Way: Vector2 = Vector2(-vc2N.y, vc2N.x) * fltHand
	var fltS: float = FLT_CORNER + 4.0 + rngRoll.randf() * 6.0
	while fltS < fltLong - FLT_CORNER - 4.0:
		if not objPlot.roll(FLT_CARS, fltAmount):
			fltS += FLT_CAR_STEP * 2.0
			continue
		for intI: int in range(1 + rngRoll.randi() % 4):
			var vc2At: Vector2 = vc2A + vc2D * fltS + vc2N * rngRoll.randf_range(-0.1, 0.1)
			fltS += FLT_CAR_STEP * rngRoll.randf_range(1.0, 1.12)
			if fltS > fltLong - FLT_CORNER:
				break
			if not objPlot.is_free(vc2At + vc2D * 1.4, 1.35) or not objPlot.is_free(vc2At - vc2D * 1.4, 1.35):
				continue
			var intPaint: int = rngRoll.randi() % TrafficModels.ARR_PAINT.size()
			objPlot.put_leaning(StreetKinds.PARKED[ARR_CARS[rngRoll.randi() % ARR_CARS.size()]], vc2At, CityBlockout.Y_SLAB * 0.5, vc2Way,
				FLT_CAR_LEAN * fltHand, TrafficModels.ARR_PAINT[intPaint].srgb_to_linear())
			objPlot.take(vc2At + vc2D * 1.4, 1.35)
			objPlot.take(vc2At - vc2D * 1.4, 1.35)
		fltS += FLT_CAR_STEP * 1.5


## The cars that stand on the driveways of houses, or under the ones on stilts, and the pavement in front kept clear for them.
static func _drives(objPlot: StreetPlot) -> void:
	if not CityHomes.is_homes(objPlot.objData.intStyle):
		return
	var fltAmount: float = objPlot.resSettings.fltParkedCars * _share(objPlot, Share.CARS)
	for objBlock: CityCellData.Block in objPlot.objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.intType != CityCellData.LotType.HOUSE:
				continue
			var objHome: CityHomes.Home = CityHomes.home(objPlot.objData, objLot)
			if objHome == null or objHome.drive() == Vector2.ZERO:
				continue
			var vc2Drive: Vector2 = objHome.drive()
			var fltMid: float = (vc2Drive.x + vc2Drive.y) * 0.5
			objPlot.take(objHome.spot(fltMid, -2.0), (vc2Drive.y - vc2Drive.x) * 0.5 + 0.4)
			if not objPlot.roll(FLT_AT_HOME, fltAmount):
				continue
			# On a wide drive it leaves room for a second one.
			if vc2Drive.y - vc2Drive.x > 4.5:
				fltMid += (vc2Drive.y - vc2Drive.x) * (0.25 if objPlot.rngRoll.randf() < 0.5 else -0.25)
			var fltIn: float = objHome.fltFront + 2.7 if objHome.bolKeys else maxf(objHome.fltFront - 3.1, 2.6)
			var vc2At: Vector2 = objHome.spot(fltMid, fltIn)
			if not objPlot.is_free(vc2At + objHome.vc2Back * 1.4, 1.1) or not objPlot.is_free(vc2At - objHome.vc2Back * 1.4, 1.1):
				continue
			var intPaint: int = objPlot.rngRoll.randi() % TrafficModels.ARR_PAINT.size()
			objPlot.put_leaning(StreetKinds.PARKED[ARR_CARS[objPlot.rngRoll.randi() % ARR_CARS.size()]], vc2At, CityHomesMesh.Y_DRIVE,
				objHome.vc2Back * (1.0 if objPlot.rngRoll.randf() < 0.7 else -1.0), 0.0, TrafficModels.ARR_PAINT[intPaint].srgb_to_linear())


## A hole in the pavement between two barriers, cones along the kerb beside it, and the sign for whoever
## drives up to it.
static func _roadworks(objPlot: StreetPlot, vc2At: Vector2, vc2D: Vector2, vc2N: Vector2) -> void:
	var vc2Hole: Vector2 = vc2At - vc2N * 1.7
	if not objPlot.is_free(vc2Hole + vc2D * 1.6, 1.5) or not objPlot.is_free(vc2Hole - vc2D * 1.6, 1.5):
		return
	objPlot.put(StreetKinds.ROADWORK, vc2Hole, CityBlockout.Y_SLAB, vc2N)
	for fltWay: float in [-1.0, 1.0]:
		objPlot.put(StreetKinds.BARRIER, vc2Hole + vc2D * fltWay * 2.6, CityBlockout.Y_SLAB, vc2D * fltWay)
	for intI: int in range(5):
		var vc2Cone: Vector2 = vc2At + vc2D * (float(intI) - 2.0) * 1.3 - vc2N * (0.4 + objPlot.rngRoll.randf() * 0.15)
		objPlot.put(StreetKinds.CONE, vc2Cone, CityBlockout.Y_SLAB, vc2N)
	objPlot.take(vc2Hole + vc2D * 1.6, 1.6)
	objPlot.take(vc2Hole - vc2D * 1.6, 1.6)
	var vc2Way: Vector2 = Vector2(-vc2N.y, vc2N.x) * (-1.0 if objPlot.objData.bolDriveOnLeft else 1.0)
	var vc2Sign: Vector2 = vc2At - vc2Way * 8.0 - vc2N * CityRoadSigns.FLT_KERB
	if objPlot.is_free(vc2Sign, 0.35):
		objPlot.put(StreetKinds.SIGN_ROADWORKS, vc2Sign, CityBlockout.Y_SLAB, -vc2Way, Color.WHITE, 0.45, false)


## With the drains on, the covers are where their shafts come up (CitySewer.Manhole), and there are no others.
static func _manholes(objPlot: StreetPlot) -> void:
	if objPlot.objData.objSewer != null:
		for objManhole: CitySewer.Manhole in objPlot.objData.objSewer.arrManholes:
			objPlot.put(StreetKinds.MANHOLE, objManhole.vc2P, 0.045, objManhole.vc2Along)
		return
	for objStretch: CityCellData.Stretch in objPlot.objData.arrStretches:
		var objRoad: CityCellData.Road = objStretch.objRoad
		if objRoad.intDeck != CityCellData.Deck.GROUND or objRoad.intClass == CityCellData.RoadClass.DIAGONAL:
			continue
		var vc2D: Vector2 = objRoad.direction()
		var vc2R: Vector2 = Vector2(-vc2D.y, vc2D.x) * (objRoad.fltWidth * (0.25 if objRoad.intClass == CityCellData.RoadClass.STREET else 0.125))
		var fltS: float = objStretch.fltFrom + objPlot.rngRoll.randf_range(8.0, FLT_MANHOLES)
		while fltS < objStretch.fltTo - 6.0:
			var vc2At: Vector2 = objRoad.vc2A + vc2D * fltS + vc2R * (1.0 if objPlot.rngRoll.randf() < 0.5 else -1.0)
			if objPlot.is_free(vc2At, 0.5):
				objPlot.put(StreetKinds.MANHOLE, vc2At, 0.045, vc2D)
			fltS += FLT_MANHOLES * objPlot.rngRoll.randf_range(0.7, 1.4)


# ---------------------------------------------------------------- steam

## The steam that is heard (CitySoundSpots): from a grate by the kerb, or a vent beside a warehouse's door.
static func _steam(objPlot: StreetPlot) -> void:
	if not objPlot.resSettings.bolSteam:
		return
	var pckSpots: PackedFloat32Array = objPlot.objData.pckSounds
	for intI: int in range(0, pckSpots.size(), CitySoundSpots.INT_FLOATS):
		if int(pckSpots[intI + 3]) != CitySoundSpots.Kind.STEAM:
			continue
		var vc2At: Vector2 = Vector2(pckSpots[intI], pckSpots[intI + 2])
		var fltUp: float = pckSpots[intI + 1] - objPlot.objOut.ground_at(vc2At.x, vc2At.y)
		var colSteam: Color = Color(objPlot.rngRoll.randf(), objPlot.rngRoll.randf_range(0.8, 1.25), 1.0, 1.0)
		if fltUp < 1.0:
			if objPlot.is_free(vc2At, 0.3):
				objPlot.put(StreetKinds.VENT, vc2At, 0.04, Vector2.UP)
				objPlot.put(StreetKinds.STEAM, vc2At, 0.1, Vector2.UP, colSteam, 0.8, false)
			continue
		var vc2Out: Vector2 = _out_of_door(objPlot.objData, vc2At)
		if vc2Out != Vector2.ZERO:
			vc2At += Vector2(-vc2Out.y, vc2Out.x) * 2.6
			objPlot.put(StreetKinds.WALL_VENT, vc2At, fltUp, vc2Out, Color.WHITE, 0.0, false)
			colSteam.g *= 0.8
			objPlot.put(StreetKinds.STEAM, vc2At + vc2Out * 0.5, fltUp, vc2Out, colSteam, 0.0, false)


## The way out of the plain building whose door this is, or zero.
static func _out_of_door(objData: CityCellData, vc2Door: Vector2) -> Vector2:
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if not is_plain(objLot) or objLot.vc2Door.distance_squared_to(vc2Door) > 0.01:
				continue
			var pckWalls: PackedVector2Array = CityGeom.positive(objLot.pckPolygon)
			for intI: int in range(pckWalls.size()):
				var vc2A: Vector2 = pckWalls[intI]
				var vc2B: Vector2 = pckWalls[(intI + 1) % pckWalls.size()]
				var vc2D: Vector2 = (vc2B - vc2A).normalized()
				# With room for the vent on that side of the door.
				if CityGeom.closest_on_segment(vc2Door, vc2A, vc2B).distance_to(vc2Door) < 0.3 and (vc2B - vc2Door).dot(vc2D) > 3.2:
					return Vector2(vc2D.y, -vc2D.x)
	return Vector2.ZERO


# ---------------------------------------------------------------- the leftover corners

## What goes with the small buildings there (CityKiosks): their steam, a car outside the police station, a news stand's boxes, and
## room in front of the shops.
static func _kiosks(objPlot: StreetPlot) -> void:
	for objShop: CityKiosks.Shop in objPlot.objData.arrKiosks:
		if objPlot.resSettings.bolSteam:
			for intI: int in range(objShop.pckVents.size()):
				var vc3Vent: Vector3 = objShop.pckVents[intI]
				var vc2Vent: Vector2 = Vector2(vc3Vent.x, vc3Vent.z)
				# A cup steams less than a chimney.
				var fltSize: float = 0.45 if objShop.intKind == CityKiosks.Kind.COFFEE else lerpf(0.75, 1.1, objShop.roll(60 + intI))
				objPlot.put(StreetKinds.STEAM, vc2Vent, objShop.fltLevel + vc3Vent.y - objPlot.objOut.ground_at(vc2Vent.x, vc2Vent.y), Vector2.UP,
					Color(objShop.roll(70 + intI), fltSize, 1.0, 1.0), 0.0, false)
		if objShop.intKind == CityKiosks.Kind.PLANT:
			continue
		if objShop.intKind == CityKiosks.Kind.POLICE:
			_patrol_car(objPlot, objShop)
		elif objShop.intKind == CityKiosks.Kind.NEWS:
			for intI: int in range(2):
				_try(objPlot, StreetKinds.NEWSPAPER, objShop.before(-minf(objShop.front() * 0.5 - 0.3, 2.5) + 0.62 * float(intI), 0.95), objShop.way_out(), 0.28,
					ARR_NEWS_COLOURS[objShop.pick(ARR_NEWS_COLOURS.size(), 80 + intI)])
		var fltAlong: float = 1.0 - objShop.front() * 0.5
		while fltAlong < objShop.front() * 0.5:
			objPlot.take(objShop.before(fltAlong, 0.6), 0.9)
			fltAlong += 1.6


## A police car on the pavement in front, out of the traffic's way, beside the doors rather than across them.
static func _patrol_car(objPlot: StreetPlot, objShop: CityKiosks.Shop) -> void:
	if objShop.fltKerb < FLT_PATROL + 1.9:
		return
	var vc2Along: Vector2 = (objShop.vc2Right - objShop.vc2Left).normalized()
	var fltFirst: float = 1.0 if objShop.roll(90) < 0.5 else -1.0
	for fltAside: float in [4.4 * fltFirst, -4.4 * fltFirst, 6.5 * fltFirst, -6.5 * fltFirst]:
		var vc2At: Vector2 = objShop.before(fltAside, objShop.fltKerb - FLT_PATROL)
		if absf(fltAside) + 1.0 > objShop.front() * 0.5 or not objPlot.is_free(vc2At + vc2Along * 1.4, 1.1) or not objPlot.is_free(vc2At - vc2Along * 1.4, 1.1):
			continue
		objPlot.put(StreetKinds.PARKED[TrafficModels.Kind.POLICE], vc2At, CityBlockout.Y_SLAB, vc2Along * fltFirst, TrafficModels.ARR_PAINT[INT_POLICE_PAINT].srgb_to_linear())
		objPlot.take(vc2At + vc2Along * 1.4, 1.2)
		objPlot.take(vc2At - vc2Along * 1.4, 1.2)
		return


# ---------------------------------------------------------------- walls, gaps and alleys

## True for a building whose walls stand straight up from its lot's outline: the other shapes have no
## certain place to hang things on.
static func is_plain(objLot: CityCellData.Lot) -> bool:
	return objLot.fltHeight >= 5.0 and objLot.intPeople == CityPeople.Kind.HUMAN and objLot.intLandmark < 0 and objLot.intPart < 0 \
		and objLot.intWalled < 0 and not objLot.bolTrench and not objLot.bolNightclub and not objLot.bolDragonTower \
		and objLot.intType != CityCellData.LotType.KIOSK and objLot.intType != CityCellData.LotType.HOUSE


static func _walls(objPlot: StreetPlot, objBlock: CityCellData.Block) -> void:
	var arrAlleys: Array[CityCellData.Road] = []
	for objRoad: CityCellData.Road in objPlot.objData.arrRoads:
		if objRoad.intClass == CityCellData.RoadClass.ALLEY and CityGeom.contains_convex(objBlock.pckPolygon, (objRoad.vc2A + objRoad.vc2B) * 0.5):
			arrAlleys.append(objRoad)
	for intLot: int in range(objBlock.arrLots.size()):
		var objLot: CityCellData.Lot = objBlock.arrLots[intLot]
		if objLot.fltHeight <= 0.0 or objLot.bolTrench or objLot.intWalled >= 0 or objLot.intType == CityCellData.LotType.HOUSE \
				or objLot.intType == CityCellData.LotType.GRAVES or CityGraveyard.is_part(objLot):
			continue
		var bolPlain: bool = is_plain(objLot)
		var pckWalls: PackedVector2Array = CityGeom.positive(objLot.pckPolygon)
		for intI: int in range(pckWalls.size()):
			var vc2A: Vector2 = pckWalls[intI]
			var vc2D: Vector2 = pckWalls[(intI + 1) % pckWalls.size()] - vc2A
			var fltLong: float = vc2D.length()
			if fltLong < 5.0:
				continue
			vc2D /= fltLong
			var vc2N: Vector2 = Vector2(vc2D.y, -vc2D.x)
			var arrSide: Array = _side(objBlock, intLot, vc2A + vc2D * fltLong * 0.5, vc2N, arrAlleys)
			var intSide: Side = arrSide[0]
			# A terraced plaza is higher than the ground at the wall's foot.
			if intSide == Side.SHUT or (intSide == Side.YARD and objPlot.is_terraced(vc2A + vc2D * fltLong * 0.5 + vc2N * 1.5)):
				continue
			if intSide == Side.STREET:
				_front(objPlot, objLot, vc2A, vc2D, vc2N, fltLong)
			elif intSide != Side.GAP or int(arrSide[2]) > intLot:
				# Of two buildings on a gap, the first one fills it.
				_trash(objPlot, objBlock, vc2A, vc2D, vc2N, fltLong, intSide, float(arrSide[1]))
			if bolPlain:
				_on_wall(objPlot, objBlock, objLot, vc2A, vc2D, vc2N, fltLong, intSide, float(arrSide[1]))


## What a wall looks out on from its middle: [Side, how far off, the lot's index if it is a building].
static func _side(objBlock: CityCellData.Block, intLot: int, vc2Mid: Vector2, vc2N: Vector2, arrAlleys: Array[CityCellData.Road]) -> Array:
	var vc2Far: Vector2 = vc2Mid + vc2N * FLT_LOOK
	var fltNear: float = INF
	var intNear: int = -1
	for intI: int in range(objBlock.arrLots.size()):
		var objOther: CityCellData.Lot = objBlock.arrLots[intI]
		if intI == intLot or objOther.fltHeight <= 0.0:
			continue
		var pckHit: PackedVector2Array = CityGeom.clip_segment_convex(vc2Mid, vc2Far, objOther.pckPolygon)
		if not pckHit.is_empty() and pckHit[0].distance_to(vc2Mid) < fltNear:
			fltNear = pckHit[0].distance_to(vc2Mid)
			intNear = intI
	if intNear >= 0:
		return [Side.GAP if fltNear >= FLT_GAP_THIN else Side.SHUT, fltNear, intNear]
	for objAlley: CityCellData.Road in arrAlleys:
		if CityGeom.segment_cross(vc2Mid, vc2Far, objAlley.vc2A, objAlley.vc2B) != null:
			return [Side.ALLEY, 4.0, -1]
	if not CityGeom.contains_convex(objBlock.pckPolygon, vc2Far):
		return [Side.STREET, FLT_LOOK, -1]
	return [Side.YARD, FLT_LOOK, -1]


## A vending machine or a food stall against a wall on the street, or a few boxes left out.
static func _front(objPlot: StreetPlot, objLot: CityCellData.Lot, vc2A: Vector2, vc2D: Vector2, vc2N: Vector2, fltLong: float) -> void:
	var rngRoll: RandomNumberGenerator = objPlot.rngRoll
	var fltStalls: float = objPlot.resSettings.fltStalls * _share(objPlot, Share.STALLS)
	var vc2At: Vector2 = vc2A + vc2D * rngRoll.randf_range(1.6, fltLong - 1.6)
	if objPlot.roll(0.17, fltStalls):
		var colFirst: Color = _pick(objPlot, ARR_VENDING_COLOURS)
		for intI: int in range(1 + rngRoll.randi() % 2):
			var vc2Next: Vector2 = vc2At + vc2D * 1.08 * float(intI)
			if (vc2Next - vc2A).dot(vc2D) < fltLong - 0.7:
				_try(objPlot, StreetKinds.VENDING, vc2Next + vc2N * 0.46, vc2N, 0.53, colFirst if intI == 0 else _pick(objPlot, ARR_VENDING_COLOURS))
	elif objPlot.roll(0.06, fltStalls):
		if fltLong > 5.0:
			_try(objPlot, StreetKinds.STALL, vc2A + vc2D * rngRoll.randf_range(1.9, fltLong - 1.9) + vc2N * 0.8, vc2N, 1.5, _pick(objPlot, ARR_STALL_COLOURS))
	elif objPlot.roll(0.16 if objLot.intType == CityCellData.LotType.SHOP else 0.07, objPlot.resSettings.fltTrash * _share(objPlot, Share.TRASH)):
		_bags(objPlot, vc2At + vc2N * 0.45, vc2D, 2 + rngRoll.randi() % 3)
		if rngRoll.randf() < 0.5:
			_boxes(objPlot, vc2At + vc2N * 0.45 - vc2D * 0.9, vc2D, 2)


## A dumpster and what lies round it, in a gap, an alley or a yard: near the end that is seen from the street.
static func _trash(objPlot: StreetPlot, objBlock: CityCellData.Block, vc2A: Vector2, vc2D: Vector2, vc2N: Vector2, fltLong: float,
		intSide: Side, fltGap: float) -> void:
	var rngRoll: RandomNumberGenerator = objPlot.rngRoll
	var fltAmount: float = objPlot.resSettings.fltTrash * _share(objPlot, Share.TRASH)
	var bolFromA: bool = _to_kerb(objBlock, vc2A) < _to_kerb(objBlock, vc2A + vc2D * fltLong)
	var fltIn: float = rngRoll.randf_range(1.6, clampf(fltLong * 0.6, 2.0, 11.0))
	if intSide == Side.ALLEY:
		fltIn = rngRoll.randf_range(1.6, fltLong - 1.6)
	var vc2In: Vector2 = vc2D if bolFromA else -vc2D
	var vc2At: Vector2 = (vc2A if bolFromA else vc2A + vc2D * fltLong) + vc2In * fltIn
	if fltGap < FLT_GAP_WIDE:
		if objPlot.roll(0.4, fltAmount):
			_bags(objPlot, vc2At + vc2N * fltGap * 0.5, vc2D, 2 + rngRoll.randi() % 3)
		if objPlot.roll(0.25, fltAmount):
			_boxes(objPlot, vc2At + vc2N * fltGap * 0.5 + vc2In * 2.2, vc2D, 1 + rngRoll.randi() % 3)
		return
	# The buildings are not always square to each other: a gap can be narrower further in.
	if not _is_open(objBlock, vc2At, vc2D * 1.8, vc2N * 1.5):
		return
	if objPlot.roll(0.22 if intSide == Side.YARD else 0.5, fltAmount) and _try(objPlot, StreetKinds.DUMPSTER, vc2At + vc2N * 0.72, vc2N, 1.05, _pick(objPlot, ARR_DUMPSTER_COLOURS)):
		_bags(objPlot, vc2At + vc2N * 0.55 + vc2In * 1.5, vc2D, 1 + rngRoll.randi() % 4)
		if rngRoll.randf() < 0.35:
			_boxes(objPlot, vc2At + vc2N * 0.5 - vc2In * 1.55, vc2D, 1)
	if objPlot.roll(0.3, fltAmount):
		var vc2Next: Vector2 = vc2At + vc2In * 4.2
		if (vc2Next - vc2A).dot(vc2D) > 1.0 and (vc2Next - vc2A).dot(vc2D) < fltLong - 1.0:
			if rngRoll.randf() < 0.45:
				_pallets(objPlot, vc2Next + vc2N * 0.75, vc2N)
			else:
				_boxes(objPlot, vc2Next + vc2N * 0.5, vc2D, 2 + rngRoll.randi() % 3)


## True if no building reaches into the space in front of a wall: vc2Side to each side of vc2At, vc2Out out from it.
static func _is_open(objBlock: CityCellData.Block, vc2At: Vector2, vc2Side: Vector2, vc2Out: Vector2) -> bool:
	for objLot: CityCellData.Lot in objBlock.arrLots:
		if objLot.fltHeight <= 0.0:
			continue
		for fltWay: float in [-1.0, 0.0, 1.0]:
			if not CityGeom.clip_segment_convex(vc2At + vc2Side * fltWay + vc2Out * 0.05, vc2At + vc2Side * fltWay + vc2Out, objLot.pckPolygon).is_empty():
				return false
	return true


static func _to_kerb(objBlock: CityCellData.Block, vc2At: Vector2) -> float:
	return CityGeom.closest_on_boundary(objBlock.pckPolygon, vc2At).distance_to(vc2At)


## A few trash bags in a heap along a wall, each its own size and turn.
static func _bags(objPlot: StreetPlot, vc2At: Vector2, vc2D: Vector2, intCount: int) -> void:
	var rngRoll: RandomNumberGenerator = objPlot.rngRoll
	for intI: int in range(intCount):
		var vc2Bag: Vector2 = vc2At + vc2D * 0.55 * float(intI) + Vector2(rngRoll.randf_range(-0.12, 0.12), rngRoll.randf_range(-0.12, 0.12))
		if objPlot.is_free(vc2Bag, 0.25):
			objPlot.put(StreetKinds.BAG, vc2Bag, CityBlockout.Y_SLAB, Vector2.from_angle(rngRoll.randf() * TAU), _shade(objPlot, Color.WHITE, 0.5), 0.27)


## Cardboard boxes in a row, some with another on top.
static func _boxes(objPlot: StreetPlot, vc2At: Vector2, vc2D: Vector2, intCount: int) -> void:
	var rngRoll: RandomNumberGenerator = objPlot.rngRoll
	for intI: int in range(intCount):
		var vc2Box: Vector2 = vc2At + vc2D * 0.75 * float(intI)
		if not objPlot.is_free(vc2Box, 0.34):
			continue
		var fltTurn: float = vc2D.angle() + PI * 0.5 + rngRoll.randf_range(-0.3, 0.3)
		objPlot.put(StreetKinds.CRATE, vc2Box, CityBlockout.Y_SLAB, Vector2.from_angle(fltTurn), _shade(objPlot, Color.WHITE, 0.35), 0.36)
		if rngRoll.randf() < 0.35:
			objPlot.put(StreetKinds.CRATE, vc2Box, CityBlockout.Y_SLAB + 0.52, Vector2.from_angle(fltTurn + rngRoll.randf_range(-0.4, 0.4)), _shade(objPlot, Color.WHITE, 0.35))


static func _pallets(objPlot: StreetPlot, vc2At: Vector2, vc2N: Vector2) -> void:
	if not objPlot.is_free(vc2At, 0.7):
		return
	for intI: int in range(2 + objPlot.rngRoll.randi() % 5):
		objPlot.put(StreetKinds.PALLET, vc2At, CityBlockout.Y_SLAB + 0.145 * float(intI), vc2N.rotated(objPlot.rngRoll.randf_range(-0.06, 0.06)), _shade(objPlot, Color.WHITE, 0.3))
	objPlot.take(vc2At, 0.7)


## Power and phone boxes, pipes, air conditioners, posters and fire escapes, each on its own stretch of the wall.
static func _on_wall(objPlot: StreetPlot, objBlock: CityCellData.Block, objLot: CityCellData.Lot, vc2A: Vector2, vc2D: Vector2, vc2N: Vector2,
		fltLong: float, intSide: Side, fltGap: float) -> void:
	var rngRoll: RandomNumberGenerator = objPlot.rngRoll
	var fltAmount: float = objPlot.resSettings.fltWalls * _share(objPlot, Share.WALLS)
	var bolStreet: bool = intSide == Side.STREET
	# The shares of the wall that are taken, and the door with the sign over it, metres along it.
	var arrTaken: Array[Vector2] = []
	var fltDoor: float = (objLot.vc2Door - vc2A).dot(vc2D)
	if objLot.strAddress != "" and absf((objLot.vc2Door - vc2A).dot(vc2N)) < 1.0:
		var fltHalf: float = 4.2 if objLot.intType == CityCellData.LotType.SHOP or objLot.bolPizza else 1.8
		arrTaken.append(Vector2(fltDoor - fltHalf, fltDoor + fltHalf))
	var bolHomes: bool = objLot.intType == CityCellData.LotType.MIDRISE or objLot.intType == CityCellData.LotType.GOTHIC
	if bolHomes and objLot.fltHeight >= 11.0 and fltGap >= 1.5 and objPlot.roll(0.16 if bolStreet else 0.45, objPlot.resSettings.fltFireEscapes):
		var fltS: float = _wall_spot(rngRoll, arrTaken, fltLong, 2.4)
		if fltS >= 0.0 and objPlot.is_free(vc2A + vc2D * fltS + vc2N * 0.6, 0.6) and _is_open(objBlock, vc2A + vc2D * fltS, vc2D * 2.3, vc2N * 1.3):
			var fltY: float = FLT_FIRST_FLOOR
			while fltY + StreetModels.FLT_STOREY < objLot.fltHeight + 0.4:
				_hang(objPlot, StreetKinds.FIRE_ESCAPE, vc2A + vc2D * fltS, fltY, vc2N)
				fltY += StreetModels.FLT_STOREY
	if objPlot.roll(0.22 if bolStreet else 0.5, fltAmount):
		var fltS: float = _wall_spot(rngRoll, arrTaken, fltLong, 0.4)
		if fltS >= 0.0 and objPlot.is_free(vc2A + vc2D * fltS + vc2N * 0.3, 0.2):
			_hang(objPlot, StreetKinds.POWER_BOX, vc2A + vc2D * fltS, CityBlockout.Y_SLAB + 1.45, vc2N, _shade(objPlot, Color.WHITE, 0.3))
	if objPlot.roll(0.25 if bolStreet else 0.4, fltAmount):
		var fltS: float = _wall_spot(rngRoll, arrTaken, fltLong, 0.35)
		if fltS >= 0.0 and objPlot.is_free(vc2A + vc2D * fltS + vc2N * 0.3, 0.2):
			_hang(objPlot, StreetKinds.PHONE_BOX, vc2A + vc2D * fltS, CityBlockout.Y_SLAB + 1.35, vc2N, _shade(objPlot, Color.WHITE, 0.3))
	if objPlot.roll(0.12 if bolStreet else 0.45, fltAmount):
		var fltS: float = _wall_spot(rngRoll, arrTaken, fltLong, 0.25)
		if fltS >= 0.0:
			var fltY: float = 0.1
			while fltY + StreetModels.FLT_PIPE < minf(objLot.fltHeight, 14.0):
				_hang(objPlot, StreetKinds.PIPE, vc2A + vc2D * fltS, fltY, vc2N)
				fltY += StreetModels.FLT_PIPE
	if objLot.intType != CityCellData.LotType.SKYSCRAPER:
		for intI: int in range(mini(ceili(fltLong / 9.0), 4)):
			if not objPlot.roll(0.22 if bolStreet else 0.4, fltAmount):
				continue
			var fltS: float = _wall_spot(rngRoll, arrTaken, fltLong, 0.6)
			var fltY: float = FLT_FIRST_FLOOR + 0.5 + StreetModels.FLT_STOREY * float(rngRoll.randi() % 3)
			if fltS >= 0.0 and fltY + 1.0 < objLot.fltHeight:
				_hang(objPlot, StreetKinds.AIR_CON, vc2A + vc2D * fltS, fltY, vc2N, _shade(objPlot, Color.WHITE, 0.35))
	_posters(objPlot, arrTaken, vc2A, vc2D, vc2N, fltLong, intSide, fltAmount)
	if intSide != Side.YARD:
		CityStains.paste(objPlot, arrTaken, vc2A, vc2D, vc2N, fltLong, bolStreet, _share(objPlot, Share.WALLS))


static func _posters(objPlot: StreetPlot, arrTaken: Array[Vector2], vc2A: Vector2, vc2D: Vector2, vc2N: Vector2, fltLong: float, intSide: Side, fltAmount: float) -> void:
	var rngRoll: RandomNumberGenerator = objPlot.rngRoll
	if intSide == Side.YARD or not objPlot.roll(0.3 if intSide == Side.STREET else 0.25, fltAmount):
		return
	# Posters go up a few at a time.
	var fltFrom: float = _wall_spot(rngRoll, arrTaken, fltLong, 1.6)
	if fltFrom < 0.0 or not objPlot.is_free(vc2A + vc2D * fltFrom + vc2N * 0.3, 0.2):
		return
	var strPoster: String = StreetKinds.POSTERS[rngRoll.randi() % StreetKinds.POSTERS.size()]
	var colPoster: Color = _pick(objPlot, ARR_POSTER_COLOURS)
	for intI: int in range(1 + rngRoll.randi() % 3):
		if rngRoll.randf() < 0.35:
			strPoster = StreetKinds.POSTERS[rngRoll.randi() % StreetKinds.POSTERS.size()]
			colPoster = _pick(objPlot, ARR_POSTER_COLOURS)
		var fltS: float = fltFrom - 0.95 + 0.95 * float(intI)
		_hang(objPlot, strPoster, vc2A + vc2D * fltS, CityBlockout.Y_SLAB + 1.65 + rngRoll.randf_range(-0.08, 0.08), vc2N,
			colPoster if strPoster == StreetKinds.POSTERS[0] else _shade(objPlot, Color.WHITE, 0.3), rngRoll.randf_range(-0.05, 0.05))


static func _hang(objPlot: StreetPlot, strKind: String, vc2At: Vector2, fltY: float, vc2N: Vector2, colIn: Color = Color.WHITE, fltTilt: float = 0.0) -> void:
	var basAt: Basis = Basis(Vector3(-vc2N.y, 0.0, vc2N.x), Vector3.UP, Vector3(-vc2N.x, 0.0, -vc2N.y)) * Basis(Vector3.BACK, fltTilt)
	objPlot.put_at(strKind, Transform3D(basAt, Vector3(vc2At.x, fltY, vc2At.y)), colIn)


## A place on a wall with fltHalf metres free to each side, which is then taken, or -1.
static func _wall_spot(rngRoll: RandomNumberGenerator, arrTaken: Array[Vector2], fltLong: float, fltHalf: float) -> float:
	if fltLong < fltHalf * 2.0 + 0.6:
		return -1.0
	for intTry: int in range(4):
		var fltS: float = rngRoll.randf_range(fltHalf + 0.3, fltLong - fltHalf - 0.3)
		var bolFree: bool = true
		for vc2Span: Vector2 in arrTaken:
			if fltS + fltHalf > vc2Span.x and fltS - fltHalf < vc2Span.y:
				bolFree = false
				break
		if bolFree:
			arrTaken.append(Vector2(fltS - fltHalf, fltS + fltHalf))
			return fltS
	return -1.0


# ---------------------------------------------------------------- benches

## Round each park and square: most just inside it with their backs to the street, some on the pavement
## looking out.
static func _benches(objPlot: StreetPlot) -> void:
	for objBlock: CityCellData.Block in objPlot.objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.fltHeight > 0.0 or objLot.bolTrench or objLot.intWalled >= 0 or objLot.intPart >= 0:
				continue
			if objLot.intType != CityCellData.LotType.PARK and objLot.intType != CityCellData.LotType.PLAZA:
				continue
			var pckEdge: PackedVector2Array = CityGeom.positive(objLot.pckPolygon)
			for intI: int in range(pckEdge.size()):
				var vc2A: Vector2 = pckEdge[intI]
				var vc2D: Vector2 = pckEdge[(intI + 1) % pckEdge.size()] - vc2A
				var fltLong: float = vc2D.length()
				if fltLong < 7.0:
					continue
				vc2D /= fltLong
				_bench_row(objPlot, vc2A, vc2D, Vector2(vc2D.y, -vc2D.x), fltLong, objBlock, objLot)


static func _bench_row(objPlot: StreetPlot, vc2A: Vector2, vc2D: Vector2, vc2N: Vector2, fltLong: float, objBlock: CityCellData.Block,
		objLot: CityCellData.Lot) -> void:
	var rngRoll: RandomNumberGenerator = objPlot.rngRoll
	var fltS: float = rngRoll.randf_range(3.0, minf(FLT_BENCH_STEP, fltLong - 3.0))
	while fltS < fltLong - 2.5:
		if objPlot.roll(0.55, objPlot.resSettings.fltBenches):
			var bolOutside: bool = rngRoll.randf() < 0.3
			var vc2At: Vector2 = vc2A + vc2D * fltS + vc2N * (0.75 if bolOutside else -0.95)
			var bolTerraced: bool = not bolOutside and not objLot.arrTerraces.is_empty()
			objPlot.bolOnTerraces = bolTerraced
			var fltUp: float = _bench_up(objPlot, objLot, vc2At, 0.95, bolOutside)
			if not is_nan(fltUp) and objPlot.is_free(vc2At, 0.95) and CityGeom.contains_convex(objBlock.pckPolygon, vc2At + vc2N * 0.5):
				objPlot.put(StreetKinds.BENCH, vc2At, fltUp, vc2N if bolOutside else -vc2N, _shade(objPlot, Color.WHITE, 0.3), 1.0, not bolTerraced)
				if rngRoll.randf() < 0.35:
					var vc2Bin: Vector2 = vc2At + vc2D * 1.5
					fltUp = _bench_up(objPlot, objLot, vc2Bin, 0.4, bolOutside)
					if not is_nan(fltUp) and objPlot.is_free(vc2Bin, 0.4):
						objPlot.put(StreetKinds.BIN, vc2Bin, fltUp, vc2N, _shade(objPlot), 0.4, not bolTerraced)
			objPlot.bolOnTerraces = false
		fltS += FLT_BENCH_STEP * rngRoll.randf_range(0.8, 1.3)


## How high over the ground a bench stands: on the pavement, the lot, or its terrace (NAN: no room there).
static func _bench_up(objPlot: StreetPlot, objLot: CityCellData.Lot, vc2At: Vector2, fltR: float, bolOutside: bool) -> float:
	if bolOutside:
		return CityBlockout.Y_SLAB
	if objLot.arrTerraces.is_empty():
		return FLT_LOT_TOP
	return CityPlazaMesh.level_at(objLot, vc2At, fltR) - objPlot.objOut.ground_at(vc2At.x, vc2At.y)


## On the footpath along the water, looking out over the parapet.
static func _shore_benches(objPlot: StreetPlot) -> void:
	var objData: CityCellData = objPlot.objData
	if not objData.bolShore or objData.fltShoreParkWidth < CityStreets.FLT_FOOTPATH:
		return
	var fltNext: float = objPlot.rngRoll.randf() * 30.0
	for intI: int in range(0, objData.pckShore.size() - 1, 2):
		var vc2P: Vector2 = objData.pckShore[intI]
		var vc2D: Vector2 = objData.pckShore[intI + 1] - vc2P
		var fltLong: float = vc2D.length()
		fltNext -= fltLong
		if fltNext > 0.0 or fltLong < 3.0:
			continue
		fltNext = objPlot.rngRoll.randf_range(18.0, 42.0) / maxf(objPlot.resSettings.fltBenches, 0.01)
		if objPlot.resSettings.fltBenches <= 0.0 or CityHighwayStreets.covers(objData.arrCorridors, vc2P, vc2P + vc2D):
			continue
		if objData.near_bridge_corridor(vc2P, vc2P + vc2D, 5.0) or CityStreets._near_bridge(objData, vc2P + vc2D * 0.5) or CityStreets._near_pier(objData, vc2P + vc2D * 0.5):
			continue
		var arrKept: Array[Vector2] = CityShoreWays.kept_spans(objData, vc2P, vc2P + vc2D)
		if arrKept.size() != 1 or arrKept[0] != Vector2(0.0, 1.0):
			continue
		var vc2In: Vector2 = Vector2(-vc2D.y, vc2D.x) / fltLong
		var vc2At: Vector2 = vc2P + vc2D * 0.5 + vc2In * 2.3
		if objPlot.is_free(vc2At, 0.95):
			objPlot.put(StreetKinds.BENCH, vc2At, CityStreets.Y_PARK + 0.03, -vc2In, _shade(objPlot, Color.WHITE, 0.3), 1.0)
