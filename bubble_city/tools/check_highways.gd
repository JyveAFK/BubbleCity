extends SceneTree
## Drives a car's shape along the highways of a seed and reports anything in its way or any
## step, gap or steep bit under it. It builds the real cells round a few places and tests
## against their real triangles (what is drawn, lamps and signals too), not the plan:
## - every lane of every link of the interchanges nearest --at (from one highway to the next),
## - the on and off ramps nearest --at, from the highway to the street and back,
## - with --routes, the whole decks of the routes nearest --at from interchange to interchange,
## - with --country, so many of the roads between villages (both lanes) and of the farm tracks nearest --at,
## - the roads under the deck, the frontage roads, and every street that ends at one.
##
## With giant walls too (--walls; --no-highways leaves the highways out): the extra-wide gates nearest
## --at (along every lane of the highway, and the walls' side roads under it), the side roads round
## the walls' corners, the gates (through the wall, and from the passage up the ramp and along the
## top both ways), the halls in the corners' towers, and the streets by all of them.
## --old-walls: a walled city as before highways and walls were set apart, with the downtown
## highways that end at a wall.
##
## godot --headless --path . -s bubble_city/tools/check_highways.gd -- --seed=55305 --preset=2 --at=0,0
##   [--country=0] [--interchanges=1] [--ramps=1] [--routes=0] [--left] [--walls] [--no-highways] [--old-walls] [--sea] [--gates=2] [--ends=1] [--passes=2]
##   [--hills=80,700,0.2] (hill height and size, metres, and the steepest road, instead of the preset's)
## Prints each failure with its world position, and a count; the exit code is 1 if any failed.

const FLT_STEP: float = 2.0
## The car: width, length, how high its floor is over the road, its height above that.
const VC3_CAR: Vector3 = Vector3(2.0, 1.4, 4.2)
const FLT_FLOOR: float = 0.32
const VC3_BIKE: Vector3 = Vector3(1.6, 1.6, 2.6)
## The most the road's slope may change between two steps (a kerb is 0.15), the most it may
## fall or climb in one, and the highways' and ramps' steepest over 20 m, as a share (streets
## follow the hills, whatever they are; in the mountains it is the settings' grade and a bit).
const FLT_BUMP: float = 0.13
const FLT_JUMP: float = 0.4
const FLT_STEEP: float = 0.09
## The same for the ramps up the walls.
const FLT_STEEP_WALL: float = 0.21
## Along the top of a wall, and the kerb up to its ramp's doorway.
const FLT_STEEP_TOP: float = 0.15
const FLT_BUMP_WALL: float = 0.36

var objLayout: CityLayout
var objHighways: CityHighways
var objWalls: CityHighways
var vc2iBase: Vector2i
var dicCells: Dictionary[Vector2i, CityCellData] = {}
var dicRing: Dictionary[Vector2i, bool] = {}
var objSpace: PhysicsDirectSpaceState3D
var intDrives: int = 0
var intFailed: int = 0
var intShown: int = 0
var dicKinds: Dictionary[String, Vector2i] = {}


func _initialize() -> void:
	_run()


func _run() -> void:
	var resSettings: CitySettings = (load("res://bubble_city/city/city_settings.tres") as CitySettings).duplicate(true) as CitySettings
	var fltX: float = 0.0
	var fltZ: float = 0.0
	var intInterchanges: int = 1
	var intRamps: int = 1
	var intRoutes: int = 0
	var intGates: int = 2
	var intCountry: int = 0
	var intEnds: int = 1
	var intPasses: int = 2
	for strArg: String in OS.get_cmdline_user_args():
		if strArg.begins_with("--seed="):
			resSettings.intMasterSeed = strArg.trim_prefix("--seed=").to_int()
		elif strArg.begins_with("--preset="):
			resSettings.resRegionPreset = OwnMaps.preset(maxi(strArg.trim_prefix("--preset=").to_int(), 1))
		elif strArg.begins_with("--at="):
			var arrV: PackedStringArray = strArg.trim_prefix("--at=").split(",")
			fltX = arrV[0].to_float()
			fltZ = arrV[1].to_float()
		elif strArg.begins_with("--interchanges="):
			intInterchanges = strArg.trim_prefix("--interchanges=").to_int()
		elif strArg.begins_with("--ramps="):
			intRamps = strArg.trim_prefix("--ramps=").to_int()
		elif strArg.begins_with("--routes="):
			intRoutes = strArg.trim_prefix("--routes=").to_int()
		elif strArg.begins_with("--country="):
			intCountry = strArg.trim_prefix("--country=").to_int()
		elif strArg.begins_with("--gates="):
			intGates = strArg.trim_prefix("--gates=").to_int()
		elif strArg.begins_with("--ends="):
			intEnds = strArg.trim_prefix("--ends=").to_int()
		elif strArg == "--walls":
			resSettings.bolWalls = true
		elif strArg == "--no-highways":
			resSettings.bolHighways = false
		elif strArg == "--old-walls":
			resSettings.bolHighways = false
			resSettings.bolWalls = true
			resSettings.bolOldWalls = true
		elif strArg.begins_with("--passes="):
			intPasses = strArg.trim_prefix("--passes=").to_int()
		elif strArg == "--sea":
			resSettings.bolSeaWall = true
		elif strArg == "--left":
			resSettings.bolDriveOnLeft = true
		elif strArg.begins_with("--hills="):
			var arrHills: PackedStringArray = strArg.trim_prefix("--hills=").split(",")
			resSettings.dicRegionOverrides.merge({"fltHillHeight": arrHills[0].to_float(), "fltHillSize": arrHills[1].to_float(),
				"fltRoadGradeMax": arrHills[2].to_float()}, true)
	objLayout = CityLayout.new(resSettings)
	CityGen.objLayout = objLayout
	CityGen.setup_terrain(objLayout, resSettings.intMasterSeed)
	objHighways = objLayout.objHighways
	objWalls = objLayout.objWalls
	vc2iBase = objLayout.cell_at(fltX, fltZ)
	var vc2At: Vector2 = Vector2(fltX, fltZ) - Vector2(vc2iBase) * objLayout.fltCell
	# Every route round about, and the interchanges at their ends.
	var dicRoutes: Dictionary[String, CityHighways.Route] = {}
	var dicCross: Dictionary[String, CityHighways.Interchange] = {}
	for intDz: int in range(-16, 17):
		for intDx: int in range(-16, 17):
			var vc2iC: Vector2i = vc2iBase + Vector2i(intDx, intDz)
			for vc2iN: Vector2i in objLayout.voronoi(vc2iC)[1]:
				for objLoops: CityHighways in [objHighways, objWalls]:
					var objRoute: CityHighways.Route = objLoops.route_of(vc2iC, vc2iN) if objLoops.enabled() else null
					if objRoute == null or dicRoutes.has(objRoute.strKey):
						continue
					dicRoutes[objRoute.strKey] = objRoute
					for arrIds: Array[Vector2i] in [objRoute.arrStart, objRoute.arrEnd]:
						var objX: CityHighways.Interchange = objLoops.interchange_at(arrIds)
						if objX != null:
							dicCross[objX.strKey] = objX
	var arrX: Array = dicCross.values()
	arrX.sort_custom(func(objA: CityHighways.Interchange, objB: CityHighways.Interchange) -> bool:
		return (objA.vc2At + _shift(objA.vc2iFrame)).distance_to(vc2At) < (objB.vc2At + _shift(objB.vc2iFrame)).distance_to(vc2At))
	# Every set of ramps: [Route, which one].
	var arrRamps: Array = []
	for objRoute: CityHighways.Route in dicRoutes.values():
		for intI: int in range(objRoute.pckRamps.size()):
			arrRamps.append([objRoute, intI])
	arrRamps.sort_custom(func(arrA: Array, arrB: Array) -> bool:
		return _ramp_spot(arrA[0], arrA[1]).distance_to(vc2At) < _ramp_spot(arrB[0], arrB[1]).distance_to(vc2At))
	# The drives: [kind, path (x, z), starting height (NAN: the ground)].
	var arrDrives: Array = []
	if objWalls.enabled():
		_wall_drives(dicRoutes.values(), vc2At, intGates, intEnds, arrDrives)
		_pass_drives(dicRoutes.values(), vc2At, intPasses, arrDrives)
	var arrCorners: Array = arrX.filter(func(objX: CityHighways.Interchange) -> bool: return objX.bolWall and objX.bolStands)
	arrX = arrX.filter(func(objX: CityHighways.Interchange) -> bool: return not objX.bolWall)
	for objX: CityHighways.Interchange in arrCorners.slice(0, intInterchanges) + arrX.slice(0, intInterchanges):
		if objX.bolWall:
			print("[Check] Corner at %s" % _name(objX.vc2At + _shift(objX.vc2iFrame)))
			for objLink: CityHighways.Link in objX.arrLinks:
				for fltSide: float in [2.7, -2.7]:
					var pckPath: PackedVector2Array = PackedVector2Array()
					for intK: int in range(objLink.pckC.size()):
						pckPath.append(objLink.pckC[intK] + objLink.pckN[intK] * fltSide + _shift(objX.vc2iFrame))
					arrDrives.append(["street round a wall's corner", pckPath, NAN])
			_hall_drives(objX, arrDrives)
			continue
		print("[Check] Interchange at %s" % _name(objX.vc2At + _shift(objX.vc2iFrame)))
		for objLink: CityHighways.Link in objX.arrLinks:
			for fltLane: float in ([6.1, 10.1] if objLink.bolInner else [14.1]):
				_link_drive(objX, objLink, fltLane, arrDrives)
	for arrRamp: Array in arrRamps.slice(0, intRamps):
		print("[Check] Ramps at %s" % _name(_ramp_spot(arrRamp[0], arrRamp[1])))
		_ramp_drives(arrRamp[0], arrRamp[1], arrDrives)
	var arrWhole: Array = dicRoutes.values().filter(func(objRoute: CityHighways.Route) -> bool: return not objRoute.bolWall and objRoute.fltTerm0 < 0.0)
	arrWhole.sort_custom(func(objA: CityHighways.Route, objB: CityHighways.Route) -> bool:
		return _route_gap(objA, vc2At) < _route_gap(objB, vc2At))
	for objRoute: CityHighways.Route in arrWhole.slice(0, intRoutes):
		print("[Check] Route from %s to %s" % [_name(objRoute.point_at(0.0) + _shift(objRoute.vc2iFrame)), _name(objRoute.point_at(objRoute.fltLength) + _shift(objRoute.vc2iFrame))])
		for fltSide: float in [6.1, 14.1, -6.1, -14.1]:
			var pckPath: PackedVector2Array = PackedVector2Array()
			for intK: int in range(1, objRoute.pckC.size() - 1):
				pckPath.append(objRoute.pckC[intK] + CityHighways.right_of(objRoute.pckT[intK]) * fltSide + _shift(objRoute.vc2iFrame))
			arrDrives.append(["highway end to end", pckPath, objRoute.pckTopR[1] if fltSide > 0.0 else objRoute.pckTopL[1]])
	if intCountry > 0:
		_country_drives(fltX, fltZ, intCountry, arrDrives)
	# Build every cell the drives pass through, and those round them.
	var intAt: int = Time.get_ticks_msec()
	for arrDrive: Array in arrDrives:
		var pckPath: PackedVector2Array = arrDrive[1]
		for intK: int in range(0, pckPath.size(), 10):
			_need(pckPath[intK])
	for vc2iC: Vector2i in dicCells.keys():
		dicCells[vc2iC] = objLayout.make_cell(vc2iC)
	# One more ring to stand on: streets are only driven in the cells themselves.
	var arrInner: Array = dicCells.keys()
	for vc2iC: Vector2i in arrInner:
		for vc2iN: Vector2i in dicCells[vc2iC].arrNeighbours:
			if not arrInner.has(vc2iN):
				dicRing[vc2iN] = true
	for vc2iC: Vector2i in arrInner:
		_build(dicCells[vc2iC])
	for vc2iC: Vector2i in dicRing:
		_build(objLayout.make_cell(vc2iC))
	print("[Check] %d districts built in %.1f s" % [dicCells.size() + dicRing.size(), float(Time.get_ticks_msec() - intAt) / 1000.0])
	_street_drives(arrDrives)
	await physics_frame
	await physics_frame
	objSpace = root.world_3d.direct_space_state
	for arrDrive: Array in arrDrives:
		_drive(arrDrive[0], arrDrive[1], arrDrive[2])
	for strKind: String in dicKinds:
		print("[Check] %-28s %d driven, %d blocked" % [strKind, dicKinds[strKind].x, dicKinds[strKind].y])
	print("[Check] %d of %d drives clear" % [intDrives - intFailed, intDrives])
	quit(1 if intFailed > 0 else 0)


func _shift(vc2iFrame: Vector2i) -> Vector2:
	return Vector2(vc2iFrame - vc2iBase) * objLayout.fltCell


func _name(vc2P: Vector2) -> String:
	return "x %.0f z %.0f" % [float(vc2iBase.x) * objLayout.fltCell + vc2P.x, float(vc2iBase.y) * objLayout.fltCell + vc2P.y]


func _need(vc2P: Vector2) -> void:
	var vc2iC: Vector2i = objLayout.cell_at(float(vc2iBase.x) * objLayout.fltCell + vc2P.x, float(vc2iBase.y) * objLayout.fltCell + vc2P.y)
	if not dicCells.has(vc2iC):
		dicCells[vc2iC] = null
		# And its neighbours that come close to the spot.
		for intK: int in range(8):
			var vc2Q: Vector2 = vc2P + Vector2.from_angle(TAU * float(intK) / 8.0) * 45.0
			var vc2iN: Vector2i = objLayout.cell_at(float(vc2iBase.x) * objLayout.fltCell + vc2Q.x, float(vc2iBase.y) * objLayout.fltCell + vc2Q.y)
			if not dicCells.has(vc2iN):
				dicCells[vc2iN] = null


func _build(objData: CityCellData) -> void:
	var vc2iC: Vector2i = objData.vc2iCell
	var dicOut: Dictionary = CityBlockout.build(objData)
	var nodBody: StaticBody3D = StaticBody3D.new()
	nodBody.position = Vector3(_shift(vc2iC).x, 0.0, _shift(vc2iC).y)
	for strSurface: String in ["collision", "highway", "street"]:
		if not dicOut.has(strSurface):
			continue
		var pckFaces: PackedVector3Array = dicOut[strSurface] if strSurface == "collision" else dicOut[strSurface][Mesh.ARRAY_VERTEX]
		var objShape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
		objShape.backface_collision = true
		objShape.set_faces(pckFaces)
		var nodShape: CollisionShape3D = CollisionShape3D.new()
		nodShape.shape = objShape
		nodBody.add_child(nodShape)
	root.add_child(nodBody)


# ---------------------------------------------------------------- the drives

## A point of a route's carriageway: fltLane from the middle on the side traffic leaving
## (bolOut) or arriving at the interchange keeps to, fltD out from the gate.
func _arm(objX: CityHighways.Interchange, intArm: int, bolOut: bool, fltLane: float, fltD: float) -> Array:
	var objRoute: CityHighways.Route = objX.arrRoutes[intArm]
	var bolStart: bool = objX.arrAtStart[intArm]
	var fltS: float = CityHighways.FLT_GATE + fltD if bolStart else objRoute.fltLength - CityHighways.FLT_GATE - fltD
	var bolWay: bool = bolOut == bolStart
	var fltSide: float = fltLane * objHighways.keep_side() * (1.0 if bolWay else -1.0)
	var intK: int = clampi(roundi((fltS - objRoute.pckS[0]) / (objRoute.pckS[1] - objRoute.pckS[0])), 0, objRoute.pckS.size() - 1)
	return [objRoute.point_at(fltS) + objRoute.right_at(fltS) * fltSide + _shift(objRoute.vc2iFrame), objRoute.pckTopR[intK] if fltSide > 0.0 else objRoute.pckTopL[intK]]


func _link_drive(objX: CityHighways.Interchange, objLink: CityHighways.Link, fltLane: float, arrDrives: Array) -> void:
	var pckPath: PackedVector2Array = PackedVector2Array()
	for intD: int in range(30, 0, -1):
		pckPath.append(_arm(objX, objLink.intFrom, false, fltLane, float(intD) * 10.0)[0])
	for intK: int in range(objLink.pckC.size()):
		var fltSide: float = fltLane - objLink.fltOffset + (0.0 if objLink.bolInner else CityHighwayMesh.lane_drift(objLink, intK))
		pckPath.append(objLink.pckC[intK] + objLink.pckN[intK] * fltSide + _shift(objX.vc2iFrame))
	for intD: int in range(1, 31):
		pckPath.append(_arm(objX, objLink.intTo, true, fltLane, float(intD) * 10.0)[0])
	arrDrives.append(["interchange " + ("inner link" if objLink.bolInner else "outer link"), pckPath, _arm(objX, objLink.intFrom, false, fltLane, 300.0)[1]])


## Through the nearest gates, and off the nearest highways that end at a wall: down each
## carriageway, over the cross street, along the avenue and through the gate, and back.
func _wall_drives(arrRoutes: Array, vc2At: Vector2, intGates: int, intEnds: int, arrDrives: Array) -> void:
	var arrGates: Array = []
	var arrEnds: Array = []
	for objRoute: CityHighways.Route in arrRoutes:
		if objRoute.bolWall:
			for fltGate: float in objRoute.pckCross:
				arrGates.append([objRoute, fltGate, objRoute.point_at(fltGate) + _shift(objRoute.vc2iFrame)])
			continue
		for bolStart: bool in ([true, false] if objRoute.fltTerm0 >= 0.0 else []):
			arrEnds.append([objRoute, bolStart, objRoute.point_at(objRoute.fltTerm0 if bolStart else objRoute.fltTerm1) + _shift(objRoute.vc2iFrame)])
	for arrList: Array in [arrGates, arrEnds]:
		arrList.sort_custom(func(arrA: Array, arrB: Array) -> bool: return (arrA[2] as Vector2).distance_to(vc2At) < (arrB[2] as Vector2).distance_to(vc2At))
	for arrGate: Array in arrGates.slice(0, intGates):
		print("[Check] Gate at %s" % _name(arrGate[2]))
		var objRoute: CityHighways.Route = arrGate[0]
		var vc2N: Vector2 = objRoute.right_at(arrGate[1])
		for fltWay: float in [1.0, -1.0]:
			var vc2Side: Vector2 = CityHighways.right_of(vc2N) * 3.0 * fltWay
			var vc2Far: Vector2 = vc2N * (objRoute.frontage_at(arrGate[1]) * fltWay)
			arrDrives.append(["through a gate", PackedVector2Array([(arrGate[2] as Vector2) - vc2Far + vc2Side, (arrGate[2] as Vector2) + vc2Far + vc2Side]), NAN])
		_climb_drives(objRoute, arrGate[1], arrDrives)
	for arrEnd: Array in arrEnds.slice(0, intEnds):
		print("[Check] Highway's end at %s" % _name(arrEnd[2]))
		var objRoute: CityHighways.Route = arrEnd[0]
		var bolStart: bool = arrEnd[1]
		var fltDeck: float = objRoute.fltDeck0 if bolStart else objRoute.fltLength - objRoute.fltDeck1
		var bolAvenue: bool = objRoute.bolAvenue0 if bolStart else objRoute.bolAvenue1
		var fltTo: float = 0.0 if bolAvenue else (objRoute.fltTerm0 if bolStart else objRoute.fltLength - objRoute.fltTerm1)
		for fltSide: float in [1.0, -1.0]:
			for fltLane: float in [6.1, 10.1, 14.1]:
				var pckPath: PackedVector2Array = PackedVector2Array()
				var fltD: float = fltDeck + 320.0
				while fltD >= fltTo:
					var fltS: float = fltD if bolStart else objRoute.fltLength - fltD
					# In to the avenue's lanes before the deck ends, and to the gate's one after the cross street.
					var fltOff: float = lerpf(minf(fltLane, 10.5), fltLane, smoothstep(fltDeck + 5.0, fltDeck + 60.0, fltD))
					fltOff = lerpf(3.0, fltOff, smoothstep(45.0, 105.0, fltD))
					pckPath.append(objRoute.point_at(fltS) + objRoute.right_at(fltS) * (fltSide * fltOff) + _shift(objRoute.vc2iFrame))
					fltD -= 5.0
				var fltFar: float = fltDeck + 320.0 if bolStart else objRoute.fltLength - fltDeck - 320.0
				var intK: int = clampi(roundi((fltFar - objRoute.pckS[0]) / (objRoute.pckS[1] - objRoute.pckS[0])), 0, objRoute.pckS.size() - 1)
				arrDrives.append(["off a highway's end", pckPath, objRoute.pckTopR[intK] if fltSide > 0.0 else objRoute.pckTopL[intK]])
				var pckBack: PackedVector2Array = pckPath.duplicate()
				pckBack.reverse()
				arrDrives.append(["onto a highway's end", pckBack, NAN])


## Along every lane of the highways through the nearest extra-wide gates, and along the walls' side roads under them.
func _pass_drives(arrRoutes: Array, vc2At: Vector2, intPasses: int, arrDrives: Array) -> void:
	var arrPasses: Array = []
	var intGaps: int = 0
	for objRoute: CityHighways.Route in arrRoutes:
		intGaps += objRoute.pckRound.size()
		for objPass: CityHighways.Pass in objRoute.arrPasses:
			arrPasses.append([objRoute, objPass, objRoute.point_at((objPass.fltFrom + objPass.fltTo) * 0.5) + _shift(objRoute.vc2iFrame)])
	print("[Check] %d extra-wide gates round here, and %d wall ends beside highways" % [arrPasses.size(), intGaps])
	arrPasses.sort_custom(func(arrA: Array, arrB: Array) -> bool: return (arrA[2] as Vector2).distance_to(vc2At) < (arrB[2] as Vector2).distance_to(vc2At))
	for arrPass: Array in arrPasses.slice(0, intPasses):
		var objRoute: CityHighways.Route = arrPass[0]
		var objPass: CityHighways.Pass = arrPass[1]
		var objHighway: CityHighways.Route = objPass.objHighway
		var fltStep: float = objHighway.pckS[1] - objHighway.pckS[0]
		var intMid: int = roundi((objPass.fltAt - objHighway.pckS[0]) / fltStep)
		print("[Check] Extra-wide gate at %s: %.0f m wide, deck %.1f m up, open to %.1f, wall's top %.1f" % [_name(arrPass[2]), objPass.fltTo - objPass.fltFrom,
			objHighway.pckTopR[intMid] - objHighway.pckGround[intMid], objPass.fltTop, objRoute.pckTopR[clampi(roundi((objPass.fltFrom - objRoute.pckS[0]) / (objRoute.pckS[1] - objRoute.pckS[0])), 0, objRoute.pckS.size() - 1)]])
		var intReach: int = ceili(220.0 / fltStep)
		for fltSide: float in [6.1, 10.1, 14.1, 18.0, -6.1, -10.1, -14.1, -18.0]:
			var pckPath: PackedVector2Array = PackedVector2Array()
			for intK: int in range(intMid - intReach, intMid + intReach + 1):
				pckPath.append(objHighway.pckC[intK] + CityHighways.right_of(objHighway.pckT[intK]) * fltSide + _shift(objHighway.vc2iFrame))
			arrDrives.append(["highway through a wall", pckPath, objHighway.pckTopR[intMid - intReach] if fltSide > 0.0 else objHighway.pckTopL[intMid - intReach]])
		for fltSide: float in [1.0, -1.0]:
			for fltLane: float in [2.7, -2.7]:
				var pckPath: PackedVector2Array = PackedVector2Array()
				var fltS: float = objPass.fltFrom - 45.0
				while fltS < objPass.fltTo + 45.0:
					pckPath.append(objRoute.point_at(fltS) + objRoute.right_at(fltS) * (fltSide * objRoute.frontage_at(fltS) + fltLane) + _shift(objRoute.vc2iFrame))
					fltS += 5.0
				arrDrives.append(["street under a highway", pckPath, NAN])


## From the road outside a gate in by the doorway in its passage, up the ramp and along the top of the wall, both ways.
func _climb_drives(objRoute: CityHighways.Route, fltGate: float, arrDrives: Array) -> void:
	var vc2Shift: Vector2 = _shift(objRoute.vc2iFrame)
	var fltX: float = float(vc2iBase.x) * objLayout.fltCell
	var fltZ: float = float(vc2iBase.y) * objLayout.fltCell
	var objGate: CityWallGates.Gate = CityWallGates.make_gate(objWalls, objRoute, vc2Shift, fltGate, fltX, fltZ)
	var objClimb: CityWallGates.Climb = CityWallGates.climb_of(objGate, func(vc2P: Vector2) -> float: return CityGen.ground_height(fltX + vc2P.x, fltZ + vc2P.y))
	print("[Check] Its ramp: %.0f m up in %.1f turns, %.0f%% in the middle, whose guards: %s" % [objClimb.fltTop - objClimb.fltFloor, objClimb.fltEnd / TAU, objClimb.fltRise / 11.6 * 100.0, CityPeople.STR_GROUPS[objGate.intFaction]])
	for fltWay: float in [1.0, -1.0]:
		var pckPath: PackedVector2Array = PackedVector2Array()
		for intK: int in range(11):
			var fltT: float = float(intK) / 10.0
			var vc2From: Vector2 = objGate.inside(objGate.fltClimb * -3.0, fltWay * 26.0)
			var vc2Turn: Vector2 = objGate.inside(objGate.fltClimb * -1.0, 0.0)
			var vc2To: Vector2 = objGate.inside(objGate.fltClimb * 9.0, 0.0)
			pckPath.append(vc2From.lerp(vc2Turn, fltT).lerp(vc2Turn.lerp(vc2To, fltT), fltT))
		pckPath.append(objClimb.at(-0.02, 14.6))
		var fltAngle: float = 0.16
		while fltAngle < objClimb.fltEnd:
			pckPath.append(objClimb.at(fltAngle, lerpf(14.0, 11.6, clampf(fltAngle * 2.0, 0.0, 1.0))))
			fltAngle += 0.1
		# Out of the hole, then round to the wall's middle line and off.
		var fltU: float = (objClimb.at(objClimb.fltEnd, 11.6) - objClimb.vc2Mid).dot(objGate.vc2N)
		var fltHead: float = signf((objClimb.at(objClimb.fltEnd + 0.1, 11.6) - objClimb.at(objClimb.fltEnd, 11.6)).dot(objGate.vc2T))
		pckPath.append(objClimb.at(objClimb.fltEnd, 11.6))
		var fltAt: float = fltGate + objGate.fltClimb * CityWallGates.FLT_CLIMB_OFF
		if fltHead != fltWay:
			# The other way: past the hut, on the far side from the hole.
			for arrVia: Array in [[fltHead * 4.0, fltU * 0.92], [fltHead * 9.0, fltU * 0.7], [fltHead * 10.5, 0.0], [fltHead * 6.0, fltU * -0.6], [0.0, fltU * -0.75], [-fltHead * 8.0, fltU * -0.9], [-fltHead * 15.0, fltU * -0.82]]:
				pckPath.append(objGate.spot(objGate.fltClimb * CityWallGates.FLT_CLIMB_OFF + float(arrVia[0]), float(arrVia[1])))
			fltU *= -1.0
		else:
			pckPath.append(objGate.spot(objGate.fltClimb * CityWallGates.FLT_CLIMB_OFF + fltHead * 5.0, fltU * 0.88))
			pckPath.append(objGate.spot(objGate.fltClimb * CityWallGates.FLT_CLIMB_OFF + fltHead * 12.0, fltU * 0.7))
		for intD: int in range(6, 81):
			var fltS: float = fltAt + fltWay * float(intD) * 5.0
			if fltS < 0.0 or fltS > objRoute.fltLength:
				break
			pckPath.append(objRoute.point_at(fltS) + vc2Shift + objRoute.right_at(fltS) * (fltU * 0.9))
		arrDrives.append(["up onto a wall and along it", pckPath, NAN])


## From each wall's top through the hall at a corner to the next one's.
func _hall_drives(objX: CityHighways.Interchange, arrDrives: Array) -> void:
	for intFrom: int in range(objX.arrRoutes.size()):
		var intTo: int = (intFrom + 1) % objX.arrRoutes.size()
		var pckPath: PackedVector2Array = PackedVector2Array()
		for intK: int in range(-20, 21):
			var intArm: int = intFrom if intK < 0 else intTo
			var objRoute: CityHighways.Route = objX.arrRoutes[intArm]
			if objRoute == null or not (objRoute.bolTie0 if objX.arrAtStart[intArm] else objRoute.bolTie1):
				pckPath.clear()
				break
			var fltS: float = absf(float(intK)) * 8.0
			pckPath.append(objRoute.point_at(fltS if objX.arrAtStart[intArm] else objRoute.fltLength - fltS) + _shift(objRoute.vc2iFrame))
		if pckPath.is_empty():
			continue
		var fltX: float = float(vc2iBase.x) * objLayout.fltCell
		var fltZ: float = float(vc2iBase.y) * objLayout.fltCell
		arrDrives.append(["along the walls through a corner", pckPath, CityWallGates.walk_height(objWalls, fltX + pckPath[0].x, fltZ + pckPath[0].y)])


## How near a route's deck comes to a spot.
## The country roads nearest a spot, up both lanes, and the farm tracks nearest it, up the middle.
func _country_drives(fltX: float, fltZ: float, intCount: int, arrDrives: Array) -> void:
	var objRoads: CityCountryRoads = objLayout.objCountry.objRoads
	for bolTracks: bool in [false, true]:
		var arrWays: Array[CityCountryRoads.Way] = objRoads.tracks_in(fltX, fltZ, fltX, fltZ, 2500.0) if bolTracks else objRoads.ways_in(fltX, fltZ, fltX, fltZ, 2500.0)
		arrWays.sort_custom(func(objA: CityCountryRoads.Way, objB: CityCountryRoads.Way) -> bool: return objA.nearest(fltX, fltZ).z < objB.nearest(fltX, fltZ).z)
		for objWay: CityCountryRoads.Way in arrWays.slice(0, intCount):
			var vc2Base: Vector2 = Vector2(objWay.fltBaseX - float(vc2iBase.x) * objLayout.fltCell, objWay.fltBaseZ - float(vc2iBase.y) * objLayout.fltCell)
			print("[Check] %s from %s to %s" % ["Track" if bolTracks else "Country road", _name(objWay.pckLine[0] + vc2Base), _name(objWay.pckLine[objWay.pckLine.size() - 1] + vc2Base)])
			for fltSide: float in ([0.0] if bolTracks else [1.6, -1.6]):
				var pckPath: PackedVector2Array = PackedVector2Array()
				# Track: not into the farm's own yard.
				for intK: int in range(1 if bolTracks else 0, objWay.pckLine.size() - 1):
					var vc2D: Vector2 = (objWay.pckLine[intK + 1] - objWay.pckLine[intK]).normalized()
					pckPath.append(objWay.pckLine[intK] + vc2D.orthogonal() * fltSide + vc2Base)
				if pckPath.size() > 1:
					arrDrives.append(["farm track" if bolTracks else "country road", pckPath, NAN])


func _route_gap(objRoute: CityHighways.Route, vc2At: Vector2) -> float:
	var fltBest: float = INF
	for vc2P: Vector2 in objRoute.pckC:
		fltBest = minf(fltBest, (vc2P + _shift(objRoute.vc2iFrame)).distance_to(vc2At))
	return fltBest


func _ramp_spot(objRoute: CityHighways.Route, intRamp: int) -> Vector2:
	return objRoute.point_at(objRoute.pckRamps[intRamp]) + _shift(objRoute.vc2iFrame)


func _ramp_drives(objRoute: CityHighways.Route, intRamp: int, arrDrives: Array) -> void:
	var fltRamp: float = objRoute.pckRamps[intRamp]
	var vc2Shift: Vector2 = _shift(objRoute.vc2iFrame)
	for fltSide: float in [1.0, -1.0]:
		for fltWay: float in [1.0, -1.0]:
			# From the outside lane, across to the ramp's lane, down to the cross street, then
			# out along it to the frontage road. The way back up is the same path the other way.
			var pckPath: PackedVector2Array = PackedVector2Array()
			# Starting no further out than the interchange's gate.
			var fltRoom: float = (objRoute.fltLength - fltRamp if fltWay > 0.0 else fltRamp) - CityHighways.FLT_GATE - 4.0
			var fltU: float = 620.0
			while objRoute.ramp_reach(intRamp, fltU) > fltRoom:
				fltU -= 5.0
			var fltFar: float = objRoute.ramp_reach(intRamp, fltU)
			var fltAcross: float = minf(560.0, fltU)
			while fltU > 0.0:
				var fltS: float = fltRamp + fltWay * objRoute.ramp_reach(intRamp, fltU)
				var fltLane: float = lerpf(objRoute.ramp_side(fltU), 14.1, smoothstep(CityHighways.FLT_RAMP_OUT, fltAcross, fltU))
				pckPath.append(objRoute.point_at(fltS) + objRoute.right_at(fltS) * (fltSide * fltLane) + vc2Shift)
				fltU -= 5.0
			var vc2C: Vector2 = objRoute.point_at(fltRamp) + vc2Shift
			var vc2N: Vector2 = objRoute.right_at(fltRamp) * fltSide
			pckPath.append(vc2C + vc2N * (objRoute.frontage_at(fltRamp) + 1.0))
			var intK: int = clampi(roundi((fltRamp + fltWay * fltFar - objRoute.pckS[0]) / (objRoute.pckS[1] - objRoute.pckS[0])), 0, objRoute.pckS.size() - 1)
			var fltTop: float = objRoute.pckTopR[intK] if fltSide > 0.0 else objRoute.pckTopL[intK]
			arrDrives.append(["ramp down", pckPath, fltTop])
			var pckUp: PackedVector2Array = pckPath.duplicate()
			pckUp.reverse()
			arrDrives.append(["ramp up", pckUp, NAN])


## The street-level drives of the built cells: each road under a deck, each piece of frontage
## road (both lanes), and each street that ends at a frontage road, out onto it both ways.
func _street_drives(arrDrives: Array) -> void:
	for vc2iC: Vector2i in dicCells:
		var objData: CityCellData = dicCells[vc2iC]
		if objData == null or not objData.bolBuilt:
			continue
		var vc2Shift: Vector2 = _shift(vc2iC)
		var arrFront: Array[CityCellData.Road] = []
		for objRoad: CityCellData.Road in objData.arrRoads:
			if objRoad.bolCurved:
				arrFront.append(objRoad)
				if objRoad.length() > 8.0:
					for fltSide: float in [2.7, -2.7]:
						arrDrives.append(["frontage road", PackedVector2Array([_on(objRoad, 0.0, fltSide) + vc2Shift, _on(objRoad, objRoad.length(), fltSide) + vc2Shift]), NAN])
		for objRoad: CityCellData.Road in objData.arrRoads:
			if objRoad.bolCurved or objRoad.bolOneWay or objRoad.intDeck != CityCellData.Deck.GROUND or objRoad.intClass == CityCellData.RoadClass.ALLEY or objRoad.length() < 20.0:
				continue
			for intEnd: int in range(2):
				var vc2End: Vector2 = objRoad.vc2A if intEnd == 0 else objRoad.vc2B
				for objFront: CityCellData.Road in arrFront:
					if CityGeom.closest_on_segment(vc2End, objFront.vc2A, objFront.vc2B).distance_to(vc2End) > 0.6:
						continue
					var fltLen: float = objRoad.length()
					var fltBack: float = minf(40.0, fltLen * 0.9)
					# Not from across a roundabout's island.
					for objJunction: CityCellData.Junction in objData.arrNearJunctions:
						if objJunction.fltRadius > 0.0:
							fltBack = clampf(vc2End.distance_to(objJunction.vc2Position) - objJunction.fltRadius, 14.0, fltBack)
					# Both halves of the road; a border road's far half is the next cell's, which may not be built.
					for fltSide: float in [objRoad.fltWidth * 0.25, -objRoad.fltWidth * 0.25]:
						for fltTurn: float in [1.0, -1.0]:
							var vc2From: Vector2 = _on(objRoad, fltBack if intEnd == 0 else fltLen - fltBack, fltSide)
							var vc2Turn: Vector2 = objFront.direction() * fltTurn
							# Not where that road ends right there, at a wall's side road.
							if not arrFront.any(func(objOther: CityCellData.Road) -> bool:
									var vc2Past: Vector2 = vc2End + vc2Turn * 9.0
									return CityGeom.closest_on_segment(vc2Past, objOther.vc2A, objOther.vc2B).distance_to(vc2Past) < 4.0) \
									and Geometry2D.is_point_in_polygon(vc2End + vc2Turn * 9.0, objData.pckPolygon):
								continue
							# Up to the junction along the road's own lane, then round in a curve.
							var vc2Mouth: Vector2 = _on(objRoad, 11.0 if intEnd == 0 else fltLen - 11.0, fltSide)
							var pckPath: PackedVector2Array = PackedVector2Array([vc2From + vc2Shift])
							for intK: int in range(9):
								var fltT: float = float(intK) / 8.0
								pckPath.append(vc2Mouth.lerp(vc2End, fltT).lerp(vc2End.lerp(vc2End + vc2Turn * 11.0, fltT), fltT) + vc2Shift)
							arrDrives.append(["street onto frontage road", pckPath, NAN])
					break
			if objRoad.fltWidth == CityHighways.FLT_CROSS_WIDTH and _is_crossing(objData, objRoad):
				for fltSide: float in [3.0, -3.0]:
					arrDrives.append(["road under or through", PackedVector2Array([_on(objRoad, 0.0, fltSide) + vc2Shift, _on(objRoad, objRoad.length(), fltSide) + vc2Shift]), NAN])


func _is_crossing(objData: CityCellData, objRoad: CityCellData.Road) -> bool:
	for arrNear: Array in objData.arrRoutes:
		var objRoute: CityHighways.Route = arrNear[0]
		for fltX: float in objRoute.pckCross:
			if objRoad.intRoadId == CitySettings.hash_ints([objRoute.intId, 92, roundi(fltX)]):
				return true
	return false


func _on(objRoad: CityCellData.Road, fltS: float, fltSide: float) -> Vector2:
	return objRoad.vc2A + objRoad.direction() * fltS + CityHighways.right_of(objRoad.direction()) * fltSide


# ---------------------------------------------------------------- driving

func _drive(strKind: String, pckPath: PackedVector2Array, fltTop: float) -> void:
	intDrives += 1
	var strFail: String = _drive_fault(pckPath, fltTop, not (strKind.begins_with("ramp") or strKind.begins_with("interchange") or strKind.begins_with("highway") or strKind.contains("highway's end") or strKind.contains("wall and") or strKind.contains("walls")), FLT_STEEP_WALL if strKind.contains("wall and") else (FLT_STEEP_TOP if strKind.contains("walls") else FLT_STEEP), FLT_BUMP_WALL if strKind.contains("wall and") else (FLT_BUMP * 1.4 if strKind.contains("walls") else FLT_BUMP))
	var vc2iCount: Vector2i = dicKinds.get(strKind, Vector2i.ZERO)
	dicKinds[strKind] = vc2iCount + Vector2i(1, 0 if strFail == "" else 1)
	if strFail != "":
		intFailed += 1
		intShown += 1
		if intShown <= 40:
			print("[Check] BLOCKED %s: %s" % [strKind, strFail])


## bolStreet: at street level all the way (measured over the hills).
func _drive_fault(pckPath: PackedVector2Array, fltTop: float, bolStreet: bool, fltSteepest: float, fltBump: float) -> String:
	var objBox: BoxShape3D = BoxShape3D.new()
	# Up the walls it is a bike that has to fit.
	objBox.size = VC3_BIKE if fltSteepest == FLT_STEEP_WALL else VC3_CAR
	var objQuery: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	objQuery.shape = objBox
	var pckEven: PackedVector2Array = CityHighways._even(pckPath, FLT_STEP)
	var fltY: float = fltTop
	if is_nan(fltTop):
		fltY = CityGen.ground_height(float(vc2iBase.x) * objLayout.fltCell + pckEven[0].x, float(vc2iBase.y) * objLayout.fltCell + pckEven[0].y)
	var pckY: PackedFloat32Array = PackedFloat32Array()
	# A street straight up two sides of a hill at once is steeper than either; with steep streets a ramp's foot bends more where it meets one.
	var fltHill: float = objLayout.objRegion.resPreset.fltRoadGradeMax
	var fltJump: float = maxf(FLT_JUMP, maxf(fltSteepest, fltHill * sqrt(2.0)) * FLT_STEP * 1.2)
	if fltHill > CityMeshBuilder.FLT_STEEP:
		fltBump = maxf(fltBump, fltHill * 0.8)
	# Streets are measured over the hills they lie on, so only what sticks up or gapes counts.
	var fltLift: float = 0.0
	var fltLiftWas: float = 0.0
	for intK: int in range(pckEven.size()):
		var vc2P: Vector2 = pckEven[intK]
		var fltReach: float = 1.2 if intK == 0 else 0.6
		var objRay: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Vector3(vc2P.x, fltY + fltReach, vc2P.y), Vector3(vc2P.x, fltY - fltReach - 0.6, vc2P.y))
		var dicHit: Dictionary = objSpace.intersect_ray(objRay)
		if dicHit.is_empty():
			return "no road under %s (height %.1f, %d m along)" % [_name(vc2P), fltY, roundi(float(intK) * FLT_STEP)]
		var fltNow: float = (dicHit["position"] as Vector3).y
		if bolStreet:
			fltLift = fltNow - CityGen.ground_height(float(vc2iBase.x) * objLayout.fltCell + vc2P.x, float(vc2iBase.y) * objLayout.fltCell + vc2P.y)
		else:
			fltLift = fltNow - fltY
		var fltBend: float = fltNow - fltY - (pckY[intK - 1] - pckY[intK - 2] if intK > 1 else fltNow - fltY)
		if intK == 0 or (intK == 1 and not bolStreet):
			fltLiftWas = fltLift
		if intK > 0 and (absf(fltNow - fltY) > fltJump or (absf(fltLift - fltLiftWas) > fltBump and absf(fltBend) > fltBump * 0.8)):
			return "a %.2f m step at %s (height %.1f, %d m along)" % [fltLift - fltLiftWas, _name(vc2P), fltY, roundi(float(intK) * FLT_STEP)]
		fltY = fltNow
		fltLiftWas = fltLift
		pckY.append(fltY)
		var fltSteep: float = fltSteepest
		if objLayout.objRegion.mountain_height(float(vc2iBase.x) * objLayout.fltCell + vc2P.x, float(vc2iBase.y) * objLayout.fltCell + vc2P.y) > CityHighways.FLT_MOUNTAIN_LOW:
			fltSteep = maxf(fltSteepest, objLayout.resSettings.fltMountainGrade + 0.02)
		if not bolStreet and intK >= 10 and absf(fltY - pckY[intK - 10]) > fltSteep * FLT_STEP * 10.0:
			return "too steep at %s (%.0f%%, %d m along)" % [_name(vc2P), absf(fltY - pckY[intK - 10]) / (FLT_STEP * 10.0) * 100.0, roundi(float(intK) * FLT_STEP)]
	for intK: int in range(1, pckEven.size() - 1):
		var vc3A: Vector3 = Vector3(pckEven[intK - 1].x, pckY[intK - 1], pckEven[intK - 1].y)
		var vc3B: Vector3 = Vector3(pckEven[intK + 1].x, pckY[intK + 1], pckEven[intK + 1].y)
		# The car's own frame: pitched with the road.
		var vc3Z: Vector3 = (vc3B - vc3A).normalized()
		var vc3X: Vector3 = Vector3.UP.cross(vc3Z).normalized()
		var vc3Y: Vector3 = vc3Z.cross(vc3X)
		objQuery.transform = Transform3D(Basis(vc3X, vc3Y, vc3Z), Vector3(pckEven[intK].x, pckY[intK], pckEven[intK].y) + vc3Y * (FLT_FLOOR + objBox.size.y * 0.5))
		if not objSpace.intersect_shape(objQuery, 1).is_empty():
			return "something in the way at %s (height %.1f, %d m along)" % [_name(pckEven[intK]), pckY[intK], roundi(float(intK) * FLT_STEP)]
	return ""
