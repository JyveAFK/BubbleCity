class_name CityLandLine
extends Control
## A line to draw the land with (CityLandCurve), seen from the side: drag a point, click beside them for a new one, right-click one
## to take it out, and drag the Start flag along. CityNewMapMenu has two: the land itself, with sea, city, hills and mountains as named
## bands, and a low one for how much it is lifted or sunk from north to south.
##
## Drop it in: make one, set strLine and custom_minimum_size, call show_line() and listen for changed, picked and start_moved.

signal changed(pckPoints: PackedVector2Array)
signal picked(intPoint: int)
signal start_moved(fltAt: float)

## The land's bands: from this height, words. Each has a pattern of its own.
const ARR_BANDS: Array[Array] = [[-20.0, "Sea"], [0.0, "Flat city"], [10.0, "Hills"], [30.0, "Mountains"]]
## Heights and how far up the picture they are, so that the low ones have room: [height, share].
const ARR_SCALE: Array[Vector2] = [Vector2(-20.0, 0.0), Vector2(0.0, 0.25), Vector2(10.0, 0.45), Vector2(30.0, 0.63), Vector2(100.0, 1.0)]
const FLT_REACH: float = 16.0
## Room for the points at the ends, and for the bands' names on the left.
const FLT_BESIDE: float = 14.0
const FLT_NAMES: float = 100.0
const FLT_OVER: float = 22.0
const FLT_UNDER: float = 22.0

## "across" or "along", as MapLayout has them.
var strLine: String = "across"
var pckLine: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2(1.0, 0.0)])
## The point picked, or -1.
var intPicked: int = -1
## Where the start is (0 to 1), or -1 to show none; and if it can be dragged.
var fltStartAt: float = -1.0
var bolStartMoves: bool = false
var fltWobble: float = 0.0
## Words at the ends, underneath.
var strLeft: String = ""
var strRight: String = ""
var intDragged: int = -1
var bolStartDragged: bool = false


func _init() -> void:
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	clip_contents = true


func show_line(pckPoints: PackedVector2Array, intPoint: int) -> void:
	pckLine = pckPoints
	intPicked = intPoint
	queue_redraw()


func _area() -> Rect2:
	return Rect2(FLT_NAMES, FLT_OVER, maxf(size.x - FLT_NAMES - FLT_BESIDE, 1.0), maxf(size.y - FLT_OVER - FLT_UNDER, 1.0))


## Height to a share of the picture's own height, and back.
func _share_of(fltUp: float) -> float:
	if strLine == "along":
		return clampf(fltUp / 200.0 + 0.5, 0.0, 1.0)
	for intI: int in range(1, ARR_SCALE.size()):
		if fltUp <= ARR_SCALE[intI].x or intI == ARR_SCALE.size() - 1:
			return clampf(remap(fltUp, ARR_SCALE[intI - 1].x, ARR_SCALE[intI].x, ARR_SCALE[intI - 1].y, ARR_SCALE[intI].y), 0.0, 1.0)
	return 0.0


func _up_at(fltShare: float) -> float:
	if strLine == "along":
		return (clampf(fltShare, 0.0, 1.0) - 0.5) * 200.0
	for intI: int in range(1, ARR_SCALE.size()):
		if fltShare <= ARR_SCALE[intI].y or intI == ARR_SCALE.size() - 1:
			return remap(clampf(fltShare, 0.0, 1.0), ARR_SCALE[intI - 1].y, ARR_SCALE[intI].y, ARR_SCALE[intI - 1].x, ARR_SCALE[intI].x)
	return 0.0


func to_view(vc2P: Vector2) -> Vector2:
	var rc2In: Rect2 = _area()
	return Vector2(rc2In.position.x + vc2P.x * rc2In.size.x, rc2In.end.y - _share_of(vc2P.y) * rc2In.size.y)


func from_view(vc2At: Vector2) -> Vector2:
	var rc2In: Rect2 = _area()
	return Vector2(clampf((vc2At.x - rc2In.position.x) / rc2In.size.x, 0.0, 1.0), snappedf(_up_at((rc2In.end.y - vc2At.y) / rc2In.size.y), 0.5))


# ---------------------------------------------------------------- the mouse

func _gui_input(objEvent: InputEvent) -> void:
	var objButton: InputEventMouseButton = objEvent as InputEventMouseButton
	var objMove: InputEventMouseMotion = objEvent as InputEventMouseMotion
	if objButton != null and objButton.button_index == MOUSE_BUTTON_LEFT:
		if objButton.pressed:
			_press(objButton.position)
		else:
			intDragged = -1
			bolStartDragged = false
		accept_event()
	elif objButton != null and objButton.button_index == MOUSE_BUTTON_RIGHT and objButton.pressed:
		remove(_point_at(objButton.position))
		accept_event()
	elif objMove != null and bolStartDragged:
		start_moved.emit(from_view(objMove.position).x)
	elif objMove != null and intDragged >= 0:
		move(intDragged, from_view(objMove.position))


func _press(vc2At: Vector2) -> void:
	if bolStartMoves and vc2At.y < FLT_OVER and absf(vc2At.x - to_view(Vector2(fltStartAt, 0.0)).x) < 34.0:
		bolStartDragged = true
		return
	var intPoint: int = _point_at(vc2At)
	if intPoint < 0:
		intPoint = add(from_view(vc2At))
		if intPoint < 0:
			return
	intDragged = intPoint
	picked.emit(intPoint)


func _point_at(vc2At: Vector2) -> int:
	var intOut: int = -1
	var fltNearest: float = FLT_REACH
	for intI: int in pckLine.size():
		var fltFar: float = to_view(pckLine[intI]).distance_to(vc2At)
		if fltFar < fltNearest:
			fltNearest = fltFar
			intOut = intI
	return intOut


# ---------------------------------------------------------------- the points

## Between the points on either side; the two at the ends only go up and down.
func move(intPoint: int, vc2To: Vector2) -> void:
	var pckNew: PackedVector2Array = pckLine.duplicate()
	var fltX: float = pckNew[intPoint].x
	if intPoint > 0 and intPoint < pckNew.size() - 1:
		fltX = clampf(vc2To.x, pckNew[intPoint - 1].x + MapLayout.FLT_POINTS_APART, maxf(pckNew[intPoint + 1].x - MapLayout.FLT_POINTS_APART, pckNew[intPoint - 1].x + MapLayout.FLT_POINTS_APART))
	pckNew[intPoint] = Vector2(fltX, vc2To.y)
	_change(pckNew, intPoint)


## A new point, picked. Returns its number, or -1 if there is no room for one.
func add(vc2New: Vector2) -> int:
	if pckLine.size() >= MapLayout.INT_POINTS:
		return -1
	var intAt: int = 1
	while intAt < pckLine.size() - 1 and pckLine[intAt].x < vc2New.x:
		intAt += 1
	if pckLine[intAt].x - pckLine[intAt - 1].x < MapLayout.FLT_POINTS_APART * 2.0:
		return -1
	var pckNew: PackedVector2Array = pckLine.duplicate()
	pckNew.insert(intAt, Vector2(clampf(vc2New.x, pckLine[intAt - 1].x + MapLayout.FLT_POINTS_APART, pckLine[intAt].x - MapLayout.FLT_POINTS_APART), vc2New.y))
	_change(pckNew, intAt)
	return intAt


## The two at the ends stay.
func remove(intPoint: int) -> void:
	if intPoint <= 0 or intPoint >= pckLine.size() - 1:
		return
	var pckNew: PackedVector2Array = pckLine.duplicate()
	pckNew.remove_at(intPoint)
	_change(pckNew, intPoint - 1)


func _change(pckNew: PackedVector2Array, intPoint: int) -> void:
	pckLine = pckNew
	intPicked = intPoint
	queue_redraw()
	changed.emit(pckNew)
	picked.emit(intPoint)


# ---------------------------------------------------------------- drawing it

func _draw() -> void:
	var rc2In: Rect2 = _area()
	draw_rect(Rect2(Vector2.ZERO, size), Ui.COL_CARD)
	if strLine == "across":
		_draw_bands(rc2In)
	else:
		draw_dashed_line(to_view(Vector2.ZERO), to_view(Vector2(1.0, 0.0)), Ui.COL_LINE, 2.0, 8.0)
		_words("Lifts it", Vector2(8.0, rc2In.position.y + 12.0), HORIZONTAL_ALIGNMENT_LEFT)
		_words("Level", Vector2(8.0, rc2In.get_center().y + 6.0), HORIZONTAL_ALIGNMENT_LEFT)
		_words("Sinks it", Vector2(8.0, rc2In.end.y), HORIZONTAL_ALIGNMENT_LEFT)
	var pckView: PackedVector2Array = PackedVector2Array()
	var pckOver: PackedVector2Array = PackedVector2Array()
	var pckUnder: PackedVector2Array = PackedVector2Array()
	var intSteps: int = maxi(int(rc2In.size.x / 4.0), 8)
	for intI: int in intSteps + 1:
		var fltAt: float = float(intI) / float(intSteps)
		var fltUp: float = CityLandCurve.height_of(pckLine, fltAt)
		pckView.append(to_view(Vector2(fltAt, fltUp)))
		pckOver.append(to_view(Vector2(fltAt, fltUp + fltWobble)))
		pckUnder.append(to_view(Vector2(fltAt, fltUp - fltWobble)))
	if fltWobble > 0.0 and strLine == "across":
		# How far the wobble may take it.
		for intI: int in range(0, intSteps, 3):
			draw_line(pckOver[intI], pckOver[intI + 1], Ui.COL_SOFT, 1.5)
			draw_line(pckUnder[intI], pckUnder[intI + 1], Ui.COL_SOFT, 1.5)
	draw_polyline(pckView, Color.BLACK, 7.0, true)
	draw_polyline(pckView, Color.WHITE, 3.5, true)
	for intI: int in pckLine.size():
		var vc2At: Vector2 = to_view(pckLine[intI])
		var fltHalf: float = 9.0 if intI == intPicked else 6.0
		draw_rect(Rect2(vc2At - Vector2.ONE * (fltHalf + 2.0), Vector2.ONE * (fltHalf + 2.0) * 2.0), Color.BLACK)
		draw_rect(Rect2(vc2At - Vector2.ONE * fltHalf, Vector2.ONE * fltHalf * 2.0), Color.WHITE)
		if intI == intPicked:
			draw_rect(Rect2(vc2At - Vector2.ONE * 5.0, Vector2.ONE * 10.0), Color.BLACK)
	if fltStartAt >= 0.0:
		var vc2Top: Vector2 = Vector2(to_view(Vector2(fltStartAt, 0.0)).x, 2.0)
		draw_dashed_line(Vector2(vc2Top.x, FLT_OVER), Vector2(vc2Top.x, rc2In.end.y), Ui.COL_TEXT, 2.0, 5.0)
		var rc2Flag: Rect2 = Rect2(clampf(vc2Top.x - 30.0, 0.0, size.x - 60.0), 1.0, 60.0, FLT_OVER - 3.0)
		draw_rect(rc2Flag, Ui.COL_TEXT)
		draw_string(get_theme_default_font(), rc2Flag.position + Vector2(0.0, 15.0), "Start", HORIZONTAL_ALIGNMENT_CENTER, 60.0, 15, Ui.COL_INK)
	_words(strLeft, Vector2(rc2In.position.x, size.y - 5.0), HORIZONTAL_ALIGNMENT_LEFT)
	_words(strRight, Vector2(rc2In.end.x, size.y - 5.0), HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(Vector2.ZERO, size), Ui.COL_LINE, false, 4.0)


## Sea, city, hills and mountains: each with its name and a pattern of its own.
func _draw_bands(rc2In: Rect2) -> void:
	for intBand: int in ARR_BANDS.size():
		var fltLow: float = to_view(Vector2(0.0, float(ARR_BANDS[intBand][0]))).y
		var fltHigh: float = rc2In.position.y if intBand == ARR_BANDS.size() - 1 else to_view(Vector2(0.0, float(ARR_BANDS[intBand + 1][0]))).y
		if intBand % 2 == 1:
			draw_rect(Rect2(rc2In.position.x, fltHigh, rc2In.size.x, fltLow - fltHigh), Ui.COL_BLOCK)
		if intBand > 0:
			draw_line(Vector2(rc2In.position.x, fltLow), Vector2(rc2In.end.x, fltLow), Ui.COL_LINE, 1.0 if intBand > 1 else 2.5)
		var fltY: float = (fltLow + fltHigh) * 0.5
		var fltX: float = rc2In.position.x + 40.0
		while fltX < rc2In.end.x - 24.0:
			_draw_mark(intBand, Vector2(fltX, fltY))
			fltX += 74.0
		_words(str(ARR_BANDS[intBand][1]), Vector2(8.0, fltY + 6.0), HORIZONTAL_ALIGNMENT_LEFT)


func _draw_mark(intBand: int, vc2At: Vector2) -> void:
	var colMark: Color = Ui.COL_LINE
	match intBand:
		0:
			for intI: int in 2:
				draw_arc(vc2At + Vector2(float(intI) * 14.0 - 7.0, 0.0), 7.0, 0.0, PI, 8, colMark, 2.0)
		1:
			for intI: int in 3:
				var fltTall: float = [12.0, 19.0, 9.0][intI]
				draw_rect(Rect2(vc2At.x + float(intI) * 9.0 - 13.0, vc2At.y + 9.0 - fltTall, 7.0, fltTall), colMark)
		2:
			draw_arc(vc2At + Vector2(0.0, 6.0), 12.0, PI, TAU, 12, colMark, 2.0)
		3:
			draw_polyline(PackedVector2Array([vc2At + Vector2(-16.0, 14.0), vc2At + Vector2(0.0, -14.0), vc2At + Vector2(16.0, 14.0)]), colMark, 2.0)


## Words with their left or right end at a spot.
func _words(strWords: String, vc2At: Vector2, intSide: HorizontalAlignment) -> void:
	var fntWords: Font = get_theme_default_font()
	var fltWide: float = fntWords.get_string_size(strWords, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15).x
	draw_string(fntWords, vc2At - Vector2(fltWide if intSide == HORIZONTAL_ALIGNMENT_RIGHT else 0.0, 0.0), strWords, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, Ui.COL_SOFT)
