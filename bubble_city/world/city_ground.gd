class_name CityGround
extends Node3D
## A flat plane at height fltHeightOffset, with the grid shader, that
## follows the camera in major-grid steps so it never ends, plus a flat collision plane at the
## ground. The title shows it as the empty ground; in the world (M1) it sits a few metres down,
## under the streamed city's own ground, as the horizon past the built ring.

const SHD_GRID: Shader = preload("res://bubble_city/world/ground_grid.gdshader")

## The camera the plane follows (left empty: the viewport's current camera).
@export var nodCamera: Camera3D
## Half the plane's width, metres (left 0: the detail setting's view distance).
@export var fltHalfSize: float = 0.0
## The plane moves in steps of this many metres, to match the grid's major lines.
@export var fltStep: float = 100.0
## The plane's height (the collision stays at 0).
@export var fltHeightOffset: float = 0.0
## The plane isn't drawn within this many metres of the camera, across the ground (0: drawn everywhere).
@export var fltHoleRadius: float = 0.0
## Off in the world (M5): the city and country round it are solid themselves, and a solid plane at
## 0 would cut through the drains and subway.
@export var bolSolid: bool = true

var nodPlane: MeshInstance3D


func _ready() -> void:
	if fltHalfSize <= 0.0:
		fltHalfSize = ViewOptions.view_distance()
	nodPlane = MeshInstance3D.new()
	nodPlane.name = "Plane"
	var mshPlane: PlaneMesh = PlaneMesh.new()
	mshPlane.size = Vector2(fltHalfSize, fltHalfSize) * 2.0
	nodPlane.mesh = mshPlane
	var matGrid: ShaderMaterial = ShaderMaterial.new()
	matGrid.shader = SHD_GRID
	nodPlane.material_override = matGrid
	nodPlane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodPlane)
	_follow()
	if not bolSolid:
		return
	var nodBody: StaticBody3D = StaticBody3D.new()
	nodBody.name = "Collision"
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = WorldBoundaryShape3D.new()
	nodBody.add_child(nodShape)
	add_child(nodBody)


func _process(_fltDelta: float) -> void:
	_follow()


func _follow() -> void:
	var nodCam: Camera3D = nodCamera if nodCamera != null else get_viewport().get_camera_3d()
	if nodCam == null:
		return
	var vc3At: Vector3 = nodCam.global_position
	var fltX: float = snappedf(vc3At.x, fltStep)
	var fltZ: float = snappedf(vc3At.z, fltStep)
	# A fixed height, not the ground under the camera: the hills are never below 0, and a plane
	# that rose with them hid the roads, ground and water (M4).
	nodPlane.global_position = Vector3(fltX, fltHeightOffset, fltZ)
	(nodPlane.material_override as ShaderMaterial).set_shader_parameter("hole_radius", fltHoleRadius)
