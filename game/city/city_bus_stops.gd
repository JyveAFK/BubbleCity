class_name CityBusStops
extends RefCounted
## Bus stops along the arterials and avenues: where they are (plan, at the very end of
## CityLayout.make_cell) and what is built there (build, while meshing): a lit shelter on the pavement
## (CityInstanceKinds.BUS_SHELTER), a bay painted on the road, and a bench at some of them. The traffic's
## buses pull in at them (TrafficGraph, "stops").
##
## A district makes the stops that stand on its own pavements, also along a border road its
## neighbour draws. Each side of a road has its own, on its own side for the way traffic goes there.

## The painted bay: along the kerb, and out from it, metres.
const FLT_BAY_LONG: float = 18.0
const FLT_BAY_WIDE: float = 3.1
## The shelter, along the kerb, across the pavement and high, and how far its middle is in from the kerb.
const VC3_SHELTER: Vector3 = Vector3(4.4, 2.6, 1.5)
const FLT_SHELTER_IN: float = 1.35
## The bench stands this far along from the shelter's middle, before it, and in from the kerb.
const FLT_BENCH_BACK: float = 4.6
const FLT_BENCH_IN: float = 1.7
const STR_BENCH: String = "bench"
## How much of a bench is solid, metres.
const VC3_BENCH: Vector3 = Vector3(1.8, 0.5, 0.55)
## Kept clear of where another road meets it, from that road's edge to the bay, and of roundabouts, metres.
const FLT_JUNCTION: float = 18.0
## A piece of road shorter than this has none, metres.
const FLT_SHORTEST: float = 90.0
## Spots tried this far apart, metres.
const FLT_TRY: float = 7.0
## Room kept to the pizza shop's door, garages, and buildings over the road, metres.
const FLT_DOOR: float = 16.0
const FLT_CLEAR: float = 8.0
const COL_PAINT: Color = Color(0.95, 0.72, 0.15, 0.22)


class Stop:
	extends RefCounted
	## On the kerb, at the middle of the bay.
	var vc2At: Vector2
	## The way the buses go, and from the kerb onto the pavement.
	var vc2Way: Vector2
	var vc2In: Vector2
	var bolBench: bool = false
	## The road's name.
	var strRoad: String = ""

	func spot(fltAlong: float, fltIn: float) -> Vector2:
		return vc2At + vc2Way * fltAlong + vc2In * fltIn

	## Local frame for things on the pavement: x along the kerb, -Z out to the road.
	func frame(fltAlong: float, fltIn: float) -> Transform3D:
		var vc2P: Vector2 = spot(fltAlong, fltIn)
		var vc3Back: Vector3 = Vector3(vc2In.x, 0.0, vc2In.y)
		return Transform3D(Basis(Vector3.UP.cross(vc3Back), Vector3.UP, vc3Back), Vector3(vc2P.x, CityStreets.Y_KERB, vc2P.y))


## Whether a spot is on a stop's pavement or in its bay, or within fltMargin of them.
static func near(objData: CityCellData, vc2At: Vector2, fltMargin: float = 0.0) -> bool:
	for objStop: Stop in objData.arrBusStops:
		var vc2Off: Vector2 = vc2At - objStop.vc2At
		if absf(vc2Off.dot(objStop.vc2Way)) < FLT_BAY_LONG * 0.5 + fltMargin and vc2Off.dot(objStop.vc2In) > -FLT_BAY_WIDE - fltMargin \
				and vc2Off.dot(objStop.vc2In) < FLT_SHELTER_IN + VC3_SHELTER.z * 0.5 + fltMargin:
			return true
	return false


# ---------------------------------------------------------------- where they are

static func plan(objData: CityCellData, objLayout: CityLayout) -> void:
	var resSettings: CitySettings = objLayout.resSettings
	if resSettings.fltBusStops <= 0.0:
		return
	var arrOthers: Array[CityCellData.Road] = objData.arrRoads + objData.arrVirtualRoads
	for objRoad: CityCellData.Road in arrOthers:
		# Of the roads other districts draw, only the ones on this one's border have its pavement along them.
		var bolOurs: bool = objData.arrRoads.has(objRoad)
		var bolWide: bool = objRoad.intClass == CityCellData.RoadClass.ARTERIAL or objRoad.intClass == CityCellData.RoadClass.DIAGONAL
		if not bolWide or objRoad.intDeck != CityCellData.Deck.GROUND or objRoad.bolCurved or objRoad.bolOneWay or (not bolOurs and objRoad.intBorderEdge < 0):
			continue
		var fltLong: float = objRoad.length()
		if fltLong < FLT_SHORTEST:
			continue
		var vc2D: Vector2 = objRoad.direction()
		var vc2R: Vector2 = Vector2(-vc2D.y, vc2D.x)
		var intParts: int = maxi(1, roundi(fltLong / maxf(resSettings.fltBusStopEvery, 80.0)))
		var pckBlocked: PackedVector2Array = PackedVector2Array()
		var bolLooked: bool = false
		for fltSide: float in [-1.0, 1.0]:
			for intPart: int in range(intParts):
				var intSeed: int = CitySettings.hash_ints([objData.intSeed, 670, objRoad.intRoadId, int(fltSide), intPart])
				if CitySettings.rand01([intSeed, 1]) >= resSettings.fltBusStops:
					continue
				if not bolLooked:
					bolLooked = true
					var arrMeet: Array[CityCellData.Road] = arrOthers
					var arrCross: Array[CityCellData.Junction] = objData.arrJunctions + objData.arrNearJunctions
					if not bolOurs:
						# The streets on its far side are the neighbour's, and only the one who draws it knew of them.
						arrMeet = arrOthers + objLayout.border_stubs(objData, objData.arrNeighbours[objRoad.intBorderEdge], arrCross)
					pckBlocked = _blocked(objRoad, arrMeet, arrCross)
				var fltMid: float = fltLong * (float(intPart) + 0.5) / float(intParts)
				var fltReach: float = fltLong * 0.5 / float(intParts)
				var intTries: int = floori(fltReach / FLT_TRY)
				for intTry: int in range(intTries * 2 + 1):
					# From the middle of its part of the road outwards, one way and the other.
					@warning_ignore("integer_division")
					var fltS: float = fltMid + FLT_TRY * float((intTry + 1) / 2) * (1.0 if intTry % 2 == 0 else -1.0)
					if not _is_open(pckBlocked, fltS) or fltS < FLT_BAY_LONG or fltS > fltLong - FLT_BAY_LONG:
						continue
					var objStop: Stop = Stop.new()
					objStop.vc2In = vc2R * fltSide
					objStop.vc2At = objRoad.vc2A + vc2D * fltS + objStop.vc2In * objRoad.fltWidth * 0.5
					# Traffic keeps to the right, or the left.
					objStop.vc2Way = vc2D * fltSide * (-1.0 if objData.bolDriveOnLeft else 1.0)
					objStop.strRoad = objRoad.strName
					objStop.bolBench = CitySettings.rand01([intSeed, 2]) < resSettings.fltBusStopBenches
					if _fits(objData, objStop):
						objData.arrBusStops.append(objStop)
						break


## The stretches of a road that other roads and roundabouts take, metres along it: from, to.
static func _blocked(objRoad: CityCellData.Road, arrOthers: Array[CityCellData.Road], arrCross: Array[CityCellData.Junction]) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	var vc2D: Vector2 = objRoad.direction()
	var fltHalf: float = objRoad.fltWidth * 0.5
	for objOther: CityCellData.Road in arrOthers:
		if objOther == objRoad or (objOther.intRoadId == objRoad.intRoadId and objOther.intClass == objRoad.intClass):
			continue
		var vc2Q: Vector2 = objOther.direction()
		var fltSin: float = absf(vc2D.cross(vc2Q))
		if fltSin < 0.35:
			# Alongside it or merging with it: wherever the two are close.
			var fltFrom: float = INF
			var fltTo: float = -INF
			for intK: int in range(ceili(objRoad.length() / 5.0) + 1):
				var vc2P: Vector2 = objRoad.vc2A + vc2D * float(intK) * 5.0
				if CityGeom.closest_on_segment(vc2P, objOther.vc2A, objOther.vc2B).distance_to(vc2P) < fltHalf + objOther.fltWidth * 0.5 + 6.0:
					fltFrom = minf(fltFrom, float(intK) * 5.0)
					fltTo = maxf(fltTo, float(intK) * 5.0)
			if fltFrom < INF:
				pckOut.append(Vector2(fltFrom - FLT_JUNCTION, fltTo + FLT_JUNCTION))
			continue
		# Streets end on its middle or its edge.
		var vc2Over: Vector2 = vc2Q * (fltHalf / fltSin + 2.0)
		var varCross: Variant = CityGeom.segment_cross(objRoad.vc2A - vc2D * 30.0, objRoad.vc2B + vc2D * 30.0, objOther.vc2A - vc2Over, objOther.vc2B + vc2Over)
		if varCross == null:
			continue
		var fltS: float = ((varCross as Vector2) - objRoad.vc2A).dot(vc2D)
		var fltWide: float = (objOther.fltWidth * 0.5 + fltHalf * absf(vc2D.dot(vc2Q))) / fltSin + (4.0 if objOther.intClass == CityCellData.RoadClass.ALLEY else FLT_JUNCTION)
		pckOut.append(Vector2(fltS - fltWide, fltS + fltWide))
	for objJunction: CityCellData.Junction in arrCross:
		var vc2Off: Vector2 = objJunction.vc2Position - objRoad.vc2A
		var fltRound: float = maxf(objJunction.fltRadius, 5.0)
		if absf(vc2D.cross(vc2Off)) < fltHalf + fltRound:
			pckOut.append(Vector2(vc2Off.dot(vc2D) - fltRound - FLT_JUNCTION, vc2Off.dot(vc2D) + fltRound + FLT_JUNCTION))
	return pckOut


static func _is_open(pckBlocked: PackedVector2Array, fltS: float) -> bool:
	for vc2Part: Vector2 in pckBlocked:
		if fltS + FLT_BAY_LONG * 0.5 > vc2Part.x and fltS - FLT_BAY_LONG * 0.5 < vc2Part.y:
			return false
	return true


## Whether there is a pavement for it, with nothing in the way.
static func _fits(objData: CityCellData, objStop: Stop) -> bool:
	var fltIn: float = FLT_SHELTER_IN + VC3_SHELTER.z * 0.5
	var arrCorners: Array[Vector2] = []
	for fltAlong: float in [-FLT_BAY_LONG * 0.5, 0.0, FLT_BAY_LONG * 0.5]:
		arrCorners.append(objStop.spot(fltAlong, 0.3))
		arrCorners.append(objStop.spot(fltAlong, fltIn))
	var bolPaved: bool = false
	for objBlock: CityCellData.Block in objData.arrBlocks:
		if objBlock.bolWet:
			continue
		var bolAll: bool = true
		for vc2P: Vector2 in arrCorners:
			bolAll = bolAll and CityGeom.contains_convex(objBlock.pckPolygon, vc2P)
		if not bolAll:
			continue
		bolPaved = true
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.bolPizza and objLot.vc2Door.distance_to(objStop.vc2At) < FLT_DOOR:
				return false
			# Big landmarks and the walls round a people's block can come right out to the kerb.
			if CityGeom.contains_convex(objLot.pckPolygon, objStop.spot(0.0, fltIn)):
				return false
		break
	if not bolPaved or CityCrossings.near(objData, objStop.vc2At, FLT_CLEAR):
		return false
	var pckGround: PackedVector2Array = CityGeom.positive(PackedVector2Array([objStop.spot(-FLT_BAY_LONG * 0.5, -FLT_BAY_WIDE),
		objStop.spot(FLT_BAY_LONG * 0.5, -FLT_BAY_WIDE), objStop.spot(FLT_BAY_LONG * 0.5, fltIn + 1.0), objStop.spot(-FLT_BAY_LONG * 0.5, fltIn + 1.0)]))
	for pckTaken: PackedVector2Array in objData.arrCorridors + objData.arrLowRamps + objData.arrIslands:
		if not Geometry2D.intersect_polygons(pckGround, pckTaken).is_empty():
			return false
	for objGarage: CityCellData.Garage in objData.arrGarages:
		if CityGeom.closest_on_boundary(CityGarages.outline(objGarage), objStop.vc2At).distance_to(objStop.vc2At) < FLT_BAY_LONG * 0.5 + 6.0:
			return false
	for objHole: CitySewer.Entrance in objData.arrSubwayHoles:
		if objHole.vc2Centre.distance_to(objStop.vc2At) < FLT_BAY_LONG:
			return false
	for objSeen: Stop in objData.arrBusStops:
		if objSeen.vc2At.distance_to(objStop.vc2At) < 60.0 and objSeen.vc2Way.dot(objStop.vc2Way) > 0.0:
			return false
	return true


# ---------------------------------------------------------------- what is built there

static func build(objData: CityCellData, dicB: Dictionary[String, CityMeshBuilder]) -> void:
	for objStop: Stop in objData.arrBusStops:
		dicB["street"].instance(CityInstanceKinds.BUS_SHELTER, objStop.frame(0.0, FLT_SHELTER_IN))
		if objStop.bolBench and CityInstanceKinds.RANGES.has(STR_BENCH):
			var trnBench: Transform3D = objStop.frame(-FLT_BENCH_BACK, FLT_BENCH_IN)
			dicB["street"].instance(STR_BENCH, trnBench)
			dicB["collision"].box_xf(trnBench.translated_local(Vector3(0.0, VC3_BENCH.y * 0.5, 0.0)), VC3_BENCH, Color.WHITE)
		_paint(objStop, dicB["markings"])
		_solid(objStop, dicB["collision"])


## The bay: a line along its outside, one across each end and one along the kerb.
static func _paint(objStop: Stop, objMarks: CityMeshBuilder) -> void:
	var fltEnd: float = FLT_BAY_LONG * 0.5
	var intPieces: int = 6
	for intK: int in range(intPieces):
		var fltA: float = lerpf(-fltEnd, fltEnd, float(intK) / float(intPieces))
		var fltB: float = lerpf(-fltEnd, fltEnd, float(intK + 1) / float(intPieces))
		_strip(objStop, objMarks, fltA, fltB, -0.5, -0.35)
		_strip(objStop, objMarks, fltA, lerpf(fltA, fltB, 0.6), -FLT_BAY_WIDE, -FLT_BAY_WIDE + 0.15)
	for fltAt: float in [-fltEnd, fltEnd - 0.15]:
		_strip(objStop, objMarks, fltAt, fltAt + 0.15, -FLT_BAY_WIDE, -0.35)


static func _strip(objStop: Stop, objMarks: CityMeshBuilder, fltA: float, fltB: float, fltIn0: float, fltIn1: float) -> void:
	var fltY: float = CityStreets.Y_MARK
	objMarks.quad_out(CityStreets._v3(objStop.spot(fltA, fltIn0), fltY), CityStreets._v3(objStop.spot(fltB, fltIn0), fltY),
		CityStreets._v3(objStop.spot(fltB, fltIn1), fltY), CityStreets._v3(objStop.spot(fltA, fltIn1), fltY), Vector3.UP, COL_PAINT)


## The shelter's back, its poster end and its roof are solid; you can stand inside. Same frame as its mesh.
static func _solid(objStop: Stop, objCol: CityMeshBuilder) -> void:
	var trnAt: Transform3D = objStop.frame(0.0, FLT_SHELTER_IN)
	var vc3S: Vector3 = VC3_SHELTER
	objCol.box_xf(trnAt.translated_local(Vector3(0.0, vc3S.y * 0.5, vc3S.z * 0.5 - 0.05)), Vector3(vc3S.x, vc3S.y, 0.1), Color.WHITE)
	objCol.box_xf(trnAt.translated_local(Vector3(vc3S.x * 0.5 - 0.08, 1.2, 0.05)), Vector3(0.16, 2.2, 1.2), Color.WHITE)
	objCol.box_xf(trnAt.translated_local(Vector3(0.0, vc3S.y, 0.0)), Vector3(vc3S.x, 0.12, vc3S.z), Color.WHITE)


## The shelter, at the middle of its foot: x along the kerb, -Z out to the road, lit from inside: a
## strip under the roof, a poster at the end, and the sign over it that says BUS.
static func make_shelter(objB: CityMeshBuilder) -> void:
	var vc3S: Vector3 = VC3_SHELTER
	var colFrame: Color = Color(0.1, 0.11, 0.13, 0.0)
	var colGlass: Color = Color(0.1, 0.17, 0.2, 0.12)
	var fltX: float = vc3S.x * 0.5
	var fltBack: float = vc3S.z * 0.5
	for fltAt: float in [-fltX + 0.05, 0.0, fltX - 0.05]:
		_part(objB, Vector3(fltAt, vc3S.y * 0.5, fltBack - 0.05), Vector3(0.09, vc3S.y, 0.09), colFrame)
	_part(objB, Vector3(-fltX + 0.05, vc3S.y * 0.5, -fltBack + 0.25), Vector3(0.09, vc3S.y, 0.09), colFrame)
	_part(objB, Vector3(0.0, 1.3, fltBack - 0.05), Vector3(vc3S.x - 0.1, 1.9, 0.03), colGlass)
	_part(objB, Vector3(0.0, vc3S.y, 0.0), Vector3(vc3S.x + 0.1, 0.12, vc3S.z + 0.1), colFrame)
	_part(objB, Vector3(0.0, vc3S.y - 0.1, 0.1), Vector3(vc3S.x - 0.5, 0.06, 0.16), Color(0.75, 0.95, 1.0, 3.0))
	# A narrow seat along the back.
	_part(objB, Vector3(-0.3, 0.5, fltBack - 0.28), Vector3(vc3S.x - 1.2, 0.06, 0.34), Color(0.3, 0.31, 0.33, 0.05))
	# The poster, lit on both sides.
	_part(objB, Vector3(fltX - 0.08, 1.2, 0.05), Vector3(0.14, 2.2, 1.2), colFrame)
	_part(objB, Vector3(fltX - 0.08, 1.25, 0.05), Vector3(0.17, 1.8, 1.0), Color(0.85, 0.2, 0.55, 1.1))
	_part(objB, Vector3(fltX - 0.08, 0.95, 0.05), Vector3(0.18, 0.5, 1.0), Color(0.15, 0.6, 0.85, 1.3))
	_part(objB, Vector3(fltX - 0.08, 1.72, 0.05), Vector3(0.18, 0.22, 0.8), Color(0.95, 0.9, 0.75, 1.6))
	# The sign, across the kerb so drivers and walkers read it from both ways.
	var fltSign: float = vc3S.y + 0.42
	_part(objB, Vector3(fltX - 0.08, vc3S.y + 0.1, -0.1), Vector3(0.07, 0.2, 0.07), colFrame)
	_part(objB, Vector3(fltX - 0.08, fltSign, -0.1), Vector3(0.12, 0.52, 1.25), Color(0.04, 0.16, 0.42, 0.5))
	var arrLetters: Array[PackedStringArray] = [PackedStringArray(["110", "101", "110", "101", "110"]),
		PackedStringArray(["101", "101", "101", "101", "111"]), PackedStringArray(["111", "100", "111", "001", "111"])]
	var fltDot: float = 0.075
	for fltFace: float in [-1.0, 1.0]:
		for intL: int in range(3):
			for intRow: int in range(5):
				var strRow: String = arrLetters[intL][intRow]
				# Dots side by side are one bar.
				var intCol: int = 0
				while intCol < 3:
					var intTo: int = intCol
					while intTo < 3 and strRow[intTo] == "1":
						intTo += 1
					if intTo > intCol:
						var fltMid: float = (float(intL) - 1.0) * fltDot * 4.4 + (float(intCol + intTo) * 0.5 - 1.5) * fltDot
						# From the +x side you read towards -Z, from the other side towards +Z.
						var vc3At: Vector3 = Vector3(fltX - 0.08 + fltFace * 0.065, fltSign + (2.0 - float(intRow)) * fltDot, -0.1 - fltFace * fltMid)
						_part(objB, vc3At, Vector3(0.02, fltDot, fltDot * float(intTo - intCol)), Color(1.0, 0.95, 0.8, 3.0))
						intCol = intTo
					else:
						intCol += 1


static func _part(objB: CityMeshBuilder, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	objB.box_xf(Transform3D(Basis(), vc3At), vc3Size, colIn)
