class_name CityTrains
extends Node3D
## The subway's trains (DESIGN.md section 8). Where a train is comes from the clock alone
## (CitySubway.train_at), so every train is always in the right place without being simulated;
## only the trains near the camera are built as nodes and moved. R boards the nearest train (or
## leaves the one you are on): the fly camera is then carried along inside the first car, free to
## look round, and the HUD shows the stop display.

## Trains within this far of the camera (metres) are built.
const FLT_NEAR: float = 520.0
## A train is boarded from this far (metres, horizontal) and this far up or down.
const FLT_BOARD_REACH: float = 24.0
const FLT_BOARD_HEIGHT: float = 7.0
const FLT_SCAN_EVERY: float = 0.4
## The camera rides this high over the car's floor, metres.
const FLT_EYE: float = 1.9
## A hall's tracks are this far from the middle, a tunnel's this far (see CitySubwayMesh).
const COL_BODY: Color = Color(0.62, 0.64, 0.7, 0.0)
const COL_WINDOW: Color = Color(1.0, 0.92, 0.7, 2.0)
const COL_DARK: Color = Color(0.08, 0.08, 0.1, 0.0)
const COL_LAMP: Color = Color(1.0, 0.98, 0.9, 4.0)

static var dicMeshes: Dictionary[int, ArrayMesh] = {}

var objLayout: CityLayout
var nodOrigin: CityOrigin
var nodCamera: FlyCamera
## Key "x,y,dir,train" -> the train's node (a Node3D with the cars as children) while it is near.
var dicNear: Dictionary[String, Node3D] = {}
## The riding state: the key of the train being ridden ("" when not riding).
var strRide: String = ""
## The news, or null: in a strike no train runs, but for the one you are on, up to its next station.
var nodNews: CityNews = null
var fltScanWait: float = 0.0
var fltLastYaw: float = 0.0


func setup(objLayoutIn: CityLayout, nodOriginIn: CityOrigin, nodCameraIn: FlyCamera) -> void:
	objLayout = objLayoutIn
	nodOrigin = nodOriginIn
	nodCamera = nodCameraIn


func _process(fltDelta: float) -> void:
	if objLayout == null or objLayout.objSubway == null or not objLayout.objSubway.enabled() or nodCamera == null:
		return
	fltScanWait -= fltDelta
	if fltScanWait <= 0.0:
		fltScanWait = FLT_SCAN_EVERY
		_scan()
	var fltTime: float = _clock()
	for strKey: String in dicNear:
		_place(strKey, dicNear[strKey], fltTime)
	if strRide != "":
		_ride_camera(fltTime)
		if _is_strike() and _stands():
			nodNews.nodPlayer.say("Subway strike: this train goes no further", 6.0)
			_leave()


func _is_strike() -> bool:
	return nodNews != null and nodNews.is_strike()


## Whether the train you are on is at a station.
func _stands() -> bool:
	var nodTrain: Node3D = dicNear.get(strRide)
	return nodTrain != null and bool(objLayout.objSubway.train_at(nodTrain.get_meta("loop"), nodTrain.get_meta("dir"), nodTrain.get_meta("train"), _clock())["stopped"])


## Seconds on the clock the timetable runs on: the machine's clock, so the trains are where the
## timetable says whenever you look (and the same every session).
static func _clock() -> float:
	return Time.get_unix_time_from_system()


func _key(objLoop: CitySubway.Loop, intDir: int, intTrain: int) -> String:
	return "%d,%d,%d,%d" % [objLoop.vc2iId.x, objLoop.vc2iId.y, intDir, intTrain]


func _camera_world() -> Vector3:
	var vc3At: Vector3 = nodCamera.global_position
	return Vector3(nodOrigin.world_x(vc3At.x), vc3At.y, nodOrigin.world_z(vc3At.z))


## Builds the trains that are near the camera and frees the ones that are not.
func _scan() -> void:
	var vc3Cam: Vector3 = _camera_world()
	var objSubway: CitySubway = objLayout.objSubway
	var vc2iCell: Vector2i = objLayout.cell_at(vc3Cam.x, vc3Cam.z)
	var fltTime: float = _clock()
	var dicWant: Dictionary[String, bool] = {}
	var bolStrike: bool = _is_strike()
	for objLoop: CitySubway.Loop in objSubway.loops_near(vc2iCell):
		var intPer: int = objSubway.trains_per_way(objLoop)
		for intDir: int in [1, -1]:
			for intTrain: int in range(intPer):
				var dicState: Dictionary = objSubway.train_at(objLoop, intDir, intTrain, fltTime)
				var arrAt: Array = objSubway.path_at(objLoop, float(dicState["arc"]))
				var vc2P: Vector2 = arrAt[0]
				var fltDx: float = objLoop.fltCx + vc2P.x - vc3Cam.x
				var fltDz: float = objLoop.fltCz + vc2P.y - vc3Cam.z
				var strKey: String = _key(objLoop, intDir, intTrain)
				if (fltDx * fltDx + fltDz * fltDz < FLT_NEAR * FLT_NEAR and not bolStrike) or strKey == strRide:
					dicWant[strKey] = true
					if not dicNear.has(strKey):
						dicNear[strKey] = _make_train(objLoop)
						dicNear[strKey].set_meta("loop", objLoop)
						dicNear[strKey].set_meta("dir", intDir)
						dicNear[strKey].set_meta("train", intTrain)
	for strKey: String in dicNear.keys():
		if not dicWant.has(strKey):
			dicNear[strKey].queue_free()
			dicNear.erase(strKey)


func _make_train(objLoop: CitySubway.Loop) -> Node3D:
	var nodTrain: Node3D = Node3D.new()
	var mshCar: ArrayMesh = _car_mesh(objLoop.intColour)
	for intCar: int in range(CitySubway.INT_TRAIN_CARS):
		var nodCar: MeshInstance3D = MeshInstance3D.new()
		nodCar.name = "Car%d" % intCar
		nodCar.mesh = mshCar
		nodCar.material_override = CityChunk.matBlockout
		nodCar.layers = 2
		nodCar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodTrain.add_child(nodCar)
	add_child(nodTrain)
	return nodTrain


## One car, 18 m long along its x axis, in the loop's colour.
static func _car_mesh(intColour: int) -> ArrayMesh:
	if dicMeshes.has(intColour):
		return dicMeshes[intColour]
	var colLine: Color = CitySubway.COL_LINES[intColour]
	var objB: CityMeshBuilder = CityMeshBuilder.new()
	var fltHalfLen: float = CitySubway.FLT_CAR_LENGTH * 0.5 - 0.3
	objB.box(Vector3(0.0, 1.95, 0.0), Vector3(fltHalfLen, 0.0, 0.0), Vector3(0.0, 1.55, 0.0), Vector3(0.0, 0.0, 1.5), COL_BODY)
	objB.box(Vector3(0.0, 0.35, 0.0), Vector3(fltHalfLen - 1.0, 0.0, 0.0), Vector3(0.0, 0.3, 0.0), Vector3(0.0, 0.0, 1.2), COL_DARK)
	for fltSide: float in [-1.0, 1.0]:
		objB.box(Vector3(0.0, 1.45, fltSide * 1.52), Vector3(fltHalfLen, 0.0, 0.0), Vector3(0.0, 0.1, 0.0), Vector3(0.0, 0.0, 0.03),
			Color(colLine.r, colLine.g, colLine.b, 2.5))
		for intW: int in range(8):
			var fltX: float = -fltHalfLen + 1.4 + float(intW) * (fltHalfLen * 2.0 - 2.8) / 7.0
			objB.box(Vector3(fltX, 2.55, fltSide * 1.51), Vector3(0.75, 0.0, 0.0), Vector3(0.0, 0.45, 0.0), Vector3(0.0, 0.0, 0.03), COL_WINDOW)
	for fltEnd: float in [-1.0, 1.0]:
		objB.box(Vector3(fltEnd * (fltHalfLen + 0.02), 1.0, 0.0), Vector3(0.03, 0.0, 0.0), Vector3(0.0, 0.2, 0.0), Vector3(0.0, 0.0, 1.0), COL_LAMP)
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, objB.arrays())
	dicMeshes[intColour] = mshOut
	return mshOut


## Puts a train's cars on the track at clock time fltTime.
func _place(_strKey: String, nodTrain: Node3D, fltTime: float) -> void:
	var objLoop: CitySubway.Loop = nodTrain.get_meta("loop")
	var intDir: int = nodTrain.get_meta("dir")
	var intTrain: int = nodTrain.get_meta("train")
	var objSubway: CitySubway = objLayout.objSubway
	var dicState: Dictionary = objSubway.train_at(objLoop, intDir, intTrain, fltTime)
	var fltArc: float = float(dicState["arc"])
	var fltSpacing: float = CitySubway.FLT_CAR_LENGTH + 0.6
	for intCar: int in range(CitySubway.INT_TRAIN_CARS):
		var fltAlong: float = (float(intCar) - float(CitySubway.INT_TRAIN_CARS - 1) * 0.5) * fltSpacing
		var arrAt: Array = objSubway.path_at(objLoop, fltArc + fltAlong)
		var vc2P: Vector2 = arrAt[0]
		var vc2T: Vector2 = arrAt[2]
		var vc2N: Vector2 = Vector2(-vc2T.y, vc2T.x)
		var fltTrack: float = lerpf(CitySubwayMesh.FLT_TRACK_TUNNEL, CitySubway.ARR_KIND_TRACK[int(arrAt[4])], float(arrAt[3]))
		var fltWx: float = objLoop.fltCx + vc2P.x + vc2N.x * fltTrack * float(intDir)
		var fltWz: float = objLoop.fltCz + vc2P.y + vc2N.y * fltTrack * float(intDir)
		var nodCar: Node3D = nodTrain.get_child(intCar)
		nodCar.position = Vector3(nodOrigin.scene_x(fltWx), float(arrAt[1]) + 0.1, nodOrigin.scene_z(fltWz))
		nodCar.rotation = Vector3(0.0, atan2(-vc2T.y, vc2T.x), 0.0)


# ---------------------------------------------------------------- riding

func riding() -> bool:
	return strRide != ""


## R: board the nearest train, or leave the one being ridden.
func toggle_ride() -> void:
	if strRide != "":
		_leave()
		return
	var strBest: String = _nearest_train()
	if strBest == "":
		return
	strRide = strBest
	nodCamera.bolFrozen = true
	nodCamera.vc3Velocity = Vector3.ZERO
	fltLastYaw = NAN
	_ride_camera(_clock())


## True if R would board a train now.
func can_board() -> bool:
	return strRide == "" and _nearest_train() != ""


## The key of the nearest train close enough to board, or "".
func _nearest_train() -> String:
	var vc3Cam: Vector3 = nodCamera.global_position
	var strBest: String = ""
	var fltBest: float = INF
	for strKey: String in dicNear:
		var nodTrain: Node3D = dicNear[strKey]
		for nodCar: Node3D in nodTrain.get_children():
			var vc3D: Vector3 = nodCar.global_position - vc3Cam
			if absf(vc3D.y) > FLT_BOARD_HEIGHT:
				continue
			var fltD: float = Vector2(vc3D.x, vc3D.z).length()
			if fltD < FLT_BOARD_REACH and fltD < fltBest:
				fltBest = fltD
				strBest = strKey
	return strBest


## Leaves the train: at a station you step out onto the platform, otherwise you stay where
## the camera is.
func _leave() -> void:
	var nodTrain: Node3D = dicNear.get(strRide)
	if nodTrain != null:
		var objLoop: CitySubway.Loop = nodTrain.get_meta("loop")
		var dicState: Dictionary = objLayout.objSubway.train_at(objLoop, nodTrain.get_meta("dir"), nodTrain.get_meta("train"), _clock())
		if bool(dicState["stopped"]):
			var arrAt: Array = objLayout.objSubway.path_at(objLoop, float(dicState["arc"]))
			var vc2P: Vector2 = arrAt[0]
			nodCamera.global_position = Vector3(nodOrigin.scene_x(objLoop.fltCx + vc2P.x), float(arrAt[1]) + CitySubway.FLT_PLATFORM_HEIGHT_PUBLIC + FLT_EYE,
				nodOrigin.scene_z(objLoop.fltCz + vc2P.y))
	strRide = ""
	nodCamera.bolFrozen = false


## Carries the camera in the front car (the one at the head of the way it is going), turning
## with the train.
func _ride_camera(_fltTime: float) -> void:
	var nodTrain: Node3D = dicNear.get(strRide)
	if nodTrain == null:
		strRide = ""
		nodCamera.bolFrozen = false
		return
	var intDir: int = nodTrain.get_meta("dir")
	var nodCar: Node3D = nodTrain.get_child(CitySubway.INT_TRAIN_CARS - 1 if intDir > 0 else 0)
	var vc3Cab: Vector3 = nodCar.global_position + Vector3(0.0, FLT_EYE, 0.0)
	nodCamera.global_position = vc3Cab
	# The way the train is going (the car's x axis, or its opposite) turns the camera with it.
	var vc3Fwd: Vector3 = nodCar.global_transform.basis.x * (1.0 if intDir > 0 else -1.0)
	var fltHeading: float = atan2(-vc3Fwd.x, -vc3Fwd.z)
	if is_nan(fltLastYaw):
		nodCamera.fltYaw = fltHeading
		nodCamera.fltPitch = 0.0
	else:
		nodCamera.fltYaw += wrapf(fltHeading - fltLastYaw, -PI, PI)
	fltLastYaw = fltHeading
	nodCamera._apply_rotation()


## The stop display for the HUD, or "" when not riding.
func ride_text() -> String:
	if strRide == "":
		return ""
	var nodTrain: Node3D = dicNear.get(strRide)
	if nodTrain == null:
		return ""
	var objLoop: CitySubway.Loop = nodTrain.get_meta("loop")
	var objSubway: CitySubway = objLayout.objSubway
	var dicState: Dictionary = objSubway.train_at(objLoop, nodTrain.get_meta("dir"), nodTrain.get_meta("train"), _clock())
	var objHere: CitySubway.Station = objLoop.arrStations[int(dicState["station"])]
	var objNext: CitySubway.Station = objLoop.arrStations[int(dicState["next"])]
	if bool(dicState["stopped"]):
		return "%s  ·  at %s  ·  doors open, leaves in %.0f s  ·  %s  ·  %s to step out" % [objLoop.strName, objHere.strName, float(dicState["seconds"]), _changes(objSubway, objHere, objLoop), GameSettings.prompt_text("city_ride")]
	return "%s  ·  next %s in %.0f s  ·  %s  ·  %s to leave" % [objLoop.strName, objNext.strName, float(dicState["seconds"]), _changes(objSubway, objNext, objLoop), GameSettings.prompt_text("city_ride")]


func _changes(objSubway: CitySubway, objStation: CitySubway.Station, objThis: CitySubway.Loop) -> String:
	var arrNames: Array[String] = []
	for arrAt: Array in objSubway.loops_at(objStation):
		var objOther: CitySubway.Loop = arrAt[0]
		if objOther != objThis:
			arrNames.append(objOther.strName)
	return "change here for %s" % ", ".join(arrNames) if not arrNames.is_empty() else "no change"
