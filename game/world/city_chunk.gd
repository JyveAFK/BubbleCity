class_name CityChunk
extends Node3D
## One district cell in the scene (M1 blockout): the meshes CityBlockout filled on a worker
## thread, plus the debug borders and the cell's id label. Placed at the cell's square corner
## relative to the floating origin (CityStreamer moves it when the origin shifts).

const SHD_BLOCKOUT: Shader = preload("res://game/world/blockout.gdshader")
## Low buildings, pavements and lights stop being drawn this far away, metres.
const FLT_LOW_RANGE: float = 1800.0

static var matBlockout: ShaderMaterial

var vc2iCell: Vector2i
var objData: CityCellData
var nodDebug: Node3D


## Fills the chunk from a worker's result: the cell's layout and its surfaces' arrays.
func setup(objDataIn: CityCellData, dicSurfaces: Dictionary, bolDebug: bool) -> void:
	objData = objDataIn
	vc2iCell = objData.vc2iCell
	name = "Cell_%d_%d" % [vc2iCell.x, vc2iCell.y]
	if matBlockout == null:
		matBlockout = ShaderMaterial.new()
		matBlockout.shader = SHD_BLOCKOUT
	for strSurface: String in CityBlockout.STR_SURFACES:
		if not dicSurfaces.has(strSurface) or strSurface == "debug":
			continue
		var nodMesh: MeshInstance3D = _mesh(strSurface, dicSurfaces[strSurface])
		match strSurface:
			"ground", "roads", "slabs":
				nodMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"low":
				nodMesh.visibility_range_end = FLT_LOW_RANGE
				nodMesh.visibility_range_end_margin = 150.0
				nodMesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if strSurface == "slabs":
			nodMesh.visibility_range_end = FLT_LOW_RANGE * 1.5
		add_child(nodMesh)
	nodDebug = Node3D.new()
	nodDebug.name = "Debug"
	if dicSurfaces.has("debug"):
		var nodBorders: MeshInstance3D = _mesh("Borders", dicSurfaces["debug"])
		nodBorders.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodDebug.add_child(nodBorders)
	var nodLabel: Label3D = Label3D.new()
	nodLabel.name = "Id"
	var strStyle: String = CityDistrictStyle.STR_STYLE_NAMES[objData.intStyle] if objData.bolBuilt else "No city"
	nodLabel.text = "%d, %d\n%s" % [vc2iCell.x, vc2iCell.y, strStyle]
	nodLabel.position = Vector3(objData.vc2Site.x, 30.0, objData.vc2Site.y)
	nodLabel.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nodLabel.fixed_size = true
	nodLabel.pixel_size = 0.0007
	nodLabel.font_size = 36
	nodLabel.outline_size = 10
	nodLabel.modulate = Color(1.0, 0.85, 0.95)
	nodLabel.no_depth_test = true
	nodLabel.visibility_range_end = 2500.0
	nodDebug.add_child(nodLabel)
	add_child(nodDebug)
	set_debug(bolDebug)


func set_debug(bolOn: bool) -> void:
	if nodDebug != null:
		nodDebug.visible = bolOn


func _mesh(strName: String, arrArrays: Array) -> MeshInstance3D:
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrArrays)
	var nodMesh: MeshInstance3D = MeshInstance3D.new()
	nodMesh.name = strName.capitalize()
	nodMesh.mesh = mshOut
	nodMesh.material_override = matBlockout
	return nodMesh
