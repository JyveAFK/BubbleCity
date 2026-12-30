class_name SkyMap
extends RefCounted
## The heights to keep clear of all round the camera (SkyTops of every district there) and the landing pads on the roofs. Put together on a worker
## thread and never changed after that, so flights can be planned from it on another (AirPlan) while a newer one is being made.
##
## Spots on it are metres from its corner, which is a whole square of the world.

const FLT_SQUARE: float = float(SkyTops.INT_SQUARE)
## A pad this far over the streets, or with something this tall beside it, is too high for a taxi, metres.
const FLT_LOW: float = 92.0

## Its corner, in squares from the world's 0, 0, and how many squares it is across.
var intX0: int = 0
var intZ0: int = 0
var intSide: int = 0
## The highest thing in each square; in it and the 8 round it; in it and the 24 round it. INF where nothing is known.
var pckTops: PackedFloat32Array = PackedFloat32Array()
var pckNear: PackedFloat32Array = PackedFloat32Array()
var pckWide: PackedFloat32Array = PackedFloat32Array()
## 1 over the city.
var pckBuilt: PackedByteArray = PackedByteArray()
## Pads among the towers, with nothing much taller next to them: for taxis and personal craft. And the ones up on corporate towers.
var arrLow: Array[RoofPads.Pad] = []
var arrTowers: Array[RoofPads.Pad] = []
## The pads of skyports.
var arrPorts: Array[RoofPads.Pad] = []
## All corporate ones with nothing close by that is much taller, for ambulances and limos. Some are in one of the others too.
var arrCorporate: Array[RoofPads.Pad] = []
## Share of the known squares that are city.
var fltBuilt: float = 0.0


## arrTops: the districts' SkyTops. The middle is in squares, as is how far it reaches.
static func make(arrTops: Array[SkyTops], arrPadsIn: Array[RoofPads.Pad], intMidX: int, intMidZ: int, intReach: int) -> SkyMap:
	var objOut: SkyMap = SkyMap.new()
	var intAcross: int = intReach * 2 + 1
	objOut.intSide = intAcross
	objOut.intX0 = intMidX - intReach
	objOut.intZ0 = intMidZ - intReach
	var pckAll: PackedFloat32Array = PackedFloat32Array()
	pckAll.resize(intAcross * intAcross)
	pckAll.fill(-INF)
	objOut.pckBuilt.resize(intAcross * intAcross)
	for objTops: SkyTops in arrTops:
		for intZ: int in range(maxi(0, objOut.intZ0 - objTops.intZ0), mini(objTops.intDeep, objOut.intZ0 + intAcross - objTops.intZ0)):
			var intFrom: int = intZ * objTops.intWide
			var intTo: int = (intZ + objTops.intZ0 - objOut.intZ0) * intAcross + objTops.intX0 - objOut.intX0
			for intX: int in range(maxi(0, objOut.intX0 - objTops.intX0), mini(objTops.intWide, objOut.intX0 + intAcross - objTops.intX0)):
				var fltTop: float = objTops.pckTops[intFrom + intX]
				if fltTop > pckAll[intTo + intX]:
					pckAll[intTo + intX] = fltTop
					if objTops.bolBuilt:
						objOut.pckBuilt[intTo + intX] = 1
	var intKnown: int = 0
	for intI: int in range(pckAll.size()):
		if pckAll[intI] == -INF:
			pckAll[intI] = INF
		else:
			intKnown += 1
	objOut.fltBuilt = float(objOut.pckBuilt.count(1)) / float(maxi(intKnown, 1))
	objOut.pckTops = pckAll
	objOut.pckNear = _spread(pckAll, intAcross)
	objOut.pckWide = _spread(objOut.pckNear, intAcross)
	for objPad: RoofPads.Pad in arrPadsIn:
		var vc2At: Vector2 = objOut.spot(objPad.fltX, objPad.fltZ)
		var fltNear: float = objOut.near(vc2At)
		if objPad.bolPort:
			if fltNear < INF:
				objOut.arrPorts.append(objPad)
		elif fltNear < minf(objOut._street_near(vc2At) + FLT_LOW, objPad.fltY + 45.0):
			objOut.arrLow.append(objPad)
		elif objPad.bolCorporate and fltNear < objPad.fltY + 12.0:
			objOut.arrTowers.append(objPad)
		if objPad.bolCorporate and fltNear < objPad.fltY + 12.0:
			objOut.arrCorporate.append(objPad)
	return objOut


## The lowest ground within 60 m of a spot, about.
func _street_near(vc2At: Vector2) -> float:
	var fltOut: float = INF
	for intZ: int in range(-6, 7, 2):
		for intX: int in range(-6, 7, 2):
			fltOut = minf(fltOut, top(vc2At + Vector2(float(intX), float(intZ)) * FLT_SQUARE))
	return fltOut


## Each square takes the highest of itself and its neighbours, all 8. Past the edge nothing is known.
static func _spread(pckIn: PackedFloat32Array, intAcross: int) -> PackedFloat32Array:
	var pckRows: PackedFloat32Array = PackedFloat32Array()
	pckRows.resize(pckIn.size())
	pckRows.fill(INF)
	for intZ: int in range(intAcross):
		var intRow: int = intZ * intAcross
		for intX: int in range(intRow + 1, intRow + intAcross - 1):
			pckRows[intX] = maxf(pckIn[intX], maxf(pckIn[intX - 1], pckIn[intX + 1]))
	var pckOut: PackedFloat32Array = PackedFloat32Array()
	pckOut.resize(pckIn.size())
	pckOut.fill(INF)
	for intI: int in range(intAcross, pckIn.size() - intAcross):
		pckOut[intI] = maxf(pckRows[intI], maxf(pckRows[intI - intAcross], pckRows[intI + intAcross]))
	return pckOut


## Its corner, world metres.
func base_x() -> float:
	return float(intX0 * SkyTops.INT_SQUARE)


func base_z() -> float:
	return float(intZ0 * SkyTops.INT_SQUARE)


## A world position on it.
func spot(fltX: float, fltZ: float) -> Vector2:
	return Vector2(fltX - base_x(), fltZ - base_z())


func middle() -> Vector2:
	return Vector2.ONE * float(intSide) * FLT_SQUARE * 0.5


## Which square a spot is in, or -1 off the map.
func square(vc2At: Vector2) -> int:
	var intX: int = floori(vc2At.x / FLT_SQUARE)
	var intZ: int = floori(vc2At.y / FLT_SQUARE)
	return -1 if intX < 0 or intZ < 0 or intX >= intSide or intZ >= intSide else intZ * intSide + intX


func top(vc2At: Vector2) -> float:
	var intAt: int = square(vc2At)
	return INF if intAt < 0 else pckTops[intAt]


func near(vc2At: Vector2) -> float:
	var intAt: int = square(vc2At)
	return INF if intAt < 0 else pckNear[intAt]


func wide(vc2At: Vector2) -> float:
	var intAt: int = square(vc2At)
	return INF if intAt < 0 else pckWide[intAt]


func is_built(vc2At: Vector2) -> bool:
	var intAt: int = square(vc2At)
	return intAt >= 0 and pckBuilt[intAt] == 1


## Whether something stands in the way of the rest of a flight, from a moment on.
func is_blocked(objFlight: AirFlight, fltFrom: float) -> bool:
	var vc2Shift: Vector2 = spot(objFlight.fltBaseX, objFlight.fltBaseZ)
	for intI: int in range(maxi(floori(fltFrom / AirFlight.FLT_STEP), 0), objFlight.pckTrack.size()):
		var vc3P: Vector3 = objFlight.pckTrack[intI]
		var vc2At: Vector2 = Vector2(vc3P.x, vc3P.z) + vc2Shift
		var fltTop: float = top(vc2At)
		if fltTop > vc3P.y + 1.0 and fltTop < INF:
			# Over a pad the square may have the edge of the next building in it.
			var bolAtPad: bool = false
			for objPad: RoofPads.Pad in [objFlight.objFrom, objFlight.objTo]:
				bolAtPad = bolAtPad or (objPad != null and not objPad.bolAir and spot(objPad.fltX, objPad.fltZ).distance_to(vc2At) < 3.0)
			if not bolAtPad:
				return true
	return false
