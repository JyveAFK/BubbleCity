class_name TrafficModels
extends RefCounted
## Placeholder models, made in code, for the traffic: one mesh a kind, all facing -Z with the origin
## on the ground, drawn many at a time (TrafficDraw). Swap in your own with the Models dock (OwnModels).
##
## Vertex colours, and UV.x says what a part is (Part), so traffic.gdshader can paint each car its own
## colour and work its lights. The second surface is the pool of light its headlights throw on the road.

enum Kind { SALOON, HATCHBACK, SPORTS, VAN, TRUCK, POLICE, MOTORBIKE }

const STR_NAMES: Array[String] = ["saloon", "hatchback", "sports car", "van", "truck", "police car", "motorbike"]
## Length, width and height of each, metres.
const ARR_SIZES: Array[Vector3] = [Vector3(1.8, 1.45, 4.5), Vector3(1.7, 1.5, 3.8), Vector3(1.85, 1.15, 4.4),
	Vector3(1.95, 2.2, 5.2), Vector3(2.3, 3.1, 7.6), Vector3(1.85, 1.5, 4.7), Vector3(0.7, 1.6, 2.1)]
## How common each is among the ordinary traffic.
const ARR_COMMON: Array[float] = [5.0, 4.0, 0.6, 2.2, 1.2, 0.25, 0.8]

enum Part { FIXED, PAINT, HEADLIGHT, TAIL, LEFT, RIGHT, BLUE, RED, UNDERGLOW, POOL }

const COL_TYRE: Color = Color(0.03, 0.03, 0.035)
const COL_GLASS: Color = Color(0.05, 0.08, 0.11)
const COL_TRIM: Color = Color(0.09, 0.09, 0.1)
const COL_CARGO: Color = Color(0.5, 0.51, 0.53)
const COL_SKIN: Color = Color(0.1, 0.1, 0.12)
const COL_HEADLIGHT: Color = Color(1.0, 0.95, 0.82)
const COL_TAIL: Color = Color(1.0, 0.07, 0.04)
const COL_AMBER: Color = Color(1.0, 0.5, 0.05)
const COL_BLUE: Color = Color(0.08, 0.25, 1.0)
## What cars get painted. The sports cars' neon underneath is the brighter version of theirs.
const ARR_PAINT: Array[Color] = [Color(0.55, 0.57, 0.6), Color(0.12, 0.13, 0.15), Color(0.75, 0.76, 0.74), Color(0.3, 0.05, 0.05),
	Color(0.07, 0.13, 0.28), Color(0.08, 0.2, 0.17), Color(0.32, 0.29, 0.22), Color(0.2, 0.22, 0.26)]
const ARR_LOUD: Array[Color] = [Color(0.95, 0.35, 0.02), Color(0.1, 0.85, 0.75), Color(0.85, 0.08, 0.5), Color(0.9, 0.8, 0.05), Color(0.35, 0.15, 0.95)]


static func make(intKind: int) -> ArrayMesh:
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	objTool.set_smooth_group(-1) # Flat faces.
	var vc3Size: Vector3 = ARR_SIZES[intKind]
	var fltW: float = vc3Size.x
	var fltEnd: float = vc3Size.z * 0.5
	match intKind:
		Kind.SALOON, Kind.POLICE:
			_car(objTool, vc3Size, 0.9, -0.45, 1.35, 0.35)
			if intKind == Kind.POLICE:
				_box(objTool, Vector3(0.0, 0.62, 0.0), Vector3(fltW + 0.03, 0.3, 1.9), Color(0.85, 0.86, 0.88), Part.FIXED)
				_box(objTool, Vector3(-0.36, 1.56, 0.2), Vector3(0.62, 0.15, 0.26), COL_BLUE, Part.BLUE)
				_box(objTool, Vector3(0.36, 1.56, 0.2), Vector3(0.62, 0.15, 0.26), COL_TAIL, Part.RED)
		Kind.HATCHBACK:
			_car(objTool, vc3Size, 0.95, -0.45, 1.75, 0.2)
		Kind.SPORTS:
			_car(objTool, vc3Size, 0.74, -0.2, 1.5, 0.75)
			_box(objTool, Vector3(0.0, 1.02, fltEnd - 0.2), Vector3(fltW * 0.94, 0.05, 0.32), COL_TRIM, Part.FIXED)
			for fltSide: float in [-1.0, 1.0]:
				_box(objTool, Vector3(fltSide * 0.6, 0.88, fltEnd - 0.2), Vector3(0.05, 0.26, 0.2), COL_TRIM, Part.FIXED)
				_box(objTool, Vector3(fltSide * (fltW * 0.5 + 0.005), 0.2, 0.0), Vector3(0.03, 0.05, 2.3), Color.WHITE, Part.UNDERGLOW)
			_box(objTool, Vector3(0.0, 0.17, 0.0), Vector3(fltW * 0.8, 0.02, 3.4), Color.WHITE, Part.UNDERGLOW)
		Kind.VAN:
			_box(objTool, Vector3(0.0, 1.26, 0.45), Vector3(fltW, 1.84, 4.3), Color.WHITE, Part.PAINT)
			_box(objTool, Vector3(0.0, 0.78, -2.1), Vector3(fltW * 0.98, 0.88, 1.0), Color.WHITE, Part.PAINT)
			_slope(objTool, fltW * 0.94, 1.22, -2.35, 2.05, -1.7, COL_GLASS)
			_box(objTool, Vector3(0.0, 1.62, -1.25), Vector3(fltW + 0.02, 0.5, 0.75), COL_GLASS, Part.FIXED)
			_wheels(objTool, fltW, 0.37, 1.65)
			_lamps(objTool, fltW, fltEnd, 0.85, 1.05)
		Kind.TRUCK:
			_box(objTool, Vector3(0.0, 1.5, -2.85), Vector3(fltW * 0.96, 1.9, 1.8), Color.WHITE, Part.PAINT)
			_box(objTool, Vector3(0.0, 1.95, -3.72), Vector3(fltW * 0.88, 0.75, 0.1), COL_GLASS, Part.FIXED)
			_box(objTool, Vector3(0.0, 0.62, 0.3), Vector3(1.0, 0.3, 6.6), COL_TRIM, Part.FIXED)
			_box(objTool, Vector3(0.0, 1.95, 0.95), Vector3(fltW, 2.3, 5.6), COL_CARGO, Part.FIXED)
			_box(objTool, Vector3(0.0, 1.9, 0.95), Vector3(fltW + 0.02, 0.35, 5.0), Color.WHITE, Part.PAINT)
			_wheels(objTool, fltW, 0.46, 2.45)
			_lamps(objTool, fltW, fltEnd, 0.75, 0.75)
		Kind.MOTORBIKE:
			for fltZ: float in [-0.72, 0.72]:
				_box(objTool, Vector3(0.0, 0.32, fltZ), Vector3(0.14, 0.64, 0.45), COL_TYRE, Part.FIXED)
				_box(objTool, Vector3(0.0, 0.32, fltZ), Vector3(0.13, 0.45, 0.64), COL_TYRE, Part.FIXED)
			_box(objTool, Vector3(0.0, 0.62, 0.0), Vector3(0.3, 0.42, 1.2), Color.WHITE, Part.PAINT)
			_box(objTool, Vector3(0.0, 0.92, -0.55), Vector3(0.36, 0.3, 0.3), Color.WHITE, Part.PAINT)
			_box(objTool, Vector3(0.0, 0.88, 0.42), Vector3(0.26, 0.1, 0.8), COL_TRIM, Part.FIXED)
			_box(objTool, Vector3(0.0, 1.05, -0.45), Vector3(0.7, 0.05, 0.05), COL_TRIM, Part.FIXED)
			# The rider.
			_box(objTool, Vector3(0.0, 1.2, 0.18), Vector3(0.42, 0.6, 0.32), COL_SKIN, Part.FIXED)
			_box(objTool, Vector3(0.0, 1.62, 0.05), Vector3(0.27, 0.28, 0.3), Color.WHITE, Part.PAINT)
			for fltSide: float in [-1.0, 1.0]:
				_box(objTool, Vector3(fltSide * 0.23, 0.72, 0.05), Vector3(0.14, 0.55, 0.4), COL_SKIN, Part.FIXED)
				_box(objTool, Vector3(fltSide * 0.28, 1.2, -0.15), Vector3(0.1, 0.12, 0.62), COL_SKIN, Part.FIXED)
				var intPart: int = Part.LEFT if fltSide < 0.0 else Part.RIGHT
				_box(objTool, Vector3(fltSide * 0.2, 0.86, 1.0), Vector3(0.07, 0.07, 0.05), COL_AMBER, intPart)
			_box(objTool, Vector3(0.0, 0.92, -0.72), Vector3(0.24, 0.18, 0.06), COL_HEADLIGHT, Part.HEADLIGHT)
			_box(objTool, Vector3(0.0, 0.86, 1.02), Vector3(0.22, 0.09, 0.05), COL_TAIL, Part.TAIL)
	objTool.generate_normals()
	var mshOut: ArrayMesh = objTool.commit()
	add_pool(mshOut, intKind)
	return mshOut


## Adds the surface with the light on the road: a fan ahead, bright by the car and gone at the far end.
static func add_pool(mshOut: ArrayMesh, intKind: int) -> void:
	var fltW: float = ARR_SIZES[intKind].x
	var fltEnd: float = ARR_SIZES[intKind].z * 0.5
	var objPool: SurfaceTool = SurfaceTool.new()
	objPool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fltNear: float = fltW * 0.4
	for arrBand: Array in [[0.0, 0.0, 3.0, 1.0], [3.0, 1.0, 13.0, 0.0]]:
		var fltZ0: float = -fltEnd - float(arrBand[0])
		var fltZ1: float = -fltEnd - float(arrBand[2])
		var fltX0: float = fltNear + float(arrBand[0]) * 0.2
		var fltX1: float = fltNear + float(arrBand[2]) * 0.2
		# Across: dark, bright, bright, dark.
		for intK: int in range(3):
			var arrAcross: Array[float] = [-1.0, -0.45, 0.45, 1.0]
			var arrBright: Array[float] = [0.0, 1.0, 1.0, 0.0]
			for arrCorner: Array in [[intK, 0], [intK, 1], [intK + 1, 1], [intK, 0], [intK + 1, 1], [intK + 1, 0]]:
				var bolFar: bool = arrCorner[1] == 1
				var fltBright: float = arrBright[arrCorner[0]] * float(arrBand[3] if bolFar else arrBand[1])
				objPool.set_uv(Vector2(float(Part.POOL), 0.0))
				objPool.set_normal(Vector3.UP)
				objPool.set_color(Color(fltBright, fltBright, fltBright))
				objPool.add_vertex(Vector3(arrAcross[arrCorner[0]] * (fltX1 if bolFar else fltX0), 0.1, fltZ1 if bolFar else fltZ0))
	objPool.commit(mshOut)


## A car: a body up to fltWaist, and a glass cabin with a painted roof from fltFront to fltBack along
## it, its windscreen leaning back by fltLean.
static func _car(objTool: SurfaceTool, vc3Size: Vector3, fltWaist: float, fltFront: float, fltBack: float, fltLean: float) -> void:
	var fltW: float = vc3Size.x
	var fltEnd: float = vc3Size.z * 0.5
	_box(objTool, Vector3(0.0, (fltWaist + 0.24) * 0.5, 0.0), Vector3(fltW, fltWaist - 0.24, vc3Size.z - 0.1), Color.WHITE, Part.PAINT)
	_box(objTool, Vector3(0.0, 0.34, 0.0), Vector3(fltW * 0.96, 0.2, vc3Size.z), COL_TRIM, Part.FIXED)
	_box(objTool, Vector3(0.0, (fltWaist + vc3Size.y) * 0.5 - 0.03, (fltFront + fltBack) * 0.5), Vector3(fltW * 0.86, vc3Size.y - fltWaist - 0.06, fltBack - fltFront), COL_GLASS, Part.FIXED)
	_slope(objTool, fltW * 0.86, fltWaist, fltFront - fltLean - 0.25, vc3Size.y - 0.06, fltFront, COL_GLASS)
	_slope(objTool, fltW * 0.86, fltWaist, fltBack + fltLean * 0.7 + 0.1, vc3Size.y - 0.06, fltBack, COL_GLASS)
	_box(objTool, Vector3(0.0, vc3Size.y - 0.03, (fltFront + fltBack) * 0.5), Vector3(fltW * 0.86, 0.06, fltBack - fltFront), Color.WHITE, Part.PAINT)
	_wheels(objTool, fltW, 0.33, fltEnd - 0.85)
	_lamps(objTool, fltW, fltEnd, fltWaist - 0.2, fltWaist - 0.2)


static func _wheels(objTool: SurfaceTool, fltW: float, fltR: float, fltZ: float) -> void:
	for fltX: float in [-fltW * 0.5 + 0.1, fltW * 0.5 - 0.1]:
		for fltAt: float in [-fltZ, fltZ]:
			# Two boxes make an eight-sided wheel, near enough.
			_box(objTool, Vector3(fltX, fltR, fltAt), Vector3(0.24, fltR * 2.0, fltR * 1.1), COL_TYRE, Part.FIXED)
			_box(objTool, Vector3(fltX, fltR, fltAt), Vector3(0.24, fltR * 1.1, fltR * 2.0), COL_TYRE, Part.FIXED)


static func _lamps(objTool: SurfaceTool, fltW: float, fltEnd: float, fltFrontY: float, fltBackY: float) -> void:
	for fltSide: float in [-1.0, 1.0]:
		var intPart: int = Part.LEFT if fltSide < 0.0 else Part.RIGHT
		_box(objTool, Vector3(fltSide * fltW * 0.34, fltFrontY, -fltEnd), Vector3(0.36, 0.15, 0.06), COL_HEADLIGHT, Part.HEADLIGHT)
		_box(objTool, Vector3(fltSide * fltW * 0.34, fltBackY, fltEnd), Vector3(0.36, 0.13, 0.06), COL_TAIL, Part.TAIL)
		_box(objTool, Vector3(fltSide * (fltW * 0.5 - 0.04), fltFrontY, -fltEnd + 0.04), Vector3(0.11, 0.11, 0.1), COL_AMBER, intPart)
		_box(objTool, Vector3(fltSide * (fltW * 0.5 - 0.04), fltBackY, fltEnd - 0.04), Vector3(0.11, 0.11, 0.1), COL_AMBER, intPart)


static func _box(objTool: SurfaceTool, vc3At: Vector3, vc3Size: Vector3, colIn: Color, intPart: int) -> void:
	var vc3H: Vector3 = vc3Size * 0.5
	for vc3N: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var vc3U: Vector3 = Vector3(vc3N.y, vc3N.z, vc3N.x)
		var vc3V: Vector3 = vc3N.cross(vc3U)
		_quad(objTool, vc3At + (vc3N - vc3U - vc3V) * vc3H, vc3At + (vc3N - vc3U + vc3V) * vc3H,
			vc3At + (vc3N + vc3U + vc3V) * vc3H, vc3At + (vc3N + vc3U - vc3V) * vc3H, colIn, intPart)


## A leaning window right across a car, from (fltY0, fltZ0) up to (fltY1, fltZ1), with its two sides.
static func _slope(objTool: SurfaceTool, fltW: float, fltY0: float, fltZ0: float, fltY1: float, fltZ1: float, colIn: Color) -> void:
	var fltX: float = fltW * 0.5
	var fltTurn: float = 1.0 if fltZ0 < fltZ1 else -1.0
	_quad(objTool, Vector3(fltX * fltTurn, fltY0, fltZ0), Vector3(fltX * fltTurn, fltY1, fltZ1), Vector3(-fltX * fltTurn, fltY1, fltZ1), Vector3(-fltX * fltTurn, fltY0, fltZ0), colIn, Part.FIXED)
	for fltSide: float in [-1.0, 1.0]:
		var arrSide: Array[Vector3] = [Vector3(fltX * fltSide, fltY0, fltZ0), Vector3(fltX * fltSide, fltY0, fltZ1), Vector3(fltX * fltSide, fltY1, fltZ1)]
		if fltSide * fltTurn > 0.0:
			arrSide.reverse()
		for vc3P: Vector3 in arrSide:
			objTool.set_color(colIn)
			objTool.set_uv(Vector2(float(Part.FIXED), 0.0))
			objTool.add_vertex(vc3P)


static func _quad(objTool: SurfaceTool, vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3D: Vector3, colIn: Color, intPart: int) -> void:
	for vc3P: Vector3 in [vc3A, vc3B, vc3C, vc3A, vc3C, vc3D]:
		objTool.set_color(colIn)
		objTool.set_uv(Vector2(float(intPart), 0.0))
		objTool.add_vertex(vc3P)
