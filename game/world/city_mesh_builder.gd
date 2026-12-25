class_name CityMeshBuilder
extends RefCounted
## One mesh surface's arrays as they are filled (on a worker thread): flat polygons, prisms,
## quads, boxes and thin walls, with vertex colours. Vertex colour alpha is not transparency:
## the city's shaders use it as how much the colour glows. UV.x 1 marks building walls
## (windows), UV.y is the share of windows lit; UV.x -1 marks natural ground (rough). Godot's front faces wind clockwise, so every
## helper here winds its faces that way (quad_out turns a quad round to face where asked).

var pckVerts: PackedVector3Array = PackedVector3Array()
var pckNormals: PackedVector3Array = PackedVector3Array()
var pckColours: PackedColorArray = PackedColorArray()
var pckUvs: PackedVector2Array = PackedVector2Array()
## M3: building walls carry their own coordinates (metres along the wall, scaled so a whole
## number of window columns fits, and metres above the building's foot); zero elsewhere.
var pckUv2s: PackedVector2Array = PackedVector2Array()

## M4 (DESIGN.md 3.6): when bolTerrain is on, every vertex is lifted by the ground height under
## it (CityGen.ground_height at vc2Origin + the local x, z), so roads, slabs and walls follow
## the hills. Callers still pass heights above the ground, as they did on the flat city.
## Buildings and other standing things use a pad instead: fltPad, set by set_pad(), is one
## lift for everything built while it is set (the lowest ground under the footprint), so
## they stay upright and never float. Water and bridge decks switch bolTerrain off.
var bolTerrain: bool = false
## The world position of this cell's local (0, 0): x, z metres.
var vc2Origin: Vector2 = Vector2.ZERO
## A constant lift used instead of the ground under each vertex (NAN: none).
var fltPad: float = NAN
## The UV that plain parts (no UV of their own) get: which people's they are and whether they are
## metal (set_people). Zero: nobody's, drawn from the vertex colour alone.
var vc2PlainUv: Vector2 = Vector2.ZERO
## The cell's repeated objects (shared by all its builders; null: instance() does nothing).
var objInstances: CityInstances = null
## Flat polygons are cut into triangles no longer than this (metres) so they follow the ground.
const FLT_MAX_EDGE: float = 20.0
## The ground is asked for on a grid this size (metres) and blended between, once per grid
## point per cell: asking for every vertex made cells many times slower to build.
const FLT_HEIGHT_GRID: float = 16.0
## Grid square -> its corners' ground heights, and grid point -> height; both shared by all of
## one cell's builders (one worker thread).
var dicHeights: Dictionary[Vector2i, Vector4] = {}
var dicCorners: Dictionary[Vector2i, float] = {}


## Turns terrain following on for the cell whose local origin is at world (fltX, fltZ).
func use_terrain(fltX: float, fltZ: float, dicShared: Dictionary[Vector2i, Vector4],
		dicSharedCorners: Dictionary[Vector2i, float]) -> void:
	bolTerrain = CityGen.objTerrain != null
	vc2Origin = Vector2(fltX, fltZ)
	dicHeights = dicShared
	dicCorners = dicSharedCorners


## The ground height under local (fltX, fltZ): 0 when terrain following is off.
func ground_at(fltX: float, fltZ: float) -> float:
	if not bolTerrain:
		return 0.0
	var fltGx: float = fltX / FLT_HEIGHT_GRID
	var fltGz: float = fltZ / FLT_HEIGHT_GRID
	var vc2Key: Vector2i = Vector2i(floori(fltGx), floori(fltGz))
	# One look-up per vertex: the four corners of its grid square, kept together.
	var varSquare: Variant = dicHeights.get(vc2Key)
	if varSquare == null:
		varSquare = _grid_square(vc2Key)
	var vc4H: Vector4 = varSquare
	var fltTx: float = fltGx - float(vc2Key.x)
	return lerpf(lerpf(vc4H.x, vc4H.y, fltTx), lerpf(vc4H.z, vc4H.w, fltTx), fltGz - float(vc2Key.y))


## The ground at a grid square's corners (x0z0, x1z0, x0z1, x1z1), asked once per corner.
func _grid_square(vc2Key: Vector2i) -> Vector4:
	var vc4Out: Vector4 = Vector4(_corner(vc2Key), _corner(vc2Key + Vector2i(1, 0)),
		_corner(vc2Key + Vector2i(0, 1)), _corner(vc2Key + Vector2i(1, 1)))
	dicHeights[vc2Key] = vc4Out
	return vc4Out


func _corner(vc2Key: Vector2i) -> float:
	if not dicCorners.has(vc2Key):
		dicCorners[vc2Key] = CityGen.ground_height(vc2Origin.x + float(vc2Key.x) * FLT_HEIGHT_GRID,
			vc2Origin.y + float(vc2Key.y) * FLT_HEIGHT_GRID)
	return dicCorners[vc2Key]


## Everything built from now until clear_pad() stands on the lowest ground under pckPoly (and
## its middle), so a building on a slope is buried on the high side rather than floating.
func set_pad(pckPoly: PackedVector2Array) -> void:
	if not bolTerrain:
		return
	var fltLow: float = INF
	var vc2Sum: Vector2 = Vector2.ZERO
	for vc2P: Vector2 in pckPoly:
		fltLow = minf(fltLow, ground_at(vc2P.x, vc2P.y))
		vc2Sum += vc2P
	if pckPoly.size() > 0:
		var vc2Mid: Vector2 = vc2Sum / float(pckPoly.size())
		fltLow = minf(fltLow, ground_at(vc2Mid.x, vc2Mid.y))
		fltPad = fltLow


## A pad for something standing at one spot (a house, a container).
func set_pad_at(vc2At: Vector2) -> void:
	if bolTerrain:
		fltPad = ground_at(vc2At.x, vc2At.y)


func clear_pad() -> void:
	fltPad = NAN


## Plain parts built from now on belong to a people (CityPeople.Kind; 0: nobody, as at the
## start), for building.gdshader: in their metal, or in the vertex colour (their lamps and signs,
## which then waver if their lights do, each fltSeed, 0 to 1, in its own time). Only for the surfaces with the buildings' material.
func set_people(intPeople: int, bolMetal: bool = false, fltSeed: float = 0.0) -> void:
	if intPeople <= 0:
		vc2PlainUv = Vector2.ZERO
		return
	vc2PlainUv = Vector2(CityBuildings.people_uv(intPeople) + (float(CityBuildings.WindowStyle.METAL) if bolMetal else 0.0)
		+ clampf(fltSeed, 0.0, 0.99), 0.0)


func _lift(vc3In: Vector3) -> Vector3:
	if not bolTerrain:
		return vc3In
	if not is_nan(fltPad):
		return Vector3(vc3In.x, vc3In.y + fltPad, vc3In.z)
	return Vector3(vc3In.x, vc3In.y + ground_at(vc3In.x, vc3In.z), vc3In.z)


## Puts an instance of a CityInstanceKinds kind into the cell's MultiMeshes instead of
## building it here. xfIn is in this builder's local frame with its height above the ground,
## like the vertices given to the other helpers (the origin is lifted the same way).
func instance(strKind: String, xfIn: Transform3D, colIn: Color = Color.WHITE) -> void:
	if objInstances == null:
		return
	var xfOut: Transform3D = xfIn
	xfOut.origin = _lift(xfIn.origin)
	objInstances.add(strKind, xfOut, colIn)


func is_empty() -> bool:
	return pckVerts.is_empty()


func _tri(vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3N: Vector3, colIn: Color, vc2Uv: Vector2) -> void:
	_tri_raw(_lift(vc3A), _lift(vc3B), _lift(vc3C), vc3N, colIn, vc2Uv)


## A triangle exactly as given (already lifted).
func _tri_raw(vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3N: Vector3, colIn: Color, vc2Uv: Vector2) -> void:
	pckVerts.append(vc3A)
	pckVerts.append(vc3B)
	pckVerts.append(vc3C)
	if vc2Uv == Vector2.ZERO:
		vc2Uv = vc2PlainUv
	for intI: int in range(3):
		pckNormals.append(vc3N)
		pckColours.append(colIn)
		pckUvs.append(vc2Uv)
		pckUv2s.append(Vector2.ZERO)


## A flat polygon (convex, local x z) facing up at height fltY (above the ground when terrain
## following is on, in which case it is cut into small triangles that follow the hills).
func flat(pckPoly: PackedVector2Array, fltY: float, colIn: Color, vc2Uv: Vector2 = Vector2.ZERO) -> void:
	var pckP: PackedVector2Array = CityGeom.positive(pckPoly)
	var intCount: int = pckP.size()
	if intCount < 3:
		return
	var bolFollow: bool = bolTerrain and is_nan(fltPad)
	var vc3First: Vector3 = Vector3(pckP[0].x, fltY, pckP[0].y)
	for intI: int in range(1, intCount - 1):
		# Positive winding in (x, z) is clockwise seen from above: Godot's front face.
		var vc3B: Vector3 = Vector3(pckP[intI].x, fltY, pckP[intI].y)
		var vc3C: Vector3 = Vector3(pckP[intI + 1].x, fltY, pckP[intI + 1].y)
		if bolFollow:
			_follow_tri(vc3First, vc3B, vc3C, colIn, 0, vc2Uv)
		else:
			_tri(vc3First, vc3B, vc3C, Vector3.UP, colIn, vc2Uv)


## A triangle cut in two across its longest side until no side is longer than FLT_MAX_EDGE,
## each piece lifted to the ground with its own normal. intDepth stops runaway splitting.
func _follow_tri(vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, colIn: Color, intDepth: int, vc2Uv: Vector2 = Vector2.ZERO) -> void:
	var fltAB: float = Vector2(vc3A.x - vc3B.x, vc3A.z - vc3B.z).length_squared()
	var fltBC: float = Vector2(vc3B.x - vc3C.x, vc3B.z - vc3C.z).length_squared()
	var fltCA: float = Vector2(vc3C.x - vc3A.x, vc3C.z - vc3A.z).length_squared()
	var fltMax: float = maxf(fltAB, maxf(fltBC, fltCA))
	if fltMax > FLT_MAX_EDGE * FLT_MAX_EDGE and intDepth < 12:
		if fltAB >= fltBC and fltAB >= fltCA:
			var vc3M: Vector3 = (vc3A + vc3B) * 0.5
			_follow_tri(vc3A, vc3M, vc3C, colIn, intDepth + 1, vc2Uv)
			_follow_tri(vc3M, vc3B, vc3C, colIn, intDepth + 1, vc2Uv)
		elif fltBC >= fltCA:
			var vc3M2: Vector3 = (vc3B + vc3C) * 0.5
			_follow_tri(vc3A, vc3B, vc3M2, colIn, intDepth + 1, vc2Uv)
			_follow_tri(vc3A, vc3M2, vc3C, colIn, intDepth + 1, vc2Uv)
		else:
			var vc3M3: Vector3 = (vc3C + vc3A) * 0.5
			_follow_tri(vc3A, vc3B, vc3M3, colIn, intDepth + 1, vc2Uv)
			_follow_tri(vc3M3, vc3B, vc3C, colIn, intDepth + 1, vc2Uv)
		return
	var vc3LA: Vector3 = _lift(vc3A)
	var vc3LB: Vector3 = _lift(vc3B)
	var vc3LC: Vector3 = _lift(vc3C)
	var vc3N: Vector3 = -((vc3LB - vc3LA).cross(vc3LC - vc3LA))
	if vc3N.length_squared() < 0.0000001:
		return
	_tri_raw(vc3LA, vc3LB, vc3LC, vc3N.normalized(), colIn, vc2Uv)


## A square (ground), centre and half size.
func square(vc2Centre: Vector2, fltHalf: float, fltY: float, colIn: Color) -> void:
	if bolTerrain and is_nan(fltPad):
		flat(PackedVector2Array([vc2Centre + Vector2(-fltHalf, -fltHalf), vc2Centre + Vector2(fltHalf, -fltHalf),
			vc2Centre + Vector2(fltHalf, fltHalf), vc2Centre + Vector2(-fltHalf, fltHalf)]), fltY, colIn)
		return
	var vc3A: Vector3 = Vector3(vc2Centre.x - fltHalf, fltY, vc2Centre.y - fltHalf)
	var vc3B: Vector3 = Vector3(vc2Centre.x + fltHalf, fltY, vc2Centre.y - fltHalf)
	var vc3C: Vector3 = Vector3(vc2Centre.x + fltHalf, fltY, vc2Centre.y + fltHalf)
	var vc3D: Vector3 = Vector3(vc2Centre.x - fltHalf, fltY, vc2Centre.y + fltHalf)
	_tri(vc3A, vc3B, vc3C, Vector3.UP, colIn, Vector2.ZERO)
	_tri(vc3A, vc3C, vc3D, Vector3.UP, colIn, Vector2.ZERO)


## A prism: the polygon from fltY0 up to fltY1, with walls. bolWindows marks the walls
## for the window bands (fltLit of them lit).
func prism(pckPoly: PackedVector2Array, fltY0: float, fltY1: float, colWall: Color, colRoof: Color, bolWindows: bool, fltLit: float) -> void:
	var pckP: PackedVector2Array = CityGeom.positive(pckPoly)
	var intCount: int = pckP.size()
	if intCount < 3:
		return
	flat(pckP, fltY1, colRoof)
	var vc2Uv: Vector2 = Vector2(1.0 if bolWindows else 0.0, fltLit)
	for intI: int in range(intCount):
		var vc2A: Vector2 = pckP[intI]
		var vc2B: Vector2 = pckP[(intI + 1) % intCount]
		var vc2D: Vector2 = vc2B - vc2A
		if vc2D.length_squared() < 0.0001:
			continue
		var vc2Out: Vector2 = Vector2(vc2D.y, -vc2D.x).normalized()
		var vc3N: Vector3 = Vector3(vc2Out.x, 0.0, vc2Out.y)
		# On the hills a long wall is cut up so its foot and top follow the ground; the cuts
		# are at halves, quarters... like flat() makes along the same edge, so they meet.
		var intCuts: int = 1
		if bolTerrain and is_nan(fltPad):
			intCuts = 1
			while vc2D.length() / float(intCuts) > FLT_MAX_EDGE and intCuts < 64:
				intCuts *= 2
		for intC: int in range(intCuts):
			var vc2P0: Vector2 = vc2A + vc2D * (float(intC) / float(intCuts))
			var vc2P1: Vector2 = vc2A + vc2D * (float(intC + 1) / float(intCuts))
			var vc3A0: Vector3 = Vector3(vc2P0.x, fltY0, vc2P0.y)
			var vc3B0: Vector3 = Vector3(vc2P1.x, fltY0, vc2P1.y)
			var vc3B1: Vector3 = Vector3(vc2P1.x, fltY1, vc2P1.y)
			var vc3A1: Vector3 = Vector3(vc2P0.x, fltY1, vc2P0.y)
			_tri(vc3A0, vc3B0, vc3B1, vc3N, colWall, vc2Uv)
			_tri(vc3A0, vc3B1, vc3A1, vc3N, colWall, vc2Uv)


## A quad (a, b, c, d in order round it) whose front faces vc3Out; the winding is
## turned round if it was the other way.
func quad_out(vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3D: Vector3, vc3Out: Vector3, colIn: Color) -> void:
	var vc3N: Vector3 = vc3Out.normalized()
	# Godot's front faces wind clockwise, so a front normal is -(b - a) x (c - a).
	var vc3Front: Vector3 = -((vc3B - vc3A).cross(vc3C - vc3A))
	if vc3Front.dot(vc3N) < 0.0:
		_tri(vc3A, vc3D, vc3C, vc3N, colIn, Vector2.ZERO)
		_tri(vc3A, vc3C, vc3B, vc3N, colIn, Vector2.ZERO)
	else:
		_tri(vc3A, vc3B, vc3C, vc3N, colIn, Vector2.ZERO)
		_tri(vc3A, vc3C, vc3D, vc3N, colIn, Vector2.ZERO)


## A box round vc3Centre with half-axes vc3X, vc3Y, vc3Z (any directions, at right
## angles), all six faces facing out.
func box(vc3Centre: Vector3, vc3X: Vector3, vc3Y: Vector3, vc3Z: Vector3, colIn: Color) -> void:
	for arrFace: Array in [[vc3X, vc3Y, vc3Z], [-vc3X, vc3Y, vc3Z], [vc3Y, vc3Z, vc3X], [-vc3Y, vc3Z, vc3X], [vc3Z, vc3X, vc3Y], [-vc3Z, vc3X, vc3Y]]:
		var vc3F: Vector3 = arrFace[0]
		var vc3U: Vector3 = arrFace[1]
		var vc3V: Vector3 = arrFace[2]
		var vc3Mid: Vector3 = vc3Centre + vc3F
		quad_out(vc3Mid - vc3U - vc3V, vc3Mid + vc3U - vc3V, vc3Mid + vc3U + vc3V, vc3Mid - vc3U + vc3V, vc3F, colIn)


## A thin wall standing on the line from a (at height fltYA) to b (at fltYB), fltHeight
## tall and fltThick thick: both faces, the top and the two ends.
func wall(vc2A: Vector2, vc2B: Vector2, fltYA: float, fltYB: float, fltHeight: float, fltThick: float, colIn: Color) -> void:
	var vc2D: Vector2 = vc2B - vc2A
	if vc2D.length_squared() < 0.0001:
		return
	var vc2S: Vector2 = Vector2(vc2D.y, -vc2D.x).normalized() * (fltThick * 0.5)
	for fltSide: float in [1.0, -1.0]:
		var vc2O: Vector2 = vc2S * fltSide
		quad_out(Vector3(vc2A.x + vc2O.x, fltYA, vc2A.y + vc2O.y), Vector3(vc2B.x + vc2O.x, fltYB, vc2B.y + vc2O.y),
			Vector3(vc2B.x + vc2O.x, fltYB + fltHeight, vc2B.y + vc2O.y), Vector3(vc2A.x + vc2O.x, fltYA + fltHeight, vc2A.y + vc2O.y),
			Vector3(vc2O.x, 0.0, vc2O.y), colIn)
	quad_out(Vector3(vc2A.x + vc2S.x, fltYA + fltHeight, vc2A.y + vc2S.y), Vector3(vc2B.x + vc2S.x, fltYB + fltHeight, vc2B.y + vc2S.y),
		Vector3(vc2B.x - vc2S.x, fltYB + fltHeight, vc2B.y - vc2S.y), Vector3(vc2A.x - vc2S.x, fltYA + fltHeight, vc2A.y - vc2S.y), Vector3.UP, colIn)
	for arrEnd: Array in [[vc2A, fltYA, -vc2D], [vc2B, fltYB, vc2D]]:
		var vc2E: Vector2 = arrEnd[0]
		var fltY: float = arrEnd[1]
		var vc2Out: Vector2 = arrEnd[2]
		quad_out(Vector3(vc2E.x + vc2S.x, fltY, vc2E.y + vc2S.y), Vector3(vc2E.x - vc2S.x, fltY, vc2E.y - vc2S.y),
			Vector3(vc2E.x - vc2S.x, fltY + fltHeight, vc2E.y - vc2S.y), Vector3(vc2E.x + vc2S.x, fltY + fltHeight, vc2E.y + vc2S.y),
			Vector3(vc2Out.x, 0.0, vc2Out.y), colIn)


## A triangle whose front faces vc3Out (the winding is turned round if needed).
func tri_out(vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3Out: Vector3, colIn: Color, vc2Uv: Vector2 = Vector2.ZERO) -> void:
	var vc3N: Vector3 = vc3Out.normalized()
	var vc3Front: Vector3 = -((vc3B - vc3A).cross(vc3C - vc3A))
	if vc3Front.dot(vc3N) < 0.0:
		_tri(vc3A, vc3C, vc3B, vc3N, colIn, vc2Uv)
	else:
		_tri(vc3A, vc3B, vc3C, vc3N, colIn, vc2Uv)


## A triangle facing the way its corners wind (Godot's clockwise front), normal worked out.
func tri_auto(vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, colIn: Color, vc2Uv: Vector2 = Vector2.ZERO) -> void:
	var vc3N: Vector3 = -((vc3B - vc3A).cross(vc3C - vc3A))
	if vc3N.length_squared() < 0.0000001:
		return
	_tri(vc3A, vc3B, vc3C, vc3N.normalized(), colIn, vc2Uv)


## A box (transformed by xfIn) of full size vc3Size round its origin, all faces out. For the
## placeholders (CityPlaceholders), which are built in their own frame and placed with xfIn.
func box_xf(xfIn: Transform3D, vc3Size: Vector3, colIn: Color, vc2Uv: Vector2 = Vector2.ZERO) -> void:
	var vc3H: Vector3 = vc3Size * 0.5
	var vc3C: Vector3 = xfIn.origin
	var vc3X: Vector3 = xfIn.basis.x * vc3H.x
	var vc3Y: Vector3 = xfIn.basis.y * vc3H.y
	var vc3Z: Vector3 = xfIn.basis.z * vc3H.z
	for arrFace: Array in [[vc3X, vc3Y, vc3Z], [-vc3X, vc3Y, vc3Z], [vc3Y, vc3Z, vc3X], [-vc3Y, vc3Z, vc3X], [vc3Z, vc3X, vc3Y], [-vc3Z, vc3X, vc3Y]]:
		var vc3F: Vector3 = arrFace[0]
		var vc3U: Vector3 = arrFace[1]
		var vc3V: Vector3 = arrFace[2]
		var vc3Mid: Vector3 = vc3C + vc3F
		var vc3Out: Vector3 = vc3F if vc3F.length_squared() > 0.0000001 else Vector3.UP
		var vc3P0: Vector3 = vc3Mid - vc3U - vc3V
		var vc3P1: Vector3 = vc3Mid + vc3U - vc3V
		var vc3P2: Vector3 = vc3Mid + vc3U + vc3V
		var vc3P3: Vector3 = vc3Mid - vc3U + vc3V
		tri_out(vc3P0, vc3P1, vc3P2, vc3Out, colIn, vc2Uv)
		tri_out(vc3P0, vc3P2, vc3P3, vc3Out, colIn, vc2Uv)


## A cone or cylinder along +y from vc3Base (radius fltR0 at the foot, fltR1 at the top;
## fltR1 0 makes a point), intSides round, coloured colFoot to colTop.
func cone(vc3Base: Vector3, fltR0: float, fltR1: float, fltHeight: float, intSides: int, colFoot: Color, colTop: Color) -> void:
	var fltSlope: float = (fltR0 - fltR1) / maxf(fltHeight, 0.001)
	for intI: int in range(intSides):
		var fltA0: float = TAU * float(intI) / float(intSides)
		var fltA1: float = TAU * float(intI + 1) / float(intSides)
		var vc3D0: Vector3 = Vector3(cos(fltA0), 0.0, sin(fltA0))
		var vc3D1: Vector3 = Vector3(cos(fltA1), 0.0, sin(fltA1))
		var vc3Out: Vector3 = ((vc3D0 + vc3D1) * 0.5 + Vector3(0.0, fltSlope, 0.0)).normalized()
		var vc3P00: Vector3 = vc3Base + vc3D0 * fltR0
		var vc3P10: Vector3 = vc3Base + vc3D1 * fltR0
		var vc3P01: Vector3 = vc3Base + vc3D0 * fltR1 + Vector3(0.0, fltHeight, 0.0)
		var vc3P11: Vector3 = vc3Base + vc3D1 * fltR1 + Vector3(0.0, fltHeight, 0.0)
		tri_out(vc3P00, vc3P10, vc3P01, vc3Out, colFoot)
		if fltR1 > 0.0:
			tri_out(vc3P10, vc3P11, vc3P01, vc3Out, colTop)
	if fltR1 > 0.0:
		var vc3Top: Vector3 = vc3Base + Vector3(0.0, fltHeight, 0.0)
		for intI: int in range(intSides):
			var fltA0: float = TAU * float(intI) / float(intSides)
			var fltA1: float = TAU * float(intI + 1) / float(intSides)
			tri_out(vc3Top, vc3Top + Vector3(cos(fltA0), 0.0, sin(fltA0)) * fltR1, vc3Top + Vector3(cos(fltA1), 0.0, sin(fltA1)) * fltR1,
				Vector3.UP, colTop)


## A building (M3): the polygon from fltY0 up to fltY1 with a flat roof and walls for the
## building shader. UV.x is the window style (whole part, CityBuildings.WindowStyle) plus the
## building's own seed (fractional part, 0 to 0.99) plus whose it is (people_uv); UV.y the share of windows lit. Each wall
## gets UV2 = (metres along it, stretched a little so a whole number of fltColumn wide window
## columns fits, metres above fltY0), so windows line up with the building's corners.
func building(pckPoly: PackedVector2Array, fltY0: float, fltY1: float, colWall: Color, colRoof: Color, intStyle: int, fltLit: float,
		fltSeed: float, fltColumn: float, intPeople: int = 0) -> void:
	var pckP: PackedVector2Array = CityGeom.positive(pckPoly)
	var intCount: int = pckP.size()
	if intCount < 3:
		return
	flat(pckP, fltY1, colRoof)
	var vc2Uv: Vector2 = Vector2(CityBuildings.people_uv(intPeople) + float(intStyle) + clampf(fltSeed, 0.0, 0.99), fltLit)
	var fltH: float = fltY1 - fltY0
	for intI: int in range(intCount):
		var vc2A: Vector2 = pckP[intI]
		var vc2B: Vector2 = pckP[(intI + 1) % intCount]
		var vc2D: Vector2 = vc2B - vc2A
		var fltLen: float = vc2D.length()
		if fltLen < 0.01:
			continue
		var fltU1: float = fltLen
		if fltColumn > 0.0:
			fltU1 = maxf(1.0, roundf(fltLen / fltColumn)) * fltColumn
		var vc2Out: Vector2 = Vector2(vc2D.y, -vc2D.x) / fltLen
		var vc3N: Vector3 = Vector3(vc2Out.x, 0.0, vc2Out.y)
		var arrCorners: Array[Vector3] = [Vector3(vc2A.x, fltY0, vc2A.y), Vector3(vc2B.x, fltY0, vc2B.y),
			Vector3(vc2B.x, fltY1, vc2B.y), Vector3(vc2A.x, fltY1, vc2A.y)]
		var arrWall: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(fltU1, 0.0), Vector2(fltU1, fltH), Vector2(0.0, fltH)]
		for intK: int in [0, 1, 2, 0, 2, 3]:
			pckVerts.append(_lift(arrCorners[intK]))
			pckNormals.append(vc3N)
			pckColours.append(colWall)
			pckUvs.append(vc2Uv)
			pckUv2s.append(arrWall[intK])


## The arrays for ArrayMesh.add_surface_from_arrays().
func arrays() -> Array:
	var arrOut: Array = []
	arrOut.resize(Mesh.ARRAY_MAX)
	arrOut[Mesh.ARRAY_VERTEX] = pckVerts
	arrOut[Mesh.ARRAY_NORMAL] = pckNormals
	arrOut[Mesh.ARRAY_COLOR] = pckColours
	arrOut[Mesh.ARRAY_TEX_UV] = pckUvs
	arrOut[Mesh.ARRAY_TEX_UV2] = pckUv2s
	return arrOut


## arrays() for a surface that faces up (the roads), with a tiling texture's coordinates: UV
## in metres straight down onto it (u = local x, v = local z), and the tangents a normal map
## needs (the same way round as Godot's PlaneMesh).
func arrays_planar_uv() -> Array:
	var intCount: int = pckVerts.size()
	var pckPlanar: PackedVector2Array = PackedVector2Array()
	pckPlanar.resize(intCount)
	var pckTangents: PackedFloat32Array = PackedFloat32Array()
	pckTangents.resize(intCount * 4)
	for intI: int in range(intCount):
		var vc3V: Vector3 = pckVerts[intI]
		var vc3N: Vector3 = pckNormals[intI]
		pckPlanar[intI] = Vector2(vc3V.x, vc3V.z)
		# +x, leaned to lie on the slope.
		var vc3T: Vector3 = (Vector3.RIGHT - vc3N * vc3N.x).normalized()
		pckTangents[intI * 4] = vc3T.x
		pckTangents[intI * 4 + 1] = vc3T.y
		pckTangents[intI * 4 + 2] = vc3T.z
		pckTangents[intI * 4 + 3] = 1.0
	var arrOut: Array = arrays()
	arrOut[Mesh.ARRAY_TEX_UV] = pckPlanar
	arrOut[Mesh.ARRAY_TANGENT] = pckTangents
	return arrOut
