class_name StripesPreview
extends Control
## One of your vehicles made from the kit, from the side, on the start screen, with the stripes picked for it if it has any. Drawn flat
## from the same shapes as the real one (VehicleKit), so it needs no 3D view of its own.

const FLT_HIGH: float = 122.0
## Room round it, pixels, and what it stands before: light enough for dark windows and tyres to show.
const FLT_EDGE: float = 6.0
const COL_BEHIND: Color = Color(0.36, 0.38, 0.48)

## By CityPlayer.Mode and whose paint it is in (CityFactions.Faction, -1 for its own): each vehicle's shape, made when it is first shown.
var dicMeshes: Dictionary[Vector2i, ArrayMesh] = {}
var matLook: ShaderMaterial = ShaderMaterial.new()
var nodPicture: MeshInstance2D


func _init() -> void:
	custom_minimum_size = Vector2(0.0, FLT_HIGH)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	matLook.shader = load("res://game/ui/stripes_preview.gdshader") as Shader
	matLook.set_shader_parameter("stripes", PackedColorArray(CarStripes.ARR_COLOURS))
	nodPicture = MeshInstance2D.new()
	nodPicture.name = "Picture"
	nodPicture.material = matLook
	add_child(nodPicture)
	resized.connect(_place)


## intPaint: the faction whose paint it wears, for those of PlayerVehicles, or -1.
func open(intWhich: int, intStripes: int, intPaint: int = -1) -> void:
	var vc2iKey: Vector2i = Vector2i(intWhich, intPaint)
	if not dicMeshes.has(vc2iKey):
		dicMeshes[vc2iKey] = _side_view(CityPlayer.recipe_of(intWhich) if intPaint < 0 else PlayerModels.painted(intWhich, intPaint))
	nodPicture.mesh = dicMeshes[vc2iKey]
	matLook.set_shader_parameter("paint", PlayerModels.paint_of(intWhich))
	matLook.set_shader_parameter("kind", intStripes)
	_place()


func _place() -> void:
	if nodPicture.mesh == null:
		return
	# As big as fits.
	var aabbAll: AABB = nodPicture.mesh.get_aabb()
	var fltScale: float = minf((size.x - FLT_EDGE * 2.0) / aabbAll.size.x, (FLT_HIGH - FLT_EDGE * 2.0) / aabbAll.size.y)
	nodPicture.scale = Vector2.ONE * fltScale
	nodPicture.position = Vector2(size.x * 0.5 - aabbAll.get_center().x * fltScale, FLT_HIGH - FLT_EDGE - aabbAll.end.y * fltScale)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COL_BEHIND)


## What is seen of it from its left, nose to the left.
static func _side_view(resRecipe: VehicleRecipe) -> ArrayMesh:
	var mshFrom: ArrayMesh = VehicleKit.mesh(resRecipe, TrafficDraw.make_car_material())
	var pckPoints: PackedVector3Array = PackedVector3Array()
	var pckNormals: PackedVector3Array = PackedVector3Array()
	var pckParts: PackedVector2Array = PackedVector2Array()
	var pckSpots: PackedVector2Array = PackedVector2Array()
	var pckColours: PackedColorArray = PackedColorArray()
	for intSurface: int in range(mshFrom.get_surface_count()):
		var objFlat: SurfaceTool = SurfaceTool.new()
		objFlat.create_from(mshFrom, intSurface)
		objFlat.deindex()
		var arrFrom: Array = objFlat.commit_to_arrays()
		var intCount: int = (arrFrom[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		pckPoints.append_array(arrFrom[Mesh.ARRAY_VERTEX])
		pckNormals.append_array(arrFrom[Mesh.ARRAY_NORMAL])
		if OwnModels.is_car_surface(mshFrom, intSurface):
			pckParts.append_array(arrFrom[Mesh.ARRAY_TEX_UV])
			pckSpots.append_array(arrFrom[Mesh.ARRAY_TEX_UV2])
			pckColours.append_array(arrFrom[Mesh.ARRAY_COLOR])
			continue
		# A part of yours, in one colour.
		var matOwn: BaseMaterial3D = mshFrom.surface_get_material(intSurface) as BaseMaterial3D
		pckParts.resize(pckParts.size() + intCount)
		pckSpots.resize(pckSpots.size() + intCount)
		for intI: int in range(intCount):
			pckColours.append(matOwn.albedo_color if matOwn != null else Color.GRAY)
	# First its far side, then what is nearer as it was put together: the body, the parts on it and the wheels.
	var arrOrder: Array[int] = []
	var arrNear: Array[int] = []
	for intI: int in range(0, pckPoints.size(), 3):
		if pckNormals[intI].x < -0.05:
			(arrOrder if pckPoints[intI].x + pckPoints[intI + 1].x + pckPoints[intI + 2].x > 0.0 else arrNear).append(intI)
	arrOrder.append_array(arrNear)
	var pckFlat: PackedVector2Array = PackedVector2Array()
	var pckUvs: PackedVector2Array = PackedVector2Array()
	var pckLook: PackedColorArray = PackedColorArray()
	for intFirst: int in arrOrder:
		for intI: int in range(intFirst, intFirst + 3):
			pckFlat.append(Vector2(pckPoints[intI].z, -pckPoints[intI].y))
			var bolPainted: bool = roundi(pckParts[intI].x) == TrafficModels.Part.PAINT
			pckUvs.append(pckSpots[intI] if bolPainted and roundi(pckParts[intI].y) == 1 else Vector2(-1.0, -9.0))
			pckLook.append(Color(pckColours[intI], 1.0 if not bolPainted else 0.5 if pckColours[intI].a > 0.5 else 0.25))
	var arrOut: Array = []
	arrOut.resize(Mesh.ARRAY_MAX)
	arrOut[Mesh.ARRAY_VERTEX] = pckFlat
	arrOut[Mesh.ARRAY_TEX_UV] = pckUvs
	arrOut[Mesh.ARRAY_COLOR] = pckLook
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrOut)
	return mshOut
