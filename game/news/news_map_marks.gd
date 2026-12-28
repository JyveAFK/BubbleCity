class_name NewsMapMarks
extends RefCounted
## Draws the news on the maps (CityMapView calls it): an event's area has a dashed outline, with stripes across
## it once it has started; jammed roads have bars across them; a closed road is crossed out with an X, a street into a
## lockdown has a bar across it and a police checkpoint a badge with a P; a race's route has arrows along it; and
## each has its name beside it. So all of it can be told apart without the colours.

const COL_NEWS: Color = Color(1.0, 0.78, 0.2)
## The X on a closed road, pixels.
const FLT_X: float = 11.0
const INT_NAME: int = 15


## Under the route and the pins. trnMap: scene metres (x, z) to the frame's pixels.
static func draw_areas(nodOn: Control, trnMap: Transform2D, nodNews: CityNews) -> void:
	for objEvent: NewsEvent in nodNews.shown():
		if not objEvent.has_place():
			continue
		var trnEvent: Transform2D = _event_frame(objEvent, trnMap, nodNews.nodOrigin)
		if not objEvent.pckRoute.is_empty():
			nodOn.draw_polyline(trnEvent * objEvent.pckRoute, Ui.COL_CARD, 7.0)
			nodOn.draw_polyline(trnEvent * objEvent.pckRoute, COL_NEWS, 3.0)
			nodOn.draw_multiline(trnEvent * objEvent.pckBars, Ui.COL_CARD, 6.0)
			nodOn.draw_multiline(trnEvent * objEvent.pckBars, COL_NEWS, 3.0)
			continue
		if objEvent.is_on() and not objEvent.pckBars.is_empty():
			nodOn.draw_multiline(trnEvent * objEvent.pckBars, Ui.COL_CARD, 5.0)
			nodOn.draw_multiline(trnEvent * objEvent.pckBars, COL_NEWS, 2.5)
		elif objEvent.is_on() and not objEvent.pckStripes.is_empty():
			nodOn.draw_multiline(trnEvent * objEvent.pckStripes, Color(COL_NEWS, 0.4), 2.0)
		if not objEvent.pckDashes.is_empty():
			nodOn.draw_multiline(trnEvent * objEvent.pckDashes, Ui.COL_CARD, 6.0)
			nodOn.draw_multiline(trnEvent * objEvent.pckDashes, COL_NEWS, 3.0)


## Over everything but you: the closed roads and the names. The time is only on the big map.
static func draw_names(nodOn: Control, trnMap: Transform2D, nodNews: CityNews, bolBig: bool) -> void:
	var fntName: Font = nodOn.get_theme_default_font()
	for objEvent: NewsEvent in nodNews.shown():
		for objClosure: NewsClosure in objEvent.arrClosures:
			if objClosure.intKind != NewsClosure.Kind.SHUT:
				_draw_row(nodOn, trnMap, objClosure, nodNews.nodOrigin)
				continue
			_draw_closed(nodOn, trnMap, objClosure, nodNews.nodOrigin)
	for objEvent: NewsEvent in nodNews.shown():
		if not objEvent.has_place():
			continue
		var vc2At: Vector2 = trnMap * Vector2(nodNews.nodOrigin.scene_x(objEvent.fltX), nodNews.nodOrigin.scene_z(objEvent.fltZ))
		var strName: String = "! " + objEvent.short_name()
		var arrLines: Array[String] = [strName]
		if bolBig:
			arrLines.append(nodNews.when_text(objEvent))
		if objEvent.resKind.bolCloses:
			vc2At.y += FLT_X + 14.0
		for intI: int in range(arrLines.size()):
			var intSize: int = INT_NAME if intI == 0 else INT_NAME - 2
			var fltWide: float = fntName.get_string_size(arrLines[intI], HORIZONTAL_ALIGNMENT_LEFT, -1, intSize).x
			var vc2Text: Vector2 = vc2At + Vector2(fltWide * -0.5, 5.0 + float(intI) * 17.0)
			if not Rect2(Vector2(-fltWide, -20.0), nodOn.size + Vector2(fltWide, 40.0)).has_point(vc2Text):
				continue
			nodOn.draw_string_outline(fntName, vc2Text, arrLines[intI], HORIZONTAL_ALIGNMENT_LEFT, -1, intSize, 7, Ui.COL_CARD)
			nodOn.draw_string(fntName, vc2Text, arrLines[intI], HORIZONTAL_ALIGNMENT_LEFT, -1, intSize, COL_NEWS)


## A garage's pumps are dry: a bar across its badge.
static func draw_dry(nodOn: Control, vc2At: Vector2, bolNamed: bool) -> void:
	nodOn.draw_line(vc2At + Vector2(-11.0, 11.0), vc2At + Vector2(11.0, -11.0), Ui.COL_CARD, 6.0)
	nodOn.draw_line(vc2At + Vector2(-11.0, 11.0), vc2At + Vector2(11.0, -11.0), COL_NEWS, 3.0)
	if bolNamed:
		var fntName: Font = nodOn.get_theme_default_font()
		nodOn.draw_string_outline(fntName, vc2At + Vector2(-29.0, 25.0), "no fuel", HORIZONTAL_ALIGNMENT_CENTER, 58.0, 13, 6, Ui.COL_CARD)
		nodOn.draw_string(fntName, vc2At + Vector2(-29.0, 25.0), "no fuel", HORIZONTAL_ALIGNMENT_CENTER, 58.0, 13, COL_NEWS)


static func _event_frame(objEvent: NewsEvent, trnMap: Transform2D, nodOrigin: CityOrigin) -> Transform2D:
	return trnMap * Transform2D(0.0, Vector2(nodOrigin.scene_x(objEvent.fltBaseX), nodOrigin.scene_z(objEvent.fltBaseZ)))


## A lockdown's bar across a street, or a checkpoint's badge.
static func _draw_row(nodOn: Control, trnMap: Transform2D, objClosure: NewsClosure, nodOrigin: CityOrigin) -> void:
	var vc2At: Vector2 = trnMap * Vector2(nodOrigin.scene_x(objClosure.fltX), nodOrigin.scene_z(objClosure.fltZ))
	if not Rect2(Vector2.ZERO, nodOn.size).grow(12.0).has_point(vc2At):
		return
	if objClosure.intKind == NewsClosure.Kind.ROW:
		var vc2Way: Vector2 = trnMap.basis_xform(objClosure.vc2Way).normalized()
		var vc2Side: Vector2 = Vector2(-vc2Way.y, vc2Way.x) * 7.0
		nodOn.draw_line(vc2At - vc2Side * 1.25, vc2At + vc2Side * 1.25, Ui.COL_CARD, 7.0)
		nodOn.draw_line(vc2At - vc2Side, vc2At + vc2Side, Color.WHITE, 3.5)
		return
	nodOn.draw_rect(Rect2(vc2At - Vector2(10.0, 10.0), Vector2(20.0, 20.0)), Ui.COL_CARD)
	nodOn.draw_rect(Rect2(vc2At - Vector2(8.0, 8.0), Vector2(16.0, 16.0)), Color.WHITE)
	nodOn.draw_string(nodOn.get_theme_default_font(), vc2At + Vector2(-8.0, 5.5), "P", HORIZONTAL_ALIGNMENT_CENTER, 16.0, 15, Color.BLACK)


static func _draw_closed(nodOn: Control, trnMap: Transform2D, objClosure: NewsClosure, nodOrigin: CityOrigin) -> void:
	var pckEnds: PackedVector2Array = PackedVector2Array()
	for intEnd: int in range(2):
		pckEnds.append(trnMap * Vector2(nodOrigin.scene_x(objClosure.end_x(intEnd)), nodOrigin.scene_z(objClosure.end_z(intEnd))))
	nodOn.draw_line(pckEnds[0], pckEnds[1], Ui.COL_CARD, 8.0)
	nodOn.draw_dashed_line(pckEnds[0], pckEnds[1], COL_NEWS, 4.0, 7.0)
	var vc2Mid: Vector2 = (pckEnds[0] + pckEnds[1]) * 0.5
	for arrStroke: Array in [[Ui.COL_CARD, 9.0], [Color.WHITE, 4.0]]:
		for fltSide: float in [-1.0, 1.0]:
			nodOn.draw_line(vc2Mid + Vector2(-FLT_X, -FLT_X * fltSide), vc2Mid + Vector2(FLT_X, FLT_X * fltSide), arrStroke[0], arrStroke[1])
