class_name CityHighwayMesh
extends RefCounted
## The big highway loops in 3D (CityHighways): a deck with a median barrier, parapets, lane
## lines and lamps, standing on pillars where it is raised, with the sides filled down to the
## ground where it is low. Each cell meshes the route pieces it draws (CityCellData.arrHighways),
## which reach over the borders into the next districts' ground; the pieces' ends share their
## position and direction, and the height is a function of world position, so neighbouring
## pieces meet exactly. Runs on a worker thread: only fills CityMeshBuilder arrays.
##
## Surfaces: the deck top in "roads" (the road shader, wet like the streets), lane lines in
## "markings", concrete, pillars and lamps in "highway" (drawn to the horizon), the deck's top
## and parapets as collision.

## Cross-sections are cut about this far apart along a piece, metres.
const FLT_STEP: float = 16.0
## The deck is never lower than this over the ground (it covers the kerbs and slabs), metres.
const FLT_MIN_RAISE: float = 0.7
## Heights over the ground are averaged over this far round a section, metres, so the deck
## doesn't ripple with the hills.
const FLT_GROUND_REACH: float = 32.0
const FLT_PARAPET_HEIGHT: float = 1.1
const FLT_PARAPET_THICK: float = 0.7
const FLT_MEDIAN_THICK: float = 1.4
const FLT_MEDIAN_HEIGHT: float = 1.0
## Lane markings: lane width, the shoulder inside next to the median, line width.
const FLT_LANE: float = 4.0
const FLT_INNER_SHOULDER: float = 3.0
const FLT_LINE: float = 0.3
const Y_MARK: float = 0.04
const FLT_PILLAR_EVERY: int = 2
## Lamps stand on alternate sections of this many sections, each side in turn.
const INT_LAMP_EVERY: int = 2
const FLT_LAMP_HEIGHT: float = 7.5
## The on/off ramps' width, and how much room they take beside the deck, metres.
const FLT_RAMP_WIDTH: float = 8.0
const FLT_RAMP_GAP: float = 1.0

const COL_ASPHALT: Color = Color(0.07, 0.07, 0.08, 0.0)
const COL_CONCRETE: Color = Color(0.34, 0.34, 0.36, 0.0)
const COL_CONCRETE_DARK: Color = Color(0.17, 0.17, 0.19, 0.0)
const COL_WHITE: Color = Color(0.85, 0.85, 0.82, 0.18)
const COL_YELLOW: Color = Color(0.95, 0.72, 0.15, 0.22)
const COL_POLE: Color = Color(0.14, 0.14, 0.16, 0.0)
const COL_LAMP: Color = Color(1.0, 0.72, 0.38, 3.0)


## One cross-section of a piece.
class Section:
	extends RefCounted
	var vc2C: Vector2
	var vc2N: Vector2
	var vc2T: Vector2
	## The deck's top height (absolute: it is not lifted onto the ground again).
	var fltTop: float = 0.0
	var fltGround: float = 0.0
	var fltGroundL: float = 0.0
	var fltGroundR: float = 0.0
	var bolWater: bool = false


static func build(objData: CityCellData, dicB: Dictionary[String, CityMeshBuilder]) -> void:
	if objData.arrHighways.is_empty() or CityGen.objLayout == null:
		return
	var objHighways: CityHighways = CityGen.objLayout.objHighways
	if objHighways == null or not objHighways.enabled():
		return
	var objSample: CityMeshBuilder = dicB["ground"]
	var arrOut: Array[CityMeshBuilder] = [dicB["roads"], dicB["markings"], dicB["highway"], dicB["collision"]]
	var arrWas: Array[bool] = []
	for objB: CityMeshBuilder in arrOut:
		arrWas.append(objB.bolTerrain)
		objB.bolTerrain = false # Heights here are absolute.
	for varPiece: Variant in objData.arrHighways:
		_piece(objData, objHighways, varPiece as CityHighways.Piece, objSample, dicB)
	for intI: int in range(arrOut.size()):
		arrOut[intI].bolTerrain = arrWas[intI]


static func _piece(objData: CityCellData, objHighways: CityHighways, objPiece: CityHighways.Piece, objSample: CityMeshBuilder,
		dicB: Dictionary[String, CityMeshBuilder]) -> void:
	var resSettings: CitySettings = objHighways.resSettings
	var fltHalf: float = resSettings.fltHighwayWidth * 0.5
	var fltLength: float = objPiece.length()
	if fltLength < 1.0:
		return
	var intCount: int = maxi(1, ceili(fltLength / FLT_STEP))
	var arrSections: Array[Section] = []
	for intK: int in range(intCount + 1):
		arrSections.append(_section(objData, objHighways, objPiece, objSample, float(intK) / float(intCount), fltHalf))
	var objRoads: CityMeshBuilder = dicB["roads"]
	var objMarks: CityMeshBuilder = dicB["markings"]
	var objHigh: CityMeshBuilder = dicB["highway"]
	var objCol: CityMeshBuilder = dicB["collision"]
	for intK: int in range(intCount):
		var objS0: Section = arrSections[intK]
		var objS1: Section = arrSections[intK + 1]
		_deck(objS0, objS1, fltHalf, objRoads, objHigh, objCol)
		_lines(objS0, objS1, objMarks)
		_furniture(objS0, objS1, fltHalf, intK, objHigh, objCol)
		if intK % FLT_PILLAR_EVERY == 0:
			_pillar(objS0, objS1, fltHalf, objHigh)
	if objPiece.bolRamp:
		_ramp(arrSections, fltHalf, 1.0, objRoads, objMarks, objHigh, objCol)
		_ramp(arrSections, fltHalf, -1.0, objRoads, objMarks, objHigh, objCol)


## The cross-section at fraction fltT along the piece.
static func _section(objData: CityCellData, objHighways: CityHighways, objPiece: CityHighways.Piece, objSample: CityMeshBuilder,
		fltT: float, fltHalf: float) -> Section:
	var objS: Section = Section.new()
	objS.vc2C = objPiece.vc2A.lerp(objPiece.vc2B, fltT)
	objS.vc2T = objPiece.vc2TanA.lerp(objPiece.vc2TanB, fltT).normalized()
	objS.vc2N = Vector2(-objS.vc2T.y, objS.vc2T.x)
	var vc2C: Vector2 = objS.vc2C
	var fltWx: float = objData.fltOriginX + vc2C.x
	var fltWz: float = objData.fltOriginZ + vc2C.y
	var fltG: float = objSample.ground_at(vc2C.x, vc2C.y)
	var fltSum: float = fltG
	for vc2Off: Vector2 in [objS.vc2T * FLT_GROUND_REACH, -objS.vc2T * FLT_GROUND_REACH, objS.vc2N * FLT_GROUND_REACH, -objS.vc2N * FLT_GROUND_REACH]:
		fltSum += objSample.ground_at(vc2C.x + vc2Off.x, vc2C.y + vc2Off.y)
	var fltSmooth: float = fltSum / 5.0
	var objRegion: CityRegion = CityGen.objLayout.objRegion
	objS.bolWater = objRegion.is_water(fltWx, fltWz)
	var fltRaise: float = objHighways.raise_at(fltWx, fltWz, objPiece.intLevel)
	if objS.bolWater:
		# Over water the deck stands well clear of it, like a bridge.
		fltRaise = maxf(fltRaise, objHighways.resSettings.fltHighwayRaise * 0.75)
		fltSmooth = maxf(fltSmooth, 0.0)
	objS.fltGround = fltSmooth
	objS.fltTop = fltSmooth + maxf(fltRaise, FLT_MIN_RAISE)
	var vc2L: Vector2 = vc2C + objS.vc2N * fltHalf
	var vc2R: Vector2 = vc2C - objS.vc2N * fltHalf
	objS.fltGroundL = objSample.ground_at(vc2L.x, vc2L.y)
	objS.fltGroundR = objSample.ground_at(vc2R.x, vc2R.y)
	return objS


static func _v3(vc2P: Vector2, fltY: float) -> Vector3:
	return Vector3(vc2P.x, fltY, vc2P.y)


## The deck's underside height at a section's edge: a girder under the deck where it stands
## clear of the ground, the fill down to the ground where it is low (fltGroundEdge).
static func _bottom(objS: Section, fltGroundEdge: float) -> float:
	if objS.fltTop - fltGroundEdge > CityHighways.FLT_DECK_THICKNESS + 0.5:
		return objS.fltTop - CityHighways.FLT_DECK_THICKNESS
	return minf(fltGroundEdge, objS.fltTop - 0.6) - 0.4


static func _deck(objS0: Section, objS1: Section, fltHalf: float, objRoads: CityMeshBuilder, objHigh: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var vc2L0: Vector2 = objS0.vc2C + objS0.vc2N * fltHalf
	var vc2R0: Vector2 = objS0.vc2C - objS0.vc2N * fltHalf
	var vc2L1: Vector2 = objS1.vc2C + objS1.vc2N * fltHalf
	var vc2R1: Vector2 = objS1.vc2C - objS1.vc2N * fltHalf
	var vc3L0: Vector3 = _v3(vc2L0, objS0.fltTop)
	var vc3R0: Vector3 = _v3(vc2R0, objS0.fltTop)
	var vc3L1: Vector3 = _v3(vc2L1, objS1.fltTop)
	var vc3R1: Vector3 = _v3(vc2R1, objS1.fltTop)
	objRoads.quad_out(vc3L0, vc3R0, vc3R1, vc3L1, Vector3.UP, COL_ASPHALT)
	objCol.quad_out(vc3L0, vc3R0, vc3R1, vc3L1, Vector3.UP, COL_ASPHALT)
	# The sides, down to the underside.
	var fltBL0: float = _bottom(objS0, objS0.fltGroundL)
	var fltBL1: float = _bottom(objS1, objS1.fltGroundL)
	var fltBR0: float = _bottom(objS0, objS0.fltGroundR)
	var fltBR1: float = _bottom(objS1, objS1.fltGroundR)
	objHigh.quad_out(vc3L0, vc3L1, _v3(vc2L1, fltBL1), _v3(vc2L0, fltBL0), Vector3(objS0.vc2N.x, 0.0, objS0.vc2N.y), COL_CONCRETE)
	objHigh.quad_out(vc3R0, vc3R1, _v3(vc2R1, fltBR1), _v3(vc2R0, fltBR0), Vector3(-objS0.vc2N.x, 0.0, -objS0.vc2N.y), COL_CONCRETE)
	# The underside, only where the deck stands clear.
	if objS0.fltTop - objS0.fltGround > CityHighways.FLT_DECK_THICKNESS + 0.5 and objS1.fltTop - objS1.fltGround > CityHighways.FLT_DECK_THICKNESS + 0.5:
		objHigh.quad_out(_v3(vc2L0, fltBL0), _v3(vc2L1, fltBL1), _v3(vc2R1, fltBR1), _v3(vc2R0, fltBR0), Vector3.DOWN, COL_CONCRETE_DARK)


## Lane lines: edge lines each side of each carriageway, dashed lines between the lanes, and a
## double yellow beside the median.
static func _lines(objS0: Section, objS1: Section, objMarks: CityMeshBuilder) -> void:
	var fltMedianEdge: float = FLT_MEDIAN_THICK * 0.5 + 0.4
	var fltFirst: float = fltMedianEdge + FLT_INNER_SHOULDER
	for fltSide: float in [1.0, -1.0]:
		# Inner edge line (beside the median shoulder), the lane lines, the outer edge line.
		_line(objS0, objS1, fltSide * (fltMedianEdge + 0.3), FLT_LINE, 0.0, 1.0, COL_YELLOW, objMarks)
		_line(objS0, objS1, fltSide * fltFirst, FLT_LINE, 0.0, 1.0, COL_WHITE, objMarks)
		for intLane: int in range(1, 3):
			_line(objS0, objS1, fltSide * (fltFirst + FLT_LANE * float(intLane)), FLT_LINE, 0.12, 0.52, COL_WHITE, objMarks)
		_line(objS0, objS1, fltSide * (fltFirst + FLT_LANE * 3.0), FLT_LINE, 0.0, 1.0, COL_WHITE, objMarks)


## A painted strip fltWidth wide at fltOffset to the left of the centre line, from fltT0 to
## fltT1 of the way along the cross-sections' gap.
static func _line(objS0: Section, objS1: Section, fltOffset: float, fltWidth: float, fltT0: float, fltT1: float, colIn: Color, objMarks: CityMeshBuilder) -> void:
	var vc2A0: Vector2 = objS0.vc2C.lerp(objS1.vc2C, fltT0)
	var vc2A1: Vector2 = objS0.vc2C.lerp(objS1.vc2C, fltT1)
	var vc2N0: Vector2 = objS0.vc2N.lerp(objS1.vc2N, fltT0).normalized()
	var vc2N1: Vector2 = objS0.vc2N.lerp(objS1.vc2N, fltT1).normalized()
	var fltY0: float = lerpf(objS0.fltTop, objS1.fltTop, fltT0) + Y_MARK
	var fltY1: float = lerpf(objS0.fltTop, objS1.fltTop, fltT1) + Y_MARK
	var fltH: float = fltWidth * 0.5
	objMarks.quad_out(_v3(vc2A0 + vc2N0 * (fltOffset + fltH), fltY0), _v3(vc2A0 + vc2N0 * (fltOffset - fltH), fltY0),
		_v3(vc2A1 + vc2N1 * (fltOffset - fltH), fltY1), _v3(vc2A1 + vc2N1 * (fltOffset + fltH), fltY1), Vector3.UP, colIn)


## The median barrier, the two parapets and (on some sections) a lamp.
static func _furniture(objS0: Section, objS1: Section, fltHalf: float, intK: int, objHigh: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	for fltOff: float in [0.0, fltHalf - FLT_PARAPET_THICK * 0.5, -(fltHalf - FLT_PARAPET_THICK * 0.5)]:
		var fltThick: float = FLT_MEDIAN_THICK if fltOff == 0.0 else FLT_PARAPET_THICK
		var fltH: float = FLT_MEDIAN_HEIGHT if fltOff == 0.0 else FLT_PARAPET_HEIGHT
		var vc2A: Vector2 = objS0.vc2C + objS0.vc2N * fltOff
		var vc2B: Vector2 = objS1.vc2C + objS1.vc2N * fltOff
		objHigh.wall(vc2A, vc2B, objS0.fltTop, objS1.fltTop, fltH, fltThick, COL_CONCRETE)
		objCol.wall(vc2A, vc2B, objS0.fltTop, objS1.fltTop, fltH, fltThick, COL_CONCRETE)
	if intK % INT_LAMP_EVERY == 0:
		var fltSide: float = 1.0 if int(floorf(float(intK) / float(INT_LAMP_EVERY))) % 2 == 0 else -1.0
		var vc2At: Vector2 = objS0.vc2C + objS0.vc2N * (fltSide * (fltHalf - 0.6))
		var fltY: float = objS0.fltTop + FLT_PARAPET_HEIGHT
		objHigh.box(_v3(vc2At, fltY + FLT_LAMP_HEIGHT * 0.5), Vector3(0.12, 0.0, 0.0), Vector3(0.0, FLT_LAMP_HEIGHT * 0.5, 0.0), Vector3(0.0, 0.0, 0.12), COL_POLE)
		# The lamp head leans in over the lanes, glowing.
		var vc2Head: Vector2 = vc2At - objS0.vc2N * (fltSide * 1.4)
		objHigh.box(_v3(vc2Head, fltY + FLT_LAMP_HEIGHT), Vector3(0.5, 0.0, 0.0), Vector3(0.0, 0.12, 0.0), Vector3(0.0, 0.0, 1.0), COL_LAMP)


## One pillar under the middle of the gap between two sections, if the deck stands clear of
## the ground there: a column with a crossbeam under the deck.
static func _pillar(objS0: Section, objS1: Section, fltHalf: float, objHigh: CityMeshBuilder) -> void:
	var vc2C: Vector2 = (objS0.vc2C + objS1.vc2C) * 0.5
	var vc2T: Vector2 = (objS0.vc2T + objS1.vc2T).normalized()
	var vc2N: Vector2 = Vector2(-vc2T.y, vc2T.x)
	var fltTop: float = (objS0.fltTop + objS1.fltTop) * 0.5
	var fltGround: float = (objS0.fltGround + objS1.fltGround) * 0.5
	var fltUnder: float = fltTop - CityHighways.FLT_DECK_THICKNESS
	var fltBase: float = fltGround - 1.0
	if objS0.bolWater or objS1.bolWater:
		fltBase = CityGen.objLayout.objRegion.resPreset.fltWaterLevel - 6.0
	if fltUnder - fltBase < 3.0:
		return
	var fltBeam: float = 1.6
	var fltColTop: float = fltUnder - fltBeam
	if fltColTop <= fltBase:
		return
	var vc3X: Vector3 = Vector3(vc2T.x, 0.0, vc2T.y) * 1.6
	var vc3Z: Vector3 = Vector3(vc2N.x, 0.0, vc2N.y) * 3.0
	objHigh.box(_v3(vc2C, (fltBase + fltColTop) * 0.5), vc3X, Vector3(0.0, (fltColTop - fltBase) * 0.5, 0.0), vc3Z, COL_CONCRETE)
	var vc3BeamZ: Vector3 = Vector3(vc2N.x, 0.0, vc2N.y) * (fltHalf * 0.75)
	objHigh.box(_v3(vc2C, fltUnder - fltBeam * 0.5), vc3X * 1.1, Vector3(0.0, fltBeam * 0.5, 0.0), vc3BeamZ, COL_CONCRETE_DARK)


## An on/off ramp beside the deck, on the left (fltSide 1) running down along the piece from
## its start to its end, or on the right (fltSide -1) running down the other way: a strip
## whose height falls from the deck's to the ground's, with walls and pillars.
static func _ramp(arrSections: Array[Section], fltHalf: float, fltSide: float, objRoads: CityMeshBuilder, objMarks: CityMeshBuilder,
		objHigh: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var intN: int = arrSections.size()
	var fltIn: float = fltHalf + FLT_RAMP_GAP
	var fltOut: float = fltIn + FLT_RAMP_WIDTH
	for intK: int in range(intN - 1):
		# Along the way down: from the high end to the low end.
		var intA: int = intK if fltSide > 0.0 else intN - 1 - intK
		var intB: int = intA + 1 if fltSide > 0.0 else intA - 1
		var objS0: Section = arrSections[intA]
		var objS1: Section = arrSections[intB]
		var fltT0: float = float(intK) / float(intN - 1)
		var fltT1: float = float(intK + 1) / float(intN - 1)
		var objHigh0: Section = arrSections[0] if fltSide > 0.0 else arrSections[intN - 1]
		var fltDrop: float = objHigh0.fltTop - objHigh0.fltGround
		var fltY0: float = lerpf(objHigh0.fltTop, objS1.fltGround + FLT_MIN_RAISE * 0.5, fltT0)
		var fltY1: float = lerpf(objHigh0.fltTop, objS1.fltGround + FLT_MIN_RAISE * 0.5, fltT1)
		if fltDrop < 0.5:
			fltY0 = objS0.fltTop
			fltY1 = objS1.fltTop
		var vc2I0: Vector2 = objS0.vc2C + objS0.vc2N * (fltSide * fltIn)
		var vc2O0: Vector2 = objS0.vc2C + objS0.vc2N * (fltSide * fltOut)
		var vc2I1: Vector2 = objS1.vc2C + objS1.vc2N * (fltSide * fltIn)
		var vc2O1: Vector2 = objS1.vc2C + objS1.vc2N * (fltSide * fltOut)
		var vc3I0: Vector3 = _v3(vc2I0, fltY0)
		var vc3O0: Vector3 = _v3(vc2O0, fltY0)
		var vc3I1: Vector3 = _v3(vc2I1, fltY1)
		var vc3O1: Vector3 = _v3(vc2O1, fltY1)
		objRoads.quad_out(vc3I0, vc3O0, vc3O1, vc3I1, Vector3.UP, COL_ASPHALT)
		objCol.quad_out(vc3I0, vc3O0, vc3O1, vc3I1, Vector3.UP, COL_ASPHALT)
		var fltBot0: float = minf(fltY0 - 1.0, objS0.fltGround - 0.4)
		var fltBot1: float = minf(fltY1 - 1.0, objS1.fltGround - 0.4)
		fltBot0 = fltY0 - 1.0 if fltY0 - objS0.fltGround > 2.0 else fltBot0
		fltBot1 = fltY1 - 1.0 if fltY1 - objS1.fltGround > 2.0 else fltBot1
		var vc3Out: Vector3 = _v3(objS0.vc2N * fltSide, 0.0)
		objHigh.quad_out(vc3O0, vc3O1, _v3(vc2O1, fltBot1), _v3(vc2O0, fltBot0), vc3Out, COL_CONCRETE)
		objHigh.quad_out(vc3I0, vc3I1, _v3(vc2I1, fltBot1), _v3(vc2I0, fltBot0), -vc3Out, COL_CONCRETE)
		objHigh.wall(vc2O0, vc2O1, fltY0, fltY1, FLT_PARAPET_HEIGHT, FLT_PARAPET_THICK, COL_CONCRETE)
		if intK % 2 == 1 and fltY0 - objS0.fltGround > 3.0:
			var vc2M: Vector2 = (vc2I0 + vc2O0 + vc2I1 + vc2O1) * 0.25
			var fltYM: float = (fltY0 + fltY1) * 0.5
			var fltGM: float = (objS0.fltGround + objS1.fltGround) * 0.5
			objHigh.box(_v3(vc2M, (fltYM - 1.0 + fltGM - 1.0) * 0.5), Vector3(1.0, 0.0, 0.0), Vector3(0.0, (fltYM - 1.0 - (fltGM - 1.0)) * 0.5, 0.0), Vector3(0.0, 0.0, 1.0), COL_CONCRETE)
