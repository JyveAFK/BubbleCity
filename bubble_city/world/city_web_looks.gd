class_name CityWebLooks
extends RefCounted
## The city's shaders that a browser gets one of for several (WebLooks): which is drawn by which of bubble_city/world/web/*.gdshader.

const SHD_SURFACE: Shader = preload("res://bubble_city/world/web/surface_web.gdshader")
const SHD_BUILDING: Shader = preload("res://bubble_city/world/web/building_web.gdshader")
const SHD_TREE: Shader = preload("res://bubble_city/world/web/tree_web.gdshader")


## Before the first material of the city is made.
static func add() -> void:
	WebLooks.add_swaps({
		"res://bubble_city/world/blockout.gdshader": [SHD_SURFACE, "look", 0],
		"res://bubble_city/world/far_ground.gdshader": [SHD_SURFACE, "look", 1],
		"res://bubble_city/world/flood.gdshader": [SHD_SURFACE, "look", 2],
		"res://bubble_city/world/building_stone.gdshader": [SHD_BUILDING, "made_of", 0],
		"res://bubble_city/world/building_metal.gdshader": [SHD_BUILDING, "made_of", 1],
		"res://bubble_city/world/building_struts.gdshader": [SHD_BUILDING, "made_of", 2],
		"res://bubble_city/world/trees/city_tree_model.gdshader": [SHD_TREE, "is_impostor", false],
		"res://bubble_city/world/trees/city_tree_impostor.gdshader": [SHD_TREE, "is_impostor", true],
		"res://bubble_city/world/street/steam.gdshader": [WebLooks.SHD_EFFECTS, "look", 2],
		"res://bubble_city/decals/mark.gdshader": [WebLooks.SHD_EFFECTS, "look", 4],
		"res://bubble_city/decals/poster.gdshader": [WebLooks.SHD_EFFECTS, "look", 5],
	})
