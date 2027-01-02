class_name CityFerryLap
extends RefCounted
## Finds the small ferry's round (Jyve, 2027-01-02): from a pier on the mainland past several islands that no bridge and no
## highway reaches, and back. For CityFerries, which has the land and looks for the landings and the ways over the water.
##
## How: the islands near the start, and the shortest round of four of them (or three, if there is none of four). Then a stop on
## each and a way from each to the next. An island with no room for a stop, or a way that doesn't work, is struck off, and
## it looks for the next shortest, a few times over.

const INT_ISLANDS_MOST: int = 4
const INT_ISLANDS_LEAST: int = 3
## Islands looked at, the nearest to the start, and rounds tried.
const INT_LOOK_AT: int = 10
const INT_TRIES: int = 14
## No longer than this in straight lines, metres, and no single way longer than this.
const FLT_ROUND: float = 7000.0
const FLT_WAY: float = 2600.0
## A metre from the start to the pier costs this much of one on the round.
const FLT_START_WORTH: float = 0.5
## No island with its middle farther from the start than this, metres.
const FLT_FARTHEST: float = 6000.0
## Its boats, metres a second.
const FLT_SPEED: float = 12.5
const INT_BOATS: int = 2
## Its way never comes nearer to the car ferry's than this, metres: the two never meet.
const FLT_APART: float = 90.0


## A round that could be: which islands, in order, and how long.
class Plan:
	extends RefCounted
	var arrOrder: Array[int] = []
	var fltCost: float = INF


var objFerries: CityFerries
var objMain: CityFerries.Piece
var _arrIslands: Array[CityFerries.Piece] = []
## By island: its stop, once it has one.
var _dicStops: Dictionary[int, CityFerries.Landing] = {}
## By first and last island: the cheapest way from the one to the pier and on to the other, and the pier's spot.
var _dicPiers: Dictionary[Vector2i, Vector3] = {}
## Ways that don't work, by the two islands.
var _dicShut: Dictionary[Vector2i, bool] = {}


func _init(objFerriesIn: CityFerries, objMainIn: CityFerries.Piece, arrIslandsIn: Array[CityFerries.Piece]) -> void:
	objFerries = objFerriesIn
	objMain = objMainIn
	arrIslandsIn.sort_custom(func(objA: CityFerries.Piece, objB: CityFerries.Piece) -> bool: return objA.vc2Middle.length() < objB.vc2Middle.length())
	for objPiece: CityFerries.Piece in arrIslandsIn:
		if _arrIslands.size() >= INT_LOOK_AT or objPiece.vc2Middle.length() > FLT_FARTHEST or objFerries.bolStop:
			break
		if not objFerries.has_way(objPiece):
			_arrIslands.append(objPiece)


## The round with its stops, or null if there is none.
func find() -> CityFerries.Route:
	if _arrIslands.size() < INT_ISLANDS_LEAST:
		return null
	_note_piers()
	var intMany: int = INT_ISLANDS_MOST
	for intTry: int in range(INT_TRIES):
		if objFerries.bolStop:
			return null
		var objPlan: Plan = Plan.new()
		_look([], 0.0, intMany, objPlan)
		if objPlan.fltCost == INF:
			intMany -= 1
			if intMany < INT_ISLANDS_LEAST:
				return null
			continue
		var objRoute: CityFerries.Route = _make(objPlan)
		if objRoute != null:
			return objRoute
	return null


## Where on the mainland's shore the pier would be best between each two islands.
func _note_piers() -> void:
	var arrShore: Array[Vector2] = objFerries.shore_spots(objMain)
	for intA: int in range(_arrIslands.size()):
		for intB: int in range(intA + 1, _arrIslands.size()):
			var vc3Best: Vector3 = Vector3(0.0, 0.0, INF)
			for vc2At: Vector2 in arrShore:
				var fltCost: float = vc2At.distance_to(_arrIslands[intA].vc2Middle) + vc2At.distance_to(_arrIslands[intB].vc2Middle) + vc2At.length() * FLT_START_WORTH
				if fltCost < vc3Best.z:
					vc3Best = Vector3(vc2At.x, vc2At.y, fltCost)
			_dicPiers[Vector2i(intA, intB)] = vc3Best
			_dicPiers[Vector2i(intB, intA)] = vc3Best


## Goes on with a round every way it can, and keeps the best one.
func _look(arrSoFar: Array[int], fltSoFar: float, intMany: int, objBest: Plan) -> void:
	if arrSoFar.size() == intMany:
		# Each round is there twice, once each way.
		if arrSoFar[0] > arrSoFar[intMany - 1] or not _dicPiers.has(Vector2i(arrSoFar[0], arrSoFar[intMany - 1])):
			return
		var fltAll: float = fltSoFar + _dicPiers[Vector2i(arrSoFar[0], arrSoFar[intMany - 1])].z
		if fltAll < objBest.fltCost and fltAll < FLT_ROUND + FLT_FARTHEST * FLT_START_WORTH:
			objBest.fltCost = fltAll
			objBest.arrOrder.assign(arrSoFar)
		return
	for intNext: int in range(_arrIslands.size()):
		if intNext in arrSoFar or _dicShut.has(Vector2i(intNext, intNext)):
			continue
		var fltWay: float = 0.0
		if not arrSoFar.is_empty():
			var intLast: int = arrSoFar[arrSoFar.size() - 1]
			fltWay = _arrIslands[intLast].vc2Middle.distance_to(_arrIslands[intNext].vc2Middle)
			if fltWay > FLT_WAY or _dicShut.has(Vector2i(intLast, intNext)):
				continue
		if fltSoFar + fltWay < objBest.fltCost:
			var arrOn: Array[int] = arrSoFar.duplicate()
			arrOn.append(intNext)
			_look(arrOn, fltSoFar + fltWay, intMany, objBest)


func _shut(intA: int, intB: int) -> void:
	_dicShut[Vector2i(intA, intB)] = true
	_dicShut[Vector2i(intB, intA)] = true


## Makes a round of a plan, or strikes off what is in its way and gives null.
func _make(objPlan: Plan) -> CityFerries.Route:
	var vc2Middle: Vector2 = Vector2.ZERO
	for intI: int in objPlan.arrOrder:
		vc2Middle += _arrIslands[intI].vc2Middle / float(objPlan.arrOrder.size())
	for intI: int in objPlan.arrOrder:
		if not _dicStops.has(intI):
			var arrFound: Array[CityFerries.Landing] = objFerries.landings(_arrIslands[intI], vc2Middle, 0.0, CityFerries.Kind.STOP, 1)
			if arrFound.is_empty():
				_dicShut[Vector2i(intI, intI)] = true
				return null
			_dicStops[intI] = arrFound[0]
	var arrPaths: Array[PackedVector2Array] = []
	for intK: int in range(1, objPlan.arrOrder.size()):
		var pckPath: PackedVector2Array = _path(_dicStops[objPlan.arrOrder[intK - 1]], _dicStops[objPlan.arrOrder[intK]])
		if pckPath.is_empty():
			_shut(objPlan.arrOrder[intK - 1], objPlan.arrOrder[intK])
			return null
		arrPaths.append(pckPath)
	var intFirst: int = objPlan.arrOrder[0]
	var intLast: int = objPlan.arrOrder[objPlan.arrOrder.size() - 1]
	var vc3Pier: Vector3 = _dicPiers[Vector2i(intFirst, intLast)]
	for objPier: CityFerries.Landing in objFerries.landings(objMain, Vector2(vc3Pier.x, vc3Pier.y), 0.0, CityFerries.Kind.STOP, 2, vc2Middle):
		var pckOut: PackedVector2Array = _path(objPier, _dicStops[intFirst])
		var pckBack: PackedVector2Array = _path(_dicStops[intLast], objPier) if not pckOut.is_empty() else PackedVector2Array()
		if pckBack.is_empty():
			continue
		arrPaths.push_front(pckOut)
		arrPaths.append(pckBack)
		return _route(objPier, objPlan, arrPaths)
	_dicPiers.erase(Vector2i(intFirst, intLast))
	_dicPiers.erase(Vector2i(intLast, intFirst))
	return null


## The way between two stops, or empty if there is none that keeps clear of the car ferry's.
func _path(objFrom: CityFerries.Landing, objTo: CityFerries.Landing) -> PackedVector2Array:
	var pckPath: PackedVector2Array = objFerries.path(objFrom, objTo)
	if objFerries.objHub != null:
		for objLeg: TransitLine.Leg in objFerries.objHub.objLine.arrLegs:
			for intI: int in range(0, objLeg.pckPoints.size(), 2):
				for intK: int in range(0, pckPath.size(), 2):
					if objLeg.pckPoints[intI].distance_squared_to(pckPath[intK]) < FLT_APART * FLT_APART:
						return PackedVector2Array()
	return pckPath


func _route(objPier: CityFerries.Landing, objPlan: Plan, arrPaths: Array[PackedVector2Array]) -> CityFerries.Route:
	var objRoute: CityFerries.Route = CityFerries.Route.new()
	objRoute.bolSmall = true
	objRoute.objLine.strName = "island ferry"
	objRoute.objLine.fltSpeed = FLT_SPEED
	objRoute.objLine.intCraft = INT_BOATS
	objRoute.add_stop(objPier, "the mainland")
	for intK: int in range(objPlan.arrOrder.size()):
		objRoute.add_stop(_dicStops[objPlan.arrOrder[intK]], "island %d of %d" % [intK + 1, objPlan.arrOrder.size()])
	for pckPath: PackedVector2Array in arrPaths:
		objRoute.objLine.add_leg(pckPath)
	return objRoute
