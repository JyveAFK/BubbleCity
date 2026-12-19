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


## The arrays for ArrayMesh.add_surface_from_arrays().
func arrays() -> Array:
	var arrOut: Array = []
	arrOut.resize(Mesh.ARRAY_MAX)
	arrOut[Mesh.ARRAY_VERTEX] = pckVerts
	arrOut[Mesh.ARRAY_NORMAL] = pckNormals
	arrOut[Mesh.ARRAY_COLOR] = pckColours
	arrOut[Mesh.ARRAY_TEX_UV] = pckUvs
	return arrOut
