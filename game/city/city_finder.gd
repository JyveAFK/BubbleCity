class_name CityFinder
extends RefCounted
## Finds the nearest airport, skyport, golf course, beach, landmark, service station, mountain road or village to a spot (M6): the debug "Find nearest" on the
## teleport card. Airports and skyports come from CityAirports and the districts to try from
## CityLandmarks.kinds_of, neither of which lays a district out; only a likely district is laid
## out, to see where its landmark really stands. Slow the first time: call find() on a worker
## thread.

## What to look for: these, then every CityLandmarks.Kind (its number + INT_FIRST_KIND), then every
## CityLandmarkAreas.Area.
const INT_AIRPORT: int = 0
const INT_SKYPORT: int = 1
const INT_GOLF: int = 2
const INT_BEACH: int = 3
const INT_ANY_LANDMARK: int = 4
const INT_SERVICE_STATION: int = 5
const INT_MOUNTAIN_ROAD: int = 6
## The nearest community of a people with buildings of their own shape (ARR_PEOPLES, in order).
const INT_NIGHTCLUB: int = 7
const INT_FIRST_PEOPLE: int = 8
const ARR_PEOPLES: Array[int] = [CityPeople.Kind.DWARF, CityPeople.Kind.ORC, CityPeople.Kind.GOBLIN,
	CityPeople.Kind.ELF, CityPeople.Kind.HIGH_ELF, CityPeople.Kind.DARK_ELF, CityPeople.Kind.UNDEAD,
	CityPeople.Kind.TROLL, CityPeople.Kind.GNOME, CityPeople.Kind.MINDFLAYER, CityPeople.Kind.DARK_ORDER, CityPeople.Kind.OTHERWORLD]
const INT_DRAGON_TOWER: int = 20
const INT_WALLED_BLOCK: int = 21
## CityCrossings.Kind, in order.
const INT_BRIDGED: int = 22
const INT_GATE_TOWER: int = 23
const INT_WALL_GATE: int = 24
const INT_VILLAGE: int = 25
const INT_FIRST_KIND: int = 26
## Gates in the giant walls are looked for this far, metres.
const FLT_GATE_FAR: float = 20000.0
## How far out it looks: squares (airports, skyports, golf courses) and districts (landmarks) each way.
const ARR_RINGS: Array[int] = [5, 8, 8]
const INT_CELL_RINGS: int = 45
## The same for whole landmark districts, which are rarer (and need no laying out to tell).
const INT_AREA_RINGS: int = 80
## The same for highways (districts) and villages (their own squares).
const INT_ROUTE_RINGS: int = 75
const INT_VILLAGE_RINGS: int = 10
## Places nearer than this are where you already are, metres.
const FLT_HERE: float = 150.0
## Looking for the coast: squares this wide, and spots this far apart in them, metres.
const FLT_COAST_BLOCK: float = 400.0
const FLT_COAST_STEP: float = 100.0
## Beach enough (CityBeach.amount) for the sand to come right up to the footpath.
const FLT_BEACH_WHOLE: float = 0.98

## Set from another thread to give up.
var bolStop: bool = false


## Everything find() can look for, in order.
static func names() -> Array[String]:
	var arrOut: Array[String] = ["Airport", "Skyport", "Golf course", "Beach", "Any landmark", "Service station", "Mountain road", "Orc nightclub",
		"Dwarf community", "Orc community", "Goblin community", "Elf community", "High elf community", "Dark elf community", "Undead community",
		"Troll community", "Gnome community", "Mindflayer community", "Dark order community", "Otherworld community", "Dragon tower", "Walled block"]
	arrOut.append_array(CityCrossings.STR_NAMES)
	arrOut.append("Gate in a giant wall")
	arrOut.append("Village")
	arrOut.append_array(CityLandmarks.STR_NAMES)
	arrOut.append_array(CityLandmarkAreas.STR_NAMES)
	return arrOut


## The nearest one to world x, z that you aren't already at: [name, x, z, distance], or [] if
## there is none within reach.
func find(objLayout: CityLayout, intWhat: int, fltX: float, fltZ: float) -> Array:
	if intWhat == INT_AIRPORT:
		return _find_site(objLayout, CityAirports.Kind.AIRPORT, fltX, fltZ)
	if intWhat == INT_SKYPORT:
		return _find_site(objLayout, CityAirports.Kind.SKYPORT, fltX, fltZ)
	if intWhat == INT_GOLF:
		return _find_site(objLayout, CityAirports.Kind.GOLF, fltX, fltZ)
	if intWhat == INT_BEACH:
		return _find_beach(objLayout, fltX, fltZ)
	if intWhat == INT_SERVICE_STATION or intWhat == INT_MOUNTAIN_ROAD:
		return _find_country(objLayout, intWhat == INT_MOUNTAIN_ROAD, fltX, fltZ)
	if intWhat == INT_DRAGON_TOWER:
		return _find_dragon_tower(objLayout, fltX, fltZ)
	if intWhat == INT_WALLED_BLOCK:
		return _find_walled_block(objLayout, fltX, fltZ)
	if intWhat == INT_BRIDGED or intWhat == INT_GATE_TOWER:
		return _find_crossing(objLayout, intWhat - INT_BRIDGED, fltX, fltZ)
	if intWhat == INT_WALL_GATE:
		return _find_wall_gate(objLayout, fltX, fltZ)
	if intWhat == INT_VILLAGE:
		return _find_village(objLayout, fltX, fltZ)
	if intWhat >= INT_NIGHTCLUB and intWhat < INT_FIRST_KIND:
		var bolClub: bool = intWhat == INT_NIGHTCLUB
		return _find_people(objLayout, CityPeople.Kind.ORC if bolClub else ARR_PEOPLES[intWhat - INT_FIRST_PEOPLE], bolClub, fltX, fltZ)
	var intArea: int = intWhat - INT_FIRST_KIND - CityLandmarks.STR_NAMES.size()
	if intArea >= 0:
		return _find_area(objLayout, intArea, fltX, fltZ)
	return _find_landmark(objLayout, intWhat - INT_FIRST_KIND, fltX, fltZ)


## The street nearest the middle of the nearest community of a people, or in front of the nearest
## nightclub.
func _find_people(objLayout: CityLayout, intPeople: int, bolClub: bool, fltX: float, fltZ: float) -> Array:
	var arrBest: Array = []
	var fltBest: float = INF
	var vc2iHere: Vector2i = objLayout.cell_at(fltX, fltZ)
	for intRing: int in range(INT_CELL_RINGS + 1):
		if float(intRing - 2) * objLayout.fltCell > fltBest:
			break
		for vc2iSquare: Vector2i in _ring(vc2iHere, intRing):
			if bolStop:
				return []
			var objHere: CityCommunities.Community = objLayout.objCommunities.community(vc2iSquare)
			if objHere == null or objHere.intPeople != intPeople:
				continue
			var fltMidX: float = float(vc2iSquare.x) * objLayout.fltCell + objHere.vc2Middle.x
			var fltMidZ: float = float(vc2iSquare.y) * objLayout.fltCell + objHere.vc2Middle.y
			if Vector2(fltMidX - fltX, fltMidZ - fltZ).length() - objLayout.fltCell > fltBest:
				continue
			var objData: CityCellData = objLayout.make_cell(objLayout.cell_at(fltMidX, fltMidZ))
			var vc2Mid: Vector2 = Vector2(fltMidX - objData.fltOriginX, fltMidZ - objData.fltOriginZ)
			var arrSpots: Array[Vector2] = []
			for objBlock: CityCellData.Block in objData.arrBlocks:
				for objLot: CityCellData.Lot in objBlock.arrLots:
					if objLot.intPeople == intPeople and objLot.strAddress != "" and objLot.bolNightclub == bolClub:
						arrSpots.append(objLot.vc2Door + (objLot.vc2Door - CityGeom.centroid(objLot.pckPolygon)).normalized() * 6.0)
			var fltNear: float = INF
			var vc2At: Vector2 = Vector2.ZERO
			for vc2Spot: Vector2 in arrSpots:
				if vc2Spot.distance_to(vc2Mid) < fltNear:
					fltNear = vc2Spot.distance_to(vc2Mid)
					vc2At = vc2Spot
			var fltFar: float = Vector2(objData.fltOriginX + vc2At.x - fltX, objData.fltOriginZ + vc2At.y - fltZ).length()
			if fltNear < INF and fltFar > FLT_HERE and fltFar < fltBest:
				fltBest = fltFar
				arrBest = ["Orc nightclub" if bolClub else CityPeople.STR_NAMES[intPeople], objData.fltOriginX + vc2At.x, objData.fltOriginZ + vc2At.y, fltFar]
	return arrBest


## The shore end of the nearest beach, or [] at once on a map with none. Told from the coast alone, as
## laying out the districts takes many seconds: by a bridge the sand may only start a little way along, and
## a scrap of beach shorter than FLT_COAST_STEP can be missed.
func _find_beach(objLayout: CityLayout, fltX: float, fltZ: float) -> Array:
	var arrBest: Array = []
	if not objLayout.objBeach.enabled():
		return arrBest
	var fltBest: float = INF
	var dicAsked: Dictionary[Vector2i, float] = {}
	var vc2iHere: Vector2i = Vector2i(roundi(fltX / FLT_COAST_BLOCK), roundi(fltZ / FLT_COAST_BLOCK))
	for intRing: int in range(INT_CELL_RINGS + 1):
		if (float(intRing) - 1.0) * FLT_COAST_BLOCK > fltBest:
			break
		for vc2iBlock: Vector2i in _ring(vc2iHere, intRing):
			if bolStop:
				return []
			for vc2At: Vector2 in _coast_in(objLayout, Vector2(vc2iBlock) * FLT_COAST_BLOCK):
				var fltFar: float = Vector2(vc2At.x - fltX, vc2At.y - fltZ).length()
				if fltFar > FLT_HERE and fltFar < fltBest and objLayout.objBeach.amount(vc2At.x, vc2At.y, dicAsked) >= FLT_BEACH_WHOLE:
					fltBest = fltFar
					arrBest = ["Beach", vc2At.x, vc2At.y, fltFar]
	return arrBest


## Spots on the coast in the square of FLT_COAST_BLOCK metres round vc2Mid, on the land's edge.
func _coast_in(objLayout: CityLayout, vc2Mid: Vector2) -> Array[Vector2]:
	var arrOut: Array[Vector2] = []
	var intSteps: int = roundi(FLT_COAST_BLOCK / FLT_COAST_STEP)
	var dicWet: Dictionary[Vector2i, bool] = {}
	for intJ: int in range(intSteps + 1):
		for intI: int in range(intSteps + 1):
			var vc2At: Vector2 = vc2Mid + Vector2(float(intI), float(intJ)) * FLT_COAST_STEP - Vector2.ONE * FLT_COAST_BLOCK * 0.5
			var bolWet: bool = objLayout.objRegion.is_water(vc2At.x, vc2At.y)
			dicWet[Vector2i(intI, intJ)] = bolWet
			for vc2iBack: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				if dicWet.get(Vector2i(intI, intJ) - vc2iBack, bolWet) == bolWet:
					continue
				var vc2Before: Vector2 = vc2At - Vector2(vc2iBack) * FLT_COAST_STEP
				var vc2Land: Vector2 = vc2Before if bolWet else vc2At
				var vc2Sea: Vector2 = vc2At if bolWet else vc2Before
				for intHalf: int in range(6):
					var vc2Half: Vector2 = (vc2Land + vc2Sea) * 0.5
					if objLayout.objRegion.is_water(vc2Half.x, vc2Half.y):
						vc2Sea = vc2Half
					else:
						vc2Land = vc2Half
				arrOut.append(vc2Land)
	return arrOut


## In front of the nearest dragon tower.
func _find_dragon_tower(objLayout: CityLayout, fltX: float, fltZ: float) -> Array:
	var arrBest: Array = []
	var fltBest: float = INF
	var vc2iHere: Vector2i = objLayout.cell_at(fltX, fltZ)
	for intRing: int in range(INT_CELL_RINGS + 1):
		if float(intRing - 2) * objLayout.fltCell > fltBest:
			break
		for vc2iCell: Vector2i in _ring(vc2iHere, intRing):
			if bolStop:
				return []
			if not objLayout.cell_builds(vc2iCell) or not objLayout.objCommunities.dragon_here(vc2iCell, objLayout.pick_style(vc2iCell, objLayout.voronoi(vc2iCell)[0])):
				continue
			var objData: CityCellData = objLayout.make_cell(vc2iCell)
			for objBlock: CityCellData.Block in objData.arrBlocks:
				for objLot: CityCellData.Lot in objBlock.arrLots:
					if not objLot.bolDragonTower:
						continue
					var vc2At: Vector2 = objLot.vc2Door + (objLot.vc2Door - CityGeom.centroid(objLot.pckPolygon)).normalized() * 6.0
					var fltFar: float = Vector2(objData.fltOriginX + vc2At.x - fltX, objData.fltOriginZ + vc2At.y - fltZ).length()
					if fltFar > FLT_HERE and fltFar < fltBest:
						fltBest = fltFar
						arrBest = ["Dragon tower", objData.fltOriginX + vc2At.x, objData.fltOriginZ + vc2At.y, fltFar]
	return arrBest


## In front of the gate of the nearest walled block.
func _find_walled_block(objLayout: CityLayout, fltX: float, fltZ: float) -> Array:
	var arrBest: Array = []
	var fltBest: float = INF
	var vc2iHere: Vector2i = objLayout.cell_at(fltX, fltZ)
	for intRing: int in range(INT_CELL_RINGS + 1):
		if float(intRing - 2) * objLayout.fltCell > fltBest:
			break
		for vc2iCell: Vector2i in _ring(vc2iHere, intRing):
			if bolStop:
				return []
			if not CityWalledBlocks.walled_here(objLayout, vc2iCell) or not objLayout.cell_builds(vc2iCell):
				continue
			var objData: CityCellData = objLayout.make_cell(vc2iCell)
			var objGate: CityCellData.Lot = CityWalledBlocks.gate_in(objData)
			if objGate == null:
				continue
			var vc2At: Vector2 = objGate.vc2Door + objGate.vc2Front * 8.0
			var fltFar: float = Vector2(objData.fltOriginX + vc2At.x - fltX, objData.fltOriginZ + vc2At.y - fltZ).length()
			if fltFar > FLT_HERE and fltFar < fltBest:
				fltBest = fltFar
				arrBest = [CityWalledBlocks.name_of(objGate.intPeople), objData.fltOriginX + vc2At.x, objData.fltOriginZ + vc2At.y, fltFar]
	return arrBest


## In the street in front of the nearest blocks joined by a bridge, or gate tower.
func _find_crossing(objLayout: CityLayout, intKind: int, fltX: float, fltZ: float) -> Array:
	var arrBest: Array = []
	var fltBest: float = INF
	var vc2iHere: Vector2i = objLayout.cell_at(fltX, fltZ)
	for intRing: int in range(INT_CELL_RINGS + 1):
		if float(intRing - 2) * objLayout.fltCell > fltBest:
			break
		for vc2iCell: Vector2i in _ring(vc2iHere, intRing):
			if bolStop:
				return []
			var bolMeant: bool = CityCrossings.bridged_here(objLayout, vc2iCell) if intKind == CityCrossings.Kind.BRIDGE else CityCrossings.gate_here(objLayout, vc2iCell)
			if not bolMeant or not objLayout.cell_builds(vc2iCell):
				continue
			var objData: CityCellData = objLayout.make_cell(vc2iCell)
			var objCrossing: CityCellData.Crossing = CityCrossings.first_in(objData, intKind)
			if objCrossing == null:
				continue
			var vc2At: Vector2 = objCrossing.vc2Mid + objCrossing.vc2Front * (objCrossing.fltWide * 0.5 + 14.0)
			var fltFar: float = Vector2(objData.fltOriginX + vc2At.x - fltX, objData.fltOriginZ + vc2At.y - fltZ).length()
			if fltFar > FLT_HERE and fltFar < fltBest:
				fltBest = fltFar
				arrBest = [CityCrossings.name_of(objCrossing), objData.fltOriginX + vc2At.x, objData.fltOriginZ + vc2At.y, fltFar]
	return arrBest


func _find_site(objLayout: CityLayout, intKind: int, fltX: float, fltZ: float) -> Array:
	var objAirports: CityAirports = objLayout.objAirports
	var arrBest: Array = []
	if objAirports.arrSquare[intKind] <= 0:
		return arrBest
	var fltBest: float = INF
	var fltSize: float = objAirports.square_size(intKind)
	var vc2iHere: Vector2i = objAirports.square_at(intKind, fltX, fltZ)
	for intRing: int in range(ARR_RINGS[intKind] + 1):
		# Nothing in this ring or past it can be nearer.
		if float(intRing - 1) * fltSize > fltBest:
			break
		for vc2iSquare: Vector2i in _ring(vc2iHere, intRing):
			if bolStop:
				return []
			var objSite: CityAirports.Site = objAirports.site(intKind, vc2iSquare)
			if objSite == null:
				continue
			var fltFar: float = Vector2(objSite.fltX - fltX, objSite.fltZ - fltZ).length()
			if fltFar > FLT_HERE and fltFar < fltBest:
				fltBest = fltFar
				arrBest = [objSite.strName, objSite.fltX, objSite.fltZ, fltFar]
	return arrBest


## The nearest service station, or the start of the nearest mountain road (from a service
## station or a village).
func _find_country(objLayout: CityLayout, bolRoad: bool, fltX: float, fltZ: float) -> Array:
	var objCountry: CityCountry = objLayout.objCountry
	var arrBest: Array = []
	var fltBest: float = INF
	if bolRoad and objLayout.resSettings.fltMountainRoads > 0.0:
		var fltSpacing: float = objLayout.objRegion.resPreset.fltVillageSpacing
		var vc2iSquare: Vector2i = Vector2i(floori(fltX / maxf(fltSpacing, 1.0)), floori(fltZ / maxf(fltSpacing, 1.0)))
		for intRing: int in range(INT_VILLAGE_RINGS + 1 if fltSpacing > 0.0 else 0):
			if float(intRing - 2) * fltSpacing > fltBest:
				break
			for vc2iV: Vector2i in _ring(vc2iSquare, intRing):
				if bolStop:
					return []
				var objLane: CityCountry.Lane = objCountry.lane_of_village(vc2iV.x, vc2iV.y)
				if objLane != null:
					var fltFar: float = Vector2(objLane.fltBaseX - fltX, objLane.fltBaseZ - fltZ).length()
					if fltFar > FLT_HERE and fltFar < fltBest:
						fltBest = fltFar
						arrBest = [objLane.strName, objLane.fltBaseX, objLane.fltBaseZ, fltFar]
	if objLayout.resSettings.fltServiceStations <= 0.0 or not objLayout.objHighways.enabled():
		return arrBest
	var vc2iHere: Vector2i = objLayout.cell_at(fltX, fltZ)
	var dicSeen: Dictionary[String, bool] = {}
	for intRing: int in range(INT_ROUTE_RINGS + 1):
		# A highway may be this far from the borders it follows.
		if float(intRing - 5) * objLayout.fltCell > fltBest:
			break
		for vc2iCell: Vector2i in _ring(vc2iHere, intRing):
			if bolStop:
				return []
			for objRoute: CityHighways.Route in objLayout.objHighways.routes_by(vc2iCell):
				if dicSeen.has(objRoute.strKey):
					continue
				dicSeen[objRoute.strKey] = true
				var objStation: CityCountry.Station = objCountry.station_of(objRoute)
				if objStation == null:
					continue
				var strName: String = "Service station"
				if bolRoad:
					var objLane: CityCountry.Lane = objCountry.lane_of_station(objStation)
					if objLane == null:
						continue
					strName = objLane.strName
				var fltFar: float = Vector2(objStation.fltX - fltX, objStation.fltZ - fltZ).length()
				if fltFar > FLT_HERE and fltFar < fltBest:
					fltBest = fltFar
					arrBest = [strName, objStation.fltX, objStation.fltZ, fltFar]
	return arrBest


## The road in front of the nearest gate in the giant walls; none in a city without them.
func _find_wall_gate(objLayout: CityLayout, fltX: float, fltZ: float) -> Array:
	for objGate: CityWallGates.Gate in CityWallGates.near(objLayout, fltX, fltZ, FLT_GATE_FAR, 2, func() -> bool: return bolStop):
		var vc2At: Vector2 = objGate.inside(-3.0, objGate.objRoute.fltHalf + 9.0)
		var fltFar: float = Vector2(objGate.world_x(vc2At) - fltX, objGate.world_z(vc2At) - fltZ).length()
		if fltFar > FLT_HERE:
			return [objGate.title(), objGate.world_x(vc2At), objGate.world_z(vc2At), fltFar]
	return []


func _find_village(objLayout: CityLayout, fltX: float, fltZ: float) -> Array:
	for vc3Village: Vector3 in objLayout.objCountry.villages_near(fltX, fltZ, objLayout.objRegion.resPreset.fltVillageSpacing * float(INT_VILLAGE_RINGS)):
		var fltFar: float = Vector2(vc3Village.x - fltX, vc3Village.y - fltZ).length()
		if fltFar > FLT_HERE:
			return [CityCountry.village_name(objLayout, vc3Village.x, vc3Village.y), vc3Village.x, vc3Village.y, fltFar]
	return []


## intKind: a CityLandmarks.Kind, or below 0 for any.
func _find_landmark(objLayout: CityLayout, intKind: int, fltX: float, fltZ: float) -> Array:
	var arrBest: Array = []
	var fltBest: float = INF
	var vc2iHere: Vector2i = objLayout.cell_at(fltX, fltZ)
	for intRing: int in range(INT_CELL_RINGS + 1):
		if float(intRing - 2) * objLayout.fltCell > fltBest:
			break
		for vc2iCell: Vector2i in _ring(vc2iHere, intRing):
			if bolStop:
				return []
			var arrKinds: Array[int] = CityLandmarks.kinds_of(objLayout, vc2iCell)
			if arrKinds.is_empty() or (intKind >= 0 and not arrKinds.has(intKind)):
				continue
			var arrMid: Array[float] = objLayout.site_world(vc2iCell)
			if Vector2(arrMid[0] - fltX, arrMid[1] - fltZ).length() - objLayout.fltCell > fltBest:
				continue
			var objData: CityCellData = objLayout.make_cell(vc2iCell)
			for objLot: CityCellData.Lot in CityLandmarks.landmarks_in(objData):
				if intKind >= 0 and objLot.intLandmark != intKind:
					continue
				# In front of its door, so you see it rather than land in it.
				var vc2At: Vector2 = CityGeom.centroid(objLot.pckPolygon) + objLot.vc2Front * (CityLandmarks.ARR_SIZE[objLot.intLandmark].y * 0.5 + 6.0)
				var fltAtX: float = objData.fltOriginX + vc2At.x
				var fltAtZ: float = objData.fltOriginZ + vc2At.y
				var fltFar: float = Vector2(fltAtX - fltX, fltAtZ - fltZ).length()
				if fltFar > FLT_HERE and fltFar < fltBest:
					fltBest = fltFar
					arrBest = [CityLandmarks.STR_NAMES[objLot.intLandmark], fltAtX, fltAtZ, fltFar]
	return arrBest


## The nearest whole landmark district of a kind: the street nearest its middle, or a graveyard's main gate.
func _find_area(objLayout: CityLayout, intArea: int, fltX: float, fltZ: float) -> Array:
	var vc2iBest: Vector2i = Vector2i.ZERO
	var fltBest: float = INF
	var vc2iHere: Vector2i = objLayout.cell_at(fltX, fltZ)
	for intRing: int in range(INT_AREA_RINGS + 1):
		if float(intRing - 2) * objLayout.fltCell > fltBest:
			break
		for vc2iCell: Vector2i in _ring(vc2iHere, intRing):
			if bolStop:
				return []
			if vc2iCell == vc2iHere or CityLandmarkAreas.find_area(objLayout, vc2iCell) != intArea:
				continue
			var arrMid: Array[float] = objLayout.site_world(vc2iCell)
			var fltFar: float = Vector2(arrMid[0] - fltX, arrMid[1] - fltZ).length()
			if fltFar < fltBest:
				fltBest = fltFar
				vc2iBest = vc2iCell
	if fltBest == INF:
		return []
	var objData: CityCellData = objLayout.make_cell(vc2iBest)
	var vc2At: Vector2 = objData.vc2Site
	var fltNear: float = INF
	var objGate: CityCellData.Lot = CityGraveyard.main_gate(objData) if intArea == CityLandmarkAreas.Area.GRAVEYARD else null
	if objGate != null:
		# On the pavement in front of it, not in a street round the back.
		vc2At = objGate.vc2Door + objGate.vc2Front * 1.5
		fltNear = 0.0
	for objRoad: CityCellData.Road in objData.arrRoads:
		var vc2Q: Vector2 = CityGeom.closest_on_segment(objData.vc2Site, objRoad.vc2A, objRoad.vc2B)
		if objRoad.intDeck == CityCellData.Deck.GROUND and vc2Q.distance_to(objData.vc2Site) < fltNear:
			fltNear = vc2Q.distance_to(objData.vc2Site)
			vc2At = vc2Q
	var fltAtX: float = objData.fltOriginX + vc2At.x
	var fltAtZ: float = objData.fltOriginZ + vc2At.y
	return [CityLandmarkAreas.STR_NAMES[intArea], fltAtX, fltAtZ, Vector2(fltAtX - fltX, fltAtZ - fltZ).length()]


## The squares exactly intRing away from one (itself for 0).
static func _ring(vc2iMid: Vector2i, intRing: int) -> Array[Vector2i]:
	var arrOut: Array[Vector2i] = []
	for intDy: int in range(-intRing, intRing + 1):
		var intStep: int = 1 if absi(intDy) == intRing else maxi(intRing * 2, 1)
		for intDx: int in range(-intRing, intRing + 1, intStep):
			arrOut.append(vc2iMid + Vector2i(intDx, intDy))
	return arrOut
