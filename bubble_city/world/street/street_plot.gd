class_name StreetPlot
extends RefCounted
## One district while CityRoadSigns and CityClutter place things in it (worker thread): what must stay
## clear, what is already taken, and the way things are put down. Everything comes from the district's
## seed, so it is the same on every visit.

## Taken spots are kept in squares of this size, metres.
const FLT_SQUARE: float = 6.0
## Things stand this far into the pavement or lot under them, so none float on a slope, metres.
const FLT_SINK: float = 0.02
## An alley is kept clear this far past its ends too, metres: it can meet the kerb at a slant.
const FLT_MOUTH: float = 1.5
## The corners of one solid box (CityMeshBuilder.box_xf): six sides of two triangles.
const INT_BOX: int = 36

var objData: CityCellData
## Any of the cell's builders that follows the ground: instances go through it.
var objOut: CityMeshBuilder
## Only for what put_at() finds solid: CityChunk.clear_solid takes it apart again.
var objCol: CityMeshBuilder
var resSettings: StreetSettings
var rngRoll: RandomNumberGenerator = RandomNumberGenerator.new()
## For the marks and pasted posters, so that how many there are changes nothing else.
var rngMarks: RandomNumberGenerator = RandomNumberGenerator.new()
## Where nothing may stand: highways, garages, stairs and trenches, and buildings over the road.
var arrKeep: Array[PackedVector2Array] = []
var arrKeepBoxes: Array[Rect2] = []
## Plazas in terraces (CityPlazaMesh), which stand higher than the ground: only what asks for its height
## there may stand on them, with bolOnTerraces.
var arrTerraced: Array[PackedVector2Array] = []
var bolOnTerraces: bool = false
## The district's alleys. The pavement stops at them, so nothing stands there, unless bolInAlleys (what
## lies along a building's walls).
var arrAlleys: Array[CityCellData.Road] = []
var bolInAlleys: bool = false
## Circles that are taken (x, y, radius), by square.
var dicTaken: Dictionary[Vector2i, PackedVector3Array] = {}


func _init(objDataIn: CityCellData, objOutIn: CityMeshBuilder, objColIn: CityMeshBuilder, resSettingsIn: StreetSettings) -> void:
	objData = objDataIn
	objOut = objOutIn
	objCol = objColIn
	resSettings = resSettingsIn
	rngRoll.seed = CitySettings.hash_ints([objData.intSeed, 960])
	rngMarks.seed = CitySettings.hash_ints([objData.intSeed, 961])
	_gather()


func _gather() -> void:
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intClass == CityCellData.RoadClass.ALLEY:
			arrAlleys.append(objRoad)
	for pckArea: PackedVector2Array in objData.arrCorridors + objData.arrLowRamps:
		keep(pckArea)
	for objGarage: CityCellData.Garage in objData.arrGarages:
		# Its ground and the pavement in front, which you drive over.
		var vc2H: Vector2 = objGarage.vc2Size * 0.5
		keep(PackedVector2Array([objGarage.spot(Vector2(-vc2H.x, -vc2H.y)), objGarage.spot(Vector2(vc2H.x, -vc2H.y)),
			objGarage.spot(Vector2(vc2H.x, vc2H.y + 7.0)), objGarage.spot(Vector2(-vc2H.x, vc2H.y + 7.0))]))
	for objSite: CityAirports.Site in objData.arrLowSites:
		if objSite.intKind == CityAirports.Kind.GOLF:
			keep(objSite.outline(objData.fltOriginX, objData.fltOriginZ, CityGolf.FLT_BAND, 14.5, 1000.0))
	for objCrossing: CityCellData.Crossing in objData.arrCrossings:
		keep(objCrossing.outline(objCrossing.fltHalf + objCrossing.fltBase, objCrossing.fltWide + 3.0))
	var arrHoles: Array = objData.arrSubwayHoles.duplicate()
	if objData.objSewer != null:
		arrHoles.append_array(objData.objSewer.arrEntrances)
	for varHole: Variant in arrHoles:
		keep((varHole as CitySewer.Entrance).outline(3.0))
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if not objLot.arrTerraces.is_empty():
				arrTerraced.append(objLot.pckPolygon)
			for objTerrace: CityPlazaMesh.Terrace in objLot.arrTerraces:
				for objFlight: CityPlazaMesh.Flight in objTerrace.arrFlights:
					# The way onto its steps and ramps.
					keep(objFlight.outline(2.5))
			if objLot.bolPizza:
				# Room to stop, and for the sign and the bay in front.
				take(objLot.vc2Door, 9.0)
			elif objLot.intPart == CityLandmarkAreas.Part.GRAVE_GATE:
				# The way in across the pavement, and the kerb in front of it: no parked cars.
				var vc2Half: Vector2 = Vector2(objLot.vc2Front.y, -objLot.vc2Front.x) * (CityGraveyard.FLT_OPENING * 0.5 + 0.6)
				keep(PackedVector2Array([objLot.vc2Door - vc2Half, objLot.vc2Door + vc2Half,
					objLot.vc2Door + vc2Half + objLot.vc2Front * 9.0, objLot.vc2Door - vc2Half + objLot.vc2Front * 9.0]))
			elif objLot.strAddress != "":
				take(objLot.vc2Door, 1.7)


## Nothing may stand in this shape.
func keep(pckArea: PackedVector2Array) -> void:
	if pckArea.size() < 3:
		return
	arrKeep.append(pckArea)
	arrKeepBoxes.append(CityHighwayStreets.box(pckArea).grow(0.5))


func take(vc2At: Vector2, fltR: float) -> void:
	var vc2iLow: Vector2i = Vector2i(((vc2At - Vector2.ONE * fltR) / FLT_SQUARE).floor())
	var vc2iHigh: Vector2i = Vector2i(((vc2At + Vector2.ONE * fltR) / FLT_SQUARE).floor())
	for intX: int in range(vc2iLow.x, vc2iHigh.x + 1):
		for intY: int in range(vc2iLow.y, vc2iHigh.y + 1):
			var vc2iKey: Vector2i = Vector2i(intX, intY)
			if not dicTaken.has(vc2iKey):
				dicTaken[vc2iKey] = PackedVector3Array()
			dicTaken[vc2iKey].append(Vector3(vc2At.x, vc2At.y, fltR))


## True if something fltR metres round has room at vc2At, on dry land and clear of the bus stops and alleys.
func is_free(vc2At: Vector2, fltR: float) -> bool:
	if CityBusStops.near(objData, vc2At, fltR) or (not bolInAlleys and _is_alley(vc2At, fltR)) or (not bolOnTerraces and is_terraced(vc2At)):
		return false
	var vc2iLow: Vector2i = Vector2i(((vc2At - Vector2.ONE * fltR) / FLT_SQUARE).floor())
	var vc2iHigh: Vector2i = Vector2i(((vc2At + Vector2.ONE * fltR) / FLT_SQUARE).floor())
	for intX: int in range(vc2iLow.x, vc2iHigh.x + 1):
		for intY: int in range(vc2iLow.y, vc2iHigh.y + 1):
			for vc3Spot: Vector3 in dicTaken.get(Vector2i(intX, intY), PackedVector3Array()):
				if Vector2(vc3Spot.x, vc3Spot.y).distance_squared_to(vc2At) < (vc3Spot.z + fltR) * (vc3Spot.z + fltR):
					return false
	for intI: int in range(arrKeep.size()):
		if arrKeepBoxes[intI].grow(fltR).has_point(vc2At) and (Geometry2D.is_point_in_polygon(vc2At, arrKeep[intI])
				or CityGeom.closest_on_boundary(arrKeep[intI], vc2At).distance_to(vc2At) < fltR):
			return false
	if objData.bolShore:
		for pckPiece: PackedVector2Array in objData.arrLandPieces:
			if CityGeom.contains_convex(pckPiece, vc2At):
				return true
		return false
	return true


## True on a plaza in terraces.
func is_terraced(vc2At: Vector2) -> bool:
	for pckPlaza: PackedVector2Array in arrTerraced:
		if CityGeom.contains_convex(pckPlaza, vc2At):
			return true
	return false


## True within fltR metres of an alley, or of its mouth.
func _is_alley(vc2At: Vector2, fltR: float) -> bool:
	for objAlley: CityCellData.Road in arrAlleys:
		var vc2Past: Vector2 = objAlley.direction() * FLT_MOUTH
		if CityGeom.closest_on_segment(vc2At, objAlley.vc2A - vc2Past, objAlley.vc2B + vc2Past).distance_to(vc2At) < objAlley.fltWidth * 0.5 + fltR:
			return true
	return false


## True on a pavement or lot of this district. Past its border, and by the shore, where the ground beside a road can be
## park, it is taken to be.
func is_paved(vc2At: Vector2) -> bool:
	if objData.bolShore or not CityGeom.contains_convex(objData.pckPolygon, vc2At):
		return true
	for objBlock: CityCellData.Block in objData.arrBlocks:
		if Geometry2D.is_point_in_polygon(vc2At, objBlock.pckPolygon):
			return true
	return false


## True with this chance, which fltAmount (StreetSettings) scales.
func roll(fltChance: float, fltAmount: float = 1.0) -> bool:
	return rngRoll.randf() < fltChance * fltAmount


## Puts one down at vc2At, fltY over the ground, its front facing vc2Front, and takes fltR metres round it (0: none). What is
## solid about it (StreetKinds) goes into the district's own collision for these (CityCellData.pckStreetSolid). bolLean: it leans with the ground.
func put(strKind: String, vc2At: Vector2, fltY: float, vc2Front: Vector2, colIn: Color = Color.WHITE, fltR: float = 0.0,
		bolLean: bool = true) -> void:
	var basAt: Basis = Basis(Vector3(-vc2Front.y, 0.0, vc2Front.x), Vector3.UP, Vector3(-vc2Front.x, 0.0, -vc2Front.y))
	if bolLean and objOut.bolTerrain:
		basAt = Basis(Quaternion(Vector3.UP, _normal(vc2At))) * basAt
	put_at(strKind, Transform3D(basAt, Vector3(vc2At.x, fltY - FLT_SINK, vc2At.y)), colIn)
	if fltR > 0.0:
		take(vc2At, fltR)


## The same for a car half on the kerb: rolled over by fltRoll radians, its right side up.
func put_leaning(strKind: String, vc2At: Vector2, fltY: float, vc2Front: Vector2, fltRoll: float, colIn: Color) -> void:
	var basAt: Basis = Basis(Vector3(-vc2Front.y, 0.0, vc2Front.x), Vector3.UP, Vector3(-vc2Front.x, 0.0, -vc2Front.y)) * Basis(Vector3.BACK, fltRoll)
	if objOut.bolTerrain:
		basAt = Basis(Quaternion(Vector3.UP, _normal(vc2At))) * basAt
	put_at(strKind, Transform3D(basAt, Vector3(vc2At.x, fltY, vc2At.y)), colIn)


## The same with a place of its own, its height over the ground.
func put_at(strKind: String, xfAt: Transform3D, colIn: Color = Color.WHITE) -> void:
	if StreetKinds.ARR_PARKED.has(strKind) and not TrafficFleet.objNow.has_parked():
		return
	objOut.instance(strKind, xfAt, colIn)
	var vc3Solid: Vector3 = StreetKinds.solid(strKind)
	if vc3Solid != Vector3.ZERO: # INT_BOX corners, for CityChunk.clear_solid.
		objCol.set_pad_at(Vector2(xfAt.origin.x, xfAt.origin.z))
		objCol.box_xf(xfAt * Transform3D(Basis(), Vector3(0.0, vc3Solid.y * 0.5, 0.0)), vc3Solid, Color.WHITE)
		objCol.clear_pad()


func _normal(vc2At: Vector2) -> Vector3:
	return Vector3(objOut.ground_at(vc2At.x - 1.0, vc2At.y) - objOut.ground_at(vc2At.x + 1.0, vc2At.y), 2.0,
		objOut.ground_at(vc2At.x, vc2At.y - 1.0) - objOut.ground_at(vc2At.x, vc2At.y + 1.0)).normalized()
