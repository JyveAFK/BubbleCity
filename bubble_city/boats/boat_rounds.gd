class_name BoatRounds
extends RefCounted
## Where the boats in the background sail (Jyve, 2027-01-02): a long round on open water in some squares of a wide grid, clear of the land and its
## piers, the bridges, the highways and the ferries' ways. The same for the same city. Pure data; slow to find, so on a worker thread.

## Metres: a square's side, and how far a round keeps from its edges, so that two never meet.
const FLT_SQUARE: float = 1050.0
const FLT_EDGE: float = 50.0
## How many of the squares have a boat, if there is room.
const FLT_CHANCE: float = 0.8
## Half a round's length is at most and at least this. A large boat needs one of this.
const FLT_LONGEST: float = 450.0
const FLT_SHORTEST: float = 130.0
const FLT_LARGE: float = 330.0
const INT_TRIES: int = 9
const INT_POINTS: int = 72
## It keeps this far from land (the longest piers are shorter), and from bridges, highways and ferries.
const FLT_OFF_LAND: float = 170.0
const FLT_OFF_BARS: float = 110.0


class Round:
	extends RefCounted
	var intDesign: int = 0
	## All round, and a point over at each end, so that it turns smoothly where it begins again.
	var objWay: TransitLine.Leg = TransitLine.Leg.new()
	## Where on it the boat is at the start, and how fast it goes.
	var fltFrom: float = 0.0
	var fltSpeed: float = 5.0

	## [where, which way it goes there], in world metres.
	func at(fltClock: float) -> PackedVector2Array:
		var fltFirst: float = objWay.pckAlong[1]
		var fltAll: float = objWay.pckAlong[objWay.pckAlong.size() - 2] - fltFirst
		return objWay.at(fltFirst + fposmod(fltFrom + fltClock * fltSpeed, fltAll))


var objLayout: CityLayout


func _init(objLayoutIn: CityLayout) -> void:
	objLayout = objLayoutIn


## The round in a square, or null.
func find(vc2iSquare: Vector2i) -> Round:
	var objFleet: BoatFleet = BoatFleet.objNow
	var intSeed: int = CitySettings.hash_ints([objLayout.intLayoutSeed, 611, vc2iSquare.x, vc2iSquare.y])
	var rngHere: RandomNumberGenerator = RandomNumberGenerator.new()
	rngHere.seed = intSeed
	if objFleet.count() == 0 or rngHere.randf() > FLT_CHANCE:
		return null
	var vc2Corner: Vector2 = Vector2(vc2iSquare) * FLT_SQUARE
	var arrBars: Array[PackedVector2Array] = []
	var bolBars: bool = false
	for intTry: int in range(INT_TRIES):
		# Smaller and smaller ones.
		var fltLong: float = lerpf(FLT_LONGEST, FLT_SHORTEST, float(intTry) / float(INT_TRIES - 1))
		var fltWide: float = fltLong * rngHere.randf_range(0.5, 0.75)
		var vc2Way: Vector2 = Vector2.from_angle(rngHere.randf() * TAU)
		var fltRoom: float = FLT_SQUARE * 0.5 - FLT_EDGE - fltLong
		var vc2Middle: Vector2 = vc2Corner + Vector2.ONE * FLT_SQUARE * 0.5 + Vector2(rngHere.randf_range(-fltRoom, fltRoom), rngHere.randf_range(-fltRoom, fltRoom))
		var pckRound: PackedVector2Array = PackedVector2Array()
		for intI: int in range(-1, INT_POINTS + 2):
			var fltTurn: float = TAU * float(intI) / float(INT_POINTS)
			pckRound.append(vc2Middle + vc2Way * cos(fltTurn) * fltLong + vc2Way.orthogonal() * sin(fltTurn) * fltWide)
		if not _is_water(vc2Middle, pckRound):
			continue
		if not bolBars:
			bolBars = true
			arrBars = objLayout.objFerries.bars(Rect2(vc2Corner, Vector2.ONE * FLT_SQUARE).grow(FLT_OFF_BARS))
		if not _is_clear(pckRound, arrBars):
			continue
		var objRound: Round = Round.new()
		# The larger half of the designs only where there is room for them.
		var intMany: int = objFleet.count() if fltLong >= FLT_LARGE else ceili(float(objFleet.count()) * 0.5)
		objRound.intDesign = rngHere.randi_range(0, intMany - 1)
		objRound.fltSpeed = objFleet.speed(objRound.intDesign) * rngHere.randf_range(0.85, 1.15)
		if rngHere.randf() < 0.5:
			pckRound.reverse()
		objRound.objWay.set_points(pckRound)
		objRound.fltFrom = rngHere.randf() * objRound.objWay.length()
		return objRound
	return null


func _is_water(vc2Middle: Vector2, pckRound: PackedVector2Array) -> bool:
	if not objLayout.objRegion.is_water(vc2Middle.x, vc2Middle.y):
		return false
	for vc2P: Vector2 in pckRound:
		if not objLayout.objRegion.is_water(vc2P.x, vc2P.y):
			return false
	for intI: int in range(0, pckRound.size(), 3):
		for intK: int in range(16):
			# All round it, and half as far.
			var vc2P: Vector2 = pckRound[intI] + Vector2.from_angle(TAU * float(intK) / 8.0) * FLT_OFF_LAND * (1.0 if intK < 8 else 0.5)
			if not objLayout.objRegion.is_water(vc2P.x, vc2P.y):
				return false
	return true


func _is_clear(pckRound: PackedVector2Array, arrBars: Array[PackedVector2Array]) -> bool:
	for intI: int in range(0, pckRound.size(), 2):
		for pckBar: PackedVector2Array in arrBars:
			if CityGeom.closest_on_segment(pckRound[intI], pckBar[0], pckBar[1]).distance_to(pckRound[intI]) < FLT_OFF_BARS:
				return false
		for objRoute: CityFerries.Route in objLayout.objFerries.arrRoutes:
			for objLeg: TransitLine.Leg in objRoute.objLine.arrLegs:
				for intP: int in range(0, objLeg.pckPoints.size(), 4):
					if objLeg.pckPoints[intP].distance_squared_to(pckRound[intI]) < FLT_OFF_BARS * FLT_OFF_BARS:
						return false
	return true
