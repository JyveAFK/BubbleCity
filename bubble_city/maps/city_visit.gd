class_name CityVisit
extends CityWorld
## The city by itself, to fly round (bubble_city/city_demo.tscn): CityWorld with a way back to the start screen (CityStart), on Esc.

## How long the words at the foot of the screen stay, seconds.
const FLT_HINT: float = 10.0

var nodHint: Label


## The world is held still while its land is surveyed (CityLoading) and then hears no keys, so this listens for Esc meanwhile.
class EscWhileHeld:
	extends Node

	func _unhandled_input(evInput: InputEvent) -> void:
		var nodVisit: CityVisit = get_parent() as CityVisit
		if not nodVisit.can_process():
			nodVisit._game_key(evInput)


func _ready() -> void:
	super()
	var nodEsc: EscWhileHeld = EscWhileHeld.new()
	nodEsc.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(nodEsc)


func _add_to_ui(nodLayer: CanvasLayer) -> void:
	nodHint = Ui.text("Esc  back to the maps   ·   F3  all the keys", 20)
	nodHint.add_theme_stylebox_override("normal", Ui.box(Color(Ui.COL_CARD, 0.75), Ui.COL_LINE, 1, 10.0))
	nodHint.hide()
	nodLayer.add_child(nodHint)
	nodHint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 24)
	nodHint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	nodHint.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _begin() -> void:
	super()
	nodHint.show()
	var objTween: Tween = nodHint.create_tween()
	objTween.tween_interval(FLT_HINT)
	objTween.tween_property(nodHint, "modulate:a", 0.0, 1.0)
	objTween.tween_callback(nodHint.hide)


func _keys_text() -> Array[String]:
	var arrOut: Array[String] = super()
	arrOut.append("Esc back to the maps")
	return arrOut


func _game_key(evInput: InputEvent) -> bool:
	if not evInput.is_action_pressed("city_pause"):
		return false
	get_viewport().set_input_as_handled()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	CityOptions.save() # The flying speed.
	get_tree().change_scene_to_file(CityStart.STR_SCENE)
	return true
