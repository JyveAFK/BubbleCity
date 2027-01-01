extends SceneTree
## Draws the texture sheet that comes with the game (SharedSheet.STR_DEFAULT): plain shapes in flat colours, laid out so that the places in
## sheet_layout.tres, and the UVs of models made for a bought sheet with the same layout, land on the same kind of thing. It is all drawn here,
## from numbers: it reads no picture. No normal map.
## Run after a change: godot --headless --path . -s tools/make_default_sheet.gd

## Places are in pixels of a 4096 picture, as in sheet_layout.tres.
const INT_SIZE: int = 4096
## SharedSheet.STR_DEFAULT: written out, as a tool runs before the game's scripts are ready.
const STR_FOLDER: String = "res://game/world/materials/default_sheet"
const COL_GAP: Color = Color("24292e")
const COL_RED: Color = Color("aa2b25")
const COL_YELLOW: Color = Color("e3a22e")
const COL_STEEL: Color = Color("9ea4aa")
const COL_PLATE: Color = Color("969ca4")
const COL_RIVET: Color = Color("bfc3c6")
const COL_WOOD: Color = Color("bc8d5a")
const COL_CREAM: Color = Color("ebe1c8")
const COL_WHITE: Color = Color("ece8e0")
## How metallic and how rough each kind of stuff is.
const VC2_PAINT: Vector2 = Vector2(0.0, 0.35)
const VC2_METAL: Vector2 = Vector2(0.9, 0.35)
const VC2_STONE: Vector2 = Vector2(0.0, 0.75)
const VC2_WOOD: Vector2 = Vector2(0.0, 0.55)
const VC2_DULL: Vector2 = Vector2(0.0, 0.6)
const VC2_RUBBER: Vector2 = Vector2(0.0, 0.8)
const VC2_GLASS: Vector2 = Vector2(0.9, 0.02)

## Columns of colour that go from one to another downwards, for small parts of models: the place, how many steps, then the colours at the
## top and at the bottom, as three-letter codes.
const ARR_SWATCHES: Array[Array] = [
	[Rect2(957, 2053, 1083, 441), 5, "ca6 796 8b7 58b 78b 559 66a 969 b7b 967 b78 955 d76 b56 a65 c76 865 a76 d95 ca6 796 8b7 575 696 698 7ba 699 69c 7ab cee ccb ccc 889 a75 854 533 777 ccc",
		"663 342 353 235 335 224 325 424 535 423 533 422 722 522 532 642 432 442 874 663 342 353 232 343 244 355 234 235 345 78a 555 666 444 211 211 111 222 222"],
	[Rect2(0, 2498, 786, 706), 7, "ca8 875 ca7 ba9 cb8 a98 dca 667 9aa baa 9aa 999 bbc ad7 7a6 9c7 bc9 787",
		"443 322 532 543 443 555 876 222 334 555 334 555 777 452 232 352 453 232"],
	[Rect2(788, 2498, 1256, 256), 3, "833 975 da4 543 477 e83 da4 864 a58 69c 6aa 333 433 996 ad5 8a5 95a 8a5 ca5 985 e83 b85 ca5 843 444 833 774 333 459 333 666 235 422 333 875 433 ca8 78b da4 864 955 b97 bbc 996 753 95a 774 da4",
		"622 654 a73 322 244 b52 a73 542 725 357 488 111 222 465 7a3 453 535 573 983 654 b52 863 883 522 223 622 553 111 235 111 444 123 211 111 554 222 975 559 a73 543 533 864 9aa 465 532 535 553 a73"],
	[Rect2(788, 2790, 1256, 42), 1, "998 987 877 b85 a74 863 999 888 777 999 888 777 976 754 644 b84 764 653 998 987 877 555 654 543 999 888 777 ba8 987 876 975 653 543 965 754 644", ""],
	[Rect2(788, 2836, 130, 364), 4, "c85 c95 b64 da6", "864 965 533 c85"],
	[Rect2(918, 2964, 618, 238), 3, "999 998 c96 9ab bbc 999 965 975 976 875 444 556 555 b85", "777 877 b84 778 9aa 777 644 654 465 543 333 333 543 863"],
	[Rect2(0, 3204, 164, 130), 1, "eba", ""],
	[Rect2(0, 3277, 170, 177), 1, "fca", ""],
	[Rect2(0, 3454, 148, 116), 3, "b85 865", "975 644"],
	[Rect2(164, 3204, 72, 130), 1, "c95", ""],
	[Rect2(164, 3277, 72, 56), 2, "543", "332"],
	[Rect2(164, 3333, 108, 234), 1, "522 a86 222", ""],
	[Rect2(236, 3204, 64, 75), 1, "333", ""],
	[Rect2(236, 3277, 168, 56), 2, "c96 c96 233 a54 a54", "a75 a75 222 843 843"],
	[Rect2(404, 3204, 160, 576), 6, "954 468 775 c96", "743 435 465 a78"],
	[Rect2(564, 3204, 1057, 242), 3, "954 579 594 a93 a73 759 a48 798 89a c9b bba 444 675 775 664 884 775 974 544 888 943 da5 cab e83",
		"632 357 363 862 852 437 725 565 567 968 877 223 665 764 544 877 665 544 333 764 654 a99 998 655"],
	[Rect2(564, 3446, 1057, 244), 3, "985 654 a75 544 632 bbc 444 899 833 367 774 da4 665 665 555 888 964 876 765 cb9 ba8 876 785 875",
		"654 432 753 433 422 888 333 566 622 245 553 a73 444 444 443 555 643 544 543 986 875 544 554 553"],
]
## Blocks that glow: the place, steps down, the colours on the sheet, and the light they give at the top and the bottom.
const ARR_GLOWS: Array[Array] = [
	[Rect2(788, 2755, 1256, 34), 1, "b71 b71 6aa 493 ab3 ab3 911 db9 a35 da4 687 63a", "b71 b71 6aa 493 ab3 ab3 911 db9 a35 da4 687 63a", ""],
	[Rect2(0, 3570, 144, 36), 1, "fff f11 fb1 4f1", "fff f00 fb0 3f0", ""],
	[Rect2(0, 3606, 234, 44), 1, "d2a 24d dc2 e72", "000", ""],
	[Rect2(0, 3654, 407, 304), 6, "932 26a 493 b91 b71 53a a28 687 6aa b8b aaa 334", "d32 28e 4d4 d91 d81 42d d1a 4d8 4dc d4c dba ddd", "100 012 020 110 110 001 101 011 011 101 111 111"],
	[Rect2(170, 3332, 102, 218), 5, "d32 e83 fa2", "d32 e83 fa2", "210 210 210"],
]

var imgColour: Image = null
var imgMetal: Image = null
var imgRough: Image = null
var imgGlow: Image = null


func _init() -> void:
	imgColour = Image.create_empty(INT_SIZE, INT_SIZE, false, Image.FORMAT_RGB8)
	imgGlow = Image.create_empty(INT_SIZE, INT_SIZE, false, Image.FORMAT_RGB8)
	imgMetal = Image.create_empty(INT_SIZE, INT_SIZE, false, Image.FORMAT_L8)
	imgRough = Image.create_empty(INT_SIZE, INT_SIZE, false, Image.FORMAT_L8)
	_block(Rect2(0, 0, INT_SIZE, INT_SIZE), Color("707070"), VC2_DULL)
	_swatches()
	_top()
	_panels()
	_middle()
	_signs()
	_bottom()
	_save(imgColour, "default_colour", 1)
	_save(imgGlow, "default_glow", 2)
	_save(imgMetal, "default_metallic", 2)
	_save(imgRough, "default_roughness", 2)
	quit()


func _save(imgOut: Image, strName: String, intHalves: int) -> void:
	for intI: int in range(intHalves):
		imgOut.shrink_x2()
	var strPath: String = STR_FOLDER.path_join(strName + ".png")
	DirAccess.make_dir_recursive_absolute(strPath.get_base_dir())
	var intError: int = imgOut.save_png(strPath)
	print("%s %d x %d%s" % [strPath, imgOut.get_width(), imgOut.get_height(), "" if intError == OK else " NOT SAVED"])


# ---------------------------------------------------------------- shapes

func _box(rctAt: Rect2, colFill: Color) -> void:
	imgColour.fill_rect(Rect2i(rctAt), colFill)


## How metallic and rough a place is.
func _stuff(rctAt: Rect2, vc2Stuff: Vector2) -> void:
	imgMetal.fill_rect(Rect2i(rctAt), Color(vc2Stuff.x, vc2Stuff.x, vc2Stuff.x))
	imgRough.fill_rect(Rect2i(rctAt), Color(vc2Stuff.y, vc2Stuff.y, vc2Stuff.y))


func _block(rctAt: Rect2, colFill: Color, vc2Stuff: Vector2) -> void:
	_box(rctAt, colFill)
	_stuff(rctAt, vc2Stuff)


func _disc(vc2At: Vector2, fltRadius: float, colFill: Color) -> void:
	for intY: int in range(-int(fltRadius), int(fltRadius) + 1):
		var fltHalf: float = sqrt(maxf(fltRadius * fltRadius - float(intY * intY), 0.0))
		_box(Rect2(roundf(vc2At.x - fltHalf), vc2At.y + float(intY), roundf(fltHalf * 2.0), 1), colFill)


## A bar between two places, kept inside rctIn. It must go down or up: its width is measured sideways.
func _bar(vc2From: Vector2, vc2To: Vector2, fltWide: float, colFill: Color, rctIn: Rect2) -> void:
	for intY: int in range(int(minf(vc2From.y, vc2To.y)), int(maxf(vc2From.y, vc2To.y))):
		var fltX: float = remap(float(intY), vc2From.y, vc2To.y, vc2From.x, vc2To.x)
		_box(Rect2(roundf(fltX - fltWide * 0.5), intY, fltWide, 1).intersection(rctIn), colFill)


## Slanting stripes.
func _stripes(rctAt: Rect2, colOne: Color, colTwo: Color, fltWide: float) -> void:
	_box(rctAt, colOne)
	var fltX: float = rctAt.position.x - rctAt.size.y
	while fltX < rctAt.end.x + fltWide:
		_bar(Vector2(fltX, rctAt.end.y), Vector2(fltX + rctAt.size.y, rctAt.position.y), fltWide, colTwo, rctAt)
		fltX += fltWide * 2.0


## A sheet screwed down at its corners, and along its edges if it is long.
func _plate(rctAt: Rect2, colFill: Color, fltRivet: float = 8.0, fltEdge: float = 3.0) -> void:
	var rctIn: Rect2 = rctAt.grow(-fltEdge)
	_box(rctIn, colFill)
	var fltIn: float = fltRivet * 2.2
	var intAcross: int = maxi(roundi(rctIn.size.x / 260.0), 1)
	for intI: int in range(intAcross + 1):
		for fltY: float in [rctIn.position.y + fltIn, rctIn.end.y - fltIn]:
			_disc(Vector2(roundf(lerpf(rctIn.position.x + fltIn, rctIn.end.x - fltIn, float(intI) / float(intAcross))), roundf(fltY)), fltRivet, COL_RIVET)


## Plates in rows, each row cut at shares of the width, so that the whole repeats without a seam.
func _rows(rctAt: Rect2, colFill: Color, arrHeights: Array[float], arrCuts: Array[Array]) -> void:
	_box(rctAt, COL_GAP)
	var fltY: float = 0.0
	for intRow: int in range(arrHeights.size()):
		var fltX: float = 0.0
		for fltTo: float in arrCuts[intRow] + [1.0]:
			_plate(Rect2((rctAt.position + Vector2(fltX, fltY) * rctAt.size).round(), (Vector2(fltTo - fltX, arrHeights[intRow]) * rctAt.size).round()), colFill)
			fltX = fltTo
		fltY += arrHeights[intRow]


func _slats(rctAt: Rect2, intCount: int, colFrame: Color, colGap: Color) -> void:
	_box(rctAt, colFrame)
	var fltStep: float = (rctAt.size.y - 24.0) / float(intCount)
	for intI: int in range(intCount):
		_box(Rect2(rctAt.position.x + 20.0, roundf(rctAt.position.y + 12.0 + fltStep * (float(intI) + 0.25)), rctAt.size.x - 40.0, roundf(fltStep * 0.5)), colGap)


## Boards side by side, upright, each a little lighter or darker.
func _boards(rctAt: Rect2, intCount: int, colFill: Color) -> void:
	var fltWide: float = rctAt.size.x / float(intCount)
	for intI: int in range(intCount):
		var rctBoard: Rect2 = Rect2(roundf(rctAt.position.x + fltWide * float(intI)), rctAt.position.y, ceilf(fltWide), rctAt.size.y)
		var colBoard: Color = colFill.lightened(0.12 * float((intI * 5) % 7) / 6.0).darkened(0.16 * float((intI * 3) % 5) / 4.0)
		_box(rctBoard, colBoard)
		for intLine: int in range(3):
			_box(Rect2(rctBoard.position.x + roundf(fltWide * (0.25 + 0.22 * float(intLine))), rctBoard.position.y, 2, rctBoard.size.y), colBoard.darkened(0.08))
		_box(Rect2(rctBoard.position.x, rctBoard.position.y, 4, rctBoard.size.y), colFill.darkened(0.5))


## A sign with nothing on it but an edge and bars where the words would be.
func _sign(rctAt: Rect2, colFill: Color, colMark: Color, intBars: int) -> void:
	_box(rctAt, colMark)
	_box(rctAt.grow(-5.0), colFill)
	_box(rctAt.grow(-10.0), colFill)
	var fltStep: float = rctAt.size.y / float(intBars + 1)
	for intI: int in range(intBars):
		_box(Rect2(rctAt.position.x + rctAt.size.x * 0.18, roundf(rctAt.position.y + fltStep * (float(intI) + 0.8)), roundf(rctAt.size.x * (0.64 if intI % 2 == 0 else 0.44)), roundf(fltStep * 0.4)), colMark)


# ---------------------------------------------------------------- what is where

func _top() -> void:
	_block(Rect2(0, 0, 3280, 400), COL_GAP, VC2_PAINT)
	# Beams, with a girder between them.
	var colBeam: Color = Color("9d917b")
	_box(Rect2(0, 0, 1948, 264), colBeam)
	_box(Rect2(0, 52, 1948, 24), colBeam.darkened(0.45))
	_box(Rect2(0, 180, 1948, 84), colBeam.darkened(0.55))
	for intI: int in range(10):
		var fltX: float = 194.2 * float(intI)
		var rctGirder: Rect2 = Rect2(0, 180, 1942, 84)
		_bar(Vector2(fltX, 180), Vector2(fltX + 194.2, 264), 46, colBeam.lightened(0.15), rctGirder)
		_bar(Vector2(fltX + 194.2, 180), Vector2(fltX, 264), 46, colBeam.lightened(0.15), rctGirder)
		_box(Rect2(roundf(fltX) + 85, 180, 24, 84), colBeam)
	_box(Rect2(0, 264, 1948, 40), colBeam)
	for fltY: float in [304.0, 372.0]:
		_block(Rect2(0, fltY, 1948, 32), COL_STEEL, VC2_METAL)
	# A crate, a bare plate and planks.
	_stuff(Rect2(1950, 0, 1310, 384), VC2_WOOD)
	_boards(Rect2(1960, 20, 284, 312), 5, COL_WOOD)
	for fltY: float in [20.0, 156.0, 292.0]:
		_box(Rect2(1960, fltY, 284, 40), COL_WOOD.lightened(0.2))
	_block(Rect2(2244, 20, 166, 318), Color("aab2ba"), VC2_METAL)
	_boards(Rect2(2410, 8, 844, 367), 2, COL_WOOD)
	_boards(Rect2(2422, 8, 797, 367), 16, COL_WOOD)
	# Old plates.
	_block(Rect2(3272, 0, 824, 1040), COL_GAP, Vector2(0.3, 0.6))
	for arrEach: Array in [[3280, 0, 488, 388, "925e3e"], [3768, 0, 328, 520, "746066"], [3280, 388, 212, 350, "746066"], [3492, 388, 276, 350, "925e3e"],
			[3768, 520, 328, 270, "a66e4a"], [3280, 738, 350, 302, "a66e4a"], [3630, 738, 138, 302, "6f4d37"], [3768, 790, 328, 250, "746066"], [3600, 50, 300, 260, "7c744e"]]:
		_plate(Rect2(arrEach[0], arrEach[1], arrEach[2], arrEach[3]), Color(arrEach[4] as String))


func _panels() -> void:
	_block(Rect2(0, 396, 3272, 644), COL_GAP, VC2_PAINT)
	# The middle of each is the part that repeats (sheet_layout.tres), with its seams on that part's edges.
	_rows(Rect2(0, 447, 993, 567), COL_RED, [0.46, 0.54], [[0.3, 0.72], [0.5]])
	_rows(Rect2(993, 447, 939, 567), COL_RED, [0.44, 0.56], [[0.36], [0.24, 0.68]])
	_rows(Rect2(1964, 447, 915, 556), COL_YELLOW, [0.56, 0.44], [[0.42, 0.74], [0.3]])
	for arrEach: Array in [[0, 1932, COL_RED], [1944, 964, COL_YELLOW]]:
		_box(Rect2(arrEach[0], 400, arrEach[1], 42), arrEach[2] as Color)
		_box(Rect2(arrEach[0], 1019, arrEach[1], 16), arrEach[2] as Color)
	_box(Rect2(2916, 396, 350, 644), COL_RED)


func _middle() -> void:
	# Bare steel, with a hatch, a vent and a warning strip on it.
	_block(Rect2(0, 1040, 950, 1456), COL_STEEL, VC2_METAL)
	for intRow: int in range(4):
		var fltY: float = 1079.0 + 344.0 * float(intRow)
		_box(Rect2(0, fltY, 560, 4), COL_STEEL.darkened(0.25))
		_box(Rect2(0, fltY + 4.0, 560, 3), COL_STEEL.lightened(0.2))
		for fltX: float in [70.0, 205.0, 340.0, 475.0]:
			_disc(Vector2(19.0 + fltX, fltY + 24.0), 6, COL_RIVET)
	_box(Rect2(576, 1076, 296, 278), COL_PLATE.darkened(0.25))
	_stripes(Rect2(596, 1096, 256, 238), COL_YELLOW, COL_GAP, 36)
	_box(Rect2(624, 1124, 200, 182), COL_RIVET)
	_slats(Rect2(648, 1394, 180, 220), 9, COL_PLATE.darkened(0.2), COL_GAP)
	_stripes(Rect2(896, 1116, 38, 646), COL_YELLOW, COL_GAP, 40)
	_stuff(Rect2(896, 1116, 38, 646), VC2_PAINT)
	# Red, with covers and vents.
	_block(Rect2(950, 1040, 1012, 1012), COL_RED, VC2_PAINT)
	for rctCover: Rect2 in [Rect2(1010, 1096, 112, 126), Rect2(1210, 1096, 180, 126), Rect2(1750, 1092, 126, 92), Rect2(1728, 1238, 172, 110),
			Rect2(1032, 1428, 190, 196), Rect2(1310, 1436, 332, 184)]:
		_stuff(rctCover, VC2_METAL)
		_box(rctCover, COL_PLATE.darkened(0.3))
		_plate(rctCover, COL_PLATE, 6)
	for rctVent: Rect2 in [Rect2(1484, 1082, 168, 204), Rect2(1034, 1696, 292, 126)]:
		_stuff(rctVent, VC2_METAL)
		_slats(rctVent, 9 if rctVent.size.y > 150.0 else 5, COL_PLATE.darkened(0.25), COL_GAP)
	# The glass is the dark slot here (rctGlass).
	_block(Rect2(1030, 1280, 334, 88), COL_PLATE.darkened(0.15), VC2_METAL)
	_block(Rect2(1050, 1296, 228, 40), Color("111215"), VC2_GLASS)
	for vc2Round: Vector2 in [Vector2(1722, 1770), Vector2(1512, 1945)]:
		_stuff(Rect2(vc2Round - Vector2(50, 50), Vector2(100, 100)), VC2_METAL)
		_disc(vc2Round, 60, COL_PLATE.darkened(0.25))
		_disc(vc2Round, 46, COL_GAP)
		for intI: int in range(-1, 2):
			_box(Rect2(vc2Round.x - 40.0, vc2Round.y - 5.0 + 24.0 * float(intI), 80, 10), COL_PLATE)
	for vc2Bolt: Vector2 in [Vector2(1500, 1362), Vector2(1616, 1362), Vector2(1766, 1428), Vector2(1766, 1530), Vector2(1766, 1632)]:
		_disc(vc2Bolt, 20, COL_RIVET)
	for fltY: float in [1870.0, 1998.0]:
		_box(Rect2(1234, fltY, 144, 16), COL_GAP)
	_box(Rect2(1234, 1930, 144, 20), COL_GAP)
	_box(Rect2(1234, 1934, 144, 12), Color("96f0ea"))
	_slats(Rect2(1662, 1878, 232, 128), 5, Color("b0703a"), Color("d99a5a"))
	# Lattice girders, and blue ones.
	_block(Rect2(1962, 1040, 1240, 236), Color("444b55"), VC2_PAINT)
	for fltY: float in [1040.0, 1244.0]:
		_block(Rect2(1962, fltY, 1240, 34), Color("70777f"), VC2_METAL)
	for intI: int in range(8):
		var fltX: float = 1970.0 + 155.0 * float(intI)
		var rctLattice: Rect2 = Rect2(1962, 1074, 1240, 170)
		var colPipe: Color = Color("acb1b6") if intI < 5 else COL_YELLOW
		_bar(Vector2(fltX, 1074), Vector2(fltX + 155.0, 1244), 34, colPipe, rctLattice)
		_box(Rect2(fltX, 1074, 20, 170).intersection(rctLattice), colPipe)
	_block(Rect2(3202, 1040, 894, 372), Color("364456"), VC2_PAINT)
	for rctGirder: Rect2 in [Rect2(3202, 1040, 78, 290), Rect2(3202, 1164, 894, 60), Rect2(3712, 1040, 86, 372), Rect2(4000, 1040, 90, 372)]:
		_box(rctGirder, Color("2c5c96"))
	for fltX: float in [3724.0, 3786.0, 4012.0, 4078.0]:
		for intI: int in range(8):
			_disc(Vector2(fltX, 1062.0 + 46.0 * float(intI)), 5, Color("6f9cc8"))
	# Sheets in many colours.
	_block(Rect2(1962, 1276, 1000, 464), COL_GAP, VC2_PAINT)
	var arrTones: Array[String] = ["d07a34", "7c744e", "aa2b25", "c0966c", "aa2b25", "7c744e", "6c9ac6", "aa2b25", "7c744e", "6c2229", "aa2b25", "aa2b25", "6c9ac6", "7c744e"]
	for intI: int in range(14):
		var bolUp: bool = intI < 7
		_plate(Rect2(1962 + 112 * (intI if bolUp else intI - 7) as float, 1284 if bolUp else 1540, 112 if bolUp else 131, 256 if bolUp else 196), Color(arrTones[intI]), 5, 2)
	_plate(Rect2(2750, 1276, 212, 448), COL_YELLOW, 6, 2)
	# Concrete, in slabs.
	var colConcrete: Color = Color("b2afa8")
	_block(Rect2(2962, 1312, 766, 614), Color("a09d96"), VC2_STONE)
	_box(Rect2(3157, 1419, 544, 500), colConcrete)
	for rctSlab: Rect2 in [Rect2(3197, 1459, 264, 230), Rect2(3461, 1459, 200, 230), Rect2(3197, 1689, 164, 190), Rect2(3361, 1689, 300, 190)]:
		_box(rctSlab, colConcrete.darkened(0.16))
		_box(rctSlab.grow(-3.0), colConcrete.lightened(0.05 if int(rctSlab.size.x) % 8 == 0 else 0.0))
	_block(Rect2(3576, 1926, 520, 216), colConcrete, VC2_STONE)
	# Tread plate: short ridges, leaning one way and the other.
	_block(Rect2(3712, 1412, 384, 514), Color("70777f"), VC2_METAL)
	_box(Rect2(3729, 1425, 331, 485), Color("70777f"))
	for intPlate: int in range(4):
		@warning_ignore("integer_division")
		var rctPlate: Rect2 = Rect2(3729.0 + 165.5 * float(intPlate % 2), 1425.0 + 242.5 * float(intPlate / 2), 165.5, 242.5).grow(-5.0)
		_box(rctPlate, Color("acb1b6"))
		for intRow: int in range(8):
			for intColumn: int in range(5):
				var vc2At: Vector2 = rctPlate.position + Vector2(17.0 + 30.0 * float(intColumn), 18.0 + 28.0 * float(intRow))
				var fltLean: float = 9.0 if (intRow + intColumn) % 2 == 0 else -9.0
				_bar(vc2At + Vector2(-fltLean, -8), vc2At + Vector2(fltLean, 8), 7, Color("c6cacd"), rctPlate)
	# Cabinets.
	_block(Rect2(1962, 1740, 774, 406), Color("70777f"), VC2_PAINT)
	for intI: int in range(3):
		var fltX: float = 1990.0 + 119.0 * float(intI)
		_box(Rect2(fltX, 1752, 119, 44), COL_GAP)
		for arrDoor: Array in [[1806, 190], [1996, 100]]:
			var rctDoor: Rect2 = Rect2(fltX, arrDoor[0], 119, arrDoor[1])
			_box(rctDoor, Color("59616a"))
			_box(rctDoor.grow(-6.0), Color("c8ccd0"))
			_box(Rect2(rctDoor.end.x - 30.0, rctDoor.get_center().y - 14.0, 10, 28), Color("7d858d"))
	_box(Rect2(2368, 1786, 214, 156), Color("e2d2b4"))
	_box(Rect2(2596, 1786, 126, 70), Color("e2d2b4"))
	_box(Rect2(2368, 1958, 214, 180), Color("3e704e"))
	_box(Rect2(2596, 1868, 126, 270), Color("3e704e"))
	# Plain squares.
	_block(Rect2(2736, 1722, 422, 210), COL_GAP, VC2_PAINT)
	_block(Rect2(2736, 1932, 840, 210), COL_GAP, VC2_PAINT)
	for intI: int in range(4):
		_box(Rect2(2739 + 210 * intI, 1935, 204, 200), COL_RED)
		if intI < 2:
			_box(Rect2(2739 + 210 * intI, 1725, 204, 204), COL_YELLOW)


func _signs() -> void:
	_block(Rect2(2042, 2146, 2054, 1034), COL_RED, VC2_PAINT)
	_stripes(Rect2(2072, 2170, 860, 80), COL_RED, COL_WHITE, 62)
	_box(Rect2(2072, 2284, 890, 28), COL_WHITE)
	_box(Rect2(2072, 2340, 890, 60), COL_WHITE)
	for arrEach: Array in [[2072, 2512, 366, 122, 2], [2476, 2516, 214, 104, 3], [2714, 2512, 228, 122, 2], [2078, 2662, 346, 158, 3], [2704, 2678, 252, 122, 2]]:
		_sign(Rect2(arrEach[0], arrEach[1], arrEach[2], arrEach[3]), COL_WHITE, Color("6b4f3c"), arrEach[4])
	for intI: int in range(6):
		var vc2At: Vector2 = Vector2(3420.0 + 190.0 * float(intI % 3), 2236.0 if intI < 3 else 2400.0)
		_disc(vc2At, 50, [Color("f4c430"), Color("d9562b"), Color("7fb52e"), Color("f4c430"), Color("f4c430"), Color("f4c430")][intI] as Color)
	for arrEach: Array in [[2996, 2572, 296, 180, "1f3c7a"], [3360, 2562, 336, 182, "de6420"], [3746, 2592, 316, 160, "1f8a57"], [3034, 2786, 186, 106, "8a3a9c"], [3356, 2752, 298, 120, "e9a21f"],
			[3762, 2766, 248, 110, "dd4f86"], [3180, 2904, 146, 160, "d9382e"], [3394, 2918, 306, 128, "2c333b"], [3764, 2906, 268, 100, "3d5f78"]]:
		_sign(Rect2(arrEach[0], arrEach[1], arrEach[2], arrEach[3]), Color(arrEach[4] as String), COL_WHITE, 2)
	# Signs for the road, without words.
	_block(Rect2(2998, 3180, 1098, 916), Color("d0cabb"), VC2_PAINT)
	for intI: int in range(8):
		@warning_ignore("integer_division")
		var rctPlateOn: Rect2 = Rect2(3000 + 230 * (intI % 2), 3184 + 108 * (intI / 2), 224, 102)
		@warning_ignore("integer_division")
		var intTone: int = intI / 2
		_sign(rctPlateOn, [COL_YELLOW, Color("2a6fb0"), COL_WHITE, COL_GAP][intTone] as Color, [COL_GAP, COL_YELLOW, COL_GAP, COL_WHITE][intTone] as Color, 1)
	_sign(Rect2(3460, 3184, 170, 66), COL_STEEL, COL_WHITE, 2)
	_stripes(Rect2(3638, 3184, 450, 66), COL_YELLOW, COL_GAP, 50)
	for arrEach: Array in [[3000, 3624, 166, 310, "ee8a22", 3], [3176, 3624, 280, 186, "e9a21f", 2], [3460, 3490, 210, 150, "1f3c7a", 2], [3680, 3490, 84, 180, "f0b92a", 1], [3774, 3490, 164, 110, "1f4a9c", 3],
			[3460, 3650, 176, 176, "ece8e0", 2], [3176, 3816, 120, 120, "d9382e", 1], [3304, 3816, 150, 100, "d9382e", 1], [3480, 3830, 130, 126, "f0b92a", 1], [3650, 3700, 112, 110, "f0b92a", 1],
			[3650, 3820, 112, 110, "f0b92a", 1], [3774, 3608, 164, 116, "d9382e", 4], [3774, 3732, 164, 110, "f0b92a", 2], [3774, 3850, 164, 110, "d9382e", 2], [3000, 3944, 146, 148, "ee8a22", 1],
			[3164, 3944, 146, 148, "f0b92a", 1], [3326, 3944, 130, 148, "ee8a22", 2], [3460, 3262, 226, 90, "ece8e0", 2], [3460, 3362, 226, 50, "2c333b", 1], [3694, 3262, 120, 130, "ece8e0", 1],
			[3822, 3262, 120, 130, "d9382e", 1], [3950, 3262, 136, 130, "1f8a57", 1], [3650, 3944, 112, 110, "f0b92a", 1], [3774, 3970, 110, 110, "d9382e", 1]]:
		_sign(Rect2(arrEach[0], arrEach[1], arrEach[2], arrEach[3]), Color(arrEach[4] as String), COL_GAP if (arrEach[4] as String) in ["ee8a22", "e9a21f", "f0b92a", "ece8e0"] else COL_WHITE, arrEach[5])
	for arrEach: Array in [[4018, 3470, 66, "d9382e"], [4018, 3626, 66, "d9382e"], [4012, 3776, 56, "2a5c9c"], [4012, 3900, 52, "d9382e"], [3956, 4036, 50, "ece8e0"], [3500, 4006, 26, "d9382e"], [3590, 4006, 26, "d9382e"]]:
		_disc(Vector2(arrEach[0], arrEach[1]), (arrEach[2] as float) + 4.0, COL_WHITE if (arrEach[3] as String) != "ece8e0" else Color("d9382e"))
		_disc(Vector2(arrEach[0], arrEach[1]), (arrEach[2] as float) - 2.0, Color(arrEach[3] as String))


func _bottom() -> void:
	# Sand and rock, paper, and plain backs.
	_block(Rect2(1656, 2834, 388, 496), Color("d6c1a3"), VC2_STONE)
	_box(Rect2(1656, 3180, 388, 150), Color("a08768"))
	_block(Rect2(1622, 3330, 154, 184), Color("dd7a48"), VC2_DULL)
	_block(Rect2(1622, 3514, 154, 178), Color("5c616e"), VC2_DULL)
	_block(Rect2(1902, 3692, 142, 352), Color("667a8c"), VC2_DULL)
	for rctPaper: Rect2 in [Rect2(1776, 3376, 266, 158), Rect2(1776, 3534, 266, 158), Rect2(1634, 3692, 268, 158), Rect2(1634, 3850, 268, 158)]:
		_block(rctPaper, COL_CREAM, VC2_DULL)
		for intI: int in range(8):
			_box(Rect2(rctPaper.position.x + (20.0 if intI < 4 else 146.0), rctPaper.position.y + 24.0 + 30.0 * float(intI % 4), 100 if intI % 4 < 3 else 64, 10), Color("6e675b"))
	# Plywood, tyres and a board.
	_block(Rect2(2042, 3112, 374, 532), Color("dab27c"), VC2_WOOD)
	for intI: int in range(9):
		_box(Rect2(2060 + 40 * intI, 3112, 5, 532), Color("c99d66"))
	_block(Rect2(2416, 3054, 354, 592), Color("343639"), VC2_RUBBER)
	# One tread, repeating both ways: two ribs of blocks, and grooves round the tyre.
	var rctTread: Rect2 = Rect2(2420, 3064, 340, 570)
	for intRow: int in range(-1, 15):
		for intSide: int in range(2):
			var fltY: float = rctTread.position.y + 38.0 * float(intRow)
			var fltX: float = rctTread.position.x + 20.0 + 170.0 * float(intSide)
			for intX: int in range(130):
				var fltUp: float = float(intX) * 0.29 * (1.0 if intSide == 0 else -1.0)
				_box(Rect2(fltX + float(intX), roundf(fltY + 19.0 + fltUp), 1, 11).intersection(rctTread), Color("202225"))
	for fltX: float in [0.0, 166.0, 332.0]:
		_box(Rect2(rctTread.position.x + fltX, 3054, 8, 592), Color("1b1d1f"))
	_block(Rect2(2770, 3044, 228, 256), Color("84a850"), VC2_DULL)
	_block(Rect2(2770, 3300, 228, 796), Color("8a5c36"), VC2_WOOD)
	_box(Rect2(2816, 3376, 136, 660), Color("cda06a"))
	# Controls, and a box of wires.
	_block(Rect2(2042, 3646, 456, 450), Color("4a505a"), Vector2(0.3, 0.45))
	for arrPanel: Array in [[2054, 3668, 176, 224, 3, 4], [2250, 3680, 228, 190, 4, 3], [2070, 3934, 380, 140, 9, 3]]:
		var rctPanel: Rect2 = Rect2(arrPanel[0], arrPanel[1], arrPanel[2], arrPanel[3])
		_box(rctPanel, COL_GAP)
		var vc2Step: Vector2 = (rctPanel.size - Vector2(20, 20)) / Vector2(arrPanel[4], arrPanel[5])
		for intI: int in range((arrPanel[4] as int) * (arrPanel[5] as int)):
			@warning_ignore("integer_division")
			var vc2Cell: Vector2 = Vector2(intI % (arrPanel[4] as int), intI / (arrPanel[4] as int))
			_box(Rect2((rctPanel.position + Vector2(10, 10) + vc2Cell * vc2Step).round(), vc2Step.round()).grow(-5.0), [COL_STEEL, COL_STEEL, COL_RED, COL_STEEL, COL_YELLOW][intI % 5] as Color)
	_block(Rect2(2498, 3646, 236, 450), Color("9c8c6e"), VC2_DULL)
	_box(Rect2(2514, 3662, 204, 418), COL_GAP)
	for intI: int in range(9):
		_box(Rect2(2526 + 21 * intI, 3662, 11, 418), Color(["b5472e", "c98a2c", "8a8f96", "3f6a94", "c9a06a"][intI % 5]))
	_block(Rect2(2734, 3646, 36, 450), COL_RED, VC2_PAINT)
	# Keys, and grey from black to white.
	_block(Rect2(0, 3972, 884, 76), COL_WHITE, VC2_PAINT)
	for intI: int in range(36):
		_box(Rect2(roundf(24.5 * float(intI)), 3972, 3, 76), COL_GAP)
		if intI % 7 != 2 and intI % 7 != 6:
			_box(Rect2(roundf(24.5 * float(intI)) + 18.0, 3972, 14, 44), COL_GAP)
	for intI: int in range(16):
		var fltGrey: float = 0.93 * float(intI) / 15.0
		_block(Rect2(127.5 * float(intI), 4048, 128, 48), Color(fltGrey, fltGrey, fltGrey), VC2_DULL)


func _swatches() -> void:
	for arrEach: Array in ARR_SWATCHES:
		_columns(imgColour, arrEach[0] as Rect2, arrEach[1] as int, arrEach[2] as String, arrEach[3] as String)
		_stuff(arrEach[0] as Rect2, VC2_DULL)
	for arrEach: Array in ARR_GLOWS:
		_columns(imgColour, arrEach[0] as Rect2, arrEach[1] as int, arrEach[2] as String, "")
		_columns(imgGlow, arrEach[0] as Rect2, arrEach[1] as int, arrEach[3] as String, arrEach[4] as String)
		_stuff(arrEach[0] as Rect2, VC2_DULL)


func _columns(imgOn: Image, rctAt: Rect2, intSteps: int, strTop: String, strBottom: String) -> void:
	var pckTop: PackedStringArray = strTop.split(" ")
	var pckBottom: PackedStringArray = strBottom.split(" ") if not strBottom.is_empty() else pckTop
	for intI: int in range(pckTop.size()):
		var intX: int = roundi(rctAt.position.x + rctAt.size.x * float(intI) / float(pckTop.size()))
		var intEnd: int = roundi(rctAt.position.x + rctAt.size.x * float(intI + 1) / float(pckTop.size()))
		for intStep: int in range(intSteps):
			var intY: int = roundi(rctAt.position.y + rctAt.size.y * float(intStep) / float(intSteps))
			var intTo: int = roundi(rctAt.position.y + rctAt.size.y * float(intStep + 1) / float(intSteps))
			imgOn.fill_rect(Rect2i(intX, intY, intEnd - intX, intTo - intY),
				Color(pckTop[intI]).lerp(Color(pckBottom[intI]), float(intStep) / maxf(float(intSteps - 1), 1.0)))
