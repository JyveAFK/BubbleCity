class_name CityMeshBuilder
extends RefCounted
## One mesh surface's arrays as they are filled (on a worker thread): flat polygons, prisms,
## quads, boxes and thin walls, with vertex colours. Vertex colour alpha is not transparency:
## the city's shaders use it as how much the colour glows. UV.x 1 marks building walls
## (windows), UV.y is the share of windows lit. Godot's front faces wind clockwise, so every
## helper here winds its faces that way (quad_out turns a quad round to face where asked).

var pckVerts: PackedVector3Array = PackedVector3Array()
var pckNormals: PackedVector3Array = PackedVector3Array()
var pckColours: PackedColorArray = PackedColorArray()
var pckUvs: PackedVector2Array = PackedVector2Array()
## M3: building walls carry their own coordinates (metres along the wall, scaled so a whole
## number of window columns fits, and metres above the building's foot); zero elsewhere.
var pckUv2s: PackedVector2Array = PackedVector2Array()

func is_empty() -> bool:
	return pckVerts.is_empty()


func _tri(vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3N: Vector3, colIn: Color, vc2Uv: Vector2) -> void:
	pckVerts.append(vc3A)
	pckVerts.append(vc3B)
	pckVerts.append(vc3C)
	for intI: int in range(3):
		pckNormals.append(vc3N)
		pckColours.append(colIn)
		pckUvs.append(vc2Uv)
		pckUv2s.append(Vector2.ZERO)


## A flat polygon (convex, local x z) facing up at height fltY.
func flat(pckPoly: PackedVector2Array, fltY: float, colIn: Color) -> void:
	var pckP: PackedVector2Array = CityGeom.positive(pckPoly)
	var intCount: int = pckP.size()
	if intCount < 3:
		return
	var vc3First: Vector3 = Vector3(pckP[0].x, fltY, pckP[0].y)
	for intI: int in range(1, intCount - 1):
		# Positive winding in (x, z) is clockwise seen from above: Godot's front face.
		_tri(vc3First, Vector3(pckP[intI].x, fltY, pckP[intI].y), Vector3(pckP[intI + 1].x, fltY, pckP[intI + 1].y),
			Vector3.UP, colIn, Vector2.ZERO)


## A square (ground), centre and half size.
func square(vc2Centre: Vector2, fltHalf: float, fltY: float, colIn: Color) -> void:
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
		var vc3A0: Vector3 = Vector3(vc2A.x, fltY0, vc2A.y)
		var vc3B0: Vector3 = Vector3(vc2B.x, fltY0, vc2B.y)
		var vc3B1: Vector3 = Vector3(vc2B.x, fltY1, vc2B.y)
		var vc3A1: Vector3 = Vector3(vc2A.x, fltY1, vc2A.y)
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
## building's own seed (fractional part, 0 to 0.99); UV.y the share of windows lit. Each wall
## gets UV2 = (metres along it, stretched a little so a whole number of fltColumn wide window
## columns fits, metres above fltY0), so windows line up with the building's corners.
func building(pckPoly: PackedVector2Array, fltY0: float, fltY1: float, colWall: Color, colRoof: Color, intStyle: int, fltLit: float,
		fltSeed: float, fltColumn: float) -> void:
	var pckP: PackedVector2Array = CityGeom.positive(pckPoly)
	var intCount: int = pckP.size()
	if intCount < 3:
		return
	flat(pckP, fltY1, colRoof)
	var vc2Uv: Vector2 = Vector2(float(intStyle) + clampf(fltSeed, 0.0, 0.99), fltLit)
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
			pckVerts.append(arrCorners[intK])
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
