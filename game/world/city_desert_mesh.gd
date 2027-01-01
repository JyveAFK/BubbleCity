class_name CityDesertMesh
extends RefCounted
## What grows and lies about in the desert (worker thread, CityClutter.build): cacti, scrub, rocks, and now and then some bones or a tumbleweed.
## They are StreetKinds' things, so they are only drawn close by, and a vehicle knocks most of them over. They thicken and thin out over some
## hundreds of metres, and keep clear of roads, tracks, highways and homesteads.

## One place for something in every square of the ground (CitySettings.fltGroundStep) up to this often, where it is thickest and thinnest.
const FLT_THICK: float = 0.62
const FLT_THIN: float = 0.12
## How far it is from thick to thin, metres.
const FLT_PATCH: float = 420.0
## Clear of a road's edge and of a building's middle, metres.
const FLT_ROAD: float = 4.0
const FLT_HOUSE: float = 15.0
## How much of what there is, of 1.
const DIC_SHARES: Dictionary[String, float] = {
	"desert_scrub": 0.5, "cactus": 0.17, "cactus_small": 0.16, "desert_rock": 0.11, "tumbleweed": 0.045, "desert_bones": 0.015,
}


static func furnish(objPlot: StreetPlot) -> void:
	var objData: CityCellData = objPlot.objData
	if not objData.pckGroundBands.has(CityRegion.Band.DESERT):
		return
	for pckArea: PackedVector2Array in CityHighwayStreets.keep_out(objData, CityGen.objLayout.objHighways):
		objPlot.keep(pckArea)
	var fltStep: float = objData.fltGroundStep
	for intI: int in range(objData.pckGroundCentres.size()):
		if objData.pckGroundBands[intI] != CityRegion.Band.DESERT:
			continue
		var vc2Mid: Vector2 = objData.pckGroundCentres[intI]
		# The same square in every district that shares it: by its place in the world.
		var intMine: int = CitySettings.hash_ints([872, floori((objData.fltOriginX + vc2Mid.x) / fltStep), floori((objData.fltOriginZ + vc2Mid.y) / fltStep)])
		var fltThick: float = CityHighways._lattice(objData.fltOriginX + vc2Mid.x, objData.fltOriginZ + vc2Mid.y, FLT_PATCH, func(intX: int, intZ: int) -> float:
			return CitySettings.rand01([873, intX, intZ]))
		if CitySettings.rand01([intMine, 1]) > lerpf(FLT_THIN, FLT_THICK, smoothstep(0.25, 0.75, fltThick)):
			continue
		var vc2At: Vector2 = vc2Mid + Vector2(CitySettings.rand01([intMine, 2]) - 0.5, CitySettings.rand01([intMine, 3]) - 0.5) * fltStep * 0.9
		if not CityGeom.contains_convex(objData.pckPolygon, vc2At) or not _is_clear(objPlot, vc2At):
			continue
		var fltTurn: float = CitySettings.rand01([intMine, 4]) * TAU
		var fltSize: float = lerpf(0.7, 1.35, CitySettings.rand01([intMine, 5]))
		var fltPick: float = CitySettings.rand01([intMine, 6])
		for strKind: String in DIC_SHARES:
			fltPick -= DIC_SHARES[strKind]
			if fltPick < 0.0:
				objPlot.put_at(strKind, Transform3D(Basis(Vector3.UP, fltTurn).scaled(Vector3.ONE * fltSize), Vector3(vc2At.x, -0.05, vc2At.y)))
				break


static func _is_clear(objPlot: StreetPlot, vc2At: Vector2) -> bool:
	var objData: CityCellData = objPlot.objData
	for objRoad: CityCellData.Road in objData.arrVillageRoads:
		if CityGeom.closest_on_segment(vc2At, objRoad.vc2A, objRoad.vc2B).distance_to(vc2At) < objRoad.fltWidth * 0.5 + FLT_ROAD:
			return false
	for objB: CityCellData.RuralBuilding in objData.arrRural:
		if objB.vc2Position.distance_to(vc2At) < FLT_HOUSE:
			return false
	if objData.bolCoast and not objData.arrLandPieces.any(func(pckPiece: PackedVector2Array) -> bool: return CityGeom.contains_convex(pckPiece, vc2At)):
		return false
	return objPlot.is_free(vc2At, 1.5)
