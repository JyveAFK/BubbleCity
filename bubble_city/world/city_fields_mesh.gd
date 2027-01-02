class_name CityFieldsMesh
extends RefCounted
## Draws the farmland (CityFields): the ground in each field's colour with its rows (blockout.gdshaderinc paints
## them), hedges, fences and stone walls with their gates, maize, solar panels, greenhouses, bales, and the telegraph
## poles, name signs and lamps along the country's roads. Its trees are CityFlora's.

const COL_FIELDS: Dictionary[int, Color] = {
	CityFields.Kind.PASTURE: Color(0.2, 0.3, 0.1, 0.05),
	CityFields.Kind.PLOUGHED: Color(0.2, 0.13, 0.08, 0.04),
	CityFields.Kind.STUBBLE: Color(0.42, 0.35, 0.18, 0.05),
	CityFields.Kind.WHEAT: Color(0.52, 0.4, 0.13, 0.05),
	CityFields.Kind.GREENS: Color(0.12, 0.27, 0.08, 0.05),
	CityFields.Kind.RAPE: Color(0.62, 0.56, 0.07, 0.06),
	CityFields.Kind.MAIZE: Color(0.17, 0.17, 0.07, 0.04),
	CityFields.Kind.ORCHARD: Color(0.18, 0.28, 0.1, 0.05),
	CityFields.Kind.SOLAR: Color(0.21, 0.27, 0.12, 0.05),
	CityFields.Kind.GLASS: Color(0.25, 0.24, 0.17, 0.04),
	CityFields.Kind.WOOD: Color(0.13, 0.19, 0.08, 0.04),
}
## How far apart the rows painted on the ground are, metres (over 8: only a tractor's thin tracks). None: no rows.
const FLT_ROWS: Dictionary[int, float] = {
	CityFields.Kind.PLOUGHED: 2.4,
	CityFields.Kind.STUBBLE: 5.0,
	CityFields.Kind.WHEAT: 14.0,
	CityFields.Kind.GREENS: 2.0,
	CityFields.Kind.RAPE: 14.0,
	CityFields.Kind.MAIZE: 4.5,
}
const COL_HEDGE: Color = Color(0.07, 0.15, 0.05, 0.03)
const COL_STONE: Color = Color(0.36, 0.35, 0.32, 0.02)
const COL_RAIL: Color = Color(0.3, 0.22, 0.14, 0.0)
const COL_MAIZE: Color = Color(0.16, 0.3, 0.07, 0.04)
const COL_PANEL: Color = Color(0.03, 0.05, 0.13, 0.05)
const COL_FRAME: Color = Color(0.45, 0.46, 0.48, 0.0)
const COL_GROW: Color = Color(0.72, 0.2, 0.95, 0.75)
const COL_POLE: Color = Color(0.2, 0.14, 0.09, 0.0)
const COL_LAMP: Color = Color(1.0, 0.72, 0.4, 2.6)
const COL_WIRE: Color = Color(0.03, 0.03, 0.035, 0.0)
const FLT_GATE: float = 4.4
const FLT_MAIZE_HIGH: float = 2.3
## Telegraph poles: every so many of a road's points, their height, and how far from its middle (further on a wider one), metres.
const INT_POLE_EVERY: int = 2
const FLT_POLE_HIGH: float = 7.5
const FLT_POLE_OUT: float = 5.9


## Ground of one band: in its fields' colours. pckPoly is convex.
static func ground(objFields: CityFields, pckPoly: PackedVector2Array, colBand: Color, objOut: CityMeshBuilder) -> void:
	var rctPoly: Rect2 = CityHighwayStreets.box(pckPoly)
	for objField: CityFields.Field in objFields.arrFields:
		if not objField.rctBox.intersects(rctPoly):
			continue
		var bolWhole: bool = true
		for vc2P: Vector2 in pckPoly:
			if not CityGeom.contains_convex(objField.pckPolygon, vc2P):
				bolWhole = false
				break
		var pckPart: PackedVector2Array = pckPoly if bolWhole else CityGeom.clip_convex(pckPoly, objField.pckPolygon)
		if pckPart.size() < 3:
			continue
		if objField.intKind == CityFields.Kind.NONE:
			objOut.flat(pckPart, 0.0, colBand, CityBlockout.VC2_UV_DRY)
		else:
			_field(objField, pckPart, objOut)
		if bolWhole:
			return


static func _field(objField: CityFields.Field, pckPart: PackedVector2Array, objOut: CityMeshBuilder) -> void:
	var fltShade: float = 0.86 + 0.28 * CitySettings.rand01([objField.intSeed, 11])
	var colField: Color = COL_FIELDS[objField.intKind]
	colField = Color(colField.r * fltShade, colField.g * fltShade, colField.b * fltShade, colField.a)
	var fltRows: float = FLT_ROWS.get(objField.intKind, 0.0)
	if fltRows <= 0.0:
		objOut.flat(pckPart, 0.0, colField, CityBlockout.VC2_UV_DRY)
		return
	var intFrom: int = objOut.pckVerts.size()
	objOut.flat(pckPart, 0.0, colField, Vector2(-2.0 - fltRows, 0.0))
	# How far across the rows each corner is: counted from the field's own corner, so the next district's match.
	var vc2Across: Vector2 = objField.vc2Rows.orthogonal()
	var vc2Zero: Vector2 = objField.pckPolygon[0]
	for intI: int in range(intFrom, objOut.pckVerts.size()):
		objOut.pckUvs[intI] = Vector2(-2.0 - fltRows, (Vector2(objOut.pckVerts[intI].x, objOut.pckVerts[intI].z) - vc2Zero).dot(vc2Across))


## Everything that stands in the fields and along the roads, but the trees and what can be knocked over (furnish).
static func build(objData: CityCellData, dicBuilders: Dictionary[String, CityMeshBuilder]) -> void:
	var objFields: CityFields = objData.objFields
	# What grows is as dull as the ground, and drawn with it.
	var objGround: CityMeshBuilder = dicBuilders["ground"]
	objGround.vc2PlainUv = CityBlockout.VC2_UV_DRY
	var objFar: CityMeshBuilder = dicBuilders["village"]
	var objNear: CityMeshBuilder = dicBuilders["details"]
	var objCol: CityMeshBuilder = dicBuilders["collision"]
	var intWasPart: int = objFar.intPart
	objFar.intPart = CityMeshBuilder.Part.PLAIN
	if objFields != null:
		for objBorder: CityFields.Border in objFields.arrBorders:
			_border(objFields, objBorder, objGround, objNear, objCol)
		for objField: CityFields.Field in objFields.arrFields:
			match objField.intKind:
				CityFields.Kind.MAIZE:
					_maize(objFields, objField, objGround)
				CityFields.Kind.SOLAR:
					_solar(objFields, objField, objFar, objCol)
				CityFields.Kind.GLASS:
					_glass(objFields, objField, objFar, objCol)
	_poles(objData, objFields, objNear, dicBuilders["cables"], objCol)
	objFar.intPart = intWasPart
	objGround.vc2PlainUv = Vector2.ZERO


# ---------------------------------------------------------------- hedges, fences and walls

## How many pieces a border is made of, and which of them has the gate (-1: none).
static func _pieces(objBorder: CityFields.Border) -> Vector2i:
	var intCount: int = maxi(roundi(objBorder.vc2A.distance_to(objBorder.vc2B) / CityFields.FLT_PIECE), 2)
	var intGate: int = -1
	if CitySettings.rand01([objBorder.intSeed, 2]) < 0.8 and intCount > 5:
		intGate = 2 + CitySettings.hash_ints([objBorder.intSeed, 3]) % (intCount - 4)
	return Vector2i(intCount, intGate)


## True if there is room for something long and narrow from P to Q.
static func _stands(objFields: CityFields, vc2P: Vector2, vc2Q: Vector2) -> bool:
	if not objFields.is_free((vc2P + vc2Q) * 0.5):
		return false
	var intSteps: int = maxi(ceili(vc2P.distance_to(vc2Q) / CityFields.FLT_ROOM), 1)
	for intI: int in range(intSteps + 1):
		if objFields.is_taken(vc2P.lerp(vc2Q, float(intI) / float(intSteps))):
			return false
	return true


static func _border(objFields: CityFields, objBorder: CityFields.Border, objGround: CityMeshBuilder, objNear: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var vc2iPieces: Vector2i = _pieces(objBorder)
	var intCount: int = vc2iPieces.x
	for intI: int in range(intCount):
		var vc2P: Vector2 = objBorder.vc2A.lerp(objBorder.vc2B, float(intI) / float(intCount))
		var vc2Q: Vector2 = objBorder.vc2A.lerp(objBorder.vc2B, float(intI + 1) / float(intCount))
		if not CityGeom.contains_convex(objFields.objData.pckPolygon, (vc2P + vc2Q) * 0.5) or not _stands(objFields, vc2P, vc2Q):
			continue
		if intI == vc2iPieces.y:
			# Its ends either side of the gate.
			var vc2Gap: Vector2 = (vc2Q - vc2P).normalized() * FLT_GATE * 0.5
			var vc2Mid: Vector2 = (vc2P + vc2Q) * 0.5
			_piece(objBorder, intI, vc2P, vc2Mid - vc2Gap, objGround, objNear, objCol)
			_piece(objBorder, intI + 1, vc2Mid + vc2Gap, vc2Q, objGround, objNear, objCol)
			for vc2Post: Vector2 in [vc2Mid - vc2Gap, vc2Mid + vc2Gap]:
				objNear.box_xf(Transform3D(Basis(), Vector3(vc2Post.x, 0.7, vc2Post.y)), Vector3(0.2, 1.5, 0.2), COL_RAIL)
		else:
			_piece(objBorder, intI, vc2P, vc2Q, objGround, objNear, objCol)


static func _piece(objBorder: CityFields.Border, intAt: int, vc2P: Vector2, vc2Q: Vector2, objGround: CityMeshBuilder, objNear: CityMeshBuilder,
		objCol: CityMeshBuilder) -> void:
	match objBorder.intKind:
		CityFields.Edge.HEDGE, CityFields.Edge.TREES:
			var fltTall: float = lerpf(1.4, 2.3, CitySettings.rand01([objBorder.intSeed, 4]))
			var fltShade: float = 0.8 + 0.4 * CitySettings.rand01([objBorder.intSeed, 5, intAt])
			_strip(objGround, objCol, vc2P, vc2Q, fltTall * (0.85 + 0.3 * CitySettings.rand01([objBorder.intSeed, 6, intAt])),
				fltTall * (0.85 + 0.3 * CitySettings.rand01([objBorder.intSeed, 6, intAt + 1])), 1.5, 0.8,
				Color(COL_HEDGE.r * fltShade, COL_HEDGE.g * fltShade, COL_HEDGE.b * fltShade, COL_HEDGE.a))
		CityFields.Edge.WALL:
			var fltShade: float = 0.85 + 0.25 * CitySettings.rand01([objBorder.intSeed, 5, intAt])
			_strip(objGround, objCol, vc2P, vc2Q, 1.15, 1.15, 0.6, 0.42, Color(COL_STONE.r * fltShade, COL_STONE.g * fltShade, COL_STONE.b * fltShade, COL_STONE.a))
		CityFields.Edge.FENCE:
			_fence(objNear, objCol, vc2P, vc2Q)


## A long solid heap from P to Q: its foot's and top's width and its height at both ends.
static func _strip(objOut: CityMeshBuilder, objCol: CityMeshBuilder, vc2P: Vector2, vc2Q: Vector2, fltHighP: float, fltHighQ: float, fltFoot: float,
		fltTop: float, colIn: Color) -> void:
	var vc2D: Vector2 = (vc2Q - vc2P).normalized()
	var vc2S: Vector2 = Vector2(vc2D.y, -vc2D.x)
	var arrFoot: Array[Vector3] = []
	var arrTop: Array[Vector3] = []
	for arrEnd: Array in [[vc2P, fltHighP, 1.0], [vc2Q, fltHighQ, 1.0], [vc2Q, fltHighQ, -1.0], [vc2P, fltHighP, -1.0]]:
		var vc2F: Vector2 = (arrEnd[0] as Vector2) + vc2S * (fltFoot * 0.5 * float(arrEnd[2]))
		var vc2T: Vector2 = (arrEnd[0] as Vector2) + vc2S * (fltTop * 0.5 * float(arrEnd[2]))
		arrFoot.append(Vector3(vc2F.x, -0.15, vc2F.y))
		arrTop.append(Vector3(vc2T.x, float(arrEnd[1]), vc2T.y))
	var colTop: Color = Color(colIn.r * 1.25, colIn.g * 1.25, colIn.b * 1.25, colIn.a)
	for objB: CityMeshBuilder in [objOut, objCol]:
		objB.quad_out(arrFoot[0], arrFoot[1], arrTop[1], arrTop[0], Vector3(vc2S.x, 0.3, vc2S.y), colIn)
		objB.quad_out(arrFoot[2], arrFoot[3], arrTop[3], arrTop[2], Vector3(-vc2S.x, 0.3, -vc2S.y), colIn)
		objB.quad_out(arrFoot[1], arrFoot[2], arrTop[2], arrTop[1], Vector3(vc2D.x, 0.0, vc2D.y), colIn)
		objB.quad_out(arrFoot[3], arrFoot[0], arrTop[0], arrTop[3], Vector3(-vc2D.x, 0.0, -vc2D.y), colIn)
		objB.quad_out(arrTop[0], arrTop[1], arrTop[2], arrTop[3], Vector3.UP, colTop)


## Posts and two rails.
static func _fence(objOut: CityMeshBuilder, objCol: CityMeshBuilder, vc2P: Vector2, vc2Q: Vector2) -> void:
	var fltLong: float = vc2P.distance_to(vc2Q)
	if fltLong < 0.5:
		return
	var vc2D: Vector2 = (vc2Q - vc2P) / fltLong
	var intPosts: int = maxi(roundi(fltLong / 3.7), 1)
	for intI: int in range(intPosts):
		var vc2At: Vector2 = vc2P.lerp(vc2Q, float(intI) / float(intPosts))
		var basAt: Basis = Basis(Vector3(vc2D.x, 0.0, vc2D.y), Vector3.UP, Vector3(-vc2D.y, 0.0, vc2D.x))
		objOut.box_xf(Transform3D(basAt, Vector3(vc2At.x, 0.55, vc2At.y)), Vector3(0.13, 1.3, 0.13), COL_RAIL)
	var vc3Side: Vector3 = Vector3(vc2D.y, 0.0, -vc2D.x)
	for fltUp: float in [0.5, 1.0]:
		var vc3A: Vector3 = Vector3(vc2P.x, fltUp, vc2P.y)
		var vc3B: Vector3 = Vector3(vc2Q.x, fltUp, vc2Q.y)
		for vc3Out: Vector3 in [vc3Side, -vc3Side]:
			var vc3Off: Vector3 = vc3Out * 0.07
			objOut.quad_out(vc3A + vc3Off, vc3B + vc3Off, vc3B + vc3Off + Vector3.UP * 0.13, vc3A + vc3Off + Vector3.UP * 0.13, vc3Out, COL_RAIL)
		# Its top, underside and ends.
		var vc3Half: Vector3 = vc3Side * 0.07
		var vc3Tall: Vector3 = Vector3.UP * 0.13
		objOut.quad_out(vc3A + vc3Half + vc3Tall, vc3B + vc3Half + vc3Tall, vc3B - vc3Half + vc3Tall, vc3A - vc3Half + vc3Tall, Vector3.UP, COL_RAIL)
		objOut.quad_out(vc3A + vc3Half, vc3B + vc3Half, vc3B - vc3Half, vc3A - vc3Half, Vector3.DOWN, COL_RAIL)
		for vc3End: Vector3 in [vc3A, vc3B]:
			objOut.quad_out(vc3End + vc3Half, vc3End - vc3Half, vc3End - vc3Half + vc3Tall, vc3End + vc3Half + vc3Tall, vc3End - (vc3A + vc3B) * 0.5, COL_RAIL)
	for vc3Out: Vector3 in [vc3Side, -vc3Side]:
		var vc3A: Vector3 = Vector3(vc2P.x, -0.1, vc2P.y) + vc3Out * 0.08
		var vc3B: Vector3 = Vector3(vc2Q.x, -0.1, vc2Q.y) + vc3Out * 0.08
		objCol.quad_out(vc3A, vc3B, vc3B + Vector3.UP * 1.25, vc3A + Vector3.UP * 1.25, vc3Out, Color.WHITE)


# ---------------------------------------------------------------- what stands in the fields

## The rows of a field, fltApart apart and fltIn from its edges, cut into stretches about fltLong long: [P, Q] of each
## whose middle is in this district and that has room. The same from every district.
static func rows(objFields: CityFields, objField: CityFields.Field, fltApart: float, fltIn: float, fltLong: float) -> Array[PackedVector2Array]:
	var arrOut: Array[PackedVector2Array] = []
	var pckInner: PackedVector2Array = CityGeom.inset_convex(objField.pckPolygon, fltIn)
	if pckInner.size() < 3:
		return arrOut
	var vc2D: Vector2 = objField.vc2Rows
	var vc2N: Vector2 = vc2D.orthogonal()
	var vc2Zero: Vector2 = objField.pckPolygon[0]
	var fltLow: float = INF
	var fltHigh: float = -INF
	for vc2P: Vector2 in pckInner:
		fltLow = minf(fltLow, (vc2P - vc2Zero).dot(vc2N))
		fltHigh = maxf(fltHigh, (vc2P - vc2Zero).dot(vc2N))
	for intRow: int in range(ceili(fltLow / fltApart), floori(fltHigh / fltApart) + 1):
		var vc2On: Vector2 = vc2Zero + vc2N * (float(intRow) * fltApart)
		var pckRow: PackedVector2Array = CityGeom.clip_segment_convex(vc2On - vc2D * 400.0, vc2On + vc2D * 400.0, pckInner)
		if pckRow.size() < 2:
			continue
		var intCount: int = maxi(roundi(pckRow[0].distance_to(pckRow[1]) / fltLong), 1)
		for intI: int in range(intCount):
			var vc2P: Vector2 = pckRow[0].lerp(pckRow[1], float(intI) / float(intCount))
			var vc2Q: Vector2 = pckRow[0].lerp(pckRow[1], float(intI + 1) / float(intCount))
			if CityGeom.contains_convex(objFields.objData.pckPolygon, (vc2P + vc2Q) * 0.5) and _stands(objFields, vc2P, vc2Q):
				arrOut.append(PackedVector2Array([vc2P, vc2Q]))
	return arrOut


static func _maize(objFields: CityFields, objField: CityFields.Field, objOut: CityMeshBuilder) -> void:
	var intI: int = 0
	for pckRow: PackedVector2Array in rows(objFields, objField, FLT_ROWS[CityFields.Kind.MAIZE], 5.0, 13.0):
		intI += 1
		var fltShade: float = 0.8 + 0.4 * CitySettings.rand01([objField.intSeed, 21, intI])
		var colRow: Color = Color(COL_MAIZE.r * fltShade, COL_MAIZE.g * fltShade, COL_MAIZE.b * fltShade, COL_MAIZE.a)
		var vc2S: Vector2 = objField.vc2Rows.orthogonal()
		var fltHigh: float = FLT_MAIZE_HIGH * (0.9 + 0.2 * CitySettings.rand01([objField.intSeed, 22, intI]))
		var vc3P: Vector3 = Vector3(pckRow[0].x, 0.0, pckRow[0].y)
		var vc3Q: Vector3 = Vector3(pckRow[1].x, 0.0, pckRow[1].y)
		for fltSide: float in [1.0, -1.0]:
			var vc3S: Vector3 = Vector3(vc2S.x, 0.0, vc2S.y) * fltSide
			objOut.quad_out(vc3P + vc3S * 1.0, vc3Q + vc3S * 1.0, vc3Q + vc3S * 0.55 + Vector3.UP * fltHigh, vc3P + vc3S * 0.55 + Vector3.UP * fltHigh, vc3S, colRow)
		var vc3W: Vector3 = Vector3(vc2S.x, 0.0, vc2S.y) * 0.55
		var vc3Up: Vector3 = Vector3.UP * fltHigh
		var vc3Foot: Vector3 = Vector3(vc2S.x, 0.0, vc2S.y)
		var vc3Along: Vector3 = (vc3Q - vc3P).normalized()
		objOut.quad_out(vc3P + vc3Foot, vc3P - vc3Foot, vc3P - vc3W + vc3Up, vc3P + vc3W + vc3Up, -vc3Along, colRow)
		objOut.quad_out(vc3Q + vc3Foot, vc3Q - vc3Foot, vc3Q - vc3W + vc3Up, vc3Q + vc3W + vc3Up, vc3Along, colRow)
		objOut.quad_out(vc3P + vc3W + vc3Up, vc3Q + vc3W + vc3Up, vc3Q - vc3W + vc3Up, vc3P - vc3W + vc3Up, Vector3.UP, colRow * Color(1.5, 1.4, 1.2, 1.0))


## Solar panels, tilted to the south (+z).
static func _solar(objFields: CityFields, objField: CityFields.Field, objOut: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	for pckRow: PackedVector2Array in rows(objFields, objField, 8.5, 9.0, 11.0):
		var vc2D: Vector2 = pckRow[1] - pckRow[0]
		var vc2Mid: Vector2 = (pckRow[0] + pckRow[1]) * 0.5
		var vc2S: Vector2 = vc2D.normalized().orthogonal()
		if vc2S.y < 0.0:
			vc2S = -vc2S
		var vc3X: Vector3 = Vector3(vc2S.y, 0.0, -vc2S.x)
		var basAt: Basis = Basis(vc3X, Vector3.UP, vc3X.cross(Vector3.UP)) * Basis(Vector3.RIGHT, 0.5)
		var fltLong: float = vc2D.length() - 0.8
		for objB: CityMeshBuilder in [objOut, objCol]:
			objB.set_pad_at(vc2Mid)
			objB.box_xf(Transform3D(basAt, Vector3(vc2Mid.x, 1.55, vc2Mid.y)), Vector3(fltLong, 0.09, 3.4), COL_PANEL)
			objB.clear_pad()
		objOut.set_pad_at(vc2Mid)
		# Frames between the panels, and the legs.
		for intI: int in range(4):
			var fltX: float = (float(intI) / 3.0 - 0.5) * (fltLong - 0.1)
			objOut.box_xf(Transform3D(basAt, Vector3(vc2Mid.x, 1.55, vc2Mid.y) + vc3X * fltX), Vector3(0.09, 0.12, 3.44), COL_FRAME)
		for fltX: float in [-0.35, 0.35]:
			objOut.box_xf(Transform3D(Basis(), Vector3(vc2Mid.x, 0.4, vc2Mid.y) + vc3X * (fltX * fltLong)), Vector3(0.12, 2.2, 0.12), COL_FRAME)
		objOut.clear_pad()


## Long greenhouses, lit violet inside.
static func _glass(objFields: CityFields, objField: CityFields.Field, objOut: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	for pckRow: PackedVector2Array in rows(objFields, objField, 15.0, 14.0, 44.0):
		var vc2D: Vector2 = (pckRow[1] - pckRow[0]).normalized()
		var vc2Mid: Vector2 = (pckRow[0] + pckRow[1]) * 0.5
		var fltLong: float = pckRow[0].distance_to(pckRow[1]) - 5.0
		if fltLong < 12.0:
			continue
		var fltLow: float = INF
		var fltHigh: float = -INF
		for vc2P: Vector2 in [pckRow[0], vc2Mid, pckRow[1]]:
			fltLow = minf(fltLow, objOut.ground_at(vc2P.x, vc2P.y))
			fltHigh = maxf(fltHigh, objOut.ground_at(vc2P.x, vc2P.y))
		if fltHigh - fltLow > 1.6:
			continue
		var xfAt: Transform3D = Transform3D(Basis(Vector3(vc2D.x, 0.0, vc2D.y), Vector3.UP, Vector3(-vc2D.y, 0.0, vc2D.x)), Vector3(vc2Mid.x, 0.0, vc2Mid.y))
		var fltUp: float = 2.6 + fltHigh - fltLow
		for objB: CityMeshBuilder in [objOut, objCol]:
			objB.set_pad(PackedVector2Array([pckRow[0], vc2Mid + vc2D.orthogonal(), pckRow[1]]))
			objB.box_xf(xfAt * Transform3D(Basis(), Vector3(0.0, fltUp * 0.5, 0.0)), Vector3(fltLong, fltUp, 9.0), COL_GROW)
			for fltSide: float in [1.0, -1.0]:
				var vc3A: Vector3 = xfAt * Vector3(-fltLong * 0.5, fltUp, 4.5 * fltSide)
				var vc3B: Vector3 = xfAt * Vector3(fltLong * 0.5, fltUp, 4.5 * fltSide)
				objB.quad_out(vc3A, vc3B, xfAt * Vector3(fltLong * 0.5, fltUp + 1.9, 0.0), xfAt * Vector3(-fltLong * 0.5, fltUp + 1.9, 0.0),
					xfAt.basis * Vector3(0.0, 1.0, 0.42 * fltSide), COL_GROW)
				objB.tri_out(xfAt * Vector3(fltLong * 0.5 * fltSide, fltUp, 4.5), xfAt * Vector3(fltLong * 0.5 * fltSide, fltUp, -4.5),
					xfAt * Vector3(fltLong * 0.5 * fltSide, fltUp + 1.9, 0.0), xfAt.basis * Vector3(fltSide, 0.0, 0.0), COL_GROW)
			objB.clear_pad()
		# The ribs, dark against the light.
		objOut.set_pad(PackedVector2Array([pckRow[0], vc2Mid + vc2D.orthogonal(), pckRow[1]]))
		var intRibs: int = maxi(roundi(fltLong / 4.0), 2)
		for intI: int in range(intRibs + 1):
			var fltX: float = (float(intI) / float(intRibs) - 0.5) * fltLong
			for fltSide: float in [1.0, -1.0]:
				objOut.box_xf(xfAt * Transform3D(Basis(), Vector3(fltX, fltUp * 0.5, 4.52 * fltSide)), Vector3(0.14, fltUp, 0.1), COL_FRAME)
				objOut.box_xf(xfAt * Transform3D(Basis(Vector3.RIGHT, 0.399 * fltSide), Vector3(fltX, fltUp + 0.98, 2.25 * fltSide)), Vector3(0.14, 0.1, 4.9), COL_FRAME)
		objOut.box_xf(xfAt * Transform3D(Basis(), Vector3(0.0, fltUp, 0.0)), Vector3(fltLong + 0.1, 0.12, 9.12), COL_FRAME)
		objOut.clear_pad()


# ---------------------------------------------------------------- along the roads

## Telegraph poles down one side of each road between villages, with their wires.
static func _poles(objData: CityCellData, objFields: CityFields, objOut: CityMeshBuilder, objWires: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	for objWay: CityCountryRoads.Way in objData.arrWays:
		if objWay.bolTrack or CitySettings.rand01([objWay.intId, 31]) > 0.75:
			continue
		var fltSide: float = 1.0 if CitySettings.rand01([objWay.intId, 32]) < 0.5 else -1.0
		var vc2Base: Vector2 = Vector2(objWay.fltBaseX - objData.fltOriginX, objWay.fltBaseZ - objData.fltOriginZ)
		# The poles near, in order: where, and whether it stands.
		var vc2Last: Vector2 = Vector2.INF
		for intI: int in range(4, objWay.pckLine.size() - 4, INT_POLE_EVERY):
			var vc2D: Vector2 = (objWay.pckLine[intI + 1] - objWay.pckLine[intI - 1]).normalized()
			var vc2At: Vector2 = objWay.pckLine[intI] + vc2Base + vc2D.orthogonal() * ((FLT_POLE_OUT + (objWay.pckWide[intI] - CityCountryRoads.FLT_WIDTH) * 0.5) * fltSide)
			if not CityHighwayStreets.box(objData.pckPolygon).grow(55.0).has_point(vc2At) or (objFields != null and not objFields.is_free(vc2At)):
				vc2Last = Vector2.INF
				continue
			if CityGeom.contains_convex(objData.pckPolygon, vc2At):
				_pole(objOut, objCol, vc2At, vc2D)
				# Its wires back to the one before.
				if vc2Last != Vector2.INF:
					_wires(objWires, vc2Last, vc2At)
			vc2Last = vc2At


static func _pole(objOut: CityMeshBuilder, objCol: CityMeshBuilder, vc2At: Vector2, vc2D: Vector2) -> void:
	var basAt: Basis = Basis(Vector3(vc2D.x, 0.0, vc2D.y), Vector3.UP, Vector3(-vc2D.y, 0.0, vc2D.x))
	var vc3At: Vector3 = Vector3(vc2At.x, 0.0, vc2At.y)
	for objB: CityMeshBuilder in [objOut, objCol]:
		objB.set_pad_at(vc2At)
		objB.box_xf(Transform3D(basAt, vc3At + Vector3.UP * (FLT_POLE_HIGH * 0.5 - 0.2)), Vector3(0.24, FLT_POLE_HIGH + 0.4, 0.24), COL_POLE)
		objB.clear_pad()
	objOut.set_pad_at(vc2At)
	for fltUp: float in [FLT_POLE_HIGH - 0.35, FLT_POLE_HIGH - 1.1]:
		objOut.box_xf(Transform3D(basAt, vc3At + Vector3.UP * fltUp), Vector3(0.12, 0.12, 1.8), COL_POLE)
	objOut.clear_pad()


static func _wires(objOut: CityMeshBuilder, vc2A: Vector2, vc2B: Vector2) -> void:
	var vc2S: Vector2 = (vc2B - vc2A).normalized().orthogonal()
	for fltOut: float in [-0.8, 0.8]:
		var vc3A: Vector3 = Vector3(vc2A.x + vc2S.x * fltOut, FLT_POLE_HIGH - 0.28 + objOut.ground_at(vc2A.x, vc2A.y), vc2A.y + vc2S.y * fltOut)
		var vc3B: Vector3 = Vector3(vc2B.x + vc2S.x * fltOut, FLT_POLE_HIGH - 0.28 + objOut.ground_at(vc2B.x, vc2B.y), vc2B.y + vc2S.y * fltOut)
		objOut.fltPad = 0.0
		var vc3From: Vector3 = vc3A
		for intI: int in range(1, 5):
			var fltT: float = float(intI) / 4.0
			var vc3To: Vector3 = vc3A.lerp(vc3B, fltT) - Vector3.UP * (3.2 * fltT * (1.0 - fltT))
			objOut.tube(vc3From, vc3To, 0.025, 0.025, 3, COL_WIRE, false)
			vc3From = vc3To
		objOut.clear_pad()


## A village's street lamps, and a sign with its name where its main lane begins, from both ends.
static func villages(objData: CityCellData, objOut: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var rctCell: Rect2 = CityHighwayStreets.box(objData.pckPolygon)
	var objCountry: CityCountry = CityGen.objLayout.objCountry
	if CityGen.objLayout.objRegion.resPreset.fltVillageSpacing <= 0.0:
		return
	for objVillage: CityCountryRoads.Stop in objCountry.objRoads.villages_near(objData.fltOriginX + rctCell.position.x - 500.0,
			objData.fltOriginZ + rctCell.position.y - 500.0, objData.fltOriginX + rctCell.end.x + 500.0, objData.fltOriginZ + rctCell.end.y + 500.0):
		var vc2Mid: Vector2 = Vector2(objVillage.fltX - objData.fltOriginX, objVillage.fltZ - objData.fltOriginZ)
		for intArm: int in range(objVillage.arrExits.size()):
			var vc2D: Vector2 = objVillage.arrExits[intArm][1]
			var vc2N: Vector2 = vc2D.orthogonal()
			var fltLong: float = (objVillage.arrExits[intArm][0] as Vector2).length()
			var fltAt: float = 12.0
			var fltSide: float = 1.0
			while fltAt < (fltLong / CityVillages.FLT_REACH if intArm < 2 else fltLong):
				_lamp(objData, objOut, objCol, vc2Mid + vc2D * fltAt + vc2N * (4.4 * fltSide), -vc2N * fltSide)
				fltAt += 38.0
				fltSide = -fltSide
			if intArm < 2:
				_name_sign(objData, objOut, objCol, CityCountry.village_name(CityGen.objLayout, objVillage.fltX, objVillage.fltZ),
					vc2Mid + vc2D * (fltLong - 6.0) + vc2N * (5.6 if objData.bolDriveOnLeft else -5.6), vc2D)


## A lamp on a wooden post, leaning out over the lane.
static func _lamp(objData: CityCellData, objOut: CityMeshBuilder, objCol: CityMeshBuilder, vc2At: Vector2, vc2Out: Vector2) -> void:
	if not _dry_here(objData, vc2At):
		return
	var basAt: Basis = Basis(Vector3(vc2Out.x, 0.0, vc2Out.y), Vector3.UP, Vector3(-vc2Out.y, 0.0, vc2Out.x))
	var vc3At: Vector3 = Vector3(vc2At.x, 0.0, vc2At.y)
	for objB: CityMeshBuilder in [objOut, objCol]:
		objB.set_pad_at(vc2At)
		objB.box_xf(Transform3D(basAt, vc3At + Vector3.UP * 2.3), Vector3(0.16, 5.0, 0.16), COL_POLE)
		objB.clear_pad()
	objOut.set_pad_at(vc2At)
	objOut.box_xf(Transform3D(basAt, vc3At + basAt * Vector3(0.6, 4.7, 0.0)), Vector3(1.3, 0.08, 0.08), COL_POLE)
	objOut.box_xf(Transform3D(basAt, vc3At + basAt * Vector3(1.15, 4.6, 0.0)), Vector3(0.5, 0.12, 0.26), COL_LAMP)
	objOut.clear_pad()


static func _name_sign(objData: CityCellData, objOut: CityMeshBuilder, objCol: CityMeshBuilder, strName: String, vc2At: Vector2, vc2Front: Vector2) -> void:
	if not _dry_here(objData, vc2At):
		return
	var objFace: CityMeshBuilder = CityMeshBuilder.new()
	var strText: String = SignFace.plain(strName)
	var fltWide: float = 0.42 * float(strText.length()) + 0.7
	SignFace.plate(objFace, SignFace.rect(Vector2(0.0, 1.75), Vector2(fltWide, 0.85)), 0.06, StreetModels.COL_SIGN_WHITE, StreetModels.COL_SIGN_BLACK, -0.06)
	SignFace.text(objFace, strText, Vector2(0.0, 1.75), 0.42, -0.07, StreetModels.COL_SIGN_BLACK)
	for fltX: float in [-fltWide * 0.36, fltWide * 0.36]:
		objFace.box_xf(Transform3D(Basis(), Vector3(fltX, 1.0, 0.03)), Vector3(0.09, 2.3, 0.09), StreetModels.COL_POLE)
	var xfAt: Transform3D = Transform3D(Basis(Vector3(-vc2Front.y, 0.0, vc2Front.x), Vector3.UP, Vector3(-vc2Front.x, 0.0, -vc2Front.y)), Vector3(vc2At.x, 0.0, vc2At.y))
	objOut.set_pad_at(vc2At)
	for intI: int in range(0, objFace.pckVerts.size(), 3):
		objOut.tri_out(xfAt * objFace.pckVerts[intI], xfAt * objFace.pckVerts[intI + 1], xfAt * objFace.pckVerts[intI + 2], xfAt.basis * objFace.pckNormals[intI],
			objFace.pckColours[intI])
	objOut.clear_pad()
	objCol.set_pad_at(vc2At)
	objCol.box_xf(Transform3D(xfAt.basis, xfAt.origin + Vector3.UP * 1.1), Vector3(fltWide * 0.8, 2.2, 0.12), Color.WHITE)
	objCol.clear_pad()


static func _dry_here(objData: CityCellData, vc2At: Vector2) -> bool:
	return CityGeom.contains_convex(objData.pckPolygon, vc2At) and not CityGen.objLayout.objRegion.is_water(objData.fltOriginX + vc2At.x, objData.fltOriginZ + vc2At.y)


# ---------------------------------------------------------------- what can be knocked over

## Field gates, bales, scarecrows, troughs, tractors and mailboxes (StreetKinds).
static func furnish(objPlot: StreetPlot) -> void:
	var objData: CityCellData = objPlot.objData
	var objFields: CityFields = objData.objFields
	if objFields == null:
		return
	for objBorder: CityFields.Border in objFields.arrBorders:
		var vc2iPieces: Vector2i = _pieces(objBorder)
		if vc2iPieces.y < 0 or CitySettings.rand01([objBorder.intSeed, 41]) > 0.6:
			continue
		var vc2P: Vector2 = objBorder.vc2A.lerp(objBorder.vc2B, float(vc2iPieces.y) / float(vc2iPieces.x))
		var vc2Q: Vector2 = objBorder.vc2A.lerp(objBorder.vc2B, float(vc2iPieces.y + 1) / float(vc2iPieces.x))
		if CityGeom.contains_convex(objData.pckPolygon, (vc2P + vc2Q) * 0.5) and _stands(objFields, vc2P, vc2Q):
			objPlot.put(StreetKinds.FIELD_GATE, (vc2P + vc2Q) * 0.5, 0.0, (vc2Q - vc2P).normalized().orthogonal())
	for objField: CityFields.Field in objFields.arrFields:
		match objField.intKind:
			CityFields.Kind.STUBBLE:
				_scatter(objPlot, objField, StreetKinds.HAY_BALE, 16, 1.0)
				_scatter(objPlot, objField, StreetKinds.TRACTOR, 1, 0.3)
			CityFields.Kind.PLOUGHED:
				_scatter(objPlot, objField, StreetKinds.TRACTOR, 1, 0.4)
			CityFields.Kind.GREENS, CityFields.Kind.WHEAT:
				_scatter(objPlot, objField, StreetKinds.SCARECROW, 1, 0.5)
			CityFields.Kind.PASTURE:
				_scatter(objPlot, objField, StreetKinds.TROUGH, 1, 0.5)
				_scatter(objPlot, objField, StreetKinds.HAY_BALE, 2, 0.25)
	for objWay: CityCountryRoads.Way in objData.arrWays:
		if not objWay.bolTrack or objWay.bolToFarm:
			continue
		# By the road, where the track leaves it.
		var intLast: int = objWay.pckLine.size() - 1
		var vc2D: Vector2 = (objWay.pckLine[intLast] - objWay.pckLine[intLast - 1]).normalized()
		var vc2At: Vector2 = objWay.pckLine[intLast] - vc2D * 2.6 + vc2D.orthogonal() * 2.9 + Vector2(objWay.fltBaseX - objData.fltOriginX, objWay.fltBaseZ - objData.fltOriginZ)
		var bolRoom: bool = _dry_here(objData, vc2At)
		for objOther: CityCountryRoads.Way in objData.arrWays:
			bolRoom = bolRoom and (objOther.bolTrack or objOther.nearest(objData.fltOriginX + vc2At.x, objData.fltOriginZ + vc2At.y).z
					> objOther.width_near(objData.fltOriginX + vc2At.x, objData.fltOriginZ + vc2At.y) * 0.5 + 1.0)
		if bolRoom:
			objPlot.put(StreetKinds.MAILBOX, vc2At, 0.0, vc2D)


## Up to intCount of a thing over a field, each with this chance.
static func _scatter(objPlot: StreetPlot, objField: CityFields.Field, strKind: String, intCount: int, fltChance: float) -> void:
	var intKind: int = strKind.hash()
	for intI: int in range(intCount):
		if CitySettings.rand01([objField.intSeed, intKind, intI, 1]) > fltChance:
			continue
		var vc2P: Vector2 = objField.pckPolygon[0].lerp(objField.pckPolygon[1], lerpf(0.1, 0.9, CitySettings.rand01([objField.intSeed, intKind, intI, 2])))
		var vc2Q: Vector2 = objField.pckPolygon[3].lerp(objField.pckPolygon[2], lerpf(0.1, 0.9, CitySettings.rand01([objField.intSeed, intKind, intI, 2])))
		var vc2At: Vector2 = vc2P.lerp(vc2Q, lerpf(0.1, 0.9, CitySettings.rand01([objField.intSeed, intKind, intI, 3])))
		if CityGeom.contains_convex(objPlot.objData.pckPolygon, vc2At) and objPlot.objData.objFields.is_free(vc2At):
			var vc2Front: Vector2 = Vector2.RIGHT.rotated(CitySettings.rand01([objField.intSeed, intKind, intI, 4]) * TAU)
			objPlot.put(strKind, vc2At, 0.0, objField.vc2Rows if strKind == StreetKinds.TRACTOR else vc2Front)


# ---------------------------------------------------------------- trees (CityFlora plants them)

## Where the fields' own trees stand: orchards in rows, and along some hedges.
static func tree_spots(objFields: CityFields) -> Array[Vector2]:
	var arrOut: Array[Vector2] = []
	for objField: CityFields.Field in objFields.arrFields:
		if objField.intKind == CityFields.Kind.ORCHARD:
			for pckRow: PackedVector2Array in rows(objFields, objField, 10.0, 8.0, 9.0):
				arrOut.append((pckRow[0] + pckRow[1]) * 0.5)
	for objBorder: CityFields.Border in objFields.arrBorders:
		if objBorder.intKind != CityFields.Edge.TREES:
			continue
		var vc2iPieces: Vector2i = _pieces(objBorder)
		for intI: int in range(vc2iPieces.x):
			if intI == vc2iPieces.y or CitySettings.rand01([objBorder.intSeed, 51, intI]) > 0.55:
				continue
			var vc2At: Vector2 = objBorder.vc2A.lerp(objBorder.vc2B, (float(intI) + 0.5) / float(vc2iPieces.x))
			if CityGeom.contains_convex(objFields.objData.pckPolygon, vc2At) and objFields.is_free(vc2At):
				arrOut.append(vc2At)
	return arrOut
