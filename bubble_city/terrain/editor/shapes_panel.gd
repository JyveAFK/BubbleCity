class_name ShapesPanel
extends VBoxContainer
## The "Pits and mesas" page of the terrain editor's column (TerrainPanel): put a pit, mound, canyon or mesa (CityLandform) on the land, size and
## turn the one picked, and scatter canyons and mesas over the open country. It works on LandValues' numbers; TerrainEditor says where
## things go, as only it knows what you look at.

signal changed(dicValues: Dictionary[String, float])
signal picked(intForm: int)
signal add_pressed(intKind: int)
signal here_pressed
signal go_pressed

## Value -> [words, least, most, step, about it].
const DIC_FORM: Dictionary[String, Array] = {
	"long": ["Length", 100.0, 6000.0, 50.0, "From rim to rim, along it."],
	"wide": ["Width", 100.0, 3000.0, 50.0, "From rim to rim, across it."],
	"turn": ["Turned", 0.0, 175.0, 5.0, "0 is west to east, 90 is north to south."],
	"height": ["Depth", 5.0, 300.0, 5.0, "From the land round it to its floor, or its top. Near water a pit comes out shallower, so that it stays dry."],
	"steep": ["Steepness", 0.05, 2.0, 0.05, "How steep its sides are. 100% is 45 degrees."],
}
const ARR_WILD: Array[String] = ["fltCanyonDepth", "fltMesaHeight"]

var dicValues: Dictionary[String, float] = {}
var arrForms: Array[CityLandform] = []
var intPicked: int = -1
var dicSliders: Dictionary[String, HSlider] = {}
var dicWords: Dictionary[String, Label] = {}
var arrAdd: Array[Button] = []
var nodPicked: VBoxContainer
var nodName: Label
var nodStreets: GridContainer
var nodStreetsRow: HBoxContainer
var nodAbout: Label
var nodHeightWords: Label


## bolWild: the map has open country to scatter things over.
func setup(dicNow: Dictionary[String, float], bolWild: bool) -> void:
	dicValues = dicNow
	arrForms = LandValues.shapes_of(dicValues)
	intPicked = arrForms.size() - 1
	add_theme_constant_override("separation", 6)
	add_child(Ui.soft("Put one on the land where you look:", 15))
	var nodAdd: GridContainer = GridContainer.new()
	nodAdd.columns = 4
	nodAdd.add_theme_constant_override("h_separation", 6)
	add_child(nodAdd)
	for intKind: int in CityLandform.STR_KINDS.size():
		var nodNew: Button = _button("+ " + CityLandform.STR_KINDS[intKind], func() -> void: add_pressed.emit(intKind))
		nodAdd.add_child(nodNew)
		arrAdd.append(nodNew)
	nodPicked = VBoxContainer.new()
	nodPicked.add_theme_constant_override("separation", 4)
	add_child(nodPicked)
	var nodWhich: HBoxContainer = HBoxContainer.new()
	nodPicked.add_child(nodWhich)
	var nodBefore: Button = _button("<", _step.bind(-1))
	var nodNext: Button = _button(">", _step.bind(1))
	nodName = Ui.text("", 18)
	nodName.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodName.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for nodEnd: Button in [nodBefore, nodNext] as Array[Button]:
		nodEnd.size_flags_horizontal = Control.SIZE_FILL
		nodEnd.custom_minimum_size.x = 44.0
	nodWhich.add_child(nodBefore)
	nodWhich.add_child(nodName)
	nodWhich.add_child(nodNext)
	var nodDo: HBoxContainer = HBoxContainer.new()
	nodDo.add_theme_constant_override("separation", 6)
	nodPicked.add_child(nodDo)
	nodDo.add_child(_button("Bring it here", func() -> void: here_pressed.emit()))
	nodDo.add_child(_button("Fly to it", func() -> void: go_pressed.emit()))
	nodDo.add_child(_button("Remove", _remove))
	nodPicked.add_child(Ui.soft("Or click on the land to put it there.", 15))
	nodStreets = Ui.picks(["Open land", "Streets cross it"] as Array[String], 0, _on_streets, 0, 36.0, 16)
	nodStreetsRow = Ui.row("On it", nodStreets, 60.0)
	(nodStreetsRow.get_child(0) as Label).add_theme_font_size_override("font_size", 18)
	nodPicked.add_child(nodStreetsRow)
	for strValue: String in DIC_FORM:
		_make_slider(nodPicked, strValue, DIC_FORM[strValue], 100.0, _on_form.bind(strValue))
	nodAbout = Ui.soft("", 15)
	nodAbout.custom_minimum_size.y = 42.0
	nodPicked.add_child(nodAbout)
	add_child(HSeparator.new())
	add_child(Ui.soft("Scattered over the open country (plains and desert), away from the city and its farms:" if bolWild
		else "This map has no open country (plains or desert) to scatter canyons and mesas over. You can still put your own on it.", 15))
	for strValue: String in ARR_WILD:
		_make_slider(self, strValue, LandValues.DIC_SLIDERS[strValue], float(dicValues.get(strValue, 0.0)), _on_wild.bind(strValue))
		dicWords[strValue].text = LandValues.text(strValue, float(dicValues.get(strValue, 0.0)))
		dicSliders[strValue].editable = bolWild
		dicSliders[strValue].focus_mode = Control.FOCUS_ALL if bolWild else Control.FOCUS_NONE
		(dicSliders[strValue].get_parent() as Control).visible = bolWild
	show_picked()


static func _button(strText: String, cbOnPress: Callable) -> Button:
	var nodButton: Button = Ui.side_button(strText, cbOnPress, 38.0, 8.0)
	nodButton.add_theme_font_size_override("font_size", 17)
	return nodButton


func _make_slider(nodIn: Container, strValue: String, arrAbout: Array, fltNow: float, cbOnChange: Callable) -> void:
	var nodBox: VBoxContainer = VBoxContainer.new()
	nodBox.add_theme_constant_override("separation", 0)
	nodIn.add_child(nodBox)
	var nodTop: HBoxContainer = HBoxContainer.new()
	nodBox.add_child(nodTop)
	var nodWhat: Label = Ui.text(arrAbout[0], 18)
	nodWhat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodTop.add_child(nodWhat)
	if strValue == "height":
		nodHeightWords = nodWhat
	var nodValue: Label = Ui.text("", 18)
	nodTop.add_child(nodValue)
	dicWords[strValue] = nodValue
	var nodSlider: HSlider = Ui.slider(fltNow, arrAbout[1], arrAbout[2], arrAbout[3], cbOnChange)
	nodSlider.custom_minimum_size.y = 22.0
	nodSlider.tooltip_text = arrAbout[4]
	nodSlider.scrollable = false
	nodBox.add_child(nodSlider)
	dicSliders[strValue] = nodSlider


## The one picked, or null.
func form() -> CityLandform:
	return arrForms[intPicked] if intPicked >= 0 and intPicked < arrForms.size() else null


## Puts a new one at a world spot and picks it.
func add(intKind: int, fltX: float, fltZ: float) -> void:
	if arrForms.size() >= LandValues.INT_SHAPES_MOST:
		return
	arrForms.append(LandValues.new_shape(intKind, fltX, fltZ))
	intPicked = arrForms.size() - 1
	_tell()


func move_to(fltX: float, fltZ: float) -> void:
	if form() == null:
		return
	form().fltX = roundf(fltX)
	form().fltZ = roundf(fltZ)
	_tell()


func pick(intForm: int) -> void:
	intPicked = clampi(intForm, -1, arrForms.size() - 1)
	show_picked()
	picked.emit(intPicked)


func _step(intBy: int) -> void:
	if not arrForms.is_empty():
		pick(posmod(intPicked + intBy, arrForms.size()))


func _remove() -> void:
	if form() == null:
		return
	arrForms.remove_at(intPicked)
	intPicked = mini(intPicked, arrForms.size() - 1)
	_tell()


func _on_streets(intPick: int) -> void:
	if form() != null:
		form().bolStreets = intPick == 1
		_tell()


func _on_form(fltValue: float, strValue: String) -> void:
	if form() != null:
		LandValues.set_part(form(), strValue, fltValue)
		_tell()


func _on_wild(fltValue: float, strValue: String) -> void:
	dicValues[strValue] = fltValue
	dicWords[strValue].text = LandValues.text(strValue, fltValue)
	changed.emit(dicValues)


func _tell() -> void:
	LandValues.set_shapes(dicValues, arrForms)
	show_picked()
	changed.emit(dicValues)
	picked.emit(intPicked)


## "Pit 2": the second pit.
static func name_of(arrOf: Array[CityLandform], intForm: int) -> String:
	var intSame: int = 0
	for intI: int in intForm + 1:
		if arrOf[intI].intKind == arrOf[intForm].intKind:
			intSame += 1
	return "%s %d" % [CityLandform.STR_KINDS[arrOf[intForm].intKind], intSame]


## Everything as the one picked is now. Also after the map's steepest road was changed.
func show_picked() -> void:
	var resForm: CityLandform = form()
	nodPicked.visible = resForm != null
	for nodNew: Button in arrAdd:
		nodNew.disabled = arrForms.size() >= LandValues.INT_SHAPES_MOST
	if resForm == null:
		return
	nodName.text = "%s (%d of %d)" % [name_of(arrForms, intPicked), intPicked + 1, arrForms.size()]
	nodStreetsRow.visible = resForm.intKind == CityLandform.Kind.PIT or resForm.intKind == CityLandform.Kind.MOUND
	for intPick: int in nodStreets.get_child_count():
		(nodStreets.get_child(intPick) as Button).set_pressed_no_signal((intPick == 1) == resForm.bolStreets)
	nodHeightWords.text = "Depth" if resForm.goes_down() else "Height"
	for strValue: String in DIC_FORM:
		var fltValue: float = LandValues.part_of(resForm, strValue)
		dicSliders[strValue].set_value_no_signal(fltValue)
		match strValue:
			"turn":
				dicWords[strValue].text = "%d degrees" % roundi(fltValue)
			"steep":
				dicWords[strValue].text = "%d%%" % roundi(fltValue * 100.0)
			_:
				dicWords[strValue].text = LandValues.text(strValue, fltValue)
	nodAbout.text = _about(resForm)


func _about(resForm: CityLandform) -> String:
	var fltLimit: float = float(dicValues.get("fltRoadGradeMax", 0.08))
	var bolCut: bool = resForm.has_streets() and resForm.fltSteep > fltLimit
	var fltSteep: float = fltLimit if bolCut else resForm.fltSteep
	var fltReal: float = minf(resForm.fltHeight, fltSteep * minf(resForm.fltLong, resForm.fltWide) * 0.5)
	var strOut: String = "The city goes on over it." if resForm.has_streets() else "Open land, with no city in any district it reaches into."
	if bolCut:
		strOut += " Its sides are %d%%, this map's steepest road." % roundi(fltLimit * 100.0)
	if fltReal < resForm.fltHeight - 1.0:
		strOut += " At this size it is only %d m %s." % [roundi(fltReal), "deep" if resForm.goes_down() else "high"]
	if not resForm.has_streets() and Vector2(resForm.fltX, resForm.fltZ).length() < CityLandform.FLT_START_CLEAR + resForm.fltLong * 0.5:
		strOut += " It stops %d m from the start, which stays as it is." % roundi(CityLandform.FLT_START_CLEAR)
	return strOut
