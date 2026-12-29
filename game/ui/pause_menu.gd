class_name PauseMenu
extends Control
## Esc (or pad Start) in the city: the game pauses, with Resume, Options, Back to the start
## and Back to title. Adapted from SolarPunkGlider's pause menu.

signal resume_pressed
signal restart_pressed
signal title_pressed
## Trying out a mission: from the start.
signal again_pressed

## A mission is being tried out (MissionTry): the way out leads to the mission editor. Set it before adding this.
var bolTrying: bool = false
var nodMenu: PanelContainer
var nodOptions: OptionsMenu
var nodResume: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Ui.theme()
	var nodShade: ColorRect = ColorRect.new()
	nodShade.color = Color(0.02, 0.0, 0.05, 0.4)
	add_child(nodShade)
	nodShade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nodMenu = Ui.card(self, 0.85)
	var nodColumn: VBoxContainer = nodMenu.get_child(0) as VBoxContainer
	nodColumn.add_child(Ui.title("Paused", 40))
	nodResume = Ui.button("Resume", func() -> void: resume_pressed.emit(), 52.0)
	nodColumn.add_child(nodResume)
	nodColumn.add_child(Ui.button("Options", func() -> void:
		nodMenu.visible = false
		nodOptions.visible = true, 46.0))
	nodColumn.add_child(Ui.button("Back to the start", func() -> void: restart_pressed.emit(), 46.0))
	if bolTrying:
		nodColumn.add_child(Ui.button("Start the mission again", func() -> void: again_pressed.emit(), 46.0))
	nodColumn.add_child(Ui.button("Back to the mission editor" if bolTrying else "Back to title", func() -> void: title_pressed.emit(), 46.0))
	nodMenu.custom_minimum_size = Vector2(380, 0)
	nodOptions = OptionsMenu.new()
	nodOptions.visible = false
	add_child(nodOptions)
	nodOptions.closed.connect(func() -> void:
		nodOptions.visible = false
		nodMenu.visible = true
		nodResume.grab_focus())
	visibility_changed.connect(func() -> void:
		if visible:
			nodOptions.visible = false
			nodMenu.visible = true
			nodResume.grab_focus.call_deferred())
	hide()


func _unhandled_input(evInput: InputEvent) -> void:
	if not visible or not evInput.is_action_pressed("city_pause"):
		return
	get_viewport().set_input_as_handled()
	if nodOptions.visible:
		nodOptions.closed.emit()
	else:
		resume_pressed.emit()
