class_name CityHome
extends Node3D
## Your pizza place: the pizza shop nearest the start, where you take your break between shifts. It
## finds it, stands a placeholder sign, awning and parking bay at its door, and marks it on the maps
## (CityMapView reads objHome). It also tells you how the shift is going: a few minutes' notice, then
## that it is over, with the way home if you aren't heading anywhere.
##
## There can be more than one (ShiftBases): the city's, and the desert pizza parlor (CityDesert.find_parlor), which it looks for once it has the
## city's. objHome is the one this shift is from (use_base()); you can take your break at any that is open to you.
##
## When a shift is over and you stop at the door it sends break_ready, and World opens the
## BreakScreen. Until then the clock waits, however long you stay out.

signal break_ready

## Districts out from the start to look for a pizza shop in.
const INT_REACH: int = 9
## Stopped this close to the door you are there, metres; and to be asked again you go this far off first.
const FLT_THERE: float = 14.0
const FLT_AWAY: float = 30.0
const FLT_STOPPED: float = 2.5
## The bay's middle, out from the door, metres.
const FLT_BAY: float = 2.0
## Where the middle of a nine metre truck stands instead: clear of the awning, along the kerb.
const FLT_BAY_LONG: float = 3.4
## This long before a shift ends you are told, seconds.
const FLT_NOTICE: float = 180.0

const COL_RED: Color = Color(0.8, 0.09, 0.06)
const COL_CREAM: Color = Color(0.95, 0.88, 0.7)
const COL_LIGHT: Color = Color(1.0, 0.72, 0.4)

var objLayout: CityLayout
var nodOrigin: CityOrigin
var nodCamera: Node3D
var nodStreamer: CityStreamer
var nodPlayer: CityPlayer
var nodWaypoint: CityWaypoint
var nodClock: NightClock

## The door of the one this shift is from, or null until it is found (or if there is no city round the start).
var objHome: CityAddresses.Address = null
var bolSearched: bool = false
var objBases: ShiftBases = ShiftBases.new()
## Which one this shift is from (ShiftBases.Base), and all their doors, null where there is none.
var intBase: int = ShiftBases.Base.CITY
var arrDoors: Array[CityAddresses.Address] = [null, null, null]
## The city's has been looked for, and the desert's.
var bolCitySearched: bool = false
var bolDesertSearched: bool = false
var bolStop: bool = false
## Their signs, awnings and bays.
var arrPlaces: Array[Node3D] = [null, null, null]
var bolNoticed: bool = false
## The way home has been set for you since the shift ended.
var bolGuided: bool = false
## The break has been offered here already; go away and come back for it.
var bolOffered: bool = false
var fltStartX: float = 0.0
var fltStartZ: float = 0.0
var intTask: int = -1
## The worker's answer.
var objFound: CityAddresses.Address = null


func setup(objLayoutIn: CityLayout, nodOriginIn: CityOrigin, nodCameraIn: Node3D, nodStreamerIn: CityStreamer, nodPlayerIn: CityPlayer,
		nodWaypointIn: CityWaypoint, nodClockIn: NightClock, vc3Start: Vector3) -> void:
	objLayout = objLayoutIn
	nodOrigin = nodOriginIn
	nodCamera = nodCameraIn
	nodStreamer = nodStreamerIn
	nodPlayer = nodPlayerIn
	nodWaypoint = nodWaypointIn
	nodClock = nodClockIn
	fltStartX = vc3Start.x
	fltStartZ = vc3Start.z
	process_mode = Node.PROCESS_MODE_ALWAYS
	nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: _put_in_place())
	nodClock.shift_ended.connect(_on_shift_ended)
	nodClock.shift_started.connect(_on_shift_started)


func _process(_fltDelta: float) -> void:
	if objLayout == null:
		return
	if intTask < 0 and not bolDesertSearched and nodStreamer.first_ring_ready():
		intTask = WorkerThreadPool.add_task(_search_desert if bolCitySearched else _search, false, "Pizza place")
	if intTask >= 0 and WorkerThreadPool.is_task_completed(intTask):
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
		_found(ShiftBases.Base.DESERT if bolCitySearched else ShiftBases.Base.CITY)
	# It goes on looking for the shop behind the StartScreen, but that is all.
	if not nodClock.has_shifts() or get_tree().paused:
		return
	if not nodClock.bolWaiting:
		if not bolNoticed and nodClock.bolRunning and nodClock.shift_left() < minf(FLT_NOTICE, nodClock.resSettings.fltShiftMinutes * 30.0):
			bolNoticed = true
			nodPlayer.say("%s of this shift" % nodClock.left_text(), 6.0)
		return
	if not bolGuided and objHome != null and nodWaypoint.target() == null:
		bolGuided = true
		nodWaypoint.go_to(arrDoors[nearest_base()])
	_look_for_you()


## The worker has looked for one of them.
func _found(intWhich: int) -> void:
	arrDoors[intWhich] = objFound
	if intWhich == ShiftBases.Base.CITY:
		bolCitySearched = true
	else:
		bolDesertSearched = true
	if objFound == null:
		print("[Home] No pizza place for %s%s" % [ShiftBases.STR_NAMES[intWhich], ": breaks are wherever you stop" if intWhich == ShiftBases.Base.CITY else ""])
	else:
		print("[Home] %s at %.1f, %.1f" % [objFound.strAddress, objFound.fltX, objFound.fltZ])
		_build(intWhich)
	objFound = null
	if intWhich == intBase and arrDoors[intWhich] == null and arrDoors[ShiftBases.Base.CITY] != null:
		intBase = ShiftBases.Base.CITY # The saved game was from one that is no longer there.
	if intWhich >= intBase:
		objHome = arrDoors[intBase]
		bolSearched = true


## This shift is from here. False if there is none.
func use_base(intWhich: int) -> bool:
	if intWhich != ShiftBases.Base.CITY and arrDoors[intWhich] == null:
		return false
	if nodWaypoint.target() == objHome:
		nodWaypoint.clear()
	intBase = intWhich
	objBases.intPicked = intWhich
	objHome = arrDoors[intWhich]
	return true


## On the maps.
func label() -> String:
	return ShiftBases.STR_LABELS[intBase]


## The one nearest you of those you can take your break at: open to you, or this shift's.
func nearest_base() -> int:
	var intBest: int = intBase
	for intWhich: int in range(arrDoors.size()):
		if arrDoors[intWhich] != null and objBases.opened(intWhich) and (objHome == null or _away(nodPlayer.where(), arrDoors[intWhich]) < _away(nodPlayer.where(), arrDoors[intBest])):
			intBest = intWhich
	return intBest


## Offers the break once you have stopped at the door.
func _look_for_you() -> void:
	if not nodPlayer.bolPlaying or nodPlayer.bolWaiting or nodPlayer.bolRiding:
		return
	var intNearest: int = nearest_base()
	var fltAway: float = _away(nodPlayer.where(), arrDoors[intNearest]) if objHome != null else 0.0
	if bolOffered:
		bolOffered = fltAway < FLT_AWAY
	elif bolSearched and fltAway < FLT_THERE and absf(nodPlayer._speed(nodPlayer.intMode)) < FLT_STOPPED:
		bolOffered = true
		break_ready.emit()


## From you to the door, metres; 0 with no pizza place, as then anywhere will do.
func distance() -> float:
	return distance_from(nodPlayer.where())


## The same from any scene position.
func distance_from(vc3At: Vector3) -> float:
	if objHome == null:
		return 0.0
	return _away(vc3At, objHome)


func _away(vc3At: Vector3, objDoor: CityAddresses.Address) -> float:
	return Vector2(nodOrigin.world_x(vc3At.x) - objDoor.fltX, nodOrigin.world_z(vc3At.z) - objDoor.fltZ).length()


## The way home on the maps.
func go_home() -> void:
	if objHome != null:
		nodWaypoint.go_to(objHome)


func _on_shift_ended(_intShift: int) -> void:
	bolGuided = false
	bolOffered = false
	nodPlayer.say("Shift over: no new orders. Finish what you carry, then take your break at the pizza place.", 14.0)


func _on_shift_started(_intShift: int) -> void:
	bolNoticed = false
	if arrDoors.has(nodWaypoint.target()):
		nodWaypoint.clear()


# ---------------------------------------------------------------- finding it

## On a worker thread: the nearest pizza shop, looking in the districts that have one from the start
## outwards.
func _search() -> void:
	var vc2iMiddle: Vector2i = objLayout.cell_at(fltStartX, fltStartZ)
	var objBest: CityAddresses.Address = null
	var fltBest: float = INF
	for intRing: int in range(INT_REACH + 1):
		# A shop in this ring is at least this far off.
		if objBest != null and float(intRing - 1) * CityGen.cell_size() > fltBest:
			break
		for intZ: int in range(-intRing, intRing + 1):
			for intX: int in range(-intRing, intRing + 1):
				var vc2iCell: Vector2i = vc2iMiddle + Vector2i(intX, intZ)
				if maxi(absi(intX), absi(intZ)) != intRing or not CityAddresses.is_pizza_cell(objLayout, vc2iCell) or not objLayout.cell_builds(vc2iCell):
					continue
				for objAddress: CityAddresses.Address in CityAddresses.of_cell(objLayout.make_cell(vc2iCell)):
					var fltAway: float = Vector2(objAddress.fltX - fltStartX, objAddress.fltZ - fltStartZ).length()
					if objAddress.bolPizza and fltAway < fltBest:
						fltBest = fltAway
						objBest = objAddress
	objFound = objBest


func _search_desert() -> void:
	objFound = CityDesert.find_parlor(objLayout, func() -> bool: return bolStop)


# ---------------------------------------------------------------- how it looks

## A placeholder: a striped awning over the door, a tall sign to see from down the street, and a
## marked bay. Facing -Z out of the door.
func _build(intWhich: int) -> void:
	var nodPlace: Node3D = Node3D.new()
	nodPlace.name = "Place%d" % intWhich
	add_child(nodPlace)
	arrPlaces[intWhich] = nodPlace
	for intI: int in range(7):
		var nodStripe: MeshInstance3D = PlayerModels._box(nodPlace, "Awning%d" % intI, Vector3(float(intI) * 0.75 - 2.25, 3.0, -0.85), Vector3(0.75, 0.08, 1.8),
			COL_RED if intI % 2 == 0 else COL_CREAM, 0.25)
		nodStripe.rotation.x = -0.28
	PlayerModels._box(nodPlace, "Board", Vector3(0.0, 3.75, -0.16), Vector3(5.2, 0.9, 0.2), COL_RED, 0.5)
	_text(nodPlace, "PIZZA" if intWhich == ShiftBases.Base.CITY else ShiftBases.STR_NAMES[intWhich].to_upper(), Vector3(0.0, 3.75, -0.28), 96 if intWhich == ShiftBases.Base.CITY else 70, PI)
	PlayerModels._box(nodPlace, "Blade", Vector3(3.0, 6.2, -0.85), Vector3(0.24, 5.6, 1.2), COL_RED, 0.7)
	for fltSide: float in [-1.0, 1.0]:
		_text(nodPlace, "P\nI\nZ\nZ\nA", Vector3(3.0 + fltSide * 0.14, 6.2, -0.85), 110, fltSide * PI * 0.5)
	# The bay: a line round it, on the pavement in front.
	for fltX: float in [-2.6, 2.6]:
		PlayerModels._box(nodPlace, "Line", Vector3(fltX, 0.2, -FLT_BAY), Vector3(0.12, 0.03, 2.6), COL_CREAM, 1.2)
	for fltZ: float in [-FLT_BAY - 1.3, -FLT_BAY + 1.3]:
		PlayerModels._box(nodPlace, "Line", Vector3(0.0, 0.2, fltZ), Vector3(5.3, 0.03, 0.12), COL_CREAM, 1.2)
	var nodGlow: OmniLight3D = OmniLight3D.new()
	nodGlow.name = "Glow"
	nodGlow.position = Vector3(0.0, 2.6, -1.8)
	nodGlow.light_color = COL_LIGHT
	nodGlow.light_energy = 2.5
	nodGlow.omni_range = 11.0
	nodGlow.shadow_enabled = false
	nodGlow.distance_fade_enabled = true
	nodGlow.distance_fade_begin = 120.0
	nodPlace.add_child(nodGlow)
	_put_in_place()


func _text(nodPlace: Node3D, strText: String, vc3At: Vector3, intSize: int, fltTurn: float) -> void:
	var nodText: Label3D = Label3D.new()
	nodText.text = strText
	nodText.font_size = intSize
	nodText.pixel_size = 0.008
	nodText.line_spacing = -24.0
	nodText.modulate = COL_CREAM
	nodText.outline_size = 0
	nodText.position = vc3At
	nodText.rotation.y = fltTurn
	nodPlace.add_child(nodText)


func _put_in_place() -> void:
	for intWhich: int in range(arrPlaces.size()):
		var nodPlace: Node3D = arrPlaces[intWhich]
		var objDoor: CityAddresses.Address = arrDoors[intWhich]
		if nodPlace == null or objDoor == null:
			continue
		nodPlace.position = Vector3(nodOrigin.scene_x(objDoor.fltX), CityGen.ground_height(objDoor.fltX, objDoor.fltZ), nodOrigin.scene_z(objDoor.fltZ))
		nodPlace.rotation.y = atan2(-objDoor.vc2Out.x, -objDoor.vc2Out.y)


func _exit_tree() -> void:
	bolStop = true
	if intTask >= 0:
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
