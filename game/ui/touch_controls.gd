class_name TouchControls
extends Control
## The buttons on the screen for phones and tablets: a steering stick under the left thumb, wherever it
## lands, the buttons for what you are on under the right one, and a drag anywhere else to look round.
## They press the same input actions as the keys and the pad (CityControls), so the rest of the game
## does not know the difference. Every button has its name on it.
##
## They come up when the screen is touched and go when a key, the mouse or a pad is used; the options
## card can keep them on or off (GameSettings.intTouch). While the phone is up only its own button
## stays, to put it away; menus and the full map hide them all.
##
## Drop it in: add it to the world's CanvasLayer under the menus, and call setup().

## Sizes and places are in units of a screen 900 units high (see _unit).
const FLT_STICK: float = 120.0
const FLT_KNOB: float = 52.0
## A thumb this far from the stick's middle, as a share of its size, is not pushing it yet.
const FLT_DEAD: float = 0.14
## Touches this far left count as the stick, as a share of the screen, below its top part.
const FLT_STICK_SIDE: float = 0.42
const FLT_STICK_TOP: float = 0.3
## Where the stick rests, from the bottom left corner.
const VC2_STICK_REST: Vector2 = Vector2(215.0, 215.0)
## Room round a button that still presses it, as a share of its radius.
const FLT_SLACK: float = 1.2
## Radians of turn for each unit the finger moves, before the sensitivity setting.
const FLT_LOOK: float = 0.0045
const INT_NAME_SIZE: int = 22

## The buttons held down: action -> [name, from the bottom right corner, radius].
const DIC_FLYING: Dictionary[String, Array] = {
	"fly_up": ["Up", Vector2(130.0, 330.0), 72.0], "fly_down": ["Down", Vector2(130.0, 145.0), 72.0],
	"fly_fast": ["Fast", Vector2(310.0, 145.0), 72.0]}
const DIC_FOOT: Dictionary[String, Array] = {
	"move_jump": ["Jump", Vector2(130.0, 145.0), 78.0], "move_fast": ["Run", Vector2(315.0, 145.0), 72.0]}
const DIC_DRIVE: Dictionary[String, Array] = {
	"move_forward": ["Go", Vector2(135.0, 150.0), 92.0], "move_back": ["Brake", Vector2(340.0, 130.0), 74.0],
	"move_fast": ["Boost", Vector2(120.0, 350.0), 68.0]}
const DIC_HOVER: Dictionary[String, Array] = {
	"move_jump": ["Thrust", Vector2(290.0, 310.0), 68.0], "move_slide": ["Slide", Vector2(520.0, 130.0), 62.0]}
## In the air the stick is the bar as well: down for nose up, up for nose down.
const DIC_MICROLIGHT: Dictionary[String, Array] = {
	"move_fast": ["Engine", Vector2(135.0, 150.0), 92.0], "move_jump": ["Roll", Vector2(340.0, 130.0), 74.0]}
## Get on and off, a vehicle or a train: tapped.
const VC2_USE: Vector2 = Vector2(480.0, 300.0)
const FLT_USE: float = 68.0
## The small row along the top, from the right, left of the compass.
const FLT_TOP_RADIUS: float = 46.0
const VC2_TOP: Vector2 = Vector2(210.0, 66.0)
const FLT_TOP_STEP: float = 108.0

var nodPlayer: CityPlayer
var nodCamera: FlyCamera
var nodTrains: CityTrains
var nodPhone: CityPhone
var nodGadget: GadgetKey
## Returns true while a menu or the full map covers the game.
var cbCovered: Callable

## What each finger is doing: "stick", "look" or an action.
var dicFingers: Dictionary[int, String] = {}
## Where each finger was last. A drag event's own "relative" can't be used: with two fingers down, Godot on the web may
## measure it from the other finger, which spun the view (4.8, DisplayServerWeb::_touch_callback).
var dicFingerAt: Dictionary[int, Vector2] = {}
var vc2StickBase: Vector2 = Vector2.ZERO
var vc2Stick: Vector2 = Vector2.ZERO
## The buttons there now: action -> [name, middle, radius, held].
var dicButtons: Dictionary[String, Array] = {}
## The actions pressed from here, with their strength.
var dicPressed: Dictionary[String, float] = {}
var strMode: String = ""
var vc2Shown: Vector2 = Vector2.ZERO


func setup(nodPlayerIn: CityPlayer, nodCameraIn: FlyCamera, nodTrainsIn: CityTrains, nodPhoneIn: CityPhone, nodGadgetIn: GadgetKey, cbCoveredIn: Callable) -> void:
	nodPlayer = nodPlayerIn
	nodCamera = nodCameraIn
	nodTrains = nodTrainsIn
	nodPhone = nodPhoneIn
	nodGadget = nodGadgetIn
	cbCovered = cbCoveredIn


func _ready() -> void:
	# Runs while the game is paused too, to let go of everything.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _exit_tree() -> void:
	_let_go()


func _process(_fltDelta: float) -> void:
	var bolShow: bool = GameSettings.uses_touch() and not bool(cbCovered.call())
	if not bolShow:
		if visible:
			_let_go()
			strMode = ""
			visible = false
		return
	visible = true
	var strNew: String = _mode()
	if strNew != strMode or size != vc2Shown:
		strMode = strNew
		vc2Shown = size
		_lay_out()
	_press()


## What the buttons are for now, as text that changes whenever they should.
func _mode() -> String:
	if nodPhone.bolUp:
		return "phone"
	if nodTrains.riding():
		return "train"
	if not nodPlayer.bolPlaying:
		return "fly board" if nodTrains.can_board() else "fly"
	if nodPlayer.bolWaiting:
		return "wait"
	if nodPlayer.intMode != CityPlayer.Mode.FOOT:
		return "ride %d%s" % [nodPlayer.intMode, " gadget" if nodGadget.is_useful() else ""]
	if nodPlayer.nearest_vehicle() != CityPlayer.Mode.FOOT:
		return "foot use"
	if nodTrains.can_board():
		return "foot board"
	return "foot" if nodPlayer.manhole_way().is_empty() else "foot climb"


# ---------------------------------------------------------------- the buttons

## How big one unit is on this screen: a phone held upright is wide in units, so they grow.
func _unit() -> float:
	return clampf(minf(size.x, size.y) / 900.0, 1.0, 2.0)


func _lay_out() -> void:
	dicButtons.clear()
	# Fingers on a button that goes let it go; the stick and the look carry on, except into the phone.
	var intRide: int = nodPlayer.intMode if strMode.begins_with("ride") else -1
	if strMode.begins_with("fly"):
		_hold(DIC_FLYING)
	elif strMode.begins_with("foot"):
		_hold(DIC_FOOT)
	elif intRide == CityPlayer.Mode.MICROLIGHT:
		_hold(DIC_MICROLIGHT)
	elif intRide >= 0:
		_hold(DIC_DRIVE)
		if CityPlayer.is_hover(intRide):
			_hold(DIC_HOVER)
	if strMode == "foot use" or intRide >= 0:
		_add("move_use", "Get off" if intRide >= 0 else "Get on", size - VC2_USE * _unit(), FLT_USE, false)
	elif strMode == "foot climb":
		_add("move_use", "Climb", size - VC2_USE * _unit(), FLT_USE, false)
	elif strMode.ends_with("board") or strMode == "train":
		_add("city_ride", "Train", size - VC2_USE * _unit(), FLT_USE, false)
	var arrTop: Array[Array] = [["city_phone", "Put away" if strMode == "phone" else "Phone"]]
	if strMode != "phone":
		arrTop.push_front(["city_pause", "Menu"])
		if strMode != "train":
			arrTop.append(["city_play", "Fly" if nodPlayer.bolPlaying else "Street"])
		if nodPlayer.bolPlaying and strMode != "train":
			arrTop.append(["city_unstick", "To road"])
		if intRide >= 0:
			arrTop.append(["city_view_lock", "Lock view"])
		if strMode.ends_with("gadget"):
			arrTop.append(["city_gadget", "Gadget"])
	for intI: int in range(arrTop.size()):
		var vc2At: Vector2 = Vector2(size.x - (VC2_TOP.x + FLT_TOP_STEP * float(intI)) * _unit(), VC2_TOP.y * _unit())
		if strMode == "phone":
			vc2At = Vector2(size.x - (CityPhone.VC2_SIZE.x + CityPhone.FLT_MARGIN + 80.0), size.y * 0.5)
		_add(arrTop[intI][0], arrTop[intI][1], vc2At, FLT_TOP_RADIUS, false)
	for intFinger: int in dicFingers.keys():
		var strWhat: String = dicFingers[intFinger]
		if strWhat == "stick" and _has_stick() or strWhat == "look" and strMode != "phone" or dicButtons.has(strWhat):
			continue
		dicFingers.erase(intFinger)
	if not dicFingers.values().has("stick"):
		_rest_stick()
	queue_redraw()


func _hold(dicWhich: Dictionary[String, Array]) -> void:
	for strAction: String in dicWhich:
		_add(strAction, dicWhich[strAction][0], size - (dicWhich[strAction][1] as Vector2) * _unit(), dicWhich[strAction][2], true)


func _add(strAction: String, strName: String, vc2At: Vector2, fltRadius: float, bolHeld: bool) -> void:
	dicButtons[strAction] = [strName, vc2At, fltRadius * _unit(), bolHeld]


func _has_stick() -> bool:
	return strMode != "phone" and strMode != "wait" and strMode != "train"


func _rest_stick() -> void:
	vc2Stick = Vector2.ZERO
	vc2StickBase = Vector2(VC2_STICK_REST.x * _unit(), size.y - VC2_STICK_REST.y * _unit())


func _button_at(vc2At: Vector2) -> String:
	var strBest: String = ""
	var fltBest: float = FLT_SLACK
	for strAction: String in dicButtons:
		var fltFar: float = vc2At.distance_to(dicButtons[strAction][1]) / float(dicButtons[strAction][2])
		if fltFar < fltBest:
			fltBest = fltFar
			strBest = strAction
	return strBest


# ---------------------------------------------------------------- fingers

func _input(evInput: InputEvent) -> void:
	if evInput is InputEventScreenTouch or evInput is InputEventScreenDrag:
		if not GameSettings.bolTouched:
			GameSettings.bolTouched = true
			if GameSettings.uses_touch() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif evInput.device != InputEvent.DEVICE_ID_EMULATION and GameSettings.is_player_input(evInput):
		GameSettings.bolTouched = false
	if not visible:
		return
	if evInput is InputEventScreenTouch:
		var evTouch: InputEventScreenTouch = evInput as InputEventScreenTouch
		if evTouch.pressed and _finger_down(evTouch.index, evTouch.position) or not evTouch.pressed and _finger_up(evTouch.index):
			get_viewport().set_input_as_handled()
	elif evInput is InputEventScreenDrag:
		var evDrag: InputEventScreenDrag = evInput as InputEventScreenDrag
		if dicFingers.has(evDrag.index):
			var vc2Moved: Vector2 = evDrag.position - dicFingerAt.get(evDrag.index, evDrag.position)
			dicFingerAt[evDrag.index] = evDrag.position
			_finger_moved(dicFingers[evDrag.index], evDrag.position, vc2Moved)
			get_viewport().set_input_as_handled()
	elif evInput is InputEventMouse and evInput.device == InputEvent.DEVICE_ID_EMULATION and strMode != "phone":
		# The mouse Godot makes up from the first finger is for the menus.
		get_viewport().set_input_as_handled()


## True if the finger is ours: on a button, the stick, or looking round.
func _finger_down(intFinger: int, vc2At: Vector2) -> bool:
	var strWhat: String = _button_at(vc2At)
	if strWhat == "":
		if strMode == "phone":
			return false
		if _has_stick() and vc2At.x < size.x * FLT_STICK_SIDE and vc2At.y > size.y * FLT_STICK_TOP and not dicFingers.values().has("stick"):
			strWhat = "stick"
			vc2StickBase = vc2At
			vc2Stick = Vector2.ZERO
		else:
			strWhat = "look"
	elif not bool(dicButtons[strWhat][3]):
		_tap(strWhat)
	dicFingers[intFinger] = strWhat
	dicFingerAt[intFinger] = vc2At
	queue_redraw()
	return true


func _finger_up(intFinger: int) -> bool:
	if not dicFingers.has(intFinger):
		return false
	if dicFingers[intFinger] == "stick":
		_rest_stick()
	dicFingers.erase(intFinger)
	queue_redraw()
	return true


func _finger_moved(strWhat: String, vc2At: Vector2, vc2Moved: Vector2) -> void:
	if strWhat == "stick":
		vc2Stick = ((vc2At - vc2StickBase) / (FLT_STICK * _unit())).limit_length(1.0)
		queue_redraw()
	elif strWhat == "look":
		var vc2Turn: Vector2 = vc2Moved / _unit() * FLT_LOOK * GameSettings.fltMouseSensitivity
		if nodPlayer.bolPlaying and not nodPlayer.bolRiding:
			nodPlayer._look(-vc2Turn.x, -vc2Turn.y)
		else:
			nodCamera.turn(-vc2Turn.x, -vc2Turn.y)


# ---------------------------------------------------------------- pressing the actions

## A press and release of an action, as a key would send it.
func _tap(strAction: String) -> void:
	for bolDown: bool in [true, false]:
		var evTap: InputEventAction = InputEventAction.new()
		evTap.action = strAction
		evTap.pressed = bolDown
		Input.parse_input_event(evTap)


## Holds down what the fingers hold down, and lets go of the rest.
func _press() -> void:
	var dicWant: Dictionary[String, float] = {}
	var fltPush: float = vc2Stick.length()
	if fltPush > FLT_DEAD and _has_stick():
		var vc2Push: Vector2 = vc2Stick / fltPush * inverse_lerp(FLT_DEAD, 1.0, fltPush)
		var strWho: String = "fly" if strMode.begins_with("fly") else "move"
		_want_axis(dicWant, strWho + "_left", strWho + "_right", vc2Push.x)
		# On wheels the stick only steers: Go and Brake are buttons.
		if not strMode.begins_with("ride") or nodPlayer.intMode == CityPlayer.Mode.MICROLIGHT:
			_want_axis(dicWant, strWho + "_forward", strWho + "_back", vc2Push.y)
	for strWhat: String in dicFingers.values():
		if dicButtons.has(strWhat) and bool(dicButtons[strWhat][3]):
			dicWant[strWhat] = 1.0
	for strAction: String in dicPressed.keys():
		if not dicWant.has(strAction):
			Input.action_release(strAction)
			dicPressed.erase(strAction)
	for strAction: String in dicWant:
		if dicPressed.get(strAction, -1.0) != dicWant[strAction]:
			Input.action_press(strAction, dicWant[strAction])
			dicPressed[strAction] = dicWant[strAction]


static func _want_axis(dicWant: Dictionary[String, float], strLess: String, strMore: String, fltValue: float) -> void:
	if absf(fltValue) > 0.01:
		dicWant[strMore if fltValue > 0.0 else strLess] = absf(fltValue)


func _let_go() -> void:
	dicFingers.clear()
	vc2Stick = Vector2.ZERO
	for strAction: String in dicPressed:
		Input.action_release(strAction)
	dicPressed.clear()


# ---------------------------------------------------------------- the look

func _draw() -> void:
	var fltUnit: float = _unit()
	if _has_stick():
		var bolHeld: bool = dicFingers.values().has("stick")
		_draw_round(vc2StickBase, FLT_STICK * fltUnit, bolHeld, 0.22)
		_draw_round(vc2StickBase + vc2Stick * FLT_STICK * fltUnit, FLT_KNOB * fltUnit, bolHeld, 0.5)
	for strAction: String in dicButtons:
		var arrButton: Array = dicButtons[strAction]
		_draw_round(arrButton[1], arrButton[2], dicFingers.values().has(strAction), 0.6)
		_draw_name(arrButton[0], arrButton[1], arrButton[2])


## Held, a button has a thick white edge as well as a lighter face.
func _draw_round(vc2At: Vector2, fltRadius: float, bolHeld: bool, fltAlpha: float) -> void:
	draw_circle(vc2At, fltRadius, Color(Ui.COL_CARD.lerp(Ui.COL_EDGE, 0.45), 0.75) if bolHeld else Color(Ui.COL_CARD, fltAlpha))
	draw_arc(vc2At, fltRadius, 0.0, TAU, 48, Color.WHITE if bolHeld else Color(Ui.COL_TEXT, 0.55), (6.0 if bolHeld else 2.5) * _unit(), true)


## A name, on two lines if it is two words, small enough to fit.
func _draw_name(strName: String, vc2At: Vector2, fltRadius: float) -> void:
	var resFont: Font = get_theme_default_font()
	var pckLines: PackedStringArray = strName.split(" ")
	var intSize: int = roundi(float(INT_NAME_SIZE) * _unit())
	var fltWidest: float = 1.0
	for strLine: String in pckLines:
		fltWidest = maxf(fltWidest, resFont.get_string_size(strLine, HORIZONTAL_ALIGNMENT_LEFT, -1.0, intSize).x)
	intSize = mini(intSize, floori(float(intSize) * fltRadius * 1.65 / fltWidest))
	var fltHigh: float = resFont.get_height(intSize) * 0.86
	for intI: int in range(pckLines.size()):
		var fltWidth: float = resFont.get_string_size(pckLines[intI], HORIZONTAL_ALIGNMENT_LEFT, -1.0, intSize).x
		var fltDown: float = (float(intI) - float(pckLines.size() - 1) * 0.5) * fltHigh + (resFont.get_ascent(intSize) - resFont.get_descent(intSize)) * 0.5
		draw_string(resFont, vc2At + Vector2(-fltWidth * 0.5, fltDown), pckLines[intI], HORIZONTAL_ALIGNMENT_LEFT, -1.0, intSize, Ui.COL_TEXT)
