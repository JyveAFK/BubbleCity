class_name PhoneFactionsApp
extends PhoneApp
## The phone's factions: a bar for each showing how you stand with them, from hated on the left to
## trusted on the right. A bar to the right is solid, one to the left is striped, and each has its
## number and a word beside it, so nothing depends on the colours. At the top, whose area you are in,
## and what a garage of theirs would charge you.

const FLT_ROW: float = 74.0

var objFactions: CityFactions
var nodPlayer: CityPlayer
var nodOrigin: CityOrigin
var nodArea: Label
var nodCharge: Label
var nodChart: Control


func setup(objFactionsIn: CityFactions, nodPlayerIn: CityPlayer, nodOriginIn: CityOrigin) -> void:
	strName = "Factions"
	objFactions = objFactionsIn
	nodPlayer = nodPlayerIn
	nodOrigin = nodOriginIn


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	nodArea = CityPhone.line("", 17)
	add_child(nodArea)
	nodCharge = CityPhone.line("", 14)
	add_child(nodCharge)
	nodChart = Control.new()
	nodChart.name = "Chart"
	nodChart.custom_minimum_size = Vector2(0.0, FLT_ROW * float(CityFactions.STR_NAMES.size()) + 20.0)
	nodChart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodChart.draw.connect(_draw_chart)
	add_child(nodChart)
	add_child(CityPhone.line("Delivery: +%d (fast: +%d), their rival -%d. Trusted opens upgrades" % [objFactions.resSettings.intDelivery, objFactions.resSettings.intFastDelivery, objFactions.resSettings.intRivalLoses], 13))


func refresh() -> void:
	var vc3At: Vector3 = nodPlayer.nodCamera.global_position
	var fltX: float = nodOrigin.world_x(vc3At.x)
	var fltZ: float = nodOrigin.world_z(vc3At.z)
	var intFaction: int = CityFactions.of_people(CityGen.people_at(fltX, fltZ))
	nodArea.text = "You are in: %s area" % GarageService.STR_WHOSE[intFaction]
	nodCharge.text = "Garages here: %s, %s" % [objFactions.price_text(intFaction), objFactions.time_text(intFaction)]
	nodChart.queue_redraw()


func _draw_chart() -> void:
	var fltWide: float = nodChart.size.x
	var fltMiddle: float = fltWide * 0.5
	var fltHalf: float = fltMiddle - 6.0
	var fltMost: float = float(objFactions.resSettings.intMost)
	var intRows: int = CityFactions.STR_NAMES.size()
	for intI: int in range(intRows):
		var fltTop: float = FLT_ROW * float(intI) + 4.0
		var intStanding: int = objFactions.arrStanding[intI]
		_write(Vector2(0.0, fltTop + 16.0), CityFactions.STR_NAMES[intI], 18, Color.WHITE)
		_write(Vector2(fltWide, fltTop + 16.0), "%s  %s" % [objFactions.word(intI), CityFactions.signed(intStanding)], 17, Color.WHITE, true)
		_write(Vector2(0.0, fltTop + 31.0), CityFactions.STR_MEMBERS[intI], 12, Color(Ui.COL_TEXT, 0.75))
		_write(Vector2(fltWide, fltTop + 31.0), "rival: %s" % CityFactions.STR_NAMES[CityFactions.ARR_RIVALS[intI]], 12, Color(Ui.COL_TEXT, 0.75), true)
		var rctTrack: Rect2 = Rect2(fltMiddle - fltHalf, fltTop + 38.0, fltHalf * 2.0, 18.0)
		nodChart.draw_rect(rctTrack, Color(1.0, 1.0, 1.0, 0.07))
		var fltLong: float = fltHalf * clampf(absf(float(intStanding)) / fltMost, 0.0, 1.0)
		if intStanding > 0:
			nodChart.draw_rect(Rect2(fltMiddle, rctTrack.position.y, fltLong, 18.0), Ui.COL_ACCENT)
		elif intStanding < 0:
			_draw_striped(Rect2(fltMiddle - fltLong, rctTrack.position.y, fltLong, 18.0))
		for intWord: int in [-objFactions.resSettings.intTrusted, -objFactions.resSettings.intLiked, objFactions.resSettings.intLiked, objFactions.resSettings.intTrusted]:
			var fltX: float = fltMiddle + fltHalf * float(intWord) / fltMost
			nodChart.draw_line(Vector2(fltX, rctTrack.end.y - 4.0), Vector2(fltX, rctTrack.end.y + 2.0), Color(Ui.COL_TEXT, 0.5), 1.0)
		nodChart.draw_rect(rctTrack, Color(Ui.COL_TEXT, 0.35), false, 1.0)
		nodChart.draw_line(Vector2(fltMiddle, rctTrack.position.y - 3.0), Vector2(fltMiddle, rctTrack.end.y + 3.0), Color.WHITE, 2.0)
	var fltFoot: float = FLT_ROW * float(intRows) + 12.0
	_write(Vector2(0.0, fltFoot), "< hated", 13, Ui.COL_TEXT)
	_write(Vector2(fltMiddle - 4.0, fltFoot), "0", 13, Ui.COL_TEXT)
	_write(Vector2(fltWide, fltFoot), "trusted >", 13, Ui.COL_TEXT, true)


## An outlined box with slanting stripes.
func _draw_striped(rctBar: Rect2) -> void:
	var colBar: Color = Color(1.0, 0.72, 0.35)
	nodChart.draw_rect(rctBar, Color(colBar, 0.2))
	var fltX: float = rctBar.position.x - rctBar.size.y
	while fltX < rctBar.end.x:
		var fltA: float = maxf(fltX, rctBar.position.x)
		var fltB: float = minf(fltX + rctBar.size.y, rctBar.end.x)
		nodChart.draw_line(Vector2(fltA, rctBar.end.y - (fltA - fltX)), Vector2(fltB, rctBar.end.y - (fltB - fltX)), colBar, 2.0, true)
		fltX += 7.0
	nodChart.draw_rect(rctBar, colBar, false, 1.5)


func _write(vc2At: Vector2, strText: String, intSize: int, colText: Color, bolRight: bool = false) -> void:
	var fntText: Font = get_theme_default_font()
	var fltLeft: float = fntText.get_string_size(strText, HORIZONTAL_ALIGNMENT_LEFT, -1, intSize).x if bolRight else 0.0
	nodChart.draw_string(fntText, vc2At - Vector2(fltLeft, 0.0), strText, HORIZONTAL_ALIGNMENT_LEFT, -1, intSize, colText)
