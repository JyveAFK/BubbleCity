class_name CityRoadSigns
extends RefCounted
## Where the road signs stand (worker thread). Each one follows from the roads themselves: CityStreets notes
## every approach to a junction and every painted stretch while it draws the lines (CityCellData.
## arrApproaches, arrStretches), and a sign only goes up for what is really there. A turn sign needs every
## arm of the junction to be known, so none stand where three districts meet: there each district knows
## only two of the three roads.
##
## Signs stand on the kerb of the lanes they are for, facing the traffic. The bus stops have their own.

## How far back from the junction the first sign stands, the next one after it, and the one that warns of
## a roundabout, metres.
const FLT_BACK: float = 4.8
const FLT_NEXT: float = 2.4
const FLT_WARN: float = 13.0
## How many metres a sign may move back from a corner that is cut off (the Eixample's) to stand on the pavement.
const INT_STEPS: int = 11
## From the kerb to the pole, metres.
const FLT_KERB: float = 0.55
## A road must go on at least this far past the junction to count as a way out of it, metres.
const FLT_ARM: float = 8.0
## Junctions run together over more than this are left without turn signs, metres.
const FLT_WIDE: float = 45.0
## A road that carries on this far to one side still counts as straight on: nobody is told that they must turn.
const FLT_ASIDE: float = 40.0
const FLT_STUB: float = 10.0
## No turn signs this near a corner of the district, metres.
const FLT_CORNER: float = 25.0
## No passing signs: only on stretches at least this long, and the share of those.
const FLT_LONG: float = 90.0
const FLT_NO_PASSING: float = 0.55


static func build(objPlot: StreetPlot) -> void:
	var objData: CityCellData = objPlot.objData
	var arrRoads: Array[CityCellData.Road] = roads(objData)
	for objApproach: CityCellData.Approach in objData.arrApproaches:
		_approach(objPlot, objApproach, arrRoads)
	_across_borders(objPlot, arrRoads)
	for objStretch: CityCellData.Stretch in objData.arrStretches:
		_stretch(objPlot, objStretch, arrRoads)


## The roads on the ground that cars drive on, this district's and the ones its neighbours draw.
static func roads(objData: CityCellData) -> Array[CityCellData.Road]:
	var arrOut: Array[CityCellData.Road] = []
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intDeck == CityCellData.Deck.GROUND and objRoad.intClass != CityCellData.RoadClass.ALLEY:
			arrOut.append(objRoad)
	for objRoad: CityCellData.Road in objData.arrVirtualRoads:
		if objRoad.intBorderEdge < 0 and objRoad.length() < FLT_STUB:
			# Only the last bit of a neighbour's street is noted: it goes on.
			var objLong: CityCellData.Road = CityCellData.Road.new()
			objLong.vc2A = objRoad.vc2A - objRoad.direction() * 20.0
			objLong.vc2B = objRoad.vc2B
			objLong.intClass = objRoad.intClass
			objLong.fltWidth = objRoad.fltWidth
			objLong.intRoadId = objRoad.intRoadId
			arrOut.append(objLong)
		else:
			arrOut.append(objRoad)
	return arrOut


## One sign beside objRoad, fltS metres along it, on the kerb to the right (fltSide 1) or left (-1) of its
## way, read by traffic going the road's way (intSign 1) or back (-1). Where a corner is cut off it moves along the
## road, the way fltAway points (0: it stays), until it is a metre onto the pavement. False if there is no room for it.
static func _stand(objPlot: StreetPlot, strKind: String, objRoad: CityCellData.Road, fltS: float, intSign: int, fltSide: float,
		arrRoads: Array[CityCellData.Road], fltAway: float = 0.0) -> bool:
	var vc2D: Vector2 = objRoad.direction()
	var vc2From: Vector2 = objRoad.vc2A + vc2D * fltS + Vector2(-vc2D.y, vc2D.x) * (fltSide * (objRoad.fltWidth * 0.5 + FLT_KERB))
	for intStep: int in range(INT_STEPS if fltAway != 0.0 else 1):
		var vc2At: Vector2 = vc2From + vc2D * (fltAway * float(intStep))
		if objPlot.is_paved(vc2At) and objPlot.is_paved(vc2At - vc2D * fltAway) and _stand_at(objPlot, strKind, vc2At, vc2D * float(intSign), arrRoads):
			return true
	return false


static func _stand_at(objPlot: StreetPlot, strKind: String, vc2At: Vector2, vc2Way: Vector2, arrRoads: Array[CityCellData.Road]) -> bool:
	if not objPlot.is_free(vc2At, 0.35):
		return false
	for objRoad: CityCellData.Road in arrRoads:
		if CityGeom.closest_on_segment(vc2At, objRoad.vc2A, objRoad.vc2B).distance_to(vc2At) < objRoad.fltWidth * 0.5 + 0.25:
			return false
	objPlot.put(strKind, vc2At, CityStreets.Y_KERB, -vc2Way, Color.WHITE, 0.45, false)
	return true


static func _approach(objPlot: StreetPlot, objApproach: CityCellData.Approach, arrRoads: Array[CityCellData.Road]) -> void:
	var objData: CityCellData = objPlot.objData
	var objRoad: CityCellData.Road = objApproach.objRoad
	var fltSign: float = float(objApproach.intSign)
	if objRoad.bolOneWay and objApproach.intSign < 0:
		# Nobody comes this way, so this is where they would have to turn in from: the road starts here.
		_stand(objPlot, StreetKinds.SIGN_ONE_WAY, objRoad, objApproach.fltS + 3.0, 1, 1.0, arrRoads, 1.0)
		return
	var fltSide: float = fltSign * (-1.0 if objData.bolDriveOnLeft else 1.0)
	var fltAt: float = objApproach.fltS - fltSign * FLT_BACK
	if objRoad.bolOneWay:
		# And here it ends: seen by whoever would turn into it.
		_stand(objPlot, StreetKinds.SIGN_NO_ENTRY, objRoad, objApproach.fltS - 3.0, -1, -fltSide, arrRoads, -1.0)
	if objApproach.intType == CityCellData.JunctionType.LIGHTS:
		fltAt -= fltSign * FLT_NEXT # Past the traffic light's pole.
	var arrWays: Array[int] = ways_on(objData, objApproach, arrRoads)
	var strFirst: String = ""
	match objApproach.intType:
		CityCellData.JunctionType.ALL_WAY_STOP:
			strFirst = StreetKinds.SIGN_ALL_WAY
		CityCellData.JunctionType.ROUNDABOUT:
			strFirst = StreetKinds.SIGN_GIVE_WAY
			if not objData.bolDriveOnLeft and objApproach.fltRoom > FLT_WARN + 8.0:
				_stand(objPlot, StreetKinds.SIGN_ROUNDABOUT, objRoad, objApproach.fltS - fltSign * FLT_WARN, objApproach.intSign, fltSide, arrRoads, -fltSign)
		CityCellData.JunctionType.GIVE_WAY:
			# Not where the road only bends into the next one.
			if objApproach.bolMinor and arrWays.count(Way.NONE) != 2:
				strFirst = StreetKinds.SIGN_GIVE_WAY
	if strFirst != "" and _stand(objPlot, strFirst, objRoad, fltAt, objApproach.intSign, fltSide, arrRoads, -fltSign):
		fltAt -= fltSign * FLT_NEXT
	if objApproach.intType == CityCellData.JunctionType.ROUNDABOUT:
		return
	if arrWays.is_empty():
		return
	var strTurn: String = ""
	if arrWays[1] == Way.NONE and arrWays[0] == Way.OPEN and arrWays[2] == Way.OPEN:
		_board(objPlot, objApproach, arrRoads)
	elif arrWays[1] == Way.NONE and arrWays[0] == Way.OPEN:
		strTurn = StreetKinds.SIGN_LEFT_ONLY
	elif arrWays[1] == Way.NONE and arrWays[2] == Way.OPEN:
		strTurn = StreetKinds.SIGN_RIGHT_ONLY
	elif arrWays[0] == Way.SHUT:
		strTurn = StreetKinds.SIGN_NO_LEFT
	elif arrWays[2] == Way.SHUT:
		strTurn = StreetKinds.SIGN_NO_RIGHT
	if strTurn != "":
		_stand(objPlot, strTurn, objRoad, fltAt, objApproach.intSign, fltSide, arrRoads, -fltSign)


## Whether there is a road to one side of a junction, and whether it can be driven into.
enum Way { NONE, SHUT, OPEN }


## [left, straight on, right] at the junction an approach comes to, or empty where that is not known for
## certain.
static func ways_on(objData: CityCellData, objApproach: CityCellData.Approach, arrRoads: Array[CityCellData.Road]) -> Array[int]:
	var arrOut: Array[int] = []
	if objApproach.fltGap > FLT_WIDE:
		return arrOut
	var vc2D: Vector2 = objApproach.objRoad.direction() * float(objApproach.intSign)
	var vc2R: Vector2 = Vector2(-vc2D.y, vc2D.x)
	var fltHalf: float = objApproach.fltGap * 0.5
	var vc2Mid: Vector2 = objApproach.objRoad.vc2A + objApproach.objRoad.direction() * (objApproach.fltS + float(objApproach.intSign) * fltHalf)
	for vc2Corner: Vector2 in objData.pckPolygon:
		if vc2Corner.distance_to(vc2Mid) < FLT_CORNER + fltHalf:
			return arrOut
	arrOut = [Way.NONE, Way.NONE, Way.NONE]
	for objRoad: CityCellData.Road in arrRoads:
		var fltNear: float = maxf(objRoad.fltWidth * 0.5, fltHalf) + 1.0
		if absf(objRoad.direction().dot(vc2D)) > 0.5:
			fltNear += FLT_ASIDE
		if CityGeom.closest_on_segment(vc2Mid, objRoad.vc2A, objRoad.vc2B).distance_to(vc2Mid) > fltNear:
			continue
		if objRoad.bolCurved:
			return [] # It bends on past its ends.
		if objRoad.intBorderEdge >= 0 and objRoad in objData.arrVirtualRoads:
			return [] # A border the next district draws, and only that one knows the streets across it.
		var vc2Q: Vector2 = objRoad.direction()
		for fltWay: float in [1.0, -1.0]:
			var vc2End: Vector2 = objRoad.vc2B if fltWay > 0.0 else objRoad.vc2A
			if (vc2End - vc2Mid).dot(vc2Q * fltWay) < fltHalf + FLT_ARM:
				continue
			var fltAhead: float = vc2D.dot(vc2Q * fltWay)
			if fltAhead < -0.75:
				continue # Back the way it came.
			var intTo: int = 1 if fltAhead > 0.75 or (fltAhead > 0.5 and _is_aside(objRoad, vc2Mid, fltHalf)) else (2 if vc2R.dot(vc2Q * fltWay) > 0.0 else 0)
			arrOut[intTo] = maxi(arrOut[intTo], Way.SHUT if objRoad.bolOneWay and fltWay < 0.0 else Way.OPEN)
	return arrOut


## True for a road that is near a junction without being part of it.
static func _is_aside(objRoad: CityCellData.Road, vc2Mid: Vector2, fltHalf: float) -> bool:
	return CityGeom.closest_on_segment(vc2Mid, objRoad.vc2A, objRoad.vc2B).distance_to(vc2Mid) > maxf(objRoad.fltWidth * 0.5, fltHalf) + 1.0


## Where a road ends at another, the board with an arrow each way, across the junction from it.
static func _board(objPlot: StreetPlot, objApproach: CityCellData.Approach, arrRoads: Array[CityCellData.Road]) -> void:
	var vc2D: Vector2 = objApproach.objRoad.direction()
	var fltSign: float = float(objApproach.intSign)
	_stand_at(objPlot, StreetKinds.SIGN_LEFT_OR_RIGHT, objApproach.objRoad.vc2A + vc2D * (objApproach.fltS + fltSign * (objApproach.fltGap - 0.35)),
		vc2D * fltSign, arrRoads)


## The boards for the next districts' streets that end at a border this one draws: they stand on this side of it.
static func _across_borders(objPlot: StreetPlot, arrRoads: Array[CityCellData.Road]) -> void:
	var objData: CityCellData = objPlot.objData
	for objStub: CityCellData.Road in arrRoads:
		if objStub.intBorderEdge >= 0 or objStub.intClass == CityCellData.RoadClass.DIAGONAL or objStub in objData.arrRoads:
			continue
		for objBorder: CityCellData.Road in objData.arrRoads:
			if objBorder.intBorderEdge < 0 or objBorder.intDeck != CityCellData.Deck.GROUND:
				continue
			var vc2On: Vector2 = CityGeom.closest_on_segment(objStub.vc2B, objBorder.vc2A, objBorder.vc2B)
			var fltSquare: float = absf(objStub.direction().dot(objBorder.direction().orthogonal()))
			if vc2On.distance_to(objStub.vc2B) > 2.0 or fltSquare < 0.8:
				continue
			var fltWide: float = objBorder.fltWidth / fltSquare
			var objApproach: CityCellData.Approach = CityCellData.Approach.new(objStub, (vc2On - objStub.vc2A).dot(objStub.direction()) - fltWide * 0.5, 1,
				CityCellData.JunctionType.GIVE_WAY, true, fltWide + 2.0, FLT_ARM)
			var arrWays: Array[int] = ways_on(objData, objApproach, arrRoads)
			if arrWays == [Way.OPEN, Way.NONE, Way.OPEN]:
				_board(objPlot, objApproach, arrRoads)


## The painted stretch between two junctions: no passing over a double yellow line, and dead ends.
static func _stretch(objPlot: StreetPlot, objStretch: CityCellData.Stretch, arrRoads: Array[CityCellData.Road]) -> void:
	var objRoad: CityCellData.Road = objStretch.objRoad
	var fltLong: float = objStretch.fltTo - objStretch.fltFrom
	var fltSide: float = -1.0 if objPlot.objData.bolDriveOnLeft else 1.0
	if objRoad.intClass == CityCellData.RoadClass.ARTERIAL and fltLong >= FLT_LONG:
		# Beside the lanes coming the other way, where whoever would pass is looking.
		if objPlot.roll(FLT_NO_PASSING):
			_stand(objPlot, StreetKinds.SIGN_NO_PASSING, objRoad, objStretch.fltFrom + 18.0, 1, -fltSide, arrRoads)
		if objPlot.roll(FLT_NO_PASSING):
			_stand(objPlot, StreetKinds.SIGN_NO_PASSING, objRoad, objStretch.fltTo - 18.0, -1, fltSide, arrRoads)
	if fltLong >= 25.0 and not objRoad.bolOneWay:
		if objRoad.bolDeadB and objStretch.fltTo >= objRoad.length() - 1.0 and _is_end(objRoad, objRoad.vc2B, arrRoads):
			_stand(objPlot, StreetKinds.SIGN_DEAD_END, objRoad, objStretch.fltFrom + 6.0, 1, fltSide, arrRoads)
		if objRoad.bolDeadA and objStretch.fltFrom <= 1.0 and _is_end(objRoad, objRoad.vc2A, arrRoads):
			_stand(objPlot, StreetKinds.SIGN_DEAD_END, objRoad, objStretch.fltTo - 6.0, -1, -fltSide, arrRoads)


## True if no other road is met where this one ends.
static func _is_end(objRoad: CityCellData.Road, vc2End: Vector2, arrRoads: Array[CityCellData.Road]) -> bool:
	for objOther: CityCellData.Road in arrRoads:
		if objOther != objRoad and CityGeom.closest_on_segment(vc2End, objOther.vc2A, objOther.vc2B).distance_to(vc2End) < objOther.fltWidth * 0.5 + 6.0:
			return false
	return true
