extends Node3D
## A place to look over your own models without the city: run model_showroom.tscn (F6). Left and Right (or A
## and D) go through the person, the vehicles, the traffic, the parts
## of the vehicle kit and the things on the streets, each as the game will show it.
##
## Its ModelSlots are also what puts these ids in the Models dock, which reads them from the scene file. They
## stay empty: the game makes these models with OwnModels, and so does this.

const FLT_TURN: float = 0.5 # Radians a second.
const FLT_PAINT_TIME: float = 1.5
## The brake lights, then the left and right indicators, then the police lights (traffic.gdshader).
const ARR_LAMPS: Array[int] = [1, 2, 4, 8]

@export var intShown: int = 0

@onready var nodStand: Node3D = $Stand
@onready var nodCamera: Camera3D = $Camera
@onready var nodText: Label = $Text

var mmsTraffic: MultiMesh = null
var fltTime: float = 0.0


func _ready() -> void:
	GameLinks.join() # For the parked cars and the traffic's stripes.
	_show(intShown)


func _unhandled_key_input(evtKey: InputEvent) -> void:
	if not evtKey.is_pressed():
		return
	match (evtKey as InputEventKey).keycode:
		KEY_LEFT, KEY_A:
			_show(intShown - 1)
		KEY_RIGHT, KEY_D:
			_show(intShown + 1)


func _process(fltDelta: float) -> void:
	nodStand.rotate_y(FLT_TURN * fltDelta)
	fltTime += fltDelta
	if mmsTraffic != null:
		var intStep: int = int(fltTime / FLT_PAINT_TIME)
		var intPaints: int = CarLook.ARR_PAINT.size() + CarLook.ARR_LOUD.size() + CarLook.ARR_STRIPED.size()
		mmsTraffic.set_instance_custom_data(0, Color(float(intStep % intPaints), float(ARR_LAMPS[intStep % ARR_LAMPS.size()]), 1.0, float(intStep % CarStripes.STR_NAMES.size())))


func _show(intWanted: int) -> void:
	# Not the one a mission lends: that is made from any recipe.
	var arrPlayers: Array = range(OwnModels.STR_PLAYER_IDS.size()).filter(func(intMode: int) -> bool: return OwnModels.STR_PLAYER_IDS[intMode] != "")
	var intPlayers: int = arrPlayers.size()
	var intTraffic: int = TrafficModels.count()
	var arrStreet: Array[String] = StreetKinds.own_kinds() + CityInstanceKinds.OWN_IDS.keys()
	var arrParts: PackedStringArray = VehicleKit.part_names()
	intShown = posmod(intWanted, intPlayers + intTraffic + arrStreet.size() + arrParts.size())
	mmsTraffic = null
	for nodOld: Node in nodStand.get_children():
		nodOld.free()
	var strId: String = ""
	var vc3Usual: Vector3 = Vector3.ZERO
	var nodModel: Node3D = null
	if intShown < intPlayers:
		strId = OwnModels.STR_PLAYER_IDS[arrPlayers[intShown]]
		var nodUsual: Node3D = PlayerModels.make(arrPlayers[intShown])
		vc3Usual = _bounds(nodUsual).size
		nodUsual.free()
		nodModel = OwnModels.player(arrPlayers[intShown])
		for strPart: String in OwnModels.STR_BORROWED:
			var nodPart: Node3D = nodModel.find_child(strPart, true, false) as Node3D
			if nodPart != null:
				nodPart.visible = true
	elif intShown >= intPlayers + intTraffic + arrStreet.size():
		var strPart: String = arrParts[intShown - intPlayers - intTraffic - arrStreet.size()]
		strId = VehicleKit.STR_ID + strPart
		vc3Usual = VehicleKit.kit_part(strPart).get_aabb().size
		mmsTraffic = CarLook.make_copies(VehicleKit.part(strPart, CarLook.make_car_material()), 1)
		mmsTraffic.set_instance_transform(0, Transform3D.IDENTITY)
		var nodKit: MultiMeshInstance3D = MultiMeshInstance3D.new()
		nodKit.multimesh = mmsTraffic
		nodModel = nodKit
	elif intShown >= intPlayers + intTraffic:
		var strKind: String = arrStreet[intShown - intPlayers - intTraffic]
		if CityInstanceKinds.OWN_IDS.has(strKind):
			strId = CityInstanceKinds.OWN_IDS[strKind]
			vc3Usual = CityInstanceKinds.placeholder(strKind).get_aabb().size
		else:
			strId = StreetKinds.model_id(strKind)
			vc3Usual = StreetModels.mesh_for(strKind).get_aabb().size
		nodModel = _street(strKind)
	else:
		var intKind: int = intShown - intPlayers
		strId = OwnModels.traffic_id(intKind)
		vc3Usual = TrafficModels.size_of(intKind)
		nodModel = _traffic(intKind)
	nodStand.add_child(nodModel)
	var aabbAll: AABB = _bounds(nodModel) if not strId.begins_with(VehicleKit.STR_ID) else mmsTraffic.mesh.get_aabb()
	nodStand.position.y = -minf(aabbAll.position.y, 0.0) # The hoverbike's and jetski's origins are in their middles.
	var fltAway: float = maxf(aabbAll.size.length(), 1.0 if strId.begins_with(VehicleKit.STR_ID) else 3.3)
	nodCamera.position = Vector3(0.0, fltAway * 0.45, fltAway * 1.1)
	nodCamera.look_at(Vector3(0.0, aabbAll.get_center().y + nodStand.position.y, 0.0))
	nodText.text = "%s\nUsing: %s\nWidth, height, length: %s m\nThe placeholder's: %s m\n\nLeft / Right: the others" % [strId,
		ModelOverride.describe(strId) if ModelOverride.is_enabled() else "placeholder (Use my models is off)", _size_text(aabbAll.size), _size_text(vc3Usual)]


func _traffic(intKind: int) -> Node3D:
	var matPool: ShaderMaterial = ShaderMaterial.new()
	matPool.shader = load("res://game/shared/traffic_pool.gdshader") as Shader
	mmsTraffic = CarLook.make_copies(OwnModels.traffic(intKind, CarLook.make_car_material(), matPool), 1)
	mmsTraffic.set_instance_transform(0, Transform3D.IDENTITY)
	var nodOut: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodOut.multimesh = mmsTraffic
	return nodOut


## One of StreetKinds, or a kind of CityInstanceKinds that can be your own. Those that hang on a wall have the wall behind them at the origin.
func _street(strKind: String) -> Node3D:
	CityChunk.make_materials()
	var nodMesh: MeshInstance3D = MeshInstance3D.new()
	if CityInstanceKinds.OWN_IDS.has(strKind):
		nodMesh.mesh = CityInstanceKinds.mesh_for(strKind)
		if not CityInstanceKinds.dicOwn.has(strKind):
			nodMesh.material_override = CityChunk.matBlockout
	else:
		nodMesh.mesh = StreetThings.own_mesh(strKind)
		if nodMesh.mesh == null:
			nodMesh.mesh = StreetModels.mesh_for(strKind)
			nodMesh.material_override = StreetModels.material_for(strKind)
	var nodOut: Node3D = Node3D.new()
	nodOut.add_child(nodMesh)
	return nodOut


## The size of what is seen, without the rider or a car's pool of light on the road.
static func _bounds(nodModel: Node3D) -> AABB:
	var aabbOut: AABB = AABB()
	var bolFirst: bool = true
	if nodModel is MultiMeshInstance3D:
		var mshCar: ArrayMesh = (nodModel as MultiMeshInstance3D).multimesh.mesh as ArrayMesh
		for intI: int in range(mshCar.get_surface_count() - 1):
			for vc3P: Vector3 in mshCar.surface_get_arrays(intI)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				aabbOut = AABB(vc3P, Vector3.ZERO) if bolFirst else aabbOut.expand(vc3P)
				bolFirst = false
		return aabbOut
	var nodRider: Node = nodModel.find_child("Rider", true, false)
	for nodEach: Node in nodModel.find_children("*", "MeshInstance3D", true, false):
		if nodRider != null and nodRider.is_ancestor_of(nodEach):
			continue
		var aabbEach: AABB = OwnMeshes.within(nodEach, nodModel) * (nodEach as MeshInstance3D).get_aabb()
		aabbOut = aabbEach if bolFirst else aabbOut.merge(aabbEach)
		bolFirst = false
	for nodEach: Node in nodModel.find_children("*", "MultiMeshInstance3D", true, false): # Made from the kit.
		aabbOut = aabbOut.merge(OwnMeshes.within(nodEach, nodModel) * (nodEach as MultiMeshInstance3D).multimesh.mesh.get_aabb())
	return aabbOut


static func _size_text(vc3Size: Vector3) -> String:
	return "%.2f x %.2f x %.2f" % [vc3Size.x, vc3Size.y, vc3Size.z]
