extends SceneTree
## Draws the texture sheet that comes with the game (SharedSheet.STR_DEFAULT): flat blocks of colour, with even lines on the areas that repeat.
## The blocks are where sheet_layout.tres wants each kind of stuff, so models made for a sheet of your own land on a like colour. Keep it this plain:
## it must not look like a bought sheet (Jyve). It is all drawn here, from numbers: it reads no picture. No normal map.
## Run after a change: godot --headless --path . -s bubble_city/tools/make_default_sheet.gd

## Places are in pixels of a 4096 picture, as in sheet_layout.tres.
const INT_SIZE: int = 4096
## SharedSheet.STR_DEFAULT: written out, as a tool runs before the game's scripts are ready.
const STR_FOLDER: String = "res://bubble_city/world/materials/default_sheet"
const COL_RED: Color = Color("aa2b25")
const COL_YELLOW: Color = Color("e3a22e")
const COL_STEEL: Color = Color("9ea4aa")
const COL_CONCRETE: Color = Color("b2afa8")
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
	_blocks()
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


## Thin lines that cut a place into even squares and repeat without a seam: half a line on each edge.
func _grid(rctAt: Rect2, intAcross: int, intDown: int, colLine: Color, fltLine: float = 6.0) -> void:
	for intI: int in range(intAcross + 1):
		var fltX: float = roundf(rctAt.position.x + rctAt.size.x * float(intI) / float(intAcross))
		_box(Rect2(fltX - fltLine * 0.5, rctAt.position.y, fltLine, rctAt.size.y).intersection(rctAt), colLine)
	for intI: int in range(intDown + 1):
		var fltY: float = roundf(rctAt.position.y + rctAt.size.y * float(intI) / float(intDown))
		_box(Rect2(rctAt.position.x, fltY - fltLine * 0.5, rctAt.size.x, fltLine).intersection(rctAt), colLine)


# ---------------------------------------------------------------- what is where

## Everything but the colours in the lower left: flat blocks, and even lines on the areas that repeat on buildings and vehicles (sheet_layout.tres).
func _blocks() -> void:
	for arrEach: Array in [
			# Top left: beams, wood, steel, the painted panels.
			[Rect2(0, 0, 1948, 396), "9d917b", VC2_PAINT], [Rect2(1948, 0, 296, 396), "bc8d5a", VC2_WOOD], [Rect2(2244, 0, 166, 396), "aab2ba", VC2_METAL],
			[Rect2(2410, 0, 862, 396), "bc8d5a", VC2_WOOD], [Rect2(0, 396, 1940, 644), COL_RED, VC2_PAINT], [Rect2(1940, 396, 968, 644), COL_YELLOW, VC2_PAINT],
			[Rect2(2908, 396, 364, 644), COL_RED, VC2_PAINT], [Rect2(0, 1040, 950, 1458), COL_STEEL, VC2_METAL], [Rect2(950, 1040, 1012, 1013), COL_RED, VC2_PAINT],
			# Top right: old metal, girders, cloth, concrete, tread plate, cabinets.
			[Rect2(3272, 0, 412, 1040), "925e3e", VC2_DULL], [Rect2(3684, 0, 412, 1040), "746066", VC2_DULL], [Rect2(1962, 1040, 1240, 236), "70777f", VC2_METAL],
			[Rect2(3202, 1040, 894, 372), "2c5c96", VC2_PAINT], [Rect2(1962, 1276, 788, 464), "7c744e", VC2_PAINT], [Rect2(2750, 1276, 212, 446), COL_YELLOW, VC2_PAINT],
			[Rect2(2962, 1276, 750, 650), COL_CONCRETE, VC2_STONE], [Rect2(3712, 1412, 384, 514), "acb1b6", VC2_METAL], [Rect2(1962, 1740, 406, 406), "c8ccd0", VC2_PAINT],
			[Rect2(2368, 1740, 368, 203), "e2d2b4", VC2_PAINT], [Rect2(2368, 1943, 368, 203), "3e704e", VC2_PAINT], [Rect2(2736, 1722, 422, 210), COL_YELLOW, VC2_PAINT],
			[Rect2(2736, 1932, 840, 214), COL_RED, VC2_PAINT], [Rect2(3576, 1926, 520, 220), COL_CONCRETE, VC2_STONE],
			# Lower right: red, wood, rubber, controls.
			[Rect2(2042, 2146, 2054, 1034), COL_RED, VC2_PAINT], [Rect2(2042, 3112, 374, 534), "dab27c", VC2_WOOD], [Rect2(2416, 3054, 354, 592), "343639", VC2_RUBBER],
			[Rect2(2770, 3044, 228, 1052), "a8794a", VC2_WOOD], [Rect2(2042, 3646, 728, 450), "4a505a", VC2_DULL],
			# Beside the colours: sand, paper and white.
			[Rect2(1656, 2834, 386, 496), "d6c1a3", VC2_STONE], [Rect2(1622, 3330, 420, 714), "ebe1c8", VC2_DULL], [Rect2(0, 3972, 884, 76), COL_WHITE, VC2_PAINT]]:
		_block(arrEach[0] as Rect2, Color(arrEach[1]), arrEach[2] as Vector2)
	# Plain colours where a model may have its signs.
	var arrTones: Array[String] = ["e3a22e", "2a6fb0", "ece8e0", "2c333b", "d9382e", "1f8a57"]
	for intI: int in range(36):
		@warning_ignore("integer_division")
		var vc2Cell: Vector2 = Vector2(intI % 6, intI / 6)
		_block(Rect2((Vector2(2998, 3180) + vc2Cell * Vector2(183, 152.67)).round(), Vector2(183, 153)), Color(arrTones[int(vc2Cell.x + vc2Cell.y) % 6]), VC2_PAINT)
	# The glass (rctGlass).
	_block(Rect2(1050, 1290, 228, 54), Color("111215"), VC2_GLASS)
	# Even lines on what repeats.
	_grid(Rect2(993, 447, 939, 567), 3, 2, COL_RED.darkened(0.45))
	_grid(Rect2(1964, 447, 915, 556), 3, 2, COL_YELLOW.darkened(0.45))
	_grid(Rect2(19, 1079, 539, 1376), 1, 3, COL_STEEL.darkened(0.3))
	_grid(Rect2(3197, 1459, 464, 420), 2, 2, COL_CONCRETE.darkened(0.2))
	_grid(Rect2(1990, 1806, 357, 290), 3, 1, Color("59616a"), 10)
	_grid(Rect2(3729, 1425, 331, 485), 6, 9, Color("8d9399"), 8)
	_grid(Rect2(2422, 14, 797, 355), 8, 1, Color("7d5a36"), 8)
	_grid(Rect2(0, 164, 1942, 114), 10, 1, Color("5a5244"), 24)
	_grid(Rect2(2420, 3064, 340, 570), 2, 12, Color("1b1d1f"), 14)
	# Grey from black to white.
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
