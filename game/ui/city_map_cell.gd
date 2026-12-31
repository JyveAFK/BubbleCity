class_name CityMapCell
extends Node2D
## One district on the map (CityMapView): its land, water, blocks, roads and highways, worked
## out once from its CityCellData and drawn as one batch of coloured triangles, in the cell's
## own metres (x east, y south). The layout itself is not kept.

const COL_WATER: Color = Color(0.07, 0.17, 0.32)
const COL_LAND: Color = Color(0.1, 0.1, 0.13)
const COL_SHORE_LAND: Color = Color(0.09, 0.17, 0.11)
## By CityRegion.Band, for land with no city.
const COL_BANDS: Array[Color] = [Color(0.13, 0.17, 0.13), Color(0.2, 0.25, 0.12), Color(0.22, 0.27, 0.17), Color(0.36, 0.31, 0.2),
	Color(0.27, 0.26, 0.26), COL_WATER]
## By CityCellData.RoadClass.
const COL_ROADS: Array[Color] = [Color(0.95, 0.62, 0.25), Color(0.95, 0.4, 0.75), Color(0.5, 0.54, 0.66), Color(0.3, 0.3, 0.36)]
const COL_BRIDGE: Color = Color(0.78, 0.8, 0.86)
const COL_HIGHWAY: Color = Color(0.35, 0.85, 0.45)
const COL_LINK: Color = Color(0.25, 0.6, 0.35)
const COL_WALL: Color = Color(0.62, 0.16, 0.16)
const COL_PARK: Color = Color(0.12, 0.27, 0.15)
const COL_PIER: Color = Color(0.45, 0.45, 0.46)
const COL_BEACH: Color = Color(0.62, 0.55, 0.38)
const COL_AIRPORT: Color = Color(0.1, 0.2, 0.13)
const COL_FAIRWAY: Color = Color(0.24, 0.45, 0.24)
const COL_RUNWAY: Color = Color(0.72, 0.74, 0.78)
const COL_APRON: Color = Color(0.36, 0.37, 0.4)
const COL_BUILDING: Color = Color(0.95, 0.75, 0.45)

var vc2iCell: Vector2i = Vector2i.ZERO
var fltOriginX: float = 0.0
var fltOriginZ: float = 0.0
## In the cell's metres: subway stations and drain entrances (drawn by CityMapView).
var pckStations: PackedVector2Array = PackedVector2Array()
var pckDrains: PackedVector2Array = PackedVector2Array()
## The pizza shop's door, if the district has one (M6).
var pckPizza: PackedVector2Array = PackedVector2Array()
## Garages (CityGarages): and the skyports' and airports' landing pads: [name, Vector2 middle, the letter on its badge, whether it can run dry].
var arrGarages: Array = []
## Landmarks, airports, service stations and lone places in the mountains (M6): [name, Vector2 middle].
var arrLandmarks: Array = []
## The streets' names (M6), each once, on its longest piece: [name, Vector2 middle, angle
## (radians, never upside down), length (metres), big road].
var arrNames: Array = []

var _pckPoints: PackedVector2Array = PackedVector2Array()
var _pckColours: PackedColorArray = PackedColorArray()
var _pckIndices: PackedInt32Array = PackedInt32Array()


func setup(objData: CityCellData, objSubway: CitySubway) -> void:
	vc2iCell = objData.vc2iCell
	fltOriginX = objData.fltOriginX
	fltOriginZ = objData.fltOriginZ
	if objData.bolBuilt:
		_city(objData)
		_airports(objData)
	else:
		_country(objData)
		arrLandmarks.append_array(objData.arrPlaces)
	for pckSand: PackedVector2Array in CityBeach.dry_sand(objData):
		_fan(pckSand, COL_BEACH)
	for objRoad: CityCellData.Road in objData.arrRoads:
		_road(objRoad.vc2A, objRoad.vc2B, objRoad.fltWidth,
			COL_ROADS[objRoad.intClass] if objRoad.intDeck == CityCellData.Deck.GROUND else COL_BRIDGE)
	_highways(objData)
	_street_names(objData)
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.bolPizza:
				pckPizza.append(objLot.vc2Door)
	for objGarage: CityCellData.Garage in objData.arrGarages:
		arrGarages.append([GarageService.name_of(objGarage), objGarage.vc2Mid, "W" if objGarage.bolWater else "G", true])
	for objLot: CityCellData.Lot in CityLandmarks.landmarks_in(objData):
		arrLandmarks.append([CityLandmarks.STR_NAMES[objLot.intLandmark], CityGeom.centroid(objLot.pckPolygon)])
	var objGate: CityCellData.Lot = CityWalledBlocks.gate_in(objData)
	if objGate != null:
		arrLandmarks.append([CityWalledBlocks.name_of(objGate.intPeople), objGate.vc2Door])
	for intKind: int in range(CityCrossings.STR_NAMES.size()):
		var objCrossing: CityCellData.Crossing = CityCrossings.first_in(objData, intKind)
		if objCrossing != null:
			arrLandmarks.append([CityCrossings.name_of(objCrossing), objCrossing.vc2Mid])
	for objWallGate: CityWallGates.Gate in objData.arrWallGates:
		arrLandmarks.append(["%s, and the way up" % objWallGate.title(), objWallGate.vc2Mid])
	if objData.intArea >= 0:
		arrLandmarks.append([CityLandmarkAreas.STR_NAMES[objData.intArea], CityGeom.centroid(objData.pckPolygon)])
	if objData.objSewer != null:
		for objEntrance: CitySewer.Entrance in objData.objSewer.arrEntrances:
			pckDrains.append(objEntrance.vc2Centre)
	if objSubway != null:
		for objStation: CitySubway.Station in objSubway.stations_of(vc2iCell):
			pckStations.append(Vector2(objStation.fltX - fltOriginX, objStation.fltZ - fltOriginZ))


func _street_names(objData: CityCellData) -> void:
	var dicLongest: Dictionary[int, CityCellData.Road] = {}
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.strName == "" or objRoad.bolOneWay:
			continue
		if not dicLongest.has(objRoad.intRoadId) or dicLongest[objRoad.intRoadId].length() < objRoad.length():
			dicLongest[objRoad.intRoadId] = objRoad
	for intId: int in dicLongest:
		var objRoad: CityCellData.Road = dicLongest[intId]
		arrNames.append([objRoad.strName, (objRoad.vc2A + objRoad.vc2B) * 0.5, wrapf(objRoad.direction().angle(), -PI * 0.5, PI * 0.5),
			objRoad.length(), objRoad.intClass == CityCellData.RoadClass.ARTERIAL or objRoad.intClass == CityCellData.RoadClass.DIAGONAL])


func _city(objData: CityCellData) -> void:
	if objData.bolShore:
		_fan(objData.pckPolygon, COL_WATER)
		for pckLand: PackedVector2Array in objData.arrLandPieces:
			_fan(pckLand, COL_SHORE_LAND)
	else:
		_fan(objData.pckPolygon, COL_LAND)
	for objPier: CityCellData.Pier in objData.arrPiers:
		_fan(objPier.pckPolygon, COL_PIER)
	for objWay: CityShoreWays.WayOut in objData.arrWaysOut:
		_fan(objWay.pckPolygon, COL_BEACH if objWay.intKind == CityShoreWays.Kind.BEACH else COL_PIER)
	var colBlock: Color = COL_LAND.lerp(Color(objData.colTint, 1.0), 0.55)
	for objBlock: CityCellData.Block in objData.arrBlocks:
		if objBlock.bolWet:
			continue # Partly in the water: the land under it shows.
		var bolGraves: bool = objData.intArea == CityLandmarkAreas.Area.GRAVEYARD
		_fan(objBlock.pckPolygon, COL_PARK if objBlock.intType == CityCellData.BlockType.PARK or bolGraves else colBlock)
		if not bolGraves:
			continue
		# A graveyard's paths, then what stands by them.
		for bolPaths: bool in [true, false]:
			for objLot: CityCellData.Lot in objBlock.arrLots:
				if objLot.intPart >= 0 and (objLot.intPart == CityLandmarkAreas.Part.GRAVE_PATH) == bolPaths:
					_fan(objLot.pckPolygon, COL_APRON if bolPaths else COL_BUILDING)


## The part of an airport or skyport (M6) in this district: its walled ground, runway, taxiway,
## landing pads and buildings. Its name goes with the district its middle is in.
func _airports(objData: CityCellData) -> void:
	for objSite: CityAirports.Site in objData.arrLowSites:
		if not objSite.dicCells.has(objData.vc2iCell):
			continue
		var vc2H: Vector2 = objSite.vc2Half
		_site_box(objData, objSite, -vc2H.x, vc2H.x, -vc2H.y, vc2H.y, COL_AIRPORT)
		if objSite.intKind == CityAirports.Kind.GOLF:
			_golf(objData, objSite)
		elif objSite.intKind == CityAirports.Kind.AIRPORT:
			var fltRun: float = CityAirports.FLT_RUNWAY_HALF
			var fltT: float = CityAirports.FLT_BUILDING_T
			_site_box(objData, objSite, -fltRun, fltRun, CityAirportMesh.FLT_TAXI_T - 10.0, CityAirportMesh.FLT_TAXI_T + 10.0, COL_APRON)
			_site_box(objData, objSite, -fltRun, fltRun, CityAirports.FLT_RUNWAY_T - 22.0, CityAirports.FLT_RUNWAY_T + 22.0, COL_RUNWAY)
			_site_box(objData, objSite, objSite.fltTerminal - CityAirports.FLT_TERMINAL_HALF, objSite.fltTerminal + CityAirports.FLT_TERMINAL_HALF, fltT - 21.0, fltT + 21.0, COL_BUILDING)
			for fltHangar: float in objSite.pckHangars:
				_site_box(objData, objSite, fltHangar - 26.0, fltHangar + 26.0, fltT - 21.0, fltT + 26.0, COL_BUILDING)
			_site_box(objData, objSite, objSite.fltTower - 8.0, objSite.fltTower + 8.0, fltT - 8.0, fltT + 8.0, COL_BUILDING)
		else:
			for fltPad: float in [-50.0, 0.0, 50.0]:
				_site_box(objData, objSite, fltPad - 17.0, fltPad + 17.0, -45.0, -11.0, COL_RUNWAY)
			_site_box(objData, objSite, -50.0, 6.0, 21.0, 39.0, COL_BUILDING)
		var vc2Mid: Vector2 = objSite.in_cell(objData, Vector2.ZERO)
		if CityGeom.contains_convex(objData.pckPolygon, vc2Mid):
			arrLandmarks.append([objSite.strName, vc2Mid])
		# One badge for all of its pads.
		var arrPads: Array[CityAirports.Pad] = CityAirports.pads(objSite)
		if not arrPads.is_empty() and CityGeom.contains_convex(objData.pckPolygon, objSite.in_cell(objData, arrPads[0].vc2At)):
			arrGarages.append(["Fuel and repairs for what flies", objSite.in_cell(objData, arrPads[0].vc2At), "S", false])


## A golf course's ponds, holes, cart paths and clubhouse.
func _golf(objData: CityCellData, objSite: CityAirports.Site) -> void:
	var objCourse: CityGolf = CityGolf.of(objSite)
	for objPond: CityGolf.Oval in objCourse.arrPonds:
		var pckPond: PackedVector2Array = PackedVector2Array()
		for intI: int in range(12):
			pckPond.append(objSite.in_cell(objData, objPond.vc2Mid + objPond.vc2Half * Vector2.RIGHT.rotated(TAU * float(intI) / 12.0)))
		_fan(CityGeom.clip_convex(CityGeom.positive(pckPond), objData.pckPolygon), COL_WATER)
	for objHole: CityGolf.Hole in objCourse.arrHoles:
		for intI: int in range(2, objHole.pckLine.size() - 1):
			_road_inside(objData, objSite.in_cell(objData, objHole.pckLine[intI]), objSite.in_cell(objData, objHole.pckLine[intI + 1]), CityGolf.FLT_FAIRWAY * 2.0, COL_FAIRWAY)
	for pckPath: PackedVector2Array in objCourse.arrPaths:
		for intI: int in range(pckPath.size() - 1):
			_road_inside(objData, objSite.in_cell(objData, pckPath[intI]), objSite.in_cell(objData, pckPath[intI + 1]), CityGolf.FLT_PATH, COL_APRON)
	var fltClub: float = CityGolf.FLT_CLUB_AT
	_site_box(objData, objSite, fltClub - CityGolf.VC2_CLUB.x * 0.5, fltClub + CityGolf.VC2_CLUB.x * 0.5, CityGolf.FLT_CLUB_FRONT - CityGolf.VC2_CLUB.y, CityGolf.FLT_CLUB_FRONT, COL_BUILDING)


## A rectangle in a site's own frame, cut to this district.
func _site_box(objData: CityCellData, objSite: CityAirports.Site, fltS0: float, fltS1: float, fltT0: float, fltT1: float, colIn: Color) -> void:
	_fan(CityGeom.clip_convex(PackedVector2Array([objSite.in_cell(objData, Vector2(fltS0, fltT0)), objSite.in_cell(objData, Vector2(fltS1, fltT0)),
		objSite.in_cell(objData, Vector2(fltS1, fltT1)), objSite.in_cell(objData, Vector2(fltS0, fltT1))]), objData.pckPolygon), colIn)


func _country(objData: CityCellData) -> void:
	if objData.bolCoast:
		_fan(objData.pckPolygon, COL_WATER)
		for intI: int in range(objData.arrLandPieces.size()):
			var intBand: int = objData.pckLandBands[intI] if intI < objData.pckLandBands.size() else CityRegion.Band.PLAINS
			_fan(objData.arrLandPieces[intI], COL_BANDS[clampi(intBand, 0, COL_BANDS.size() - 1)])
	else:
		var vc2X: Vector2 = Vector2(objData.fltGroundStep * 0.5, 0.0)
		var vc2Y: Vector2 = Vector2(0.0, objData.fltGroundStep * 0.5)
		for intI: int in range(objData.pckGroundCentres.size()):
			var vc2C: Vector2 = objData.pckGroundCentres[intI]
			_fan(PackedVector2Array([vc2C - vc2X - vc2Y, vc2C + vc2X - vc2Y, vc2C + vc2X + vc2Y, vc2C - vc2X + vc2Y]),
				COL_BANDS[clampi(objData.pckGroundBands[intI], 0, COL_BANDS.size() - 1)])
	for objRoad: CityCellData.Road in objData.arrVillageRoads:
		_road(objRoad.vc2A, objRoad.vc2B, objRoad.fltWidth, COL_ROADS[CityCellData.RoadClass.STREET])
	for objHouse: CityCellData.RuralBuilding in objData.arrRural:
		_road(objHouse.vc2Position - Vector2(5.0, 0.0), objHouse.vc2Position + Vector2(5.0, 0.0), 10.0, COL_BUILDING)


## The parts of the big loops and their interchanges inside this district (they are listed
## whole in every district they come near).
func _highways(objData: CityCellData) -> void:
	for arrNear: Array in objData.arrRoutes:
		var objRoute: CityHighways.Route = arrNear[0]
		var vc2Shift: Vector2 = arrNear[1]
		for intK: int in range(objRoute.pckC.size() - 1):
			# A wall is open where a highway goes through.
			if objRoute.stands(intK) and objRoute.stands(intK + 1) and not objRoute.in_pass((objRoute.pckS[intK] + objRoute.pckS[intK + 1]) * 0.5):
				_road_inside(objData, objRoute.pckC[intK] + vc2Shift, objRoute.pckC[intK + 1] + vc2Shift, 26.0,
					COL_WALL if objRoute.bolWall else COL_HIGHWAY)
	for arrNear: Array in objData.arrInterchanges:
		var objX: CityHighways.Interchange = arrNear[0]
		var vc2Shift: Vector2 = arrNear[1]
		if not objX.bolStands:
			continue
		for objLink: CityHighways.Link in objX.arrLinks:
			for intK: int in range(objLink.pckC.size() - 1):
				_road_inside(objData, objLink.pckC[intK] + vc2Shift, objLink.pckC[intK + 1] + vc2Shift, objLink.fltWidth, COL_LINK)


func _road_inside(objData: CityCellData, vc2A: Vector2, vc2B: Vector2, fltWidth: float, colIn: Color) -> void:
	if CityGeom.contains_convex(objData.pckPolygon, (vc2A + vc2B) * 0.5):
		_road(vc2A, vc2B, fltWidth, colIn)


func _road(vc2A: Vector2, vc2B: Vector2, fltWidth: float, colIn: Color) -> void:
	if vc2A.distance_squared_to(vc2B) > 0.01:
		_fan(CityGeom.ribbon(vc2A, vc2B, fltWidth), colIn)


## A convex polygon as triangles.
func _fan(pckPoly: PackedVector2Array, colIn: Color) -> void:
	var intFirst: int = _pckPoints.size()
	if pckPoly.size() < 3:
		return
	for vc2P: Vector2 in pckPoly:
		_pckPoints.append(vc2P)
		_pckColours.append(colIn)
	for intI: int in range(1, pckPoly.size() - 1):
		_pckIndices.append(intFirst)
		_pckIndices.append(intFirst + intI)
		_pckIndices.append(intFirst + intI + 1)


func _draw() -> void:
	if not _pckIndices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _pckIndices, _pckPoints, _pckColours)
