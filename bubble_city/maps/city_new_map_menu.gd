class_name CityNewMapMenu
extends PanelContainer
## The card behind "New map" on CityMapsMenu: a map from scratch. For each way from the start you pick what lies there (city, sea,
## farmland, plains, desert or mountains) and how far off it begins, then how big the city is, its lakes and how high the mountains are, with a picture
## that follows. Or you draw the land from the side as a line, as sea, flat city, hills and mountains (CityLandLine): straight across from west
## to east, from the middle out, or run through random noise. It is saved as a map of your own (OwnMaps) with these values (MapLayout). "Edit layout" on CityMapsMenu opens
## it again for a map that was made here; the hills set in the terrain editor stay as they are.
##
## Drop it in: make one, call open() and listen for closed and made.

signal closed
## bolEdit: straight on to the terrain editor.
signal made(intMap: int, intSeed: int, bolEdit: bool)

const VC2_PICTURE: Vector2 = Vector2(612.0, 408.0)

## The map being changed, or 0 for a new one; and the one whose hills it takes over, or 0.
var intMap: int = 0
var intFrom: int = 0
var intSeed: int = 1
var dicLayout: Dictionary[String, float] = {}
## The hills it keeps (LandValues). The mountains' height is set here.
var dicHills: Dictionary[String, float] = {}
## As it was when the card opened.
var dicWas: Dictionary[String, float] = {}
var nodTitle: Label
var nodPicture: RegionPicture
var nodAbout: Label
var nodSaid: Label
var nodName: LineEdit
var nodMake: Button
var nodMakeEdit: Button
var nodConfirm: ConfirmPopup
var nodFirst: Button
## By "north" and so on: its picks, slider, words, and label on the picture.
var dicPicks: Dictionary[String, GridContainer] = {}
var dicSliders: Dictionary[String, HSlider] = {}
var dicWords: Dictionary[String, Label] = {}
var dicLabels: Dictionary[String, Label] = {}
## The rows of the sliders, by name.
var dicRows: Dictionary[String, HBoxContainer] = {}
var nodWays: GridContainer
var nodDirections: VBoxContainer
var nodDrawn: VBoxContainer
var nodRest: GridContainer
var nodShapes: HBoxContainer
## The lines ("across" and "along"), and which one's point is picked.
var dicLines: Dictionary[String, CityLandLine] = {}
var strPicked: String = "across"
var intPicked: int = 0
var nodPoint: Label
var nodAdd: Button
var nodRemove: Button
## The drawn land as it is now, to know where the start falls.
var objDrawn: CityDrawnLand


func _ready() -> void:
	add_theme_stylebox_override("panel", Ui.card_style(0.94))
	custom_minimum_size = CityMapsMenu.VC2_CARD
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 14)
	add_child(nodColumn)
	var nodTop: HBoxContainer = HBoxContainer.new()
	nodColumn.add_child(nodTop)
	nodTitle = Ui.title("New map", 38)
	nodTop.add_child(nodTitle)
	nodTop.add_spacer(false)
	var nodBack: Button = Ui.side_button("Back to the maps", leave, 48.0)
	nodBack.size_flags_horizontal = Control.SIZE_FILL
	nodTop.add_child(nodBack)
	var nodSides: HBoxContainer = HBoxContainer.new()
	nodSides.add_theme_constant_override("separation", 24)
	nodSides.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodColumn.add_child(nodSides)
	_make_look(nodSides)
	_make_values(nodSides)
	nodConfirm = ConfirmPopup.new()
	nodConfirm.top_level = true # Over the whole screen, not laid out in this card.
	add_child(nodConfirm)
	hide()


func _make_look(nodSides: HBoxContainer) -> void:
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 10)
	nodSides.add_child(nodColumn)
	nodPicture = RegionPicture.new()
	nodPicture.custom_minimum_size = VC2_PICTURE
	nodColumn.add_child(nodPicture)
	var arrPlaces: Array[int] = [Control.PRESET_CENTER_TOP, Control.PRESET_CENTER_BOTTOM, Control.PRESET_CENTER_RIGHT, Control.PRESET_CENTER_LEFT]
	for intWay: int in MapLayout.STR_WAYS.size():
		var nodLabel: Label = Ui.text("", 19)
		nodLabel.add_theme_stylebox_override("normal", Ui.box(Color(Ui.COL_CARD, 0.8), Ui.COL_LINE, 0, 6.0))
		nodLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nodPicture.add_child(nodLabel)
		dicLabels[MapLayout.STR_WAYS[intWay]] = nodLabel
		nodLabel.set_anchors_and_offsets_preset(arrPlaces[intWay] as Control.LayoutPreset, Control.PRESET_MODE_MINSIZE, 8)
		nodLabel.grow_horizontal = [Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_END][intWay]
		nodLabel.grow_vertical = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH][intWay]
	nodAbout = Ui.soft("")
	nodColumn.add_child(nodAbout)
	var nodSpace: Control = Control.new()
	nodSpace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodColumn.add_child(nodSpace)
	nodSaid = Ui.soft("")
	nodColumn.add_child(nodSaid)
	nodName = LineEdit.new()
	nodName.placeholder_text = "Name for your map"
	nodName.max_length = OwnMaps.INT_NAME_LONG
	nodName.select_all_on_focus = true
	nodName.custom_minimum_size.y = 48.0
	nodName.add_theme_stylebox_override("normal", Ui.button_box(Ui.COL_CARD, Ui.COL_LINE, 2, 14.0))
	nodColumn.add_child(Ui.row("Name", nodName, 70.0))
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 12)
	nodColumn.add_child(nodRow)
	nodMakeEdit = Ui.side_button("Save, then edit terrain", _make.bind(true), 62.0, 10.0)
	nodRow.add_child(nodMakeEdit)
	nodMake = Ui.main_button("Save map", _make.bind(false), 62.0)
	nodMake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodRow.add_child(nodMake)


func _make_values(nodSides: HBoxContainer) -> void:
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 8)
	nodColumn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodSides.add_child(nodColumn)
	nodWays = Ui.picks(MapLayout.STR_WAYS_MADE, 0, _on_way, 0, 42.0, 18)
	nodFirst = nodWays.get_child(0) as Button
	nodColumn.add_child(Ui.row("Made by", nodWays, 84.0))
	nodDirections = VBoxContainer.new()
	nodDirections.add_theme_constant_override("separation", 8)
	nodColumn.add_child(nodDirections)
	for strWay: String in MapLayout.STR_WAYS:
		var nodInside: VBoxContainer = VBoxContainer.new()
		nodInside.add_theme_constant_override("separation", 4)
		nodDirections.add_child(_block(nodInside))
		var nodPicks: GridContainer = Ui.picks(MapLayout.STR_KINDS, 0, _on_kind.bind(strWay), 0, 40.0, 17)
		nodInside.add_child(Ui.row(strWay.capitalize(), nodPicks, 74.0))
		dicPicks[strWay] = nodPicks
		nodInside.add_child(_slider_row(strWay, "Begins at", MapLayout.ARR_NEAREST[0], MapLayout.FLT_FURTHEST, MapLayout.FLT_STEP, "How far from the start it begins."))
	_make_drawn(nodColumn)
	nodRest = GridContainer.new()
	nodRest.add_theme_constant_override("h_separation", 22)
	nodRest.add_theme_constant_override("v_separation", 2)
	nodColumn.add_child(_block(nodRest))
	for dicAbout: Dictionary[String, Array] in [MapLayout.DIC_DRAWN, MapLayout.DIC_SLIDERS]:
		for strValue: String in dicAbout:
			var arrAbout: Array = dicAbout[strValue]
			nodRest.add_child(_slider_row(strValue, str(arrAbout[0]), float(arrAbout[1]), float(arrAbout[2]), float(arrAbout[3]), str(arrAbout[5])))


static func _block(nodInside: Control) -> PanelContainer:
	var nodBlock: PanelContainer = Ui.block(nodInside)
	nodBlock.add_theme_stylebox_override("panel", Ui.box(Ui.COL_BLOCK, Ui.COL_BLOCK, 0, 8.0))
	return nodBlock


## The lines to draw the land with, and sliders and buttons that do the same as the mouse.
func _make_drawn(nodColumn: VBoxContainer) -> void:
	nodDrawn = VBoxContainer.new()
	nodDrawn.add_theme_constant_override("separation", 6)
	nodColumn.add_child(nodDrawn)
	nodShapes = HBoxContainer.new()
	nodShapes.add_theme_constant_override("separation", 8)
	nodDrawn.add_child(Ui.row("Begin with", nodShapes, 110.0))
	for strLine: String in MapLayout.DIC_HEIGHTS:
		var nodLine: CityLandLine = CityLandLine.new()
		nodLine.strLine = strLine
		nodLine.custom_minimum_size.y = 224.0 if strLine == "across" else 104.0
		nodLine.tooltip_text = "Drag a point, click beside them for a new one, right-click one to take it out."
		nodLine.changed.connect(_on_line.bind(strLine))
		nodLine.picked.connect(_on_picked.bind(strLine))
		nodLine.start_moved.connect(_on_start)
		nodDrawn.add_child(nodLine)
		dicLines[strLine] = nodLine
	var nodPoints: HBoxContainer = HBoxContainer.new()
	nodPoints.add_theme_constant_override("separation", 8)
	nodDrawn.add_child(nodPoints)
	nodPoints.add_child(_small_button("<", _step_point.bind(-1), "The point before"))
	nodPoint = Ui.text("", 18)
	nodPoint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodPoint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodPoints.add_child(nodPoint)
	nodPoints.add_child(_small_button(">", _step_point.bind(1), "The next point"))
	nodAdd = _small_button("Add a point", _add_point, "Halfway to the next point")
	nodPoints.add_child(nodAdd)
	nodRemove = _small_button("Remove", _remove_point, "Takes this point out")
	nodPoints.add_child(nodRemove)
	var nodMoves: HBoxContainer = HBoxContainer.new()
	nodMoves.add_theme_constant_override("separation", 22)
	nodDrawn.add_child(nodMoves)
	nodMoves.add_child(_slider_row("point_at", "Point along", 0.0, 1.0, 0.005, "Where the point is on the line."))
	nodMoves.add_child(_slider_row("point_up", "Point height", CityLandCurve.FLT_BOTTOM, CityLandCurve.FLT_TOP, 0.5, "How high the point is."))


func _small_button(strText: String, cbOnPress: Callable, strAbout: String) -> Button:
	var nodButton: Button = Ui.side_button(strText, cbOnPress, 36.0, 14.0)
	nodButton.size_flags_horizontal = Control.SIZE_FILL
	nodButton.add_theme_font_size_override("font_size", 18)
	nodButton.tooltip_text = strAbout
	return nodButton


## Words, a slider, and its value in words. strKey: the way, or the value's name.
func _slider_row(strKey: String, strWords: String, fltLeast: float, fltMost: float, fltStep: float, strAbout: String) -> HBoxContainer:
	var nodSlider: HSlider = Ui.slider(fltLeast, fltLeast, fltMost, fltStep, _on_slider.bind(strKey))
	nodSlider.tooltip_text = strAbout
	nodSlider.scrollable = false
	nodSlider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dicSliders[strKey] = nodSlider
	var nodRow: HBoxContainer = Ui.row(strWords, nodSlider, 150.0)
	(nodRow.get_child(0) as Label).add_theme_font_size_override("font_size", 19)
	var nodValue: Label = Ui.text("", 19)
	nodValue.custom_minimum_size.x = 190.0
	nodValue.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	nodRow.add_child(nodValue)
	dicWords[strKey] = nodValue
	nodRow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dicRows[strKey] = nodRow
	return nodRow


## intMapIn: 0 for a new map, else one made here whose layout to change; bolCopy: as another map, leaving that one as it is.
func open(intMapIn: int, intSeedIn: int, bolCopy: bool) -> void:
	intFrom = intMapIn
	intMap = 0 if bolCopy else intMapIn
	intSeed = intSeedIn
	dicLayout = MapLayout.fitted(OwnMaps.layout_of(intFrom))
	dicHills = OwnMaps.values_of(intFrom)
	# The terrain editor may have set it since.
	dicLayout["mountain_height"] = dicHills.get("fltMountains", dicLayout["mountain_height"])
	dicHills.erase("fltMountains")
	dicWas = dicLayout.duplicate()
	nodTitle.text = "New map" if intMap == 0 else "Edit layout"
	nodName.text = OwnMaps.free_name(OwnMaps.name_of(intFrom) if intFrom != 0 else "My map", intMap)
	nodSaid.text = "The game's maps stay as they are. The hills are set in the terrain editor."
	nodMake.text = "Save map" if intMap == 0 else "Save changes"
	strPicked = "across"
	intPicked = 0
	show()
	_show_values()
	nodFirst.grab_focus.call_deferred()


func _on_kind(intKind: int, strWay: String) -> void:
	dicLayout[strWay + "_is"] = float(intKind)
	_show_values()


func _on_way(intWay: int) -> void:
	if intWay == MapLayout.way_of(dicLayout):
		return
	if intWay == MapLayout.Way.DIRECTIONS:
		dicLayout["made_by"] = 0.0
		_show_values()
	else:
		_on_shape(intWay, 0)


## One of the lines to begin with.
func _on_shape(intWay: int, intShape: int) -> void:
	MapLayout.use_shape(dicLayout, intWay, intShape)
	strPicked = "across"
	intPicked = 0
	_show_values()


func _on_line(pckPoints: PackedVector2Array, strLine: String) -> void:
	MapLayout.set_line(dicLayout, strLine, pckPoints)


## Comes after every change of a line, too.
func _on_picked(intPoint: int, strLine: String) -> void:
	strPicked = strLine
	intPicked = intPoint
	_show_values()


func _on_start(fltAt: float) -> void:
	dicLayout["start_at"] = fltAt
	_show_values()


## Through the points of the first line, then the second's, and round.
func _step_point(intBy: int) -> void:
	var intPoint: int = intPicked + intBy
	if intPoint < 0 or intPoint >= dicLines[strPicked].pckLine.size():
		if dicLines["along"].visible:
			strPicked = "along" if strPicked == "across" else "across"
		intPoint = 0 if intBy > 0 else dicLines[strPicked].pckLine.size() - 1
	_on_picked(intPoint, strPicked)


func _add_point() -> void:
	var pckLine: PackedVector2Array = dicLines[strPicked].pckLine
	var intPoint: int = mini(intPicked, pckLine.size() - 2)
	var fltAt: float = (pckLine[intPoint].x + pckLine[intPoint + 1].x) * 0.5
	dicLines[strPicked].add(Vector2(fltAt, snappedf(CityLandCurve.height_of(pckLine, fltAt), 0.5)))


func _remove_point() -> void:
	dicLines[strPicked].remove(intPicked)


func _on_slider(fltValue: float, strKey: String) -> void:
	if strKey.begins_with("point_"):
		var vc2P: Vector2 = dicLines[strPicked].pckLine[intPicked]
		dicLines[strPicked].move(intPicked, Vector2(fltValue, vc2P.y) if strKey == "point_at" else Vector2(vc2P.x, fltValue))
		return
	dicLayout[strKey + "_at" if MapLayout.STR_WAYS.has(strKey) else strKey] = fltValue
	_show_values()


## Everything on the card as the values are now.
func _show_values() -> void:
	dicLayout = MapLayout.fitted(dicLayout)
	var intWay: int = MapLayout.way_of(dicLayout)
	var bolDrawn: bool = intWay != MapLayout.Way.DIRECTIONS
	for intPick: int in nodWays.get_child_count():
		(nodWays.get_child(intPick) as Button).set_pressed_no_signal(intPick == intWay)
	nodDirections.visible = not bolDrawn
	nodDrawn.visible = bolDrawn
	nodRest.columns = 2 if bolDrawn else 1
	for dicAbout: Dictionary[String, Array] in [MapLayout.DIC_DRAWN, MapLayout.DIC_SLIDERS]:
		for strValue: String in dicAbout:
			dicSliders[strValue].set_value_no_signal(dicLayout[strValue])
			dicWords[strValue].text = MapLayout.text(strValue, dicLayout[strValue])
			_fit_row(strValue, bolDrawn)
	for strValue: String in MapLayout.DIC_DRAWN:
		dicRows[strValue].visible = bolDrawn
	_show_use("lake_size", dicLayout["lakes"] > 0.0, "No lakes yet")
	_show_use("mountain_height", MapLayout.has_mountains(dicLayout), "Draw one first" if bolDrawn else "Pick Mountains above")
	nodMake.disabled = false
	nodMakeEdit.disabled = false
	var resPreset: CityRegionPreset = OwnMaps.made_from(OwnMaps.blank_base(), dicHills, "", dicLayout)
	if bolDrawn:
		_show_drawn(intWay, resPreset)
		return
	_show_directions()
	var fltAcross: float = MapLayout.across(dicLayout, VC2_PICTURE.x / VC2_PICTURE.y)
	nodAbout.text = "City number %d. The dot is where you start; the picture is %d km across." % [intSeed, roundi(fltAcross / 1000.0)]
	nodPicture.show_preset(resPreset, intSeed, fltAcross)


func _show_directions() -> void:
	for strWay: String in MapLayout.STR_WAYS:
		var intKind: int = MapLayout.kind_of(dicLayout, strWay)
		var bolCity: bool = intKind == MapLayout.Kind.CITY
		for intPick: int in dicPicks[strWay].get_child_count():
			(dicPicks[strWay].get_child(intPick) as Button).set_pressed_no_signal(intPick == intKind)
		var nodSlider: HSlider = dicSliders[strWay]
		nodSlider.set_block_signals(true)
		nodSlider.min_value = MapLayout.ARR_NEAREST[intKind]
		nodSlider.value = dicLayout[strWay + "_at"]
		nodSlider.set_block_signals(false)
		nodSlider.editable = not bolCity
		nodSlider.focus_mode = Control.FOCUS_NONE if bolCity else Control.FOCUS_ALL
		nodSlider.modulate.a = 0.35 if bolCity else 1.0
		var strAt: String = MapLayout.text("", dicLayout[strWay + "_at"])
		dicWords[strWay].text = "-" if bolCity else strAt
		dicLabels[strWay].text = "%s: %s" % [strWay.capitalize(), "city" if bolCity else "%s at %s" % [MapLayout.STR_KINDS[intKind].to_lower(), strAt]]


## The lines, the point picked, and the whole of the drawn land in the picture.
func _show_drawn(intWay: int, resPreset: CityRegionPreset) -> void:
	var resSettings: CitySettings = (load(LandSurvey.STR_CITY_SETTINGS) as CitySettings).duplicate() as CitySettings
	resSettings.intMasterSeed = intSeed
	objDrawn = CityDrawnLand.new(resPreset.resLandCurve, resSettings.system_seed("layout"))
	for nodOld: Node in nodShapes.get_children():
		if int(nodOld.get_meta("way", 0)) != intWay:
			nodShapes.remove_child(nodOld)
			nodOld.queue_free()
	if nodShapes.get_child_count() == 0:
		var arrShapes: Array = MapLayout.DIC_SHAPES[intWay]
		for intShape: int in arrShapes.size():
			var nodShape: Button = _small_button(str(arrShapes[intShape][0]), _on_shape.bind(intWay, intShape), "Puts this line in instead of yours")
			nodShape.set_meta("way", intWay)
			nodShapes.add_child(nodShape)
	var nodAcross: CityLandLine = dicLines["across"]
	var nodAlong: CityLandLine = dicLines["along"]
	nodAlong.visible = intWay == MapLayout.Way.LINE
	nodAcross.custom_minimum_size.y = 224.0 if nodAlong.visible else 334.0
	if strPicked == "along" and not nodAlong.visible:
		strPicked = "across"
	var fltKm: float = dicLayout["across"] / 1000.0
	nodAcross.fltWobble = dicLayout["wobble"]
	nodAcross.fltStartAt = objDrawn.vc2Start.x if intWay != MapLayout.Way.NOISE and objDrawn.bolFlat else -1.0
	nodAcross.bolStartMoves = nodAcross.fltStartAt >= 0.0
	nodAlong.fltStartAt = objDrawn.vc2Start.y if objDrawn.bolFlat else -1.0
	nodAcross.strLeft = ["", "West", "Middle", "The noise's lowest spots"][intWay]
	nodAcross.strRight = ["", "East, %d km on" % roundi(fltKm), "%d km out" % roundi(fltKm * 0.5), "Its highest spots"][intWay]
	nodAlong.strLeft = "North"
	nodAlong.strRight = "South, %d km on" % roundi(fltKm)
	for strLine: String in dicLines:
		var pckLine: PackedVector2Array = MapLayout.line_of(dicLayout, strLine)
		if strLine == strPicked:
			intPicked = clampi(intPicked, 0, pckLine.size() - 1)
		dicLines[strLine].show_line(pckLine, intPicked if strLine == strPicked else -1)
	_show_point(fltKm * (0.5 if intWay == MapLayout.Way.MIDDLE else 1.0), intWay)
	_show_use("wobble_size", dicLayout["wobble"] > 0.0, "No wobble")
	var vc3Shown: Vector3 = objDrawn.picture(VC2_PICTURE.x / VC2_PICTURE.y)
	_show_labels(vc3Shown, intWay)
	nodMake.disabled = not objDrawn.bolFlat
	nodMakeEdit.disabled = not objDrawn.bolFlat
	if objDrawn.bolFlat:
		nodAbout.text = "City number %d. The dot is where you start; the picture is %d km across. The land carries on past it." % [intSeed, roundi(vc3Shown.z / 1000.0)]
	else:
		nodAbout.text = "There is nowhere to start yet: bring some of the line into \"Flat city\"."
	nodPicture.show_preset(resPreset, intSeed, vc3Shown.z, Vector2(vc3Shown.x, vc3Shown.y))


## What the point picked is, and its two sliders.
func _show_point(fltKm: float, intWay: int) -> void:
	var pckLine: PackedVector2Array = dicLines[strPicked].pckLine
	var vc2P: Vector2 = pckLine[intPicked]
	var bolEnd: bool = intPicked == 0 or intPicked == pckLine.size() - 1
	var strIs: String = CityLandCurve.word(vc2P.y)
	if strPicked == "along":
		strIs = "level" if absf(vc2P.y) < 0.5 else ("lifts" if vc2P.y > 0.0 else "sinks")
	nodPoint.text = "%sPoint %d of %d: %s" % ["" if intWay != MapLayout.Way.LINE else ("West to east. " if strPicked == "across" else "North to south. "), intPicked + 1, pckLine.size(), strIs]
	nodRemove.disabled = bolEnd
	nodAdd.disabled = pckLine.size() >= MapLayout.INT_POINTS
	var vc2Range: Vector2 = MapLayout.DIC_HEIGHTS[strPicked]
	dicSliders["point_up"].set_block_signals(true)
	dicSliders["point_up"].min_value = vc2Range.x
	dicSliders["point_up"].max_value = vc2Range.y
	dicSliders["point_up"].value = vc2P.y
	dicSliders["point_up"].set_block_signals(false)
	dicSliders["point_at"].set_value_no_signal(vc2P.x)
	dicWords["point_up"].text = "%.1f" % vc2P.y
	dicWords["point_at"].text = "%d%%" % roundi(vc2P.x * 100.0) if intWay == MapLayout.Way.NOISE else "%.1f km" % (vc2P.x * fltKm)
	_fit_row("point_up", true)
	_fit_row("point_at", true)
	_show_use("point_at", not bolEnd, "An end")


## What lies at the picture's edges.
func _show_labels(vc3Shown: Vector3, intWay: int) -> void:
	for intSide: int in MapLayout.STR_WAYS.size():
		var strWay: String = MapLayout.STR_WAYS[intSide]
		var vc2At: Vector2 = Vector2(vc3Shown.x, vc3Shown.y) + CityRegion.ARR_DIRECTIONS[intSide] * Vector2(vc3Shown.z, vc3Shown.z * VC2_PICTURE.y / VC2_PICTURE.x) * 0.49
		dicLabels[strWay].text = strWay.capitalize() if intWay == MapLayout.Way.NOISE else "%s: %s" % [strWay.capitalize(), CityLandCurve.word(objDrawn.drawn(vc2At.x, vc2At.y))]


## Two rows beside each other have less room for their words.
func _fit_row(strValue: String, bolHalf: bool) -> void:
	(dicRows[strValue].get_child(0) as Label).custom_minimum_size.x = 128.0 if bolHalf else 150.0
	dicWords[strValue].custom_minimum_size.x = 132.0 if bolHalf else 190.0
	dicSliders[strValue].custom_minimum_size.x = 90.0 if bolHalf else 200.0
	for nodText: Label in [dicRows[strValue].get_child(0) as Label, dicWords[strValue]]:
		nodText.add_theme_font_size_override("font_size", 17 if bolHalf else 19)


## A slider that does nothing as things are is off, and its words say what it needs.
func _show_use(strValue: String, bolUsed: bool, strNeeds: String) -> void:
	dicSliders[strValue].editable = bolUsed
	dicSliders[strValue].focus_mode = Control.FOCUS_ALL if bolUsed else Control.FOCUS_NONE
	dicSliders[strValue].modulate.a = 1.0 if bolUsed else 0.35
	if not bolUsed:
		dicWords[strValue].text = strNeeds


func _make(bolEdit: bool) -> void:
	var intSaved: int = OwnMaps.save(intMap, nodName.text, OwnMaps.blank_base(), dicHills, dicLayout)
	if intSaved == 0:
		nodSaid.text = "The map could not be saved."
		return
	RegionPicture.forget(intSaved)
	made.emit(intSaved, intSeed, bolEdit)


## Asks first if something would be lost. Also for Esc.
func leave() -> void:
	if dicLayout != dicWas and not await nodConfirm.ask("Leave without saving?", "What you set for this map is not saved.", "Leave", "Stay here"):
		nodFirst.grab_focus()
		return
	closed.emit()
