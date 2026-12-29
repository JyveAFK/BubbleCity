class_name OptionsMenu
extends PanelContainer
## The options card: volumes, view (full or light picture, detail, touch buttons, fullscreen, road puddles and reflections, traffic, screen shake), how gently the keys steer, how forgiving crashes are and what they cost, the fly camera's mouse look, and
## the controls. Every change is applied and saved at once (GameSettings, user://settings.cfg).
## Adapted from SolarPunkGlider's options card. "All vehicles, boxes and trinkets" lends you everything (CourierKit).

signal closed

var dicBindButtons: Dictionary[String, Button] = {}
var strWaiting: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_stylebox_override("panel", Ui.card_style(0.92))
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	mouse_filter = Control.MOUSE_FILTER_STOP
	var nodOuter: VBoxContainer = VBoxContainer.new()
	nodOuter.add_theme_constant_override("separation", 12)
	add_child(nodOuter)
	nodOuter.add_child(Ui.title("Options", 36))
	var nodColumns: HBoxContainer = HBoxContainer.new()
	nodColumns.add_theme_constant_override("separation", 36)
	nodOuter.add_child(nodColumns)
	var nodLeft: VBoxContainer = VBoxContainer.new()
	nodLeft.add_theme_constant_override("separation", 10)
	nodLeft.custom_minimum_size = Vector2(440, 0)
	nodColumns.add_child(nodLeft)
	var nodRight: VBoxContainer = VBoxContainer.new()
	nodRight.add_theme_constant_override("separation", 8)
	nodRight.custom_minimum_size = Vector2(440, 0)
	nodColumns.add_child(nodRight)

	nodLeft.add_child(Ui.text("Sound", 26))
	var dicBusNames: Dictionary[String, String] = {"Master": "Master volume", "Music": "Music", "Effects": "Effects"}
	for strBus: String in GameSettings.dicVolume:
		nodLeft.add_child(Ui.row(dicBusNames.get(strBus, strBus), Ui.slider(GameSettings.dicVolume[strBus], 0.0, 1.0, 0.01,
			func(fltValue: float) -> void:
				GameSettings.dicVolume[strBus] = fltValue
				_changed())))

	nodLeft.add_child(Ui.text("View", 26))
	nodLeft.add_child(Ui.row("Picture", Ui.options(GameSettings.STR_QUALITY_NAMES, GameSettings.intQuality,
		func(intIndex: int) -> void:
			GameSettings.intQuality = intIndex
			if intIndex == GameSettings.Quality.AUTO:
				GameSettings.bolTrafficPicked = false
				GameSettings.bolDetailPicked = false
			_changed())))
	nodLeft.add_child(Ui.text("From the next Start. Automatic is light in a browser and on\nphones (600 m of city, in fog), and adjusts as you play.", 15))
	var nodDetail: OptionButton = Ui.options(GameSettings.STR_DETAIL_NAMES, GameSettings.intDetail,
		func(intIndex: int) -> void:
			GameSettings.intDetail = intIndex
			GameSettings.bolDetailPicked = true
			_changed())
	nodDetail.allow_reselect = true # Picking what it has already fixes it there (LiveQuality).
	nodLeft.add_child(Ui.row("Detail", nodDetail))
	var nodScreen: HBoxContainer = HBoxContainer.new()
	nodScreen.add_theme_constant_override("separation", 24)
	nodLeft.add_child(nodScreen)
	var nodFullscreen: CheckBox = CheckBox.new()
	nodFullscreen.text = "Fullscreen"
	nodFullscreen.button_pressed = GameSettings.bolFullscreen
	nodFullscreen.toggled.connect(func(bolOn: bool) -> void:
		GameSettings.bolFullscreen = bolOn
		_changed())
	nodScreen.add_child(nodFullscreen)
	var nodPuddles: CheckBox = CheckBox.new()
	nodPuddles.text = "Puddles on the roads"
	nodPuddles.button_pressed = GameSettings.bolPuddles
	nodPuddles.toggled.connect(func(bolOn: bool) -> void:
		GameSettings.bolPuddles = bolOn
		_changed())
	nodScreen.add_child(nodPuddles)
	nodLeft.add_child(Ui.row("Road reflections", Ui.options(GameSettings.STR_REFLECTION_NAMES, GameSettings.intReflections,
		func(intIndex: int) -> void:
			GameSettings.intReflections = intIndex
			_changed())))
	var nodTraffic: OptionButton = Ui.options(GameSettings.STR_TRAFFIC_NAMES, GameSettings.intTraffic,
		func(intIndex: int) -> void:
			GameSettings.intTraffic = intIndex
			GameSettings.bolTrafficPicked = true
			_changed())
	nodTraffic.allow_reselect = true
	nodLeft.add_child(Ui.row("Traffic", nodTraffic))
	nodLeft.add_child(Ui.row("Road vehicles", Ui.options(GameSettings.STR_VEHICLE_ERA_NAMES, GameSettings.intVehicleEra,
		func(intIndex: int) -> void:
			GameSettings.intVehicleEra = intIndex
			_changed())))
	nodLeft.add_child(Ui.row("Screen shake", Ui.options(GameSettings.STR_SHAKE_NAMES, GameSettings.intShake,
		func(intIndex: int) -> void:
			GameSettings.intShake = intIndex
			_changed())))
	nodLeft.add_child(Ui.text("Driving", 26))
	nodLeft.add_child(Ui.row("Steering (keys)", Ui.options(GameSettings.STR_STEERING_NAMES, GameSettings.intSteering,
		func(intIndex: int) -> void:
			GameSettings.intSteering = intIndex
			_changed())))
	nodLeft.add_child(Ui.row("Crashes", Ui.options(HitFeels.shared().names(), GameSettings.intCrashes,
		func(intIndex: int) -> void:
			GameSettings.intCrashes = intIndex
			_changed())))
	var nodCrashes: HBoxContainer = HBoxContainer.new()
	nodCrashes.add_theme_constant_override("separation", 24)
	nodLeft.add_child(nodCrashes)
	var nodPizzas: CheckBox = CheckBox.new()
	nodPizzas.text = "Spoil the pizzas"
	nodPizzas.button_pressed = GameSettings.bolCrashPizzas
	nodPizzas.toggled.connect(func(bolOn: bool) -> void:
		GameSettings.bolCrashPizzas = bolOn
		_changed())
	nodCrashes.add_child(nodPizzas)
	var nodDamage: CheckBox = CheckBox.new()
	nodDamage.text = "Damage the vehicle"
	nodDamage.button_pressed = GameSettings.bolCrashDamage
	nodDamage.toggled.connect(func(bolOn: bool) -> void:
		GameSettings.bolCrashDamage = bolOn
		_changed())
	nodCrashes.add_child(nodDamage)

	nodRight.add_child(Ui.text("Controls", 26))
	nodRight.add_child(Ui.text("Click one, then press the new key or pad button.", 15))
	# The list is taller than the screen, so it scrolls.
	var nodScroll: ScrollContainer = ScrollContainer.new()
	nodScroll.custom_minimum_size = Vector2(460, 215)
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodScroll.follow_focus = true
	nodRight.add_child(nodScroll)
	var nodList: VBoxContainer = VBoxContainer.new()
	nodList.add_theme_constant_override("separation", 8)
	nodList.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodScroll.add_child(nodList)
	for strAction: String in GameSettings.DIC_ACTIONS:
		var nodBind: Button = Button.new()
		nodBind.clip_text = true
		nodBind.custom_minimum_size = Vector2(220, 0)
		nodBind.pressed.connect(_start_rebind.bind(strAction, nodBind))
		dicBindButtons[strAction] = nodBind
		nodList.add_child(Ui.row(GameSettings.DIC_ACTIONS[strAction], nodBind, 190.0))
	nodRight.add_child(Ui.button("Reset controls", func() -> void:
		GameSettings.reset_controls()
		_changed()))
	nodRight.add_child(Ui.row("Touch buttons", Ui.options(GameSettings.STR_TOUCH_NAMES, GameSettings.intTouch,
		func(intIndex: int) -> void:
			GameSettings.intTouch = intIndex
			_changed())))
	var nodAll: CheckBox = CheckBox.new()
	nodAll.text = "All vehicles, boxes and trinkets (for testing)"
	nodAll.button_pressed = GameSettings.bolAllVehicles
	nodAll.toggled.connect(func(bolOn: bool) -> void:
		GameSettings.bolAllVehicles = bolOn
		_changed())
	nodRight.add_child(nodAll)
	nodRight.add_child(Ui.text("Fly camera", 26))
	nodRight.add_child(Ui.row("Mouse look", Ui.slider(GameSettings.fltMouseSensitivity, 0.2, 3.0, 0.05,
		func(fltValue: float) -> void:
			GameSettings.fltMouseSensitivity = fltValue
			_changed())))
	var nodInvert: CheckBox = CheckBox.new()
	nodInvert.text = "Invert up / down"
	nodInvert.button_pressed = GameSettings.bolInvertY
	nodInvert.toggled.connect(func(bolOn: bool) -> void:
		GameSettings.bolInvertY = bolOn
		_changed())
	nodRight.add_child(nodInvert)
	nodRight.add_child(Ui.text("The mouse wheel changes the flying speed, from walking\npace up to about a kilometre a second. Detail sets how\nfar you see.", 15))
	_refresh_bindings()

	var nodBack: Button = Ui.button("Back", func() -> void:
		_cancel_rebind()
		closed.emit(), 50.0)
	nodOuter.add_child(nodBack)
	visibility_changed.connect(func() -> void:
		if visible:
			nodBack.grab_focus.call_deferred())


func _changed() -> void:
	GameSettings.apply()
	GameSettings.save_settings()
	_refresh_bindings()


func _refresh_bindings() -> void:
	for strAction: String in dicBindButtons:
		dicBindButtons[strAction].text = GameSettings.binding_text(strAction)


func _start_rebind(strAction: String, nodBind: Button) -> void:
	_cancel_rebind()
	strWaiting = strAction
	nodBind.text = "Press a key or button…"


func _cancel_rebind() -> void:
	strWaiting = ""
	_refresh_bindings()


func _input(evInput: InputEvent) -> void:
	if strWaiting == "" or not visible:
		return
	var evNew: InputEvent = null
	if evInput is InputEventKey and evInput.pressed and not evInput.echo:
		var evKey: InputEventKey = evInput as InputEventKey
		var evNewKey: InputEventKey = InputEventKey.new()
		evNewKey.physical_keycode = evKey.physical_keycode if evKey.physical_keycode != 0 else evKey.keycode
		evNew = evNewKey
	elif evInput is InputEventJoypadButton and evInput.pressed:
		var evNewButton: InputEventJoypadButton = InputEventJoypadButton.new()
		evNewButton.button_index = (evInput as InputEventJoypadButton).button_index
		evNew = evNewButton
	elif evInput is InputEventJoypadMotion and absf((evInput as InputEventJoypadMotion).axis_value) > 0.6:
		var evMotion: InputEventJoypadMotion = evInput as InputEventJoypadMotion
		var evNewMotion: InputEventJoypadMotion = InputEventJoypadMotion.new()
		evNewMotion.axis = evMotion.axis
		evNewMotion.axis_value = signf(evMotion.axis_value)
		evNew = evNewMotion
	if evNew == null:
		return
	get_viewport().set_input_as_handled()
	GameSettings.rebind(strWaiting, evNew)
	strWaiting = ""
	_changed()
