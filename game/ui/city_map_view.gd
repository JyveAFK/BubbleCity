class_name CityMapView
extends Control
## The map (M5): a minimap in the bottom right corner that turns with the camera, a full map (M)
## that fills the screen, and the phone's map (CityPhone). The last two are north up, to drag and
## zoom, and a click on them sets your waypoint: on a delivery's number, to its door; on the
## waypoint's own pin, none. All are the same districts (CityMapCell), drawn from the same layouts
## the city is built from. The minimap shows the districts built round you; the others also lay
## out the ones past them, a couple at a time on worker threads.
##
## Drop it in: call setup(), then add it to a CanvasLayer (after the phone, to be drawn on it).
## open_full() opens the full map; closed is emitted when it goes back to the minimap.
## open_on() draws it over a control instead (the phone's screen), close_on() ends that.

signal closed

const FLT_MINI_SIZE: float = 250.0
const FLT_MARGIN: float = 16.0
const FLT_FULL_MARGIN: float = 48.0
## Metres across the minimap.
const FLT_MINI_METRES: float = 700.0
## Pixels a metre on the full map: at first, and its limits.
const FLT_ZOOM_START: float = 0.35
const FLT_ZOOM_MIN: float = 0.12
const FLT_ZOOM_MAX: float = 2.5
const FLT_ZOOM_STEP: float = 1.2
## Street names show on the full map from this scale up (big roads) and this one (all of them),
## pixels a metre, in letters this tall.
const FLT_NAMES_BIG: float = 0.3
const FLT_NAMES_ALL: float = 0.7
const INT_NAME_SIZE: int = 13
const COL_LANDMARK: Color = Color(1.0, 0.8, 0.3)
const COL_PIZZA: Color = Color(1.0, 0.3, 0.15)
const COL_ROUTE: Color = Color(0.25, 0.9, 1.0)
const COL_JOB: Color = Color(1.0, 0.95, 0.85)
## Moved less than this between press and release, it is a click, not a drag; and a click this
## near a pin is on it, pixels.
const FLT_CLICK: float = 6.0
const FLT_PIN: float = 15.0
## Metres a second across the full map with the pad or keys, at one pixel a metre.
const FLT_PAN_SPEED: float = 700.0
## Districts being laid out at once for the full map, and how many the map keeps.
const INT_TASKS: int = 2
const INT_KEEP: int = 900

var objLayout: CityLayout
var nodOrigin: CityOrigin
var nodCamera: FlyCamera
var nodStreamer: CityStreamer
var nodPlayer: CityPlayer
## The orders you carry, whose numbers are drawn (M6), or null.
var nodDelivery: CityDelivery
## Where you are heading: its route and pin.
var nodWaypoint: CityWaypoint
## Your pizza place, marked with its name, or null.
var nodHome: CityHome
## The news, whose areas and closed roads are marked, or null.
var nodNews: CityNews
## The massive blimps, marked where they are, or null.
var nodBlimps: Blimps

var bolFull: bool = false
## The control it is drawn over (the phone's screen), or null; and whether that map keeps you in
## the middle (until it is dragged).
var nodSlot: Control = null
var bolCentred: bool = true
## The phone is up: no minimap behind it.
var bolPhoneUp: bool = false
## The full map's middle, world metres, and its scale, pixels a metre.
var fltCentreX: float = 0.0
var fltCentreZ: float = 0.0
var fltZoom: float = FLT_ZOOM_START

var nodFrame: Control
var nodHolder: Node2D
var nodMarks: Control
var nodHelp: Label
var dicCells: Dictionary[Vector2i, CityMapCell] = {}
## District -> the task laying it out, and the ones finished, waiting to be added.
var dicTasks: Dictionary[Vector2i, int] = {}
var dicDone: Dictionary[Vector2i, CityCellData] = {}
var objMutex: Mutex = Mutex.new()
## Goes up when overrides change the city, so layouts started before are thrown away.
var intGeneration: int = 0
var fltLookWait: float = 0.0
var bolDragging: bool = false
## How far the mouse has moved since it was pressed, pixels.
var fltDragged: float = 0.0


func setup(objLayoutIn: CityLayout, nodOriginIn: CityOrigin, nodCameraIn: FlyCamera, nodStreamerIn: CityStreamer, nodPlayerIn: CityPlayer) -> void:
	objLayout = objLayoutIn
	nodOrigin = nodOriginIn
	nodCamera = nodCameraIn
	nodStreamer = nodStreamerIn
	nodPlayer = nodPlayerIn
	objLayout.cells_changed.connect(_on_cells_changed)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodFrame = Control.new()
	nodFrame.name = "Frame"
	nodFrame.clip_contents = true
	nodFrame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(nodFrame)
	nodHolder = Node2D.new()
	nodHolder.name = "Districts"
	nodFrame.add_child(nodHolder)
	nodMarks = Control.new()
	nodMarks.name = "Marks"
	nodMarks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodMarks.draw.connect(_draw_marks)
	nodFrame.add_child(nodMarks)
	nodHelp = Ui.text("", 16)
	nodHelp.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	nodHelp.position = Vector2(14, 10)
	nodFrame.add_child(nodHelp)


func open_full() -> void:
	bolFull = true
	bolDragging = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	fltCentreX = nodOrigin.world_x(nodCamera.global_position.x)
	fltCentreZ = nodOrigin.world_z(nodCamera.global_position.z)
	fltLookWait = 0.0
	var strKey: String = "numbers: deliveries  ·  G: garages  ·  W: water garages  ·  S: landing pads with fuel and repairs  ·  B: massive blimps  ·  red slice: pizza shops  ·  gold: landmarks"
	if GameSettings.bolSewers:
		strKey = "orange: ways into the drains  ·  " + strKey
	if GameSettings.bolSubway:
		strKey = "white: subway stations  ·  " + strKey
	nodHelp.text = "Drag to move  ·  wheel to zoom  ·  click to set a waypoint  ·  %s to close\n%s" % [GameSettings.binding_text("city_map"), strKey]


func close_full() -> void:
	bolFull = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodHelp.text = ""
	closed.emit()


## Draws the map over nodOn (the phone's screen), with you in the middle.
func open_on(nodOn: Control) -> void:
	nodSlot = nodOn
	bolDragging = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	centre_on_you()


func close_on() -> void:
	nodSlot = null
	bolDragging = false
	if not bolFull:
		mouse_filter = Control.MOUSE_FILTER_IGNORE


## Keeps you in the middle of the phone's map again.
func centre_on_you() -> void:
	bolCentred = true
	fltCentreX = nodOrigin.world_x(nodCamera.global_position.x)
	fltCentreZ = nodOrigin.world_z(nodCamera.global_position.z)
	fltLookWait = 0.0


## Puts a world position in the middle of a big map, at a scale that has fltAcross metres of it in view.
func centre_on(fltX: float, fltZ: float, fltAcross: float) -> void:
	bolCentred = false
	fltCentreX = fltX
	fltCentreZ = fltZ
	# The phone's screen may only just have come up.
	var fltWide: float = maxf(nodSlot.size.x if nodSlot != null and not bolFull else size.x, 300.0)
	fltZoom = clampf(fltWide / maxf(fltAcross, 1.0), FLT_ZOOM_MIN, FLT_ZOOM_MAX)
	fltLookWait = 0.0


## Zooms round the middle, fltTimes closer.
func zoom_by(fltTimes: float) -> void:
	_zoom(fltTimes, size * 0.5)


## The full map or the phone's: north up, to drag and zoom.
func _is_big() -> bool:
	return bolFull or nodSlot != null


func _process(fltDelta: float) -> void:
	if objLayout == null:
		return
	visible = _is_big() or (GameSettings.bolMinimap and not bolPhoneUp)
	_place_frame()
	if bolFull:
		_pan(fltDelta)
	elif nodSlot != null and bolCentred:
		fltCentreX = nodOrigin.world_x(nodCamera.global_position.x)
		fltCentreZ = nodOrigin.world_z(nodCamera.global_position.z)
	fltLookWait -= fltDelta
	if fltLookWait <= 0.0:
		fltLookWait = 0.3
		_start_tasks()
		_trim()
	_add_next()
	if visible:
		_place_districts()
		nodMarks.queue_redraw()
		queue_redraw()


# ---------------------------------------------------------------- where things are drawn

func _place_frame() -> void:
	var vc2Screen: Vector2 = get_viewport_rect().size
	if bolFull:
		position = Vector2(FLT_FULL_MARGIN, FLT_FULL_MARGIN)
		size = vc2Screen - Vector2(FLT_FULL_MARGIN, FLT_FULL_MARGIN) * 2.0
	elif nodSlot != null:
		position = nodSlot.global_position
		size = nodSlot.size
	else:
		size = Vector2(FLT_MINI_SIZE, FLT_MINI_SIZE)
		# The bottom corners are for the thumbs on a touch screen (TouchControls).
		position = Vector2(FLT_MARGIN, FLT_MARGIN) if GameSettings.uses_touch() else vc2Screen - size - Vector2(FLT_MARGIN, FLT_MARGIN)
	nodFrame.size = size
	nodMarks.size = size


## The way the camera faces, clockwise from north, radians.
func _heading() -> float:
	var vc3Right: Vector3 = nodCamera.global_transform.basis.x
	return atan2(vc3Right.z, vc3Right.x)


func _scale() -> float:
	return fltZoom if _is_big() else FLT_MINI_SIZE / FLT_MINI_METRES


## Scene metres (x, z) to the frame's pixels. The minimap has you a little below its middle,
## facing up.
func _to_frame() -> Transform2D:
	var fltTurn: float = 0.0 if _is_big() else -_heading()
	var vc2Middle: Vector2 = Vector2(nodCamera.global_position.x, nodCamera.global_position.z)
	var vc2At: Vector2 = size * Vector2(0.5, 0.62)
	if _is_big():
		vc2Middle = Vector2(nodOrigin.scene_x(fltCentreX), nodOrigin.scene_z(fltCentreZ))
		vc2At = size * 0.5
	var trnOut: Transform2D = Transform2D(fltTurn, Vector2(_scale(), _scale()), 0.0, Vector2.ZERO)
	trnOut.origin = vc2At - trnOut * vc2Middle
	return trnOut


func _place_districts() -> void:
	nodHolder.transform = _to_frame()
	for vc2iCell: Vector2i in dicCells:
		var nodCell: CityMapCell = dicCells[vc2iCell]
		nodCell.position = Vector2(nodOrigin.scene_x(nodCell.fltOriginX), nodOrigin.scene_z(nodCell.fltOriginZ))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Ui.COL_CARD, 0.92 if _is_big() else 0.75))
	if nodSlot == null or bolFull:
		draw_rect(Rect2(Vector2(-1.0, -1.0), size + Vector2(2.0, 2.0)), Color(Ui.COL_EDGE, 0.85), false, 2.0)


## Stations, drain entrances, your parked vehicles, and you, at the same size at any scale.
func _draw_marks() -> void:
	var trnMap: Transform2D = _to_frame()
	var rctSeen: Rect2 = Rect2(Vector2.ZERO, size).grow(12.0)
	if nodNews != null:
		NewsMapMarks.draw_areas(nodMarks, trnMap, nodNews)
	_draw_names(trnMap, rctSeen)
	_draw_route(trnMap)
	for vc2iCell: Vector2i in dicCells:
		var nodCell: CityMapCell = dicCells[vc2iCell]
		for vc2Drain: Vector2 in nodCell.pckDrains:
			var vc2P: Vector2 = trnMap * (nodCell.position + vc2Drain)
			if rctSeen.has_point(vc2P):
				nodMarks.draw_circle(vc2P, 3.0, Color(1.0, 0.5, 0.15))
		for vc2Station: Vector2 in nodCell.pckStations:
			var vc2P: Vector2 = trnMap * (nodCell.position + vc2Station)
			if rctSeen.has_point(vc2P):
				nodMarks.draw_circle(vc2P, 7.0, Color.WHITE)
				nodMarks.draw_circle(vc2P, 4.0, Color(0.1, 0.1, 0.35))
		for arrLandmark: Array in nodCell.arrLandmarks:
			var vc2P: Vector2 = trnMap * (nodCell.position + (arrLandmark[1] as Vector2))
			if rctSeen.has_point(vc2P):
				nodMarks.draw_colored_polygon(PackedVector2Array([vc2P + Vector2(0.0, -9.0), vc2P + Vector2(9.0, 0.0), vc2P + Vector2(0.0, 9.0), vc2P + Vector2(-9.0, 0.0)]), Ui.COL_CARD)
				nodMarks.draw_colored_polygon(PackedVector2Array([vc2P + Vector2(0.0, -7.0), vc2P + Vector2(7.0, 0.0), vc2P + Vector2(0.0, 7.0), vc2P + Vector2(-7.0, 0.0)]), COL_LANDMARK)
				if _is_big() and fltZoom >= FLT_NAMES_BIG:
					var fntName: Font = get_theme_default_font()
					var vc2At: Vector2 = vc2P + Vector2(12.0, 5.0)
					nodMarks.draw_string_outline(fntName, vc2At, arrLandmark[0], HORIZONTAL_ALIGNMENT_LEFT, -1, INT_NAME_SIZE, 5, Color(Ui.COL_CARD, 0.9))
					nodMarks.draw_string(fntName, vc2At, arrLandmark[0], HORIZONTAL_ALIGNMENT_LEFT, -1, INT_NAME_SIZE, COL_LANDMARK)
		for vc2Shop: Vector2 in nodCell.pckPizza:
			var vc2P: Vector2 = trnMap * (nodCell.position + vc2Shop)
			if rctSeen.has_point(vc2P):
				nodMarks.draw_colored_polygon(PackedVector2Array([vc2P + Vector2(-8.0, -8.0), vc2P + Vector2(8.0, -8.0), vc2P + Vector2(0.0, 9.0)]), Ui.COL_CARD)
				nodMarks.draw_colored_polygon(PackedVector2Array([vc2P + Vector2(-6.0, -7.0), vc2P + Vector2(6.0, -7.0), vc2P + Vector2(0.0, 6.0)]), COL_PIZZA)
		_draw_garages(trnMap, rctSeen, nodCell)
	_draw_blimps(trnMap, rctSeen)
	_draw_jobs(trnMap, rctSeen)
	_draw_home(trnMap)
	_draw_target(trnMap)
	if nodNews != null:
		NewsMapMarks.draw_names(nodMarks, trnMap, nodNews, _is_big())
	var vc2You: Vector2 = trnMap * Vector2(nodCamera.global_position.x, nodCamera.global_position.z)
	if nodPlayer.bolPlaying:
		_draw_vehicles(trnMap, rctSeen, vc2You)
	var fltFacing: float = _heading() if _is_big() else 0.0
	var pckArrow: PackedVector2Array = PackedVector2Array()
	for vc2Corner: Vector2 in [Vector2(0.0, -11.0), Vector2(7.0, 8.0), Vector2(0.0, 4.0), Vector2(-7.0, 8.0)]:
		pckArrow.append(vc2You + vc2Corner.rotated(fltFacing))
	nodMarks.draw_colored_polygon(pckArrow, Ui.COL_EDGE)
	pckArrow.append(pckArrow[0])
	nodMarks.draw_polyline(pckArrow, Color.WHITE, 1.5, true)


## Street names along the streets, on the full map once there is room for them.
func _draw_names(trnMap: Transform2D, rctSeen: Rect2) -> void:
	if not _is_big() or fltZoom < FLT_NAMES_BIG:
		return
	var fntName: Font = get_theme_default_font()
	for vc2iCell: Vector2i in dicCells:
		var nodCell: CityMapCell = dicCells[vc2iCell]
		for arrName: Array in nodCell.arrNames:
			if not bool(arrName[4]) and fltZoom < FLT_NAMES_ALL:
				continue
			var vc2P: Vector2 = trnMap * (nodCell.position + (arrName[1] as Vector2))
			if not rctSeen.has_point(vc2P):
				continue
			var vc2Text: Vector2 = fntName.get_string_size(arrName[0], HORIZONTAL_ALIGNMENT_LEFT, -1, INT_NAME_SIZE)
			if vc2Text.x > float(arrName[3]) * fltZoom:
				continue
			nodMarks.draw_set_transform(vc2P, float(arrName[2]))
			var vc2At: Vector2 = Vector2(-vc2Text.x * 0.5, fntName.get_ascent(INT_NAME_SIZE) - vc2Text.y * 0.5)
			nodMarks.draw_string_outline(fntName, vc2At, arrName[0], HORIZONTAL_ALIGNMENT_LEFT, -1, INT_NAME_SIZE, 5, Color(Ui.COL_CARD, 0.9))
			nodMarks.draw_string(fntName, vc2At, arrName[0], HORIZONTAL_ALIGNMENT_LEFT, -1, INT_NAME_SIZE, Ui.COL_TEXT)
	nodMarks.draw_set_transform(Vector2.ZERO)


## Your parked vehicles, with their names on the big maps: not on top of you, and one under the
## other where they stand together.
func _draw_vehicles(trnMap: Transform2D, rctSeen: Rect2, vc2You: Vector2) -> void:
	var arrNamed: Array[Vector2] = []
	for intI: int in CityPlayer.vehicles():
		if not nodPlayer.arrPlaced[intI] or intI == nodPlayer.intMode:
			continue
		var vc3At: Vector3 = nodPlayer._body(intI).global_position
		var vc2P: Vector2 = trnMap * Vector2(vc3At.x, vc3At.z)
		if not rctSeen.has_point(vc2P):
			continue
		nodMarks.draw_circle(vc2P, 4.5, Ui.COL_CARD)
		nodMarks.draw_circle(vc2P, 3.5, Ui.COL_ACCENT)
		if not _is_big() or vc2P.distance_to(vc2You) < 24.0:
			continue
		var vc2Name: Vector2 = vc2P + Vector2(9.0, 5.0)
		for vc2Other: Vector2 in arrNamed:
			if absf(vc2Other.x - vc2Name.x) < 80.0 and absf(vc2Other.y - vc2Name.y) < 16.0:
				vc2Name.y = vc2Other.y + 16.0
		arrNamed.append(vc2Name)
		_draw_label(vc2Name, CityPlayer.title_of(intI), 14, Ui.COL_ACCENT)


## Text with a dark edge, to be read over the streets.
func _draw_label(vc2At: Vector2, strText: String, intSize: int, colText: Color) -> void:
	var fntName: Font = get_theme_default_font()
	nodMarks.draw_string_outline(fntName, vc2At, strText, HORIZONTAL_ALIGNMENT_LEFT, -1, intSize, 6, Ui.COL_CARD)
	nodMarks.draw_string(fntName, vc2At, strText, HORIZONTAL_ALIGNMENT_LEFT, -1, intSize, colText)


## Garages: a round badge with a G, or a W for one on the water, and whose it is once there is room.
func _draw_garages(trnMap: Transform2D, rctSeen: Rect2, nodCell: CityMapCell) -> void:
	for arrGarage: Array in nodCell.arrGarages:
		var vc2P: Vector2 = trnMap * (nodCell.position + (arrGarage[1] as Vector2))
		if not rctSeen.has_point(vc2P):
			continue
		nodMarks.draw_circle(vc2P, 11.0, Color.WHITE)
		nodMarks.draw_circle(vc2P, 9.0, Ui.COL_CARD)
		nodMarks.draw_string(get_theme_default_font(), vc2P + Vector2(-9.0, 5.5), arrGarage[2], HORIZONTAL_ALIGNMENT_CENTER, 18.0, 15, Color.WHITE)
		if bool(arrGarage[3]) and nodNews != null and nodNews.is_dry(nodCell.fltOriginX + float(arrGarage[1].x), nodCell.fltOriginZ + float(arrGarage[1].y)):
			NewsMapMarks.draw_dry(nodMarks, vc2P, _is_big() and fltZoom >= FLT_NAMES_BIG)
		if _is_big() and fltZoom >= FLT_NAMES_BIG:
			# Above it: the pizza place, often next to one, has its name beside it.
			var fltWide: float = get_theme_default_font().get_string_size(arrGarage[0], HORIZONTAL_ALIGNMENT_LEFT, -1, INT_NAME_SIZE).x
			_draw_label(vc2P + Vector2(fltWide * -0.5, -16.0), arrGarage[0], INT_NAME_SIZE, Color.WHITE)


## The massive blimps: a long badge with a B, lying the way they fly.
func _draw_blimps(trnMap: Transform2D, rctSeen: Rect2) -> void:
	if nodBlimps == null or nodBlimps.nodAir.share() <= 0.0:
		return
	for objMassive: MassivePlan.Massive in nodBlimps.arrMassive:
		var trnAt: Transform3D = nodBlimps.massive_place(objMassive)
		var vc2P: Vector2 = trnMap * Vector2(trnAt.origin.x, trnAt.origin.z)
		if not rctSeen.has_point(vc2P):
			continue
		var vc2Way: Vector2 = trnMap.basis_xform(Vector2(trnAt.basis.z.x, trnAt.basis.z.z)).normalized()
		for arrSize: Array in [[11.0, Color.WHITE], [9.0, Ui.COL_CARD]]:
			nodMarks.draw_line(vc2P - vc2Way * 9.0, vc2P + vc2Way * 9.0, arrSize[1], float(arrSize[0]) * 2.0)
			for fltEnd: float in [-9.0, 9.0]:
				nodMarks.draw_circle(vc2P + vc2Way * fltEnd, arrSize[0], arrSize[1])
		nodMarks.draw_string(get_theme_default_font(), vc2P + Vector2(-9.0, 5.5), "B", HORIZONTAL_ALIGNMENT_CENTER, 18.0, 15, Color.WHITE)
		if _is_big() and fltZoom >= FLT_NAMES_BIG:
			_draw_label(vc2P + Vector2(24.0, 5.0), "Massive blimp", INT_NAME_SIZE, Color.WHITE)


## The way to your waypoint.
func _draw_route(trnMap: Transform2D) -> void:
	if nodWaypoint == null:
		return
	var pckLine: PackedVector2Array = trnMap * nodWaypoint.route_points()
	if pckLine.size() >= 2:
		nodMarks.draw_polyline(pckLine, Color(Ui.COL_CARD, 0.8), 7.0)
		nodMarks.draw_polyline(pckLine, COL_ROUTE, 4.0)


## The deliveries: a numbered square at each door.
func _draw_jobs(trnMap: Transform2D, rctSeen: Rect2) -> void:
	if nodDelivery == null:
		return
	var fntName: Font = get_theme_default_font()
	var arrDoors: Array[CityAddresses.Address] = nodDelivery.doors()
	for intI: int in range(arrDoors.size()):
		var objJob: CityAddresses.Address = arrDoors[intI]
		if objJob == null:
			continue
		var vc2P: Vector2 = _pin(trnMap, objJob)
		if not rctSeen.has_point(vc2P):
			continue
		nodMarks.draw_rect(Rect2(vc2P - Vector2(11.0, 11.0), Vector2(22.0, 22.0)), Ui.COL_CARD)
		nodMarks.draw_rect(Rect2(vc2P - Vector2(9.0, 9.0), Vector2(18.0, 18.0)), COL_JOB)
		# Two figures only fit if they are smaller.
		var bolOne: bool = intI < 9
		nodMarks.draw_string(fntName, vc2P + Vector2(-9.0, 6.0 if bolOne else 5.0), str(intI + 1), HORIZONTAL_ALIGNMENT_CENTER, 18.0, 16 if bolOne else 13, Ui.COL_CARD)


## Your pizza places: a little house with an H in it, or a D for the desert's. This shift's is held at the edge of the map when it is further
## out, with its name on the big maps.
func _draw_home(trnMap: Transform2D) -> void:
	if nodHome == null:
		return
	for intWhich: int in range(nodHome.arrDoors.size()):
		if nodHome.arrDoors[intWhich] != null and (intWhich == nodHome.intBase or nodHome.objBases.opened(intWhich)):
			_draw_base(trnMap, nodHome.arrDoors[intWhich], intWhich)


func _draw_base(trnMap: Transform2D, objDoor: CityAddresses.Address, intWhich: int) -> void:
	# One that isn't this shift's only shows where it is.
	if intWhich != nodHome.intBase and not Rect2(Vector2.ZERO, size).grow(-16.0).has_point(_pin(trnMap, objDoor)):
		return
	var vc2P: Vector2 = _pin(trnMap, objDoor).clamp(Vector2(16.0, 18.0), size - Vector2(16.0, 16.0))
	for arrSize: Array in [[14.0, Ui.COL_CARD], [11.0, Color.WHITE]]:
		var fltR: float = arrSize[0]
		nodMarks.draw_colored_polygon(PackedVector2Array([vc2P + Vector2(-fltR, fltR), vc2P + Vector2(-fltR, -fltR * 0.35), vc2P + Vector2(0.0, -fltR * 1.35),
			vc2P + Vector2(fltR, -fltR * 0.35), vc2P + Vector2(fltR, fltR)]), arrSize[1])
	nodMarks.draw_string(get_theme_default_font(), vc2P + Vector2(-9.0, 8.0), "H" if intWhich == ShiftBases.Base.CITY else "D", HORIZONTAL_ALIGNMENT_CENTER, 18.0, 17, Ui.COL_CARD)
	# With it as your waypoint, that writes the address there instead.
	if _is_big() and (nodWaypoint == null or nodWaypoint.target() != objDoor):
		var fltWide: float = get_theme_default_font().get_string_size(ShiftBases.STR_LABELS[intWhich], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var fltLeft: float = 19.0 if vc2P.x + 19.0 + fltWide < size.x else -19.0 - fltWide
		_draw_label(vc2P + Vector2(fltLeft, 6.0), ShiftBases.STR_LABELS[intWhich], 16, Color.WHITE)


## Your waypoint: a ringed pin, held at the edge of the map when it is further out, with its name
## on the big maps.
func _draw_target(trnMap: Transform2D) -> void:
	if nodWaypoint == null or nodWaypoint.target() == null:
		return
	var objTarget: CityAddresses.Address = nodWaypoint.target()
	var vc2P: Vector2 = _pin(trnMap, objTarget).clamp(Vector2(16.0, 16.0), size - Vector2(16.0, 16.0))
	nodMarks.draw_arc(vc2P, 15.0, 0.0, TAU, 32, Ui.COL_CARD, 6.0, true)
	nodMarks.draw_arc(vc2P, 15.0, 0.0, TAU, 32, COL_ROUTE, 3.0, true)
	if nodWaypoint.bolSpot:
		nodMarks.draw_circle(vc2P, 5.0, Color.WHITE)
	if _is_big():
		var fltWide: float = get_theme_default_font().get_string_size(objTarget.strAddress, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		# On its left if there is no room on the right.
		var fltLeft: float = 21.0 if vc2P.x + 21.0 + fltWide < size.x else -21.0 - fltWide
		_draw_label(vc2P + Vector2(fltLeft, 6.0), objTarget.strAddress, 17, Color.WHITE)


## Where an address is in the frame.
func _pin(trnMap: Transform2D, objAt: CityAddresses.Address) -> Vector2:
	return trnMap * Vector2(nodOrigin.scene_x(objAt.fltX), nodOrigin.scene_z(objAt.fltZ))


# ---------------------------------------------------------------- the big maps' controls

func _gui_input(evInput: InputEvent) -> void:
	if not _is_big():
		return
	if evInput is InputEventMouseButton:
		var evButton: InputEventMouseButton = evInput as InputEventMouseButton
		if evButton.button_index == MOUSE_BUTTON_LEFT:
			if evButton.pressed:
				fltDragged = 0.0
			elif bolDragging and fltDragged < FLT_CLICK:
				click(evButton.position)
			bolDragging = evButton.pressed
		elif evButton.pressed and evButton.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(FLT_ZOOM_STEP, evButton.position)
		elif evButton.pressed and evButton.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1.0 / FLT_ZOOM_STEP, evButton.position)
		accept_event()
	elif evInput is InputEventMouseMotion and bolDragging:
		var vc2Moved: Vector2 = (evInput as InputEventMouseMotion).relative
		fltDragged += vc2Moved.length()
		if fltDragged >= FLT_CLICK:
			bolCentred = false
			fltCentreX -= vc2Moved.x / fltZoom
			fltCentreZ -= vc2Moved.y / fltZoom
		accept_event()


## A click on a big map at vc2At (in the frame): takes your waypoint away, or sets it to a
## delivery's door or to the spot.
func click(vc2At: Vector2) -> void:
	if nodWaypoint == null:
		return
	var trnMap: Transform2D = _to_frame()
	if nodWaypoint.target() != null and _pin(trnMap, nodWaypoint.target()).distance_to(vc2At) < FLT_PIN:
		nodWaypoint.clear()
		return
	for intWhich: int in range(nodHome.arrDoors.size() if nodHome != null else 0):
		var objDoor: CityAddresses.Address = nodHome.arrDoors[intWhich]
		if objDoor != null and (intWhich == nodHome.intBase or nodHome.objBases.opened(intWhich)) and _pin(trnMap, objDoor).distance_to(vc2At) < FLT_PIN:
			nodWaypoint.go_to(objDoor)
			return
	if nodDelivery != null:
		for objJob: CityAddresses.Address in nodDelivery.doors():
			if objJob != null and _pin(trnMap, objJob).distance_to(vc2At) < FLT_PIN:
				nodWaypoint.go_to(objJob)
				return
	var vc2Scene: Vector2 = trnMap.affine_inverse() * vc2At
	nodWaypoint.go_to_spot(nodOrigin.world_x(vc2Scene.x), nodOrigin.world_z(vc2Scene.y))


## Zooms by fltTimes, keeping what is under vc2At (in the frame) where it is.
func _zoom(fltTimes: float, vc2At: Vector2) -> void:
	var fltNew: float = clampf(fltZoom * fltTimes, FLT_ZOOM_MIN, FLT_ZOOM_MAX)
	# With you kept in the middle, that is what stays put.
	var vc2Off: Vector2 = Vector2.ZERO if nodSlot != null and bolCentred else (vc2At - size * 0.5) * (1.0 / fltZoom - 1.0 / fltNew)
	fltCentreX += vc2Off.x
	fltCentreZ += vc2Off.y
	fltZoom = fltNew
	fltLookWait = 0.0


## The movement keys (or left stick) move the full map, the pad's right stick zooms it.
func _pan(fltDelta: float) -> void:
	if get_tree().paused:
		return
	var vc2Move: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	fltCentreX += vc2Move.x * FLT_PAN_SPEED / fltZoom * fltDelta
	fltCentreZ += vc2Move.y * FLT_PAN_SPEED / fltZoom * fltDelta
	var fltStick: float = Input.get_axis("look_down", "look_up")
	if absf(fltStick) > 0.01:
		_zoom(exp(fltStick * 1.5 * fltDelta), size * 0.5)


# ---------------------------------------------------------------- the districts on it

## Adds one district a frame: a built one that isn't on the map yet, or one laid out for it.
func _add_next() -> void:
	for vc2iCell: Vector2i in dicTasks.keys():
		if WorkerThreadPool.is_task_completed(dicTasks[vc2iCell]):
			WorkerThreadPool.wait_for_task_completion(dicTasks[vc2iCell])
			dicTasks.erase(vc2iCell)
	for vc2iCell: Vector2i in nodStreamer.dicChunks:
		if not dicCells.has(vc2iCell):
			_add(nodStreamer.dicChunks[vc2iCell].objData)
			return
	objMutex.lock()
	var objData: CityCellData = null
	for vc2iCell: Vector2i in dicDone:
		objData = dicDone[vc2iCell]
		dicDone.erase(vc2iCell)
		break
	objMutex.unlock()
	if objData != null and not dicCells.has(objData.vc2iCell):
		_add(objData)


func _add(objData: CityCellData) -> void:
	var nodCell: CityMapCell = CityMapCell.new()
	nodCell.setup(objData, objLayout.objSubway)
	nodHolder.add_child(nodCell)
	dicCells[objData.vc2iCell] = nodCell


## The big maps: lays out the missing districts in view, nearest the middle first.
func _start_tasks() -> void:
	if not _is_big() or dicTasks.size() >= INT_TASKS:
		return
	var fltCell: float = objLayout.fltCell
	var vc2Half: Vector2 = size * 0.5 / fltZoom
	var arrWant: Array[Vector2i] = []
	for intZ: int in range(floori((fltCentreZ - vc2Half.y) / fltCell), floori((fltCentreZ + vc2Half.y) / fltCell) + 1):
		for intX: int in range(floori((fltCentreX - vc2Half.x) / fltCell), floori((fltCentreX + vc2Half.x) / fltCell) + 1):
			var vc2iCell: Vector2i = Vector2i(intX, intZ)
			if not dicCells.has(vc2iCell) and not dicTasks.has(vc2iCell) and not nodStreamer.dicChunks.has(vc2iCell):
				arrWant.append(vc2iCell)
	arrWant.sort_custom(func(vc2iA: Vector2i, vc2iB: Vector2i) -> bool:
		return _from_centre(vc2iA) < _from_centre(vc2iB))
	for vc2iCell: Vector2i in arrWant:
		if dicTasks.size() >= INT_TASKS:
			return
		dicTasks[vc2iCell] = WorkerThreadPool.add_task(_lay_out.bind(vc2iCell, intGeneration), false, "Map district")


## On a worker thread.
func _lay_out(vc2iCell: Vector2i, intFor: int) -> void:
	var objData: CityCellData = objLayout.make_cell(vc2iCell)
	objMutex.lock()
	if intFor == intGeneration:
		dicDone[vc2iCell] = objData
	objMutex.unlock()


## Squared distance (in cells) from the middle of what the map shows.
func _from_centre(vc2iCell: Vector2i) -> float:
	var fltX: float = fltCentreX if _is_big() else nodOrigin.world_x(nodCamera.global_position.x)
	var fltZ: float = fltCentreZ if _is_big() else nodOrigin.world_z(nodCamera.global_position.z)
	var fltDx: float = float(vc2iCell.x) + 0.5 - fltX / objLayout.fltCell
	var fltDz: float = float(vc2iCell.y) + 0.5 - fltZ / objLayout.fltCell
	return fltDx * fltDx + fltDz * fltDz


## Too many districts: drops the furthest, but none that are built round you.
func _trim() -> void:
	if dicCells.size() <= INT_KEEP:
		return
	var arrOut: Array[Vector2i] = []
	for vc2iCell: Vector2i in dicCells:
		if not nodStreamer.dicChunks.has(vc2iCell):
			arrOut.append(vc2iCell)
	arrOut.sort_custom(func(vc2iA: Vector2i, vc2iB: Vector2i) -> bool:
		return _from_centre(vc2iA) > _from_centre(vc2iB))
	for intI: int in range(mini(dicCells.size() - INT_KEEP, arrOut.size())):
		_drop(arrOut[intI])


func _drop(vc2iCell: Vector2i) -> void:
	if dicCells.has(vc2iCell):
		dicCells[vc2iCell].queue_free()
		dicCells.erase(vc2iCell)


## Overrides changed the city: those districts are drawn again (all of them for an empty list).
func _on_cells_changed(arrCells: Array[Vector2i]) -> void:
	objMutex.lock()
	intGeneration += 1
	dicDone.clear()
	objMutex.unlock()
	var arrIds: Array[Vector2i] = arrCells.duplicate()
	if arrIds.is_empty():
		arrIds.assign(dicCells.keys())
	for vc2iCell: Vector2i in arrIds:
		_drop(vc2iCell)


func _exit_tree() -> void:
	for vc2iCell: Vector2i in dicTasks:
		WorkerThreadPool.wait_for_task_completion(dicTasks[vc2iCell])
	dicTasks.clear()
