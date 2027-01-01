class_name Shapes
extends RefCounted
## What vehicles, craft and blimps made in code are built from: boxes, bars, tubes and flat faces added to a SurfaceTool, with the
## vertex colours and the part numbers (UV.x) that traffic.gdshader reads to paint them, light their lamps and turn their blades.
##
## Shared by the city and the vehicles, so that neither needs the other. KitParts, KitBodies, KitFlyer and TrafficModels extend it.

enum Part { FIXED, PAINT, HEADLIGHT, TAIL, LEFT, RIGHT, BLUE, RED, UNDERGLOW, POOL, INSIDE, BLIND, STRIPE_A, STRIPE_B, STRIPE_C, SPIN, SPIN_SIDE }
const COL_TYRE: Color = Color(0.03, 0.03, 0.035)
const COL_GLASS: Color = Color(0.05, 0.08, 0.11)
const COL_TRIM: Color = Color(0.09, 0.09, 0.1)
const COL_CARGO: Color = Color(0.5, 0.51, 0.53)
const COL_SKIN: Color = Color(0.1, 0.1, 0.12)
const COL_HEADLIGHT: Color = Color(1.0, 0.95, 0.82)
const COL_TAIL: Color = Color(1.0, 0.07, 0.04)
const COL_AMBER: Color = Color(1.0, 0.5, 0.05)
## Lit windows, and a bus's number and where it goes.
const COL_INSIDE: Color = Color(0.72, 0.8, 0.78)
const COL_BLIND: Color = Color(1.0, 0.55, 0.08)
const COL_BLUE: Color = Color(0.08, 0.25, 1.0)
const COL_RIM: Color = Color(0.5, 0.52, 0.55)
const COL_GLOW: Color = Color(0.2, 0.85, 1.0)
## The second colour of the futuristic ones (KitCyber): a recipe can change it.
const COL_ACCENT: Color = Color(0.82, 0.36, 0.06)
const COL_FIRE: Color = Color(1.0, 0.45, 0.1)
const COL_WHITE: Color = Color(0.95, 0.97, 1.0)
const COL_CARGO_B: Color = Color(0.16, 0.3, 0.42)
const COL_CARGO_C: Color = Color(0.42, 0.16, 0.11)
const INT_ROUND: int = 10
## How close a point's colour is to COL_TRIM or COL_ACCENT to count as trim or the second colour: a mesh keeps colours in 256 steps.
const FLT_SAME: float = 0.012


static func _box(objTool: SurfaceTool, vc3At: Vector3, vc3Size: Vector3, colIn: Color, intPart: int) -> void:
	var vc3H: Vector3 = vc3Size * 0.5
	for vc3N: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var vc3U: Vector3 = Vector3(vc3N.y, vc3N.z, vc3N.x)
		var vc3V: Vector3 = vc3N.cross(vc3U)
		_quad(objTool, vc3At + (vc3N - vc3U - vc3V) * vc3H, vc3At + (vc3N - vc3U + vc3V) * vc3H,
			vc3At + (vc3N + vc3U + vc3V) * vc3H, vc3At + (vc3N + vc3U - vc3V) * vc3H, colIn, intPart)


static func _quad(objTool: SurfaceTool, vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3D: Vector3, colIn: Color, intPart: int) -> void:
	for vc3P: Vector3 in [vc3A, vc3B, vc3C, vc3A, vc3C, vc3D]:
		objTool.set_color(colIn)
		objTool.set_uv(Vector2(float(intPart), 0.0))
		objTool.add_vertex(vc3P)


static func box(objTool: SurfaceTool, vc3At: Vector3, vc3Size: Vector3, colIn: Color, intPart: int = Part.FIXED) -> void:
	objTool.set_uv2(Vector2.ZERO)
	_box(objTool, vc3At, vc3Size, colIn, intPart)


static func turned_box(objTool: SurfaceTool, trnAt: Transform3D, vc3At: Vector3, vc3Size: Vector3, colIn: Color, intPart: int = Part.FIXED) -> void:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	var arrBox: Array = mshBox.get_mesh_arrays()
	objTool.set_uv(Vector2(float(intPart), 0.0))
	objTool.set_uv2(Vector2.ZERO)
	objTool.set_color(colIn)
	for intI: int in arrBox[Mesh.ARRAY_INDEX] as PackedInt32Array:
		objTool.add_vertex(trnAt * (vc3At + (arrBox[Mesh.ARRAY_VERTEX] as PackedVector3Array)[intI]))


## A square bar between two points.
static func bar(objTool: SurfaceTool, vc3A: Vector3, vc3B: Vector3, fltThick: float, colIn: Color, intPart: int = Part.FIXED) -> void:
	var vc3Way: Vector3 = (vc3B - vc3A).normalized()
	var basAlong: Basis = Basis.looking_at(vc3Way, Vector3.RIGHT if absf(vc3Way.y) > 0.99 else Vector3.UP)
	turned_box(objTool, Transform3D(basAlong, (vc3A + vc3B) * 0.5), Vector3.ZERO, Vector3(fltThick, fltThick, vc3A.distance_to(vc3B)), colIn, intPart)


## A round thing along z, closed at both ends, from one radius in front to another behind.
static func tube(objTool: SurfaceTool, vc3At: Vector3, fltFront: float, fltBack: float, fltLong: float, colIn: Color, intPart: int = Part.FIXED) -> void:
	var intSides: int = 8 if maxf(fltFront, fltBack) < 0.12 else 12
	objTool.set_uv2(Vector2.ZERO)
	for intK: int in range(intSides):
		var arrWay: Array[Vector3] = []
		for intEnd: int in [intK, intK + 1]:
			var fltTurn: float = TAU * (float(intEnd) + 0.5) / float(intSides)
			arrWay.append(Vector3(cos(fltTurn), sin(fltTurn), 0.0))
		var vc3A: Vector3 = vc3At + Vector3(0.0, 0.0, -fltLong * 0.5)
		var vc3B: Vector3 = vc3At + Vector3(0.0, 0.0, fltLong * 0.5)
		var vc3Out: Vector3 = arrWay[0] + arrWay[1]
		flat(objTool, [vc3A + arrWay[0] * fltFront, vc3A + arrWay[1] * fltFront, vc3B + arrWay[1] * fltBack], vc3Out, colIn, intPart)
		flat(objTool, [vc3A + arrWay[0] * fltFront, vc3B + arrWay[1] * fltBack, vc3B + arrWay[0] * fltBack], vc3Out, colIn, intPart)
		flat(objTool, [vc3A, vc3A + arrWay[0] * fltFront, vc3A + arrWay[1] * fltFront], Vector3.FORWARD, colIn, intPart)
		flat(objTool, [vc3B, vc3B + arrWay[0] * fltBack, vc3B + arrWay[1] * fltBack], Vector3.BACK, colIn, intPart)


## A flat round thing facing out to one side.
static func disc(objTool: SurfaceTool, vc3At: Vector3, fltR: float, fltSide: float, colIn: Color) -> void:
	var arrRound: Array[Vector3] = []
	for intK: int in range(INT_ROUND):
		var fltTurn: float = TAU * (float(intK) + 0.5) / float(INT_ROUND)
		arrRound.append(vc3At + Vector3(0.0, sin(fltTurn), cos(fltTurn)) * fltR)
	fan(objTool, arrRound, fltSide, colIn)


static func fan(objTool: SurfaceTool, arrRound: Array[Vector3], fltSide: float, colIn: Color) -> void:
	objTool.set_uv2(Vector2.ZERO)
	for intK: int in range(1, arrRound.size() - 1):
		flat(objTool, [arrRound[0], arrRound[intK], arrRound[intK + 1]], Vector3(fltSide, 0.0, 0.0), colIn)


static func flat(objTool: SurfaceTool, arrThree: Array[Vector3], vc3Out: Vector3, colIn: Color, intPart: int = Part.FIXED) -> void:
	if (arrThree[1] - arrThree[0]).cross(arrThree[2] - arrThree[0]).dot(vc3Out) > 0.0:
		arrThree.reverse()
	for vc3P: Vector3 in arrThree:
		objTool.set_color(colIn)
		objTool.set_uv(Vector2(float(intPart), 0.0))
		objTool.add_vertex(vc3P)


# ---------------------------------------------------------------- with a letter for each colour

## p the paint, a the second colour, t the dark trim, g glass, m bare metal, r rubber, l a light that is always on, f fire, h a headlight,
## w white, b and c the two colours of containers.
static func letter_colour(strCode: String) -> Color:
	match strCode:
		"p":
			return Color.WHITE
		"a":
			return COL_ACCENT
		"g":
			return COL_GLASS
		"m":
			return COL_RIM
		"r":
			return COL_TYRE
		"l":
			return COL_GLOW
		"f":
			return COL_FIRE
		"h":
			return COL_HEADLIGHT
		"w":
			return COL_WHITE
		"b":
			return COL_CARGO_B
		"c":
			return COL_CARGO_C
	return COL_TRIM


static func letter_part(strCode: String) -> int:
	return Part.PAINT if strCode == "p" else Part.INSIDE if strCode == "l" or strCode == "f" else Part.HEADLIGHT if strCode == "h" else Part.FIXED


## Something round along the z axis of trnAt: arrProfile is [how far back, radius, colour from here on], from the middle of its front out, back along
## its side and in to the middle of its back. Running forward again makes the inside of a tube.
static func lathe(objTool: SurfaceTool, trnAt: Transform3D, arrProfile: Array, intSides: int) -> void:
	var strNow: String = "p"
	for intI: int in range(arrProfile.size() - 1):
		var arrA: Array = arrProfile[intI]
		var arrB: Array = arrProfile[intI + 1]
		if arrA.size() > 2:
			strNow = arrA[2]
		var vc2Out: Vector2 = Vector2(float(arrA[1]) - float(arrB[1]), float(arrB[0]) - float(arrA[0])) # Back, and away from the axis.
		for intK: int in range(intSides):
			var arrWays: Array[Vector3] = []
			for intEnd: int in [intK, intK + 1]:
				var fltTurn: float = TAU * (float(intEnd) + 0.5) / float(intSides)
				arrWays.append(Vector3(cos(fltTurn), sin(fltTurn), 0.0))
			var vc3Out: Vector3 = trnAt.basis * ((arrWays[0] + arrWays[1]).normalized() * vc2Out.y + Vector3.BACK * vc2Out.x)
			var vc3A: Vector3 = Vector3(0.0, 0.0, arrA[0])
			var vc3B: Vector3 = Vector3(0.0, 0.0, arrB[0])
			face(objTool, [trnAt * (vc3A + arrWays[0] * float(arrA[1])), trnAt * (vc3A + arrWays[1] * float(arrA[1])), trnAt * (vc3B + arrWays[1] * float(arrB[1])), trnAt * (vc3B + arrWays[0] * float(arrB[1]))], vc3Out, strNow)


## A six-sided shape through stations, its middle at fltX, closed at both ends.
static func loft(objTool: SurfaceTool, arrStations: Array, fltX: float, strCode: String) -> void:
	var strNow: String = strCode
	for intI: int in range(arrStations.size()):
		var arrA: Array = arrStations[intI]
		if arrA.size() > 7:
			strNow = arrA[7]
		var arrRingA: Array[Vector3] = _ring(arrA, fltX)
		if intI == 0:
			face(objTool, arrRingA, Vector3.FORWARD, strNow)
		if intI == arrStations.size() - 1:
			face(objTool, arrRingA, Vector3.BACK, strNow)
			return
		var arrRingB: Array[Vector3] = _ring(arrStations[intI + 1], fltX)
		for intK: int in range(6):
			var intNext: int = (intK + 1) % 6
			# Round the ring, out is to its right.
			var vc3Way: Vector3 = arrRingA[intNext] - arrRingA[intK] + arrRingB[intNext] - arrRingB[intK]
			face(objTool, [arrRingA[intK], arrRingA[intNext], arrRingB[intNext], arrRingB[intK]], Vector3(vc3Way.y, -vc3Way.x, 0.0), strNow)


## Anticlockwise seen from behind, from the bottom left.
static func _ring(arrAt: Array, fltX: float) -> Array[Vector3]:
	return [Vector3(fltX - arrAt[4], arrAt[1], arrAt[0]), Vector3(fltX + arrAt[4], arrAt[1], arrAt[0]), Vector3(fltX + arrAt[5], arrAt[2], arrAt[0]),
		Vector3(fltX + arrAt[6], arrAt[3], arrAt[0]), Vector3(fltX - arrAt[6], arrAt[3], arrAt[0]), Vector3(fltX - arrAt[5], arrAt[2], arrAt[0])]


## A flat shape made thick: arrOutline is seen from above (right, back), and it is from fltLow to fltHigh, all in trnAt.
static func prism(objTool: SurfaceTool, trnAt: Transform3D, arrOutline: Array[Vector2], fltLow: float, fltHigh: float, strCode: String) -> void:
	var vc2Middle: Vector2 = Vector2.ZERO
	for vc2Point: Vector2 in arrOutline:
		vc2Middle += vc2Point / float(arrOutline.size())
	for fltY: float in [fltLow, fltHigh]:
		var arrFlat: Array[Vector3] = []
		for vc2Point: Vector2 in arrOutline:
			arrFlat.append(trnAt * Vector3(vc2Point.x, fltY, vc2Point.y))
		face(objTool, arrFlat, trnAt.basis * Vector3(0.0, 1.0 if fltY == fltHigh else -1.0, 0.0), strCode)
	for intK: int in range(arrOutline.size()):
		var vc2A: Vector2 = arrOutline[intK]
		var vc2B: Vector2 = arrOutline[(intK + 1) % arrOutline.size()]
		var vc2Out: Vector2 = (vc2A + vc2B) * 0.5 - vc2Middle
		face(objTool, [trnAt * Vector3(vc2A.x, fltLow, vc2A.y), trnAt * Vector3(vc2B.x, fltLow, vc2B.y), trnAt * Vector3(vc2B.x, fltHigh, vc2B.y), trnAt * Vector3(vc2A.x, fltHigh, vc2A.y)],
			trnAt.basis * Vector3(vc2Out.x, 0.0, vc2Out.y), strCode)


## A flat face with any number of corners, seen from vc3Out.
static func face(objTool: SurfaceTool, arrPoints: Array[Vector3], vc3Out: Vector3, strCode: String) -> void:
	objTool.set_uv2(Vector2.ZERO)
	for intK: int in range(1, arrPoints.size() - 1):
		var arrThree: Array[Vector3] = [arrPoints[0], arrPoints[intK], arrPoints[intK + 1]]
		if (arrThree[1] - arrThree[0]).cross(arrThree[2] - arrThree[0]).length_squared() > 0.0000000001:
			flat(objTool, arrThree, vc3Out, letter_colour(strCode), letter_part(strCode))


static func is_like(colWas: Color, colOf: Color) -> bool:
	return absf(colWas.r - colOf.r) < FLT_SAME and absf(colWas.g - colOf.g) < FLT_SAME and absf(colWas.b - colOf.b) < FLT_SAME
