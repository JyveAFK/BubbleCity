class_name StripedModels
extends RefCounted
## The seven cars and vans that wear stripes (CarStripes), made in code like the rest of TrafficModels, which asks
## for them here: an eighties coupe with scoops, a lifted 4WD van, a low fastback, a boxy two-door, a wagon and a
## big van with porthole windows, and a wedge of a race car. PlayerModels makes yours from the same shapes.
##
## Each is a body and a cabin, drawn as a row of cross-sections (stations) from the nose to the tail:
## [z, bottom, top, half its width at the bottom, half its width at the top], metres. Facing -Z, origin on the
## ground. In the mesh UV.y is where stripes go (1 the sides, 2 the top) and UV2 the spot there, for car_stripes.gdshaderinc.

const COL_RIM: Color = Color(0.5, 0.52, 0.55)
const INT_WHEEL_SIDES: int = 10

## What makes each, by TrafficModels.Kind. hull, cabin: the stations. pillars: from and to along the cabin where its
## sides are painted, not glass. roof: the same for its top. wheels: radius, how far out, the front ones' z, the back ones' z.
const DIC_SHAPES: Dictionary[int, Dictionary] = {
	TrafficModels.Kind.COUPE: {
		"hull": [[-2.3, 0.3, 0.6, 0.8, 0.78], [-2.1, 0.24, 0.68, 0.88, 0.84], [-0.75, 0.24, 0.86, 0.9, 0.86], [1.5, 0.24, 0.92, 0.9, 0.86],
			[2.12, 0.28, 0.92, 0.89, 0.84], [2.3, 0.36, 0.84, 0.84, 0.8]],
		"cabin": [[-0.9, 0.86, 0.86, 0.82, 0.82], [-0.12, 0.87, 1.23, 0.84, 0.66], [0.8, 0.89, 1.26, 0.84, 0.66], [2.0, 0.92, 0.94, 0.8, 0.72]],
		"pillars": [[-0.16, -0.08], [0.6, 0.7], [1.4, 2.0]], "roof": [-0.12, 0.85],
		"wheels": [0.33, 0.8, -1.42, 1.36],
	},
	TrafficModels.Kind.LIFTED_VAN: {
		"hull": [[-2.45, 0.72, 1.2, 0.86, 0.84], [-2.3, 0.64, 1.36, 0.94, 0.92], [-2.05, 0.64, 1.5, 0.95, 0.93], [2.3, 0.64, 1.5, 0.95, 0.93],
			[2.45, 0.72, 1.5, 0.9, 0.9]],
		"cabin": [[-2.1, 1.48, 1.48, 0.92, 0.92], [-1.3, 1.5, 2.3, 0.93, 0.8], [2.2, 1.5, 2.34, 0.93, 0.82], [2.43, 1.5, 2.26, 0.9, 0.78]],
		"pillars": [[-1.34, -1.24], [-0.4, -0.26], [1.0, 1.08], [2.1, 2.43]], "roof": [-1.3, 2.43],
		"wheels": [0.42, 0.84, -1.42, 1.42],
	},
	TrafficModels.Kind.FASTBACK: {
		"hull": [[-2.15, 0.34, 0.6, 0.76, 0.74], [-1.98, 0.24, 0.7, 0.85, 0.81], [-0.7, 0.22, 0.8, 0.875, 0.82], [0.9, 0.22, 0.84, 0.875, 0.83],
			[2.0, 0.28, 0.72, 0.84, 0.78], [2.15, 0.36, 0.64, 0.78, 0.74]],
		"cabin": [[-0.75, 0.8, 0.8, 0.78, 0.78], [0.0, 0.81, 1.14, 0.8, 0.6], [0.65, 0.83, 1.16, 0.8, 0.6], [1.98, 0.72, 0.74, 0.74, 0.62]],
		"pillars": [[-0.04, 0.04], [0.46, 0.53], [0.98, 1.98]], "roof": [0.0, 0.75],
		"wheels": [0.34, 0.77, -1.33, 1.3],
	},
	TrafficModels.Kind.TWO_DOOR: {
		"hull": [[-2.4, 0.34, 0.84, 0.82, 0.8], [-2.3, 0.26, 0.9, 0.87, 0.85], [-0.75, 0.26, 0.95, 0.875, 0.85], [2.3, 0.26, 0.95, 0.875, 0.85],
			[2.4, 0.34, 0.88, 0.84, 0.82]],
		"cabin": [[-0.85, 0.95, 0.95, 0.82, 0.82], [-0.25, 0.95, 1.42, 0.83, 0.7], [1.1, 0.95, 1.43, 0.83, 0.7], [1.72, 0.95, 0.96, 0.8, 0.76]],
		"pillars": [[-0.29, -0.21], [0.42, 0.52], [1.2, 1.72]], "roof": [-0.25, 1.1],
		"wheels": [0.33, 0.77, -1.48, 1.32],
	},
	TrafficModels.Kind.WAGON: {
		"hull": [[-2.3, 0.36, 0.76, 0.8, 0.78], [-2.15, 0.26, 0.83, 0.89, 0.86], [-0.7, 0.26, 0.9, 0.9, 0.86], [2.15, 0.26, 0.92, 0.9, 0.87],
			[2.3, 0.34, 0.88, 0.86, 0.84]],
		"cabin": [[-0.9, 0.9, 0.9, 0.84, 0.84], [-0.15, 0.9, 1.35, 0.85, 0.69], [1.7, 0.91, 1.39, 0.86, 0.72], [2.22, 0.92, 0.95, 0.85, 0.8]],
		"pillars": [[-0.19, -0.11], [0.42, 0.5], [1.05, 2.22]], "roof": [-0.15, 1.7],
		"wheels": [0.33, 0.8, -1.42, 1.34],
	},
	TrafficModels.Kind.CRUISER_VAN: {
		"hull": [[-2.7, 0.5, 1.06, 0.92, 0.9], [-2.55, 0.4, 1.16, 1.0, 0.96], [-1.75, 0.4, 1.28, 1.025, 0.99], [2.55, 0.4, 1.3, 1.025, 1.0],
			[2.7, 0.5, 1.3, 0.98, 0.97]],
		"cabin": [[-1.9, 1.27, 1.27, 0.97, 0.97], [-1.15, 1.28, 2.1, 0.99, 0.87], [2.5, 1.3, 2.15, 1.0, 0.89], [2.68, 1.3, 2.05, 0.97, 0.85]],
		"pillars": [[-1.2, -1.1], [-0.3, -0.18], [0.62, 0.72], [1.3, 2.68]], "roof": [-1.15, 2.68],
		"wheels": [0.38, 0.91, -1.68, 1.6],
	},
	TrafficModels.Kind.WEDGE: {
		"hull": [[-2.25, 0.2, 0.32, 0.88, 0.84], [-2.1, 0.14, 0.42, 0.98, 0.92], [-1.8, 0.14, 0.64, 1.0, 0.92], [0.9, 0.14, 0.8, 1.0, 0.92],
			[2.1, 0.18, 0.82, 1.0, 0.94], [2.25, 0.3, 0.78, 0.95, 0.9]],
		"cabin": [[-0.85, 0.69, 0.69, 0.72, 0.72], [0.2, 0.74, 1.05, 0.76, 0.54], [0.8, 0.78, 1.07, 0.76, 0.54], [1.75, 0.8, 0.83, 0.7, 0.6]],
		"pillars": [[0.14, 0.24], [0.66, 1.75]], "roof": [0.2, 1.75],
		"wheels": [0.31, 0.88, -1.42, 1.42],
	},
}


static func has(intKind: int) -> bool:
	return DIC_SHAPES.has(intKind)


## Adds one to a mesh. bolWheels: off for yours, whose wheels turn by themselves (PlayerModels).
static func build(objTool: SurfaceTool, intKind: int, bolWheels: bool) -> void:
	var dicShape: Dictionary = DIC_SHAPES[intKind]
	var arrHull: Array = dicShape["hull"]
	var arrCabin: Array = dicShape["cabin"]
	# Where the stripes measure from: the nose, the length, the sill and the bottom of the windows.
	var arrSpan: Array[float] = [arrHull[0][0], arrHull[-1][0] - arrHull[0][0], arrHull[2][1], arrHull[3][2]]
	_loft(objTool, arrHull, arrSpan, [], [], true)
	_loft(objTool, arrCabin, arrSpan, dicShape["pillars"], dicShape["roof"], false)
	var arrWheels: Array = dicShape["wheels"]
	for fltSide: float in [-1.0, 1.0]:
		for fltAt: float in [arrWheels[2], arrWheels[3]]:
			# A dark arch on the body, and the wheel standing out of it.
			var fltOut: float = _edge(arrHull, fltAt, 0.45)
			_disc(objTool, Vector3(fltSide * (fltOut + 0.012), arrWheels[0], fltAt), arrWheels[0] * (1.1 if intKind == TrafficModels.Kind.WEDGE else 1.2), fltSide, TrafficModels.COL_TRIM)
			if bolWheels:
				wheel(objTool, Vector3(fltSide * arrWheels[1], arrWheels[0], fltAt), arrWheels[0], fltSide)
	match intKind:
		TrafficModels.Kind.COUPE:
			_box(objTool, Vector3(-0.36, 0.86, -1.15), Vector3(0.42, 0.13, 0.5), TrafficModels.COL_TRIM)
			_box(objTool, Vector3(0.0, 1.27, 0.15), Vector3(0.4, 0.1, 0.42), TrafficModels.COL_TRIM)
			_wing(objTool, 0.72, 1.3, 1.45, 1.0, 0.3)
			_bumpers(objTool, 1.78, -2.3, 2.3, 0.36)
			_mirrors(objTool, 0.93, 0.98, -0.45)
			_lamps(objTool, 0.6, 0.52, -2.31, 0.64, 2.31, 0.36)
		TrafficModels.Kind.LIFTED_VAN:
			# The rack, the lamps on it, the guard at the front and the frame between the wheels.
			for fltSide: float in [-1.0, 1.0]:
				_box(objTool, Vector3(fltSide * 0.66, 2.53, 0.55), Vector3(0.06, 0.06, 2.7), TrafficModels.COL_TRIM)
				for fltAt: float in [-0.5, 1.6]:
					_box(objTool, Vector3(fltSide * 0.66, 2.42, fltAt), Vector3(0.06, 0.2, 0.1), TrafficModels.COL_TRIM)
				_box(objTool, Vector3(fltSide * 0.95, 0.98, -0.02), Vector3(0.03, 0.09, 1.9), TrafficModels.COL_TRIM)
			for intK: int in range(6):
				_box(objTool, Vector3(0.0, 2.55, -0.75 + float(intK) * 0.52), Vector3(1.36, 0.04, 0.08), TrafficModels.COL_TRIM)
			_box(objTool, Vector3(0.0, 0.52, 0.0), Vector3(1.0, 0.24, 4.2), TrafficModels.COL_TRIM)
			_box(objTool, Vector3(0.0, 0.74, -2.45), Vector3(1.84, 0.3, 0.24), TrafficModels.COL_TRIM)
			_box(objTool, Vector3(0.0, 0.76, 2.45), Vector3(1.8, 0.2, 0.16), TrafficModels.COL_TRIM)
			_mirrors(objTool, 1.04, 1.62, -1.5)
			_lamps(objTool, 0.66, 1.02, -2.42, 1.12, 2.45, 0.34)
		TrafficModels.Kind.FASTBACK:
			# Slats over the back window.
			for intK: int in range(4):
				var fltAt: float = 0.98 + float(intK) * 0.22
				_box(objTool, Vector3(0.0, lerpf(1.16, 0.74, (fltAt - 0.65) / 1.33) + 0.025, fltAt), Vector3(1.05, 0.03, 0.12), TrafficModels.COL_TRIM)
			_bumpers(objTool, 1.66, -2.14, 2.14, 0.34)
			_mirrors(objTool, 0.9, 0.9, -0.35)
			_box(objTool, Vector3(0.0, 0.5, -2.13), Vector3(0.8, 0.18, 0.06), TrafficModels.COL_TRIM)
			# Two lamps a side.
			for fltIn: float in [0.5, 0.68]:
				for fltSide: float in [-1.0, 1.0]:
					_box(objTool, Vector3(fltSide * fltIn, 0.52, -2.16), Vector3(0.14, 0.14, 0.05), TrafficModels.COL_HEADLIGHT, TrafficModels.Part.HEADLIGHT)
			_tails(objTool, 0.58, 0.54, 2.16, 0.4)
			_indicators(objTool, 0.77, 0.46, -2.1, 0.54, 2.12)
		TrafficModels.Kind.TWO_DOOR:
			_bumpers(objTool, 1.78, -2.42, 2.42, 0.44)
			_box(objTool, Vector3(0.0, 0.68, -2.4), Vector3(0.84, 0.2, 0.05), TrafficModels.COL_TRIM)
			_box(objTool, Vector3(0.0, 1.0, 2.26), Vector3(1.6, 0.07, 0.22), Color.WHITE, TrafficModels.Part.PAINT)
			_mirrors(objTool, 0.92, 1.05, -0.45)
			_lamps(objTool, 0.6, 0.68, -2.41, 0.68, 2.41, 0.3)
		TrafficModels.Kind.WAGON:
			_portholes(objTool, arrCabin, 1.55, 1.15, 0.15)
			for fltSide: float in [-1.0, 1.0]:
				_box(objTool, Vector3(fltSide * 0.55, 1.45, 0.85), Vector3(0.04, 0.04, 1.5), COL_RIM)
				for fltAt: float in [0.15, 1.55]:
					_box(objTool, Vector3(fltSide * 0.55, 1.4, fltAt), Vector3(0.04, 0.1, 0.06), COL_RIM)
			_bumpers(objTool, 1.76, -2.32, 2.32, 0.42, COL_RIM)
			_box(objTool, Vector3(0.0, 0.62, -2.3), Vector3(0.8, 0.16, 0.05), TrafficModels.COL_TRIM)
			_mirrors(objTool, 0.94, 1.0, -0.45)
			_lamps(objTool, 0.6, 0.63, -2.31, 0.7, 2.31, 0.28)
		TrafficModels.Kind.CRUISER_VAN:
			_portholes(objTool, arrCabin, 1.98, 1.74, 0.21)
			for fltSide: float in [-1.0, 1.0]:
				_box(objTool, Vector3(fltSide * 0.66, 2.22, 1.5), Vector3(0.05, 0.05, 1.8), COL_RIM)
				for fltAt: float in [0.7, 2.3]:
					_box(objTool, Vector3(fltSide * 0.66, 2.17, fltAt), Vector3(0.05, 0.12, 0.07), COL_RIM)
			_bumpers(objTool, 2.0, -2.72, 2.72, 0.56, COL_RIM)
			_box(objTool, Vector3(0.0, 0.84, -2.7), Vector3(1.0, 0.26, 0.05), TrafficModels.COL_TRIM)
			_mirrors(objTool, 1.12, 1.45, -1.25)
			_lamps(objTool, 0.7, 0.86, -2.71, 0.95, 2.71, 0.24)
		TrafficModels.Kind.WEDGE:
			for fltSide: float in [-1.0, 1.0]:
				# The scoops behind the doors, and the ends of the wing.
				_box(objTool, Vector3(fltSide * 0.86, 0.86, 1.05), Vector3(0.2, 0.18, 0.7), TrafficModels.COL_TRIM)
				_box(objTool, Vector3(fltSide * 0.96, 0.98, 2.02), Vector3(0.05, 0.3, 0.44), TrafficModels.COL_TRIM)
			_box(objTool, Vector3(0.0, 1.12, 2.02), Vector3(1.9, 0.05, 0.42), Color.WHITE, TrafficModels.Part.PAINT)
			_box(objTool, Vector3(0.0, 0.13, -2.2), Vector3(1.86, 0.06, 0.34), TrafficModels.COL_TRIM)
			_box(objTool, Vector3(0.0, 0.32, 2.23), Vector3(1.7, 0.22, 0.1), TrafficModels.COL_TRIM)
			_mirrors(objTool, 0.88, 0.86, -0.3)
			_lamps(objTool, 0.62, 0.32, -2.2, 0.62, 2.26, 0.4)


## Where a body's wheels go: [radius, how far out, the front ones' z, the back ones' z].
static func wheels(intKind: int) -> Array[float]:
	var arrOut: Array[float] = []
	arrOut.assign(DIC_SHAPES[intKind]["wheels"])
	return arrOut


# ---------------------------------------------------------------- the parts

## A shape through its stations. Its sides and top are glass between arrPillars and off arrRoof, and all paint
## with bolPaint, which also closes its ends.
static func _loft(objTool: SurfaceTool, arrStations: Array, arrSpan: Array[float], arrPillars: Array, arrRoof: Array, bolPaint: bool) -> void:
	var arrCuts: Array[float] = []
	for arrStation: Array in arrStations:
		arrCuts.append(arrStation[0])
	for arrPillar: Array in arrPillars:
		arrCuts.append_array([arrPillar[0], arrPillar[1]])
	arrCuts.append_array(arrRoof)
	arrCuts.sort()
	for intI: int in range(arrCuts.size() - 1):
		if arrCuts[intI + 1] - arrCuts[intI] < 0.001:
			continue
		var fltMid: float = (arrCuts[intI] + arrCuts[intI + 1]) * 0.5
		var bolSides: bool = bolPaint
		for arrPillar: Array in arrPillars:
			bolSides = bolSides or (fltMid > arrPillar[0] and fltMid < arrPillar[1])
		var bolTop: bool = bolPaint or (not arrRoof.is_empty() and fltMid > arrRoof[0] and fltMid < arrRoof[1])
		var arrA: Array[float] = _station(arrStations, arrCuts[intI])
		var arrB: Array[float] = _station(arrStations, arrCuts[intI + 1])
		for fltSide: float in [-1.0, 1.0]:
			_face(objTool, [Vector3(fltSide * arrA[3], arrA[1], arrA[0]), Vector3(fltSide * arrA[4], arrA[2], arrA[0]),
				Vector3(fltSide * arrB[4], arrB[2], arrB[0]), Vector3(fltSide * arrB[3], arrB[1], arrB[0])], Vector3(fltSide, 0.0, 0.0), arrSpan, 1 if bolSides else 0)
		_face(objTool, [Vector3(-arrA[4], arrA[2], arrA[0]), Vector3(arrA[4], arrA[2], arrA[0]), Vector3(arrB[4], arrB[2], arrB[0]),
			Vector3(-arrB[4], arrB[2], arrB[0])], Vector3.UP, arrSpan, 2 if bolTop else 0)
	for intEnd: int in [0, -1]:
		var arrE: Array = arrStations[intEnd]
		_face(objTool, [Vector3(-arrE[3], arrE[1], arrE[0]), Vector3(-arrE[4], arrE[2], arrE[0]), Vector3(arrE[4], arrE[2], arrE[0]),
			Vector3(arrE[3], arrE[1], arrE[0])], Vector3.FORWARD if intEnd == 0 else Vector3.BACK, arrSpan, 3 if bolPaint else 0)


## The cross-section at a z between two stations.
static func _station(arrStations: Array, fltZ: float) -> Array[float]:
	var intI: int = 0
	while intI < arrStations.size() - 2 and fltZ > arrStations[intI + 1][0]:
		intI += 1
	var fltF: float = clampf(inverse_lerp(arrStations[intI][0], arrStations[intI + 1][0], fltZ), 0.0, 1.0)
	var arrOut: Array[float] = [fltZ]
	for intK: int in range(1, 5):
		arrOut.append(lerpf(arrStations[intI][intK], arrStations[intI + 1][intK], fltF))
	return arrOut


## How far out a shape's side is at a z and a height, metres.
static func _edge(arrStations: Array, fltZ: float, fltY: float) -> float:
	var arrAt: Array[float] = _station(arrStations, fltZ)
	return lerpf(arrAt[3], arrAt[4], clampf(inverse_lerp(arrAt[1], arrAt[2], fltY), 0.0, 1.0))


## A flat face seen from vc3Out. intPaint: 0 glass, 1 a painted side, 2 a painted top, 3 paint without stripes.
static func _face(objTool: SurfaceTool, arrPoints: Array[Vector3], vc3Out: Vector3, arrSpan: Array[float], intPaint: int) -> void:
	for arrThree: Array in [[0, 1, 2], [0, 2, 3]]:
		var vc3A: Vector3 = arrPoints[arrThree[0]]
		var vc3B: Vector3 = arrPoints[arrThree[1]]
		var vc3C: Vector3 = arrPoints[arrThree[2]]
		var vc3Turn: Vector3 = (vc3B - vc3A).cross(vc3C - vc3A)
		if vc3Turn.length() < 0.00001:
			continue
		var arrCorners: Array[Vector3] = [vc3A, vc3B, vc3C]
		if vc3Turn.dot(vc3Out) > 0.0:
			arrCorners.reverse()
		for vc3P: Vector3 in arrCorners:
			objTool.set_color(TrafficModels.COL_GLASS if intPaint == 0 else Color.WHITE)
			objTool.set_uv(Vector2(float(TrafficModels.Part.FIXED if intPaint == 0 else TrafficModels.Part.PAINT), float(intPaint % 3)))
			objTool.set_uv2(Vector2((vc3P.z - arrSpan[0]) / arrSpan[1], vc3P.x if intPaint == 2 else (vc3P.y - arrSpan[2]) / (arrSpan[3] - arrSpan[2])))
			objTool.add_vertex(vc3P)


static func _box(objTool: SurfaceTool, vc3At: Vector3, vc3Size: Vector3, colIn: Color, intPart: int = TrafficModels.Part.FIXED) -> void:
	objTool.set_uv2(Vector2.ZERO)
	TrafficModels._box(objTool, vc3At, vc3Size, colIn, intPart)


## A flat round thing facing out to one side.
static func _disc(objTool: SurfaceTool, vc3At: Vector3, fltR: float, fltSide: float, colIn: Color) -> void:
	var arrRound: Array[Vector3] = []
	for intK: int in range(INT_WHEEL_SIDES):
		var fltTurn: float = TAU * (float(intK) + 0.5) / float(INT_WHEEL_SIDES)
		arrRound.append(vc3At + Vector3(0.0, sin(fltTurn), cos(fltTurn)) * fltR)
	_fan(objTool, arrRound, fltSide, colIn)


static func _fan(objTool: SurfaceTool, arrRound: Array[Vector3], fltSide: float, colIn: Color) -> void:
	objTool.set_uv2(Vector2.ZERO)
	for intK: int in range(1, arrRound.size() - 1):
		_flat(objTool, [arrRound[0], arrRound[intK], arrRound[intK + 1]], Vector3(fltSide, 0.0, 0.0), colIn)


static func _flat(objTool: SurfaceTool, arrThree: Array[Vector3], vc3Out: Vector3, colIn: Color) -> void:
	if (arrThree[1] - arrThree[0]).cross(arrThree[2] - arrThree[0]).dot(vc3Out) > 0.0:
		arrThree.reverse()
	for vc3P: Vector3 in arrThree:
		objTool.set_color(colIn)
		objTool.set_uv(Vector2(float(TrafficModels.Part.FIXED), 0.0))
		objTool.add_vertex(vc3P)


## A tyre with a rim on its outer side.
static func wheel(objTool: SurfaceTool, vc3At: Vector3, fltR: float, fltSide: float) -> void:
	var fltHalf: float = 0.12
	_disc(objTool, vc3At + Vector3(fltSide * fltHalf, 0.0, 0.0), fltR, fltSide, TrafficModels.COL_TYRE)
	_disc(objTool, vc3At + Vector3(fltSide * (fltHalf + 0.008), 0.0, 0.0), fltR * 0.58, fltSide, COL_RIM)
	_disc(objTool, vc3At + Vector3(fltSide * (fltHalf + 0.016), 0.0, 0.0), fltR * 0.2, fltSide, TrafficModels.COL_TRIM)
	for intK: int in range(INT_WHEEL_SIDES):
		var arrEdge: Array[Vector3] = []
		for intEnd: int in [intK, intK + 1]:
			var fltTurn: float = TAU * (float(intEnd) + 0.5) / float(INT_WHEEL_SIDES)
			arrEdge.append(Vector3(0.0, sin(fltTurn), cos(fltTurn)) * fltR)
		var vc3In: Vector3 = Vector3(fltHalf, 0.0, 0.0)
		var vc3Out: Vector3 = arrEdge[0] + arrEdge[1]
		_flat(objTool, [vc3At + arrEdge[0] - vc3In, vc3At + arrEdge[1] - vc3In, vc3At + arrEdge[1] + vc3In], vc3Out, TrafficModels.COL_TYRE)
		_flat(objTool, [vc3At + arrEdge[0] - vc3In, vc3At + arrEdge[1] + vc3In, vc3At + arrEdge[0] + vc3In], vc3Out, TrafficModels.COL_TYRE)


## A round window with a bright rim in each side of the cabin, lying on its slope.
static func _portholes(objTool: SurfaceTool, arrCabin: Array, fltZ: float, fltY: float, fltR: float) -> void:
	for fltSide: float in [-1.0, 1.0]:
		for arrRing: Array in [[fltR * 1.22, 0.012, COL_RIM], [fltR, 0.02, TrafficModels.COL_GLASS]]:
			var arrRound: Array[Vector3] = []
			for intK: int in range(12):
				var fltTurn: float = TAU * float(intK) / 12.0
				var fltAtY: float = fltY + sin(fltTurn) * arrRing[0]
				var fltAtZ: float = fltZ + cos(fltTurn) * arrRing[0]
				arrRound.append(Vector3(fltSide * (_edge(arrCabin, fltAtZ, fltAtY) + arrRing[1]), fltAtY, fltAtZ))
			_fan(objTool, arrRound, fltSide, arrRing[2])


static func _bumpers(objTool: SurfaceTool, fltWide: float, fltFront: float, fltBack: float, fltY: float, colIn: Color = TrafficModels.COL_TRIM) -> void:
	_box(objTool, Vector3(0.0, fltY, fltFront + 0.02), Vector3(fltWide, 0.13, 0.16), colIn)
	_box(objTool, Vector3(0.0, fltY, fltBack - 0.02), Vector3(fltWide, 0.13, 0.16), colIn)


static func _mirrors(objTool: SurfaceTool, fltX: float, fltY: float, fltZ: float) -> void:
	for fltSide: float in [-1.0, 1.0]:
		_box(objTool, Vector3(fltSide * fltX, fltY, fltZ), Vector3(0.16, 0.11, 0.09), TrafficModels.COL_TRIM)


## A wing on two posts: how far out the posts are, its height, z, the height its posts start at and its depth.
static func _wing(objTool: SurfaceTool, fltX: float, fltY: float, fltZ: float, fltFoot: float, fltDeep: float) -> void:
	_box(objTool, Vector3(0.0, fltY, fltZ), Vector3(fltX * 2.0, 0.05, fltDeep), TrafficModels.COL_TRIM)
	for fltSide: float in [-1.0, 1.0]:
		_box(objTool, Vector3(fltSide * (fltX - 0.08), (fltY + fltFoot) * 0.5, fltZ), Vector3(0.05, fltY - fltFoot, fltDeep * 0.7), TrafficModels.COL_TRIM)


## Its lamps: how far out, then the height and z of the front ones, and of the back ones, and how wide those are.
static func _lamps(objTool: SurfaceTool, fltX: float, fltFrontY: float, fltFront: float, fltBackY: float, fltBack: float, fltTail: float) -> void:
	for fltSide: float in [-1.0, 1.0]:
		_box(objTool, Vector3(fltSide * fltX, fltFrontY, fltFront), Vector3(0.28, 0.13, 0.06), TrafficModels.COL_HEADLIGHT, TrafficModels.Part.HEADLIGHT)
	_tails(objTool, fltX, fltBackY, fltBack, fltTail)
	_indicators(objTool, fltX + 0.19, fltFrontY, fltFront + 0.02, fltBackY, fltBack - 0.02)


static func _tails(objTool: SurfaceTool, fltX: float, fltY: float, fltZ: float, fltWide: float) -> void:
	for fltSide: float in [-1.0, 1.0]:
		_box(objTool, Vector3(fltSide * (fltX - 0.03), fltY, fltZ), Vector3(fltWide, 0.13, 0.05), TrafficModels.COL_TAIL, TrafficModels.Part.TAIL)


static func _indicators(objTool: SurfaceTool, fltX: float, fltFrontY: float, fltFront: float, fltBackY: float, fltBack: float) -> void:
	for fltSide: float in [-1.0, 1.0]:
		var intPart: int = TrafficModels.Part.LEFT if fltSide < 0.0 else TrafficModels.Part.RIGHT
		_box(objTool, Vector3(fltSide * fltX, fltFrontY, fltFront), Vector3(0.09, 0.12, 0.08), TrafficModels.COL_AMBER, intPart)
		_box(objTool, Vector3(fltSide * fltX, fltBackY, fltBack), Vector3(0.09, 0.12, 0.08), TrafficModels.COL_AMBER, intPart)
