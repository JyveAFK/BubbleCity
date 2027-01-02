class_name SmallFerry
extends FerryHull
## The small ferry that goes round the islands, for whoever walks or has a bike, and what its stops look like (landing, into their
## district's surfaces, on a worker thread).
##
## An open deck from end to end with benches along both sides, a roof over its middle, and the wheelhouse on that.

const FLT_HALF: float = 13.0
const FLT_SIDE: float = 3.4
const FLT_GATE: float = 1.7
const FLT_NARROW: float = 2.3
const FLT_TAPER: float = 9.0
const FLT_RAIL: float = 1.05
## The roof: half its length, and how high it is.
const FLT_ROOF_LONG: float = 7.5
const FLT_ROOF: float = 2.9
## The wheelhouse's top.
const FLT_TOP: float = 5.3
const COL_BAND: Color = Color(0.08, 0.5, 0.5, 0.0)
const COL_BENCH: Color = Color(0.36, 0.22, 0.1, 0.0)
## On the stop: the gate that keeps cars off. Its posts are this far apart, so that any bike goes through, and so high.
const FLT_POSTS: float = 2.72
const FLT_POSTS_HIGH: float = 2.1


func _init() -> void:
	fltLong = FLT_HALF
	fltWide = FLT_SIDE
	fltLanes = FLT_GATE
	fltEnd = FLT_NARROW
	fltRamp = 3.5
	fltHorn = FLT_TOP + 0.5
	fltPitch = 1.45


static func _outline(fltGrow: float = 0.0) -> PackedVector2Array:
	var fltW: float = FLT_SIDE + fltGrow
	var fltE: float = FLT_NARROW + fltGrow
	return PackedVector2Array([Vector2(-fltE, -FLT_HALF), Vector2(fltE, -FLT_HALF), Vector2(fltW, -FLT_TAPER), Vector2(fltW, FLT_TAPER),
		Vector2(fltE, FLT_HALF), Vector2(-fltE, FLT_HALF), Vector2(-fltW, FLT_TAPER), Vector2(-fltW, -FLT_TAPER)])


func boat() -> ArrayMesh:
	var objB: CityMeshBuilder = CityMeshBuilder.new()
	objB.prism(_outline(-0.2), -2.6, -0.7, FerryMesh.COL_HULL, FerryMesh.COL_HULL, false, 0.0)
	objB.prism(_outline(), -0.7, 0.0, FerryMesh.COL_WHITE, FerryMesh.COL_FLOOR, false, 0.0)
	objB.prism(_outline(0.05), -0.5, -0.3, COL_BAND, COL_BAND, false, 0.0)
	# Solid below and a rail on top.
	for arrBox: Array in _sides():
		var trnAt: Transform3D = arrBox[0]
		var vc3Size: Vector3 = arrBox[1]
		objB.box_xf(trnAt * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.2, 0.0)), Vector3(vc3Size.x, FLT_RAIL - 0.4, vc3Size.z), FerryMesh.COL_WHITE)
		objB.box_xf(trnAt * Transform3D(Basis.IDENTITY, Vector3(0.0, FLT_RAIL * 0.5 - 0.04, 0.0)), Vector3(0.08, 0.08, vc3Size.z), FerryMesh.COL_WHITE)
		var intPosts: int = maxi(ceili(vc3Size.z / 2.0), 1)
		for intI: int in range(intPosts + 1):
			objB.box_xf(trnAt * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, (float(intI) / float(intPosts) - 0.5) * (vc3Size.z - 0.1))), Vector3(0.07, FLT_RAIL, 0.07), FerryMesh.COL_WHITE)
	for fltWay: float in [-1.0, 1.0]:
		_box(objB, Vector3(0.0, 0.01, (FLT_HALF - 0.4) * fltWay), Vector3(FLT_GATE * 2.0, 0.02, 0.4), FerryMesh.COL_PAINT)
		_box(objB, Vector3(FLT_GATE * fltWay, 0.01, 0.0), Vector3(0.08, 0.02, FLT_HALF * 2.0 - 2.0), FerryMesh.COL_PAINT)
	for arrBox: Array in _benches():
		_box(objB, arrBox[0], arrBox[1], COL_BENCH)
	for arrBox: Array in _posts():
		_box(objB, arrBox[0], arrBox[1], FerryMesh.COL_FRAME)
	# The roof, its lamps and the wheelhouse.
	_box(objB, Vector3(0.0, FLT_ROOF + 0.08, 0.0), Vector3(FLT_SIDE * 2.0, 0.16, FLT_ROOF_LONG * 2.0), FerryMesh.COL_ROOF)
	_box(objB, Vector3(0.0, FLT_ROOF + 0.08, 0.0), Vector3(FLT_SIDE * 2.0 + 0.06, 0.1, FLT_ROOF_LONG * 2.0 + 0.06), COL_BAND)
	for fltZ: float in [-5.0, 0.0, 5.0]:
		_box(objB, Vector3(0.0, FLT_ROOF - 0.03, fltZ), Vector3(0.25, 0.06, 2.6), FerryMesh.COL_LAMP * Color(1.0, 0.9, 0.75, 0.6))
	_box(objB, Vector3(0.0, (FLT_ROOF + FLT_TOP) * 0.5, 0.0), Vector3(3.2, FLT_TOP - FLT_ROOF, 3.6), FerryMesh.COL_WHITE)
	_box(objB, Vector3(0.0, FLT_ROOF + 1.55, 0.0), Vector3(3.26, 0.85, 3.66), FerryMesh.COL_WINDOW * Color(0.7, 0.8, 1.0, 0.5))
	_box(objB, Vector3(0.0, FLT_TOP + 0.08, 0.0), Vector3(3.7, 0.16, 4.1), FerryMesh.COL_ROOF)
	_box(objB, Vector3(0.0, FLT_TOP + 1.1, 0.0), Vector3(0.1, 2.0, 0.1), FerryMesh.COL_WHITE)
	_box(objB, Vector3(0.0, FLT_TOP + 2.2, 0.0), Vector3(0.22, 0.22, 0.22), FerryMesh.COL_LAMP)
	_box(objB, Vector3(-FLT_SIDE + 0.1, FLT_ROOF + 0.3, 0.0), Vector3(0.2, 0.25, 0.35), FerryMesh.COL_PORT_SIDE)
	_box(objB, Vector3(FLT_SIDE - 0.1, FLT_ROOF + 0.3, 0.0), Vector3(0.2, 0.25, 0.35), FerryMesh.COL_STARBOARD)
	return FerryMesh.made(objB)


func wash() -> ArrayMesh:
	var objB: CityMeshBuilder = CityMeshBuilder.new()
	for fltX: float in [-1.0, 1.0]:
		objB.tri_out(Vector3(FLT_NARROW * 0.9 * fltX, 0.0, -FLT_HALF - 0.3), Vector3((FLT_SIDE - 0.2) * fltX, 0.0, FLT_TAPER), Vector3((FLT_SIDE + 1.9) * fltX, 0.0, FLT_TAPER), Vector3.UP, FerryMesh.COL_FOAM)
		objB.tri_out(Vector3((FLT_SIDE + 1.1) * fltX, 0.0, 2.0), Vector3((FLT_SIDE + 1.9) * fltX, 0.0, FLT_TAPER), Vector3((FLT_SIDE + 7.0) * fltX, 0.0, FLT_HALF + 22.0), Vector3.UP, FerryMesh.COL_FOAM * 0.8)
	objB.tri_out(Vector3(-1.8, 0.0, FLT_HALF - 0.5), Vector3(1.8, 0.0, FLT_HALF - 0.5), Vector3(0.0, 0.0, FLT_HALF + 30.0), Vector3.UP, FerryMesh.COL_FOAM * 0.9)
	return FerryMesh.made(objB)


func add_solid(nodBody: Node3D) -> void:
	FerryMesh.add_hull(nodBody, _outline(), -2.6)
	for arrBox: Array in _sides():
		FerryMesh.add_box(nodBody, arrBox[0], arrBox[1])
	for arrBox: Array in _benches() + _posts():
		FerryMesh.add_box(nodBody, Transform3D(Basis.IDENTITY, arrBox[0]), arrBox[1])
	FerryMesh.add_box(nodBody, Transform3D(Basis.IDENTITY, Vector3(0.0, FLT_ROOF + 0.08, 0.0)), Vector3(FLT_SIDE * 2.0, 0.16, FLT_ROOF_LONG * 2.0))
	FerryMesh.add_box(nodBody, Transform3D(Basis.IDENTITY, Vector3(0.0, (FLT_ROOF + FLT_TOP) * 0.5, 0.0)), Vector3(3.2, FLT_TOP - FLT_ROOF, 3.6))


## Along the deck's edge, all but the ends: [where, size].
static func _sides() -> Array[Array]:
	var arrOut: Array[Array] = []
	var fltY: float = FLT_RAIL * 0.5
	for fltX: float in [-1.0, 1.0]:
		arrOut.append([Transform3D(Basis.IDENTITY, Vector3((FLT_SIDE - 0.08) * fltX, fltY, 0.0)), Vector3(0.16, FLT_RAIL, FLT_TAPER * 2.0)])
		for fltZ: float in [-1.0, 1.0]:
			var vc3A: Vector3 = Vector3((FLT_SIDE - 0.08) * fltX, fltY, FLT_TAPER * fltZ)
			var vc3B: Vector3 = Vector3((FLT_NARROW - 0.08) * fltX, fltY, FLT_HALF * fltZ)
			arrOut.append([Transform3D(Basis.looking_at(vc3B - vc3A), (vc3A + vc3B) * 0.5), Vector3(0.16, FLT_RAIL, vc3A.distance_to(vc3B))])
	return arrOut


static func _benches() -> Array[Array]:
	var arrOut: Array[Array] = []
	for fltX: float in [-1.0, 1.0]:
		for fltZ: float in [-4.0, 4.0]:
			arrOut.append([Vector3((FLT_SIDE - 0.5) * fltX, 0.23, fltZ), Vector3(0.6, 0.46, 5.0)])
	return arrOut


static func _posts() -> Array[Array]:
	var arrOut: Array[Array] = []
	for fltX: float in [-1.0, 1.0]:
		for fltZ: float in [-7.0, 0.0, 7.0]:
			arrOut.append([Vector3((FLT_SIDE - 0.28) * fltX, FLT_ROOF * 0.5, fltZ), Vector3(0.16, FLT_ROOF, 0.16)])
	return arrOut


static func _box(objB: CityMeshBuilder, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	objB.box_xf(Transform3D(Basis.IDENTITY, vc3At), vc3Size, colIn)


# ---------------------------------------------------------------- its stops (worker thread)

## What stands on a stop's deck. In trnAt's frame x is along the shore and z out over the water, from where the deck leaves the land.
static func landing(trnAt: Transform3D, fltHalf: float, fltDeck: float, objOut: CityMeshBuilder, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	for objInto: CityMeshBuilder in [objOut, objCol]:
		for fltWay: float in [-1.0, 1.0]:
			_part(objInto, trnAt, Vector3((fltHalf - 0.12) * fltWay, FerryMesh.FLT_EDGE * 0.5, fltDeck * 0.5 + 1.0), Vector3(0.24, FerryMesh.FLT_EDGE, fltDeck - 2.0), FerryMesh.COL_WHITE)
			_part(objInto, trnAt, Vector3((fltHalf + FLT_NARROW) * 0.5 * fltWay, FerryMesh.FLT_EDGE * 0.5, fltDeck - 0.12), Vector3(fltHalf - FLT_NARROW, FerryMesh.FLT_EDGE, 0.24), FerryMesh.COL_WHITE)
			_part(objInto, trnAt, Vector3((FLT_NARROW + 0.15) * fltWay, 1.9, fltDeck - 0.5), Vector3(0.3, 3.8, 0.3), FerryMesh.COL_FRAME)
			_part(objInto, trnAt, Vector3(FLT_POSTS * 0.5 * fltWay, FLT_POSTS_HIGH * 0.5, 2.2), Vector3(0.22, FLT_POSTS_HIGH, 0.22), FerryMesh.COL_BAND)
			_part(objInto, trnAt, Vector3((FLT_POSTS * 0.5 + fltHalf) * 0.5 * fltWay, 0.55, 2.2), Vector3(fltHalf - FLT_POSTS * 0.5, 1.1, 0.12), FerryMesh.COL_WHITE)
		_part(objInto, trnAt, Vector3(0.0, 3.95, fltDeck - 0.5), Vector3(FLT_NARROW * 2.0 + 0.6, 0.5, 0.4), FerryMesh.COL_FRAME)
		# A shelter with a bench.
		_part(objInto, trnAt, Vector3(-fltHalf + 0.35, 1.25, fltDeck * 0.5), Vector3(0.1, 2.5, 5.0), FerryMesh.COL_DARK_GLASS)
		_part(objInto, trnAt, Vector3(-fltHalf + 0.9, 2.55, fltDeck * 0.5), Vector3(1.4, 0.12, 5.4), COL_BAND)
		_part(objInto, trnAt, Vector3(-fltHalf + 0.75, 0.23, fltDeck * 0.5), Vector3(0.5, 0.46, 4.0), COL_BENCH)
	_part(objFine, trnAt, Vector3(-fltHalf + 0.9, 2.46, fltDeck * 0.5), Vector3(0.2, 0.05, 4.6), FerryMesh.COL_LAMP)
	_part(objFine, trnAt, Vector3(0.0, 3.68, fltDeck - 0.5), Vector3(FLT_NARROW * 2.0 - 0.8, 0.05, 0.2), FerryMesh.COL_LAMP)
	_part(objFine, trnAt, Vector3(0.0, 0.01, fltDeck - 3.0), Vector3(FLT_GATE * 2.0, 0.02, 0.3), FerryMesh.COL_PAINT)
	FerryMesh.lamp(objFine, objCol, trnAt, Vector2(fltHalf - 0.4, 5.0), 5.0)


static func _part(objInto: CityMeshBuilder, trnAt: Transform3D, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	objInto.box_xf(trnAt * Transform3D(Basis.IDENTITY, vc3At), vc3Size, colIn)
