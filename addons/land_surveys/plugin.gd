@tool
extends EditorPlugin
## Adds the finished land surveys to every export (export_surveys.gd).

const SCR_EXPORT: GDScript = preload("res://addons/land_surveys/export_surveys.gd")

var expSurveys: EditorExportPlugin = null


func _enter_tree() -> void:
	expSurveys = SCR_EXPORT.new()
	add_export_plugin(expSurveys)


func _exit_tree() -> void:
	if expSurveys != null:
		remove_export_plugin(expSurveys)
		expSurveys = null
