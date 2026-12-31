class_name PlayerModels
extends RefCounted
## Placeholder models, made in code, for the player and the vehicles (M5). All face -Z. The
## car's, bicycle's, microlight's and person's origins are on the ground; the hoverbike's is its middle, and the
## jetski's its middle at the waterline.
## The names matter: CarController spins and steers nodes with "wheel" in their names,
## WalkController swings the limbs, MicrolightController turns "Propeller" and swings "Trike", and CityPlayer shows "Rider" only while someone is on.
## Each vehicle carries a "Headlight" (SpotLight3D). Swap in your own with the Models dock (OwnModels).

const COL_JACKET: Color = Color(0.85, 0.2, 0.15)
const COL_TROUSERS: Color = Color(0.12, 0.13, 0.2)
const COL_SKIN: Color = Color(0.72, 0.52, 0.4)
const COL_CAP: Color = Color(0.95, 0.75, 0.15)
const COL_DARK: Color = Color(0.06, 0.06, 0.07)
const COL_METAL: Color = Color(0.5, 0.52, 0.56)
const COL_CAR: Color = Color(0.75, 0.12, 0.1)
const COL_BIKE: Color = Color(0.1, 0.55, 0.6)
const COL_HOVER: Color = Color(0.22, 0.2, 0.32)
const COL_JETSKI: Color = Color(0.92, 0.9, 0.84)
const COL_SAIL: Color = Color(0.96, 0.95, 0.88)
const COL_SAIL_BAND: Color = Color(0.1, 0.42, 0.48)
const COL_GLASS: Color = Color(0.05, 0.08, 0.11)
const COL_HEADLIGHT: Color = Color(1.0, 0.95, 0.82)
const COL_TAIL: Color = Color(1.0, 0.08, 0.05)
const COL_GLOW: Color = Color(0.2, 0.85, 1.0)
const COL_BAND: Color = Color(0.85, 0.88, 0.92)
## In the order of CityPlayer.DIC_STRIPED: which of TrafficModels.ARR_STRIPED it is painted.
const ARR_STRIPED_PAINT: Array[int] = [2, 0, 0, 1]


## By CityPlayer.Mode, painted from your texture sheet if there is one.
static func make(intMode: int) -> Node3D:
	var nodOut: Node3D = _made(intMode)
	if intMode != CityPlayer.Mode.FOOT:
		SheetVehicles.dress_model(nodOut)
	return nodOut


## Whether a colour of the ones made of boxes is their paint, and not bare metal or rubber.
static func is_paint(colIn: Color) -> bool:
	for colPaint: Color in [COL_CAR, COL_BIKE, COL_BIKE.lightened(0.2), COL_HOVER, COL_HOVER.lightened(0.2), COL_JETSKI, COL_JACKET]:
		if colIn.is_equal_approx(colPaint):
			return true
	return false


static func _made(intMode: int) -> Node3D:
	match intMode:
		CityPlayer.Mode.FOOT:
			return person()
		CityPlayer.Mode.BICYCLE:
			return bicycle()
		CityPlayer.Mode.HOVERBIKE:
			return hoverbike()
		CityPlayer.Mode.JETSKI:
			return jetski()
		CityPlayer.Mode.MICROLIGHT:
			return microlight()
	if PlayerVehicles.has(intMode):
		var nodRoot: Node3D = from_recipe(PlayerVehicles.recipe(intMode), TrafficModels.ARR_PAINT.size() + TrafficModels.ARR_LOUD.size())
		nodRoot.name = CityPlayer.title_of(intMode).to_pascal_case()
		return nodRoot
	return striped(intMode) if CityPlayer.DIC_STRIPED.has(intMode) else car()


static func person() -> Node3D:
	var nodRoot: Node3D = Node3D.new()
	nodRoot.name = "Person"
	_box(nodRoot, "Body", Vector3(0.0, 1.17, 0.0), Vector3(0.44, 0.62, 0.26), COL_JACKET)
	_box(nodRoot, "Head", Vector3(0.0, 1.62, 0.0), Vector3(0.22, 0.26, 0.24), COL_SKIN)
	_box(nodRoot, "Cap", Vector3(0.0, 1.77, -0.04), Vector3(0.25, 0.08, 0.34), COL_CAP)
	# The pizza bag on the back.
	_box(nodRoot, "Delivery", Vector3(0.0, 1.2, 0.3), Vector3(0.44, 0.44, 0.3), COL_CAP.darkened(0.25))
	for fltSide: float in [-1.0, 1.0]:
		var strSide: String = "L" if fltSide < 0.0 else "R"
		_limb(nodRoot, "Leg" + strSide, Vector3(fltSide * 0.11, 0.88, 0.0), Vector3(0.17, 0.88, 0.2), COL_TROUSERS)
		_limb(nodRoot, "Arm" + strSide, Vector3(fltSide * 0.29, 1.45, 0.0), Vector3(0.12, 0.62, 0.15), COL_JACKET.darkened(0.15))
	return nodRoot


static func bicycle() -> Node3D:
	var nodRoot: Node3D = Node3D.new()
	nodRoot.name = "Bicycle"
	for fltZ: float in [-0.52, 0.52]:
		_wheel(nodRoot, "WheelFront" if fltZ < 0.0 else "WheelBack", Vector3(0.0, 0.34, fltZ), 0.34, 0.05)
	_bar(nodRoot, Vector3(0.0, 0.34, 0.52), Vector3(0.0, 0.82, 0.2), 0.04, COL_BIKE)
	_bar(nodRoot, Vector3(0.0, 0.34, 0.52), Vector3(0.0, 0.32, 0.08), 0.04, COL_BIKE)
	_bar(nodRoot, Vector3(0.0, 0.32, 0.08), Vector3(0.0, 0.88, 0.22), 0.045, COL_BIKE)
	_bar(nodRoot, Vector3(0.0, 0.32, 0.08), Vector3(0.0, 0.8, -0.34), 0.045, COL_BIKE)
	_bar(nodRoot, Vector3(0.0, 0.8, 0.2), Vector3(0.0, 0.84, -0.34), 0.045, COL_BIKE)
	_bar(nodRoot, Vector3(0.0, 0.34, -0.52), Vector3(0.0, 1.0, -0.32), 0.04, COL_METAL)
	_box(nodRoot, "Bars", Vector3(0.0, 1.02, -0.34), Vector3(0.56, 0.04, 0.04), COL_DARK)
	_box(nodRoot, "Saddle", Vector3(0.0, 0.93, 0.24), Vector3(0.16, 0.06, 0.26), COL_DARK)
	# The pizza box on the rack.
	_box(nodRoot, "Delivery", Vector3(0.0, 0.98, 0.62), Vector3(0.44, 0.34, 0.44), COL_JACKET)
	_rider(nodRoot, Vector3(0.0, 0.96, 0.2), Vector3(0.26, 1.02, -0.32), 0.34)
	_headlight(nodRoot, Vector3(0.0, 0.92, -0.48), 32.0, 3.0, 30.0)
	_box(nodRoot, "Tail", Vector3(0.0, 0.76, 0.85), Vector3(0.07, 0.05, 0.03), COL_TAIL, 3.0)
	return nodRoot


static func hoverbike() -> Node3D:
	var nodRoot: Node3D = Node3D.new()
	nodRoot.name = "Hoverbike"
	_box(nodRoot, "Hull", Vector3(0.0, 0.0, 0.0), Vector3(0.42, 0.42, 2.1), COL_HOVER)
	_box(nodRoot, "Nose", Vector3(0.0, 0.12, -0.92), Vector3(0.52, 0.34, 0.5), COL_HOVER.lightened(0.2))
	_box(nodRoot, "Seat", Vector3(0.0, 0.26, 0.35), Vector3(0.34, 0.12, 0.9), COL_DARK)
	_box(nodRoot, "Bars", Vector3(0.0, 0.5, -0.5), Vector3(0.7, 0.05, 0.05), COL_METAL)
	for fltZ: float in [-0.75, 0.75]:
		_box(nodRoot, "Pad", Vector3(0.0, -0.26, fltZ), Vector3(0.72, 0.12, 0.55), COL_METAL.darkened(0.4))
		_box(nodRoot, "Glow", Vector3(0.0, -0.33, fltZ), Vector3(0.6, 0.03, 0.44), COL_GLOW, 3.0)
	# The pizza box behind the seat.
	_box(nodRoot, "Delivery", Vector3(0.0, 0.48, 0.92), Vector3(0.44, 0.34, 0.42), COL_JACKET)
	_rider(nodRoot, Vector3(0.0, 0.32, 0.3), Vector3(0.3, 0.52, -0.46), -0.18)
	_headlight(nodRoot, Vector3(0.0, 0.14, -1.2), 70.0, 6.0, 32.0)
	_box(nodRoot, "Tail", Vector3(0.0, 0.08, 1.06), Vector3(0.34, 0.06, 0.03), COL_TAIL, 3.0)
	return nodRoot


static func jetski() -> Node3D:
	var nodRoot: Node3D = Node3D.new()
	nodRoot.name = "Jetski"
	_box(nodRoot, "Hull", Vector3(0.0, 0.02, 0.2), Vector3(0.96, 0.34, 2.3), COL_DARK)
	_box(nodRoot, "Deck", Vector3(0.0, 0.26, 0.2), Vector3(0.86, 0.18, 2.24), COL_JETSKI)
	# The bow: narrower and tipped up.
	for fltSide: float in [-1.0, 1.0]:
		var nodCheek: MeshInstance3D = _box(nodRoot, "BowL" if fltSide < 0.0 else "BowR", Vector3(fltSide * 0.2, 0.2, -1.12), Vector3(0.42, 0.34, 0.95), COL_JETSKI)
		nodCheek.rotation = Vector3(0.2, fltSide * 0.3, 0.0)
	var nodHood: MeshInstance3D = _box(nodRoot, "Hood", Vector3(0.0, 0.5, -0.62), Vector3(0.52, 0.34, 0.9), COL_JACKET)
	nodHood.rotation = Vector3(-0.35, 0.0, 0.0)
	_box(nodRoot, "Seat", Vector3(0.0, 0.5, 0.45), Vector3(0.36, 0.34, 1.25), COL_DARK)
	_box(nodRoot, "Bars", Vector3(0.0, 0.86, -0.38), Vector3(0.72, 0.05, 0.05), COL_METAL)
	_bar(nodRoot, Vector3(0.0, 0.6, -0.55), Vector3(0.0, 0.86, -0.38), 0.08, COL_METAL)
	# The pizza box behind the seat.
	_box(nodRoot, "Delivery", Vector3(0.0, 0.54, 1.18), Vector3(0.46, 0.36, 0.42), COL_JACKET)
	for fltX: float in [-0.485, 0.485]:
		_box(nodRoot, "Glow", Vector3(fltX, 0.17, 0.2), Vector3(0.02, 0.05, 2.1), COL_GLOW, 3.0)
	_rider(nodRoot, Vector3(0.0, 0.74, 0.35), Vector3(0.31, 0.88, -0.36), 0.36)
	_headlight(nodRoot, Vector3(0.0, 0.5, -1.35), 60.0, 6.0, 34.0)
	_box(nodRoot, "Lamp", Vector3(0.0, 0.46, -1.1), Vector3(0.3, 0.08, 0.1), COL_HEADLIGHT, 4.0)
	_box(nodRoot, "Tail", Vector3(0.0, 0.27, 1.33), Vector3(0.4, 0.06, 0.03), COL_TAIL, 3.0)
	return nodRoot


static func car() -> Node3D:
	var nodRoot: Node3D = Node3D.new()
	nodRoot.name = "Car"
	_box(nodRoot, "Hull", Vector3(0.0, 0.58, 0.0), Vector3(1.8, 0.52, 4.2), COL_CAR)
	_box(nodRoot, "Cabin", Vector3(0.0, 1.05, 0.25), Vector3(1.5, 0.5, 2.0), COL_GLASS)
	_box(nodRoot, "Roof", Vector3(0.0, 1.33, 0.3), Vector3(1.46, 0.07, 1.7), COL_CAR)
	# The sign on the roof.
	_box(nodRoot, "Sign", Vector3(0.0, 1.52, 0.3), Vector3(0.8, 0.28, 0.24), COL_CAP, 1.5)
	for fltX: float in [-0.84, 0.84]:
		for fltZ: float in [-1.35, 1.35]:
			_wheel(nodRoot, "Wheel%s%s" % ["Front" if fltZ < 0.0 else "Back", "L" if fltX < 0.0 else "R"], Vector3(fltX, 0.35, fltZ), 0.35, 0.24)
		_box(nodRoot, "Lamp", Vector3(fltX * 0.75, 0.66, -2.11), Vector3(0.34, 0.14, 0.04), COL_HEADLIGHT, 4.0)
		_box(nodRoot, "Tail", Vector3(fltX * 0.75, 0.68, 2.11), Vector3(0.36, 0.12, 0.04), COL_TAIL, 3.0)
	_headlight(nodRoot, Vector3(0.0, 0.75, -2.2), 75.0, 7.0, 34.0)
	return nodRoot


## The coupe, the wedge and the vans, from the vehicle kit (VehicleKit), with wheels that turn and the pizza sign on the roof.
static func striped(intMode: int) -> Node3D:
	var intPaint: int = TrafficModels.ARR_PAINT.size() + TrafficModels.ARR_LOUD.size() + ARR_STRIPED_PAINT[CityPlayer.DIC_STRIPED.keys().find(intMode)]
	var nodRoot: Node3D = from_recipe(TrafficModels.recipe(CityPlayer.DIC_STRIPED[intMode]), intPaint)
	nodRoot.name = CityPlayer.title_of(intMode).to_pascal_case()
	fit_stripes(nodRoot, CarStripes.Kind.CLASSIC)
	return nodRoot


## Any vehicle of the kit to drive, with the parts its controller moves: wheels that turn, and on a microlight the sail over
## the swinging pod and the propeller. A rider and a pizza box if the body has a place for them, the pizza sign if it is a car.
## The meshes are MultiMeshes of one, because that is how traffic.gdshader is told the paint and the stripes.
## intPaint: which of the traffic's paints, for one without its own.
static func from_recipe(resRecipe: VehicleRecipe, intPaint: int) -> Node3D:
	var matCar: ShaderMaterial = TrafficDraw.make_car_material()
	var dicMounts: Dictionary[String, Transform3D] = VehicleKit.mounts(resRecipe.strBody)
	var vc3Lift: Vector3 = Vector3(0.0, resRecipe.fltLift, 0.0)
	var nodRoot: Node3D = Node3D.new()
	nodRoot.name = "KitVehicle"
	var nodHolder: Node3D = nodRoot
	if resRecipe.intDrive == VehicleRecipe.Drive.MICROLIGHT:
		var vc3Hang: Vector3 = (dicMounts["Sail"].origin if dicMounts.has("Sail") else KitCraft.VC3_HANG) + vc3Lift
		var nodTrike: Node3D = Node3D.new()
		nodTrike.name = "Trike"
		nodTrike.position = vc3Hang
		nodRoot.add_child(nodTrike)
		nodHolder = Node3D.new()
		nodHolder.name = "Pod"
		nodHolder.position = -vc3Hang
		nodTrike.add_child(nodHolder)
		_kit_mesh(nodRoot, "Wing", VehicleKit.body(resRecipe, matCar, VehicleKit.Moves.SAIL), intPaint)
		_kit_mesh(nodHolder, "Body", VehicleKit.body(resRecipe, matCar, VehicleKit.Moves.STILL), intPaint)
		_kit_propellers(nodHolder, resRecipe, matCar, intPaint)
	else:
		_kit_mesh(nodRoot, "Body", VehicleKit.body(resRecipe, matCar), intPaint)
	for arrWheel: Array in VehicleKit.wheels(resRecipe, matCar):
		var nodWheel: Node3D = Node3D.new()
		nodWheel.name = arrWheel[0]
		nodWheel.position = arrWheel[1]
		nodHolder.add_child(nodWheel)
		_kit_mesh(nodWheel, "Mesh", arrWheel[2], intPaint)
	fit_stripes(nodRoot, maxi(resRecipe.intStripes, CarStripes.Kind.NONE))
	var vc3Size: Vector3 = VehicleKit.size(resRecipe)
	if resRecipe.intDrive == VehicleRecipe.Drive.CAR:
		var vc3Sign: Vector3 = Vector3(0.0, vc3Size.y, 0.3)
		for trnSign: Transform3D in VehicleKit.spots(dicMounts, "Sign"):
			vc3Sign = trnSign.origin + Vector3(0.0, 0.11, 0.0) + vc3Lift
		_box(nodRoot, "Sign", vc3Sign, Vector3(0.7, 0.22, 0.2), COL_CAP, 1.5)
	if dicMounts.has("Delivery"):
		_box(nodHolder, "Delivery", dicMounts["Delivery"].origin + vc3Lift, Vector3(0.44, 0.34, 0.42), COL_JACKET)
	if dicMounts.has("Rider"):
		var vc3Seat: Vector3 = dicMounts["Rider"].origin + vc3Lift
		var vc3Hand: Vector3 = (dicMounts["Hands_R"].origin + vc3Lift) if dicMounts.has("Hands_R") else vc3Seat + Vector3(0.28, 0.15, -0.65)
		_rider(nodHolder, vc3Seat, vc3Hand, dicMounts["Feet"].origin.y + resRecipe.fltLift if dicMounts.has("Feet") else vc3Seat.y - 0.55)
	var vc3Light: Vector3 = (dicMounts["Headlight"].origin + vc3Lift) if dicMounts.has("Headlight") else Vector3(0.0, 0.75, -vc3Size.z * 0.5 - 0.1)
	if resRecipe.intDrive == VehicleRecipe.Drive.BICYCLE:
		_headlight(nodHolder, vc3Light, 32.0, 3.0, 30.0)
	else:
		_headlight(nodHolder, vc3Light, 75.0, 7.0, 34.0)
	return nodRoot


## The propellers of a microlight, each on a pivot. MicrolightController turns the first.
static func _kit_propellers(nodParent: Node3D, resRecipe: VehicleRecipe, matCar: ShaderMaterial, intPaint: int) -> void:
	for arrPiece: Array in VehicleKit.pieces(resRecipe, matCar):
		if VehicleKit.moves_of(resRecipe, arrPiece[0]) != VehicleKit.Moves.PROPELLER:
			continue
		var trnAt: Transform3D = arrPiece[2]
		var nodPropeller: Node3D = Node3D.new()
		nodPropeller.name = "Propeller"
		nodPropeller.transform = Transform3D(Basis(trnAt.basis.get_rotation_quaternion()), trnAt.origin)
		nodParent.add_child(nodPropeller)
		var mshBlades: ArrayMesh = VehicleKit.moved(arrPiece[1], nodPropeller.transform.affine_inverse() * trnAt)
		_kit_mesh(nodPropeller, "Blades", mshBlades, intPaint)
		_blur(nodPropeller, mshBlades.get_aabb().size.x * 0.505)


static func _kit_mesh(nodParent: Node3D, strName: String, mshOf: ArrayMesh, intPaint: int) -> void:
	if mshOf.get_surface_count() == 0:
		return
	var nodMesh: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodMesh.name = strName
	nodMesh.multimesh = TrafficDraw.make_copies(mshOf, 1)
	nodMesh.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	nodMesh.set_meta("paint", intPaint)
	nodParent.add_child(nodMesh)


## The paint one of those has under its stripes.
static func paint_of(intMode: int) -> Color:
	if PlayerVehicles.has(intMode):
		var resRecipe: VehicleRecipe = PlayerVehicles.recipe(intMode)
		return resRecipe.colPaint if resRecipe.bolOwnPaint else TrafficModels.ARR_STRIPED[0] # As make() paints it.
	return TrafficModels.ARR_STRIPED[ARR_STRIPED_PAINT[CityPlayer.DIC_STRIPED.keys().find(intMode)]]


## Changes the stripes (CarStripes.Kind) on one of those. Your own models keep their looks.
static func fit_stripes(nodModel: Node3D, intStripes: int) -> void:
	for nodEach: Node in nodModel.find_children("*", "MultiMeshInstance3D", true, false):
		if nodEach.has_meta("paint"):
			var mmsKit: MultiMesh = (nodEach as MultiMeshInstance3D).multimesh
			mmsKit.set_instance_custom_data(0, Color(float(nodEach.get_meta("paint")), 0.0, 1.0, float(intStripes)))
			mmsKit.reset_instance_physics_interpolation(0)


## VehicleControllers' placeholder microlight (glider_model.gd): the wing on its mast, and hanging
## from the same point the pod with its wheels, engine and propeller.
static func microlight() -> Node3D:
	var nodRoot: Node3D = Node3D.new()
	nodRoot.name = "Microlight"
	var vc3Hang: Vector3 = Vector3(0.0, 2.4, -0.1)
	var nodWing: Node3D = Node3D.new()
	nodWing.name = "Wing"
	nodWing.position = vc3Hang
	nodRoot.add_child(nodWing)
	_sail(nodWing, Vector3(0.0, 0.35, -2.6), Vector3(5.25, 0.55, 1.0), Vector3(0.0, 0.25, 0.8))
	# Lit along the back edge, so the wing is seen at night.
	for fltSide: float in [-1.0, 1.0]:
		var vc3In: Vector3 = Vector3(fltSide * 0.1, 0.26, 0.84)
		var vc3Out: Vector3 = Vector3(fltSide * 5.2, 0.56, 1.03)
		var nodStrip: MeshInstance3D = _box(nodWing, "Glow", (vc3In + vc3Out) * 0.5, Vector3(0.04, 0.04, vc3In.distance_to(vc3Out)), COL_GLOW, 3.0)
		nodStrip.basis = Basis.looking_at(vc3Out - vc3In)
	var nodTrike: Node3D = Node3D.new()
	nodTrike.name = "Trike"
	nodTrike.position = vc3Hang
	nodRoot.add_child(nodTrike)
	# Everything on the pod is placed from the ground, through this.
	var nodPod: Node3D = Node3D.new()
	nodPod.name = "Pod"
	nodPod.position = -vc3Hang
	nodTrike.add_child(nodPod)
	_bar(nodPod, vc3Hang + Vector3(0.0, 0.1, 0.0), Vector3(0.0, 0.85, 0.25), 0.09, COL_METAL)
	_bar(nodPod, vc3Hang, Vector3(0.0, 0.3, -1.5), 0.06, COL_METAL)
	# The A-frame, whose bar the pilot holds.
	var vc3Bar: Vector3 = vc3Hang + Vector3(0.0, -1.0, -0.95)
	for fltSide: float in [-1.0, 1.0]:
		_bar(nodPod, vc3Hang + Vector3(0.0, 0.05, -0.1), vc3Bar + Vector3(fltSide * 0.65, 0.0, 0.0), 0.05, COL_DARK)
	_bar(nodPod, vc3Bar - Vector3(0.65, 0.0, 0.0), vc3Bar + Vector3(0.65, 0.0, 0.0), 0.05, COL_DARK)
	var nodHull: MeshInstance3D = _box(nodPod, "Hull", Vector3(0.0, 0.62, -0.4), Vector3(0.66, 0.36, 1.5), COL_BIKE)
	nodHull.rotation = Vector3(0.05, 0.0, 0.0)
	var nodNose: MeshInstance3D = _box(nodPod, "Nose", Vector3(0.0, 0.68, -1.3), Vector3(0.52, 0.42, 0.7), COL_BIKE.lightened(0.2))
	nodNose.rotation = Vector3(-0.35, 0.0, 0.0)
	var nodBack: MeshInstance3D = _box(nodPod, "SeatBack", Vector3(0.0, 1.15, 0.16), Vector3(0.5, 0.65, 0.08), COL_DARK)
	nodBack.rotation = Vector3(0.3, 0.0, 0.0)
	_box(nodPod, "Engine", Vector3(0.0, 1.05, 0.47), Vector3(0.45, 0.42, 0.45), COL_METAL.darkened(0.4))
	# The pizza box, under the engine.
	_box(nodPod, "Delivery", Vector3(0.0, 0.66, 0.55), Vector3(0.44, 0.32, 0.42), COL_JACKET)
	var vc3Axle: Vector3 = Vector3(0.0, 0.25, 0.45)
	_bar(nodPod, vc3Axle - Vector3(0.85, 0.0, 0.0), vc3Axle + Vector3(0.85, 0.0, 0.0), 0.05, COL_METAL)
	for fltSide: float in [-1.0, 1.0]:
		_wheel(nodPod, "WheelBack" + ("L" if fltSide < 0.0 else "R"), vc3Axle + Vector3(0.92 * fltSide, 0.0, 0.0), 0.25, 0.12)
	_wheel(nodPod, "WheelFront", Vector3(0.0, 0.22, -1.55), 0.22, 0.1)
	var nodPropeller: Node3D = Node3D.new()
	nodPropeller.name = "Propeller"
	nodPropeller.position = Vector3(0.0, 1.05, 0.78)
	nodPod.add_child(nodPropeller)
	_box(nodPropeller, "Blades", Vector3.ZERO, Vector3(1.7, 0.13, 0.04), COL_DARK.lightened(0.15))
	_blur(nodPropeller, 0.86)
	_rider(nodPod, Vector3(0.0, 0.95, -0.1), Vector3(0.3, vc3Bar.y, vc3Bar.z), 0.5)
	_headlight(nodPod, Vector3(0.0, 0.7, -1.75), 90.0, 7.0, 34.0)
	_box(nodPod, "Lamp", Vector3(0.0, 0.66, -1.68), Vector3(0.3, 0.1, 0.04), COL_HEADLIGHT, 4.0)
	_box(nodPod, "Tail", Vector3(0.0, 0.66, 0.77), Vector3(0.34, 0.06, 0.03), COL_TAIL, 3.0)
	return nodRoot


## Makes a placeholder's pizza box ("Delivery") look like the one fitted: its height, and bands round an
## insulated one. The car has none to show, and your own models keep theirs.
static func fit_box(nodModel: Node3D, resBox: PizzaBox) -> void:
	var nodBox: MeshInstance3D = nodModel.find_child("Delivery", true, false) as MeshInstance3D
	if nodBox == null or not nodBox.mesh is BoxMesh:
		return
	var vc3Size: Vector3 = (nodBox.mesh as BoxMesh).size
	if not nodBox.has_meta("height"):
		nodBox.set_meta("height", nodBox.position.y)
	nodBox.scale = Vector3(1.0, resBox.fltTall, 1.0)
	# It grows upwards.
	nodBox.position.y = float(nodBox.get_meta("height")) + vc3Size.y * (resBox.fltTall - 1.0) * 0.5
	if resBox.bolBands and nodBox.find_children("Band*", "", false, false).is_empty():
		for fltUp: float in [-0.25, 0.25]:
			_box(nodBox, "Band", Vector3(0.0, fltUp * vc3Size.y, 0.0), Vector3(vc3Size.x + 0.02, vc3Size.y * 0.16, vc3Size.z + 0.02), COL_BAND, 0.6)
	for nodBand: Node in nodBox.find_children("Band*", "", false, false):
		(nodBand as MeshInstance3D).visible = resBox.bolBands


## Paints a placeholder from a mission (MissionRunner) in a faction's colours and pattern, or back in its own (-1).
static func fit_livery(nodModel: Node3D, intFaction: int) -> void:
	for strPart: String in ["Hull", "Nose", "Hood", "Deck", "BowL", "BowR"]:
		for nodEach: Node in nodModel.find_children(strPart, "MeshInstance3D", true, false):
			if (nodEach as MeshInstance3D).mesh is BoxMesh:
				(nodEach as MeshInstance3D).material_override = TrinketLooks.cloth(intFaction) if intFaction >= 0 else null


## The same for one made from the vehicle kit (PlayerVehicles): its body is made again in the faction's paint, with its stripes over it.
static func fit_paint(nodModel: Node3D, intMode: int, intFaction: int) -> void:
	var nodBody: MultiMeshInstance3D = nodModel.get_node_or_null("Body") as MultiMeshInstance3D
	if nodBody == null or not nodBody.has_meta("paint") or int(nodBody.get_meta("faction", -1)) == intFaction:
		return
	nodBody.set_meta("faction", intFaction)
	var resPainted: VehicleRecipe = painted(intMode, intFaction)
	nodBody.multimesh.mesh = VehicleKit.body(resPainted, TrafficDraw.make_car_material())
	fit_stripes(nodModel, maxi(resPainted.intStripes, CarStripes.Kind.NONE))


## The recipe of one of PlayerVehicles in the paint and stripes of a faction (CityFactions.Faction), or as it comes for -1 and for the
## faction whose stripes it was made with.
static func painted(intMode: int, intFaction: int) -> VehicleRecipe:
	var resOut: VehicleRecipe = PlayerVehicles.recipe(intMode)
	if intFaction < 0 or resOut.intStripes == CarStripes.of_faction(intFaction):
		return resOut
	resOut = resOut.copy()
	resOut.bolOwnPaint = true
	resOut.colPaint = TrinketLooks.ARR_CLOTH[intFaction]
	resOut.bolOwnSecond = true
	resOut.colSecond = TrinketLooks.ARR_THREAD[intFaction]
	resOut.intStripes = CarStripes.of_faction(intFaction)
	return resOut


# ---------------------------------------------------------------- parts

## A hang glider's sail: bands of two colours out to the tips, on a keel and two leading edges.
## vc3Tip is the right-hand one.
static func _sail(nodParent: Node3D, vc3Nose: Vector3, vc3Tip: Vector3, vc3Tail: Vector3) -> void:
	const INT_BANDS: int = 6
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for fltSide: float in [-1.0, 1.0]:
		var vc3End: Vector3 = Vector3(vc3Tip.x * fltSide, vc3Tip.y, vc3Tip.z)
		for intI: int in range(INT_BANDS):
			var fltA: float = float(intI) / float(INT_BANDS)
			var fltB: float = float(intI + 1) / float(INT_BANDS)
			var arrCorners: Array[Vector3] = [vc3Nose.lerp(vc3End, fltA), vc3Nose.lerp(vc3End, fltB), vc3Tail.lerp(vc3End, fltB), vc3Tail.lerp(vc3End, fltA)]
			objTool.set_color(COL_CAP if intI == INT_BANDS - 1 else COL_SAIL if intI % 2 == 0 else COL_SAIL_BAND)
			# Wound so that both halves face up.
			for intCorner: int in ([0, 1, 2, 0, 2, 3] if fltSide > 0.0 else [0, 2, 1, 0, 3, 2]):
				objTool.add_vertex(arrCorners[intCorner])
	objTool.generate_normals()
	var matSail: StandardMaterial3D = StandardMaterial3D.new()
	matSail.vertex_color_use_as_albedo = true
	matSail.vertex_color_is_srgb = true
	matSail.cull_mode = BaseMaterial3D.CULL_DISABLED
	matSail.roughness = 0.8
	objTool.set_material(WebLooks.solid(matSail))
	var nodSail: MeshInstance3D = MeshInstance3D.new()
	nodSail.name = "Sail"
	nodSail.mesh = objTool.commit()
	nodParent.add_child(nodSail)
	_bar(nodParent, vc3Nose, vc3Tail + Vector3(0.0, 0.0, 0.3), 0.08, COL_METAL)
	for fltSide: float in [-1.0, 1.0]:
		_bar(nodParent, vc3Nose, Vector3(vc3Tip.x * fltSide, vc3Tip.y, vc3Tip.z), 0.08, COL_METAL)


static func _material(colIn: Color, fltGlow: float) -> StandardMaterial3D:
	var matOut: StandardMaterial3D = StandardMaterial3D.new()
	matOut.albedo_color = colIn
	matOut.roughness = 0.6
	if fltGlow > 0.0:
		matOut.emission_enabled = true
		matOut.emission = colIn
		matOut.emission_energy_multiplier = fltGlow
	return WebLooks.solid(matOut)


static func _box(nodParent: Node3D, strName: String, vc3At: Vector3, vc3Size: Vector3, colIn: Color, fltGlow: float = 0.0) -> MeshInstance3D:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	mshBox.material = _material(colIn, fltGlow)
	var nodBox: MeshInstance3D = MeshInstance3D.new()
	nodBox.name = strName
	nodBox.mesh = mshBox
	nodBox.position = vc3At
	nodParent.add_child(nodBox)
	return nodBox


## A box hanging from vc3Top, on a pivot there (so it swings from the hip or shoulder).
static func _limb(nodParent: Node3D, strName: String, vc3Top: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	var nodPivot: Node3D = Node3D.new()
	nodPivot.name = strName
	nodPivot.position = vc3Top
	nodParent.add_child(nodPivot)
	_box(nodPivot, "Mesh", Vector3(0.0, -vc3Size.y * 0.5, 0.0), vc3Size, colIn)


## A square bar between two points.
static func _bar(nodParent: Node3D, vc3A: Vector3, vc3B: Vector3, fltThick: float, colIn: Color) -> void:
	var nodBar: MeshInstance3D = _box(nodParent, "Bar", (vc3A + vc3B) * 0.5, Vector3(fltThick, fltThick, vc3A.distance_to(vc3B)), colIn)
	var vc3Way: Vector3 = (vc3B - vc3A).normalized()
	nodBar.basis = Basis.looking_at(vc3Way, Vector3.RIGHT if absf(vc3Way.y) > 0.99 else Vector3.UP)


## A tyre with a hub and spokes, so it can be seen turning, on an axle along x.
static func _wheel(nodParent: Node3D, strName: String, vc3At: Vector3, fltRadius: float, fltWidth: float) -> void:
	var nodWheel: Node3D = Node3D.new()
	nodWheel.name = strName
	nodWheel.position = vc3At
	nodParent.add_child(nodWheel)
	var mshTyre: TorusMesh = TorusMesh.new()
	mshTyre.outer_radius = fltRadius
	mshTyre.inner_radius = maxf(fltRadius - maxf(fltWidth, 0.06), 0.05)
	mshTyre.rings = 24
	mshTyre.ring_segments = 8
	mshTyre.material = _material(COL_DARK, 0.0)
	var nodTyre: MeshInstance3D = MeshInstance3D.new()
	nodTyre.name = "Tyre"
	nodTyre.mesh = mshTyre
	nodTyre.rotation = Vector3(0.0, 0.0, PI * 0.5)
	nodWheel.add_child(nodTyre)
	for intI: int in range(3):
		var nodSpoke: MeshInstance3D = _box(nodWheel, "Spoke", Vector3.ZERO, Vector3(fltWidth * 0.5, fltRadius * 1.7, 0.04), COL_METAL)
		nodSpoke.rotation = Vector3(PI * float(intI) / 3.0, 0.0, 0.0)


## What is seen of a propeller spinning fast: MicrolightController fades it in.
static func _blur(nodPropeller: Node3D, fltRadius: float) -> void:
	var mshBlur: CylinderMesh = CylinderMesh.new()
	mshBlur.top_radius = fltRadius
	mshBlur.bottom_radius = fltRadius
	mshBlur.height = 0.005
	var matBlur: StandardMaterial3D = StandardMaterial3D.new()
	matBlur.albedo_color = Color(0.85, 0.85, 0.85, 0.0)
	matBlur.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mshBlur.material = matBlur
	var nodBlur: MeshInstance3D = MeshInstance3D.new()
	nodBlur.name = "PropellerBlur"
	nodBlur.mesh = mshBlur
	nodBlur.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	nodBlur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodPropeller.add_child(nodBlur)


## A sitting rider: hips at vc3Seat, hands at vc3Hand (mirrored), feet at height fltFootY.
static func _rider(nodParent: Node3D, vc3Seat: Vector3, vc3Hand: Vector3, fltFootY: float) -> void:
	var nodRider: Node3D = Node3D.new()
	nodRider.name = "Rider"
	nodRider.visible = false
	nodParent.add_child(nodRider)
	var vc3Neck: Vector3 = vc3Seat + Vector3(0.0, 0.58, -0.2)
	_bar(nodRider, vc3Seat, vc3Neck, 0.3, COL_JACKET)
	_box(nodRider, "Head", vc3Neck + Vector3(0.0, 0.2, -0.04), Vector3(0.22, 0.26, 0.24), COL_SKIN)
	_box(nodRider, "Cap", vc3Neck + Vector3(0.0, 0.35, -0.08), Vector3(0.25, 0.08, 0.34), COL_CAP)
	for fltSide: float in [-1.0, 1.0]:
		var vc3Side: Vector3 = Vector3(fltSide, 1.0, 1.0)
		_bar(nodRider, vc3Neck + Vector3(fltSide * 0.2, -0.06, 0.0), vc3Hand * vc3Side, 0.1, COL_JACKET.darkened(0.15))
		var vc3Knee: Vector3 = vc3Seat + Vector3(fltSide * 0.17, -0.12, -0.42)
		_bar(nodRider, vc3Seat + Vector3(fltSide * 0.1, 0.0, 0.0), vc3Knee, 0.15, COL_TROUSERS)
		_bar(nodRider, vc3Knee, Vector3(fltSide * 0.17, fltFootY, vc3Seat.z - 0.2), 0.12, COL_TROUSERS)


static func _headlight(nodParent: Node3D, vc3At: Vector3, fltRange: float, fltEnergy: float, fltAngle: float) -> void:
	var nodLight: SpotLight3D = SpotLight3D.new()
	nodLight.name = "Headlight"
	nodLight.position = vc3At
	nodLight.rotation = Vector3(deg_to_rad(-5.0), 0.0, 0.0)
	nodLight.spot_range = fltRange
	nodLight.spot_angle = fltAngle
	nodLight.light_energy = fltEnergy
	nodLight.light_color = COL_HEADLIGHT
	nodLight.shadow_enabled = false
	nodLight.visible = false
	nodParent.add_child(nodLight)
