class_name NewsBarriers
extends Node3D
## Stands barriers across both ends of every road the news has closed (CityNews, NewsClosure), with a sign
## that says so. They are solid, and high enough that nothing hops over. The barriers are the streets' own
## (StreetKinds.BARRIER), so your model of one shows here too.
##
## None is put down on top of you, nor while you are on the closed stretch: you can always drive out.

## Barriers go up this near you, metres, and stay this far; no nearer than FLT_CLEAR to you.
const FLT_NEAR: float = 420.0
const FLT_KEEP: float = 520.0
const FLT_CLEAR: float = 14.0
## From one barrier to the next, metres.
const FLT_STEP: float = 2.0
const FLT_TALL: float = 5.0
## The sign's board, metres, and how high its middle is.
const VC3_BOARD: Vector3 = Vector3(4.6, 1.5, 0.1)
const FLT_BOARD_UP: float = 2.35
const FLT_LOOK: float = 0.4

var nodNews: CityNews
var fltLook: float = 0.0
## The barriers standing: closure -> [Node3D, Node3D], one an end, null while it can't be put down.
var dicStanding: Dictionary[NewsClosure, Array] = {}
var matBoard: StandardMaterial3D


func setup(nodNewsIn: CityNews) -> void:
	nodNews = nodNewsIn
	nodNews.nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: _put_in_place())


func _ready() -> void:
	matBoard = StandardMaterial3D.new()
	matBoard.albedo_color = Color(0.95, 0.42, 0.05)
	matBoard.emission_enabled = true
	matBoard.emission = Color(0.95, 0.36, 0.03)
	matBoard.emission_energy_multiplier = 0.35
	matBoard.roughness = 0.6
	# One of all it is made of, out of sight, so that its materials are ready from the start.
	var nodSample: Node3D = _make(6.0, "ROAD CLOSED")
	nodSample.name = "Sample"
	nodSample.visible = false
	nodSample.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(nodSample)


func _process(fltDelta: float) -> void:
	fltLook -= fltDelta
	if fltLook > 0.0 or nodNews == null:
		return
	fltLook = FLT_LOOK
	var arrClosed: Array[NewsClosure] = NewsRoads.current().arrClosures
	for objClosure: NewsClosure in dicStanding.keys():
		if not arrClosed.has(objClosure) or _away(objClosure) > FLT_KEEP:
			for nodEnd: Node3D in dicStanding[objClosure]:
				if nodEnd != null:
					nodEnd.queue_free()
			dicStanding.erase(objClosure)
	for objClosure: NewsClosure in arrClosed:
		if _away(objClosure) < FLT_NEAR:
			_stand(objClosure)


func _you() -> Vector3:
	var nodPlayer: CityPlayer = nodNews.nodPlayer
	return nodPlayer.body().global_position if nodPlayer.bolPlaying and nodPlayer.body() != null else nodNews.nodCamera.global_position


func _away(objClosure: NewsClosure) -> float:
	var vc3You: Vector3 = _you()
	return Vector2(nodNews.nodOrigin.world_x(vc3You.x) - objClosure.fltX, nodNews.nodOrigin.world_z(vc3You.z) - objClosure.fltZ).length() - objClosure.fltLong * 0.5


## Puts up what isn't up yet, once you are out of the way.
func _stand(objClosure: NewsClosure) -> void:
	if not dicStanding.has(objClosure):
		dicStanding[objClosure] = [null, null]
	var arrEnds: Array = dicStanding[objClosure]
	if arrEnds[0] != null and arrEnds[1] != null:
		return
	var vc3You: Vector3 = _you()
	var fltYouX: float = nodNews.nodOrigin.world_x(vc3You.x)
	var fltYouZ: float = nodNews.nodOrigin.world_z(vc3You.z)
	if nodNews.nodPlayer.bolPlaying and objClosure.holds(fltYouX, fltYouZ, 4.0):
		return
	for intEnd: int in range(2):
		var vc2Off: Vector2 = Vector2(objClosure.end_x(intEnd) - fltYouX, objClosure.end_z(intEnd) - fltYouZ)
		if arrEnds[intEnd] == null and vc2Off.length() > FLT_CLEAR:
			arrEnds[intEnd] = _make(objClosure.fltWide, "BRIDGE CLOSED" if objClosure.bolBridge else "ROAD CLOSED")
			add_child(arrEnds[intEnd])
	_put_in_place()


func _put_in_place() -> void:
	for objClosure: NewsClosure in dicStanding:
		for intEnd: int in range(2):
			var nodEnd: Node3D = dicStanding[objClosure][intEnd]
			if nodEnd == null:
				continue
			nodEnd.position = Vector3(nodNews.nodOrigin.scene_x(objClosure.end_x(intEnd)), objClosure.end_height(intEnd), nodNews.nodOrigin.scene_z(objClosure.end_z(intEnd)))
			# Its front (-Z) faces out, towards whoever comes.
			var vc2Out: Vector2 = objClosure.vc2Way * (1.0 if intEnd > 0 else -1.0)
			nodEnd.rotation.y = atan2(-vc2Out.x, -vc2Out.y)


## A row of barriers across a road fltWide metres wide, its sign, and what makes it solid.
func _make(fltWide: float, strSays: String) -> Node3D:
	var nodOut: Node3D = Node3D.new()
	var mshOwn: Mesh = StreetThings.own_mesh(StreetKinds.BARRIER)
	var mmsRow: MultiMesh = MultiMesh.new()
	mmsRow.transform_format = MultiMesh.TRANSFORM_3D
	mmsRow.mesh = mshOwn if mshOwn != null else StreetModels.mesh_for(StreetKinds.BARRIER)
	var intCount: int = maxi(floori((fltWide - 0.6) / FLT_STEP), 1)
	mmsRow.instance_count = intCount
	for intI: int in range(intCount):
		mmsRow.set_instance_transform(intI, Transform3D(Basis(), Vector3((float(intI) - float(intCount - 1) * 0.5) * FLT_STEP, 0.0, 0.0)))
	var nodRow: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodRow.name = "Row"
	nodRow.multimesh = mmsRow
	if mshOwn == null:
		nodRow.material_override = StreetModels.material_for(StreetKinds.BARRIER)
	nodOut.add_child(nodRow)
	var mshBoard: BoxMesh = BoxMesh.new()
	mshBoard.size = VC3_BOARD
	mshBoard.material = matBoard
	var nodBoard: MeshInstance3D = MeshInstance3D.new()
	nodBoard.name = "Board"
	nodBoard.mesh = mshBoard
	nodBoard.position = Vector3(0.0, FLT_BOARD_UP, 0.0)
	nodOut.add_child(nodBoard)
	for fltSide: float in [-1.0, 1.0]:
		var mshLeg: BoxMesh = BoxMesh.new()
		mshLeg.size = Vector3(0.1, FLT_BOARD_UP + VC3_BOARD.y * 0.5, 0.1)
		mshLeg.material = matBoard
		var nodLeg: MeshInstance3D = MeshInstance3D.new()
		nodLeg.mesh = mshLeg
		nodLeg.position = Vector3(fltSide * (VC3_BOARD.x * 0.5 - 0.3), mshLeg.size.y * 0.5, 0.1)
		nodOut.add_child(nodLeg)
		var nodText: Label3D = Label3D.new()
		nodText.text = strSays
		nodText.font_size = 128
		nodText.pixel_size = 0.0042
		nodText.outline_size = 12
		nodText.modulate = Color(0.02, 0.02, 0.02)
		nodText.outline_modulate = Color(0.02, 0.02, 0.02)
		nodText.double_sided = false
		nodText.position = Vector3(0.0, FLT_BOARD_UP, fltSide * (VC3_BOARD.z * 0.5 + 0.02))
		nodText.rotation.y = 0.0 if fltSide > 0.0 else PI
		nodOut.add_child(nodText)
	var nodBody: StaticBody3D = StaticBody3D.new()
	nodBody.name = "Solid"
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	var resBox: BoxShape3D = BoxShape3D.new()
	resBox.size = Vector3(fltWide, FLT_TALL, 0.6)
	nodShape.shape = resBox
	nodShape.position = Vector3(0.0, FLT_TALL * 0.5, 0.0)
	nodBody.add_child(nodShape)
	nodOut.add_child(nodBody)
	return nodOut
