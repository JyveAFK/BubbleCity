class_name BlimpModels
extends RefCounted
## The shapes of the blimps and flying cranes (Blimps), and of what hangs under them. Cargo blimps and skycranes are the ones FlyerMaker makes;
## a massive blimp is a cargo blimp many times as large, with a runway and a control tower on its back and rails for cranes under it.

const COL_FRAME: Color = Color(0.72, 0.5, 0.06)
const COL_CABLE: Color = Color(0.05, 0.05, 0.055)
const COL_DECK: Color = Color(0.1, 0.105, 0.115)
const COL_EDGE: Color = Color(0.3, 0.31, 0.33)
const COL_WHITE: Color = Color(0.8, 0.8, 0.76)
const COL_STEEL: Color = Color(0.34, 0.36, 0.4)
const COL_SHELL: Color = Color(0.56, 0.59, 0.63)
const COL_WARM: Color = Color(1.0, 0.8, 0.5)
const COL_COOL: Color = Color(0.6, 0.88, 1.0)
const COL_RED: Color = Color(1.0, 0.1, 0.05)
const COL_GREEN: Color = Color(0.15, 1.0, 0.35)
## A cargo blimp: the middle of its body, the height of its nose over its own origin, how far in front of it that is, and where its rope
## comes out, metres.
const FLT_NOSE_HIGH: float = 13.0
const FLT_NOSE: float = 30.0
const VC3_CARGO: Vector3 = Vector3(22.0, 24.0, 61.0)
const VC3_CARGO_MIDDLE: Vector3 = Vector3(0.0, 11.5, 0.0)
const VC3_BLIMP_ROPE: Vector3 = Vector3(0.0, 1.5, -1.0)
## A skycrane is the kit's, this many times as large, so a full-length container suits it.
const FLT_SKYCRANE: float = 1.3
const VC3_CRANE_ROPE: Vector3 = Vector3(0.0, 5.4, 0.6) * FLT_SKYCRANE
## From the end of a rope down to the top of the container, metres.
const FLT_SLING: float = 3.0
## On a massive blimp, metres on one ten times as large: the runway's height, half its width and its two ends, and the cranes' rails.
const FLT_RUNWAY: float = 225.0
const FLT_RUNWAY_HALF: float = 17.0
const VC2_RUNWAY: Vector2 = Vector2(-205.0, 115.0)
## The control tower's foot, the door in it, and the pad with its fuel post, on the apron. The door faces the runway.
const VC3_TOWER: Vector3 = Vector3(43.0, 225.0, -30.0)
const VC3_TOWER_FOOT: Vector3 = Vector3(20.0, 7.0, 16.0)
const VC3_DOOR: Vector3 = Vector3(33.0, 225.0, -30.0)
const VC3_PAD: Vector3 = Vector3(26.0, 225.0, -9.0)
const VC3_POST: Vector3 = Vector3(36.0, 225.0, -13.0)
const FLT_PAD: float = 8.0
const FLT_RAILS: float = 9.0
const FLT_RAILS_HALF: float = 15.0
const FLT_RAILS_LONG: float = 120.0


## A blimp made up by its number, with lamps that can be seen from far off.
static func cargo(intNumber: int, matIn: ShaderMaterial) -> ArrayMesh:
	var objTool: SurfaceTool = _begin()
	objTool.generate_normals()
	FarLook.add_lamp(objTool, Vector3(-11.0, 4.0, -2.0), 0.35, COL_RED)
	FarLook.add_lamp(objTool, Vector3(11.0, 4.0, -2.0), 0.35, COL_GREEN)
	FarLook.add_lamp(objTool, Vector3(0.0, 13.0, 30.8), 0.35, COL_WHITE)
	FarLook.add_lamp(objTool, Vector3(0.0, 22.2, -4.0), 0.6, COL_RED, true)
	FarLook.add_lamp(objTool, Vector3(0.0, 1.0, 2.0), 0.6, COL_RED, true)
	return VehicleKit.joined([VehicleKit.mesh(_recipe(FlyerRoles.Role.BLIMP, intNumber), matIn), _done(objTool, matIn)])


## A skycrane without its sling and cargo: those are drawn on a rope (rope, spreader, container).
static func skycrane(intNumber: int, matIn: ShaderMaterial) -> ArrayMesh:
	var mshOut: ArrayMesh = VehicleKit.mesh(_recipe(FlyerRoles.Role.SKYCRANE, intNumber), matIn)
	return VehicleKit.moved(mshOut, Transform3D(Basis.from_scale(Vector3.ONE * FLT_SKYCRANE), Vector3.ZERO))


static func _recipe(intRole: int, intNumber: int) -> VehicleRecipe:
	var resOut: VehicleRecipe = FlyerMaker.make(intRole, intNumber)
	resOut.arrFittings.assign(resOut.arrFittings.filter(func(resFitting: KitFitting) -> bool: return not resFitting.strMount in ["Belly", "Cargo"]))
	return resOut


static func _begin() -> SurfaceTool:
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	objTool.set_smooth_group(-1)
	return objTool


static func _done(objTool: SurfaceTool, matIn: ShaderMaterial) -> ArrayMesh:
	var mshOut: ArrayMesh = objTool.commit()
	mshOut.surface_set_material(0, matIn)
	return mshOut


# ---------------------------------------------------------------- what hangs

## Four thin ropes, a metre long straight down from the origin; an instance stretches them.
static func rope(matIn: ShaderMaterial) -> ArrayMesh:
	var objTool: SurfaceTool = _begin()
	for fltX: float in [-0.5, 0.5]:
		for fltZ: float in [-0.5, 0.5]:
			KitParts.box(objTool, Vector3(fltX, -0.5, fltZ), Vector3(0.12, 1.0, 0.12), COL_CABLE)
	objTool.generate_normals()
	return _done(objTool, matIn)


## What holds a container: a block at the end of the rope (the origin) and slings to a frame FLT_SLING below, lying along x as containers do.
static func spreader(matIn: ShaderMaterial) -> ArrayMesh:
	var objTool: SurfaceTool = _begin()
	var vc3Size: Vector3 = CityPlaceholders.VC3_CONTAINER
	KitParts.box(objTool, Vector3(0.0, -0.3, 0.0), Vector3(1.5, 0.9, 1.5), COL_FRAME)
	KitParts.box(objTool, Vector3(0.0, 0.25, 0.0), Vector3(0.3, 0.3, 1.55), COL_RED, TrafficModels.Part.UNDERGLOW)
	for fltX: float in [-1.0, 1.0]:
		for fltZ: float in [-1.0, 1.0]:
			KitParts.bar(objTool, Vector3(fltX * 0.5, -0.6, fltZ * 0.5), Vector3(fltX * vc3Size.x * 0.46, -FLT_SLING + 0.3, fltZ * vc3Size.z * 0.42), 0.12, COL_CABLE)
			KitParts.box(objTool, Vector3(fltX * vc3Size.x * 0.48, -FLT_SLING + 0.05, fltZ * vc3Size.z * 0.44), Vector3(0.35, 0.6, 0.35), COL_FRAME)
		KitParts.box(objTool, Vector3(fltX * vc3Size.x * 0.48, -FLT_SLING + 0.2, 0.0), Vector3(0.3, 0.3, vc3Size.z), COL_FRAME)
		KitParts.box(objTool, Vector3(0.0, -FLT_SLING + 0.2, fltX * vc3Size.z * 0.3), Vector3(vc3Size.x * 0.96, 0.28, 0.28), COL_FRAME)
	objTool.generate_normals()
	return _done(objTool, matIn)


## A shipping container as large as the city's, in the paint of its instance, its foot at the origin.
static func container(matIn: ShaderMaterial) -> ArrayMesh:
	var objTool: SurfaceTool = _begin()
	var vc3Size: Vector3 = CityPlaceholders.VC3_CONTAINER
	KitParts.box(objTool, Vector3(0.0, vc3Size.y * 0.5, 0.0), Vector3(vc3Size.x - 0.1, vc3Size.y - 0.1, vc3Size.z - 0.1), Color.WHITE, TrafficModels.Part.PAINT)
	for fltX: float in [-1.0, 1.0]:
		KitParts.box(objTool, Vector3(fltX * (vc3Size.x * 0.5 - 0.08), vc3Size.y * 0.5, 0.0), Vector3(0.16, vc3Size.y, vc3Size.z), COL_STEEL)
		for intI: int in range(9):
			KitParts.box(objTool, Vector3((float(intI) - 4.0) * 1.28, vc3Size.y * 0.5, fltX * (vc3Size.z * 0.5 - 0.04)), Vector3(0.5, vc3Size.y - 0.3, 0.08),
				Color.WHITE, TrafficModels.Part.PAINT)
	objTool.generate_normals()
	return _done(objTool, matIn)


## The trolley a rope hangs from under a massive blimp, across its rails (metres on one ten times as large).
static func trolley(matIn: ShaderMaterial) -> ArrayMesh:
	var objTool: SurfaceTool = _begin()
	KitParts.box(objTool, Vector3(0.0, 0.0, 0.0), Vector3(FLT_RAILS_HALF * 2.0 + 6.0, 1.8, 3.0), COL_FRAME)
	KitParts.box(objTool, Vector3(0.0, 0.0, 3.6), Vector3(FLT_RAILS_HALF * 2.0 + 6.0, 1.8, 1.2), COL_FRAME)
	KitParts.box(objTool, Vector3(0.0, 0.0, -3.6), Vector3(FLT_RAILS_HALF * 2.0 + 6.0, 1.8, 1.2), COL_FRAME)
	KitParts.box(objTool, Vector3(0.0, -1.8, 0.0), Vector3(7.0, 2.4, 6.0), COL_STEEL)
	KitParts.box(objTool, Vector3(0.0, -2.6, 0.0), Vector3(3.0, 1.2, 3.0), COL_CABLE)
	for fltSide: float in [-1.0, 1.0]:
		KitParts.box(objTool, Vector3(fltSide * 3.4, -3.1, 0.0), Vector3(0.7, 0.4, 5.0), COL_WARM, TrafficModels.Part.UNDERGLOW)
	objTool.generate_normals()
	return _done(objTool, matIn)


# ---------------------------------------------------------------- the massive blimp

## Half its width at a place along its length, metres on one ten times as large.
static func girth(fltZ: float) -> float:
	var arrRounds: Array = KitFlyer.DIC_SHAPES["blimp"]["rounds"][0][1]
	for intI: int in range(arrRounds.size() - 1):
		if fltZ * 0.1 <= float(arrRounds[intI + 1][0]):
			return 10.0 * remap(fltZ * 0.1, arrRounds[intI][0], arrRounds[intI + 1][0], arrRounds[intI][1], arrRounds[intI + 1][1])
	return 0.0


## All of it, fltTimes as large as a cargo blimp. The craft parked on its back are as large as they always are.
static func massive(fltTimes: float, matIn: ShaderMaterial) -> ArrayMesh:
	var resRecipe: VehicleRecipe = _recipe(FlyerRoles.Role.BLIMP, 3)
	resRecipe.arrFittings.assign(resRecipe.arrFittings.filter(func(resFitting: KitFitting) -> bool: return not resFitting.strPart.begins_with("lamp")))
	var arrAll: Array[ArrayMesh] = [VehicleKit.moved(VehicleKit.mesh(resRecipe, matIn), Transform3D(Basis.from_scale(Vector3.ONE * 10.0), Vector3.ZERO))]
	var objTool: SurfaceTool = _begin()
	_ribs(objTool)
	_windows(objTool)
	_runway(objTool)
	_tower(objTool, VC3_TOWER)
	_door(objTool)
	_pad(objTool)
	_rails(objTool)
	objTool.generate_normals()
	_lamps(objTool)
	arrAll.append(_done(objTool, matIn))
	arrStanding.clear()
	var arrParked: Array = [[FlyerRoles.Role.PERSONAL, Vector3(-9.0, 0.0, 92.0), 30.0], [FlyerRoles.Role.TAXI, Vector3(8.0, 0.0, 98.0), -40.0],
		[FlyerRoles.Role.LARGE, Vector3(FLT_RUNWAY_HALF + 20.0, 0.0, 8.0), 80.0]]
	for arrEach: Array in arrParked:
		var basTurn: Basis = Basis(Vector3.UP, deg_to_rad(arrEach[2])).scaled(Vector3.ONE * 10.0 / fltTimes)
		var mshEach: ArrayMesh = VehicleKit.mesh(FlyerMaker.make(arrEach[0], 2), matIn)
		var trnEach: Transform3D = Transform3D(basTurn, (arrEach[1] as Vector3) + Vector3(0.0, FLT_RUNWAY + 0.1, 0.0))
		arrAll.append(VehicleKit.moved(mshEach, trnEach))
		arrStanding.append([trnEach.orthonormalized(), mshEach.get_aabb().size * 10.0 / fltTimes, mshEach.get_aabb().get_center() * 10.0 / fltTimes])
	return VehicleKit.moved(VehicleKit.joined(arrAll), Transform3D(Basis.from_scale(Vector3.ONE * fltTimes * 0.1), Vector3.ZERO))


## The craft that stand on its back, as boxes to bump into: [where, turned how far, size, middle], in the scale of one ten times a cargo blimp.
static var arrStanding: Array[Array] = []


## The frame that shows through its skin: hoops, and lines from nose to tail, with small lights along two of them.
static func _ribs(objTool: SurfaceTool) -> void:
	const INT_SIDES: int = 16
	for intI: int in range(15):
		var fltZ: float = -264.0 + 36.0 * float(intI)
		for intSide: int in range(INT_SIDES):
			var arrEnds: Array[Vector3] = []
			for intEnd: int in range(2):
				var fltTurn: float = TAU * (float(intSide + intEnd) + 0.5) / float(INT_SIDES)
				arrEnds.append(Vector3(cos(fltTurn) * girth(fltZ), 130.0 + sin(fltTurn) * girth(fltZ), fltZ))
			KitParts.bar(objTool, arrEnds[0], arrEnds[1], 1.3, TrafficModels.COL_TRIM)
	for intSide: int in range(8):
		var fltTurn: float = TAU * (float(intSide) + 0.5) / 8.0
		for intI: int in range(14):
			var fltZ: float = -264.0 + 36.0 * float(intI)
			var vc3A: Vector3 = Vector3(cos(fltTurn) * girth(fltZ), 130.0 + sin(fltTurn) * girth(fltZ), fltZ)
			var vc3B: Vector3 = Vector3(cos(fltTurn) * girth(fltZ + 36.0), 130.0 + sin(fltTurn) * girth(fltZ + 36.0), fltZ + 36.0)
			KitParts.bar(objTool, vc3A, vc3B, 1.1, TrafficModels.COL_TRIM)
	# Portholes along both sides, where people live inside.
	for intI: int in range(58):
		var fltZ: float = -210.0 + 7.0 * float(intI)
		if (intI * 7) % 11 < 3:
			continue
		for fltSide: float in [-1.0, 1.0]:
			for fltUp: float in [-0.1, 0.06]:
				var vc3At: Vector3 = Vector3(fltSide * cos(fltUp) * (girth(fltZ) - 0.4), 130.0 + sin(fltUp) * girth(fltZ), fltZ)
				KitParts.box(objTool, vc3At, Vector3(2.0, 1.7, 2.6), COL_WARM if (intI * 5 + int(fltUp > 0.0)) % 4 > 0 else COL_COOL, TrafficModels.Part.UNDERGLOW)


## Rows of windows along the cabin, which is as large as a street of houses.
static func _windows(objTool: SurfaceTool) -> void:
	for intRow: int in range(3):
		for intI: int in range(30):
			if (intI * 5 + intRow * 3) % 7 < 2:
				continue
			for fltSide: float in [-1.0, 1.0]:
				KitParts.box(objTool, Vector3(fltSide * (17.6 + float(intRow) * 0.4), 21.5 + 4.0 * float(intRow), -70.0 + 3.3 * float(intI)), Vector3(1.6, 1.6, 2.0),
					COL_WARM if (intI + intRow) % 5 > 0 else COL_COOL, TrafficModels.Part.UNDERGLOW)
	# The bridge's glass, right across the front.
	KitParts.box(objTool, Vector3(0.0, 37.0, -87.5), Vector3(20.0, 3.4, 6.0), COL_COOL, TrafficModels.Part.UNDERGLOW)


static func _runway(objTool: SurfaceTool) -> void:
	var fltLong: float = VC2_RUNWAY.y - VC2_RUNWAY.x
	var fltMid: float = (VC2_RUNWAY.x + VC2_RUNWAY.y) * 0.5
	KitParts.box(objTool, Vector3(0.0, FLT_RUNWAY - 1.5, fltMid), Vector3(FLT_RUNWAY_HALF * 2.0, 3.0, fltLong), COL_DECK)
	# The apron beside it, for the control tower and what is parked.
	KitParts.box(objTool, Vector3(FLT_RUNWAY_HALF + 18.0, FLT_RUNWAY - 1.4, -12.0), Vector3(38.0, 2.8, 78.0), COL_DECK)
	for fltSide: float in [-1.0, 1.0]:
		KitParts.box(objTool, Vector3(fltSide * (FLT_RUNWAY_HALF - 1.0), FLT_RUNWAY + 0.03, fltMid), Vector3(0.6, 0.06, fltLong - 6.0), COL_WHITE)
		# Legs down to the frame under the skin.
		var fltZ: float = VC2_RUNWAY.x + 14.0
		while fltZ < VC2_RUNWAY.y:
			KitParts.bar(objTool, Vector3(fltSide * (FLT_RUNWAY_HALF - 2.0), FLT_RUNWAY - 3.0, fltZ), Vector3(fltSide * 24.0, 128.0 + sqrt(maxf(girth(fltZ) * girth(fltZ) - 576.0, 0.0)), fltZ), 1.6, COL_STEEL)
			KitParts.box(objTool, Vector3(0.0, FLT_RUNWAY - 4.2, fltZ), Vector3(FLT_RUNWAY_HALF * 2.0, 2.4, 1.6), COL_STEEL)
			fltZ += 24.0
		# The stripes at each end.
		for fltEnd: float in [VC2_RUNWAY.x + 14.0, VC2_RUNWAY.y - 14.0]:
			for intI: int in range(4):
				KitParts.box(objTool, Vector3(fltSide * (2.0 + 3.4 * float(intI)), FLT_RUNWAY + 0.03, fltEnd), Vector3(1.7, 0.06, 15.0), COL_WHITE)
	var fltDash: float = VC2_RUNWAY.x + 38.0
	while fltDash < VC2_RUNWAY.y - 34.0:
		KitParts.box(objTool, Vector3(0.0, FLT_RUNWAY + 0.03, fltDash), Vector3(0.7, 0.06, 11.0), COL_WHITE)
		fltDash += 20.0
	for vc2At: Vector2 in [Vector2(FLT_RUNWAY_HALF + 8.0, -44.0), Vector2(FLT_RUNWAY_HALF + 32.0, -44.0), Vector2(FLT_RUNWAY_HALF + 8.0, 20.0), Vector2(FLT_RUNWAY_HALF + 32.0, 20.0)]:
		KitParts.bar(objTool, Vector3(vc2At.x, FLT_RUNWAY - 2.0, vc2At.y), Vector3(vc2At.x * 0.9, 124.0 + sqrt(girth(vc2At.y) ** 2 - vc2At.x ** 2 * 0.81), vc2At.y), 2.2, COL_STEEL)


## Where deliveries go: a door in the tower's foot, on the runway's side, in a lit frame under a small roof.
static func _door(objTool: SurfaceTool) -> void:
	KitParts.box(objTool, VC3_DOOR + Vector3(-0.05, 1.25, 0.0), Vector3(0.2, 2.5, 2.0), TrafficModels.COL_TRIM)
	KitParts.box(objTool, VC3_DOOR + Vector3(-0.1, 1.6, 0.0), Vector3(0.2, 0.9, 1.2), COL_WARM, TrafficModels.Part.UNDERGLOW)
	for fltSide: float in [-1.0, 1.0]:
		KitParts.box(objTool, VC3_DOOR + Vector3(-0.12, 1.3, fltSide * 1.15), Vector3(0.3, 2.6, 0.18), COL_WARM, TrafficModels.Part.UNDERGLOW)
	KitParts.box(objTool, VC3_DOOR + Vector3(-0.9, 2.75, 0.0), Vector3(1.9, 0.2, 3.4), COL_EDGE)
	KitParts.box(objTool, VC3_DOOR + Vector3(-1.4, 0.02, 0.0), Vector3(2.6, 0.04, 2.6), COL_WARM.darkened(0.4))


## Where what flies is filled up and mended: a ring on the apron, and a post with a hose and a signboard (its words are BlimpDeck's).
static func _pad(objTool: SurfaceTool) -> void:
	const INT_SIDES: int = 24
	for intI: int in range(INT_SIDES):
		if intI % 6 == 0:
			continue
		var basTurn: Basis = Basis(Vector3.UP, TAU * float(intI) / float(INT_SIDES))
		KitParts.turned_box(objTool, Transform3D(basTurn, VC3_PAD + Vector3(0.0, 0.03, 0.0)), Vector3(0.0, 0.0, FLT_PAD), Vector3(TAU * FLT_PAD / float(INT_SIDES), 0.06, 0.6), COL_WHITE)
	KitParts.box(objTool, VC3_POST + Vector3(0.0, 1.1, 0.0), Vector3(1.0, 2.2, 2.2), COL_FRAME)
	KitParts.box(objTool, VC3_POST + Vector3(-0.52, 1.5, 0.0), Vector3(0.06, 0.7, 1.5), COL_COOL, TrafficModels.Part.UNDERGLOW)
	KitParts.bar(objTool, VC3_POST + Vector3(-0.5, 1.9, 0.8), VC3_POST + Vector3(-0.7, 1.3, 0.0), 0.12, COL_CABLE)
	for fltSide: float in [-1.0, 1.0]:
		KitParts.bar(objTool, VC3_POST + Vector3(0.0, 2.2, fltSide * 0.9), VC3_POST + Vector3(0.0, 3.9, fltSide * 0.9), 0.14, COL_STEEL)
	KitParts.box(objTool, VC3_POST + Vector3(0.0, 3.4, 0.0), Vector3(0.2, 1.0, 5.4), TrafficModels.COL_TRIM)


## As at the airports: a shaft, a glass room that leans out over it, and a mast.
static func _tower(objTool: SurfaceTool, vc3Foot: Vector3) -> void:
	var trnUp: Transform3D = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), vc3Foot) # Its z is down.
	KitParts.box(objTool, vc3Foot + Vector3(0.0, 3.5, 0.0), Vector3(20.0, 7.0, 16.0), COL_STEEL)
	for fltSide: float in [-1.0, 1.0]:
		KitParts.box(objTool, vc3Foot + Vector3(0.0, 4.2, fltSide * 8.0), Vector3(16.0, 1.4, 0.3), COL_WARM, TrafficModels.Part.UNDERGLOW)
		KitParts.box(objTool, vc3Foot + Vector3(fltSide * 10.0, 4.2, 0.0), Vector3(0.3, 1.4, 12.0), COL_WARM, TrafficModels.Part.UNDERGLOW)
	KitFlyer.lathe(objTool, trnUp, [[-42.0, 0.0, "m"], [-42.0, 6.0, "m"], [-38.0, 3.0, "m"], [-7.0, 4.2, "m"], [-7.0, 0.0]], 12)
	KitFlyer.lathe(objTool, trnUp, [[-47.6, 0.0, "l"], [-47.6, 7.5, "l"], [-42.0, 6.0, "l"], [-42.0, 0.0]], 12)
	KitFlyer.lathe(objTool, trnUp, [[-49.2, 0.0, "t"], [-49.2, 7.8, "t"], [-47.6, 8.2, "t"], [-47.6, 0.0]], 12)
	for intI: int in range(12):
		var basTurn: Basis = Basis(Vector3.UP, TAU * (float(intI) + 0.5) / 12.0)
		KitParts.bar(objTool, vc3Foot + basTurn * Vector3(6.05, 42.0, 0.0), vc3Foot + basTurn * Vector3(7.55, 47.6, 0.0), 0.35, TrafficModels.COL_TRIM)
	KitParts.bar(objTool, vc3Foot + Vector3(0.0, 49.0, 0.0), vc3Foot + Vector3(0.0, 60.0, 0.0), 0.5, COL_STEEL)
	KitParts.turned_box(objTool, Transform3D(Basis(Vector3.UP, 0.6), vc3Foot + Vector3(0.0, 52.0, 0.0)), Vector3.ZERO, Vector3(7.0, 1.8, 0.7), COL_SHELL)


## Two long girders under the cabin, that the trolleys run along, and containers held up between their back ends.
static func _rails(objTool: SurfaceTool) -> void:
	for fltSide: float in [-1.0, 1.0]:
		var fltX: float = fltSide * FLT_RAILS_HALF
		KitParts.box(objTool, Vector3(fltX, FLT_RAILS + 1.4, 0.0), Vector3(2.2, 1.0, FLT_RAILS_LONG * 2.0), COL_FRAME)
		KitParts.box(objTool, Vector3(fltX, FLT_RAILS + 6.0, 0.0), Vector3(1.6, 1.0, FLT_RAILS_LONG * 2.0), COL_FRAME)
		var fltZ: float = -FLT_RAILS_LONG
		var intBay: int = 0
		while fltZ < FLT_RAILS_LONG - 1.0:
			KitParts.bar(objTool, Vector3(fltX, FLT_RAILS + 1.4, fltZ), Vector3(fltX, FLT_RAILS + 6.0, fltZ), 0.9, COL_FRAME)
			KitParts.bar(objTool, Vector3(fltX, FLT_RAILS + (1.4 if intBay % 2 == 0 else 6.0), fltZ), Vector3(fltX, FLT_RAILS + (6.0 if intBay % 2 == 0 else 1.4), fltZ + 10.0), 0.7, COL_FRAME)
			fltZ += 10.0
			intBay += 1
		# Hung from the cabin, and at both ends from the hull.
		for fltAt: float in [-114.0, -78.0, -40.0, 0.0, 40.0, 76.0, 114.0]:
			var fltTop: float = 26.0 if absf(fltAt + 15.0) < 70.0 else 133.0 - sqrt(girth(fltAt) ** 2 - FLT_RAILS_HALF * FLT_RAILS_HALF)
			KitParts.bar(objTool, Vector3(fltX, FLT_RAILS + 6.0, fltAt), Vector3(fltX, fltTop, fltAt), 1.5, COL_STEEL)
	for fltAt: float in [-114.0, 114.0]:
		KitParts.box(objTool, Vector3(0.0, FLT_RAILS + 6.0, fltAt), Vector3(FLT_RAILS_HALF * 2.0, 1.6, 1.6), COL_FRAME)
	# What it carries, on a floor hung between the rails.
	KitParts.box(objTool, Vector3(0.0, FLT_RAILS + 8.0, 88.0), Vector3(27.0, 0.8, 42.0), COL_STEEL)
	for intI: int in range(24):
		if intI % 7 == 5:
			continue
		var vc3At: Vector3 = Vector3(-9.9 + 6.6 * float(intI % 4), FLT_RAILS + 11.2 + 5.4 * float(intI >> 3 & 1), 74.0 + 13.6 * float((intI >> 2) % 3))
		KitParts.box(objTool, vc3At, Vector3(6.0, 5.2, 12.8), KitFlyer.colour(["b", "c", "a", "m", "c"][intI % 5]), TrafficModels.Part.FIXED)


static func _lamps(objTool: SurfaceTool) -> void:
	# Along the runway: white at the sides, green where you come in and red where it ends.
	var intMany: int = 18
	for intI: int in range(intMany + 1):
		var fltZ: float = lerpf(VC2_RUNWAY.x + 2.0, VC2_RUNWAY.y - 2.0, float(intI) / float(intMany))
		for fltSide: float in [-1.0, 1.0]:
			FarLook.add_lamp(objTool, Vector3(fltSide * (FLT_RUNWAY_HALF - 0.4), FLT_RUNWAY + 0.5, fltZ), 0.7, COL_WHITE)
	for intI: int in range(9):
		var fltX: float = (float(intI) - 4.0) * 3.8
		FarLook.add_lamp(objTool, Vector3(fltX, FLT_RUNWAY + 0.4, VC2_RUNWAY.y - 0.6), 0.6, COL_GREEN)
		FarLook.add_lamp(objTool, Vector3(fltX, FLT_RUNWAY + 0.4, VC2_RUNWAY.x + 0.6), 0.6, COL_RED)
	# Red ones that flash, on every end of it, and the steady ones an aircraft has.
	for vc3At: Vector3 in [Vector3(0.0, 130.0, -302.0), Vector3(0.0, 130.0, 306.0), Vector3(FLT_RUNWAY_HALF + 26.0, FLT_RUNWAY + 61.0, -30.0), Vector3(0.0, FLT_RAILS - 1.0, -114.0),
			Vector3(0.0, FLT_RAILS - 1.0, 114.0), Vector3(0.0, 219.0, 140.0), Vector3(0.0, 40.0, -140.0)]:
		FarLook.add_lamp(objTool, vc3At, 2.6, COL_RED, true)
	FarLook.add_lamp(objTool, Vector3(-91.0, 130.0, -30.0), 2.2, COL_RED)
	FarLook.add_lamp(objTool, Vector3(91.0, 130.0, -30.0), 2.2, COL_GREEN)
	for intI: int in range(9):
		for fltSide: float in [-1.0, 1.0]:
			FarLook.add_lamp(objTool, Vector3(fltSide * (FLT_RAILS_HALF + 1.6), FLT_RAILS + 0.8, -112.0 + 28.0 * float(intI)), 0.8, COL_WARM)
