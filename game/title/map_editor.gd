class_name MapEditor
extends TerrainEditor
## The terrain editor as the game has it, behind "Edit terrain live" on the title's Change map card (MapsMenu): with the game's options, the
## saved games a map has, and the way back to the title, which opens Change map at what take_back() gives.

const STR_SCENE: String = "res://game/title/map_editor.tscn"
const STR_TITLE_SCENE: String = "res://game/title.tscn"


static func open(nodTree: SceneTree, intMapIn: int, intSeedIn: int) -> void:
	intMap = intMapIn
	intSeed = intSeedIn
	nodTree.change_scene_to_file(STR_SCENE)


func _prepare() -> void:
	GameSettings.setup()
	CityControls.ensure()


func _games_on(intWhich: int) -> int:
	return SavedGame.count_on(intWhich)


func _go_back() -> void:
	get_tree().change_scene_to_file(STR_TITLE_SCENE)
