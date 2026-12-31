class_name CityMeshBuilder
extends RefCounted
## One mesh surface's arrays as they are filled (on a worker thread): flat polygons, prisms,
## quads, boxes and thin walls, with vertex colours. Vertex colour alpha is not transparency:
## the city's shaders use it as how much the colour glows. UV.x 1 marks building walls
## (windows), UV.y is the share of windows lit; UV.x -1 marks natural ground (rough). Godot's front faces wind clockwise, so every
## helper here winds its faces that way (quad_out turns a quad round to face where asked).
##
## The buildings' surfaces (bolSurfaceUv) come out through arrays_building() instead: UV1 is then
## the texture coordinates, in metres on every face, and what UV carried here is in CUSTOM0.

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
## What each part of a building is made of, so textures go where they belong (CUSTOM0's last
## byte, read by building.gdshaderinc) and which material it has. Anything that glows counts as LIGHT whatever it was set to.
enum Part { PLAIN, WALL, METAL, TRIM, LIGHT, ROOF, STRUT }
## On for the buildings' surfaces: remembers, for each triangle, what arrays_building() needs.
var bolSurfaceUv: bool = false
## What the parts built from now on are made of, and what set_people() goes back to.
var intPart: int = Part.PLAIN
var intBasePart: int = Part.PLAIN
## Which street the parts built from now on are on (street_turn(), 0 to 15): at dawn each street's
## neon goes off in its turn.
var intStreet: int = 0
## Which way is up for the texture on the faces built from now on, and how far it is moved along
## (metres). Up by default; along the axis on pipes, along an edge on flat roofs.
var vc3TexUp: Vector3 = Vector3.UP
var vc2TexShift: Vector2 = Vector2.ZERO
## One of each a triangle (only with bolSurfaceUv): the part (low four bits) and the street, up, shift.
## The metal and strut parts have materials of their own, so they are kept apart from the rest, in
## builders of their own (only with bolSurfaceUv; null in those two).
var objMetal: CityMeshBuilder = null
var objStruts: CityMeshBuilder = null
var pckTriParts: PackedByteArray = PackedByteArray()
var pckTriUps: PackedVector3Array = PackedVector3Array()
var pckTriShifts: PackedVector2Array = PackedVector2Array()
## The cell's repeated objects (shared by all its builders; null: instance() does nothing).
var objInstances: CityInstances = null
## Gathers what glows brightly, for the light it throws on the road (null: not gathered).
var objGlows: CityGlows = null
## Flat polygons are cut into triangles no longer than this (metres) so they follow the ground.
const FLT_MAX_EDGE: float = 20.0
## The ground is asked for on a grid this size (metres) and blended between, once per grid
## point per cell: asking for every vertex made cells many times slower to build.
const FLT_HEIGHT_GRID: float = 16.0
## On a map with steep streets (the region preset allows more than FLT_STEEP) the ground is flat triangles instead, two to a
## square, and every polygon and wall is cut along their edges. So all that lies on the ground bends in the same
## places, and paint a few centimetres over the road stays that far over it on a sharp crest too. The squares fit the grid that
## the road limit is worked out on (CityTerrainSettings.FLT_GRADE_GRID), where the crests and dips are.
const FLT_STEEP: float = 0.1
const FLT_STEEP_GRID: float = 12.5
var bolFacets: bool = false
var fltGrid: float = FLT_HEIGHT_GRID
## Grid square -> its corners' ground heights, and grid point -> height; both shared by all of
## one cell's builders (one worker thread).
var dicHeights: Dictionary[Vector2i, Vector4] = {}
var dicCorners: Dictionary[Vector2i, float] = {}


## Turns terrain following on for the cell whose local origin is at world (fltX, fltZ).
func use_terrain(fltX: float, fltZ: float, dicShared: Dictionary[Vector2i, Vector4],
		dicSharedCorners: Dictionary[Vector2i, float]) -> void:
	bolTerrain = CityGen.objTerrain != null
	bolFacets = bolTerrain and CityGen.objTerrain.objRegion.resPreset.fltRoadGradeMax > FLT_STEEP
	fltGrid = FLT_STEEP_GRID if bolFacets else FLT_HEIGHT_GRID
	vc2Origin = Vector2(fltX, fltZ)
	dicHeights = dicShared
	dicCorners = dicSharedCorners


## The ground height under local (fltX, fltZ): 0 when terrain following is off.
func ground_at(fltX: float, fltZ: float) -> float:
	if not bolTerrain:
		return 0.0
	var fltGx: float = fltX / fltGrid
	var fltGz: float = fltZ / fltGrid
	var vc2Key: Vector2i = Vector2i(floori(fltGx), floori(fltGz))
	# One look-up per vertex: the four corners of its grid square, kept together.
	var varSquare: Variant = dicHeights.get(vc2Key)
	if varSquare == null:
		varSquare = _grid_square(vc2Key)
	var vc4H: Vector4 = varSquare
	var fltTx: float = fltGx - float(vc2Key.x)
	if bolFacets:
		var fltTz: float = fltGz - float(vc2Key.y)
		if fltTx > fltTz:
			return vc4H.x + (vc4H.y - vc4H.x) * fltTx + (vc4H.w - vc4H.y) * fltTz
		return vc4H.x + (vc4H.z - vc4H.x) * fltTz + (vc4H.w - vc4H.z) * fltTx
	return lerpf(lerpf(vc4H.x, vc4H.y, fltTx), lerpf(vc4H.z, vc4H.w, fltTx), fltGz - float(vc2Key.y))


## The ground at a grid square's corners (x0z0, x1z0, x0z1, x1z1), asked once per corner.
func _grid_square(vc2Key: Vector2i) -> Vector4:
	var vc4Out: Vector4 = Vector4(_corner(vc2Key), _corner(vc2Key + Vector2i(1, 0)),
		_corner(vc2Key + Vector2i(0, 1)), _corner(vc2Key + Vector2i(1, 1)))
	dicHeights[vc2Key] = vc4Out
	return vc4Out


func _corner(vc2Key: Vector2i) -> float:
	if not dicCorners.has(vc2Key):
		dicCorners[vc2Key] = CityGen.ground_height(vc2Origin.x + float(vc2Key.x) * fltGrid,
			vc2Origin.y + float(vc2Key.y) * fltGrid)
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
## start), for building.gdshaderinc: in their metal, or in the vertex colour (their lamps and signs,
## which then waver if their lights do, each fltSeed, 0 to 1, in its own time). Only for the surfaces with the buildings' material.
func set_people(intPeople: int, bolMetal: bool = false, fltSeed: float = 0.0) -> void:
	intPart = Part.METAL if bolMetal else intBasePart
	if intPeople <= 0:
		vc2PlainUv = Vector2.ZERO
		return
	vc2PlainUv = Vector2(CityBuildings.people_uv(intPeople) + (float(CityBuildings.WindowStyle.METAL) if bolMetal else 0.0)
		+ clampf(fltSeed, 0.0, 0.99), 0.0)


## This is one of the buildings' surfaces, mostly made of intMostly (Part).
func use_surface_uv(intMostly: int) -> void:
	bolSurfaceUv = true
	intBasePart = intMostly
	intPart = intMostly
	objMetal = CityMeshBuilder.new()
	objMetal.bolSurfaceUv = true
	objStruts = CityMeshBuilder.new()
	objStruts.bolSurfaceUv = true


## As set_people(..., true), for beams, braces and masts: their struts' tint, or for nobody's the
## vertex colour.
func set_struts(intPeople: int) -> void:
	set_people(intPeople, true)
	intPart = Part.STRUT


## Where the triangle about to be made goes: here, or the metal's or struts' own builder.
func _home() -> CityMeshBuilder:
	if objMetal == null or (intPart != Part.METAL and intPart != Part.STRUT):
		return self
	var objTo: CityMeshBuilder = objMetal if intPart == Part.METAL else objStruts
	objTo.intPart = intPart
	objTo.intStreet = intStreet
	objTo.vc3TexUp = vc3TexUp
	objTo.vc2TexShift = vc2TexShift
	objTo.vc2PlainUv = vc2PlainUv
	return objTo


## A street's turn to switch its neon off at dawn, 0 to 15, from its name: the same in every
## district it runs through.
static func street_turn(strStreet: String) -> int:
	return CitySettings.hash_ints([CitySettings._string_id(strStreet), 811]) & 15


func _mark_tri(intPartIn: int) -> void:
	pckTriParts.append(intPartIn | intStreet << 4)
	pckTriUps.append(vc3TexUp)
	pckTriShifts.append(vc2TexShift)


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
	return pckVerts.is_empty() and (objMetal == null or (objMetal.is_empty() and objStruts.is_empty()))


func _tri(vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3N: Vector3, colIn: Color, vc2Uv: Vector2) -> void:
	_tri_raw(_lift(vc3A), _lift(vc3B), _lift(vc3C), vc3N, colIn, vc2Uv)


## A triangle exactly as given (already lifted).
func _tri_raw(vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3N: Vector3, colIn: Color, vc2Uv: Vector2) -> void:
	if objGlows != null and colIn.a >= CityGlows.FLT_MIN_GLOW:
		objGlows.add(vc3A, vc3B, vc3C, colIn, intStreet)
	if bolSurfaceUv:
		var objTo: CityMeshBuilder = _home()
		if objTo != self:
			objTo._tri_raw(vc3A, vc3B, vc3C, vc3N, colIn, vc2Uv)
			return
		_mark_tri(intPart)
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
	if bolFollow and bolFacets:
		_drape(pckP, fltY, colIn, vc2Uv)
		return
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


## A flat polygon (positive, convex) on the ground of a steep map: cut along the ground's own triangles (bolFacets).
func _drape(pckP: PackedVector2Array, fltY: float, colIn: Color, vc2Uv: Vector2) -> void:
	for pckColumn: PackedVector2Array in _slices(pckP, Vector2(1.0, 0.0)):
		for pckSquare: PackedVector2Array in _slices(pckColumn, Vector2(0.0, 1.0)):
			for pckPiece: PackedVector2Array in _slices(pckSquare, Vector2(1.0, -1.0)):
				var vc3First: Vector3 = _lift(Vector3(pckPiece[0].x, fltY, pckPiece[0].y))
				var vc3B: Vector3 = _lift(Vector3(pckPiece[1].x, fltY, pckPiece[1].y))
				for intI: int in range(2, pckPiece.size()):
					var vc3C: Vector3 = _lift(Vector3(pckPiece[intI].x, fltY, pckPiece[intI].y))
					var vc3N: Vector3 = -((vc3B - vc3First).cross(vc3C - vc3First))
					if vc3N.y > 0.0001: # Not a sliver.
						_tri_raw(vc3First, vc3B, vc3C, vc3N.normalized(), colIn, vc2Uv)
					vc3B = vc3C


## A convex polygon cut along the lines vc2Across.dot(p) = any whole number of grid squares.
func _slices(pckP: PackedVector2Array, vc2Across: Vector2) -> Array[PackedVector2Array]:
	var arrOut: Array[PackedVector2Array] = []
	var fltLow: float = INF
	var fltHigh: float = -INF
	for vc2P: Vector2 in pckP:
		var fltAt: float = vc2Across.dot(vc2P)
		fltLow = minf(fltLow, fltAt)
		fltHigh = maxf(fltHigh, fltAt)
	var pckLeft: PackedVector2Array = pckP
	# Lines that only touch it are left out.
	for intLine: int in range(floori((fltLow + 0.001) / fltGrid) + 1, ceili((fltHigh - 0.001) / fltGrid)):
		var pckPiece: PackedVector2Array = CityGeom.clip_half_plane(pckLeft, vc2Across, float(intLine) * fltGrid)
		pckLeft = CityGeom.clip_half_plane(pckLeft, -vc2Across, -float(intLine) * fltGrid)
		if pckPiece.size() >= 3:
			arrOut.append(pckPiece)
	if pckLeft.size() >= 3:
		arrOut.append(pckLeft)
	return arrOut


## Where a line on the ground of a steep map bends, as shares of the way from vc2A to vc2B, both ends included.
func _bends(vc2A: Vector2, vc2B: Vector2) -> PackedFloat32Array:
	var pckOut: PackedFloat32Array = PackedFloat32Array([0.0, 1.0])
	for vc2Across: Vector2 in [Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(1.0, -1.0)] as Array[Vector2]:
		var fltFrom: float = vc2Across.dot(vc2A)
		var fltTo: float = vc2Across.dot(vc2B)
		for intLine: int in range(floori((minf(fltFrom, fltTo) + 0.001) / fltGrid) + 1, ceili((maxf(fltFrom, fltTo) - 0.001) / fltGrid)):
			pckOut.append((float(intLine) * fltGrid - fltFrom) / (fltTo - fltFrom))
	pckOut.sort()
	return pckOut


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
	_roof(pckP, fltY1, colRoof)
	var vc2Uv: Vector2 = Vector2(1.0 if bolWindows else 0.0, fltLit)
	var fltRound: float = 0.0
	for intI: int in range(intCount):
		var vc2A: Vector2 = pckP[intI]
		var vc2B: Vector2 = pckP[(intI + 1) % intCount]
		var vc2D: Vector2 = vc2B - vc2A
		if bolSurfaceUv:
			fltRound = _wrap_wall(vc2A, vc2D, fltRound)
		if vc2D.length_squared() < 0.0001:
			continue
		var vc2Out: Vector2 = Vector2(vc2D.y, -vc2D.x).normalized()
		var vc3N: Vector3 = Vector3(vc2Out.x, 0.0, vc2Out.y)
		# On the hills a long wall is cut up so its foot and top follow the ground; the cuts
		# are at halves, quarters... like flat() makes along the same edge, so they meet.
		var intCuts: int = 1
		var pckBends: PackedFloat32Array = PackedFloat32Array()
		if bolFacets and bolTerrain and is_nan(fltPad):
			pckBends = _bends(vc2A, vc2B)
			intCuts = pckBends.size() - 1
		elif bolTerrain and is_nan(fltPad):
			while vc2D.length() / float(intCuts) > FLT_MAX_EDGE and intCuts < 64:
				intCuts *= 2
		for intC: int in range(intCuts):
			var vc2P0: Vector2 = vc2A + vc2D * (float(intC) / float(intCuts) if pckBends.is_empty() else pckBends[intC])
			var vc2P1: Vector2 = vc2A + vc2D * (float(intC + 1) / float(intCuts) if pckBends.is_empty() else pckBends[intC + 1])
			var vc3A0: Vector3 = Vector3(vc2P0.x, fltY0, vc2P0.y)
			var vc3B0: Vector3 = Vector3(vc2P1.x, fltY0, vc2P1.y)
			var vc3B1: Vector3 = Vector3(vc2P1.x, fltY1, vc2P1.y)
			var vc3A1: Vector3 = Vector3(vc2P0.x, fltY1, vc2P0.y)
			_tri(vc3A0, vc3B0, vc3B1, vc3N, colWall, vc2Uv)
			_tri(vc3A0, vc3B1, vc3A1, vc3N, colWall, vc2Uv)
	vc2TexShift = Vector2.ZERO


## Lines a wall's texture up with the wall before it, so it carries on round the corner:
## fltRound is how far round the outline vc2A is; returns how far its other end is. Courses
## start at the building's pad, so they are level over the whole building.
func _wrap_wall(vc2A: Vector2, vc2D: Vector2, fltRound: float) -> float:
	var fltLen: float = vc2D.length()
	if fltLen < 0.0001:
		return fltRound
	vc2TexShift = Vector2(vc2A.dot(vc2D) / fltLen - fltRound, fltPad if bolTerrain and not is_nan(fltPad) else 0.0)
	return fltRound + fltLen


## The flat top of a prism or a building, its texture square to the first wall.
func _roof(pckP: PackedVector2Array, fltY: float, colRoof: Color) -> void:
	var intWas: int = intPart
	var vc3WasUp: Vector3 = vc3TexUp
	if intPart == Part.WALL:
		intPart = Part.ROOF
	var vc2D: Vector2 = pckP[1] - pckP[0]
	if vc2D.length_squared() > 0.0001:
		vc3TexUp = Vector3(vc2D.x, 0.0, vc2D.y).normalized()
	flat(pckP, fltY, colRoof)
	intPart = intWas
	vc3TexUp = vc3WasUp


## A quad (a, b, c, d in order round it) whose front faces vc3Out; the winding is
## turned round if it was the other way.
func quad_out(vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3D: Vector3, vc3Out: Vector3, colIn: Color) -> void:
	var vc3N: Vector3 = vc3Out.normalized()
	# Godot's front faces wind clockwise, so a front normal is -(b - a) x (c - a).
	var vc3Front: Vector3 = -((vc3B - vc3A).cross(vc3C - vc3A))
	var vc3WasUp: Vector3 = vc3TexUp
	if absf(vc3N.y) > 0.95 and vc3TexUp == Vector3.UP:
		# A level face has no up: its texture runs along its first edge.
		vc3TexUp = (vc3B - vc3A).normalized()
	if vc3Front.dot(vc3N) < 0.0:
		_tri(vc3A, vc3D, vc3C, vc3N, colIn, Vector2.ZERO)
		_tri(vc3A, vc3C, vc3B, vc3N, colIn, Vector2.ZERO)
	else:
		_tri(vc3A, vc3B, vc3C, vc3N, colIn, Vector2.ZERO)
		_tri(vc3A, vc3C, vc3D, vc3N, colIn, Vector2.ZERO)
	vc3TexUp = vc3WasUp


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
		var vc3WasUp: Vector3 = vc3TexUp
		if absf(vc3Out.y) > 0.95 * vc3Out.length() and vc3TexUp == Vector3.UP:
			vc3TexUp = (vc3P1 - vc3P0).normalized()
		tri_out(vc3P0, vc3P1, vc3P2, vc3Out, colIn, vc2Uv)
		tri_out(vc3P0, vc3P2, vc3P3, vc3Out, colIn, vc2Uv)
		vc3TexUp = vc3WasUp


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
		if bolSurfaceUv:
			# Each side is laid flat next to the one before; they meet all the way up on a
			# cylinder, and at the widest end on a cone.
			var vc3Along: Vector3 = Vector3(vc3Out.z, 0.0, -vc3Out.x).normalized()
			var vc3Mid: Vector3 = _lift((vc3P00 + vc3P10) * 0.5)
			vc2TexShift = Vector2(-(float(intI) + 0.5) * 2.0 * maxf(fltR0, fltR1) * sin(PI / float(intSides)) - vc3Mid.dot(vc3Along),
				vc3Mid.dot(vc3Out.cross(vc3Along)))
		tri_out(vc3P00, vc3P10, vc3P01, vc3Out, colFoot)
		if fltR1 > 0.0:
			tri_out(vc3P10, vc3P11, vc3P01, vc3Out, colTop)
	vc2TexShift = Vector2.ZERO
	if fltR1 > 0.0:
		var vc3Top: Vector3 = vc3Base + Vector3(0.0, fltHeight, 0.0)
		for intI: int in range(intSides):
			var fltA0: float = TAU * float(intI) / float(intSides)
			var fltA1: float = TAU * float(intI + 1) / float(intSides)
			tri_out(vc3Top, vc3Top + Vector3(cos(fltA0), 0.0, sin(fltA0)) * fltR1, vc3Top + Vector3(cos(fltA1), 0.0, sin(fltA1)) * fltR1,
				Vector3.UP, colTop)


## A round pipe, tank or horn from vc3A to vc3B (radius fltR0 there, fltR1 at the far end),
## shaded round, with its texture wrapped round it and running along it. fltAlong is how far
## along the texture is at vc3A, to carry it on from another piece. bolCaps closes the ends.
func tube(vc3A: Vector3, vc3B: Vector3, fltR0: float, fltR1: float, intSides: int, colIn: Color, bolCaps: bool = true, fltAlong: float = 0.0) -> void:
	var vc3Axis: Vector3 = (vc3B - vc3A).normalized()
	if vc3Axis == Vector3.ZERO:
		return
	var vc3X: Vector3 = vc3Axis.cross(Vector3.UP if absf(vc3Axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var vc3Y: Vector3 = vc3Axis.cross(vc3X)
	var vc3LA: Vector3 = _lift(vc3A)
	var vc3LB: Vector3 = vc3LA + vc3B - vc3A
	var vc2Uv: Vector2 = vc2PlainUv
	var vc3WasUp: Vector3 = vc3TexUp
	vc3TexUp = vc3Axis
	var fltSide: float = 2.0 * maxf(fltR0, fltR1) * sin(PI / float(intSides))
	var fltLean: float = (fltR0 - fltR1) / maxf(vc3A.distance_to(vc3B), 0.001)
	for intI: int in range(intSides):
		var fltA0: float = TAU * float(intI) / float(intSides)
		var fltA1: float = TAU * float(intI + 1) / float(intSides)
		var vc3D0: Vector3 = vc3X * cos(fltA0) + vc3Y * sin(fltA0)
		var vc3D1: Vector3 = vc3X * cos(fltA1) + vc3Y * sin(fltA1)
		var vc3N0: Vector3 = (vc3D0 + vc3Axis * fltLean).normalized()
		var vc3N1: Vector3 = (vc3D1 + vc3Axis * fltLean).normalized()
		if bolSurfaceUv:
			var vc3Out: Vector3 = (vc3D0 + vc3D1).normalized()
			var vc3Mid: Vector3 = vc3LA + (vc3D0 + vc3D1) * 0.5 * fltR0
			var vc3Face: Vector3 = (vc3Out + vc3Axis * fltLean).normalized()
			var vc3Round: Vector3 = vc3Axis.cross(vc3Out)
			vc2TexShift = Vector2((float(intI) + 0.5) * fltSide - vc3Mid.dot(vc3Round), vc3Mid.dot(vc3Face.cross(vc3Round)) - fltAlong)
		var vc3P00: Vector3 = vc3LA + vc3D0 * fltR0
		var vc3P10: Vector3 = vc3LA + vc3D1 * fltR0
		var vc3P01: Vector3 = vc3LB + vc3D0 * fltR1
		var vc3P11: Vector3 = vc3LB + vc3D1 * fltR1
		if fltR0 > 0.0:
			_tri_smooth(vc3P00, vc3P01, vc3P10, vc3N0, vc3N0, vc3N1, colIn, vc2Uv)
		if fltR1 > 0.0:
			_tri_smooth(vc3P10, vc3P01, vc3P11, vc3N1, vc3N0, vc3N1, colIn, vc2Uv)
	vc2TexShift = Vector2.ZERO
	vc3TexUp = vc3X
	if bolCaps:
		for intI: int in range(1, intSides - 1):
			var arrD: Array[Vector3] = []
			for intK: int in [0, intI, intI + 1]:
				var fltA: float = TAU * float(intK) / float(intSides)
				arrD.append(vc3X * cos(fltA) + vc3Y * sin(fltA))
			if fltR0 > 0.05:
				_tri_raw(vc3LA + arrD[0] * fltR0, vc3LA + arrD[1] * fltR0, vc3LA + arrD[2] * fltR0, -vc3Axis, colIn, vc2Uv)
			if fltR1 > 0.05:
				_tri_raw(vc3LB + arrD[0] * fltR1, vc3LB + arrD[2] * fltR1, vc3LB + arrD[1] * fltR1, vc3Axis, colIn, vc2Uv)
	vc3TexUp = vc3WasUp


## A clock's dial, upright and facing vc3Out (level): the end of a tube() of as many sides. UV2 is the place
## on it, -1 to 1 (x right, y up, seen from the front), where building.gdshaderinc draws the hands.
func dial(vc3Mid: Vector3, vc3Out: Vector3, fltR: float, intSides: int, colIn: Color) -> void:
	var vc3Right: Vector3 = Vector3.UP.cross(vc3Out)
	var vc3At: Vector3 = _lift(vc3Mid)
	var objTo: CityMeshBuilder = _home() if bolSurfaceUv else self
	for intI: int in range(1, intSides - 1):
		var arrOn: Array[Vector2] = []
		for intK: int in [0, intI + 1, intI]:
			arrOn.append(Vector2.from_angle(TAU * float(intK) / float(intSides)))
		var arrP: Array[Vector3] = []
		for vc2On: Vector2 in arrOn:
			arrP.append(vc3At + (vc3Right * vc2On.x + Vector3.UP * vc2On.y) * fltR)
		_tri_raw(arrP[0], arrP[1], arrP[2], vc3Out, colIn, vc2PlainUv)
		var intAt: int = objTo.pckUv2s.size() - 3
		for intK: int in range(3):
			objTo.pckUv2s[intAt + intK] = arrOn[intK]


## A triangle as given (already lifted, clockwise from its front), with a normal at each corner.
func _tri_smooth(vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3Na: Vector3, vc3Nb: Vector3, vc3Nc: Vector3, colIn: Color, vc2Uv: Vector2) -> void:
	_tri_raw(vc3A, vc3B, vc3C, vc3Na, colIn, vc2Uv)
	var objTo: CityMeshBuilder = _home() if bolSurfaceUv else self
	var intAt: int = objTo.pckNormals.size() - 3
	objTo.pckNormals[intAt + 1] = vc3Nb
	objTo.pckNormals[intAt + 2] = vc3Nc


## A building (M3): the polygon from fltY0 up to fltY1 with a flat roof and walls for the
## building shader. UV.x is the window style (whole part, CityBuildings.WindowStyle) plus the
## building's own seed (fractional part, 0 to 0.99) plus whose it is (people_uv); UV.y the share of windows lit. Each wall
## gets UV2 = (metres along it, stretched a little so a whole number of fltColumn wide window
## columns fits, metres above fltY0), so windows line up with the building's corners. vc2Lean moves
## its top over to one side.
func building(pckPoly: PackedVector2Array, fltY0: float, fltY1: float, colWall: Color, colRoof: Color, intStyle: int, fltLit: float,
		fltSeed: float, fltColumn: float, intPeople: int = 0, vc2Lean: Vector2 = Vector2.ZERO) -> void:
	var pckP: PackedVector2Array = CityGeom.positive(pckPoly)
	var intCount: int = pckP.size()
	if intCount < 3:
		return
	_roof(pckP if vc2Lean == Vector2.ZERO else Transform2D(0.0, vc2Lean) * pckP, fltY1, colRoof)
	var fltRound: float = 0.0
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
		var vc3N: Vector3 = Vector3(vc2Out.x, -vc2Lean.dot(vc2Out) / maxf(fltH, 0.01), vc2Out.y).normalized()
		var arrCorners: Array[Vector3] = [Vector3(vc2A.x, fltY0, vc2A.y), Vector3(vc2B.x, fltY0, vc2B.y),
			Vector3(vc2B.x + vc2Lean.x, fltY1, vc2B.y + vc2Lean.y), Vector3(vc2A.x + vc2Lean.x, fltY1, vc2A.y + vc2Lean.y)]
		var arrWall: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(fltU1, 0.0), Vector2(fltU1, fltH), Vector2(0.0, fltH)]
		if bolSurfaceUv:
			fltRound = _wrap_wall(vc2A, vc2D, fltRound)
			_mark_tri(intPart)
			_mark_tri(intPart)
		for intK: int in [0, 1, 2, 0, 2, 3]:
			pckVerts.append(_lift(arrCorners[intK]))
			pckNormals.append(vc3N)
			pckColours.append(colWall)
			pckUvs.append(vc2Uv)
			pckUv2s.append(arrWall[intK])
	vc2TexShift = Vector2.ZERO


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


## arrays() for the buildings (needs bolSurfaceUv), made for textures with no triplanar mapping:
##
## - UV (UV1): metres on the face itself, never stretched: u to the right and v down, seen from
##   outside, so a texture stands upright. It carries on round a building's corners and round
##   pipes and tanks. The walls' last corner has a seam, and so does each side of a cone.
## - Tangents, for normal maps (Godot's usual way: green is up).
## - CUSTOM0, four bytes: the window style (low half) and whose it is (high half); the building's
##   own number; the share of windows lit; and the Part.
## - UV2: the windows' coordinates, as before.
## bolGlowIsLight off: for meshes whose instances bring their own colour (CityInstanceKinds).
## The metal's and struts' triangles are not in it: see objMetal and objStruts.
func arrays_building(bolGlowIsLight: bool = true) -> Array:
	var intTris: int = pckTriParts.size()
	var pckTex: PackedVector2Array = PackedVector2Array()
	pckTex.resize(intTris * 3)
	var pckTangents: PackedFloat32Array = PackedFloat32Array()
	pckTangents.resize(intTris * 12)
	var pckInfo: PackedInt32Array = PackedInt32Array()
	pckInfo.resize(intTris * 3)
	for intT: int in range(intTris):
		var intV: int = intT * 3
		var vc3A: Vector3 = pckVerts[intV]
		var vc3B: Vector3 = pckVerts[intV + 1]
		var vc3C: Vector3 = pckVerts[intV + 2]
		var vc3N: Vector3 = pckNormals[intV]
		var bolSmooth: bool = pckNormals[intV + 1] != vc3N or pckNormals[intV + 2] != vc3N
		if bolSmooth:
			vc3N = -((vc3B - vc3A).cross(vc3C - vc3A)).normalized()
		var vc3T: Vector3 = pckTriUps[intT].cross(vc3N)
		if vc3T.length_squared() < 0.0001:
			vc3T = Vector3.FORWARD.cross(vc3N)
		vc3T = vc3T.normalized()
		var vc3Up: Vector3 = vc3N.cross(vc3T)
		var vc2S: Vector2 = pckTriShifts[intT]
		pckTex[intV] = Vector2(vc3A.dot(vc3T) + vc2S.x, vc2S.y - vc3A.dot(vc3Up))
		pckTex[intV + 1] = Vector2(vc3B.dot(vc3T) + vc2S.x, vc2S.y - vc3B.dot(vc3Up))
		pckTex[intV + 2] = Vector2(vc3C.dot(vc3T) + vc2S.x, vc2S.y - vc3C.dot(vc3Up))
		var intF: int = intT * 12
		for intK: int in range(3):
			if bolSmooth:
				var vc3Own: Vector3 = pckNormals[intV + intK]
				vc3T = (vc3T - vc3Own * vc3Own.dot(vc3T)).normalized()
			pckTangents[intF] = vc3T.x
			pckTangents[intF + 1] = vc3T.y
			pckTangents[intF + 2] = vc3T.z
			pckTangents[intF + 3] = 1.0
			intF += 4
		var vc2Uv: Vector2 = pckUvs[intV]
		var intStyle: int = maxi(floori(vc2Uv.x + 0.001), 0)
		var intIs: int = Part.LIGHT if bolGlowIsLight and pckColours[intV].a >= 0.5 else pckTriParts[intT] & 15
		# The seed is never 0: the sheet's shader takes a mesh with none for a model of yours.
		# A byte each: the style's low half and whose, the seed, the lit share, then the part (3 bits), the style's top bit and the street's turn (4 bits).
		@warning_ignore("integer_division")
		var intInfo: int = (intStyle & 15) | (intStyle / CityBuildings.INT_PEOPLE_STEP) << 4 | (maxi(int(clampf(fposmod(vc2Uv.x + 0.001, 1.0), 0.0, 1.0) * 255.0), 1) << 8) \
			| (roundi(clampf(vc2Uv.y, 0.0, 1.0) * 255.0) << 16) | (intIs << 24) | ((intStyle >> 4 & 1) << 27) | ((pckTriParts[intT] >> 4) << 28)
		pckInfo[intV] = intInfo
		pckInfo[intV + 1] = intInfo
		pckInfo[intV + 2] = intInfo
	var arrOut: Array = arrays()
	arrOut[Mesh.ARRAY_TEX_UV] = pckTex
	arrOut[Mesh.ARRAY_TANGENT] = pckTangents
	arrOut[Mesh.ARRAY_CUSTOM0] = pckInfo.to_byte_array()
	return arrOut
