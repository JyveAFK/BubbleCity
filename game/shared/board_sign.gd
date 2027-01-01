class_name BoardSign
extends RefCounted
## Words up on a wall or a post, and the lamp over them: garages, pads, doors.


static func light(nodInto: Node3D, vc3At: Vector3) -> void:
	var nodLight: OmniLight3D = OmniLight3D.new()
	nodLight.position = vc3At
	nodLight.light_color = Color(1.0, 0.94, 0.84)
	nodLight.light_energy = 2.2
	nodLight.omni_range = 13.0
	nodLight.light_specular = 0.1 # No hot spots in the wet ground and the ceiling.
	nodLight.shadow_enabled = false
	nodLight.distance_fade_enabled = true
	nodLight.distance_fade_begin = 120.0
	nodInto.add_child(nodLight)


static func words(nodInto: Node3D, strText: String, vc3At: Vector3, intSize: int, fltTurn: float) -> void:
	var nodText: Label3D = Label3D.new()
	nodText.text = strText
	nodText.font_size = intSize
	nodText.pixel_size = 0.008
	nodText.line_spacing = -30.0
	nodText.outline_size = 16
	nodText.outline_modulate = Color(0.04, 0.04, 0.06)
	nodText.position = vc3At
	nodText.rotation.y = fltTurn
	nodText.double_sided = false
	nodInto.add_child(nodText)
