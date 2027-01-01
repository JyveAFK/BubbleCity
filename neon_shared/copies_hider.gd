class_name CopiesHider
extends Node
## Hides the MultiMeshes that have no copies out this frame. Godot spends a draw call on each surface of a shown one, and more for
## the shadows, even with none of its copies shown, and there is one for every kind of vehicle and craft.
##
## Hidden ones are still made ready behind the loading cover (CityWarmup).

## After everything that counts its copies in _process.
const INT_LAST: int = 1000

var arrWatched: Array[MultiMeshInstance3D] = []


## The one under nodUnder, made if there is none yet, also watches nodCopies.
static func watch(nodUnder: Node, nodCopies: MultiMeshInstance3D) -> void:
	var nodHider: CopiesHider = nodUnder.get_node_or_null("CopiesHider") as CopiesHider
	if nodHider == null:
		nodHider = CopiesHider.new()
		nodHider.name = "CopiesHider"
		nodHider.process_priority = INT_LAST
		nodUnder.add_child(nodHider)
	nodCopies.visible = false
	nodHider.arrWatched.append(nodCopies)


func _process(_fltDelta: float) -> void:
	for nodCopies: MultiMeshInstance3D in arrWatched:
		nodCopies.visible = nodCopies.multimesh.visible_instance_count != 0
