class_name WallGates
extends Node3D
## The doors in the giant walls' gates, and the guards at them and along the top (CityWallGates says where). The gates stand while
## you are near one; further off they count as open, for the traffic.
##
## The door is in two leaves, one for each way, that slide up into the wall. The guards belong to whoever lives there, and how you
## stand with them (CityFactions) decides: those who like you open as you come; the others when you have stopped and waited; where
## they dislike you it takes longer and costs a toll; and where they hate you it stays shut, so you need another gate, or the
## drains. With a delivery for the guards (Mission.Where.GUARDS) they always open. The numbers are in FactionSettings.
## Ordinary traffic only slows down for it (TrafficDriver), and you can slip through behind a car.
## A door never comes down on you.
##
## A guard of your own: the Models dock, id "people/wall_guard" (neon_shared/docs/OWN_MODELS.md).

const FLT_NEAR: float = 420.0
const FLT_KEEP: float = 520.0
const FLT_LOOK: float = 0.5
## The doors slide this fast, metres a second, and this far up; they reach this far under the road.
const FLT_PACE: float = 3.6
const FLT_UP: float = 8.4
const FLT_UNDER: float = 0.5
const FLT_LEAF: float = 7.9
const FLT_THICK: float = 0.7
## They open for friends from here on, metres; the others have to stop this near, slower than this, metres a second.
const FLT_FRIEND: float = 38.0
const FLT_STOP_NEAR: float = 10.0
const FLT_STOPPED: float = 1.5
## Once open for you it stays so this long, seconds.
const FLT_OPEN: float = 5.0
## You are told about it from here on; and with those who hate you the door is shut for everyone while you are this near, metres.
const FLT_TELL: float = 55.0
const FLT_SHUT: float = 45.0
## Higher than this over the road is not at the door, metres.
const FLT_LEVEL: float = 7.0
## Guards are drawn this near, metres; they turn to you from here on; the ones on the top walk up and down this far and this fast.
const FLT_SEEN: float = 200.0
const FLT_NOTICE: float = 14.0
const FLT_BEAT: float = 7.0
const FLT_WALK: float = 1.1
const STR_GUARD_ID: String = "people/wall_guard"

## How they take you.
enum Mood { FRIEND, NEUTRAL, POOR, ENEMY }


## A gate that stands.
class Standing:
	extends RefCounted
	var objGate: CityWallGates.Gate
	var nodRoot: Node3D
	var arrLeaves: Array[AnimatableBody3D] = []
	var arrSigns: Array[Label3D] = []
	var arrGuards: Array[Guard] = []
	## Seconds you have waited, and what you have been told (Mood), or -1.
	var fltWaited: float = 0.0
	var intTold: int = -1


class Guard:
	extends RefCounted
	var nodModel: Node3D
	var objPost: CityWallGates.Post
	var bolWalks: bool = false
	var fltTime: float = 0.0


var nodOrigin: CityOrigin
var nodStreamer: CityStreamer
var nodPlayer: CityPlayer
var nodDelivery: CityDelivery
var objFactions: CityFactions
var dicStanding: Dictionary[CityWallGates.Gate, Standing] = {}
var fltLook: float = 0.0
var arrMats: Array[StandardMaterial3D] = []


func setup(nodOriginIn: CityOrigin, nodStreamerIn: CityStreamer, nodPlayerIn: CityPlayer, nodDeliveryIn: CityDelivery) -> void:
	nodOrigin = nodOriginIn
	nodStreamer = nodStreamerIn
	nodPlayer = nodPlayerIn
	nodDelivery = nodDeliveryIn
	objFactions = nodDelivery.objFactions
	nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: _put_in_place())
	if not nodStreamer.objLayout.objWalls.walled():
		set_process(false)
		return
	# Steel, and the stripes at its foot: a light one and a dark one.
	for colFace: Color in [Color(0.24, 0.26, 0.29), Color(0.95, 0.72, 0.1), Color(0.05, 0.05, 0.05)]:
		var matFace: StandardMaterial3D = StandardMaterial3D.new()
		matFace.albedo_color = colFace
		matFace.roughness = 0.6
		matFace.emission_enabled = true
		matFace.emission = colFace
		matFace.emission_energy_multiplier = 0.12
		arrMats.append(WebLooks.solid(matFace))
	# One of each, out of sight, so that their materials are ready from the start.
	var nodSample: Node3D = Node3D.new()
	nodSample.name = "Sample"
	nodSample.visible = false
	nodSample.process_mode = Node.PROCESS_MODE_DISABLED
	nodSample.add_child(_make_leaf(FLT_UP))
	nodSample.add_child(make_guard(CityFactions.Faction.HUMAN))
	nodSample.add_child(_make_sign("OPEN"))
	add_child(nodSample)


func _process(fltDelta: float) -> void:
	fltLook -= fltDelta
	if fltLook <= 0.0:
		fltLook = FLT_LOOK
		_find()
	for objGate: CityWallGates.Gate in dicStanding:
		_work_door(dicStanding[objGate], fltDelta)
		_work_guards(dicStanding[objGate], fltDelta)


func _exit_tree() -> void:
	for objGate: CityWallGates.Gate in dicStanding:
		_leave_open(objGate)


# ---------------------------------------------------------------- which ones stand

func _find() -> void:
	var dicHere: Dictionary[CityWallGates.Gate, bool] = {}
	for vc2iCell: Vector2i in nodStreamer.dicChunks:
		for objGate: CityWallGates.Gate in nodStreamer.dicChunks[vc2iCell].objData.arrWallGates:
			var fltAway: float = _away(objGate)
			if fltAway < (FLT_KEEP if dicStanding.has(objGate) else FLT_NEAR):
				dicHere[objGate] = true
	for objGate: CityWallGates.Gate in dicStanding.keys():
		if not dicHere.has(objGate):
			dicStanding[objGate].nodRoot.queue_free()
			dicStanding.erase(objGate)
			_leave_open(objGate)
	for objGate: CityWallGates.Gate in dicHere:
		if not dicStanding.has(objGate):
			dicStanding[objGate] = _make(objGate)
			_put_in_place()


static func _leave_open(objGate: CityWallGates.Gate) -> void:
	for intLeaf: int in range(2):
		objGate.pckOpen[intLeaf] = 1.0
		objGate.pckShut[intLeaf] = 0
		objGate.pckUp[intLeaf] = 0.0


func _away(objGate: CityWallGates.Gate) -> float:
	var vc3You: Vector3 = nodPlayer.where()
	return Vector2(nodOrigin.world_x(vc3You.x) - objGate.world_x(objGate.vc2Mid), nodOrigin.world_z(vc3You.z) - objGate.world_z(objGate.vc2Mid)).length()


## Each stands with its middle at the door, X the way through (the gate's vc2N) and Z back along the wall.
func _put_in_place() -> void:
	for objGate: CityWallGates.Gate in dicStanding:
		dicStanding[objGate].nodRoot.position = Vector3(nodOrigin.scene_x(objGate.world_x(objGate.door())), 0.0, nodOrigin.scene_z(objGate.world_z(objGate.door())))


# ---------------------------------------------------------------- the doors

func mood(intFaction: int) -> int:
	var intStanding: int = objFactions.arrStanding[intFaction]
	if intStanding >= objFactions.resSettings.intLiked or _is_expected(intFaction):
		return Mood.FRIEND
	if intStanding <= -objFactions.resSettings.intTrusted:
		return Mood.ENEMY
	return Mood.POOR if intStanding <= -objFactions.resSettings.intLiked else Mood.NEUTRAL


## Whether you are bringing these guards something.
static func _is_expected(intFaction: int) -> bool:
	for nodRunner: MissionRunner in MissionRunner.arrRunning:
		if nodRunner.objPlan != null and nodRunner.objPlan.intWhere == Mission.Where.GUARDS and nodRunner.objPlan.intAsker == intFaction:
			return true
	return false


func _work_door(objHere: Standing, fltDelta: float) -> void:
	var objGate: CityWallGates.Gate = objHere.objGate
	var vc3At: Vector3 = objHere.nodRoot.global_transform.affine_inverse() * nodPlayer.where()
	var fltRoad: float = float(objHere.nodRoot.get_meta("road"))
	var bolLevel: bool = nodPlayer.bolPlaying and not nodPlayer.bolWaiting and vc3At.y > fltRoad - 2.0 and vc3At.y < fltRoad + FLT_LEVEL
	var bolLane: bool = bolLevel and absf(vc3At.z) < CityHighways.FLT_GATE_HALF
	var intMine: int = 0 if vc3At.z * _keep() > 0.0 else 1
	var intMood: int = mood(objGate.intGroup)
	var bolShut: bool = intMood == Mood.ENEMY and bolLevel and Vector2(vc3At.x, vc3At.z).length() < FLT_SHUT
	if bolLevel and Vector2(vc3At.x, vc3At.z).length() < FLT_TELL and absf(vc3At.z) < 26.0:
		_tell(objHere, intMood)
	if bolLane:
		_ask(objHere, intMood, intMine, vc3At, fltDelta)
	else:
		objHere.fltWaited = 0.0
	for intLeaf: int in range(2):
		var bolUnder: bool = bolLane and absf(vc3At.x) < 4.0 and objGate.pckOpen[intLeaf] > 0.3
		objGate.pckShut[intLeaf] = 1 if bolShut and not bolUnder else 0
		objGate.pckUp[intLeaf] = maxf(objGate.pckUp[intLeaf] - fltDelta, 0.0)
		var bolOpen: bool = bolUnder or (objGate.pckUp[intLeaf] > 0.0 and not bolShut)
		var fltWas: float = objGate.pckOpen[intLeaf]
		objGate.pckOpen[intLeaf] = move_toward(fltWas, 1.0 if bolOpen else 0.0, FLT_PACE / FLT_UP * fltDelta)
		if objGate.pckOpen[intLeaf] != fltWas:
			objHere.arrLeaves[intLeaf].position.y = float(objHere.nodRoot.get_meta("road")) + FLT_UP * smoothstep(0.0, 1.0, objGate.pckOpen[intLeaf])
	# What it says over the way in, to those who come from that side.
	for intLeaf: int in range(2):
		var strSays: String = "SHUT" if bolShut else ("OPEN" if objGate.pckOpen[intLeaf] > 0.7 else ("STOP AND WAIT" if intMood == Mood.NEUTRAL else ("STOP: TOLL %d" % objFactions.resSettings.intGateToll if intMood == Mood.POOR else ("KEEP OUT" if intMood == Mood.ENEMY else "DRIVE UP"))))
		var strAll: String = "%s\n%s" % [str(objHere.nodRoot.get_meta("title")), strSays]
		if objHere.arrSigns[intLeaf].text != strAll:
			objHere.arrSigns[intLeaf].text = strAll


## Right of the way (1) or left of it (-1).
func _keep() -> float:
	return -1.0 if nodStreamer.objLayout.resSettings.bolDriveOnLeft else 1.0


func _tell(objHere: Standing, intMood: int) -> void:
	if objHere.intTold == intMood:
		return
	objHere.intTold = intMood
	var strWho: String = CityFactions.STR_NAMES[objHere.objGate.intGroup]
	match intMood:
		Mood.FRIEND:
			nodPlayer.say("%s: they know you, drive on through" % objHere.objGate.title(), 4.0)
		Mood.NEUTRAL:
			nodPlayer.say("%s: stop at the door and wait" % objHere.objGate.title(), 5.0)
		Mood.POOR:
			nodPlayer.say("%s: the %s don't like you. Stop at the door: it takes a while, and %d credits" % [objHere.objGate.title(), strWho, objFactions.resSettings.intGateToll], 6.0)
		Mood.ENEMY:
			nodPlayer.say("%s: the %s hate you, and it stays shut. Try another gate, or the drains" % [objHere.objGate.title(), strWho], 7.0)


## You are in front of the door, or going through it.
func _ask(objHere: Standing, intMood: int, intMine: int, vc3At: Vector3, fltDelta: float) -> void:
	var objGate: CityWallGates.Gate = objHere.objGate
	if intMood == Mood.FRIEND:
		if absf(vc3At.x) < FLT_FRIEND and vc3At.x * _speed_in(objHere) <= 0.5:
			objGate.pckUp[intMine] = maxf(objGate.pckUp[intMine], 2.0)
		return
	if intMood == Mood.ENEMY or absf(vc3At.x) > FLT_STOP_NEAR or objGate.pckUp[intMine] > 0.0 or nodPlayer.velocity().length() > FLT_STOPPED:
		return
	var bolToll: bool = intMood == Mood.POOR
	objHere.fltWaited += fltDelta
	if objHere.fltWaited < (objFactions.resSettings.fltGateLong if bolToll else objFactions.resSettings.fltGateWait):
		return
	objHere.fltWaited = 0.0
	if bolToll and not nodDelivery.spend(objFactions.resSettings.intGateToll):
		nodPlayer.say("No credits, no gate: it costs you %d here" % objFactions.resSettings.intGateToll, 5.0)
		return
	objGate.pckUp[intMine] = FLT_OPEN
	nodPlayer.say("Go on through  -%d credits" % objFactions.resSettings.intGateToll if bolToll else "Go on through", 3.0)


## How fast you go the way through, metres a second.
func _speed_in(objHere: Standing) -> float:
	return nodPlayer.velocity().dot(objHere.nodRoot.global_basis.x)


# ---------------------------------------------------------------- the guards

func _work_guards(objHere: Standing, fltDelta: float) -> void:
	var vc3You: Vector3 = nodPlayer.where()
	for objGuard: Guard in objHere.arrGuards:
		var vc3To: Vector3 = vc3You - objGuard.nodModel.global_position
		if vc3To.length_squared() > FLT_SEEN * FLT_SEEN:
			continue
		var fltLimb: float = 0.0
		var vc2Face: Vector2 = objGuard.objPost.vc2Look
		if nodPlayer.bolPlaying and vc3To.length() < FLT_NOTICE:
			vc2Face = Vector2(vc3To.x, vc3To.z)
		elif objGuard.bolWalks:
			# To and fro along the wall, looking out for a while at each end.
			objGuard.fltTime += fltDelta
			var vc2Along: Vector2 = CityHighways.right_of(objGuard.objPost.vc2Look)
			var fltTurn: float = FLT_BEAT / FLT_WALK
			var fltPhase: float = fposmod(objGuard.fltTime, (fltTurn + 6.0) * 2.0)
			var bolBack: bool = fltPhase > fltTurn + 6.0
			var fltPart: float = fltPhase - (fltTurn + 6.0 if bolBack else 0.0)
			var fltAlong: float = minf(fltPart / fltTurn, 1.0) - 0.5
			if fltPart < fltTurn:
				vc2Face = vc2Along * (-1.0 if bolBack else 1.0)
				fltLimb = sin(objGuard.fltTime * 5.5) * 0.45
			var vc2At: Vector2 = objGuard.objPost.vc2At - objHere.objGate.door() + vc2Along * (FLT_BEAT * fltAlong * (-1.0 if bolBack else 1.0))
			objGuard.nodModel.position = objHere.nodRoot.global_basis.inverse() * Vector3(vc2At.x, objGuard.objPost.fltY, vc2At.y)
		objGuard.nodModel.global_rotation.y = lerp_angle(objGuard.nodModel.global_rotation.y, atan2(-vc2Face.x, -vc2Face.y), minf(fltDelta * 4.0, 1.0))
		for strLimb: String in ["LegL", "LegR", "ArmL"]:
			var nodLimb: Node3D = objGuard.nodModel.find_child(strLimb, true, false) as Node3D
			if nodLimb != null:
				nodLimb.rotation.x = fltLimb * (1.0 if strLimb == "LegL" else -1.0)


# ---------------------------------------------------------------- making them

func _make(objGate: CityWallGates.Gate) -> Standing:
	var objOut: Standing = Standing.new()
	objOut.objGate = objGate
	var nodRoot: Node3D = Node3D.new()
	objOut.nodRoot = nodRoot
	nodRoot.basis = Basis(Vector3(objGate.vc2N.x, 0.0, objGate.vc2N.y), Vector3.UP, Vector3(-objGate.vc2T.x, 0.0, -objGate.vc2T.y))
	# The lowest of the road under the door, and the passage's roof as CityWallMesh.gate_top has it.
	var fltRoad: float = INF
	for fltAlong: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		fltRoad = minf(fltRoad, _ground(objGate, objGate.inside(fltAlong, objGate.objRoute.fltHalf - CityWallGates.FLT_DOOR_IN)))
	var fltRoof: float = -INF
	for intK: int in range(-2, 3):
		fltRoof = maxf(fltRoof, _ground(objGate, objGate.inside(0.0, objGate.objRoute.fltHalf * 0.55 * float(intK))) + CityWallMesh.FLT_GATE_HEIGHT)
	nodRoot.set_meta("road", fltRoad)
	nodRoot.set_meta("title", objGate.title().to_upper())
	add_child(nodRoot)
	for intLeaf: int in range(2):
		var nodLeaf: AnimatableBody3D = _make_leaf(fltRoof - fltRoad + 0.6)
		nodLeaf.name = "Leaf%d" % intLeaf
		objGate.pckOpen[intLeaf] = 0.0
		nodLeaf.position = Vector3(0.0, fltRoad, _keep() * (1.0 if intLeaf == 0 else -1.0) * (FLT_LEAF * 0.5 + 0.03))
		nodRoot.add_child(nodLeaf)
		objOut.arrLeaves.append(nodLeaf)
		# Leaf 0 is for those who go along X, so they see the back of the wall (-X) first.
		var nodSign: Label3D = _make_sign("")
		var fltFace: float = -objGate.objRoute.fltHalf * 2.0 + CityWallGates.FLT_DOOR_IN - 4.25 if intLeaf == 0 else CityWallGates.FLT_DOOR_IN + 4.25
		nodSign.position = Vector3(fltFace, fltRoof + 5.4, 0.0)
		nodSign.rotation.y = -PI * 0.5 if intLeaf == 0 else PI * 0.5
		nodRoot.add_child(nodSign)
		objOut.arrSigns.append(nodSign)
	var nodWay: Label3D = _make_sign("WAY UP")
	nodWay.pixel_size = 0.005
	nodWay.position = Vector3(CityWallGates.FLT_DOOR_IN - objGate.objRoute.fltHalf, _ground(objGate, objGate.vc2Mid) + CityWallGates.FLT_DOORWAY_HIGH + 1.5, -objGate.fltClimb * (CityHighways.FLT_GATE_HALF - 0.12))
	nodWay.rotation.y = 0.0 if objGate.fltClimb > 0.0 else PI
	nodRoot.add_child(nodWay)
	var arrPosts: Array[CityWallGates.Post] = CityWallGates.door_posts(objGate) + CityWallGates.top_posts(nodStreamer.objLayout.objWalls, objGate)
	for intI: int in range(arrPosts.size()):
		var objGuard: Guard = Guard.new()
		objGuard.objPost = arrPosts[intI]
		objGuard.bolWalks = arrPosts[intI].bolTop and intI % 2 == 1
		objGuard.fltTime = float(intI) * 5.3
		objGuard.nodModel = make_guard(objGate.intGroup)
		nodRoot.add_child(objGuard.nodModel)
		var vc2At: Vector2 = objGuard.objPost.vc2At - objGate.door()
		objGuard.nodModel.position = nodRoot.basis.inverse() * Vector3(vc2At.x, objGuard.objPost.fltY, vc2At.y)
		objGuard.nodModel.global_rotation.y = atan2(-objGuard.objPost.vc2Look.x, -objGuard.objPost.vc2Look.y)
		if not objGuard.bolWalks:
			_make_solid(objGuard.nodModel)
		objOut.arrGuards.append(objGuard)
	return objOut


static func _ground(objGate: CityWallGates.Gate, vc2At: Vector2) -> float:
	return CityGen.ground_height(objGate.world_x(vc2At), objGate.world_z(vc2At))


## One leaf, from FLT_UNDER below its own middle's foot to fltHigh over it: steel with ribs, and stripes along its foot.
func _make_leaf(fltHigh: float) -> AnimatableBody3D:
	var nodOut: AnimatableBody3D = AnimatableBody3D.new()
	nodOut.sync_to_physics = false
	var arrTools: Array[SurfaceTool] = []
	for intI: int in range(3):
		arrTools.append(SurfaceTool.new())
	_add_box(arrTools[0], Vector3(0.0, (fltHigh - FLT_UNDER) * 0.5, 0.0), Vector3(FLT_THICK, fltHigh + FLT_UNDER, FLT_LEAF))
	for intI: int in range(4):
		_add_box(arrTools[0], Vector3(0.0, fltHigh * 0.5 + 0.6, (float(intI) - 1.5) * FLT_LEAF * 0.29), Vector3(FLT_THICK + 0.36, fltHigh - 1.3, 0.5))
	for intI: int in range(2):
		_add_box(arrTools[0], Vector3(0.0, fltHigh * (0.42 + 0.34 * float(intI)), 0.0), Vector3(FLT_THICK + 0.24, 0.4, FLT_LEAF))
	for intI: int in range(10):
		_add_box(arrTools[1 + intI % 2], Vector3(0.0, 0.72, (float(intI) - 4.5) * FLT_LEAF * 0.1), Vector3(FLT_THICK + 0.1, 0.8, FLT_LEAF * 0.1))
	var mshOut: ArrayMesh = ArrayMesh.new()
	for intI: int in range(3):
		arrTools[intI].commit(mshOut)
		mshOut.surface_set_material(intI, arrMats[intI])
	var nodMesh: MeshInstance3D = MeshInstance3D.new()
	nodMesh.mesh = mshOut
	nodOut.add_child(nodMesh)
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	var resBox: BoxShape3D = BoxShape3D.new()
	resBox.size = Vector3(FLT_THICK, fltHigh + FLT_UNDER, FLT_LEAF)
	nodShape.shape = resBox
	nodShape.position.y = (fltHigh - FLT_UNDER) * 0.5
	nodOut.add_child(nodShape)
	return nodOut


static func _add_box(stlTo: SurfaceTool, vc3At: Vector3, vc3Size: Vector3) -> void:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	stlTo.append_from(mshBox, 0, Transform3D(Basis(), vc3At))


static func _make_sign(strSays: String) -> Label3D:
	var nodOut: Label3D = Label3D.new()
	nodOut.text = strSays
	nodOut.font_size = 128
	nodOut.pixel_size = 0.0105
	nodOut.outline_size = 24
	nodOut.modulate = Color(1.0, 0.86, 0.6)
	nodOut.outline_modulate = Color(0.05, 0.04, 0.03)
	nodOut.double_sided = false
	nodOut.visibility_range_end = 260.0
	return nodOut


## A guard in their faction's cloth, with a helmet and a halberd. Looks along -Z, feet at 0.
static func make_guard(intFaction: int) -> Node3D:
	var nodOwn: Node3D = ModelOverride.instantiate_override(STR_GUARD_ID)
	if nodOwn != null:
		var nodHolder: Node3D = Node3D.new()
		nodHolder.add_child(nodOwn)
		SharedSheet.swap_all(nodHolder)
		return nodHolder
	var nodOut: Node3D = PlayerModels.person()
	nodOut.name = "Guard"
	for strGone: String in ["Cap", "Delivery"]:
		var nodGone: Node = nodOut.get_node(strGone)
		nodOut.remove_child(nodGone)
		nodGone.free()
	(nodOut.get_node("Body") as MeshInstance3D).material_override = TrinketLooks.cloth(intFaction)
	var colSteel: Color = Color(0.42, 0.45, 0.5)
	PlayerModels._box(nodOut, "Helmet", Vector3(0.0, 1.74, 0.01), Vector3(0.3, 0.16, 0.34), colSteel)
	PlayerModels._box(nodOut, "Neckguard", Vector3(0.0, 1.6, 0.14), Vector3(0.3, 0.2, 0.05), colSteel)
	PlayerModels._box(nodOut, "Crest", Vector3(0.0, 1.87, 0.02), Vector3(0.05, 0.14, 0.34), TrinketLooks.ARR_THREAD[intFaction])
	for fltSide: float in [-1.0, 1.0]:
		PlayerModels._box(nodOut, "Shoulder", Vector3(fltSide * 0.3, 1.47, 0.0), Vector3(0.2, 0.1, 0.26), colSteel)
	# The halberd, held upright at the right, its edge glowing in their colour.
	PlayerModels._box(nodOut, "Pole", Vector3(0.42, 1.2, -0.22), Vector3(0.05, 2.4, 0.05), Color(0.2, 0.13, 0.08))
	PlayerModels._box(nodOut, "Blade", Vector3(0.42, 2.12, -0.36), Vector3(0.03, 0.42, 0.24), colSteel)
	PlayerModels._box(nodOut, "Edge", Vector3(0.42, 2.12, -0.49), Vector3(0.035, 0.46, 0.03), TrinketLooks.ARR_THREAD[intFaction], 2.5)
	PlayerModels._box(nodOut, "Point", Vector3(0.42, 2.52, -0.22), Vector3(0.035, 0.3, 0.035), colSteel)
	(nodOut.get_node("ArmR") as Node3D).rotation.x = 0.55
	for nodPart: Node in nodOut.find_children("*", "GeometryInstance3D", true, false):
		(nodPart as GeometryInstance3D).visibility_range_end = FLT_SEEN
	return nodOut


static func _make_solid(nodGuard: Node3D) -> void:
	var nodBody: StaticBody3D = StaticBody3D.new()
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	var resRound: CylinderShape3D = CylinderShape3D.new()
	resRound.radius = 0.3
	resRound.height = 1.9
	nodShape.shape = resRound
	nodShape.position.y = 0.95
	nodBody.add_child(nodShape)
	nodGuard.add_child(nodBody)
