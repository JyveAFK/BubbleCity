class_name StreetThings
extends Node3D
## Draws what stands on the streets and walls close to the camera (CityCellData.dicStreet, filled by
## CityClutter), and lets vehicles knock the loose things over. There is one MultiMesh a kind for the whole
## neighbourhood rather than one a district, so a kind is one draw call however much of it is about, and
## each is drawn just as far as it needs to be (StreetKinds).
##
## The MultiMeshes are filled again a few kinds a frame whenever the camera has moved on a little. Positions
## in them are from this node, which stays at the scene's origin.
##
## A thing that is hit leaves its district's list, tumbles as a body of its own, and goes back into the
## list where it comes to rest. It is put right again when its district is next made.

## A vehicle going at vc3Speed has sent something flying (GameJuice).
signal knocked_over(vc3At: Vector3, vc3Speed: Vector3)
## The same thing, or a parked car crushed, has been wrecked (MissionRunner.is_wrecking), and what it costs (WreckSettings). Only the
## first time: what lies about bent is worth nothing.
signal wrecked(vc3At: Vector3, vc3Speed: Vector3, intPrice: int, bolCar: bool)

## The squares things are kept in, metres.
const FLT_SQUARE: float = 40.0
## The camera moves this far before what is near it is looked up again, metres, and how many kinds a frame
## are then filled.
const FLT_MOVE: float = 12.0
const INT_KINDS_A_FRAME: int = 6
## A square is drawn if its middle is this much further off than its things are, metres.
const FLT_MARGIN: float = 24.0
## Half the width and length that each vehicle knocks things over with, by CityPlayer.Mode, metres.
const ARR_BUMPERS: Array[Vector2] = [Vector2.ZERO, Vector2(0.35, 0.95), Vector2(0.45, 1.2), Vector2(1.0, 2.25), Vector2(0.6, 1.6), Vector2(0.9, 1.5),
	Vector2(1.0, 2.35), Vector2(1.05, 2.3), Vector2(1.1, 2.8), Vector2(1.05, 2.55)]
const FLT_THING: float = 0.25
## Only things up to this high over the vehicle's wheels, and this far under them, are hit, metres.
const FLT_HIGH: float = 1.2
## Half the length of the longest thing that can be wrecked, and how far out from its sides a vehicle wrecks things, metres: before its
## wheels, or the ball it rolls on, get to them.
const FLT_CAR: float = 2.8
const FLT_WRECK_SIDE: float = 0.15
## Wrecking things, there is always room for so many more to tumble.
const INT_ROOM: int = 6
## The longest something tumbles before it lies where it is, seconds.
const FLT_TUMBLE: float = 7.0
## A crushed car is this share of its height, a little wider and darker; anything else that is wrecked is squashed a little. Whatever is
## squashed to less than the last of these has been wrecked before.
const VC3_CRUSHED: Vector3 = Vector3(1.08, 0.38, 1.03)
const FLT_BURNT: float = 0.35
const FLT_BENT: float = 0.85
const FLT_WAS_BENT: float = 0.93
## A solid thing that is wrecked weighs this much for each cubic metre of it, kilograms, but no more than the second.
const FLT_DENSE: float = 160.0
const FLT_HEAVIEST: float = 300.0


## Something that has been hit and has not come to rest.
class Tumbling:
	extends RefCounted
	var strKind: String
	var colOwn: Color
	var nodBody: RigidBody3D
	var fltAge: float = 0.0
	var bolBent: bool = false


var resSettings: StreetSettings
var nodCamera: Camera3D
var nodOrigin: CityOrigin
var nodStreamer: CityStreamer
var nodPlayer: CityPlayer
var arrKinds: Array[String] = []
var dicNodes: Dictionary[String, MultiMeshInstance3D] = {}
## Kinds that have no mesh yet, kinds that are still to be filled this time round, and what was near when it
## began: [square's buffers by kind, shift to the scene, its middle].
var arrToMake: Array[String] = []
var arrToFill: Array[String] = []
var arrSquares: Array[Array] = []
var vc3Last: Vector3 = Vector3.INF
var bolChanged: bool = true
var arrTumbling: Array[Tumbling] = []


static func square_of(fltX: float, fltZ: float) -> Vector2i:
	return Vector2i(floori(fltX / FLT_SQUARE), floori(fltZ / FLT_SQUARE))


func setup(resNewSettings: StreetSettings, nodNewCamera: Camera3D, nodNewOrigin: CityOrigin, nodNewStreamer: CityStreamer, nodNewPlayer: CityPlayer) -> void:
	resSettings = resNewSettings
	nodCamera = nodNewCamera
	nodOrigin = nodNewOrigin
	nodStreamer = nodNewStreamer
	nodPlayer = nodNewPlayer
	CityChunk.make_materials()
	for strKind: String in StreetKinds.DIC_KINDS:
		var mmsKind: MultiMesh = MultiMesh.new()
		mmsKind.transform_format = MultiMesh.TRANSFORM_3D
		mmsKind.use_colors = true
		var nodKind: MultiMeshInstance3D = MultiMeshInstance3D.new()
		nodKind.name = strKind
		nodKind.multimesh = mmsKind
		nodKind.visible = false
		nodKind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if StreetKinds.has_shadow(strKind) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(nodKind)
		dicNodes[strKind] = nodKind
		arrKinds.append(strKind)
	arrToMake = arrKinds.duplicate()
	nodOrigin.origin_shifted.connect(_on_origin_shifted)
	nodStreamer.chunk_added.connect(func(_vc2iCell: Vector2i) -> void: bolChanged = true)


## Makes the meshes that are not there yet: yours (OwnModels), or else the placeholders. One a frame does it
## behind the loading cover; CityWarmup calls it to have all their materials.
func make_ready() -> void:
	while not arrToMake.is_empty():
		_make_next()


func _make_next() -> void:
	var strKind: String = arrToMake.pop_back()
	var nodKind: MultiMeshInstance3D = dicNodes[strKind]
	var mshOwn: Mesh = own_mesh(strKind)
	nodKind.multimesh.mesh = mshOwn if mshOwn != null else StreetModels.mesh_for(strKind)
	if mshOwn == null:
		nodKind.material_override = StreetModels.material_for(strKind)
	bolChanged = true


## Your model for a kind, or null. A parked car without one of its own looks like your car of that kind in the traffic.
static func own_mesh(strKind: String) -> Mesh:
	var mshOwn: Mesh = OwnModels.mesh(StreetKinds.model_id(strKind), null, StreetKinds.PARKED.values().has(strKind))
	if mshOwn == null:
		for intKind: int in StreetKinds.PARKED:
			if StreetKinds.PARKED[intKind] == strKind:
				mshOwn = OwnModels.mesh(OwnModels.traffic_id(intKind), null, true)
	return mshOwn


# ---------------------------------------------------------------- drawing

func _process(_fltDelta: float) -> void:
	if nodCamera == null:
		return
	if not arrToMake.is_empty():
		_make_next()
	if arrToFill.is_empty() and (bolChanged or nodCamera.global_position.distance_squared_to(vc3Last) > FLT_MOVE * FLT_MOVE):
		_look_round()
	for intI: int in range(mini(INT_KINDS_A_FRAME, arrToFill.size())):
		_fill(arrToFill.pop_back())


## How far off a kind is drawn, as the settings have it.
func _reach(strKind: String) -> float:
	return StreetKinds.reach(strKind) * resSettings.fltReach * CityChunk.fltRangeShare


## Finds the squares near the camera, and starts filling the kinds from them.
func _look_round() -> void:
	bolChanged = false
	MarkTiles.set_reach(_reach(StreetKinds.STAIN))
	vc3Last = nodCamera.global_position
	arrSquares.clear()
	for vc2iCell: Vector2i in nodStreamer.dicChunks:
		var objData: CityCellData = nodStreamer.dicChunks[vc2iCell].objData
		if objData.dicStreet.is_empty():
			continue
		# Only the desert has things that are seen from further off.
		var fltFar: float = (StreetKinds.FLT_DESERT if objData.intTerrain == CityTerrainType.Type.DESERT else StreetKinds.FLT_FAR) * resSettings.fltReach * CityChunk.fltRangeShare + FLT_MARGIN
		var intReach: int = ceili(fltFar / FLT_SQUARE)
		var vc3Cell: Vector3 = _cell_at(vc2iCell)
		var vc2iMid: Vector2i = square_of(vc3Last.x - vc3Cell.x, vc3Last.z - vc3Cell.z)
		# A district reaches a little past its own 400 m.
		if vc2iMid.x < -intReach - 10 or vc2iMid.y < -intReach - 10 or vc2iMid.x > intReach + 20 or vc2iMid.y > intReach + 20:
			continue
		for intX: int in range(vc2iMid.x - intReach, vc2iMid.x + intReach + 1):
			for intY: int in range(vc2iMid.y - intReach, vc2iMid.y + intReach + 1):
				var dicSquare: Dictionary = objData.dicStreet.get(Vector2i(intX, intY), {})
				if dicSquare.is_empty():
					continue
				var pckFirst: PackedFloat32Array = dicSquare.values()[0]
				var vc3Mid: Vector3 = vc3Cell + Vector3((float(intX) + 0.5) * FLT_SQUARE, pckFirst[7] if pckFirst.size() > 7 else 0.0, (float(intY) + 0.5) * FLT_SQUARE)
				if vc3Mid.distance_squared_to(vc3Last) < fltFar * fltFar:
					arrSquares.append([dicSquare, vc3Cell, vc3Mid])
	arrToFill = arrKinds.duplicate()


## A cell's corner in the scene.
func _cell_at(vc2iCell: Vector2i) -> Vector3:
	return Vector3(nodOrigin.scene_x(float(vc2iCell.x) * CityGen.cell_size()), 0.0, nodOrigin.scene_z(float(vc2iCell.y) * CityGen.cell_size()))


func _fill(strKind: String) -> void:
	var fltFar: float = _reach(strKind) + FLT_MARGIN
	var pckAll: PackedFloat32Array = PackedFloat32Array()
	for arrSquare: Array in arrSquares:
		var dicSquare: Dictionary = arrSquare[0]
		if not dicSquare.has(strKind) or (arrSquare[2] as Vector3).distance_squared_to(vc3Last) > fltFar * fltFar:
			continue
		var vc3Cell: Vector3 = arrSquare[1]
		var intFrom: int = pckAll.size()
		pckAll.append_array(dicSquare[strKind])
		for intI: int in range(intFrom, pckAll.size(), CityInstances.INT_FLOATS):
			pckAll[intI + 3] += vc3Cell.x
			pckAll[intI + 11] += vc3Cell.z
	var nodKind: MultiMeshInstance3D = dicNodes[strKind]
	@warning_ignore("integer_division")
	var intCount: int = pckAll.size() / CityInstances.INT_FLOATS
	nodKind.visible = intCount > 0
	if intCount == 0:
		return
	if nodKind.multimesh.instance_count != intCount:
		nodKind.multimesh.instance_count = intCount
	nodKind.multimesh.buffer = pckAll


## Everything is filled again at once: it all jumps together.
func _on_origin_shifted(vc3Offset: Vector3) -> void:
	for objThing: Tumbling in arrTumbling:
		objThing.nodBody.global_position -= vc3Offset
		objThing.nodBody.reset_physics_interpolation()
	_look_round()
	while not arrToFill.is_empty():
		_fill(arrToFill.pop_back())


## How many things are drawn now, of how many kinds, for the tests.
func counts() -> Vector2i:
	var vc2iOut: Vector2i = Vector2i.ZERO
	for strKind: String in arrKinds:
		if dicNodes[strKind].visible:
			vc2iOut += Vector2i(dicNodes[strKind].multimesh.instance_count, 1)
	return vc2iOut


# ---------------------------------------------------------------- knocking things over

func _physics_process(fltDelta: float) -> void:
	if nodPlayer == null:
		return
	for intI: int in range(arrTumbling.size() - 1, -1, -1):
		var objThing: Tumbling = arrTumbling[intI]
		objThing.fltAge += fltDelta
		if objThing.nodBody.sleeping or objThing.fltAge > FLT_TUMBLE:
			_lay_down(objThing)
			arrTumbling.remove_at(intI)
	if resSettings.bolKnock and nodPlayer.is_driving() and nodPlayer.velocity().length() > resSettings.fltKnockSpeed:
		_bump(nodPlayer.body().global_transform.orthonormalized(), PlayerVehicles.half(nodPlayer.intMode) if PlayerVehicles.has(nodPlayer.intMode) else ARR_BUMPERS[nodPlayer.intMode], nodPlayer.velocity(), fltDelta)


## Knocks over the loose things that a vehicle at trnAt has reached.
func _bump(trnAt: Transform3D, vc2Half: Vector2, vc3Speed: Vector3, fltDelta: float) -> void:
	var trnTo: Transform3D = trnAt.affine_inverse()
	var fltLong: float = vc2Half.y + FLT_THING + vc3Speed.length() * fltDelta
	var bolWreck: bool = MissionRunner.is_wrecking()
	while bolWreck and arrTumbling.size() > maxi(resSettings.intTumbling - INT_ROOM, 0): # What it hits now can't stay standing: the oldest make room.
		_lay_down(arrTumbling.pop_front())
	# Big things are met well before their middles are.
	var fltLook: float = fltLong + (FLT_CAR if bolWreck else 0.0)
	for vc2iCell: Vector2i in nodStreamer.dicChunks:
		var objData: CityCellData = nodStreamer.dicChunks[vc2iCell].objData
		if objData.dicStreet.is_empty():
			continue
		var vc3Cell: Vector3 = _cell_at(vc2iCell)
		var vc3Near: Vector3 = trnAt.origin - vc3Cell
		var vc2iLow: Vector2i = square_of(vc3Near.x - fltLook, vc3Near.z - fltLook)
		var vc2iHigh: Vector2i = square_of(vc3Near.x + fltLook, vc3Near.z + fltLook)
		for intX: int in range(vc2iLow.x, vc2iHigh.x + 1):
			for intY: int in range(vc2iLow.y, vc2iHigh.y + 1):
				var dicSquare: Dictionary = objData.dicStreet.get(Vector2i(intX, intY), {})
				for strKind: String in dicSquare:
					if StreetKinds.is_loose(strKind):
						_bump_kind(strKind, dicSquare, vc3Cell, trnTo, vc2Half.x + FLT_THING, fltLong, vc3Speed, bolWreck)
					elif bolWreck and StreetKinds.solid(strKind) != Vector3.ZERO:
						_wreck_kind(strKind, dicSquare, nodStreamer.dicChunks[vc2iCell], vc3Cell, trnTo, Vector2(vc2Half.x + FLT_WRECK_SIDE, fltLong), vc3Speed)


func _bump_kind(strKind: String, dicSquare: Dictionary, vc3Cell: Vector3, trnTo: Transform3D, fltWide: float, fltLong: float, vc3Speed: Vector3, bolWreck: bool) -> void:
	var pckAll: PackedFloat32Array = dicSquare[strKind]
	var bolHit: bool = false
	for intI: int in range(pckAll.size() - CityInstances.INT_FLOATS, -1, -CityInstances.INT_FLOATS):
		var vc3Local: Vector3 = trnTo * (vc3Cell + Vector3(pckAll[intI + 3], pckAll[intI + 7], pckAll[intI + 11]))
		if absf(vc3Local.x) > fltWide or absf(vc3Local.z) > fltLong or vc3Local.y > FLT_HIGH or vc3Local.y < -FLT_HIGH:
			continue
		if arrTumbling.size() >= resSettings.intTumbling:
			break
		_send_flying(strKind, _placed(pckAll, intI, vc3Cell), _own_colour(pckAll, intI), vc3Speed, bolWreck)
		pckAll = pckAll.slice(0, intI) + pckAll.slice(intI + CityInstances.INT_FLOATS)
		bolHit = true
	if bolHit:
		dicSquare[strKind] = pckAll
		_fill(strKind)


## Where the thing at intI of a square's buffer is in the scene.
static func _placed(pckAll: PackedFloat32Array, intI: int, vc3Cell: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3(pckAll[intI], pckAll[intI + 4], pckAll[intI + 8]), Vector3(pckAll[intI + 1], pckAll[intI + 5], pckAll[intI + 9]),
		Vector3(pckAll[intI + 2], pckAll[intI + 6], pckAll[intI + 10])), vc3Cell + Vector3(pckAll[intI + 3], pckAll[intI + 7], pckAll[intI + 11]))


static func _own_colour(pckAll: PackedFloat32Array, intI: int) -> Color:
	return Color(pckAll[intI + 12], pckAll[intI + 13], pckAll[intI + 14], pckAll[intI + 15])


## Wrecks the solid things of a kind that the vehicle has reached: cars are crushed where they stand, the rest is torn off and sent flying.
func _wreck_kind(strKind: String, dicSquare: Dictionary, nodChunk: CityChunk, vc3Cell: Vector3, trnTo: Transform3D, vc2Half: Vector2, vc3Speed: Vector3) -> void:
	var vc3Solid: Vector3 = StreetKinds.solid(strKind)
	var bolCar: bool = StreetKinds.PARKED.find_key(strKind) != null
	var pckYou: PackedVector2Array = PackedVector2Array([-vc2Half, Vector2(vc2Half.x, -vc2Half.y), vc2Half, Vector2(-vc2Half.x, vc2Half.y)])
	var pckAll: PackedFloat32Array = dicSquare[strKind]
	var bolHit: bool = false
	for intI: int in range(pckAll.size() - CityInstances.INT_FLOATS, -1, -CityInstances.INT_FLOATS):
		var trnThing: Transform3D = _placed(pckAll, intI, vc3Cell)
		if bolCar and trnThing.basis.y.length() < FLT_WAS_BENT:
			continue
		var trnLocal: Transform3D = trnTo * trnThing
		if absf(trnLocal.origin.y) > FLT_HIGH or absf(trnLocal.origin.x) > vc2Half.x + FLT_CAR or absf(trnLocal.origin.z) > vc2Half.y + FLT_CAR:
			continue
		var pckThing: PackedVector2Array = PackedVector2Array()
		for vc2Corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			var vc3Corner: Vector3 = trnLocal * Vector3(vc2Corner.x * vc3Solid.x, 0.0, vc2Corner.y * vc3Solid.z)
			pckThing.append(Vector2(vc3Corner.x, vc3Corner.z))
		if Geometry2D.intersect_polygons(pckYou, pckThing).is_empty():
			continue
		nodChunk.clear_solid(trnThing.origin - vc3Cell)
		bolHit = true
		if bolCar:
			var objOne: CityInstances = CityInstances.new()
			var colOwn: Color = _own_colour(pckAll, intI)
			var trnFlat: Transform3D = Transform3D(trnThing.basis.scaled_local(VC3_CRUSHED), trnThing.origin - vc3Cell)
			objOne.add(strKind, trnFlat, Color(colOwn.r * FLT_BURNT, colOwn.g * FLT_BURNT, colOwn.b * FLT_BURNT, colOwn.a))
			pckAll = pckAll.slice(0, intI) + objOne.dicBuffers[strKind] + pckAll.slice(intI + CityInstances.INT_FLOATS)
			nodPlayer.slow_to(vc3Speed.length() * (1.0 - WreckSettings.load_shared().fltSlows), INF)
			wrecked.emit(trnThing.origin + Vector3.UP * 0.6, vc3Speed, WreckSettings.load_shared().of_thing(strKind), true)
			continue
		_send_flying(strKind, trnThing, _own_colour(pckAll, intI), vc3Speed, true)
		pckAll = pckAll.slice(0, intI) + pckAll.slice(intI + CityInstances.INT_FLOATS)
	if bolHit:
		dicSquare[strKind] = pckAll
		_fill(strKind)


func _send_flying(strKind: String, trnFrom: Transform3D, colOwn: Color, vc3Speed: Vector3, bolWreck: bool) -> void:
	var nodKind: MultiMeshInstance3D = dicNodes[strKind]
	if nodKind.multimesh.mesh == null:
		return
	var bolWasBent: bool = trnFrom.basis.y.length() < FLT_WAS_BENT
	var trnThing: Transform3D = trnFrom.orthonormalized()
	var aabbThing: AABB = nodKind.multimesh.mesh.get_aabb()
	var objThing: Tumbling = Tumbling.new()
	objThing.strKind = strKind
	objThing.colOwn = colOwn
	objThing.nodBody = RigidBody3D.new()
	# Only the city stops it: it never slows a vehicle down.
	objThing.nodBody.collision_layer = 0
	objThing.nodBody.collision_mask = 1
	objThing.bolBent = bolWreck or bolWasBent
	var vc3Solid: Vector3 = StreetKinds.solid(strKind)
	objThing.nodBody.mass = StreetKinds.mass(strKind) if vc3Solid == Vector3.ZERO else clampf(vc3Solid.x * vc3Solid.y * vc3Solid.z * FLT_DENSE, 15.0, FLT_HEAVIEST)
	objThing.nodBody.angular_damp = 1.2
	objThing.nodBody.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	var resBox: BoxShape3D = BoxShape3D.new()
	resBox.size = aabbThing.size.max(Vector3.ONE * 0.08) * 0.92
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = resBox
	nodShape.position = aabbThing.get_center()
	objThing.nodBody.add_child(nodShape)
	# One MultiMesh of one, for the thing's own colour in the same material.
	var mmsOne: MultiMesh = MultiMesh.new()
	mmsOne.transform_format = MultiMesh.TRANSFORM_3D
	mmsOne.use_colors = true
	mmsOne.mesh = nodKind.multimesh.mesh
	mmsOne.instance_count = 1
	mmsOne.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3(1.0, FLT_BENT if objThing.bolBent else 1.0, 1.0)), Vector3.ZERO))
	mmsOne.set_instance_color(0, colOwn)
	var nodLook: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodLook.multimesh = mmsOne
	nodLook.material_override = nodKind.material_override
	nodLook.cast_shadow = nodKind.cast_shadow
	objThing.nodBody.add_child(nodLook)
	add_child(objThing.nodBody)
	objThing.nodBody.global_transform = trnThing.translated(Vector3.UP * 0.05)
	objThing.nodBody.reset_physics_interpolation()
	# Further than usual, in a mission that says so.
	vc3Speed *= clampf(MissionRunner.caused_times(), 0.2, 3.0)
	var fltFast: float = vc3Speed.length()
	var vc3Side: Vector3 = vc3Speed.cross(Vector3.UP) * randf_range(-0.35, 0.35)
	objThing.nodBody.linear_velocity = vc3Speed * randf_range(0.7, 1.15) + vc3Side + Vector3.UP * minf(fltFast * 0.25, 5.0) * randf_range(0.6, 1.2)
	# It tips over away from what hit it.
	objThing.nodBody.angular_velocity = Vector3.UP.cross(vc3Speed).normalized() * minf(fltFast, 9.0) + Vector3(0.0, randf_range(-4.0, 4.0), 0.0)
	arrTumbling.append(objThing)
	knocked_over.emit(trnThing.origin + Vector3.UP * 0.4, vc3Speed)
	if bolWreck and not bolWasBent:
		wrecked.emit(trnThing.origin + Vector3.UP * 0.4, vc3Speed, WreckSettings.load_shared().of_thing(strKind), false)


## Back into the list of the district it lies in, if that is still there and it has not gone into the water or off the edge of the world.
func _lay_down(objThing: Tumbling) -> void:
	var trnThing: Transform3D = objThing.nodBody.global_transform
	objThing.nodBody.queue_free()
	var vc2iCell: Vector2i = Vector2i(floori(nodOrigin.world_x(trnThing.origin.x) / CityGen.cell_size()), floori(nodOrigin.world_z(trnThing.origin.z) / CityGen.cell_size()))
	if not nodStreamer.dicChunks.has(vc2iCell):
		return
	var fltGround: float = CityGen.ground_height(nodOrigin.world_x(trnThing.origin.x), nodOrigin.world_z(trnThing.origin.z))
	if trnThing.origin.y < fltGround - 1.0:
		return
	trnThing.origin -= _cell_at(vc2iCell)
	if objThing.bolBent:
		trnThing.basis = trnThing.basis.orthonormalized().scaled_local(Vector3(1.0, FLT_BENT, 1.0))
	var objOne: CityInstances = CityInstances.new()
	objOne.add(objThing.strKind, trnThing, objThing.colOwn)
	CityClutter.add_to(nodStreamer.dicChunks[vc2iCell].objData, objThing.strKind, objOne.dicBuffers[objThing.strKind])
	bolChanged = true
