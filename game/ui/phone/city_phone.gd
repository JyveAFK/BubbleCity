class_name CityPhone
extends Control
## Your phone: held up on the right of the screen with Tab (D-pad up), and put away with Tab or Esc.
## The game runs on behind it and the keys still drive; only the mouse is the phone's.
## Each screen is an app (PhoneApp) with a button along the bottom: the map and your vehicles
## now, others added with add_app().
##
## With the pad: the D-pad steps through the buttons, X presses, Start puts the phone away.
##
## Drop it in: add it to a CanvasLayer, call setup(), then add_app() for each app. raised says
## when it comes up or goes away.

signal raised(bolRaised: bool)

const VC2_SIZE: Vector2 = Vector2(430.0, 726.0)
const FLT_MARGIN: float = 16.0
## Seconds to raise it.
const FLT_RAISE: float = 0.22
const FLT_REFRESH: float = 0.2

var nodPlayer: CityPlayer
var nodClock: NightClock
var arrApps: Array[PhoneApp] = []
var arrTabs: Array[Button] = []
var intApp: int = 0
var bolUp: bool = false
## 0 put away, 1 held up.
var fltRaised: float = 0.0
var fltWait: float = 0.0

var nodBody: PanelContainer
## The app's name, and its nodHeader.
var nodHead: HBoxContainer
var nodTitle: Label
var nodTime: Label
var nodPages: MarginContainer
var nodDock: HBoxContainer
## The outline round the button the pad is on.
var nodRing: Panel
var nodPicked: Button = null


func setup(nodPlayerIn: CityPlayer, nodClockIn: NightClock) -> void:
	nodPlayer = nodPlayerIn
	nodClock = nodClockIn


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodBody = PanelContainer.new()
	nodBody.name = "Body"
	var resCase: StyleBoxFlat = box(Color(0.025, 0.02, 0.05, 0.97), Color(Ui.COL_EDGE, 0.85), 34.0)
	resCase.set_border_width_all(3)
	resCase.set_content_margin_all(18.0)
	nodBody.add_theme_stylebox_override("panel", resCase)
	nodBody.mouse_filter = Control.MOUSE_FILTER_STOP
	nodBody.gui_input.connect(func(_evInput: InputEvent) -> void: nodBody.accept_event()) # The wheel too.
	add_child(nodBody)
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 10)
	nodBody.add_child(nodColumn)
	nodTime = line("", 14)
	nodTime.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodColumn.add_child(nodTime)
	nodTitle = line("", 24)
	nodTitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodHead = HBoxContainer.new()
	nodHead.custom_minimum_size = Vector2(0.0, 42.0)
	nodHead.add_child(nodTitle)
	nodColumn.add_child(nodHead)
	nodPages = MarginContainer.new()
	nodPages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodPages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodColumn.add_child(nodPages)
	nodDock = HBoxContainer.new()
	nodDock.add_theme_constant_override("separation", 4)
	nodColumn.add_child(nodDock)
	nodRing = Panel.new()
	nodRing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodRing.visible = false
	var resRing: StyleBoxFlat = box(Color.TRANSPARENT, Color.WHITE, 12.0)
	resRing.set_border_width_all(3)
	nodRing.add_theme_stylebox_override("panel", resRing)
	add_child(nodRing)
	visible = false


## Another screen, with its button at the end of the row.
func add_app(nodApp: PhoneApp) -> void:
	nodApp.visible = false
	nodPages.add_child(nodApp)
	if nodApp.nodHeader != null:
		nodApp.nodHeader.visible = false
		nodApp.nodHeader.size_flags_horizontal = Control.SIZE_SHRINK_END
		nodHead.add_child(nodApp.nodHeader)
	var intIndex: int = arrApps.size()
	arrApps.append(nodApp)
	var nodTab: Button = button(nodApp.strName, show_app.bind(intIndex))
	nodTab.custom_minimum_size = Vector2(0.0, 48.0)
	nodTab.add_theme_font_size_override("font_size", 13)
	nodDock.add_child(nodTab)
	arrTabs.append(nodTab)


# ---------------------------------------------------------------- raising it and its apps

func toggle() -> void:
	if bolUp:
		put_away()
	else:
		hold_up()


## Up, at the app it was left on.
func hold_up() -> void:
	if bolUp or arrApps.is_empty():
		return
	bolUp = true
	visible = true
	nodPlayer.bolMouseFree = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	raised.emit(true)
	show_app(intApp)


func put_away() -> void:
	if not bolUp:
		return
	bolUp = false
	_leave_app()
	_pick(null)
	nodPlayer.bolMouseFree = false
	nodPlayer.capture_mouse() # In the street the mouse looks round again; flying, it stays free.
	raised.emit(false)


func show_app(intIndex: int) -> void:
	_leave_app()
	intApp = intIndex
	var nodApp: PhoneApp = arrApps[intApp]
	nodTitle.text = nodApp.strName
	nodApp.visible = true
	if nodApp.nodHeader != null:
		nodApp.nodHeader.visible = true
	nodApp.opened()
	for intI: int in range(arrTabs.size()):
		# The open one has a bar over it as well as a lighter face.
		var resFace: StyleBoxFlat = box(Color(1.0, 1.0, 1.0, 0.16 if intI == intApp else 0.05), Ui.COL_EDGE, 10.0)
		resFace.set_content_margin_all(4.0)
		resFace.border_width_top = 4 if intI == intApp else 0
		arrTabs[intI].add_theme_stylebox_override("normal", resFace)
	fltWait = 0.0


func _leave_app() -> void:
	if arrApps[intApp].visible:
		arrApps[intApp].closed()
		arrApps[intApp].visible = false
		if arrApps[intApp].nodHeader != null:
			arrApps[intApp].nodHeader.visible = false


func _process(fltDelta: float) -> void:
	if not visible:
		return
	fltRaised = move_toward(fltRaised, 1.0 if bolUp else 0.0, fltDelta / FLT_RAISE)
	if fltRaised <= 0.0:
		visible = false
		return
	var fltEase: float = 1.0 - pow(1.0 - fltRaised, 3.0)
	nodBody.size = VC2_SIZE
	nodBody.position = Vector2(size.x - VC2_SIZE.x - FLT_MARGIN, size.y - (VC2_SIZE.y + FLT_MARGIN) * fltEase)
	if nodPicked != null:
		nodRing.global_position = nodPicked.global_position - Vector2(3.0, 3.0)
		nodRing.size = nodPicked.size + Vector2(6.0, 6.0)
	fltWait -= fltDelta
	if bolUp and fltWait <= 0.0:
		fltWait = FLT_REFRESH
		nodTime.text = nodClock.text()
		arrApps[intApp].refresh()
		for intI: int in range(arrTabs.size()):
			arrTabs[intI].text = arrApps[intI].tab_text()


# ---------------------------------------------------------------- the pad

func _input(evInput: InputEvent) -> void:
	if not bolUp or not evInput is InputEventJoypadButton or not evInput.is_pressed():
		return
	match (evInput as InputEventJoypadButton).button_index:
		JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN:
			_step(1)
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP:
			_step(-1)
		JOY_BUTTON_X:
			if nodPicked != null and not nodPicked.disabled:
				nodPicked.pressed.emit()
		_:
			return
	get_viewport().set_input_as_handled()


## The next button of the app, then of the row at the bottom, and round again.
func _step(intWay: int) -> void:
	var arrAll: Array[Button] = arrApps[intApp].buttons() + arrTabs
	var intAt: int = arrAll.find(nodPicked)
	if intAt < 0:
		intAt = -1 if intWay > 0 else 0
	_pick(arrAll[posmod(intAt + intWay, arrAll.size())])


func _pick(nodButton: Button) -> void:
	nodPicked = nodButton
	nodRing.visible = nodButton != null


# ---------------------------------------------------------------- the look, shared by the apps

static func box(colFace: Color, colEdge: Color, fltRound: float) -> StyleBoxFlat:
	var resBox: StyleBoxFlat = StyleBoxFlat.new()
	resBox.bg_color = colFace
	resBox.border_color = colEdge
	resBox.set_corner_radius_all(int(fltRound))
	resBox.set_content_margin_all(8.0)
	return resBox


## A line of text, cut short with dots if it is too long.
static func line(strText: String, intSize: int) -> Label:
	var nodLabel: Label = Ui.text(strText, intSize)
	nodLabel.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nodLabel.clip_text = true
	nodLabel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return nodLabel


## A button that never takes the keyboard: Space must stay the thruster.
static func button(strText: String, cbOnPress: Callable) -> Button:
	var nodButton: Button = Ui.button(strText, cbOnPress, 42.0)
	nodButton.focus_mode = Control.FOCUS_NONE
	nodButton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodButton.add_theme_font_size_override("font_size", 17)
	nodButton.add_theme_stylebox_override("normal", box(Color(1.0, 1.0, 1.0, 0.12), Color.TRANSPARENT, 10.0))
	nodButton.add_theme_stylebox_override("hover", box(Color(1.0, 1.0, 1.0, 0.24), Color.TRANSPARENT, 10.0))
	nodButton.add_theme_stylebox_override("pressed", box(Color(Ui.COL_EDGE, 0.6), Color.TRANSPARENT, 10.0))
	nodButton.add_theme_stylebox_override("disabled", box(Color(1.0, 1.0, 1.0, 0.03), Color.TRANSPARENT, 10.0))
	nodButton.add_theme_color_override("font_disabled_color", Color(Ui.COL_TEXT, 0.35))
	return nodButton
