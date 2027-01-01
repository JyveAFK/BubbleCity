class_name OwnModels
extends OwnMeshes
## Your own models in place of the placeholders, by ModelOverride (addons/model_override): the
## person, the nine vehicles, the traffic and the parts of the vehicle kit (VehicleKit). Each has an id, listed in the editor's Models
## dock because neon_vehicles/models/vehicle_slots.tscn has a ModelSlot for it. What a model needs: neon_shared/docs/OWN_MODELS.md.
##
## Without a model of yours for an id, everything is as before: the placeholder made in code.

## By Rides.Mode.
const STR_PLAYER_IDS: Array[String] = ["player/person", "player/bicycle", "player/hoverbike", "player/car", "player/jetski", "player/microlight",
	"player/coupe", "player/wedge", "player/big_van", "player/4wd_van",
	"player/long_buggy", "player/small_truck", "player/six_wheel_van", "player/giant_camper", "player/tiny_jet_car", "player/stretched_van", "player/scrambler",
	"player/fat_tyre_bike", "player/big_wheel_bike", "player/sleek_bike", "player/light_bike", "player/jet_bike", "player/jet_pod",
	"", "player/hearse", "player/hauler", "player/tanker",
	"player/interceptor", "player/dragster", "player/salt_racer", "player/engine_racer", "player/armoured_coupe", "player/rover_buggy"] # The lent one is made from its recipe.
## The parts the game turns by themselves (the wheels are CarController's).
const STR_TURNED: Array[String] = ["LegL", "LegR", "ArmL", "ArmR", "Trike", "Propeller"]
## The parts taken from the placeholder when yours has none of that name.
const STR_BORROWED: Array[String] = ["Rider", "Headlight"]

## What takes_paint() has found, by Rides.Mode.
static var dicPaintable: Dictionary[int, bool] = {}


# ---------------------------------------------------------------- the person and the vehicles

## The id of a Rides.Mode, or "" for one from the vehicle editor: its parts have theirs.
static func player_id(intMode: int) -> String:
	return STR_PLAYER_IDS[intMode] if intMode < STR_PLAYER_IDS.size() else ""


## The model for a Rides.Mode: yours, else scnSlot's, else the placeholder.
static func player(intMode: int, scnSlot: PackedScene = null) -> Node3D:
	var nodOwn: Node3D = ModelOverride.instantiate_override(player_id(intMode)) if player_id(intMode) != "" else null
	if nodOwn != null:
		return _fit(nodOwn, intMode)
	if scnSlot != null:
		return scnSlot.instantiate() as Node3D
	return PlayerModels.make(intMode)


## Whether your own model for a Rides.Mode takes paint: some of it is on the shared sheet (SharedSheet).
static func takes_paint(intMode: int) -> bool:
	if not SheetPaint.bolOn or not ModelOverride.has_override(player_id(intMode)):
		return false
	if not dicPaintable.has(intMode):
		var nodOwn: Node3D = ModelOverride.instantiate_override(player_id(intMode))
		dicPaintable[intMode] = nodOwn != null and SheetPaint.is_on(nodOwn)
		if nodOwn != null:
			nodOwn.free()
	return dicPaintable[intMode]


## Paints your own model of a vehicle in a colour (a faction's, when it is in theirs), or in its own from vehicle_paint.tres.
static func wear(nodModel: Node3D, intMode: int, colPaint: Color = SheetPaint.COL_NO_PAINT) -> void:
	SheetPaint.paint(nodModel, colPaint if colPaint != SheetPaint.COL_NO_PAINT else VehiclePaint.load_shared().dicVehicles.get(intMode, SheetPaint.COL_NO_PAINT))


## Puts your model under a node of its own, as the controllers set their model's position and rotation
## and would lose the ones from the Models dock, and gives it what it lacks.
static func _fit(nodOwn: Node3D, intMode: int) -> Node3D:
	var nodRoot: Node3D = Node3D.new()
	nodRoot.name = Rides.title_of(intMode).to_pascal_case()
	nodRoot.add_child(nodOwn)
	for nodCamera: Node in nodOwn.find_children("*", "Camera3D", true, false):
		nodCamera.free()
	# The game has its own shapes for all of these.
	for nodSolid: Node in nodRoot.find_children("*", "CollisionObject3D", true, false):
		(nodSolid as CollisionObject3D).collision_layer = 0
		(nodSolid as CollisionObject3D).collision_mask = 0
	SheetPaint.swap_all(nodRoot)
	wear(nodRoot, intMode)
	dicPaintable[intMode] = SheetPaint.is_on(nodRoot)
	for strPart: String in STR_TURNED:
		_straighten(nodRoot, strPart)
	var nodSpare: Node3D = PlayerModels.make(intMode)
	for strPart: String in STR_BORROWED:
		_borrow(nodRoot, nodSpare, strPart)
	nodSpare.free()
	return nodRoot


## A part the game turns gets a pivot in its place, square to the vehicle, so it turns the right way
## however it (or the whole model) is turned round.
static func _straighten(nodRoot: Node3D, strPart: String) -> void:
	var nodPart: Node3D = nodRoot.find_child(strPart, true, false) as Node3D
	if nodPart == null:
		return
	var nodParent: Node = nodPart.get_parent()
	var trnPart: Transform3D = within(nodPart, nodRoot)
	var nodPivot: Node3D = Node3D.new()
	nodPart.name = strPart + "Model"
	nodPivot.name = strPart
	nodParent.add_child(nodPivot)
	nodPivot.transform = within(nodParent, nodRoot).affine_inverse() * Transform3D(Basis.IDENTITY, trnPart.origin)
	_move(nodPart, nodPivot)
	nodPart.transform = Transform3D(Basis.IDENTITY, trnPart.origin).affine_inverse() * trnPart


## Takes a part from the placeholder if your model has none. An empty named "Headlight" says where the
## placeholder's light goes.
static func _borrow(nodRoot: Node3D, nodSpare: Node3D, strPart: String) -> void:
	var nodSpot: Node3D = nodRoot.find_child(strPart, true, false) as Node3D
	var bolLight: bool = strPart == "Headlight"
	if nodSpot != null and (not bolLight or nodSpot is Light3D or not nodSpot.find_children("*", "Light3D", true, false).is_empty()):
		nodSpot.visible = false # Until someone is on, as in the placeholders.
		return
	var nodPart: Node3D = nodSpare.find_child(strPart, true, false) as Node3D
	if nodPart == null:
		return
	var trnAt: Transform3D = within(nodPart, nodSpare)
	if nodSpot != null:
		trnAt.origin = within(nodSpot, nodRoot).origin
		nodSpot.name = strPart + "Spot"
	# On the microlight they hang from the wing with the pod.
	var nodHolder: Node3D = nodRoot.find_child("Trike", true, false) as Node3D
	if nodHolder == null:
		nodHolder = nodRoot
	_move(nodPart, nodHolder)
	nodPart.transform = within(nodHolder, nodRoot).affine_inverse() * trnAt


static func _move(nodPart: Node3D, nodTo: Node3D) -> void:
	nodPart.owner = null
	nodPart.get_parent().remove_child(nodPart)
	nodTo.add_child(nodPart)


# ---------------------------------------------------------------- the traffic

## The id of a TrafficModels.Kind: "traffic/sports_car".
static func traffic_id(intKind: int) -> String:
	return "traffic/" + TrafficModels.name_of(intKind).replace(" ", "_")


## The mesh for a TrafficModels.Kind: yours, else mshSlot, else the placeholder. matCar and matPool are the
## traffic's materials (TrafficDraw). bolLeft: traffic keeps left, for the side a placeholder bus has its doors on.
static func traffic(intKind: int, matCar: Material, matPool: Material, mshSlot: Mesh = null, bolLeft: bool = false) -> Mesh:
	var mshOwn: ArrayMesh = mesh(traffic_id(intKind), matCar)
	if mshOwn != null:
		TrafficModels.add_pool(mshOwn, intKind)
		mshOwn.surface_set_material(mshOwn.get_surface_count() - 1, matPool)
		return mshOwn
	if mshSlot != null:
		return mshSlot
	if TrafficModels.has_recipe(intKind):
		var mshKit: ArrayMesh = VehicleKit.mesh(TrafficModels.recipe(intKind), matCar, true)
		TrafficModels.add_pool(mshKit, intKind)
		mshKit.surface_set_material(mshKit.get_surface_count() - 1, matPool)
		return mshKit
	var mshOut: ArrayMesh = TrafficModels.make(intKind, bolLeft)
	mshOut.surface_set_material(0, matCar)
	mshOut.surface_set_material(1, matPool)
	return mshOut
