class_name NewsBarriers
extends Node3D
## Puts up what the news stands on the roads (CityNews, NewsClosure), with a sign that says what it is: barriers
## across both ends of a closed road; one row across the streets into a lockdown, with a gap at each kerb
## that a bike fits through; and police checkpoints, which have those gaps too, an arm for each way that goes
## up for a car once it has waited, and a police car or an armoured truck beside it. They are solid, and high enough that nothing
## hops over. Some lockdown rows have an armoured carrier behind them. The barriers are the streets' own (StreetKinds.BARRIER)
## and the police vehicles are the traffic's, so your models of them show here too. The options card's "Road vehicles"
## decides on the armoured ones: always there with futuristic vehicles, at about half with a mix, never otherwise.
##
## A police pass (VehicleUpgrade) has the arms lifted as you come, and the corporate lanyard (Trinket) has a lockdown's row
## taken away while you are near it.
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
## You have to stop this near a checkpoint's arm to be let through, metres, slower than this, metres a second.
const FLT_STOP_NEAR: float = 9.0
const FLT_STOPPED: float = 1.5
## With a pass the arm goes up from here on, and with the lanyard a row is away between these, metres.
const FLT_PASS: float = 34.0
const FLT_LIFT: float = 34.0
const FLT_LIFT_KEEP: float = 42.0
## You are told about it from here on, metres.
const FLT_TELL: float = 60.0
## The arms' height, metres, and how fast they go up and down, radians a second.
const FLT_ARM_HEIGHT: float = 1.05
const FLT_ARM_PACE: float = 1.6

var nodNews: CityNews
var fltLook: float = 0.0
## The barriers standing: closure -> [Node3D, Node3D], one an end (or just one), null while it can't be put down.
var dicStanding: Dictionary[NewsClosure, Array] = {}
var matBoard: StandardMaterial3D
## The arms' stripes: the light ones and the dark ones.
var arrArmMats: Array[StandardMaterial3D] = []
## The police vehicles by TrafficModels.Kind, made when first wanted, and their materials.
var dicPolice: Dictionary[int, Mesh] = {}
var matCar: ShaderMaterial
var matPool: ShaderMaterial
## The checkpoint you are waiting at, how long for, seconds, and the one you have been told about.
var objWaiting: NewsClosure = null
var fltWaited: float = 0.0
var objTold: NewsClosure = null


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
	WebLooks.solid(matBoard)
	# One of all it is made of, out of sight, so that its materials are ready from the start.
	for colStripe: Color in [Color(0.95, 0.95, 0.95), Color(0.75, 0.04, 0.03)]:
		var matStripe: StandardMaterial3D = StandardMaterial3D.new()
		matStripe.albedo_color = colStripe
		matStripe.emission_enabled = true
		matStripe.emission = colStripe
		matStripe.emission_energy_multiplier = 0.4
		arrArmMats.append(WebLooks.solid(matStripe))
	matPool = ShaderMaterial.new()
	matPool.shader = load("res://game/traffic/traffic_pool.gdshader") as Shader
	matCar = TrafficDraw.make_car_material()
	var objSample: NewsClosure = NewsClosure.new()
	objSample.intKind = NewsClosure.Kind.CHECK
	var nodSample: Node3D = _make(objSample)
	nodSample.name = "Sample"
	nodSample.visible = false
	nodSample.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(nodSample)


func _process(fltDelta: float) -> void:
	if nodNews == null:
		return
	_work_checks(fltDelta)
	_work_rows()
	fltLook -= fltDelta
	if fltLook > 0.0:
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
	return nodPlayer.where()


func _away(objClosure: NewsClosure) -> float:
	var vc3You: Vector3 = _you()
	return Vector2(nodNews.nodOrigin.world_x(vc3You.x) - objClosure.fltX, nodNews.nodOrigin.world_z(vc3You.z) - objClosure.fltZ).length() - objClosure.fltLong * 0.5


## Puts up what isn't up yet, once you are out of the way.
func _stand(objClosure: NewsClosure) -> void:
	if not dicStanding.has(objClosure):
		dicStanding[objClosure] = [null, null].slice(0, objClosure.rows())
	var arrEnds: Array = dicStanding[objClosure]
	if not arrEnds.has(null):
		return
	var vc3You: Vector3 = _you()
	var fltYouX: float = nodNews.nodOrigin.world_x(vc3You.x)
	var fltYouZ: float = nodNews.nodOrigin.world_z(vc3You.z)
	if nodNews.nodPlayer.bolPlaying and objClosure.holds(fltYouX, fltYouZ, 4.0):
		return
	for intEnd: int in range(arrEnds.size()):
		var vc2Off: Vector2 = Vector2(objClosure.end_x(intEnd) - fltYouX, objClosure.end_z(intEnd) - fltYouZ)
		if arrEnds[intEnd] == null and vc2Off.length() > FLT_CLEAR:
			arrEnds[intEnd] = _make(objClosure)
			add_child(arrEnds[intEnd])
	_put_in_place()


func _put_in_place() -> void:
	for objClosure: NewsClosure in dicStanding:
		for intEnd: int in range(dicStanding[objClosure].size()):
			var nodEnd: Node3D = dicStanding[objClosure][intEnd]
			if nodEnd == null:
				continue
			nodEnd.position = Vector3(nodNews.nodOrigin.scene_x(objClosure.end_x(intEnd)), objClosure.end_height(intEnd), nodNews.nodOrigin.scene_z(objClosure.end_z(intEnd)))
			# Its front (-Z) faces out, towards whoever comes.
			var vc2Out: Vector2 = objClosure.vc2Way * (1.0 if intEnd > 0 else -1.0)
			nodEnd.rotation.y = atan2(-vc2Out.x, -vc2Out.y)


# ---------------------------------------------------------------- checkpoints

## Moves the arms, and lets you through once you have stood there long enough.
func _work_checks(fltDelta: float) -> void:
	var nodPlayer: CityPlayer = nodNews.nodPlayer
	var bolCar: bool = nodPlayer.bolPlaying and (CityPlayer.is_car(nodPlayer.intMode) or nodPlayer.intMode == CityPlayer.Mode.MICROLIGHT)
	var fltHeld: float = nodPlayer.objKit.check_times() if nodPlayer.objKit != null else 1.0
	var vc3You: Vector3 = _you()
	var objNear: NewsClosure = null
	for objClosure: NewsClosure in dicStanding:
		if objClosure.intKind != NewsClosure.Kind.CHECK or dicStanding[objClosure][0] == null:
			continue
		var nodCheck: Node3D = dicStanding[objClosure][0]
		var vc3At: Vector3 = nodCheck.global_transform.affine_inverse() * vc3You
		var fltAway: float = Vector2(vc3At.x, vc3At.z).length()
		if nodPlayer.bolPlaying and fltAway < FLT_TELL and objTold != objClosure:
			objTold = objClosure
			if not (bolCar and fltHeld <= 0.0):
				nodPlayer.say("Police checkpoint: stop at the arm and wait" if bolCar else "Police checkpoint: you fit past at the kerb", 5.0)
		var intMine: int = 0 if vc3At.x * _keep() < 0.0 else 1
		for intArm: int in range(2):
			# It never comes down on you.
			var bolUnder: bool = nodPlayer.bolPlaying and intArm == intMine and absf(vc3At.z) < 4.0 and absf(vc3At.x) < objClosure.fltWide * 0.5
			objClosure.pckUp[intArm] = maxf(objClosure.pckUp[intArm] - fltDelta, 0.0)
			var nodArm: Node3D = nodCheck.get_node("Arm%d" % intArm)
			var fltTo: float = PI * 0.46 if objClosure.pckUp[intArm] > 0.0 or (bolUnder and nodArm.get_meta("up", 0.0) > 0.5) else 0.0
			var fltUp: float = move_toward(float(nodArm.get_meta("up", 0.0)), fltTo, FLT_ARM_PACE * fltDelta)
			nodArm.set_meta("up", fltUp)
			nodArm.rotation.z = fltUp * float(nodArm.get_meta("side"))
			(nodCheck.get_node("Solid%d/Shape" % intArm) as CollisionShape3D).disabled = fltUp > 0.5
		if bolCar and fltHeld <= 0.0 and absf(vc3At.z) < FLT_PASS and absf(vc3At.x) < objClosure.fltWide * 0.5:
			if objClosure.pckUp[intMine] <= 0.0 and vc3At.z * nodPlayer.velocity().dot(nodCheck.global_basis.z) <= 0.0:
				nodPlayer.say("Your pass is good: drive on", 3.0)
			objClosure.pckUp[intMine] = NewsClosure.FLT_ARM_UP
		elif bolCar and absf(vc3At.z) < FLT_STOP_NEAR and absf(vc3At.x) < objClosure.fltWide * 0.5 and nodPlayer.velocity().length() < FLT_STOPPED:
			objNear = objClosure
			fltWaited = fltWaited + fltDelta if objWaiting == objClosure else 0.0
			if fltWaited > nodNews.resSettings.fltCheckSeconds * fltHeld and objClosure.pckUp[intMine] <= 0.0:
				fltWaited = 0.0
				objClosure.pckUp[intMine] = NewsClosure.FLT_ARM_UP * 1.5
				nodPlayer.say("Papers in order. Drive on", 3.0)
	objWaiting = objNear


## Takes a lockdown's row away while you come up to it in a car with the lanyard on, and puts it back behind you.
func _work_rows() -> void:
	var nodPlayer: CityPlayer = nodNews.nodPlayer
	var bolOpens: bool = nodPlayer.bolPlaying and CityPlayer.is_car(nodPlayer.intMode) and nodPlayer.objKit != null and nodPlayer.objKit.objTrinkets.opens_lockdown()
	for objClosure: NewsClosure in dicStanding:
		if objClosure.intKind != NewsClosure.Kind.ROW or dicStanding[objClosure][0] == null:
			continue
		var nodRow: Node3D = dicStanding[objClosure][0]
		var vc3To: Vector3 = _you() - nodRow.global_position
		var fltAway: float = Vector2(vc3To.x, vc3To.z).length()
		var bolAway: bool = bool(nodRow.get_meta("away", false))
		var bolNow: bool = fltAway < (FLT_LIFT_KEEP if bolAway else FLT_LIFT) and (bolOpens or (bolAway and fltAway < FLT_CLEAR))
		if bolNow == bolAway:
			continue
		nodRow.set_meta("away", bolNow)
		(nodRow.get_node("Middle") as Node3D).visible = not bolNow
		(nodRow.get_node("Solid/Shape") as CollisionShape3D).disabled = bolNow
		if bolNow:
			nodPlayer.say("Your lanyard is good: the barriers are away", 4.0)


## 1 where traffic keeps right, -1 where it keeps left.
func _keep() -> float:
	return -1.0 if nodNews.objLayout.resSettings.bolDriveOnLeft else 1.0


# ---------------------------------------------------------------- making them

## One row across the road, its sign, and what makes it solid. Its -Z faces whoever comes.
func _make(objClosure: NewsClosure) -> Node3D:
	var nodOut: Node3D = Node3D.new()
	var fltHalf: float = objClosure.fltWide * 0.5
	if objClosure.intKind == NewsClosure.Kind.SHUT:
		_add_row(nodOut, -fltHalf, fltHalf, 0.0)
		_add_solid(nodOut, "Solid", -fltHalf, fltHalf)
		_add_board(nodOut, objClosure.strSign, 0.0)
		return nodOut
	# The pavement beside the road is shut too, but the gap at the kerb is not.
	var fltPavement: float = nodNews.objLayout.resSettings.fltPavementWidth if nodNews != null else 4.0
	for fltSide: float in [-1.0, 1.0]:
		var pckEnds: PackedFloat32Array = PackedFloat32Array([fltSide * (fltHalf + 0.1), fltSide * (fltHalf + fltPavement)])
		pckEnds.sort()
		_add_row(nodOut, pckEnds[0], pckEnds[1], CityStreets.Y_KERB)
		_add_solid(nodOut, "Pavement%d" % int(fltSide), pckEnds[0], pckEnds[1])
	var fltOut: float = maxf(fltHalf - NewsClosure.FLT_GAP, 0.8)
	if objClosure.intKind == NewsClosure.Kind.ROW:
		var nodMiddle: Node3D = Node3D.new()
		nodMiddle.name = "Middle"
		nodOut.add_child(nodMiddle)
		_add_row(nodMiddle, -fltOut, fltOut, 0.0)
		_add_solid(nodOut, "Solid", -fltOut, fltOut)
		_add_board(nodMiddle, objClosure.strSign, 0.0)
		if objClosure.bolFires:
			_add_fires(nodMiddle, fltOut)
		if _is_armoured(objClosure):
			_add_police(nodOut, TrafficModels.Kind.ARMOURED_CARRIER, fltHalf + fltPavement * 0.5)
		return nodOut
	for intArm: int in range(2):
		# Local x runs to the left of the closure's way.
		var fltSide: float = (-1.0 if intArm == 0 else 1.0) * (_keep() if nodNews != null else 1.0)
		_add_arm(nodOut, intArm, fltSide, fltOut)
		var pckEnds: PackedFloat32Array = PackedFloat32Array([fltSide * 0.3, fltSide * fltOut])
		pckEnds.sort()
		_add_solid(nodOut, "Solid%d" % intArm, pckEnds[0], pckEnds[1])
	_add_board(nodOut, objClosure.strSign, 0.9)
	_add_police(nodOut, TrafficModels.Kind.ARMOURED_TRUCK if _is_armoured(objClosure) else TrafficModels.Kind.POLICE, fltHalf + fltPavement * 0.5)
	return nodOut


## Barriers side by side from fltFrom to fltTo across the road, fltUp off the ground.
func _add_row(nodOut: Node3D, fltFrom: float, fltTo: float, fltUp: float) -> void:
	var mshOwn: Mesh = StreetThings.own_mesh(StreetKinds.BARRIER)
	var mmsRow: MultiMesh = MultiMesh.new()
	mmsRow.transform_format = MultiMesh.TRANSFORM_3D
	mmsRow.mesh = mshOwn if mshOwn != null else StreetModels.mesh_for(StreetKinds.BARRIER)
	var intCount: int = maxi(floori((fltTo - fltFrom - 0.6) / FLT_STEP), 1)
	mmsRow.instance_count = intCount
	for intI: int in range(intCount):
		mmsRow.set_instance_transform(intI, Transform3D(Basis(), Vector3((fltFrom + fltTo) * 0.5 + (float(intI) - float(intCount - 1) * 0.5) * FLT_STEP, fltUp, 0.0)))
	var nodRow: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodRow.multimesh = mmsRow
	if mshOwn == null:
		nodRow.material_override = StreetModels.material_for(StreetKinds.BARRIER)
	nodOut.add_child(nodRow)


func _add_solid(nodOut: Node3D, strName: String, fltFrom: float, fltTo: float) -> void:
	var nodBody: StaticBody3D = StaticBody3D.new()
	nodBody.name = strName
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.name = "Shape"
	var resBox: BoxShape3D = BoxShape3D.new()
	resBox.size = Vector3(fltTo - fltFrom, FLT_TALL, 0.6)
	nodShape.shape = resBox
	nodShape.position = Vector3((fltFrom + fltTo) * 0.5, FLT_TALL * 0.5, 0.0)
	nodBody.add_child(nodShape)
	nodOut.add_child(nodBody)


## A striped arm that turns up about its post in the middle of the road.
func _add_arm(nodOut: Node3D, intArm: int, fltSide: float, fltOut: float) -> void:
	var nodPost: MeshInstance3D = MeshInstance3D.new()
	nodPost.mesh = _box(Vector3(0.34, 1.2, 0.4), matBoard)
	nodPost.position = Vector3(fltSide * 0.35, 0.6, 0.0)
	nodOut.add_child(nodPost)
	var nodArm: Node3D = Node3D.new()
	nodArm.name = "Arm%d" % intArm
	nodArm.position = Vector3(fltSide * 0.35, FLT_ARM_HEIGHT, 0.0)
	nodArm.set_meta("side", fltSide)
	nodOut.add_child(nodArm)
	var intStripes: int = maxi(roundi((fltOut - 0.35) / 0.8), 2)
	var fltStripe: float = (fltOut - 0.35) / float(intStripes)
	for intI: int in range(intStripes):
		var nodStripe: MeshInstance3D = MeshInstance3D.new()
		nodStripe.mesh = _box(Vector3(fltStripe, 0.14, 0.08), arrArmMats[intI % 2])
		nodStripe.position = Vector3(fltSide * fltStripe * (float(intI) + 0.5), 0.0, 0.0)
		nodArm.add_child(nodStripe)


## A drum with a fire in it towards each side, in front of the row.
func _add_fires(nodOut: Node3D, fltOut: float) -> void:
	for fltSide: float in [-0.7, 0.7]:
		var nodDrum: MeshInstance3D = MeshInstance3D.new()
		nodDrum.mesh = _box(Vector3(0.6, 0.85, 0.6), arrArmMats[1])
		nodDrum.position = Vector3(fltSide * fltOut, 0.42, -1.6)
		nodOut.add_child(nodDrum)
		for intI: int in range(3):
			var nodFlame: MeshInstance3D = MeshInstance3D.new()
			var mshFlame: PrismMesh = PrismMesh.new()
			mshFlame.size = Vector3(0.5, 1.1 - 0.25 * float(intI), 0.12)
			mshFlame.material = matBoard
			nodFlame.mesh = mshFlame
			nodFlame.position = nodDrum.position + Vector3(0.0, 0.42 + mshFlame.size.y * 0.5, 0.0)
			nodFlame.rotation.y = PI * float(intI) / 3.0
			nodOut.add_child(nodFlame)


static func _box(vc3Size: Vector3, matFace: Material) -> BoxMesh:
	var mshOut: BoxMesh = BoxMesh.new()
	mshOut.size = vc3Size
	mshOut.material = matFace
	return mshOut


## The sign on its two legs, fltUp higher than usual (over the arms).
func _add_board(nodOut: Node3D, strSays: String, fltUp: float) -> void:
	var nodBoard: MeshInstance3D = MeshInstance3D.new()
	nodBoard.name = "Board"
	nodBoard.mesh = _box(VC3_BOARD, matBoard)
	nodBoard.position = Vector3(0.0, FLT_BOARD_UP + fltUp, 0.0)
	nodOut.add_child(nodBoard)
	for fltSide: float in [-1.0, 1.0]:
		var fltTall: float = FLT_BOARD_UP + fltUp + VC3_BOARD.y * 0.5
		var nodLeg: MeshInstance3D = MeshInstance3D.new()
		nodLeg.mesh = _box(Vector3(0.1, fltTall, 0.1), matBoard)
		# With arms it stands on the posts between them.
		nodLeg.position = Vector3(fltSide * (VC3_BOARD.x * 0.5 - 0.3 if fltUp <= 0.0 else 0.35), fltTall * 0.5, 0.1)
		nodOut.add_child(nodLeg)
		var nodText: Label3D = Label3D.new()
		nodText.text = strSays
		nodText.font_size = 128
		nodText.pixel_size = 0.0042
		nodText.outline_size = 12
		nodText.modulate = Color(0.02, 0.02, 0.02)
		nodText.outline_modulate = Color(0.02, 0.02, 0.02)
		nodText.double_sided = false
		nodText.position = Vector3(0.0, FLT_BOARD_UP + fltUp, fltSide * (VC3_BOARD.z * 0.5 + 0.02))
		nodText.rotation.y = 0.0 if fltSide > 0.0 else PI
		nodOut.add_child(nodText)


## Whether an armoured vehicle stands here: the same every time you come back.
static func _is_armoured(objClosure: NewsClosure) -> bool:
	if GameSettings.intVehicleEra == 0:
		return absi(int(objClosure.fltX) + int(objClosure.fltZ)) % 2 == 0
	return GameSettings.intVehicleEra - 1 == VehicleRecipe.Era.FUTURISTIC


## A police vehicle on the pavement behind the barrier, its lights flashing.
func _add_police(nodOut: Node3D, intKind: int, fltAside: float) -> void:
	if not dicPolice.has(intKind):
		dicPolice[intKind] = OwnModels.traffic(intKind, matCar, matPool)
	var mmsCar: MultiMesh = TrafficDraw.make_copies(dicPolice[intKind], 1)
	var vc3Size: Vector3 = TrafficModels.size_of(intKind)
	mmsCar.set_instance_transform(0, Transform3D())
	mmsCar.set_instance_custom_data(0, Color(1.0, 8.0, 1.0, 0.0)) # White paint, blue lights: see TrafficDraw._lamps.
	var nodCar: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodCar.name = "Police"
	nodCar.multimesh = mmsCar
	nodCar.position = Vector3(fltAside, CityStreets.Y_KERB, vc3Size.z * 0.5 + 1.2)
	nodOut.add_child(nodCar)
	var nodBody: StaticBody3D = StaticBody3D.new()
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	var resBox: BoxShape3D = BoxShape3D.new()
	resBox.size = vc3Size
	nodShape.shape = resBox
	nodShape.position = nodCar.position + Vector3(0.0, vc3Size.y * 0.5, 0.0)
	nodBody.add_child(nodShape)
	nodOut.add_child(nodBody)
