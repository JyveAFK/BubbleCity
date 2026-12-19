class_name CityBlockout
extends RefCounted
## Turns one cell's layout (CityCellData) into the M1 blockout's mesh arrays (DESIGN.md 5):
## the ground in squares coloured by band (and the water a little lower), road ribbons
## coloured by class, roundabout discs, posts at traffic lights, block slabs (the pavements)
## tinted by district style, one box per lot sized from the height profile, and the debug
## borders. Runs on a worker thread: it only fills arrays; CityChunk makes the meshes.
## Later milestones swap each piece for the real mesh in the same chunk (roads M2, buildings M3).
##
## Vertex colour alpha is not transparency: the blockout shader uses it as how much the
## colour glows, so roads and windows read at night. UV.x 1 marks building walls (windows),
## UV.y is the share of windows lit.

## The mesh surfaces a cell's chunk has, in order.
const STR_SURFACES: Array[String] = ["ground", "roads", "slabs", "low", "tall", "debug"]
## Buildings at least this tall go in the "tall" surface, drawn to the horizon; lower ones
## stop being drawn far away.
const FLT_TALL: float = 30.0

const Y_SLAB: float = 0.15
const Y_ROAD: Array[float] = [0.06, 0.08, 0.04, 0.03]

const COL_BANDS: Array[Color] = [Color(0.06, 0.06, 0.08, 0.0), Color(0.22, 0.28, 0.1, 0.05), Color(0.2, 0.26, 0.14, 0.05),
	Color(0.48, 0.4, 0.24, 0.05), Color(0.33, 0.31, 0.3, 0.03), Color(0.03, 0.1, 0.22, 0.25)]
const COL_ROADS: Array[Color] = [Color(0.95, 0.55, 0.15, 0.22), Color(0.9, 0.2, 0.7, 0.3), Color(0.22, 0.3, 0.42, 0.12),
	Color(0.32, 0.27, 0.22, 0.08)]
const COL_LOTS: Dictionary[int, Color] = {
	CityCellData.LotType.SKYSCRAPER: Color(0.32, 0.42, 0.58, 0.04),
	CityCellData.LotType.MIDRISE: Color(0.44, 0.41, 0.38, 0.03),
	CityCellData.LotType.GOTHIC: Color(0.4, 0.32, 0.38, 0.03),
	CityCellData.LotType.SHOP: Color(0.55, 0.4, 0.28, 0.12),
	CityCellData.LotType.WAREHOUSE: Color(0.34, 0.34, 0.3, 0.02),
	CityCellData.LotType.LANDMARK: Color(0.55, 0.48, 0.62, 0.1),
	CityCellData.LotType.KIOSK: Color(0.75, 0.25, 0.55, 0.6),
	CityCellData.LotType.COURTYARD: Color(0.16, 0.24, 0.14, 0.0),
	CityCellData.LotType.PLAZA: Color(0.3, 0.3, 0.34, 0.04),
	CityCellData.LotType.PARK: Color(0.1, 0.3, 0.12, 0.04),
	CityCellData.LotType.EMPTY: Color(0.2, 0.2, 0.2, 0.0),
}
const COL_LIGHTS: Color = Color(1.0, 0.75, 0.2, 2.0)
const COL_ISLAND: Color = Color(0.12, 0.35, 0.15, 0.1)
const COL_BORDER: Color = Color(1.0, 0.15, 0.75, 2.5)
const COL_POI: Color = Color(0.2, 0.95, 1.0, 3.0)


## One surface's arrays as they are filled.
class Builder:
	extends RefCounted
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

	## The arrays for ArrayMesh.add_surface_from_arrays().
	func arrays() -> Array:
		var arrOut: Array = []
		arrOut.resize(Mesh.ARRAY_MAX)
		arrOut[Mesh.ARRAY_VERTEX] = pckVerts
		arrOut[Mesh.ARRAY_NORMAL] = pckNormals
		arrOut[Mesh.ARRAY_COLOR] = pckColours
		arrOut[Mesh.ARRAY_TEX_UV] = pckUvs
		return arrOut


## All of a cell's blockout surfaces: surface name -> arrays (empty surfaces left out).
static func build(objData: CityCellData) -> Dictionary:
	var dicBuilders: Dictionary[String, Builder] = {}
	for strName: String in STR_SURFACES:
		dicBuilders[strName] = Builder.new()
	_build_ground(objData, dicBuilders["ground"])
	_build_debug(objData, dicBuilders["debug"])
	if objData.bolBuilt:
		_build_roads(objData, dicBuilders["roads"])
		_build_blocks(objData, dicBuilders["slabs"], dicBuilders["low"], dicBuilders["tall"])
	var dicOut: Dictionary = {}
	for strName: String in STR_SURFACES:
		if not dicBuilders[strName].is_empty():
			dicOut[strName] = dicBuilders[strName].arrays()
	return dicOut


static func _build_ground(objData: CityCellData, objOut: Builder) -> void:
	var fltHalf: float = objData.fltGroundStep * 0.5
	for intI: int in range(objData.pckGroundCentres.size()):
		var intBand: int = objData.pckGroundBands[intI]
		var fltY: float = objData.fltWaterLevel if intBand == CityRegion.Band.WATER else 0.0
		objOut.square(objData.pckGroundCentres[intI], fltHalf, fltY, COL_BANDS[clampi(intBand, 0, COL_BANDS.size() - 1)])


static func _build_roads(objData: CityCellData, objOut: Builder) -> void:
	for objRoad: CityCellData.Road in objData.arrRoads:
		var pckRibbon: PackedVector2Array = CityGeom.ribbon(objRoad.vc2A, objRoad.vc2B, objRoad.fltWidth)
		objOut.flat(pckRibbon, Y_ROAD[objRoad.intClass], COL_ROADS[objRoad.intClass])
	for objJunction: CityCellData.Junction in objData.arrJunctions:
		match objJunction.intType:
			CityCellData.JunctionType.ROUNDABOUT:
				objOut.flat(CityGeom.circle(objJunction.vc2Position, objJunction.fltRadius, 24), 0.1, COL_ROADS[CityCellData.RoadClass.ARTERIAL])
				objOut.prism(CityGeom.circle(objJunction.vc2Position, objJunction.fltRadius * 0.45, 16), 0.0, 0.4, COL_ISLAND, COL_ISLAND, false, 0.0)
			CityCellData.JunctionType.LIGHTS:
				# Four posts round the junction, lit amber.
				for intK: int in range(4):
					var fltA: float = TAU * (float(intK) + 0.5) / 4.0
					var vc2P: Vector2 = objJunction.vc2Position + Vector2(cos(fltA), sin(fltA)) * 9.0
					objOut.prism(CityGeom.circle(vc2P, 0.35, 4), 0.0, 5.0, COL_LIGHTS, COL_LIGHTS, false, 0.0)
	if objData.strPoi != "":
		objOut.prism(CityGeom.circle(objData.vc2Site, 3.0, 6), 0.0, 120.0, COL_POI, COL_POI, false, 0.0)


static func _build_blocks(objData: CityCellData, objSlabs: Builder, objLow: Builder, objTall: Builder) -> void:
	var colSlab: Color = objData.colTint
	colSlab.a = 0.03
	for objBlock: CityCellData.Block in objData.arrBlocks:
		objSlabs.prism(objBlock.pckPolygon, 0.0, Y_SLAB, colSlab.darkened(0.3), colSlab, false, 0.0)
		for objLot: CityCellData.Lot in objBlock.arrLots:
			var colLot: Color = COL_LOTS.get(objLot.intType, COL_LOTS[CityCellData.LotType.EMPTY])
			if objLot.fltHeight <= 0.0:
				objSlabs.flat(objLot.pckPolygon, Y_SLAB + 0.05, colLot)
				continue
			var colRoof: Color = colLot.lightened(0.15)
			var bolWindows: bool = objLot.intType != CityCellData.LotType.KIOSK and objLot.intType != CityCellData.LotType.WAREHOUSE
			var objOut: Builder = objTall if objLot.fltHeight >= FLT_TALL else objLow
			objOut.prism(objLot.pckPolygon, Y_SLAB, Y_SLAB + objLot.fltHeight, colLot, colRoof, bolWindows, objLot.fltLit)


## The district's outline as a glowing strip (shown with the borders toggle).
static func _build_debug(objData: CityCellData, objOut: Builder) -> void:
	var intCount: int = objData.pckPolygon.size()
	for intI: int in range(intCount):
		var pckStrip: PackedVector2Array = CityGeom.ribbon(objData.pckPolygon[intI], objData.pckPolygon[(intI + 1) % intCount], 2.0)
		objOut.flat(pckStrip, 0.5, COL_BORDER)
	objOut.prism(CityGeom.circle(objData.vc2Site, 1.5, 6), 0.0, 25.0, COL_BORDER, COL_BORDER, false, 0.0)
