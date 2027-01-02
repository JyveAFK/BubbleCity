class_name SkyTownModel
extends Shapes
## How the neighbourhood in the sky looks (SkyTown), made in code in FarLook's material so that it is seen from across the city, and what is solid of it.
##
## Its frame: the middle of its main deck at the origin, its pier out along -Z. Round the deck, every eighth of a turn from the pier to the right: the
## pier where the shuttle docks, the pad for whoever rides here, a mast for blimps, three pads for craft that visit, another mast, and a balcony.
## Shops and homes stand between those. A mast in the middle holds the balloons that carry it all, and fans under the rim keep it where it is.

## From the middle to a side of the main deck, and how thick that is, metres.
const FLT_DECK: float = 46.0
const FLT_THICK: float = 2.4
## The pads: how far out their middles are, and how wide, half.
const FLT_PADS: float = 61.0
const FLT_PAD: float = 13.0
## The masts for blimps: how far out, and how high a blimp's nose is held over the deck.
const FLT_MAST: float = 82.0
const FLT_NOSE: float = 15.5
## The ways out to all of them, half as wide.
const FLT_BRIDGE: float = 4.0
## The buildings: how far out their middles are.
const FLT_HOUSES: float = 31.5
const FLT_RAIL: float = 1.15
## The post with the hose on the pad for whoever rides here, from the pad's middle: to its right.
const FLT_POST: float = 11.0
## The box round all of it that other craft keep away from: size and middle.
const VC3_ALL: Vector3 = Vector3(126.0, 124.0, 140.0)
const VC3_ALL_MIDDLE: Vector3 = Vector3(0.0, 42.0, 0.0)
## By eighths of a turn from the pier.
const INT_PIER: int = 0
const INT_YOURS: int = 1
const ARR_MASTS: Array[int] = [2, 6]
const ARR_VISITS: Array[int] = [3, 4, 5]
const INT_BALCONY: int = 7

const COL_DECK: Color = Color(0.17, 0.175, 0.19)
const COL_PAVED: Color = Color(0.3, 0.29, 0.28)
const COL_EDGE: Color = Color(0.36, 0.37, 0.4)
const COL_STEEL: Color = Color(0.34, 0.36, 0.4)
const COL_CABLE: Color = Color(0.1, 0.1, 0.11)
const COL_LINE: Color = Color(0.8, 0.8, 0.76)
const COL_FRAME: Color = Color(0.72, 0.5, 0.06)
const COL_LEAF: Color = Color(0.1, 0.3, 0.13)
const COL_WOOD: Color = Color(0.32, 0.2, 0.11)
## What shines has alpha 0: without that an UNDERGLOW shines in the paint's colour.
const COL_WARM: Color = Color(1.0, 0.74, 0.4, 0.0)
const COL_COOL: Color = Color(0.55, 0.85, 1.0, 0.0)
const COL_PINK: Color = Color(1.0, 0.16, 0.6, 0.0)
const COL_GOLD: Color = Color(1.0, 0.62, 0.1, 0.0)
const COL_MINT: Color = Color(0.2, 1.0, 0.6, 0.0)
const COL_RED: Color = Color(1.0, 0.12, 0.05, 0.0)
const COL_DARK_PANE: Color = Color(0.05, 0.06, 0.08)

## Each building, from the one right of the pier on round: what it says (none: homes), width, height, depth, its walls, its sign, and how high a storey is.
const ARR_HOUSES: Array[Array] = [
	["PIZZA", 15.0, 7.0, 13.0, Color(0.42, 0.14, 0.1), COL_GOLD, 3.5],
	["MARKET", 14.0, 9.0, 13.0, Color(0.2, 0.3, 0.3), COL_MINT, 4.5],
	["", 13.0, 27.0, 13.0, Color(0.36, 0.35, 0.33), COL_COOL, 3.0],
	["NOODLES", 15.0, 10.0, 12.0, Color(0.24, 0.17, 0.27), COL_PINK, 3.3],
	["BAR", 12.0, 7.0, 12.0, Color(0.15, 0.2, 0.3), COL_COOL, 3.5],
	["", 13.0, 21.0, 13.0, Color(0.33, 0.27, 0.22), COL_COOL, 3.0],
	["TOOLS", 14.0, 8.0, 12.0, Color(0.27, 0.27, 0.24), COL_GOLD, 4.0],
	["CASINO", 16.0, 16.0, 14.0, Color(0.13, 0.1, 0.18), COL_PINK, 4.0],
]
## The balloons round the large one in the middle: how many, how far out, how high, how large.
const INT_BALLOONS: int = 6
const VC3_BALLOON: Vector3 = Vector3(35.0, 63.0, 13.5)
const FLT_BIG_HIGH: float = 80.0
const FLT_BIG: float = 20.0
## Letters for the signs, five wide and seven high.
const DIC_LETTERS: Dictionary[String, String] = {
	"A": "01110100011000111111100011000110001", "B": "11110100011000111110100011000111110", "C": "01110100011000010000100001000101110",
	"D": "11110100011000110001100011000111110", "E": "11111100001000011110100001000011111", "I": "01110001000010000100001000010001110",
	"K": "10001100101010011000101001001010001", "L": "10000100001000010000100001000011111", "M": "10001110111010110101100011000110001",
	"N": "10001110011010110011100011000110001", "O": "01110100011000110001100011000101110", "P": "11110100011000111110100001000010000",
	"R": "11110100011000111110101001001010001", "S": "01111100001000001110000010000111110", "T": "11111001000010000100001000010000100",
	"Z": "11111000010001000100010001000011111",
}


## The way out from the middle, by eighths of a turn from the pier to the right.
static func way(fltEighths: float) -> Vector3:
	return Vector3(sin(fltEighths * PI * 0.25), 0.0, -cos(fltEighths * PI * 0.25))


## A frame out there: its -Z goes on outwards.
static func out_at(fltEighths: float, fltFar: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -fltEighths * PI * 0.25), way(fltEighths) * fltFar)


static func pad_at(intEighth: int) -> Vector3:
	return way(float(intEighth)) * FLT_PADS


static func post_at() -> Vector3:
	return out_at(float(INT_YOURS), FLT_PADS) * Vector3(FLT_POST, 0.0, 0.0)


## All of it in one mesh. arrSolid is filled with what is solid of it: [Shape3D, Transform3D].
static func mesh(matIn: ShaderMaterial, arrSolid: Array[Array]) -> ArrayMesh:
	var objTool: SurfaceTool = _begin()
	_decks(objTool, arrSolid)
	for intI: int in range(ARR_HOUSES.size()):
		_house(objTool, arrSolid, ARR_HOUSES[intI], out_at(float(intI) + 0.5, FLT_HOUSES), intI)
	_square(objTool, arrSolid)
	_balloons(objTool, arrSolid)
	_pier(objTool, arrSolid)
	for intI: int in range(ARR_VISITS.size()):
		_pad(objTool, out_at(float(ARR_VISITS[intI]), FLT_PADS), intI + 2)
	_pad(objTool, out_at(float(INT_YOURS), FLT_PADS), 1)
	_post(objTool, arrSolid)
	for intEighth: int in ARR_MASTS:
		_mast(objTool, arrSolid, out_at(float(intEighth), 0.0))
	_balcony(objTool, arrSolid)
	_under(objTool)
	objTool.generate_normals()
	_lamps(objTool)
	var arrAll: Array[ArrayMesh] = [_done(objTool, matIn)]
	var mshFan: ArrayMesh = _fan(matIn)
	for intI: int in range(8):
		arrAll.append(OwnMeshes.moved(mshFan, out_at(float(intI) + 0.5, FLT_DECK + 6.5) * Transform3D(Basis.IDENTITY, Vector3(0.0, -5.0, 0.0))))
	return OwnMeshes.joined(arrAll)


## The stand on the ground that the shuttle goes up from. Its frame is a shuttle's that stands there: the deck at y 0, the land at +Z, and the ground
## fltHigh under it. fltReach: from a shuttle's middle to the end of its ramp.
static func stand(matIn: ShaderMaterial, fltReach: float, fltHigh: float, arrSolid: Array[Array]) -> ArrayMesh:
	const FLT_LONG: float = 5.0
	const FLT_SLOPE: float = 8.0
	const FLT_HALF: float = 3.4
	var objTool: SurfaceTool = _begin()
	_solid_box(objTool, arrSolid, Transform3D.IDENTITY, Vector3(0.0, -fltHigh * 0.5, fltReach + FLT_LONG * 0.5), Vector3(FLT_HALF * 2.0, fltHigh, FLT_LONG), COL_PAVED)
	var fltTilt: float = atan2(fltHigh, FLT_SLOPE)
	_solid_box(objTool, arrSolid, Transform3D(Basis(Vector3.RIGHT, fltTilt), Vector3(0.0, 0.0, fltReach + FLT_LONG)), Vector3(0.0, -0.2, Vector2(fltHigh, FLT_SLOPE).length() * 0.5), Vector3(FLT_HALF * 2.0, 0.4, Vector2(fltHigh, FLT_SLOPE).length()), COL_DECK)
	for fltX: float in [-1.0, 1.0]:
		_rail(objTool, arrSolid, Vector3(fltX * FLT_HALF, 0.0, fltReach), Vector3(fltX * FLT_HALF, 0.0, fltReach + FLT_LONG))
		# Wide enough for a bike, not for a car.
		_solid_box(objTool, arrSolid, Transform3D.IDENTITY, Vector3(fltX * (FLT_HALF + 0.95) * 0.5, 0.55, fltReach + FLT_LONG - 0.4), Vector3(FLT_HALF - 0.95, 1.1, 0.25), COL_FRAME)
		bar(objTool, Vector3(fltX * FLT_HALF, 0.0, fltReach + 0.5), Vector3(fltX * FLT_HALF, 4.9, fltReach + 0.5), 0.3, COL_STEEL)
		box(objTool, Vector3(fltX * (FLT_HALF - 0.3), 0.02, fltReach + FLT_LONG * 0.5), Vector3(0.14, 0.04, FLT_LONG - 1.0), COL_COOL, Part.UNDERGLOW)
	box(objTool, Vector3(0.0, 4.4, fltReach + 0.5), Vector3(FLT_HALF * 2.0 + 0.3, 1.9, 0.25), COL_TRIM)
	# Where it comes down, on the ground.
	for fltX: float in [-1.0, 1.0]:
		box(objTool, Vector3(fltX * 9.0, 0.03 - fltHigh, 0.0), Vector3(0.3, 0.06, 20.0), COL_FRAME)
		box(objTool, Vector3(0.0, 0.03 - fltHigh, fltX * 10.0), Vector3(18.3, 0.06, 0.3), COL_FRAME)
	objTool.generate_normals()
	for fltX: float in [-1.0, 1.0]:
		FarLook.add_lamp(objTool, Vector3(fltX * FLT_HALF, 5.3, fltReach + 0.5), 0.35, COL_COOL)
		for fltZ: float in [-1.0, 1.0]:
			FarLook.add_lamp(objTool, Vector3(fltX * 9.0, 0.2 - fltHigh, fltZ * 10.0), 0.3, COL_COOL)
	return _done(objTool, matIn)


# ---------------------------------------------------------------- building blocks

static func _begin() -> SurfaceTool:
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	objTool.set_uv2(Vector2.ZERO)
	objTool.set_smooth_group(-1)
	return objTool


static func _done(objTool: SurfaceTool, matIn: ShaderMaterial) -> ArrayMesh:
	var mshOut: ArrayMesh = objTool.commit()
	mshOut.surface_set_material(0, matIn)
	return mshOut


static func _solid(arrSolid: Array[Array], trnAt: Transform3D, vc3Size: Vector3) -> void:
	var shpBox: BoxShape3D = BoxShape3D.new()
	shpBox.size = vc3Size
	arrSolid.append([shpBox, trnAt])


static func _solid_box(objTool: SurfaceTool, arrSolid: Array[Array], trnAt: Transform3D, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	turned_box(objTool, trnAt, vc3At, vc3Size, colIn)
	_solid(arrSolid, trnAt * Transform3D(Basis.IDENTITY, vc3At), vc3Size)


## A flat shape with any number of corners (seen from above: right, back), from fltLow to fltHigh, and solid.
static func _plate(objTool: SurfaceTool, arrSolid: Array[Array], trnAt: Transform3D, intSides: int, fltRound: float, fltFirst: float, fltLow: float, fltHigh: float, colIn: Color) -> void:
	var pckHull: PackedVector3Array = PackedVector3Array()
	var arrTop: Array[Vector3] = []
	var arrLow: Array[Vector3] = []
	for intI: int in range(intSides):
		var vc2At: Vector2 = Vector2.from_angle(fltFirst + TAU * float(intI) / float(intSides)) * fltRound
		arrTop.append(trnAt * Vector3(vc2At.x, fltHigh, vc2At.y))
		arrLow.append(trnAt * Vector3(vc2At.x, fltLow, vc2At.y))
		pckHull.append(Vector3(vc2At.x, fltHigh, vc2At.y))
		pckHull.append(Vector3(vc2At.x, fltLow, vc2At.y))
	for intI: int in range(intSides):
		var intNext: int = (intI + 1) % intSides
		if intI > 0 and intNext > 0:
			flat(objTool, [arrTop[0], arrTop[intI], arrTop[intNext]], Vector3.UP, colIn)
			flat(objTool, [arrLow[0], arrLow[intI], arrLow[intNext]], Vector3.DOWN, colIn)
		var vc3Out: Vector3 = arrTop[intI] + arrTop[intNext] - trnAt.origin * 2.0
		flat(objTool, [arrTop[intI], arrTop[intNext], arrLow[intNext]], vc3Out * Vector3(1.0, 0.0, 1.0), COL_EDGE)
		flat(objTool, [arrTop[intI], arrLow[intNext], arrLow[intI]], vc3Out * Vector3(1.0, 0.0, 1.0), COL_EDGE)
	var shpHull: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	shpHull.points = pckHull
	arrSolid.append([shpHull, trnAt])


## A railing from one spot to another, solid to a little over its top so that nobody walks over it by mistake.
static func _rail(objTool: SurfaceTool, arrSolid: Array[Array], vc3A: Vector3, vc3B: Vector3) -> void:
	var fltLong: float = vc3A.distance_to(vc3B)
	if fltLong < 0.3:
		return
	var trnAlong: Transform3D = Transform3D(Basis.looking_at(vc3B - vc3A), (vc3A + vc3B) * 0.5)
	turned_box(objTool, trnAlong, Vector3(0.0, FLT_RAIL, 0.0), Vector3(0.12, 0.1, fltLong), COL_EDGE)
	turned_box(objTool, trnAlong, Vector3(0.0, FLT_RAIL * 0.55, 0.0), Vector3(0.05, 0.05, fltLong), COL_EDGE)
	turned_box(objTool, trnAlong, Vector3(0.0, 0.1, 0.0), Vector3(0.08, 0.2, fltLong), COL_STEEL)
	var intPosts: int = maxi(ceili(fltLong / 3.0), 1)
	for intI: int in range(intPosts + 1):
		turned_box(objTool, trnAlong, Vector3(0.0, FLT_RAIL * 0.5, (float(intI) / float(intPosts) - 0.5) * (fltLong - 0.1)), Vector3(0.09, FLT_RAIL, 0.09), COL_EDGE)
	_solid(arrSolid, trnAlong * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.65, 0.0)), Vector3(0.16, 1.3, fltLong))


## Words made of lit blocks, read from trnAt's +Z: their middle at its origin, and this high.
static func _words(objTool: SurfaceTool, strText: String, trnAt: Transform3D, fltHigh: float, colIn: Color) -> void:
	var fltDot: float = fltHigh / 7.0
	var fltLeft: float = -(float(strText.length()) * 6.0 - 1.0) * 0.5 * fltDot
	for intI: int in range(strText.length()):
		var strDots: String = DIC_LETTERS[strText[intI]]
		for intRow: int in range(7):
			# What lies side by side is one block.
			var intFrom: int = -1
			for intColumn: int in range(6):
				var bolOn: bool = intColumn < 5 and strDots[intRow * 5 + intColumn] == "1"
				if bolOn and intFrom < 0:
					intFrom = intColumn
				elif not bolOn and intFrom >= 0:
					turned_box(objTool, trnAt, Vector3(fltLeft + (float(intI) * 6.0 + float(intFrom + intColumn) * 0.5) * fltDot, (3.0 - float(intRow)) * fltDot, 0.0),
						Vector3(float(intColumn - intFrom) * fltDot, fltDot, 0.25), colIn, Part.UNDERGLOW)
					intFrom = -1


# ---------------------------------------------------------------- the decks

static func _decks(objTool: SurfaceTool, arrSolid: Array[Array]) -> void:
	var fltCorner: float = FLT_DECK / cos(PI / 8.0)
	_plate(objTool, arrSolid, Transform3D.IDENTITY, 8, fltCorner, PI / 8.0, -FLT_THICK, 0.0, COL_DECK)
	# Paving: the square in the middle, a street round it, and a way out to each side.
	for intI: int in range(8):
		turned_box(objTool, out_at(float(intI), 0.0), Vector3(0.0, 0.015, -(FLT_DECK + 15.0) * 0.5), Vector3(5.0, 0.03, FLT_DECK - 15.5), COL_PAVED)
		for fltX: float in [-2.7, 2.7]:
			turned_box(objTool, out_at(float(intI), 0.0), Vector3(fltX, 0.02, -(FLT_DECK + 15.0) * 0.5), Vector3(0.16, 0.05, FLT_DECK - 15.5), COL_WARM, Part.UNDERGLOW)
	for intI: int in range(24):
		var trnSlab: Transform3D = Transform3D(Basis(Vector3.UP, TAU * float(intI) / 24.0), Vector3.ZERO)
		turned_box(objTool, trnSlab, Vector3(0.0, 0.01, -18.0), Vector3(4.4, 0.02, 5.0), COL_PAVED)
	var fltSide: float = FLT_DECK * tan(PI / 8.0)
	for intI: int in range(8):
		var trnSide: Transform3D = out_at(float(intI), FLT_DECK - 0.15)
		for fltX: float in [-1.0, 1.0]:
			_rail(objTool, arrSolid, trnSide * Vector3(fltX * FLT_BRIDGE, 0.0, 0.0), trnSide * Vector3(fltX * fltSide, 0.0, 0.0))
		# A strip of light along the rim, seen from below.
		turned_box(objTool, trnSide, Vector3(0.0, -FLT_THICK * 0.5, -0.22), Vector3(fltSide * 2.0, 0.35, 0.2), COL_COOL if intI % 2 == 0 else COL_PINK, Part.UNDERGLOW)
	# The ways out to the round decks.
	for intEighth: int in [INT_YOURS, INT_BALCONY] + ARR_VISITS:
		var trnOut: Transform3D = out_at(float(intEighth), 0.0)
		_solid_box(objTool, arrSolid, trnOut, Vector3(0.0, -0.58, -(FLT_DECK + 1.9)), Vector3(FLT_BRIDGE * 2.0, 1.2, 4.0), COL_DECK)
		_plate(objTool, arrSolid, out_at(float(intEighth), FLT_PADS), 16, FLT_PAD, PI / 16.0, -1.4, 0.04, COL_DECK)
		for fltX: float in [-1.0, 1.0]:
			_rail(objTool, arrSolid, trnOut * Vector3(fltX * FLT_BRIDGE, 0.0, -FLT_DECK), trnOut * Vector3(fltX * FLT_BRIDGE, 0.0, -FLT_DECK - 2.6))
			bar(objTool, trnOut * Vector3(fltX * 5.0, -1.2, -FLT_PADS - 4.0), trnOut * Vector3(fltX * 3.0, -9.0, -FLT_DECK + 8.0), 0.8, COL_STEEL)


## The pads' markings: a ring, and as many strokes as its number, like a dice.
static func _pad(objTool: SurfaceTool, trnAt: Transform3D, intNumber: int) -> void:
	const INT_SIDES: int = 24
	for intI: int in range(INT_SIDES):
		var trnTurn: Transform3D = trnAt * Transform3D(Basis(Vector3.UP, TAU * float(intI) / float(INT_SIDES)), Vector3(0.0, 0.05, 0.0))
		if intI % 6 != 0:
			turned_box(objTool, trnTurn, Vector3(0.0, 0.0, 8.5), Vector3(TAU * 8.5 / float(INT_SIDES), 0.05, 0.5), COL_LINE)
		if intI % 2 == 0:
			turned_box(objTool, trnTurn, Vector3(0.0, 0.03, FLT_PAD - 0.5), Vector3(0.5, 0.14, 0.3), COL_MINT, Part.UNDERGLOW)
	for intI: int in range(intNumber):
		turned_box(objTool, trnAt, Vector3((float(intI) - float(intNumber - 1) * 0.5) * 1.6, 0.05, 0.0), Vector3(0.7, 0.05, 4.0), COL_LINE)


## Fuel and repairs beside the pad for whoever rides here (its words are SkyTown's).
static func _post(objTool: SurfaceTool, arrSolid: Array[Array]) -> void:
	var trnAt: Transform3D = Transform3D(out_at(float(INT_YOURS), 0.0).basis, post_at())
	_solid_box(objTool, arrSolid, trnAt, Vector3(0.0, 1.1, 0.0), Vector3(1.0, 2.2, 2.2), COL_FRAME)
	turned_box(objTool, trnAt, Vector3(-0.52, 1.5, 0.0), Vector3(0.06, 0.7, 1.5), COL_COOL, Part.UNDERGLOW)
	bar(objTool, trnAt * Vector3(-0.5, 1.9, 0.8), trnAt * Vector3(-0.7, 1.3, 0.0), 0.12, COL_CABLE)
	for fltZ: float in [-0.9, 0.9]:
		bar(objTool, trnAt * Vector3(0.0, 2.2, fltZ), trnAt * Vector3(0.0, 3.9, fltZ), 0.14, COL_STEEL)
	turned_box(objTool, trnAt, Vector3(0.0, 3.4, 0.0), Vector3(0.2, 1.0, 5.4), COL_TRIM)


## Out to the shuttle: open at its end, where the ramp comes down, with a roof on posts and a sign.
static func _pier(objTool: SurfaceTool, arrSolid: Array[Array]) -> void:
	var fltEnd: float = SkyTownPlace.FLT_PIER
	_solid_box(objTool, arrSolid, Transform3D.IDENTITY, Vector3(0.0, -0.69, -(FLT_DECK + fltEnd) * 0.5), Vector3(FLT_BRIDGE * 2.0, 1.4, fltEnd - FLT_DECK), COL_PAVED)
	for fltX: float in [-1.0, 1.0]:
		_rail(objTool, arrSolid, Vector3(fltX * (FLT_BRIDGE - 0.1), 0.0, -FLT_DECK), Vector3(fltX * (FLT_BRIDGE - 0.1), 0.0, -fltEnd))
		_rail(objTool, arrSolid, Vector3(fltX * (FLT_BRIDGE - 0.1), 0.0, -fltEnd + 0.1), Vector3(fltX * 1.9, 0.0, -fltEnd + 0.1))
		bar(objTool, Vector3(fltX * 3.0, -1.2, -fltEnd + 2.0), Vector3(fltX * 3.0, -9.0, -FLT_DECK + 6.0), 0.7, COL_STEEL)
		for fltZ: float in [-fltEnd + 3.0, -fltEnd + 11.0]:
			bar(objTool, Vector3(fltX * 3.6, 0.0, fltZ), Vector3(fltX * 3.6, 4.0, fltZ), 0.22, COL_STEEL)
		_solid_box(objTool, arrSolid, Transform3D.IDENTITY, Vector3(fltX * 3.35, 0.23, -fltEnd + 7.0), Vector3(0.6, 0.46, 6.0), COL_WOOD)
	box(objTool, Vector3(0.0, 4.1, -fltEnd + 7.0), Vector3(8.4, 0.25, 9.6), COL_EDGE)
	box(objTool, Vector3(0.0, 3.93, -fltEnd + 7.0), Vector3(0.3, 0.08, 7.0), COL_WARM, Part.UNDERGLOW)
	box(objTool, Vector3(0.0, 5.3, -fltEnd + 11.6), Vector3(8.0, 2.1, 0.3), COL_TRIM)


## A lattice mast at the end of a way out, which holds a blimp by the nose.
static func _mast(objTool: SurfaceTool, arrSolid: Array[Array], trnOut: Transform3D) -> void:
	var fltFrom: float = FLT_DECK - 0.2
	_solid_box(objTool, arrSolid, trnOut, Vector3(0.0, -0.58, -(fltFrom + FLT_MAST) * 0.5), Vector3(4.0, 1.2, FLT_MAST - fltFrom), COL_DECK)
	_solid_box(objTool, arrSolid, trnOut, Vector3(0.0, -0.57, -FLT_MAST), Vector3(7.0, 1.24, 7.0), COL_DECK)
	for fltX: float in [-1.0, 1.0]:
		_rail(objTool, arrSolid, trnOut * Vector3(fltX * 1.95, 0.0, -fltFrom), trnOut * Vector3(fltX * 1.95, 0.0, -FLT_MAST + 3.4))
		_rail(objTool, arrSolid, trnOut * Vector3(fltX * 1.95, 0.0, -fltFrom), trnOut * Vector3(fltX * FLT_BRIDGE, 0.0, -fltFrom))
		_rail(objTool, arrSolid, trnOut * Vector3(fltX * 1.95, 0.0, -FLT_MAST + 3.4), trnOut * Vector3(fltX * 3.4, 0.0, -FLT_MAST + 3.4))
		_rail(objTool, arrSolid, trnOut * Vector3(fltX * 3.4, 0.0, -FLT_MAST + 3.4), trnOut * Vector3(fltX * 3.4, 0.0, -FLT_MAST - 3.4))
		bar(objTool, trnOut * Vector3(fltX * 1.6, -1.1, -FLT_MAST + 6.0), trnOut * Vector3(fltX * 1.6, -11.0, -FLT_DECK + 10.0), 0.7, COL_STEEL)
		for fltZ: float in [-1.0, 1.0]:
			var vc3Foot: Vector3 = Vector3(fltX * 1.5, 0.0, -FLT_MAST + fltZ * 1.5)
			var vc3Head: Vector3 = Vector3(fltX * 0.6, FLT_NOSE - 1.0, -FLT_MAST + fltZ * 0.6)
			bar(objTool, trnOut * vc3Foot, trnOut * vc3Head, 0.3, COL_FRAME)
			for intI: int in range(4):
				var vc3A: Vector3 = vc3Foot.lerp(vc3Head, float(intI) / 4.0)
				var vc3B: Vector3 = vc3Foot.lerp(vc3Head, float(intI + 1) / 4.0)
				bar(objTool, trnOut * vc3A, trnOut * Vector3(-vc3B.x, vc3B.y, vc3B.z), 0.14, COL_FRAME)
				bar(objTool, trnOut * vc3A, trnOut * Vector3(vc3B.x, vc3B.y, -FLT_MAST * 2.0 - vc3B.z), 0.14, COL_FRAME)
	_rail(objTool, arrSolid, trnOut * Vector3(-3.4, 0.0, -FLT_MAST - 3.4), trnOut * Vector3(3.4, 0.0, -FLT_MAST - 3.4))
	_solid(arrSolid, trnOut * Transform3D(Basis.IDENTITY, Vector3(0.0, FLT_NOSE * 0.5, -FLT_MAST)), Vector3(2.4, FLT_NOSE, 2.4))
	turned_box(objTool, trnOut, Vector3(0.0, FLT_NOSE - 0.6, -FLT_MAST), Vector3(2.0, 1.0, 2.0), COL_STEEL)
	turned_box(objTool, trnOut, Vector3(0.0, FLT_NOSE, -FLT_MAST - 0.9), Vector3(0.8, 0.8, 1.2), COL_EDGE)


## A quiet spot with a rail all round, benches and something to look at the city with.
static func _balcony(objTool: SurfaceTool, arrSolid: Array[Array]) -> void:
	var trnAt: Transform3D = out_at(float(INT_BALCONY), FLT_PADS)
	var fltRound: float = FLT_PAD - 0.3
	for intI: int in range(16):
		var fltA: float = TAU * (float(intI) + 0.5) / 16.0
		if absf(angle_difference(fltA + PI / 16.0, PI * 0.5)) > 0.45: # Not where you come in.
			_rail(objTool, arrSolid, trnAt * (Vector3(cos(fltA), 0.0, sin(fltA)) * fltRound), trnAt * (Vector3(cos(fltA + PI / 8.0), 0.0, sin(fltA + PI / 8.0)) * fltRound))
	for fltX: float in [-1.0, 1.0]:
		_solid_box(objTool, arrSolid, trnAt, Vector3(fltX * 5.0, 0.27, -3.0), Vector3(0.7, 0.46, 3.6), COL_WOOD)
		_tree(objTool, arrSolid, trnAt * Vector3(fltX * 7.5, 0.04, 3.0), 0.8)
		bar(objTool, trnAt * Vector3(fltX * 3.0, 0.04, -11.0), trnAt * Vector3(fltX * 3.0, 1.2, -11.0), 0.14, COL_STEEL)
		turned_box(objTool, trnAt, Vector3(fltX * 3.0, 1.35, -11.1), Vector3(0.3, 0.26, 0.6), COL_FRAME)


# ---------------------------------------------------------------- what stands on it

static func _tree(objTool: SurfaceTool, arrSolid: Array[Array], vc3At: Vector3, fltTimes: float) -> void:
	_solid_box(objTool, arrSolid, Transform3D(Basis.IDENTITY, vc3At), Vector3(0.0, 0.3, 0.0), Vector3(1.8, 0.6, 1.8) * Vector3(fltTimes, 1.0, fltTimes), COL_EDGE)
	bar(objTool, vc3At + Vector3(0.0, 0.5, 0.0), vc3At + Vector3(0.0, 2.6 * fltTimes, 0.0), 0.22, COL_WOOD)
	for intI: int in range(3):
		turned_box(objTool, Transform3D(Basis.from_euler(Vector3(0.3 * float(intI), 0.8 * float(intI) + vc3At.x, 0.2)), vc3At + Vector3(0.0, (2.7 + 0.75 * float(intI)) * fltTimes, 0.0)), Vector3.ZERO,
			Vector3(2.4, 1.3, 2.4) * (1.0 - 0.22 * float(intI)) * fltTimes, COL_LEAF.lightened(0.05 * float(intI)))


## A building: its front, with the door and the sign, faces the middle.
static func _house(objTool: SurfaceTool, arrSolid: Array[Array], arrHouse: Array, trnAt: Transform3D, intNumber: int) -> void:
	var vc3Size: Vector3 = Vector3(arrHouse[1], arrHouse[2], arrHouse[3])
	var colWall: Color = arrHouse[4]
	var colSign: Color = arrHouse[5]
	var fltStorey: float = arrHouse[6]
	var strSign: String = arrHouse[0]
	_solid_box(objTool, arrSolid, trnAt, Vector3(0.0, vc3Size.y * 0.5, 0.0), vc3Size, colWall)
	turned_box(objTool, trnAt, Vector3(0.0, vc3Size.y + 0.25, 0.0), Vector3(vc3Size.x + 0.5, 0.5, vc3Size.z + 0.5), colWall.darkened(0.35))
	turned_box(objTool, trnAt, Vector3(0.0, vc3Size.y + 0.56, 0.0), Vector3(vc3Size.x - 0.4, 0.14, vc3Size.z - 0.4), COL_DECK)
	# Windows all round, most of them lit.
	var intStoreys: int = floori(vc3Size.y / fltStorey)
	for intSide: int in range(4):
		var trnSide: Transform3D = trnAt * Transform3D(Basis(Vector3.UP, PI * 0.5 * float(intSide)), Vector3.ZERO)
		var fltWide: float = vc3Size.x if intSide % 2 == 0 else vc3Size.z
		var fltOut: float = (vc3Size.z if intSide % 2 == 0 else vc3Size.x) * 0.5
		var intMany: int = floori((fltWide - 1.0) / 2.3)
		for intStorey: int in range(intStoreys):
			if intStorey == 0 and intSide == 0:
				continue # The shop front.
			for intI: int in range(intMany):
				var intDice: int = CitySettings.hash_ints([intNumber, intSide, intStorey, intI]) % 10
				var vc3Window: Vector3 = Vector3((float(intI) - float(intMany - 1) * 0.5) * 2.3, (float(intStorey) + 0.55) * fltStorey, fltOut)
				turned_box(objTool, trnSide, vc3Window, Vector3(1.5, fltStorey * 0.5, 0.12), COL_WARM if intDice < 5 else COL_COOL if intDice < 7 else COL_DARK_PANE, Part.INSIDE if intDice < 7 else Part.FIXED)
			if strSign == "" and intStorey > 0 and intSide % 2 == 0:
				turned_box(objTool, trnSide, Vector3(0.0, float(intStorey) * fltStorey, fltOut + 0.6), Vector3(fltWide - 1.2, 0.16, 1.2), COL_EDGE)
				turned_box(objTool, trnSide, Vector3(0.0, float(intStorey) * fltStorey + 0.9, fltOut + 1.16), Vector3(fltWide - 1.2, 0.08, 0.08), COL_EDGE)
	# The front: a door in the middle, panes beside it, and an awning.
	var fltFront: float = vc3Size.z * 0.5
	turned_box(objTool, trnAt, Vector3(0.0, 1.2, fltFront), Vector3(2.0, 2.4, 0.2), COL_TRIM)
	turned_box(objTool, trnAt, Vector3(0.0, 1.5, fltFront + 0.06), Vector3(1.3, 1.3, 0.16), COL_WARM, Part.INSIDE)
	for fltX: float in [-1.0, 1.0]:
		turned_box(objTool, trnAt, Vector3(fltX * (vc3Size.x * 0.25 + 0.4), 1.5, fltFront), Vector3(vc3Size.x * 0.5 - 2.6, 2.0, 0.16), COL_WARM, Part.INSIDE)
		for fltPane: float in [0.33, 0.67]:
			turned_box(objTool, trnAt, Vector3(fltX * lerpf(1.7, vc3Size.x * 0.5 - 0.9, fltPane), 1.5, fltFront + 0.05), Vector3(0.12, 2.0, 0.14), colWall.darkened(0.4))
	turned_box(objTool, trnAt * Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0.0, 2.95, fltFront + 0.9)), Vector3.ZERO, Vector3(vc3Size.x - 0.6, 0.12, 2.0), colWall.lightened(0.18))
	for intI: int in range(3):
		turned_box(objTool, trnAt, Vector3(-vc3Size.x * 0.3 + float(intI) * vc3Size.x * 0.27, vc3Size.y + 1.1, -vc3Size.z * 0.2 + 1.5 * float(intI % 2)), Vector3(1.8, 1.2, 1.4), COL_STEEL)
	if strSign == "":
		bar(objTool, trnAt * Vector3(2.0, vc3Size.y, 2.0), trnAt * Vector3(2.0, vc3Size.y + 6.0, 2.0), 0.2, COL_STEEL)
		return
	# Its name over the door, and large on the roof, where it is read from the city.
	_words(objTool, strSign, trnAt * Transform3D(Basis.IDENTITY, Vector3(0.0, 4.3 if vc3Size.y > 7.5 else 5.0, fltFront + 0.25)), 1.3, colSign)
	var fltTall: float = minf((vc3Size.x + 2.0) / (float(strSign.length()) * 6.0 - 1.0) * 7.0, 5.0)
	var trnBoard: Transform3D = trnAt * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, vc3Size.y + 1.4 + fltTall * 0.5, -vc3Size.z * 0.5 + 0.6))
	var fltBoard: float = fltTall / 7.0 * (float(strSign.length()) * 6.0 + 1.0)
	turned_box(objTool, trnBoard, Vector3(0.0, 0.0, -0.3), Vector3(fltBoard, fltTall + 0.8, 0.3), COL_TRIM)
	_words(objTool, strSign, trnBoard, fltTall, colSign)
	for fltX: float in [-0.4, 0.4]:
		bar(objTool, trnBoard * Vector3(fltBoard * fltX, -fltTall * 0.5 - 1.5, -0.4), trnBoard * Vector3(fltBoard * fltX, fltTall * 0.5, -0.4), 0.25, COL_STEEL)
	if strSign == "CASINO":
		# Lines of light up its corners and round its top.
		for fltX: float in [-1.0, 1.0]:
			for fltZ: float in [-1.0, 1.0]:
				turned_box(objTool, trnAt, Vector3(fltX * vc3Size.x * 0.5, vc3Size.y * 0.5, fltZ * vc3Size.z * 0.5), Vector3(0.3, vc3Size.y, 0.3), COL_GOLD, Part.UNDERGLOW)
			turned_box(objTool, trnAt, Vector3(0.0, vc3Size.y - 0.4, fltX * (vc3Size.z * 0.5 + 0.05)), Vector3(vc3Size.x, 0.3, 0.2), COL_GOLD, Part.UNDERGLOW)
			turned_box(objTool, trnAt, Vector3(fltX * (vc3Size.x * 0.5 + 0.05), vc3Size.y - 0.4, 0.0), Vector3(0.2, 0.3, vc3Size.z), COL_GOLD, Part.UNDERGLOW)
	elif strSign == "PIZZA":
		# A slice as large as a car stands on its roof, towards the middle.
		var trnSlice: Transform3D = trnAt * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, vc3Size.y + 3.2, fltFront - 1.0))
		prism(objTool, trnSlice, [Vector2(-2.6, -2.2), Vector2(2.6, -2.2), Vector2(0.0, 2.6)], -0.25, 0.25, "f")
		for vc2At: Vector2 in [Vector2(-0.9, -1.1), Vector2(0.9, -0.9), Vector2(0.0, 0.7)]:
			turned_box(objTool, trnSlice, Vector3(vc2At.x, 0.0, vc2At.y), Vector3(0.8, 0.62, 0.8), COL_RED, Part.UNDERGLOW)
		turned_box(objTool, trnSlice, Vector3(0.0, 0.0, -2.4), Vector3(5.6, 0.7, 0.7), COL_WOOD.lightened(0.25))


## The square in the middle: trees, benches and lamp posts round the foot of the mast.
static func _square(objTool: SurfaceTool, arrSolid: Array[Array]) -> void:
	for intI: int in range(8):
		var trnAt: Transform3D = out_at(float(intI) + 0.5, 0.0)
		if intI % 2 == 0:
			_tree(objTool, arrSolid, trnAt * Vector3(0.0, 0.0, -11.5), 1.1)
			for fltX: float in [-2.2, 2.2]:
				_solid_box(objTool, arrSolid, trnAt, Vector3(fltX, 0.23, -11.5), Vector3(0.6, 0.46, 2.6), COL_WOOD)
		else:
			bar(objTool, trnAt * Vector3(0.0, 0.0, -14.0), trnAt * Vector3(0.0, 4.6, -14.0), 0.18, COL_STEEL)
			turned_box(objTool, trnAt, Vector3(0.0, 4.7, -14.0), Vector3(1.0, 0.25, 1.0), COL_WARM, Part.UNDERGLOW)
			_solid(arrSolid, trnAt * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.3, -14.0)), Vector3(0.3, 4.6, 0.3))


# ---------------------------------------------------------------- what holds it up

## A balloon with its mouth at the bottom: rings of colour with a lit one round its middle. vc3At is its middle.
static func _balloon(objTool: SurfaceTool, arrSolid: Array[Array], vc3At: Vector3, fltRound: float, strA: String, strB: String) -> void:
	var trnDown: Transform3D = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), vc3At) # Its z is down.
	var arrProfile: Array = [[-fltRound, 0.0, strA]]
	for intI: int in range(1, 9):
		var fltTurn: float = PI * 0.5 * float(intI) / 6.0
		arrProfile.append([-cos(fltTurn) * fltRound, sin(fltTurn) * fltRound, "l" if intI == 6 else strA if intI % 2 == 0 else strB])
		if intI == 6:
			arrProfile.append([fltRound * 0.035, fltRound, strB])
	arrProfile.append([fltRound * 1.02, fltRound * 0.46, strB])
	arrProfile.append([fltRound * 1.3, fltRound * 0.17, "f"])
	arrProfile.append([fltRound * 1.3, 0.0])
	lathe(objTool, trnDown, arrProfile, 20)
	var shpBall: SphereShape3D = SphereShape3D.new()
	shpBall.radius = fltRound
	arrSolid.append([shpBall, Transform3D(Basis.IDENTITY, vc3At)])


static func _balloons(objTool: SurfaceTool, arrSolid: Array[Array]) -> void:
	# The mast they are tied to, with stairs of lamps up it.
	var trnUp: Transform3D = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	lathe(objTool, trnUp, [[-54.0, 0.0, "m"], [-54.0, 0.9, "m"], [-12.0, 1.5, "m"], [-4.0, 2.4, "m"], [0.0, 3.4, "m"], [0.0, 0.0]], 10)
	_solid(arrSolid, Transform3D(Basis.IDENTITY, Vector3(0.0, 27.0, 0.0)), Vector3(3.6, 54.0, 3.6))
	for fltY: float in [6.0, 14.0, 22.0, 30.0, 38.0, 46.0]:
		var fltThick: float = lerpf(1.95, 1.0, fltY / 54.0)
		lathe(objTool, Transform3D(trnUp.basis, Vector3(0.0, fltY, 0.0)), [[-0.25, 0.0, "l"], [-0.25, fltThick + 0.15, "l"], [0.25, fltThick + 0.15, "l"], [0.25, 0.0]], 10)
	_balloon(objTool, arrSolid, Vector3(0.0, FLT_BIG_HIGH, 0.0), FLT_BIG, "a", "w")
	var arrPairs: Array[Array] = [["c", "w"], ["b", "w"], ["a", "b"], ["c", "w"], ["b", "w"], ["a", "b"]]
	for intI: int in range(INT_BALLOONS):
		var vc3Out: Vector3 = way(8.0 * (float(intI) + 0.5) / float(INT_BALLOONS))
		var vc3At: Vector3 = vc3Out * VC3_BALLOON.x + Vector3(0.0, VC3_BALLOON.y + 3.0 * float(intI % 2), 0.0)
		_balloon(objTool, arrSolid, vc3At, VC3_BALLOON.z, arrPairs[intI][0], arrPairs[intI][1])
		var vc3Mouth: Vector3 = vc3At + Vector3(0.0, -VC3_BALLOON.z * 1.28, 0.0)
		bar(objTool, vc3Mouth, Vector3(0.0, 30.0, 0.0) + vc3Out, 0.35, COL_CABLE)
		for fltAside: float in [-0.35, 0.35]:
			bar(objTool, vc3Mouth, vc3Out.rotated(Vector3.UP, fltAside) * (FLT_DECK - 0.6), 0.22, COL_CABLE)
		bar(objTool, vc3Mouth, Vector3(0.0, FLT_BIG_HIGH - FLT_BIG * 1.25, 0.0), 0.3, COL_CABLE)


## Under it: girders in to a keel, with lights, so that it has something to show from the streets.
static func _under(objTool: SurfaceTool) -> void:
	var trnDown: Transform3D = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	lathe(objTool, trnDown, [[FLT_THICK, 0.0, "t"], [FLT_THICK, 24.0, "t"], [7.0, 20.0, "m"], [7.6, 20.0, "l"], [8.2, 19.2, "t"], [12.0, 11.0, "m"], [12.5, 10.7, "f"], [13.0, 10.2, "t"], [17.0, 3.0, "m"], [18.0, 0.0]], 16)
	for intI: int in range(16):
		var trnOut: Transform3D = out_at(float(intI) * 0.5, 0.0)
		bar(objTool, trnOut * Vector3(0.0, -FLT_THICK, -FLT_DECK + 2.0), trnOut * Vector3(0.0, -8.0, -18.0), 0.9, COL_STEEL)
		turned_box(objTool, trnOut, Vector3(0.0, -FLT_THICK - 0.1, -33.0), Vector3(0.35, 0.2, 14.0), COL_WARM, Part.UNDERGLOW)


## One of the fans under the rim, hung from it on two arms: blades that turn in a ring.
static func _fan(matIn: ShaderMaterial) -> ArrayMesh:
	var objTool: SurfaceTool = _begin()
	var trnDown: Transform3D = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	lathe(objTool, trnDown, [[0.9, 3.5, "t"], [-0.9, 3.5, "m"], [-1.1, 3.8, "a"], [-0.5, 4.2, "a"], [0.6, 4.1, "t"], [0.9, 3.9, "l"], [0.9, 3.5]], 16)
	lathe(objTool, trnDown, [[-0.7, 0.0, "m"], [-0.5, 0.6, "t"], [0.7, 0.5, "t"], [1.0, 0.0]], 8)
	for intI: int in range(2):
		turned_box(objTool, Transform3D(Basis(Vector3.UP, PI * (0.25 + 0.5 * float(intI))), Vector3(0.0, -0.5, 0.0)), Vector3.ZERO, Vector3(7.2, 0.16, 0.22), COL_STEEL)
	for intI: int in range(7):
		turned_box(objTool, Transform3D(Basis(Vector3.UP, TAU * float(intI) / 7.0) * Basis(Vector3.RIGHT, 0.3), Vector3.ZERO), Vector3(1.9, 0.0, 0.0), Vector3(2.8, 0.05, 0.75), COL_STEEL, Part.SPIN)
	for fltX: float in [-2.4, 2.4]:
		bar(objTool, Vector3(fltX, 0.3, 2.9), Vector3(fltX, 3.2, 5.2), 0.5, COL_STEEL)
	objTool.generate_normals()
	# For each point of the blades how far it is from their hub (traffic.gdshader).
	var arrData: Array = objTool.commit_to_arrays()
	OwnMeshes.note_hub(arrData[Mesh.ARRAY_VERTEX], arrData[Mesh.ARRAY_TEX_UV], arrData[Mesh.ARRAY_TEX_UV2])
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrData)
	mshOut.surface_set_material(0, matIn)
	return mshOut


## What is seen from across the city.
static func _lamps(objTool: SurfaceTool) -> void:
	for intI: int in range(48):
		var fltEighths: float = float(intI) / 6.0
		var fltOff: float = absf(fltEighths - roundf(fltEighths)) * PI * 0.25
		FarLook.add_lamp(objTool, way(fltEighths) * (FLT_DECK / cos(fltOff) + 0.3) + Vector3(0.0, -0.4, 0.0), 0.5, COL_WARM)
	for intI: int in range(INT_BALLOONS):
		var vc3At: Vector3 = way(8.0 * (float(intI) + 0.5) / float(INT_BALLOONS)) * VC3_BALLOON.x + Vector3(0.0, VC3_BALLOON.y + 3.0 * float(intI % 2), 0.0)
		FarLook.add_lamp(objTool, vc3At + Vector3(0.0, VC3_BALLOON.z + 0.6, 0.0), 1.0, COL_RED, true)
	FarLook.add_lamp(objTool, Vector3(0.0, FLT_BIG_HIGH + FLT_BIG + 0.8, 0.0), 1.4, COL_RED, true)
	FarLook.add_lamp(objTool, Vector3(0.0, -18.5, 0.0), 1.2, COL_RED, true)
	for intEighth: int in ARR_MASTS:
		FarLook.add_lamp(objTool, way(float(intEighth)) * FLT_MAST + Vector3(0.0, FLT_NOSE + 1.6, 0.0), 0.8, COL_RED, true)
	for fltX: float in [-1.0, 1.0]:
		FarLook.add_lamp(objTool, Vector3(fltX * FLT_BRIDGE, 1.5, -SkyTownPlace.FLT_PIER), 0.5, COL_MINT)
