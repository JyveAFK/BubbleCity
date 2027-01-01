class_name OptionsMenu
extends TabbedCard
## The options card, in five tabs: Sound, Picture, Driving, Controls and Testing, one function each. Every change is
## applied and saved at once (GameSettings, user://settings.cfg). The card itself is TabbedCard; docs/OPTIONS_SCREEN.md
## says how to add a row or a tab.

const FLT_LABEL: float = 220.0

var dicBindButtons: Dictionary[String, Button] = {}
var strWaiting: String = ""


func _ready() -> void:
	make_card("Options")
	_make_sound(add_tab("Sound"))
	_make_picture(add_tab("Picture"))
	_make_driving(add_tab("Driving"))
	_make_controls(add_tab("Controls", 0.0))
	_make_testing(add_tab("Testing"))
	_refresh_bindings()


func open_tab(intTab: int) -> void:
	_cancel_rebind()
	super(intTab)


func go_back() -> void:
	_cancel_rebind()
	super()


func _make_sound(nodColumn: VBoxContainer) -> void:
	var dicBusNames: Dictionary[String, String] = {"Master": "Master volume", "Music": "Music", "Effects": "Effects"}
	for strBus: String in GameSettings.dicVolume:
		nodColumn.add_child(Ui.row(dicBusNames.get(strBus, strBus), Ui.slider(GameSettings.dicVolume[strBus], 0.0, 1.0, 0.01,
			func(fltValue: float) -> void:
				GameSettings.dicVolume[strBus] = fltValue
				_changed()), FLT_LABEL))


func _make_picture(nodColumn: VBoxContainer) -> void:
	nodColumn.add_child(Ui.row("Quality", Ui.options(GameSettings.STR_QUALITY_NAMES, GameSettings.intQuality,
		func(intIndex: int) -> void:
			GameSettings.intQuality = intIndex
			if intIndex == GameSettings.Quality.AUTO:
				GameSettings.bolTrafficPicked = false
				GameSettings.bolDetailPicked = false
			_changed()), FLT_LABEL))
	nodColumn.add_child(Ui.soft("From the next Start. Automatic is light in a browser and on phones (600 m of city, in fog), and adjusts as you play."))
	var nodDetail: OptionButton = Ui.options(GameSettings.STR_DETAIL_NAMES, GameSettings.intDetail,
		func(intIndex: int) -> void:
			GameSettings.intDetail = intIndex
			GameSettings.bolDetailPicked = true
			_changed())
	nodDetail.allow_reselect = true # Picking what it has already fixes it there (LiveQuality).
	nodColumn.add_child(Ui.row("Detail", nodDetail, FLT_LABEL))
	nodColumn.add_child(Ui.row("Road reflections", Ui.options(GameSettings.STR_REFLECTION_NAMES, GameSettings.intReflections,
		func(intIndex: int) -> void:
			GameSettings.intReflections = intIndex
			_changed()), FLT_LABEL))
	var arrSheets: Array[int] = SharedSheet.choices()
	var arrSheetNames: Array[String] = []
	for intSheet: int in arrSheets:
		arrSheetNames.append(GameSettings.STR_SHEET_NAMES[intSheet])
	nodColumn.add_child(Ui.row("Building textures", Ui.options(arrSheetNames, arrSheets.find(SharedSheet.picked()),
		func(intIndex: int) -> void:
			GameSettings.intSheet = arrSheets[intIndex]
			_changed()), FLT_LABEL))
	nodColumn.add_child(Ui.soft("For vehicles too. A sheet of your own shows here once it is installed. Another sheet shows at once; off, or on again, from the next Start."))
	var nodTraffic: OptionButton = Ui.options(GameSettings.STR_TRAFFIC_NAMES, GameSettings.intTraffic,
		func(intIndex: int) -> void:
			GameSettings.intTraffic = intIndex
			GameSettings.bolTrafficPicked = true
			_changed())
	nodTraffic.allow_reselect = true
	nodColumn.add_child(Ui.row("Traffic", nodTraffic, FLT_LABEL))
	nodColumn.add_child(Ui.row("Road vehicles", Ui.options(VehicleOptions.STR_VEHICLE_ERA_NAMES, VehicleOptions.intVehicleEra,
		func(intIndex: int) -> void:
			VehicleOptions.intVehicleEra = intIndex
			_changed()), FLT_LABEL))
	nodColumn.add_child(Ui.row("Screen shake", Ui.options(GameSettings.STR_SHAKE_NAMES, GameSettings.intShake,
		func(intIndex: int) -> void:
			GameSettings.intShake = intIndex
			_changed()), FLT_LABEL))
	nodColumn.add_child(Ui.check("Puddles on the roads", GameSettings.bolPuddles, func(bolOn: bool) -> void:
		GameSettings.bolPuddles = bolOn
		_changed()))
	if AirSearch.has_lights():
		nodColumn.add_child(Ui.check("Searchlights throw shadows", GameSettings.bolSearchShadows, func(bolOn: bool) -> void:
			GameSettings.bolSearchShadows = bolOn
			_changed()))
	nodColumn.add_child(Ui.check("Fullscreen", GameSettings.bolFullscreen, func(bolOn: bool) -> void:
		GameSettings.bolFullscreen = bolOn
		_changed()))


func _make_driving(nodColumn: VBoxContainer) -> void:
	nodColumn.add_child(Ui.row("Steering (keys)", Ui.options(VehicleOptions.STR_STEERING_NAMES, VehicleOptions.intSteering,
		func(intIndex: int) -> void:
			VehicleOptions.intSteering = intIndex
			_changed()), FLT_LABEL))
	nodColumn.add_child(Ui.row("Crashes", Ui.options(HitFeels.shared().names(), HitFeels.intCrashes,
		func(intIndex: int) -> void:
			HitFeels.intCrashes = intIndex
			_changed()), FLT_LABEL))
	nodColumn.add_child(Ui.check("Crashes spoil the pizzas", GameSettings.bolCrashPizzas, func(bolOn: bool) -> void:
		GameSettings.bolCrashPizzas = bolOn
		_changed()))
	nodColumn.add_child(Ui.check("Crashes damage the vehicle", VehicleOptions.bolCrashDamage, func(bolOn: bool) -> void:
		VehicleOptions.bolCrashDamage = bolOn
		_changed()))


## The keys on the left, scrolling by themselves, and the rest beside them, so that nothing is under a long list.
func _make_controls(nodColumn: VBoxContainer) -> void:
	var nodSides: HBoxContainer = HBoxContainer.new()
	nodSides.add_theme_constant_override("separation", 36)
	nodSides.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodColumn.add_child(nodSides)
	var nodKeys: VBoxContainer = VBoxContainer.new()
	nodKeys.add_theme_constant_override("separation", 10)
	nodKeys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodSides.add_child(nodKeys)
	nodKeys.add_child(Ui.text("Keys and pad", 26))
	nodKeys.add_child(Ui.soft("Click one, then press the new key or pad button."))
	var nodScroll: ScrollContainer = ScrollContainer.new()
	nodScroll.custom_minimum_size = Vector2(0.0, 220.0)
	nodScroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodScroll.follow_focus = true
	nodKeys.add_child(nodScroll)
	var nodList: VBoxContainer = VBoxContainer.new()
	nodList.add_theme_constant_override("separation", 8)
	nodList.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodScroll.add_child(nodList)
	for strAction: String in GameSettings.DIC_ACTIONS:
		var nodBind: Button = Button.new()
		nodBind.clip_text = true
		nodBind.custom_minimum_size = Vector2(200, 0)
		nodBind.pressed.connect(_start_rebind.bind(strAction, nodBind))
		dicBindButtons[strAction] = nodBind
		nodList.add_child(Ui.row(GameSettings.DIC_ACTIONS[strAction], nodBind, 310.0))
	nodKeys.add_child(Ui.side_button("Reset keys and pad", func() -> void:
		GameSettings.reset_controls()
		_cancel_rebind()
		_changed(), 44.0))

	var nodRest: VBoxContainer = VBoxContainer.new()
	nodRest.add_theme_constant_override("separation", 10)
	nodRest.custom_minimum_size = Vector2(400.0, 0.0)
	nodSides.add_child(nodRest)
	nodRest.add_child(Ui.text("Touch buttons", 26))
	nodRest.add_child(Ui.options(GameSettings.STR_TOUCH_NAMES, GameSettings.intTouch,
		func(intIndex: int) -> void:
			GameSettings.intTouch = intIndex
			_changed()))
	nodRest.add_child(Ui.soft("On a touch screen, the stick and buttons show once you start."))
	nodRest.add_child(Ui.text("Fly camera", 26))
	nodRest.add_child(Ui.row("Mouse look", Ui.slider(GameSettings.fltMouseSensitivity, 0.2, 3.0, 0.05,
		func(fltValue: float) -> void:
			GameSettings.fltMouseSensitivity = fltValue
			_changed()), 130.0))
	nodRest.add_child(Ui.check("Invert up / down", GameSettings.bolInvertY, func(bolOn: bool) -> void:
		GameSettings.bolInvertY = bolOn
		_changed()))
	nodRest.add_child(Ui.soft("The mouse wheel changes the flying speed, from walking pace up to about a kilometre a second. Detail, under Picture, sets how far you see."))


## What only helps trying things out.
func _make_testing(nodColumn: VBoxContainer) -> void:
	nodColumn.add_child(Ui.check("All vehicles, boxes and trinkets", GameSettings.bolAllVehicles, func(bolOn: bool) -> void:
		GameSettings.bolAllVehicles = bolOn
		_changed()))
	nodColumn.add_child(Ui.soft("Lends you everything, for trying things out."))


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
