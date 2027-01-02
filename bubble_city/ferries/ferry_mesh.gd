class_name FerryMesh
extends RefCounted
## What the car ferry looks like and is made of: the port, the dock on the island (into their district's surfaces, on a
## worker thread) and the boat (its mesh, its ramps and its solid shapes, for FerryHull). The small ferry's: SmallFerry.
##
## The boat is the same at both ends, so cars drive on at one and off at the other. Its frame: the car deck at y 0, the
## bow at -z (at the island), the stern at +z (at the port). In the open, but for the bridge across its middle, which is
## on two side houses with stairs up to their roofs.

## Half the boat's length and width, and half the car deck's width between the side houses, metres.
const FLT_LONG: float = 29.0
const FLT_WIDE: float = 8.0
const FLT_LANES: float = 5.6
## How far its narrow ends go, and where they begin.
const FLT_END: float = 6.4
const FLT_TAPER: float = 22.0
## Each ramp, from the boat's end, and how thick it is.
const FLT_RAMP: float = 5.0
const FLT_RAMP_THICK: float = 0.1
const FLT_KEEL: float = -3.0
const FLT_BULWARK: float = 1.15
## The side houses: half their length, their roof, and how far their stairs run on.
const FLT_HOUSE: float = 13.0
const FLT_ROOF: float = 3.2
const FLT_STAIRS: float = 6.0
const FLT_RAIL: float = 1.05
## The bridge's floor and roof.
const FLT_BRIDGE: float = 6.6
const FLT_BRIDGE_TOP: float = 9.4

const COL_HULL: Color = Color(0.07, 0.1, 0.16, 0.0)
const COL_BAND: Color = Color(0.8, 0.45, 0.1, 0.0)
const COL_WHITE: Color = Color(0.72, 0.73, 0.74, 0.0)
const COL_FLOOR: Color = Color(0.17, 0.18, 0.19, 0.0)
const COL_ROOF: Color = Color(0.3, 0.32, 0.34, 0.0)
const COL_PAINT: Color = Color(0.8, 0.66, 0.15, 0.12)
const COL_WINDOW: Color = Color(1.0, 0.86, 0.6, 0.35)
const COL_DARK_GLASS: Color = Color(0.1, 0.16, 0.2, 0.15)
const COL_LAMP: Color = Color(1.0, 0.95, 0.85, 4.0)
const COL_PORT_SIDE: Color = Color(1.0, 0.08, 0.05, 4.0)
const COL_STARBOARD: Color = Color(0.1, 1.0, 0.35, 4.0)
const COL_FRAME: Color = Color(0.25, 0.27, 0.3, 0.0)
const COL_FOAM: Color = Color(0.4, 0.47, 0.5, 0.06)
## The rail along the decks of the port and the dock, and half the gap in it where the boat's ramp comes down.
const FLT_EDGE: float = 0.9
const FLT_GAP: float = 6.2
## The frame over the boat's ramp: how high its beam is.
const FLT_GATE: float = 7.0


# ---------------------------------------------------------------- on land (worker thread)

## What stands on the deck of the port, the dock or a stop. The deck and its piles are CityBuildings'.
static func landing(objPier: CityCellData.Pier, objOut: CityMeshBuilder, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var vc2Side: Vector2 = Vector2(-objPier.vc2Dir.y, objPier.vc2Dir.x)
	var vc2Foot: Vector2 = objPier.vc2Root + objPier.vc2Dir * CityFerries.FLT_INLAND
	# x along the shore, z out over the water, from where the deck leaves the land.
	var trnAt: Transform3D = Transform3D(Basis(Vector3(vc2Side.x, 0.0, vc2Side.y), Vector3.UP, Vector3(objPier.vc2Dir.x, 0.0, objPier.vc2Dir.y)),
		Vector3(vc2Foot.x, CityBuildings.Y_DECK, vc2Foot.y))
	var fltHalf: float = objPier.fltWidth * 0.5
	var fltLong: float = objPier.fltLength - CityFerries.FLT_INLAND
	if objPier.intKind == CityCellData.PierKind.STOP:
		SmallFerry.landing(trnAt, fltHalf, fltLong, objOut, objFine, objCol)
		return
	for objInto: CityMeshBuilder in [objOut, objCol]:
		for fltWay: float in [-1.0, 1.0]:
			_box(objInto, trnAt, Vector3((fltHalf - 0.15) * fltWay, FLT_EDGE * 0.5, fltLong * 0.5 + 1.5), Vector3(0.3, FLT_EDGE, fltLong - 3.0), COL_WHITE)
			if fltHalf > FLT_GAP + 0.5:
				_box(objInto, trnAt, Vector3((fltHalf + FLT_GAP) * 0.5 * fltWay, FLT_EDGE * 0.5, fltLong - 0.15), Vector3(fltHalf - FLT_GAP, FLT_EDGE, 0.3), COL_WHITE)
			# The frame over where the boat's ramp comes down.
			_box(objInto, trnAt, Vector3((FLT_GAP + 0.4) * fltWay, FLT_GATE * 0.5, fltLong - 0.6), Vector3(0.7, FLT_GATE, 0.9), COL_FRAME)
		_box(objInto, trnAt, Vector3(0.0, FLT_GATE + 0.4, fltLong - 0.6), Vector3(FLT_GAP * 2.0 + 1.5, 0.8, 0.9), COL_FRAME)
	_box(objFine, trnAt, Vector3(0.0, FLT_GATE - 0.03, fltLong - 0.6), Vector3(FLT_GAP * 2.0 - 1.0, 0.06, 0.3), COL_LAMP)
	# Lines of the lanes to the boat, and a bar to wait behind.
	for fltX: float in [-5.4, -1.8, 1.8, 5.4]:
		var fltZ: float = 7.0
		while fltZ < fltLong - 9.0:
			_mark(objFine, trnAt, Vector2(fltX, fltZ + 1.5), Vector2(0.15, 3.0))
			fltZ += 5.0
	_mark(objFine, trnAt, Vector2(0.0, fltLong - 7.5), Vector2(10.8, 0.4))
	if objPier.intKind == CityCellData.PierKind.PORT:
		_port(trnAt, fltHalf, fltLong, objOut, objFine, objCol)
	else:
		_dock(trnAt, fltHalf, fltLong, objOut, objFine, objCol)


## The port's waiting hall, its car park and its lamps.
static func _port(trnAt: Transform3D, fltHalf: float, fltLong: float, objOut: CityMeshBuilder, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltMid: float = -fltHalf + 5.5
	var fltFrom: float = 9.0
	var fltTo: float = fltLong - 12.0
	var vc3Mid: Vector3 = Vector3(fltMid, 0.0, (fltFrom + fltTo) * 0.5)
	for objInto: CityMeshBuilder in [objOut, objCol]:
		_box(objInto, trnAt, vc3Mid + Vector3(0.0, 2.6, 0.0), Vector3(8.0, 5.2, fltTo - fltFrom), COL_DARK_GLASS)
		_box(objInto, trnAt, vc3Mid + Vector3(0.6, 5.5, 0.0), Vector3(10.6, 0.6, fltTo - fltFrom + 2.4), COL_WHITE)
	_box(objOut, trnAt, vc3Mid + Vector3(0.0, 0.3, 0.0), Vector3(8.2, 0.6, fltTo - fltFrom + 0.2), COL_FRAME)
	_box(objFine, trnAt, vc3Mid + Vector3(5.95, 5.5, 0.0), Vector3(0.1, 0.3, fltTo - fltFrom + 2.0), COL_BAND * 1.4 + Color(0.0, 0.0, 0.0, 1.6))
	var fltZ: float = fltFrom + 2.0
	while fltZ < fltTo - 1.0:
		_box(objFine, trnAt, Vector3(fltMid + 4.03, 2.0, fltZ + 1.0), Vector3(0.08, 2.4, 2.2), COL_WINDOW)
		_box(objFine, trnAt, Vector3(fltMid + 4.05, 2.6, fltZ + 2.4), Vector3(0.14, 5.2, 0.2), COL_FRAME)
		fltZ += 3.2
	# The car park on the other side.
	fltZ = fltFrom
	while fltZ <= fltTo:
		_mark(objFine, trnAt, Vector2(fltHalf - 3.4, fltZ), Vector2(5.0, 0.12))
		fltZ += 2.9
	for fltLamp: float in [6.0, fltLong * 0.5, fltLong - 6.0]:
		lamp(objFine, objCol, trnAt, Vector2(fltHalf - 0.9, fltLamp), 7.0)
		lamp(objFine, objCol, trnAt, Vector2(8.0, fltLamp), 7.0)


## The dock's shelter and its lamps.
static func _dock(trnAt: Transform3D, fltHalf: float, fltLong: float, objOut: CityMeshBuilder, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	for objInto: CityMeshBuilder in [objOut, objCol]:
		_box(objInto, trnAt, Vector3(-fltHalf + 0.45, 1.4, fltLong * 0.5), Vector3(0.12, 2.8, 8.0), COL_DARK_GLASS)
		_box(objInto, trnAt, Vector3(-fltHalf + 1.1, 2.9, fltLong * 0.5), Vector3(1.8, 0.16, 8.6), COL_FRAME)
	_box(objFine, trnAt, Vector3(-fltHalf + 1.1, 2.78, fltLong * 0.5), Vector3(0.3, 0.06, 7.6), COL_LAMP)
	for fltLamp: float in [4.0, fltLong - 5.0]:
		lamp(objFine, objCol, trnAt, Vector2(fltHalf - 0.7, fltLamp), 6.0)


static func lamp(objFine: CityMeshBuilder, objCol: CityMeshBuilder, trnAt: Transform3D, vc2At: Vector2, fltTall: float) -> void:
	_box(objFine, trnAt, Vector3(vc2At.x, fltTall * 0.5, vc2At.y), Vector3(0.16, fltTall, 0.16), CityBuildings.COL_POLE)
	_box(objCol, trnAt, Vector3(vc2At.x, 1.5, vc2At.y), Vector3(0.2, 3.0, 0.2), CityBuildings.COL_POLE)
	_box(objFine, trnAt, Vector3(vc2At.x - 0.5, fltTall, vc2At.y), Vector3(1.4, 0.14, 0.4), COL_LAMP)


static func _mark(objOut: CityMeshBuilder, trnAt: Transform3D, vc2At: Vector2, vc2Size: Vector2) -> void:
	_box(objOut, trnAt, Vector3(vc2At.x, 0.01, vc2At.y), Vector3(vc2Size.x, 0.02, vc2Size.y), COL_PAINT)


static func _box(objOut: CityMeshBuilder, trnAt: Transform3D, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	objOut.box_xf(trnAt * Transform3D(Basis.IDENTITY, vc3At), vc3Size, colIn)


# ---------------------------------------------------------------- the boat

static func _outline(fltGrow: float = 0.0) -> PackedVector2Array:
	var fltW: float = FLT_WIDE + fltGrow
	var fltE: float = FLT_END + fltGrow
	return PackedVector2Array([Vector2(-fltE, -FLT_LONG), Vector2(fltE, -FLT_LONG), Vector2(fltW, -FLT_TAPER), Vector2(fltW, FLT_TAPER),
		Vector2(fltE, FLT_LONG), Vector2(-fltE, FLT_LONG), Vector2(-fltW, FLT_TAPER), Vector2(-fltW, -FLT_TAPER)])


static func made(objB: CityMeshBuilder) -> ArrayMesh:
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, objB.arrays())
	return mshOut


## The boat, but for its ramps.
static func boat() -> ArrayMesh:
	var objB: CityMeshBuilder = CityMeshBuilder.new()
	var trnAt: Transform3D = Transform3D.IDENTITY
	objB.prism(_outline(-0.25), FLT_KEEL, -0.8, COL_HULL, COL_HULL, false, 0.0)
	objB.prism(_outline(), -0.8, 0.0, COL_WHITE, COL_FLOOR, false, 0.0)
	objB.prism(_outline(0.06), -0.62, -0.36, COL_BAND, COL_BAND, false, 0.0)
	for arrBox: Array in _bulwarks():
		objB.box_xf(arrBox[0], arrBox[1], COL_WHITE)
	for fltX: float in [-1.8, 1.8]:
		_box(objB, trnAt, Vector3(fltX, 0.01, 0.0), Vector3(0.12, 0.02, FLT_LONG * 2.0 - 4.0), COL_PAINT)
	for fltWay: float in [-1.0, 1.0]:
		_box(objB, trnAt, Vector3(0.0, 0.01, (FLT_LONG - 0.5) * fltWay), Vector3(FLT_LANES * 2.0, 0.02, 0.5), COL_PAINT)
		_side_house(objB, trnAt, fltWay)
	# The bridge.
	_box(objB, trnAt, Vector3(0.0, FLT_BRIDGE - 0.2, 0.0), Vector3(FLT_WIDE * 2.0, 0.4, 7.0), COL_WHITE)
	_box(objB, trnAt, Vector3(0.0, (FLT_BRIDGE + FLT_BRIDGE_TOP) * 0.5, 0.0), Vector3(10.0, FLT_BRIDGE_TOP - FLT_BRIDGE, 5.0), COL_WHITE)
	_box(objB, trnAt, Vector3(0.0, FLT_BRIDGE_TOP + 0.1, 0.0), Vector3(11.0, 0.2, 6.0), COL_ROOF)
	_box(objB, trnAt, Vector3(0.0, FLT_BRIDGE + 1.7, 0.0), Vector3(10.1, 1.0, 5.1), COL_WINDOW * Color(0.7, 0.8, 1.0, 0.5))
	for fltZ: float in [-2.4, 2.4]:
		_box(objB, trnAt, Vector3(0.0, FLT_BRIDGE - 0.43, fltZ), Vector3(9.0, 0.06, 0.25), COL_LAMP)
	_box(objB, trnAt, Vector3(0.0, FLT_BRIDGE_TOP + 1.9, 0.0), Vector3(0.18, 3.6, 0.18), COL_WHITE)
	_box(objB, trnAt, Vector3(0.0, FLT_BRIDGE_TOP + 2.6, 0.0), Vector3(2.6, 0.12, 0.3), COL_WHITE)
	_box(objB, trnAt, Vector3(0.0, FLT_BRIDGE_TOP + 3.8, 0.0), Vector3(0.3, 0.3, 0.3), COL_LAMP)
	_box(objB, trnAt, Vector3(-FLT_WIDE + 0.2, FLT_BRIDGE + 0.2, 0.0), Vector3(0.3, 0.35, 0.5), COL_PORT_SIDE)
	_box(objB, trnAt, Vector3(FLT_WIDE - 0.2, FLT_BRIDGE + 0.2, 0.0), Vector3(0.3, 0.35, 0.5), COL_STARBOARD)
	return made(objB)


## The house along one side (fltWay 1 or -1 along x), with its stairs at one end, a railing round its roof and a post for the bridge.
static func _side_house(objB: CityMeshBuilder, trnAt: Transform3D, fltWay: float) -> void:
	var fltMid: float = (FLT_LANES + FLT_WIDE) * 0.5 * fltWay
	var fltWide: float = FLT_WIDE - FLT_LANES
	_box(objB, trnAt, Vector3(fltMid, FLT_ROOF * 0.5, 0.0), Vector3(fltWide, FLT_ROOF, FLT_HOUSE * 2.0), COL_WHITE)
	_box(objB, trnAt, Vector3(fltMid, FLT_ROOF + 0.005, 0.0), Vector3(fltWide - 0.1, 0.03, FLT_HOUSE * 2.0 - 0.1), COL_ROOF)
	_box(objB, trnAt, Vector3(fltMid, (FLT_ROOF + FLT_BRIDGE) * 0.5 - 0.2, 0.0), Vector3(fltWide * 0.45, FLT_BRIDGE - FLT_ROOF - 0.4, 2.4), COL_WHITE)
	var fltZ: float = -FLT_HOUSE + 2.0
	while fltZ < FLT_HOUSE - 1.0:
		_box(objB, trnAt, Vector3(fltMid, 1.9, fltZ), Vector3(fltWide + 0.06, 0.9, 1.3), COL_WINDOW)
		fltZ += 2.6
	# Each step is a box down to the deck.
	var intSteps: int = ceili(FLT_ROOF / 0.2)
	for intI: int in range(intSteps):
		var fltTop: float = FLT_ROOF * float(intSteps - intI) / float(intSteps + 1)
		_box(objB, trnAt, Vector3(fltMid, fltTop * 0.5, (FLT_HOUSE + FLT_STAIRS * (float(intI) + 0.5) / float(intSteps)) * fltWay),
			Vector3(fltWide - 0.3, fltTop, FLT_STAIRS / float(intSteps)), COL_ROOF if intI % 2 == 0 else COL_FRAME)
	for arrBox: Array in _rails(fltWay):
		var vc3Size: Vector3 = arrBox[1]
		var vc3At: Vector3 = (arrBox[0] as Transform3D).origin
		for fltUp: float in [0.5, 1.0]:
			_box(objB, trnAt, vc3At + Vector3(0.0, FLT_RAIL * (fltUp - 0.5), 0.0), Vector3(vc3Size.x, 0.06, vc3Size.z), COL_WHITE)
		var fltLong: float = maxf(vc3Size.x, vc3Size.z)
		var intPosts: int = maxi(ceili(fltLong / 2.2), 1)
		for intI: int in range(intPosts + 1):
			var fltOff: float = (float(intI) / float(intPosts) - 0.5) * (fltLong - 0.06)
			_box(objB, trnAt, vc3At + (Vector3(fltOff, 0.0, 0.0) if vc3Size.x > vc3Size.z else Vector3(0.0, 0.0, fltOff)), Vector3(0.06, FLT_RAIL, 0.06), COL_WHITE)


## The walls round the open deck: [where, size].
static func _bulwarks() -> Array[Array]:
	var arrOut: Array[Array] = []
	for fltX: float in [-1.0, 1.0]:
		arrOut.append([Transform3D(Basis.IDENTITY, Vector3((FLT_WIDE - 0.12) * fltX, FLT_BULWARK * 0.5, 0.0)), Vector3(0.24, FLT_BULWARK, FLT_TAPER * 2.0)])
		for fltZ: float in [-1.0, 1.0]:
			var vc3A: Vector3 = Vector3((FLT_WIDE - 0.12) * fltX, FLT_BULWARK * 0.5, FLT_TAPER * fltZ)
			var vc3B: Vector3 = Vector3((FLT_END - 0.12) * fltX, FLT_BULWARK * 0.5, FLT_LONG * fltZ)
			arrOut.append([Transform3D(Basis.looking_at(vc3B - vc3A), (vc3A + vc3B) * 0.5), Vector3(0.24, FLT_BULWARK, vc3A.distance_to(vc3B))])
	return arrOut


## The railings on a side house's roof, open where its stairs come up: [where, size].
static func _rails(fltWay: float) -> Array[Array]:
	var fltY: float = FLT_ROOF + FLT_RAIL * 0.5
	return [
		[Transform3D(Basis.IDENTITY, Vector3((FLT_WIDE - 0.05) * fltWay, fltY, 0.0)), Vector3(0.06, FLT_RAIL, FLT_HOUSE * 2.0)],
		[Transform3D(Basis.IDENTITY, Vector3((FLT_LANES + 0.05) * fltWay, fltY, 0.0)), Vector3(0.06, FLT_RAIL, FLT_HOUSE * 2.0)],
		[Transform3D(Basis.IDENTITY, Vector3((FLT_LANES + FLT_WIDE) * 0.5 * fltWay, fltY, -(FLT_HOUSE - 0.05) * fltWay)), Vector3(FLT_WIDE - FLT_LANES, FLT_RAIL, 0.06)],
	]


## A ramp: from its hinge at the origin out along +z, its top level with the deck.
static func ramp(fltLanes: float, fltRamp: float) -> ArrayMesh:
	var objB: CityMeshBuilder = CityMeshBuilder.new()
	_box(objB, Transform3D.IDENTITY, Vector3(0.0, -FLT_RAMP_THICK * 0.5 + 0.03, fltRamp * 0.5), Vector3(fltLanes * 2.0, FLT_RAMP_THICK, fltRamp), COL_ROOF)
	for intI: int in range(floori(fltRamp / 1.2)):
		_box(objB, Transform3D.IDENTITY, Vector3(0.0, 0.035, 0.7 + float(intI) * 1.2), Vector3(fltLanes * 2.0 - 0.6, 0.02, 0.15), COL_PAINT)
	return made(objB)


## The foam along the boat and behind it, going bow first; lengthwise it is scaled with the speed.
static func wash() -> ArrayMesh:
	var objB: CityMeshBuilder = CityMeshBuilder.new()
	for fltX: float in [-1.0, 1.0]:
		# Out from the bow along each side.
		objB.tri_out(Vector3(FLT_END * 0.9 * fltX, 0.0, -FLT_LONG - 0.5), Vector3((FLT_WIDE - 0.3) * fltX, 0.0, FLT_TAPER), Vector3((FLT_WIDE + 4.0) * fltX, 0.0, FLT_TAPER), Vector3.UP, COL_FOAM)
		objB.tri_out(Vector3((FLT_WIDE + 2.4) * fltX, 0.0, 6.0), Vector3((FLT_WIDE + 4.0) * fltX, 0.0, FLT_TAPER), Vector3((FLT_WIDE + 15.0) * fltX, 0.0, FLT_LONG + 45.0), Vector3.UP, COL_FOAM * 0.8)
	# And the screws' behind it.
	objB.tri_out(Vector3(-4.5, 0.0, FLT_LONG - 1.0), Vector3(4.5, 0.0, FLT_LONG - 1.0), Vector3(2.2, 0.0, FLT_LONG + 60.0), Vector3.UP, COL_FOAM * 0.9)
	objB.tri_out(Vector3(-4.5, 0.0, FLT_LONG - 1.0), Vector3(2.2, 0.0, FLT_LONG + 60.0), Vector3(-2.2, 0.0, FLT_LONG + 60.0), Vector3.UP, COL_FOAM * 0.9)
	return made(objB)


# ---------------------------------------------------------------- what is solid

## Puts the boat's solid shapes into a body, but for the ramps'.
static func add_solid(nodBody: Node3D) -> void:
	add_hull(nodBody, _outline(), FLT_KEEL)
	for arrBox: Array in _bulwarks():
		add_box(nodBody, arrBox[0], arrBox[1])
	for fltWay: float in [-1.0, 1.0]:
		var fltMid: float = (FLT_LANES + FLT_WIDE) * 0.5 * fltWay
		var fltWide: float = FLT_WIDE - FLT_LANES
		_box_at(nodBody, Vector3(fltMid, FLT_ROOF * 0.5, 0.0), Vector3(fltWide, FLT_ROOF, FLT_HOUSE * 2.0))
		_box_at(nodBody, Vector3(fltMid, (FLT_ROOF + FLT_BRIDGE) * 0.5 - 0.2, 0.0), Vector3(fltWide * 0.45, FLT_BRIDGE - FLT_ROOF - 0.4, 2.4))
		for arrBox: Array in _rails(fltWay):
			add_box(nodBody, arrBox[0], arrBox[1])
		# The stairs are a slope underfoot.
		var pckStairs: PackedVector3Array = PackedVector3Array()
		for fltX: float in [-fltWide * 0.5, fltWide * 0.5]:
			pckStairs.append(Vector3(fltMid + fltX, 0.0, FLT_HOUSE * fltWay))
			pckStairs.append(Vector3(fltMid + fltX, FLT_ROOF, FLT_HOUSE * fltWay))
			pckStairs.append(Vector3(fltMid + fltX, 0.0, (FLT_HOUSE + FLT_STAIRS) * fltWay))
		_convex(nodBody, pckStairs)
	_box_at(nodBody, Vector3(0.0, FLT_BRIDGE - 0.2, 0.0), Vector3(FLT_WIDE * 2.0, 0.4, 7.0))
	_box_at(nodBody, Vector3(0.0, (FLT_BRIDGE + FLT_BRIDGE_TOP) * 0.5, 0.0), Vector3(10.0, FLT_BRIDGE_TOP - FLT_BRIDGE, 5.0))


## A hull of this outline, from its keel up to the deck.
static func add_hull(nodBody: Node3D, pckOutline: PackedVector2Array, fltKeel: float) -> void:
	var pckHull: PackedVector3Array = PackedVector3Array()
	for vc2P: Vector2 in pckOutline:
		pckHull.append(Vector3(vc2P.x, fltKeel, vc2P.y))
		pckHull.append(Vector3(vc2P.x, 0.0, vc2P.y))
	_convex(nodBody, pckHull)


static func _convex(nodBody: Node3D, pckPoints: PackedVector3Array) -> void:
	var shpHull: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	shpHull.points = pckPoints
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = shpHull
	nodBody.add_child(nodShape)


static func _box_at(nodBody: Node3D, vc3At: Vector3, vc3Size: Vector3) -> void:
	add_box(nodBody, Transform3D(Basis.IDENTITY, vc3At), vc3Size)


static func add_box(nodBody: Node3D, trnAt: Transform3D, vc3Size: Vector3) -> CollisionShape3D:
	var shpBox: BoxShape3D = BoxShape3D.new()
	shpBox.size = vc3Size
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = shpBox
	nodShape.transform = trnAt
	nodBody.add_child(nodShape)
	return nodShape
