class_name CityVillages
extends RefCounted
## Villages and farms out past the city (DESIGN.md 3.7, M3), in the farmland and plains bands.
## Like everything else it is worked out from world positions, the seed and the region only,
## so each cell finds the same villages whatever order cells are made in, and places just
## the buildings whose middle is inside its own outline.
##
## - Villages sit on a jittered grid fltVillageSpacing apart (the region preset; 0: none),
##   one in most squares whose spot is dry farmland or plains. Each is a crossroads: a
##   lane right through it and a shorter one across, with cottages along both facing the
##   lane, a chapel on a corner of the crossroads, and a farmstead or two out at the ends.
## - Lone farmsteads (a farmhouse, a barn, maybe a silo and a shed round a yard) are scattered
##   over the farmland on their own grid, FLT_FARM_SPACING apart, away from the villages.
## The buildings are SolarPunkGlider's farm placeholders (CityPlaceholders); city districts
## keep their own blockout buildings.

## Lone farmsteads' grid, metres.
const FLT_FARM_SPACING: float = 650.0
## The village lanes' width, metres.
const FLT_LANE_WIDTH: float = 6.5
## How high over the ground its two lanes are drawn, metres.
const FLT_MAIN_TOP: float = 0.03
const FLT_CROSS_TOP: float = 0.045
## How far the farthest part of a village reaches from its middle, as a share of
## fltVillageSize (for finding which cells it touches).
const FLT_REACH: float = 1.6


## Fills objData.arrRural and objData.arrVillageRoads for a cell with no city.
## objRoads: the country roads, which lone farms keep clear of.
static func plan(objData: CityCellData, objRegion: CityRegion, intSeed: int, objRoads: CityCountryRoads) -> void:
	var resPreset: CityRegionPreset = objRegion.resPreset
	var rctBox: Rect2 = Rect2(objData.pckPolygon[0], Vector2.ZERO)
	for vc2P: Vector2 in objData.pckPolygon:
		rctBox = rctBox.expand(vc2P)
	var fltX0: float = objData.fltOriginX + rctBox.position.x
	var fltZ0: float = objData.fltOriginZ + rctBox.position.y
	var fltX1: float = objData.fltOriginX + rctBox.end.x
	var fltZ1: float = objData.fltOriginZ + rctBox.end.y
	var fltSpacing: float = resPreset.fltVillageSpacing
	var fltSize: float = maxf(resPreset.fltVillageSize, 60.0)
	if fltSpacing > 0.0:
		var fltReach: float = fltSize * FLT_REACH
		for intGz: int in range(floori((fltZ0 - fltReach) / fltSpacing) - 1, floori((fltZ1 + fltReach) / fltSpacing) + 2):
			for intGx: int in range(floori((fltX0 - fltReach) / fltSpacing) - 1, floori((fltX1 + fltReach) / fltSpacing) + 2):
				var varVillage: Variant = village_at(objRegion, intSeed, intGx, intGz, fltSpacing, fltSize)
				if varVillage == null:
					continue
				var vc3V: Vector3 = varVillage
				if vc3V.x + fltReach < fltX0 or vc3V.x - fltReach > fltX1 or vc3V.y + fltReach < fltZ0 or vc3V.y - fltReach > fltZ1:
					continue
				_build_village(objData, objRegion, CitySettings.hash_ints([intSeed, 501, intGx, intGz]), vc3V, fltSize)
	# Lone farmsteads, on their own grid, only in the farmland and clear of the villages.
	for intGz: int in range(floori((fltZ0 - 60.0) / FLT_FARM_SPACING), floori((fltZ1 + 60.0) / FLT_FARM_SPACING) + 1):
		for intGx: int in range(floori((fltX0 - 60.0) / FLT_FARM_SPACING), floori((fltX1 + 60.0) / FLT_FARM_SPACING) + 1):
			var varFarm: Variant = objRoads.farm_at(Vector2i(intGx, intGz))
			if varFarm != null:
				var vc3F: Vector3 = varFarm
				var intF: int = CitySettings.hash_ints([intSeed, 502, intGx, intGz])
				if CityDesert.is_desert(objRegion, vc3F.x, vc3F.y):
					CityDesert.add_homestead(objData, objRegion, intF, vc3F.x, vc3F.y, vc3F.z)
				else:
					_farmstead(objData, objRegion, intF, vc3F.x, vc3F.y, vc3F.z)


## The lone farm in grid square (intGx, intGz) of FLT_FARM_SPACING as (world x, world z, its angle), or null. In the desert it is a homestead
## (CityDesert), if CityCountryRoads finds a service station near enough.
static func farm_at(objRegion: CityRegion, intSeed: int, intGx: int, intGz: int) -> Variant:
	var intFarmSeed: int = CitySettings.hash_ints([intSeed, 502, intGx, intGz])
	if CitySettings.rand01([intFarmSeed, 1]) > 0.55:
		return null
	var fltFx: float = (float(intGx) + 0.2 + 0.6 * CitySettings.rand01([intFarmSeed, 2])) * FLT_FARM_SPACING
	var fltFz: float = (float(intGz) + 0.2 + 0.6 * CitySettings.rand01([intFarmSeed, 3])) * FLT_FARM_SPACING
	var vc4S: Vector4 = objRegion.sample_packed(fltFx, fltFz)
	var bolDesert: bool = int(vc4S.y) == CityRegion.Band.DESERT
	if vc4S.x > 0.5 or not (bolDesert or int(vc4S.y) == CityRegion.Band.FARMLAND):
		return null
	if bolDesert and (CitySettings.rand01([intFarmSeed, 1]) > CityDesert.FLT_SHARE or objRegion.objForms.is_rough(objRegion, fltFx, fltFz, 60.0)):
		return null
	var fltSpacing: float = objRegion.resPreset.fltVillageSpacing
	var fltSize: float = maxf(objRegion.resPreset.fltVillageSize, 60.0)
	var fltClear: float = fltSize * FLT_REACH + 80.0
	if fltSpacing > 0.0:
		for intVz: int in range(floori((fltFz - fltClear) / fltSpacing), floori((fltFz + fltClear) / fltSpacing) + 1):
			for intVx: int in range(floori((fltFx - fltClear) / fltSpacing), floori((fltFx + fltClear) / fltSpacing) + 1):
				var varVillage: Variant = village_at(objRegion, intSeed, intVx, intVz, fltSpacing, fltSize)
				if varVillage != null and Vector2((varVillage as Vector3).x - fltFx, (varVillage as Vector3).y - fltFz).length() < fltClear:
					return null
	return Vector3(fltFx, fltFz, CitySettings.rand01([intFarmSeed, 4]) * TAU)


## The village in grid square (intGx, intGz) as (world x, world z, lane angle), or null if
## that square has none (no luck, or its spot is water, city or not farmland or plains).
static func village_at(objRegion: CityRegion, intSeed: int, intGx: int, intGz: int, fltSpacing: float, fltSize: float) -> Variant:
	var intV: int = CitySettings.hash_ints([intSeed, 501, intGx, intGz])
	if CitySettings.rand01([intV, 1]) > 0.8:
		return null
	var fltX: float = (float(intGx) + 0.5 + 0.6 * (CitySettings.rand01([intV, 2]) - 0.5)) * fltSpacing
	var fltZ: float = (float(intGz) + 0.5 + 0.6 * (CitySettings.rand01([intV, 3]) - 0.5)) * fltSpacing
	var vc4S: Vector4 = objRegion.sample_packed(fltX, fltZ)
	if vc4S.x > 0.5:
		return null
	var intBand: int = int(vc4S.y)
	if intBand != CityRegion.Band.FARMLAND and intBand != CityRegion.Band.PLAINS:
		return null
	# Not right on the band's edge, where the city may still be thinning out.
	if vc4S.z < fltSize:
		return null
	if objRegion.objForms.is_rough(objRegion, fltX, fltZ, fltSize):
		return null
	return Vector3(fltX, fltZ, CitySettings.rand01([intV, 4]) * PI)


## How far out from its middle the houses of the village with this seed go, metres.
static func _radius(intV: int, fltSize: float) -> float:
	return fltSize * lerpf(0.6, 1.0, CitySettings.rand01([intV, 5]))


## How far its main lane goes each way from its middle, metres (mountain roads carry on from there).
static func main_lane_reach(intV: int, fltSize: float) -> float:
	return _radius(intV, fltSize) * FLT_REACH


## Its lanes out from the middle: x and y the way, z how far, metres. The main lane's two arms, then the cross lane's.
static func arms(intV: int, fltAngle: float, fltSize: float) -> Array[Vector3]:
	var fltRadius: float = _radius(intV, fltSize)
	var vc2Main: Vector2 = Vector2(cos(fltAngle), sin(fltAngle))
	var fltCross: float = fltAngle + PI * 0.5 + (CitySettings.rand01([intV, 6]) - 0.5) * 0.6
	var vc2Cross: Vector2 = Vector2(cos(fltCross), sin(fltCross))
	# The main one runs on past the houses into the fields.
	return [Vector3(vc2Main.x, vc2Main.y, fltRadius * FLT_REACH), Vector3(-vc2Main.x, -vc2Main.y, fltRadius * FLT_REACH),
		Vector3(vc2Cross.x, vc2Cross.y, fltRadius * 0.75), Vector3(-vc2Cross.x, -vc2Cross.y, fltRadius * 0.75)]


static func _build_village(objData: CityCellData, objRegion: CityRegion, intV: int, vc3V: Vector3, fltSize: float) -> void:
	var vc2Mid: Vector2 = Vector2(vc3V.x - objData.fltOriginX, vc3V.y - objData.fltOriginZ)
	var fltRadius: float = _radius(intV, fltSize)
	var vc2Main: Vector2 = Vector2(cos(vc3V.z), sin(vc3V.z))
	var arrArms: Array[Vector3] = arms(intV, vc3V.z, fltSize)
	# The cross lane lies a hair above the main one where the two overlap at the crossroads.
	for intI: int in range(arrArms.size()):
		var vc3Arm: Vector3 = arrArms[intI]
		_lane(objData, objRegion, vc2Mid, Vector2(vc3Arm.x, vc3Arm.y), vc3Arm.z, FLT_MAIN_TOP if intI < 2 else FLT_CROSS_TOP)
	# The chapel on one corner of the crossroads.
	var intChapelA: int = CitySettings.hash_ints([intV, 7]) % 2
	var intChapelB: int = 2 + CitySettings.hash_ints([intV, 9]) % 2
	var vc2Corner: Vector2 = (Vector2(arrArms[intChapelA].x, arrArms[intChapelA].y) + Vector2(arrArms[intChapelB].x, arrArms[intChapelB].y)).normalized()
	var vc2Chapel: Vector2 = vc2Mid + vc2Corner * 26.0
	_add(objData, objRegion, CityCellData.RuralKind.CHAPEL, vc2Chapel, _facing(vc2Mid - vc2Chapel), CitySettings.hash_ints([intV, 8]))
	# Houses along each arm, both sides, facing the lane.
	var intArm: int = 0
	for vc3Arm: Vector3 in arrArms:
		var vc2Dir: Vector2 = Vector2(vc3Arm.x, vc3Arm.y)
		var fltHouses: float = fltRadius if intArm < 2 else vc3Arm.z
		var vc2Side: Vector2 = Vector2(-vc2Dir.y, vc2Dir.x)
		for fltSide: float in [1.0, -1.0]:
			var vc2Out: Vector2 = vc2Side * fltSide
			var bolChapelSide: bool = vc2Out.dot(vc2Corner) > 0.3 and vc2Dir.dot(vc2Corner) > 0.3
			var fltS: float = 42.0 if bolChapelSide else (16.0 if intArm < 2 else 25.0)
			var intN: int = 0
			while fltS < fltHouses - 6.0:
				var intH: int = CitySettings.hash_ints([intV, 20, intArm, int(fltSide), intN])
				var fltBack: float = FLT_LANE_WIDTH * 0.5 + lerpf(6.0, 10.0, CitySettings.rand01([intH, 1]))
				if CitySettings.rand01([intH, 2]) < 0.8:
					var vc2At: Vector2 = vc2Mid + vc2Dir * fltS + vc2Out * fltBack
					_add(objData, objRegion, CityCellData.RuralKind.COTTAGE, vc2At, _facing(-vc2Out), intH)
				fltS += lerpf(15.0, 22.0, CitySettings.rand01([intH, 3]))
				intN += 1
		intArm += 1
	# A farmstead or two out along the main lane, past the last houses.
	for intEnd: int in range(2):
		var intF: int = CitySettings.hash_ints([intV, 30, intEnd])
		if CitySettings.rand01([intF, 1]) > 0.6:
			continue
		var vc2Dir: Vector2 = vc2Main * (1.0 if intEnd == 0 else -1.0)
		var fltSide: float = 1.0 if CitySettings.rand01([intF, 2]) < 0.5 else -1.0
		var vc2Out: Vector2 = Vector2(-vc2Dir.y, vc2Dir.x) * fltSide
		var vc2Yard: Vector2 = vc2Mid + vc2Dir * (fltRadius + 30.0) + vc2Out * 32.0
		var arrW: Array[float] = objData.to_world(vc2Yard)
		_farmstead(objData, objRegion, intF, arrW[0], arrW[1], _facing(-vc2Out))


## Where a farmstead's house, barn, silo and shed are when its yard is at vc2Yard (all four, whether it has them or not).
static func farm_spots(intF: int, vc2Yard: Vector2, fltAngle: float) -> Array[Vector2]:
	var vc2F: Vector2 = Vector2(sin(fltAngle), cos(fltAngle))
	var vc2R: Vector2 = Vector2(vc2F.y, -vc2F.x) * (1.0 if CitySettings.rand01([intF, 42]) < 0.5 else -1.0)
	return [vc2Yard - vc2F * 14.0, vc2Yard + vc2R * 19.0 + vc2F * 2.0, vc2Yard + vc2R * 25.0 + vc2F * 14.0, vc2Yard - vc2R * 15.0 + vc2F * 8.0]


## A farmstead round a yard at world (fltX, fltZ), the farmhouse's front turned fltAngle.
static func _farmstead(objData: CityCellData, objRegion: CityRegion, intF: int, fltX: float, fltZ: float, fltAngle: float) -> void:
	var vc2Yard: Vector2 = Vector2(fltX - objData.fltOriginX, fltZ - objData.fltOriginZ)
	var vc2F: Vector2 = Vector2(sin(fltAngle), cos(fltAngle))
	var vc2R: Vector2 = Vector2(vc2F.y, -vc2F.x)
	_add(objData, objRegion, CityCellData.RuralKind.FARMHOUSE, vc2Yard - vc2F * 14.0, fltAngle, CitySettings.hash_ints([intF, 41]))
	# The barn across the yard's side, facing into it.
	var fltSide: float = 1.0 if CitySettings.rand01([intF, 42]) < 0.5 else -1.0
	var vc2Barn: Vector2 = vc2Yard + vc2R * (19.0 * fltSide) + vc2F * 2.0
	_add(objData, objRegion, CityCellData.RuralKind.BARN, vc2Barn, _facing(vc2Yard - vc2Barn), CitySettings.hash_ints([intF, 43]))
	if CitySettings.rand01([intF, 44]) < 0.65:
		_add(objData, objRegion, CityCellData.RuralKind.SILO, vc2Barn + vc2F * 12.0 + vc2R * (6.0 * fltSide), 0.0, CitySettings.hash_ints([intF, 45]))
	if CitySettings.rand01([intF, 46]) < 0.7:
		var vc2Shed: Vector2 = vc2Yard - vc2R * (15.0 * fltSide) + vc2F * 8.0
		_add(objData, objRegion, CityCellData.RuralKind.SHED, vc2Shed, _facing(vc2Yard - vc2Shed), CitySettings.hash_ints([intF, 47]))


## The angle that turns a placeholder's front (+z) to face vc2Towards.
static func _facing(vc2Towards: Vector2) -> float:
	return atan2(vc2Towards.x, vc2Towards.y)


## Adds a building if its middle is in this cell and on dry land.
static func _add(objData: CityCellData, objRegion: CityRegion, intKind: int, vc2At: Vector2, fltAngle: float, intSeed: int) -> void:
	if not CityGeom.contains_convex(objData.pckPolygon, vc2At):
		return
	if objRegion.is_water(objData.fltOriginX + vc2At.x, objData.fltOriginZ + vc2At.y):
		return
	var objB: CityCellData.RuralBuilding = CityCellData.RuralBuilding.new()
	objB.intKind = intKind
	objB.vc2Position = vc2At
	objB.fltAngle = fltAngle
	objB.intSeed = intSeed
	objData.arrRural.append(objB)


## One arm of a village's lanes from vc2From along vc2Dir for fltLength, in dry pieces 10 m
## apart (tested at the same spots from every cell), kept if they come near this cell.
static func _lane(objData: CityCellData, objRegion: CityRegion, vc2From: Vector2, vc2Dir: Vector2, fltLength: float, fltTop: float) -> void:
	var fltStep: float = 10.0
	var intSteps: int = maxi(1, ceili(fltLength / fltStep))
	var fltRun: float = -1.0
	for intI: int in range(intSteps + 1):
		var fltS: float = minf(float(intI) * fltStep, fltLength)
		var vc2P: Vector2 = vc2From + vc2Dir * fltS
		var bolDry: bool = not objRegion.is_water(objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y)
		if bolDry and fltRun < 0.0:
			fltRun = fltS
		if (not bolDry or intI == intSteps) and fltRun >= 0.0:
			var fltEnd: float = fltS if bolDry else fltS - fltStep
			if fltEnd - fltRun > 1.0:
				_add_lane(objData, vc2From + vc2Dir * fltRun, vc2From + vc2Dir * fltEnd, fltTop)
			fltRun = -1.0


static func _add_lane(objData: CityCellData, vc2A: Vector2, vc2B: Vector2, fltTop: float) -> void:
	var pckRibbon: PackedVector2Array = CityGeom.ribbon(vc2A, vc2B, FLT_LANE_WIDTH)
	if pckRibbon.size() < 3 or CityGeom.clip_convex(pckRibbon, objData.pckPolygon).size() < 3:
		return
	var objRoad: CityCellData.Road = CityCellData.Road.new()
	objRoad.vc2A = vc2A
	objRoad.vc2B = vc2B
	objRoad.intClass = CityCellData.RoadClass.STREET
	objRoad.fltTop = fltTop
	objRoad.bolThrough = true
	objRoad.fltWidth = FLT_LANE_WIDTH
	objRoad.intLanes = 1
	objData.arrVillageRoads.append(objRoad)
