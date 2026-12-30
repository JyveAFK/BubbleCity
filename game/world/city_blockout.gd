class_name CityBlockout
extends RefCounted
## Turns one cell's layout (CityCellData) into its mesh arrays (DESIGN.md 5). Since M2 the
## roads, pavements, markings, signals, shore and bridges come from CityStreets; what is
## left here from the M1 blockout is the ground of cells with no city (squares coloured by
## band, the water a little lower), the lots (since M3 the buildings, details, cables, piers
## and villages come from CityBuildings: the city keeps one prism per lot sized from the
## height profile, now with shader windows) and the debug borders; the mesh-building helpers
## live in CityMeshBuilder. Runs on a worker thread: it only fills arrays; CityChunk makes the
## meshes.
##
## Vertex colour alpha is not transparency: the blockout shader uses it as how much the
## colour glows, so roads and windows read at night. UV.x 1 marks building walls (windows),
## UV.y is the share of windows lit.

## The surfaces with the buildings' material, and what each is mostly made of
## (CityMeshBuilder.Part): these get texture coordinates (CityMeshBuilder.arrays_building).
const DIC_BUILDING: Dictionary[String, int] = {"low": CityMeshBuilder.Part.WALL, "tall": CityMeshBuilder.Part.WALL,
	"details": CityMeshBuilder.Part.PLAIN, "cables": CityMeshBuilder.Part.PLAIN, "village": CityMeshBuilder.Part.WALL}
## The mesh surfaces a cell's chunk has, in order. Since M2 the roads, markings, pavements,
## shore and bridges come from CityStreets; "collision" isn't drawn (its triangles become the
## chunk's collision shape). M3 adds "details" (doors, signs, roof clutter, bollards, lamps),
## "cables" and "village" (the buildings out past the city).
const STR_SURFACES: Array[String] = ["ground", "water", "roads", "markings", "slabs", "street", "low", "tall", "details", "cables",
	"village", "highway", "sewer", "subway", "debug", "collision"]
## Buildings at least this tall go in the "tall" surface, drawn to the horizon; lower ones
## stop being drawn far away.
const FLT_TALL: float = 30.0

## The kerb: blocks' pavements stand this high over the road.
const Y_SLAB: float = 0.15

const COL_BANDS: Array[Color] = [Color(0.06, 0.06, 0.08, 0.0), Color(0.22, 0.28, 0.1, 0.05), Color(0.2, 0.26, 0.14, 0.05),
	Color(0.48, 0.4, 0.24, 0.05), Color(0.33, 0.31, 0.3, 0.03), Color(0.03, 0.1, 0.22, 0.25)]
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
	CityCellData.LotType.PARKING: Color(0.13, 0.13, 0.15, 0.02),
	CityCellData.LotType.CONTAINERS: Color(0.22, 0.22, 0.24, 0.02),
	CityCellData.LotType.EMPTY: Color(0.2, 0.2, 0.2, 0.0),
	CityCellData.LotType.HOUSE: Color(0.13, 0.3, 0.12, 0.0),
	CityCellData.LotType.GRAVES: Color(0.085, 0.12, 0.075, 0.0),
}
## UV that marks natural ground (hills, mountains, fields): blockout.gdshader draws it rough, not wet.
const VC2_UV_DRY: Vector2 = Vector2(-1.0, 0.0)
const COL_BORDER: Color = Color(1.0, 0.15, 0.75, 2.5)
const COL_POI: Color = Color(0.2, 0.95, 1.0, 3.0)


## All of a cell's surfaces: surface name -> arrays (empty surfaces left out), except
## "collision", which is the collision triangles' corners (PackedVector3Array), and
## "instances" (CityInstances.dicBuffers: kind -> buffer, for the chunk's MultiMeshes). What stands on the
## streets and walls goes into objData.dicStreet instead (CityClutter, drawn by StreetThings).
static func build(objData: CityCellData) -> Dictionary:
	var dicBuilders: Dictionary[String, CityMeshBuilder] = {}
	var vc2World: Vector2 = Vector2(float(objData.vc2iCell.x), float(objData.vc2iCell.y)) * CityGen.cell_size()
	var dicHeights: Dictionary[Vector2i, Vector4] = {}
	var dicCorners: Dictionary[Vector2i, float] = {}
	var objInstances: CityInstances = CityInstances.new()
	var objGlows: CityGlows = CityGlows.new()
	for strName: String in STR_SURFACES:
		dicBuilders[strName] = CityMeshBuilder.new()
		dicBuilders[strName].objInstances = objInstances
		if DIC_BUILDING.has(strName):
			dicBuilders[strName].use_surface_uv(DIC_BUILDING[strName])
			dicBuilders[strName].objGlows = objGlows
		# The water sits at its own level, not on the hills (M4); everything else follows the ground.
		if strName != "water" and strName != "subway":
			dicBuilders[strName].use_terrain(vc2World.x, vc2World.y, dicHeights, dicCorners)
	_build_debug(objData, dicBuilders["debug"])
	if objData.bolBuilt:
		CityStreets.build(objData, dicBuilders)
		CityKiosks.plan(objData)
		_build_blocks(objData, dicBuilders["slabs"], dicBuilders["low"], dicBuilders["tall"], dicBuilders["details"],
			dicBuilders["collision"])
		CityShoreWaysMesh.build(objData, dicBuilders)
		CityBusStops.build(objData, dicBuilders)
		CityAirportMesh.build(objData, dicBuilders)
		CityGolfMesh.build(objData, dicBuilders)
		CityBuildings.cables(objData, dicBuilders["cables"])
		CityBuildings.piers(objData, dicBuilders["low"], dicBuilders["tall"], dicBuilders["details"], dicBuilders["collision"])
	else:
		objData.objFields = CityFields.of_cell(objData, CityGen.objLayout)
		_build_ground(objData, dicBuilders["ground"], dicBuilders["collision"])
		_build_mountain_lakes(objData, dicBuilders["water"])
		CityStreets.build_bridges(objData, dicBuilders)
		CityBuildings.rural(objData, dicBuilders["village"], dicBuilders["roads"], dicBuilders["collision"])
		CityFieldsMesh.build(objData, dicBuilders)
		CityFieldsMesh.villages(objData, dicBuilders["details"], dicBuilders["collision"])
	CityBeachMesh.build(objData, dicBuilders)
	CityHighwayMesh.build(objData, dicBuilders)
	CitySewerMesh.build(objData, dicBuilders)
	CitySubwayMesh.build(objData, dicBuilders)
	CityFlora.build(objData, dicBuilders["low"])
	objData.pckSounds = CitySoundSpots.gather(objData, dicBuilders["details"])
	var objSolid: CityMeshBuilder = CityMeshBuilder.new()
	objSolid.use_terrain(vc2World.x, vc2World.y, dicHeights, dicCorners)
	CityClutter.build(objData, dicBuilders["details"], objSolid)
	objData.pckStreetSolid = objSolid.pckVerts
	CityClutter.sort_out(objData, objInstances)
	objData.objFields = null
	objData.arrKiosks.clear()
	objData.objTops = SkyTops.gather(objData, dicBuilders)
	var dicOut: Dictionary = {}
	for strName: String in STR_SURFACES:
		if dicBuilders[strName].is_empty():
			continue
		if strName == "collision":
			dicOut[strName] = dicBuilders[strName].pckVerts
		elif strName == "roads":
			dicOut[strName] = dicBuilders[strName].arrays_planar_uv()
		elif DIC_BUILDING.has(strName):
			# One mesh, a surface a material (CityChunk).
			var objB: CityMeshBuilder = dicBuilders[strName]
			var arrBuilders: Array[CityMeshBuilder] = [objB, objB.objMetal, objB.objStruts]
			for intI: int in range(arrBuilders.size()):
				if not arrBuilders[intI].pckVerts.is_empty():
					dicOut[strName + CityChunk.ARR_MATERIAL_SUFFIX[intI]] = arrBuilders[intI].arrays_building()
		else:
			dicOut[strName] = dicBuilders[strName].arrays()
	objData.pckGlows = objGlows.to_array(dicBuilders["details"])
	if not objInstances.is_empty():
		dicOut["instances"] = objInstances.dicBuffers
	return dicOut


## The ground of a district with no city. All of it but the water is solid too (M5).
static func _build_ground(objData: CityCellData, objOut: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	if objData.bolCoast:
		_build_coast(objData, objOut, objCol)
		return
	var fltHalf: float = objData.fltGroundStep * 0.5
	for intI: int in range(objData.pckGroundCentres.size()):
		var intBand: int = objData.pckGroundBands[intI]
		var fltY: float = objData.fltWaterLevel if intBand == CityRegion.Band.WATER else 0.0
		var vc2C: Vector2 = objData.pckGroundCentres[intI]
		var pckSquare: PackedVector2Array = PackedVector2Array([vc2C + Vector2(-fltHalf, -fltHalf), vc2C + Vector2(fltHalf, -fltHalf),
			vc2C + Vector2(fltHalf, fltHalf), vc2C + Vector2(-fltHalf, fltHalf)])
		var bolInside: bool = true
		for vc2P: Vector2 in pckSquare:
			if not CityGeom.contains_convex(objData.pckPolygon, vc2P):
				bolInside = false
				break
		if not bolInside:
			# Squares on the outline are clipped to it, so they meet the next cell exactly.
			pckSquare = CityGeom.clip_convex(pckSquare, objData.pckPolygon)
		if objData.objFields != null and intBand != CityRegion.Band.WATER:
			CityFieldsMesh.ground(objData.objFields, pckSquare, COL_BANDS[clampi(intBand, 0, COL_BANDS.size() - 1)], objOut)
		else:
			objOut.flat(pckSquare, fltY, COL_BANDS[clampi(intBand, 0, COL_BANDS.size() - 1)],
				Vector2.ZERO if intBand == CityRegion.Band.WATER else VC2_UV_DRY)
		if intBand != CityRegion.Band.WATER:
			objCol.flat(pckSquare, fltY, Color.WHITE)


## The water of any mountain lake in this district (CityMountainLakes): its outline in wedges
## from the middle, cut to the district, flat at the lake's own height. It runs on a little
## under the beach, so the shoreline is where the ground comes up through it.
static func _build_mountain_lakes(objData: CityCellData, objOut: CityMeshBuilder) -> void:
	var objTerrain: CityTerrainSettings = CityGen.objTerrain
	if objTerrain == null:
		return
	var rctCell: Rect2 = CityHighwayStreets.box(objData.pckPolygon)
	var fltOx: float = objData.fltOriginX
	var fltOz: float = objData.fltOriginZ
	for objLake: CityMountainLakes.Lake in objTerrain.objLakes.lakes_in(objTerrain, fltOx + rctCell.position.x, fltOz + rctCell.position.y,
			fltOx + rctCell.end.x, fltOz + rctCell.end.y):
		var vc2Mid: Vector2 = Vector2(objLake.fltX - fltOx, objLake.fltZ - fltOz)
		var pckEdge: PackedVector2Array = objLake.outline(fltOx, fltOz, CityMountainLakes.FLT_WATER_REACH)
		for intI: int in range(pckEdge.size()):
			var pckWedge: PackedVector2Array = PackedVector2Array([vc2Mid, pckEdge[intI], pckEdge[(intI + 1) % pckEdge.size()]])
			objOut.flat(CityGeom.clip_convex(pckWedge, objData.pckPolygon), objLake.fltLevel, COL_BANDS[CityRegion.Band.WATER])


## A district with no city that the coast crosses (CityLayout._trace_coast): water under the
## whole outline, the traced land pieces on top in their bands' colours, and a seawall down
## into the water along the shoreline, so the land never ends in mid air.
static func _build_coast(objData: CityCellData, objOut: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	objOut.flat(objData.pckPolygon, objData.fltWaterLevel, COL_BANDS[CityRegion.Band.WATER])
	for intI: int in range(objData.arrLandPieces.size()):
		var intBand: int = objData.pckLandBands[intI] if intI < objData.pckLandBands.size() else CityRegion.Band.PLAINS
		if objData.objFields != null:
			CityFieldsMesh.ground(objData.objFields, objData.arrLandPieces[intI], COL_BANDS[clampi(intBand, 0, COL_BANDS.size() - 1)], objOut)
		else:
			objOut.flat(objData.arrLandPieces[intI], 0.0, COL_BANDS[clampi(intBand, 0, COL_BANDS.size() - 1)], VC2_UV_DRY)
		objCol.flat(objData.arrLandPieces[intI], 0.0, Color.WHITE)
	var fltLow: float = objData.fltWaterLevel - 2.5
	for intI: int in range(0, objData.pckShore.size() - 1, 2):
		var vc2P: Vector2 = objData.pckShore[intI]
		var vc2Q: Vector2 = objData.pckShore[intI + 1]
		var vc2D: Vector2 = vc2Q - vc2P
		if vc2D.length_squared() < 0.0001:
			continue
		# Land is on the left of P -> Q (CityGeom's winding), the water on the right.
		var vc2Water: Vector2 = Vector2(vc2D.y, -vc2D.x).normalized()
		objOut.quad_out(Vector3(vc2P.x, 0.0, vc2P.y), Vector3(vc2Q.x, 0.0, vc2Q.y), Vector3(vc2Q.x, fltLow, vc2Q.y),
			Vector3(vc2P.x, fltLow, vc2P.y), Vector3(vc2Water.x, 0.0, vc2Water.y), CityStreets.COL_SEAWALL)
		objCol.quad_out(Vector3(vc2P.x, 0.0, vc2P.y), Vector3(vc2Q.x, 0.0, vc2Q.y), Vector3(vc2Q.x, fltLow, vc2Q.y),
			Vector3(vc2P.x, fltLow, vc2P.y), Vector3(vc2Water.x, 0.0, vc2Water.y), Color.WHITE)


## The lots on the blocks (the blocks' pavements and kerbs are CityStreets' since M2): flat
## lots (plazas, in terraces on a slope: CityPlazaMesh, parks, courtyards, container yards with their stacks) and the buildings
## (CityBuildings, M3: the blockout prism with shader windows, and its details).
static func _build_blocks(objData: CityCellData, objSlabs: CityMeshBuilder, objLow: CityMeshBuilder, objTall: CityMeshBuilder,
		objDetails: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.bolTrench:
				continue
			for objB: CityMeshBuilder in [objLow, objTall, objDetails]:
				objB.intStreet = CityMeshBuilder.street_turn(objLot.strStreet)
			if objLot.intPart >= 0:
				CityLandmarkAreaMesh.build(objData, objLot, objSlabs, objTall if objLot.fltHeight >= FLT_TALL else objLow, objDetails, objCol)
				continue
			var colLot: Color = COL_LOTS.get(objLot.intType, COL_LOTS[CityCellData.LotType.EMPTY])
			if objLot.fltHeight <= 0.0:
				CityPlazaMesh.plan(objData, objBlock, objLot, objSlabs)
				if not objLot.arrTerraces.is_empty():
					CityPlazaMesh.build(objLot, colLot, objSlabs, objDetails, objCol)
				elif objBlock.bolWet and objData.bolShore:
					# Lots that reach the water draw only the part that is on land.
					for pckDry: PackedVector2Array in CityStreets.on_land(objData, objLot.pckPolygon):
						objSlabs.flat(pckDry, Y_SLAB + 0.05, colLot)
				else:
					objSlabs.flat(objLot.pckPolygon, Y_SLAB + 0.05, colLot, VC2_UV_DRY if objLot.intType == CityCellData.LotType.GRAVES else Vector2.ZERO)
				if objLot.intWalled == CityWalledBlocks.Role.YARD:
					CityWalledMesh.yard(objLot, objDetails)
				if objLot.intType == CityCellData.LotType.CONTAINERS:
					objLow.set_pad(objLot.pckPolygon)
					objCol.set_pad(objLot.pckPolygon)
					CityBuildings.containers(objData, objLot, objLow, objCol)
					objLow.clear_pad()
					objCol.clear_pad()
				continue
			if objLot.intLandmark >= 0:
				CityLandmarkMesh.build(objData, objLot, objTall, objDetails, objCol)
				continue
			if objLot.intType == CityCellData.LotType.HOUSE:
				CityHomesMesh.build(objData, objLot, objSlabs, objLow, objDetails, objCol)
				continue
			if CityKiosks.is_one(objLot):
				continue # Below, all together.
			var objOut: CityMeshBuilder = objTall if objLot.fltHeight >= FLT_TALL else objLow
			CityBuildings.building(objData, objLot, objOut, objDetails, objCol)
	CityKioskMesh.build(objData, objLow, objDetails, objCol)
	CityCrossingMesh.build(objData, objLow, objTall, objDetails, objCol)
	CityGarageMesh.build(objData, objLow, objDetails, objCol)


## The district's outline as a glowing strip (shown with the borders toggle).
static func _build_debug(objData: CityCellData, objOut: CityMeshBuilder) -> void:
	var intCount: int = objData.pckPolygon.size()
	for intI: int in range(intCount):
		var pckStrip: PackedVector2Array = CityGeom.ribbon(objData.pckPolygon[intI], objData.pckPolygon[(intI + 1) % intCount], 2.0)
		objOut.flat(pckStrip, 0.5, COL_BORDER)
	objOut.prism(CityGeom.circle(objData.vc2Site, 1.5, 6), 0.0, 25.0, COL_BORDER, COL_BORDER, false, 0.0)
