extends SceneTree
## Counts how the villages in an area are joined by road (CityCountryRoads), without opening the game:
##
##   godot --headless --path . -s bubble_city/tools/check_country_roads.gd -- --seed=1 --preset=5 --area=0,-9000,16000
##
## --walls: with giant walls too. --no-highways: without the highways.
## --area is the middle (world x, z) and the size, metres. Prints each group of villages that hang together with the
## service stations, wall gates and city edges it reaches, the villages that reach none, roads that found no way,
## and how long it all took.


func _init() -> void:
	var intSeed: int = 1
	var intPreset: int = 5
	var pckArea: PackedFloat64Array = PackedFloat64Array([0.0, -9000.0, 16000.0])
	var bolWalls: bool = false
	var bolHighways: bool = true
	for strArg: String in OS.get_cmdline_user_args():
		var strValue: String = strArg.get_slice("=", 1)
		if strArg.begins_with("--seed="):
			intSeed = strValue.to_int()
		elif strArg.begins_with("--preset="):
			intPreset = strValue.to_int()
		elif strArg.begins_with("--area="):
			pckArea = strValue.split_floats(",")
		elif strArg == "--walls":
			bolWalls = true
		elif strArg == "--no-highways":
			bolHighways = false
	StartUp.run()
	CityOptions.intCitySeed = intSeed
	CityOptions.intRegionPreset = intPreset
	var resSettings: CitySettings = LandSurvey.settings_now(null)
	resSettings.intMasterSeed = intSeed
	resSettings.bolWalls = bolWalls
	resSettings.bolHighways = bolHighways
	resSettings.bolOldWalls = false
	var objLayout: CityLayout = CityLayout.new(resSettings)
	CityGen.objLayout = objLayout
	CityGen.setup_terrain(objLayout, resSettings.intMasterSeed)
	var objRoads: CityCountryRoads = objLayout.objCountry.objRoads
	var fltHalf: float = pckArea[2] * 0.5
	var intT: int = Time.get_ticks_msec()
	var arrVillages: Array[CityCountryRoads.Stop] = objRoads.villages_in(pckArea[0] - fltHalf, pckArea[1] - fltHalf, pckArea[0] + fltHalf, pckArea[1] + fltHalf)
	var arrWays: Array[CityCountryRoads.Way] = objRoads.ways_in(pckArea[0] - fltHalf, pckArea[1] - fltHalf, pckArea[0] + fltHalf, pckArea[1] + fltHalf, 0.0)
	print("villages %d, roads %d, %d ms" % [arrVillages.size(), arrWays.size(), Time.get_ticks_msec() - intT])
	var intNone: int = 0
	for strKey: String in objRoads.dicWays:
		if objRoads.dicWays[strKey] == null:
			intNone += 1
			print("  no way: ", strKey)
	# Which hang together.
	var dicGroup: Dictionary[String, String] = {}
	for objVillage: CityCountryRoads.Stop in arrVillages:
		dicGroup[objVillage.strKey] = objVillage.strKey
	for objWay: CityCountryRoads.Way in arrWays:
		if objWay.objA.intKind == CityCountryRoads.Kind.VILLAGE and objWay.objB.intKind == CityCountryRoads.Kind.VILLAGE \
				and dicGroup.has(objWay.objA.strKey) and dicGroup.has(objWay.objB.strKey):
			var strFrom: String = dicGroup[objWay.objB.strKey]
			for strKey: String in dicGroup:
				if dicGroup[strKey] == strFrom:
					dicGroup[strKey] = dicGroup[objWay.objA.strKey]
	var dicReach: Dictionary[String, PackedInt32Array] = {}
	for strKey: String in dicGroup:
		if not dicReach.has(dicGroup[strKey]):
			dicReach[dicGroup[strKey]] = PackedInt32Array([0, 0, 0, 0])
		dicReach[dicGroup[strKey]][0] += 1
	for objWay: CityCountryRoads.Way in arrWays:
		for arrPair: Array in [[objWay.objA, objWay.objB], [objWay.objB, objWay.objA]]:
			var objVillage: CityCountryRoads.Stop = arrPair[0]
			var objPort: CityCountryRoads.Stop = arrPair[1]
			if dicGroup.has(objVillage.strKey) and objPort.intKind != CityCountryRoads.Kind.VILLAGE:
				dicReach[dicGroup[objVillage.strKey]][objPort.intKind] += 1
	var intCut: int = 0
	var intNoStation: int = 0
	for strKey: String in dicReach:
		var pckReach: PackedInt32Array = dicReach[strKey]
		print("  group of %d: %d stations, %d gates, %d city edges" % [pckReach[0], pckReach[1], pckReach[2], pckReach[3]])
		if pckReach[1] == 0:
			intNoStation += pckReach[0]
		if pckReach[1] + pckReach[2] + pckReach[3] == 0:
			intCut += pckReach[0]
			for objVillage: CityCountryRoads.Stop in arrVillages:
				if dicGroup[objVillage.strKey] == strKey:
					print("    %s at %d, %d" % [objVillage.strKey, int(objVillage.fltX), int(objVillage.fltZ)])
	print("villages that reach no service station: %d; nothing at all: %d; roads with no way: %d" % [intNoStation, intCut, intNone])
	intT = Time.get_ticks_msec()
	var arrTracks: Array[CityCountryRoads.Way] = objRoads.tracks_in(pckArea[0] - fltHalf, pckArea[1] - fltHalf, pckArea[0] + fltHalf, pckArea[1] + fltHalf, 0.0)
	var intFarms: int = 0
	var intJoined: int = 0
	for vc2iSquare: Vector2i in objRoads.dicFarms:
		var varFarm: Variant = objRoads.dicFarms[vc2iSquare][0]
		if varFarm != null and absf((varFarm as Vector3).x - pckArea[0]) < fltHalf and absf((varFarm as Vector3).y - pckArea[1]) < fltHalf:
			intFarms += 1
			intJoined += 1 if objRoads.dicTracks.get(vc2iSquare) != null else 0
	print("farm tracks %d (%d of %d farms), %d ms" % [arrTracks.size(), intJoined, intFarms, Time.get_ticks_msec() - intT])
	quit()
