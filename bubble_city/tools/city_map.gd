extends SceneTree
## Draws a top-down map of any area of the city to a PNG (no GPU needed), from the same layout
## the game streams, so the PNG of an area matches what you fly over (DESIGN.md 11, M1).
## Run from the project folder: godot --headless -s bubble_city/tools/city_map.gd
##
## Options (after --):
##   --area=x,z,size   world metres: the middle and the width (default 0,0,4000)
##   --seed=N          the master seed (default: the city settings' own)
##   --preset=N        region preset by number, as on the title screen (1 Endless, 2 Seattle,
##                     3 Lake and islands, 4 Sea with lakes, 5 Inland, 6 Miami; default the settings')
##   --size=PX         the picture's width and height in pixels (default 1024)
##   --out=PATH        where to save (default user://city_map.png)
##   --ids=0           leave out the cell ids
##   --walls           giant walls too
##   --no-highways     no highways
##   --old-walls       a walled city as before highways and walls were set apart
##   --peoples         buildings coloured by whose they are (the colour of their light; humans
##                     dark grey), and how many each people has
## e.g. godot --headless -s bubble_city/tools/city_map.gd -- --area=1000000,0,3000 --preset=2
##
## Water blue, bands coloured (farmland green, plains pale green, desert sand, mountains
## grey), blocks tinted by district style, lots by type (brighter is taller), roads by class
## (arterials orange, diagonals magenta, streets blue-grey, alleys brown), roundabouts white
## rings, traffic lights amber dots, district borders thin pink with the cell id at each
## district's centre.

const COL_BANDS: Array[Color] = [Color(0.1, 0.1, 0.12), Color(0.45, 0.6, 0.28), Color(0.6, 0.72, 0.45),
	Color(0.85, 0.75, 0.5), Color(0.55, 0.53, 0.52), Color(0.15, 0.32, 0.6)]
const COL_ROADS: Array[Color] = [Color(1.0, 0.6, 0.15), Color(1.0, 0.25, 0.8), Color(0.55, 0.62, 0.75), Color(0.5, 0.4, 0.3)]
const COL_BORDER: Color = Color(1.0, 0.4, 0.8)
## A 3 x 5 pixel font for the ids.
const DIC_FONT: Dictionary[String, String] = {
	"0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001111001111",
	"4": "101101111001001", "5": "111100111001111", "6": "111100111101111", "7": "111001010010010",
	"8": "111101111101111", "9": "111101111001111", "-": "000000111000000", ",": "000000000010100",
}

var intSize: int = 1024
var fltAreaX: float = -2000.0
var fltAreaZ: float = -2000.0
var fltAreaSize: float = 4000.0
var fltMpp: float = 4.0
var imgOut: Image
var bolPeoples: bool = false
## Buildings by CityPeople.Kind, over the districts drawn.
var dicPeoples: Dictionary[int, int] = {}
## Highways already drawn (each reaches many districts).
var dicDrawn: Dictionary[String, bool] = {}


func _init() -> void:
	_run()
	quit()


func _run() -> void:
	var resSettings: CitySettings = (load("res://bubble_city/city/city_settings.tres") as CitySettings).duplicate(true) as CitySettings
	var strOut: String = "user://city_map.png"
	var bolIds: bool = true
	for strArg: String in OS.get_cmdline_user_args():
		if strArg.begins_with("--area="):
			var arrV: PackedStringArray = strArg.trim_prefix("--area=").split(",")
			fltAreaSize = arrV[2].to_float()
			fltAreaX = arrV[0].to_float() - fltAreaSize * 0.5
			fltAreaZ = arrV[1].to_float() - fltAreaSize * 0.5
		elif strArg == "--walls":
			resSettings.bolWalls = true
		elif strArg == "--no-highways":
			resSettings.bolHighways = false
		elif strArg == "--old-walls":
			resSettings.bolHighways = false
			resSettings.bolWalls = true
			resSettings.bolOldWalls = true
		elif strArg == "--peoples":
			bolPeoples = true
		elif strArg.begins_with("--seed="):
			resSettings.intMasterSeed = strArg.trim_prefix("--seed=").to_int()
		elif strArg.begins_with("--preset="):
			var intPreset: int = clampi(strArg.trim_prefix("--preset=").to_int(), 0, CityRegionPreset.STR_PRESET_PATHS.size() - 1)
			if intPreset > 0:
				resSettings.resRegionPreset = load(CityRegionPreset.STR_PRESET_PATHS[intPreset]) as CityRegionPreset
		elif strArg.begins_with("--size="):
			intSize = clampi(strArg.trim_prefix("--size=").to_int(), 64, 8192)
		elif strArg.begins_with("--out="):
			strOut = strArg.trim_prefix("--out=")
		elif strArg == "--ids=0":
			bolIds = false
	fltMpp = fltAreaSize / float(intSize)
	var objLayout: CityLayout = CityLayout.new(resSettings)
	CityGen.objLayout = objLayout
	CityGen.setup_terrain(objLayout, resSettings.intMasterSeed)
	print("[CityMap] Seed %d, region %s, area x %.0f z %.0f, %.0f m wide, %.2f m a pixel" % [resSettings.intMasterSeed,
		objLayout.objRegion.resPreset.strName, fltAreaX + fltAreaSize * 0.5, fltAreaZ + fltAreaSize * 0.5, fltAreaSize, fltMpp])
	imgOut = Image.create(intSize, intSize, false, Image.FORMAT_RGB8)
	# The region under everything, one sample per pixel (two by two when the area is big).
	var intStep: int = 1 if intSize <= 1024 else 2
	for intPy: int in range(0, intSize, intStep):
		for intPx: int in range(0, intSize, intStep):
			var vc4S: Vector4 = objLayout.objRegion.sample_packed(fltAreaX + (float(intPx) + 0.5) * fltMpp, fltAreaZ + (float(intPy) + 0.5) * fltMpp)
			var colBand: Color = COL_BANDS[CityRegion.Band.WATER] if vc4S.x > 0.5 else COL_BANDS[int(vc4S.y)]
			if vc4S.x < 0.5 and int(vc4S.y) == CityRegion.Band.CITY and vc4S.w < objLayout.fltMinDensity:
				colBand = COL_BANDS[CityRegion.Band.PLAINS]
			if not is_nan(CityGen.mountain_lake_at(fltAreaX + (float(intPx) + 0.5) * fltMpp, fltAreaZ + (float(intPy) + 0.5) * fltMpp)):
				colBand = COL_BANDS[CityRegion.Band.WATER]
			imgOut.fill_rect(Rect2i(intPx, intPy, intStep, intStep), colBand)
	# Every district that touches the area.
	var fltCell: float = objLayout.fltCell
	var intX0: int = floori(fltAreaX / fltCell) - 1
	var intX1: int = floori((fltAreaX + fltAreaSize) / fltCell) + 1
	var intZ0: int = floori(fltAreaZ / fltCell) - 1
	var intZ1: int = floori((fltAreaZ + fltAreaSize) / fltCell) + 1
	var intTotal: int = (intX1 - intX0 + 1) * (intZ1 - intZ0 + 1)
	var intDone: int = 0
	var bolLots: bool = fltMpp < 6.0
	var arrCells: Array[CityCellData] = []
	for intZ: int in range(intZ0, intZ1 + 1):
		for intX: int in range(intX0, intX1 + 1):
			var objData: CityCellData = objLayout.make_cell(Vector2i(intX, intZ))
			arrCells.append(objData)
			intDone += 1
			if intDone % 50 == 0:
				print("[CityMap] %d / %d districts" % [intDone, intTotal])
			if objData.bolBuilt:
				_draw_blocks(objData, bolLots)
	for objData: CityCellData in arrCells:
		for pckSand: PackedVector2Array in CityBeach.dry_sand(objData):
			_fill(objData, pckSand, Color(0.9, 0.8, 0.5))
	for objData: CityCellData in arrCells:
		_draw_roads(objData) # A district of open water may still have a bridge.
		_draw_m3(objData)
	if bolPeoples:
		_print_peoples()
	for objData: CityCellData in arrCells:
		_draw_highways(objData)
	_draw_subway(objLayout)
	for objData: CityCellData in arrCells:
		_draw_border(objData)
		if bolIds:
			_draw_text(objData, "%d,%d" % [objData.vc2iCell.x, objData.vc2iCell.y])
	var strPath: String = ProjectSettings.globalize_path(strOut)
	var intError: int = imgOut.save_png(strOut)
	print("[CityMap] Saved %s (%s)" % [strPath, "ok" if intError == OK else "error %d" % intError])


## A local point of a cell as a pixel position (float).
func _pixel(objData: CityCellData, vc2Local: Vector2) -> Vector2:
	return Vector2(float((objData.fltOriginX + vc2Local.x - fltAreaX) / fltMpp), float((objData.fltOriginZ + vc2Local.y - fltAreaZ) / fltMpp))


## Fills a convex polygon (cell local) with a colour.
func _fill(objData: CityCellData, pckPoly: PackedVector2Array, colFill: Color) -> void:
	var pckPx: PackedVector2Array = PackedVector2Array()
	var rctBox: Rect2 = Rect2()
	for intI: int in range(pckPoly.size()):
		var vc2P: Vector2 = _pixel(objData, pckPoly[intI])
		pckPx.append(vc2P)
		rctBox = Rect2(vc2P, Vector2.ZERO) if intI == 0 else rctBox.expand(vc2P)
	var intX0: int = maxi(floori(rctBox.position.x), 0)
	var intX1: int = mini(ceili(rctBox.end.x), intSize - 1)
	var intY0: int = maxi(floori(rctBox.position.y), 0)
	var intY1: int = mini(ceili(rctBox.end.y), intSize - 1)
	if intX0 > intX1 or intY0 > intY1:
		return
	if intX1 - intX0 <= 1 and intY1 - intY0 <= 1:
		imgOut.set_pixel(intX0, intY0, colFill)
		return
	for intY: int in range(intY0, intY1 + 1):
		for intX: int in range(intX0, intX1 + 1):
			if CityGeom.contains_convex(pckPx, Vector2(float(intX) + 0.5, float(intY) + 0.5)):
				imgOut.set_pixel(intX, intY, colFill)


## A thick line between two pixel positions.
func _line(vc2A: Vector2, vc2B: Vector2, fltWidthPx: float, colLine: Color) -> void:
	var fltLen: float = vc2A.distance_to(vc2B)
	var intSteps: int = maxi(1, ceili(fltLen))
	var intR: int = maxi(0, floori(fltWidthPx * 0.5))
	for intS: int in range(intSteps + 1):
		var vc2P: Vector2 = vc2A.lerp(vc2B, float(intS) / float(intSteps))
		for intDy: int in range(-intR, intR + 1):
			for intDx: int in range(-intR, intR + 1):
				var intX: int = floori(vc2P.x) + intDx
				var intY: int = floori(vc2P.y) + intDy
				if intX >= 0 and intY >= 0 and intX < intSize and intY < intSize:
					imgOut.set_pixel(intX, intY, colLine)


func _draw_blocks(objData: CityCellData, bolLots: bool) -> void:
	for objBlock: CityCellData.Block in objData.arrBlocks:
		_fill(objData, objBlock.pckPolygon, objData.colTint)
		if not bolLots:
			continue
		for objLot: CityCellData.Lot in objBlock.arrLots:
			var colLot: Color = CityBlockout.COL_LOTS.get(objLot.intType, objData.colTint)
			colLot.a = 1.0
			colLot = colLot.lightened(clampf(objLot.fltHeight / 250.0, 0.0, 0.7))
			if bolPeoples and objLot.fltHeight > 0.0:
				dicPeoples[objLot.intPeople] = dicPeoples.get(objLot.intPeople, 0) + 1
				var resPeople: CityPeople = CityGen.people(objLot.intPeople)
				colLot = Color(0.22, 0.22, 0.24) if resPeople == null else resPeople.colLight
			_fill(objData, objLot.pckPolygon, colLot)


## How many buildings each people has in the area.
func _print_peoples() -> void:
	var intAll: int = 0
	for intPeople: int in dicPeoples:
		intAll += dicPeoples[intPeople]
	for intPeople: int in range(CityPeople.STR_NAMES.size()):
		var intTheirs: int = dicPeoples.get(intPeople, 0)
		print("[CityMap] %s: %d of %d buildings (%.1f%%)" % [CityPeople.STR_NAMES[intPeople], intTheirs, intAll, 100.0 * float(intTheirs) / maxf(float(intAll), 1.0)])


func _draw_roads(objData: CityCellData) -> void:
	for objRoad: CityCellData.Road in objData.arrRoads:
		_line(_pixel(objData, objRoad.vc2A), _pixel(objData, objRoad.vc2B), maxf(objRoad.fltWidth / fltMpp, 1.0), COL_ROADS[objRoad.intClass])
	for objJunction: CityCellData.Junction in objData.arrJunctions:
		var vc2P: Vector2 = _pixel(objData, objJunction.vc2Position)
		if objJunction.intType == CityCellData.JunctionType.ROUNDABOUT:
			var fltR: float = maxf(objJunction.fltRadius / fltMpp, 2.0)
			for intK: int in range(24):
				var fltA: float = TAU * float(intK) / 24.0
				var fltB: float = TAU * float(intK + 1) / 24.0
				_line(vc2P + Vector2(cos(fltA), sin(fltA)) * fltR, vc2P + Vector2(cos(fltB), sin(fltB)) * fltR, 1.0, Color.WHITE)
		elif objJunction.intType == CityCellData.JunctionType.LIGHTS:
			_line(vc2P, vc2P, maxf(6.0 / fltMpp, 2.0), Color(1.0, 0.8, 0.2))


## M3: piers (pale grey), village lanes (as streets) and the village and farm buildings
## (warm dots).
func _draw_m3(objData: CityCellData) -> void:
	for objPier: CityCellData.Pier in objData.arrPiers:
		_fill(objData, objPier.pckPolygon, Color(0.7, 0.7, 0.68) if objPier.intKind != CityCellData.PierKind.FERRY else Color(0.2, 0.85, 1.0))
	for objWay: CityShoreWays.WayOut in objData.arrWaysOut:
		_fill(objData, objWay.pckPolygon, Color(0.9, 0.8, 0.5) if objWay.intKind == CityShoreWays.Kind.BEACH else Color(0.7, 0.7, 0.68))
	for objRoad: CityCellData.Road in objData.arrVillageRoads:
		_line(_pixel(objData, objRoad.vc2A), _pixel(objData, objRoad.vc2B), maxf(objRoad.fltWidth / fltMpp, 1.0), COL_ROADS[CityCellData.RoadClass.STREET])
	for objB: CityCellData.RuralBuilding in objData.arrRural:
		var vc2P: Vector2 = _pixel(objData, objB.vc2Position)
		_line(vc2P, vc2P, maxf(8.0 / fltMpp, 1.0), Color(0.95, 0.75, 0.45))


## The big loops (CityHighways): main loops bright green, downtown routes cyan, interchange
## links orange, ramps white dots, crossings under the deck yellow dots. Giant walls are dark red
## where they stand, their gates yellow dots (the extra-wide ones for highways magenta), and the side roads round their corners orange.
func _draw_highways(objData: CityCellData) -> void:
	var fltWidth: float = maxf(45.0 / fltMpp, 2.0)
	for arrNear: Array in objData.arrRoutes:
		var objRoute: CityHighways.Route = arrNear[0]
		if dicDrawn.has(objRoute.strKey):
			continue
		dicDrawn[objRoute.strKey] = true
		var vc2Shift: Vector2 = arrNear[1]
		var colLine: Color = Color(0.45, 1.0, 0.1) if objRoute.intLevel == CityHighways.Level.MAIN else Color(0.2, 0.9, 1.0)
		if objRoute.bolWall:
			colLine = Color(0.75, 0.1, 0.1)
		for intK: int in range(objRoute.pckC.size() - 1):
			if not objRoute.stands(intK) or not objRoute.stands(intK + 1):
				continue
			_line(_pixel(objData, objRoute.pckC[intK] + vc2Shift), _pixel(objData, objRoute.pckC[intK + 1] + vc2Shift), fltWidth, colLine)
		for fltX: float in objRoute.pckCross:
			var vc2P: Vector2 = _pixel(objData, objRoute.point_at(fltX) + vc2Shift)
			var bolRamp: bool = objRoute.pckRamps.has(fltX)
			_line(vc2P, vc2P, maxf(120.0 / fltMpp, 4.0) if bolRamp else maxf(30.0 / fltMpp, 1.0), Color.WHITE if bolRamp else Color(1.0, 0.8, 0.2))
		for objPass: CityHighways.Pass in objRoute.arrPasses:
			_line(_pixel(objData, objRoute.point_at(objPass.fltFrom) + vc2Shift), _pixel(objData, objRoute.point_at(objPass.fltTo) + vc2Shift), fltWidth, Color(1.0, 0.2, 1.0))
	for arrNear: Array in objData.arrInterchanges:
		var objX: CityHighways.Interchange = arrNear[0]
		if dicDrawn.has(objX.strKey):
			continue
		dicDrawn[objX.strKey] = true
		if not objX.bolStands:
			continue
		for objLink: CityHighways.Link in objX.arrLinks:
			for intK: int in range(objLink.pckC.size() - 1):
				_line(_pixel(objData, objLink.pckC[intK] + (arrNear[1] as Vector2)), _pixel(objData, objLink.pckC[intK + 1] + (arrNear[1] as Vector2)),
					maxf(objLink.fltWidth / fltMpp, 1.0), Color(1.0, 0.55, 0.1))


## The subway (CitySubway): each loop's path in its own colour, stations as white squares with
## a ring (interchanges, on two loops, bigger), and the entrances as small dots.
func _draw_subway(objLayout: CityLayout) -> void:
	var objSub: CitySubway = objLayout.objSubway
	if objSub == null or not objSub.enabled():
		return
	var fltS: float = objSub.fltSpacing * float(CitySubway.INT_LOOP_SQUARES)
	var intX0: int = floori(fltAreaX / fltS) - 1
	var intX1: int = floori((fltAreaX + fltAreaSize) / fltS) + 1
	var intZ0: int = floori(fltAreaZ / fltS) - 1
	var intZ1: int = floori((fltAreaZ + fltAreaSize) / fltS) + 1
	var arrStations: Array[CitySubway.Station] = []
	for intZ: int in range(intZ0, intZ1 + 1):
		for intX: int in range(intX0, intX1 + 1):
			var objLoop: CitySubway.Loop = objSub.loop(Vector2i(intX, intZ))
			if objLoop == null:
				continue
			var colLoop: Color = objLoop.colour()
			var fltWidth: float = maxf(14.0 / fltMpp, 2.0)
			for intI: int in range(objLoop.count()):
				var vc2A: Vector2 = Vector2((objLoop.point_x(intI) - fltAreaX) / fltMpp, (objLoop.point_z(intI) - fltAreaZ) / fltMpp)
				var vc2B: Vector2 = Vector2((objLoop.point_x(intI + 1) - fltAreaX) / fltMpp, (objLoop.point_z(intI + 1) - fltAreaZ) / fltMpp)
				_line(vc2A, vc2B, fltWidth, colLoop)
			for objStation: CitySubway.Station in objLoop.arrStations:
				if not arrStations.has(objStation):
					arrStations.append(objStation)
	for objStation: CitySubway.Station in arrStations:
		var vc2P: Vector2 = Vector2((objStation.fltX - fltAreaX) / fltMpp, (objStation.fltZ - fltAreaZ) / fltMpp)
		var intLoops: int = objSub.loops_at(objStation).size()
		_line(vc2P, vc2P, maxf((260.0 if intLoops > 1 else 160.0) / fltMpp, 6.0), Color.WHITE)
		_line(vc2P, vc2P, maxf((140.0 if intLoops > 1 else 80.0) / fltMpp, 3.0), Color(0.05, 0.05, 0.1))
		for objE: CitySubway.Entrance in objStation.arrEntrances:
			var vc2E: Vector2 = Vector2((objE.fltX - fltAreaX) / fltMpp, (objE.fltZ - fltAreaZ) / fltMpp)
			_line(vc2E, vc2E, maxf(24.0 / fltMpp, 2.0), Color(1.0, 0.95, 0.4))


func _draw_border(objData: CityCellData) -> void:
	var intCount: int = objData.pckPolygon.size()
	for intI: int in range(intCount):
		_line(_pixel(objData, objData.pckPolygon[intI]), _pixel(objData, objData.pckPolygon[(intI + 1) % intCount]), 1.0, COL_BORDER)


## Text in the pixel font, centred on the cell's site, on a dark box.
func _draw_text(objData: CityCellData, strText: String) -> void:
	var intScale: int = 2 if intSize >= 1024 else 1
	var intW: int = strText.length() * 4 * intScale
	var vc2Centre: Vector2 = _pixel(objData, objData.vc2Site)
	@warning_ignore("integer_division")
	var intLeft: int = floori(vc2Centre.x) - intW / 2
	var intTop: int = floori(vc2Centre.y) - 3 * intScale
	var rctBack: Rect2i = Rect2i(intLeft - intScale, intTop - intScale, intW + intScale, 7 * intScale).intersection(Rect2i(0, 0, intSize, intSize))
	if rctBack.size.x <= 0 or rctBack.size.y <= 0:
		return
	imgOut.fill_rect(rctBack, Color(0.0, 0.0, 0.0))
	for intC: int in range(strText.length()):
		var strBits: String = DIC_FONT.get(strText[intC], "")
		for intBit: int in range(strBits.length()):
			if strBits[intBit] != "1":
				continue
			var intX: int = intLeft + (intC * 4 + intBit % 3) * intScale
			@warning_ignore("integer_division")
			var intY: int = intTop + (intBit / 3) * intScale
			var rctDot: Rect2i = Rect2i(intX, intY, intScale, intScale).intersection(Rect2i(0, 0, intSize, intSize))
			if rctDot.size.x > 0 and rctDot.size.y > 0:
				imgOut.fill_rect(rctDot, COL_BORDER)
