class_name PartPictures
extends SubViewport
## Takes the little pictures of the parts for the vehicle editor's list, one a frame, in a room of its own.

signal taken(strPart: String, texPicture: Texture2D)

const INT_SIZE: int = 96

var arrWaiting: Array[String] = []
var nodSubject: MultiMeshInstance3D
var nodCamera: Camera3D
var matCar: ShaderMaterial


func _ready() -> void:
	size = Vector2i(INT_SIZE, INT_SIZE)
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	matCar = TrafficDraw.make_car_material()
	var resLook: Environment = Environment.new()
	resLook.background_mode = Environment.BG_COLOR
	resLook.background_color = Color(0.36, 0.38, 0.46)
	resLook.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	resLook.ambient_light_color = Color(0.9, 0.93, 1.0)
	resLook.ambient_light_energy = 0.9
	nodCamera = Camera3D.new()
	nodCamera.projection = Camera3D.PROJECTION_ORTHOGONAL
	nodCamera.environment = resLook
	add_child(nodCamera)
	var nodSun: DirectionalLight3D = DirectionalLight3D.new()
	nodSun.rotation = Vector3(-0.8, 1.2, 0.0)
	nodSun.light_energy = 1.6
	add_child(nodSun)
	nodSubject = MultiMeshInstance3D.new()
	add_child(nodSubject)


func take(arrParts: Array[String]) -> void:
	var bolIdle: bool = arrWaiting.is_empty()
	arrWaiting.append_array(arrParts)
	if bolIdle:
		_run()


func _run() -> void:
	while not arrWaiting.is_empty():
		var strPart: String = arrWaiting[0]
		var mshPart: ArrayMesh = VehicleKit.part(strPart, matCar)
		if mshPart != null:
			nodSubject.multimesh = TrafficDraw.make_copies(mshPart, 1)
			nodSubject.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
			nodSubject.multimesh.set_instance_custom_data(0, Color(float(TrafficModels.ARR_PAINT.size() + TrafficModels.ARR_LOUD.size()), 0.0, 1.0, 0.0))
			# From the right, in front and above; what lies flat on a side, from there.
			var basView: Basis = Basis.from_euler(Vector3(-0.42, 2.3, 0.0))
			var aabbOf: AABB = mshPart.get_aabb()
			var vc2Half: Vector2 = Vector2.ZERO
			for intI: int in range(8):
				var vc3Seen: Vector3 = basView.inverse() * (aabbOf.get_endpoint(intI) - aabbOf.get_center())
				vc2Half = vc2Half.max(Vector2(absf(vc3Seen.x), absf(vc3Seen.y)))
			nodCamera.size = maxf(maxf(vc2Half.x, vc2Half.y) * 2.15, 0.05)
			nodCamera.transform = Transform3D(basView, aabbOf.get_center() + basView.z * maxf(20.0, aabbOf.size.length()))
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			if not is_inside_tree():
				return
			taken.emit(strPart, ImageTexture.create_from_image(get_texture().get_image()))
		arrWaiting.pop_front()
	render_target_update_mode = SubViewport.UPDATE_DISABLED
