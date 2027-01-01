class_name SignFace
extends RefCounted
## Draws flat signs and labels into a CityMeshBuilder: shapes, arrows and lettering made of strokes, so
## they need no textures and stay sharp. Places are Vector2 as you see them from the front (x to the
## right, y up, metres), on the plane z = fltZ of a thing whose front faces -Z.

## Letters as strokes on a grid 4 wide and 6 high: pairs of points in one line, "x y x y", strokes apart.
const DIC_LETTERS: Dictionary[String, String] = {
	"A": "00 04 26 44 40,02 42", "B": "00 06 36 45 44 33 03,33 42 41 30 00", "C": "46 06 00 40", "D": "00 06 26 44 42 20 00",
	"E": "46 06 00 40,03 33", "F": "46 06 00,03 33", "G": "46 06 00 40 43 23", "H": "00 06,40 46,03 43", "I": "20 26", "J": "26 46 40 00 02",
	"K": "00 06,46 03 40", "L": "06 00 40", "M": "00 06 23 46 40", "N": "00 06 40 46", "O": "00 06 46 40 00",
	"P": "00 06 46 43 03", "Q": "00 06 46 40 00,22 40", "R": "00 06 46 43 03,23 40", "S": "46 06 03 43 40 00", "T": "06 46,26 20", "U": "06 00 40 46",
	"V": "06 20 46", "W": "06 10 23 30 46", "X": "00 46,06 40", "Y": "06 23 46,23 20", "Z": "06 46 00 40", " ": "",
}


## Letters it has no strokes for, as ones it has.
const DIC_ACCENTS: Dictionary[String, String] = {"À": "A", "Á": "A", "È": "E", "É": "E", "Í": "I", "Ï": "I", "Ò": "O", "Ó": "O", "Ú": "U", "Ü": "U", "Ç": "C", "Ñ": "N"}


## A name in letters that text() can draw.
static func plain(strIn: String) -> String:
	var strOut: String = ""
	for strLetter: String in strIn.to_upper():
		var strAs: String = DIC_ACCENTS.get(strLetter, strLetter)
		strOut += strAs if DIC_LETTERS.has(strAs) else " "
	return strOut


static func at(vc2P: Vector2, fltZ: float) -> Vector3:
	return Vector3(-vc2P.x, vc2P.y, fltZ)


## A convex shape. bolBothSides: its plain back is drawn too, a little behind.
static func shape(objB: CityMeshBuilder, pckPoints: PackedVector2Array, fltZ: float, colIn: Color, bolBack: bool = false) -> void:
	for intI: int in range(1, pckPoints.size() - 1):
		objB.tri_out(at(pckPoints[0], fltZ), at(pckPoints[intI], fltZ), at(pckPoints[intI + 1], fltZ),
			Vector3.BACK if bolBack else Vector3.FORWARD, colIn)


## A plate: a border in one colour, the face in another inside it, and a grey back.
static func plate(objB: CityMeshBuilder, pckPoints: PackedVector2Array, fltBorder: float, colFace: Color, colBorder: Color, fltZ: float) -> void:
	var pckEdge: PackedVector2Array = CityGeom.positive(pckPoints)
	shape(objB, pckEdge, fltZ + 0.02, Color(0.3, 0.31, 0.32, 0.0), true)
	shape(objB, pckEdge, fltZ, colBorder)
	if fltBorder > 0.0:
		shape(objB, CityGeom.inset_convex(pckEdge, fltBorder), fltZ - 0.004, colFace)


static func rect(vc2Mid: Vector2, vc2Size: Vector2) -> PackedVector2Array:
	var vc2H: Vector2 = vc2Size * 0.5
	return PackedVector2Array([vc2Mid - vc2H, vc2Mid + Vector2(vc2H.x, -vc2H.y), vc2Mid + vc2H, vc2Mid + Vector2(-vc2H.x, vc2H.y)])


## A shape with intSides equal sides, its first corner at fltTurn radians.
static func round_shape(vc2Mid: Vector2, fltR: float, intSides: int, fltTurn: float = 0.0) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for intI: int in range(intSides):
		pckOut.append(vc2Mid + Vector2.from_angle(fltTurn + TAU * float(intI) / float(intSides)) * fltR)
	return pckOut


static func stroke(objB: CityMeshBuilder, vc2A: Vector2, vc2B: Vector2, fltWidth: float, fltZ: float, colIn: Color) -> void:
	var vc2D: Vector2 = (vc2B - vc2A).normalized() * fltWidth * 0.5
	var vc2S: Vector2 = Vector2(-vc2D.y, vc2D.x)
	shape(objB, PackedVector2Array([vc2A - vc2D - vc2S, vc2B + vc2D - vc2S, vc2B + vc2D + vc2S, vc2A - vc2D + vc2S]), fltZ, colIn)


static func line(objB: CityMeshBuilder, pckPoints: PackedVector2Array, fltWidth: float, fltZ: float, colIn: Color) -> void:
	for intI: int in range(pckPoints.size() - 1):
		stroke(objB, pckPoints[intI], pckPoints[intI + 1], fltWidth, fltZ, colIn)


## A line ending in an arrow head.
static func arrow(objB: CityMeshBuilder, pckPoints: PackedVector2Array, fltWidth: float, fltZ: float, colIn: Color) -> void:
	line(objB, pckPoints, fltWidth, fltZ, colIn)
	var vc2End: Vector2 = pckPoints[pckPoints.size() - 1]
	var vc2D: Vector2 = (vc2End - pckPoints[pckPoints.size() - 2]).normalized() * fltWidth
	var vc2S: Vector2 = Vector2(-vc2D.y, vc2D.x)
	shape(objB, PackedVector2Array([vc2End + vc2D * 2.2, vc2End + vc2S * 1.6, vc2End - vc2S * 1.6]), fltZ, colIn)


## A ring, for the roundabout sign and the red circles.
static func ring(objB: CityMeshBuilder, vc2Mid: Vector2, fltR: float, fltWidth: float, fltZ: float, colIn: Color) -> void:
	var pckOuter: PackedVector2Array = round_shape(vc2Mid, fltR, 16)
	pckOuter.append(pckOuter[0])
	line(objB, pckOuter, fltWidth, fltZ, colIn)


## Capitals fltHigh tall, centred on vc2Mid.
static func text(objB: CityMeshBuilder, strText: String, vc2Mid: Vector2, fltHigh: float, fltZ: float, colIn: Color, fltBold: float = 0.17) -> void:
	var fltUnit: float = fltHigh / 6.0
	var fltStep: float = fltUnit * 5.8
	var fltX: float = vc2Mid.x - (fltStep * float(strText.length()) - fltUnit * 1.8) * 0.5
	for intI: int in range(strText.length()):
		for strStroke: String in DIC_LETTERS[strText[intI]].split(",", false):
			var pckLine: PackedVector2Array = PackedVector2Array()
			for strPoint: String in strStroke.split(" ", false):
				pckLine.append(Vector2(fltX + float(int(strPoint[0])) * fltUnit, vc2Mid.y - fltHigh * 0.5 + float(int(strPoint[1])) * fltUnit))
			line(objB, pckLine, fltHigh * fltBold, fltZ, colIn)
		fltX += fltStep
