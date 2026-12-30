class_name TrafficModels
extends RefCounted
## Placeholder models, made in code, for the traffic: one mesh a kind, all facing -Z with the origin
## on the ground, drawn many at a time (TrafficDraw). Swap in your own with the Models dock (OwnModels).
##
## Vertex colours, and UV.x says what a part is (Part), so traffic.gdshader can paint each car its own
## colour, with its stripes (CarStripes), and work its lights. The second surface is the pool of light its headlights throw on the road.

enum Kind { SALOON, HATCHBACK, SPORTS, VAN, TRUCK, POLICE, MOTORBIKE, BUS, LORRY, TRAILER,
	COUPE, LIFTED_VAN, FASTBACK, TWO_DOOR, WAGON, CRUISER_VAN, WEDGE,
	WIDE_SPORTS_CAR, LONG_BUGGY, HAULER, ARMOURED_TRUCK, CREW_PICKUP, OFFROAD_COUPE, SMALL_TRUCK, ARMOURED_CARRIER, SIX_WHEEL_VAN,
	ROVER_BUGGY, GIANT_CAMPER, TINY_JET_CAR, INTERCEPTOR, OPEN_BUGGY, SALT_RACER, ARMOURED_COUPE, LONG_HOOD_CAR, STRETCHED_VAN,
	RAISED_CAMPER, ENGINE_RACER, DRAGSTER, DESERT_HAULER, TANKER }

const STR_NAMES: Array[String] = ["saloon", "hatchback", "sports car", "van", "truck", "police car", "motorbike",
	"bus", "big truck", "big truck trailer"]
## Length, width and height of each, metres.
const ARR_SIZES: Array[Vector3] = [Vector3(1.8, 1.45, 4.5), Vector3(1.7, 1.5, 3.8), Vector3(1.85, 1.15, 4.4),
	Vector3(1.95, 2.2, 5.2), Vector3(2.3, 3.1, 7.6), Vector3(1.85, 1.5, 4.7), Vector3(0.7, 1.6, 2.1),
	Vector3(2.55, 3.15, 12.0), Vector3(2.5, 3.6, 6.0), Vector3(2.55, 4.0, 11.5)]
## How common each is among the ordinary traffic. Buses and lorries have their own numbers in TrafficSettings.
const ARR_COMMON: Array[float] = [5.0, 4.0, 0.6, 2.2, 1.2, 0.25, 0.8, 0.0, 0.0, 0.0]
## Kilograms: in a hit the lighter one is thrown more.
const ARR_WEIGHTS: Array[float] = [1300.0, 1100.0, 1300.0, 2000.0, 6000.0, 1500.0, 250.0, 13000.0, 9000.0, 15000.0]
## The kinds from COUPE on are put together from the vehicle kit (VehicleKit): their recipes, in the same order. After
## them come your own, from TrafficSettings.arrMoreVehicles and those ticked "in the traffic" in the vehicle editor (KitLibrary). Their names, sizes and the rest are the recipe's: name_of, size_of...
const STR_RECIPES: Array[String] = ["coupe", "lifted_van", "fastback", "two_door", "cruising_wagon", "cruising_van", "wedge",
	"wide_sports_car", "long_buggy", "hauler", "armoured_truck", "crew_pickup", "offroad_coupe", "small_truck", "armoured_carrier",
	"six_wheel_van", "rover_buggy", "giant_camper", "tiny_jet_car", "interceptor", "open_buggy", "salt_racer", "armoured_coupe",
	"long_hood_car", "stretched_van", "raised_camper", "engine_racer", "dragster", "desert_hauler", "tanker"]
## A lorry pulls its trailer at a pin this far behind the lorry's middle, and this far in front of the trailer's; the
## trailer's wheels are this far behind its own middle, metres.
const FLT_HITCH: float = 1.7
const FLT_PIN: float = 4.7
const FLT_TRAILER_WHEELS: float = 3.6

enum Part { FIXED, PAINT, HEADLIGHT, TAIL, LEFT, RIGHT, BLUE, RED, UNDERGLOW, POOL, INSIDE, BLIND, STRIPE_A, STRIPE_B, STRIPE_C, SPIN, SPIN_SIDE }

const COL_TYRE: Color = Color(0.03, 0.03, 0.035)
const COL_GLASS: Color = Color(0.05, 0.08, 0.11)
const COL_TRIM: Color = Color(0.09, 0.09, 0.1)
const COL_CARGO: Color = Color(0.5, 0.51, 0.53)
const COL_SKIN: Color = Color(0.1, 0.1, 0.12)
const COL_HEADLIGHT: Color = Color(1.0, 0.95, 0.82)
const COL_TAIL: Color = Color(1.0, 0.07, 0.04)
const COL_AMBER: Color = Color(1.0, 0.5, 0.05)
## Lit windows, and a bus's number and where it goes.
const COL_INSIDE: Color = Color(0.72, 0.8, 0.78)
const COL_BLIND: Color = Color(1.0, 0.55, 0.08)
const COL_BLUE: Color = Color(0.08, 0.25, 1.0)
## What cars get painted. The sports cars' neon underneath is the brighter version of theirs.
const ARR_PAINT: Array[Color] = [Color(0.55, 0.57, 0.6), Color(0.12, 0.13, 0.15), Color(0.75, 0.76, 0.74), Color(0.3, 0.05, 0.05),
	Color(0.07, 0.13, 0.28), Color(0.08, 0.2, 0.17), Color(0.32, 0.29, 0.22), Color(0.2, 0.22, 0.26)]
const ARR_LOUD: Array[Color] = [Color(0.95, 0.35, 0.02), Color(0.1, 0.85, 0.75), Color(0.85, 0.08, 0.5), Color(0.9, 0.8, 0.05), Color(0.35, 0.15, 0.95)]
## And what the ones from the kit do, whose stripes have to show: white, black, olive.
const ARR_STRIPED: Array[Color] = [Color(0.86, 0.86, 0.83), Color(0.03, 0.03, 0.035), Color(0.2, 0.25, 0.19)]


static var _arrRecipes: Array[VehicleRecipe] = []


# ---------------------------------------------------------------- what kinds there are

static func _recipes() -> Array[VehicleRecipe]:
	if _arrRecipes.is_empty():
		for strRecipe: String in STR_RECIPES:
			_arrRecipes.append(load("res://game/kit/recipes/%s.tres" % strRecipe) as VehicleRecipe)
		for resMore: VehicleRecipe in TrafficSettings.load_shared().arrMoreVehicles:
			if resMore != null:
				_arrRecipes.append(resMore)
		for resYours: VehicleRecipe in KitLibrary.in_traffic():
			if not _arrRecipes.has(resYours):
				_arrRecipes.append(resYours)
	return _arrRecipes


## How many kinds there are, with yours.
static func count() -> int:
	return ARR_SIZES.size() + _recipes().size()


## Put together from the kit, so it has stripes.
static func has_recipe(intKind: int) -> bool:
	return intKind >= ARR_SIZES.size()


static func recipe(intKind: int) -> VehicleRecipe:
	return _recipes()[intKind - ARR_SIZES.size()]


static func name_of(intKind: int) -> String:
	return recipe(intKind).strName if has_recipe(intKind) else STR_NAMES[intKind]


## The stripes (CarStripes.Kind) for one of the kit's that comes out at world x, z: its own, or whatever is worn there.
static func stripes_of(intKind: int, fltX: float, fltZ: float) -> int:
	var intOwn: int = recipe(intKind).intStripes
	return intOwn if intOwn != VehicleRecipe.INT_ANY_STRIPES else CarStripes.pick(fltX, fltZ)


## Width, height and length, metres.
static func size_of(intKind: int) -> Vector3:
	return VehicleKit.size(recipe(intKind)) if has_recipe(intKind) else ARR_SIZES[intKind]


static func common_of(intKind: int) -> float:
	return recipe(intKind).fltCommon if has_recipe(intKind) else ARR_COMMON[intKind]


static func weight_of(intKind: int) -> float:
	return recipe(intKind).fltWeight if has_recipe(intKind) else ARR_WEIGHTS[intKind]


## How old it looks: a VehicleRecipe.Era. The ones made here are all of today.
static func era_of(intKind: int) -> int:
	return recipe(intKind).intEra if has_recipe(intKind) else int(VehicleRecipe.Era.CONTEMPORARY)


## Where the ordinary traffic has it: a VehicleRecipe.Where.
static func where_of(intKind: int) -> int:
	return recipe(intKind).intWhere if has_recipe(intKind) else int(VehicleRecipe.Where.ANYWHERE)


## Whether the "Road vehicles" option (GameSettings.intVehicleEra) lets it out.
static func is_wanted(intKind: int) -> bool:
	return GameSettings.intVehicleEra == 0 or era_of(intKind) == GameSettings.intVehicleEra - 1


## An ordinary car, as common as each is, from the era the option asks for. bolWilds: outside the city, where the desert vehicles are too.
static func pick_common(bolWilds: bool) -> int:
	return _pick(VehicleRecipe.Where.ANYWHERE, bolWilds)


## A truck that only highways have room for, or -1 if none is about: only old or present-day vehicles are wanted, or, with every era
## mixed, half the time (then it's an articulated lorry).
static func pick_highway_truck() -> int:
	return -1 if GameSettings.intVehicleEra == 0 and randf() < 0.5 else _pick(VehicleRecipe.Where.HIGHWAYS, false)


## One of arrKinds (a TrafficBand's) from the era the option asks for, or -1 if it has none.
static func pick_of(arrKinds: Array) -> int:
	var arrWanted: Array = arrKinds.filter(is_wanted)
	return -1 if arrWanted.is_empty() else arrWanted[randi() % arrWanted.size()]


## One for that VehicleRecipe.Where, and with bolWilds those for the wilds as well. -1 if there is none.
static func _pick(intFor: int, bolWilds: bool) -> int:
	var arrFrom: Array[int] = []
	var fltTotal: float = 0.0
	for intKind: int in range(count()):
		if common_of(intKind) > 0.0 and (where_of(intKind) == intFor or (bolWilds and where_of(intKind) == VehicleRecipe.Where.WILDS)) and is_wanted(intKind):
			arrFrom.append(intKind)
			fltTotal += common_of(intKind)
	var fltPick: float = randf() * fltTotal
	for intKind: int in arrFrom:
		fltPick -= common_of(intKind)
		if fltPick <= 0.0:
			return intKind
	return -1 if arrFrom.is_empty() else arrFrom[-1]


# ---------------------------------------------------------------- the models

## bolLeft: for a city where traffic keeps left (a bus has its doors on the kerb side).
## The ones from the kit are made by VehicleKit.
static func make(intKind: int, bolLeft: bool = false) -> ArrayMesh:
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	objTool.set_smooth_group(-1) # Flat faces.
	if has_recipe(intKind):
		var mshKit: ArrayMesh = VehicleKit.mesh(recipe(intKind), null)
		add_pool(mshKit, intKind)
		return mshKit
	var vc3Size: Vector3 = ARR_SIZES[intKind]
	var fltW: float = vc3Size.x
	var fltEnd: float = vc3Size.z * 0.5
	match intKind:
		Kind.SALOON, Kind.POLICE:
			_car(objTool, vc3Size, 0.9, -0.45, 1.35, 0.35)
			if intKind == Kind.POLICE:
				_box(objTool, Vector3(0.0, 0.62, 0.0), Vector3(fltW + 0.03, 0.3, 1.9), Color(0.85, 0.86, 0.88), Part.FIXED)
				_box(objTool, Vector3(-0.36, 1.56, 0.2), Vector3(0.62, 0.15, 0.26), COL_BLUE, Part.BLUE)
				_box(objTool, Vector3(0.36, 1.56, 0.2), Vector3(0.62, 0.15, 0.26), COL_TAIL, Part.RED)
		Kind.HATCHBACK:
			_car(objTool, vc3Size, 0.95, -0.45, 1.75, 0.2)
		Kind.SPORTS:
			_car(objTool, vc3Size, 0.74, -0.2, 1.5, 0.75)
			_box(objTool, Vector3(0.0, 1.02, fltEnd - 0.2), Vector3(fltW * 0.94, 0.05, 0.32), COL_TRIM, Part.FIXED)
			for fltSide: float in [-1.0, 1.0]:
				_box(objTool, Vector3(fltSide * 0.6, 0.88, fltEnd - 0.2), Vector3(0.05, 0.26, 0.2), COL_TRIM, Part.FIXED)
				_box(objTool, Vector3(fltSide * (fltW * 0.5 + 0.005), 0.2, 0.0), Vector3(0.03, 0.05, 2.3), Color.WHITE, Part.UNDERGLOW)
			_box(objTool, Vector3(0.0, 0.17, 0.0), Vector3(fltW * 0.8, 0.02, 3.4), Color.WHITE, Part.UNDERGLOW)
		Kind.VAN:
			_box(objTool, Vector3(0.0, 1.26, 0.45), Vector3(fltW, 1.84, 4.3), Color.WHITE, Part.PAINT)
			_box(objTool, Vector3(0.0, 0.78, -2.1), Vector3(fltW * 0.98, 0.88, 1.0), Color.WHITE, Part.PAINT)
			_slope(objTool, fltW * 0.94, 1.22, -2.35, 2.05, -1.7, COL_GLASS)
			_box(objTool, Vector3(0.0, 1.62, -1.25), Vector3(fltW + 0.02, 0.5, 0.75), COL_GLASS, Part.FIXED)
			_wheels(objTool, fltW, 0.37, 1.65)
			_lamps(objTool, fltW, fltEnd, 0.85, 1.05)
		Kind.TRUCK:
			_box(objTool, Vector3(0.0, 1.5, -2.85), Vector3(fltW * 0.96, 1.9, 1.8), Color.WHITE, Part.PAINT)
			_box(objTool, Vector3(0.0, 1.95, -3.72), Vector3(fltW * 0.88, 0.75, 0.1), COL_GLASS, Part.FIXED)
			_box(objTool, Vector3(0.0, 0.62, 0.3), Vector3(1.0, 0.3, 6.6), COL_TRIM, Part.FIXED)
			_box(objTool, Vector3(0.0, 1.95, 0.95), Vector3(fltW, 2.3, 5.6), COL_CARGO, Part.FIXED)
			_box(objTool, Vector3(0.0, 1.9, 0.95), Vector3(fltW + 0.02, 0.35, 5.0), Color.WHITE, Part.PAINT)
			_wheels(objTool, fltW, 0.46, 2.45)
			_lamps(objTool, fltW, fltEnd, 0.75, 0.75)
		Kind.MOTORBIKE:
			for fltZ: float in [-0.72, 0.72]:
				_box(objTool, Vector3(0.0, 0.32, fltZ), Vector3(0.14, 0.64, 0.45), COL_TYRE, Part.FIXED)
				_box(objTool, Vector3(0.0, 0.32, fltZ), Vector3(0.13, 0.45, 0.64), COL_TYRE, Part.FIXED)
			_box(objTool, Vector3(0.0, 0.62, 0.0), Vector3(0.3, 0.42, 1.2), Color.WHITE, Part.PAINT)
			_box(objTool, Vector3(0.0, 0.92, -0.55), Vector3(0.36, 0.3, 0.3), Color.WHITE, Part.PAINT)
			_box(objTool, Vector3(0.0, 0.88, 0.42), Vector3(0.26, 0.1, 0.8), COL_TRIM, Part.FIXED)
			_box(objTool, Vector3(0.0, 1.05, -0.45), Vector3(0.7, 0.05, 0.05), COL_TRIM, Part.FIXED)
			# The rider.
			_box(objTool, Vector3(0.0, 1.2, 0.18), Vector3(0.42, 0.6, 0.32), COL_SKIN, Part.FIXED)
			_box(objTool, Vector3(0.0, 1.62, 0.05), Vector3(0.27, 0.28, 0.3), Color.WHITE, Part.PAINT)
			for fltSide: float in [-1.0, 1.0]:
				_box(objTool, Vector3(fltSide * 0.23, 0.72, 0.05), Vector3(0.14, 0.55, 0.4), COL_SKIN, Part.FIXED)
				_box(objTool, Vector3(fltSide * 0.28, 1.2, -0.15), Vector3(0.1, 0.12, 0.62), COL_SKIN, Part.FIXED)
				var intPart: int = Part.LEFT if fltSide < 0.0 else Part.RIGHT
				_box(objTool, Vector3(fltSide * 0.2, 0.86, 1.0), Vector3(0.07, 0.07, 0.05), COL_AMBER, intPart)
			_box(objTool, Vector3(0.0, 0.92, -0.72), Vector3(0.24, 0.18, 0.06), COL_HEADLIGHT, Part.HEADLIGHT)
			_box(objTool, Vector3(0.0, 0.86, 1.02), Vector3(0.22, 0.09, 0.05), COL_TAIL, Part.TAIL)
		Kind.BUS:
			_bus(objTool, vc3Size, -1.0 if bolLeft else 1.0)
		Kind.LORRY:
			_lorry(objTool, vc3Size)
		Kind.TRAILER:
			_trailer(objTool, vc3Size)
	objTool.generate_normals()
	var mshOut: ArrayMesh = objTool.commit()
	add_pool(mshOut, intKind)
	return mshOut


## Adds the surface with the light on the road: a fan ahead, bright by the car and gone at the far end. A trailer
## has it too, but dark.
static func add_pool(mshOut: ArrayMesh, intKind: int) -> void:
	var fltW: float = size_of(intKind).x
	var fltEnd: float = size_of(intKind).z * 0.5
	var objPool: SurfaceTool = SurfaceTool.new()
	objPool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fltNear: float = fltW * 0.4
	for arrBand: Array in [[0.0, 0.0, 3.0, 1.0], [3.0, 1.0, 13.0, 0.0]]:
		var fltZ0: float = -fltEnd - float(arrBand[0])
		var fltZ1: float = -fltEnd - float(arrBand[2])
		var fltX0: float = fltNear + float(arrBand[0]) * 0.2
		var fltX1: float = fltNear + float(arrBand[2]) * 0.2
		# Across: dark, bright, bright, dark.
		for intK: int in range(3):
			var arrAcross: Array[float] = [-1.0, -0.45, 0.45, 1.0]
			var arrBright: Array[float] = [0.0, 1.0, 1.0, 0.0]
			for arrCorner: Array in [[intK, 0], [intK, 1], [intK + 1, 1], [intK, 0], [intK + 1, 1], [intK + 1, 0]]:
				var bolFar: bool = arrCorner[1] == 1
				var fltBright: float = 0.0 if intKind == Kind.TRAILER else arrBright[arrCorner[0]] * float(arrBand[3] if bolFar else arrBand[1])
				objPool.set_uv(Vector2(float(Part.POOL), 0.0))
				objPool.set_normal(Vector3.UP)
				objPool.set_color(Color(fltBright, fltBright, fltBright))
				objPool.add_vertex(Vector3(arrAcross[arrCorner[0]] * (fltX1 if bolFar else fltX0), 0.1, fltZ1 if bolFar else fltZ0))
	objPool.commit(mshOut)


## Lit inside, with its doors on fltDoors: 1 the right, -1 the left.
static func _bus(objTool: SurfaceTool, vc3Size: Vector3, fltDoors: float) -> void:
	var fltW: float = vc3Size.x
	var fltEnd: float = vc3Size.z * 0.5
	_box(objTool, Vector3(0.0, 0.78, 0.0), Vector3(fltW, 0.86, vc3Size.z - 0.1), Color.WHITE, Part.PAINT)
	_box(objTool, Vector3(0.0, 0.4, 0.0), Vector3(fltW * 0.97, 0.2, vc3Size.z), COL_TRIM, Part.FIXED)
	# The lit inside shows between the pillars.
	_box(objTool, Vector3(0.0, 1.75, 0.0), Vector3(fltW - 0.1, 1.1, vc3Size.z - 0.25), COL_INSIDE, Part.INSIDE)
	for intK: int in range(8):
		_box(objTool, Vector3(0.0, 1.75, lerpf(-fltEnd + 0.12, fltEnd - 0.15, float(intK) / 7.0)), Vector3(fltW - 0.01, 1.1, 0.16), COL_TRIM, Part.FIXED)
	_box(objTool, Vector3(0.0, 2.6, 0.0), Vector3(fltW, 0.62, vc3Size.z - 0.1), Color.WHITE, Part.PAINT)
	_box(objTool, Vector3(0.0, 3.03, 0.8), Vector3(fltW * 0.7, 0.24, 5.0), COL_TRIM, Part.FIXED)
	# The windscreen, darker, with the number and where it goes over it.
	_box(objTool, Vector3(0.0, 1.62, -fltEnd + 0.05), Vector3(fltW * 0.92, 1.36, 0.08), COL_GLASS, Part.FIXED)
	_box(objTool, Vector3(0.0, 2.6, -fltEnd + 0.03), Vector3(fltW * 0.84, 0.4, 0.06), COL_SKIN, Part.FIXED)
	_box(objTool, Vector3(-0.72, 2.6, -fltEnd), Vector3(0.36, 0.22, 0.04), COL_BLIND, Part.BLIND)
	for intK: int in range(5):
		_box(objTool, Vector3(-0.25 + float(intK) * 0.24, 2.6, -fltEnd), Vector3(0.17, 0.16, 0.04), COL_BLIND, Part.BLIND)
	_box(objTool, Vector3(0.45, 2.6, fltEnd), Vector3(0.4, 0.24, 0.04), COL_BLIND, Part.BLIND)
	# Doors on the kerb side.
	for fltAt: float in [-fltEnd + 1.3, 0.9]:
		_box(objTool, Vector3(fltDoors * fltW * 0.5, 1.4, fltAt), Vector3(0.05, 2.0, 1.25), COL_TRIM, Part.FIXED)
		for fltLeaf: float in [-0.3, 0.3]:
			_box(objTool, Vector3(fltDoors * (fltW * 0.5 + 0.01), 1.5, fltAt + fltLeaf), Vector3(0.05, 1.6, 0.46), COL_INSIDE, Part.INSIDE)
	for fltX: float in [-fltW * 0.5 + 0.13, fltW * 0.5 - 0.13]:
		for fltAt: float in [-3.3, 3.2]:
			_wheel(objTool, fltX, 0.48, fltAt)
	for fltSide: float in [-1.0, 1.0]:
		_box(objTool, Vector3(fltSide * (fltW * 0.5 + 0.12), 2.1, -fltEnd - 0.05), Vector3(0.16, 0.42, 0.1), COL_TRIM, Part.FIXED)
	_lamps(objTool, fltW, fltEnd, 0.75, 0.95)


## The front of an articulated lorry: the cab over the engine, and the frame its trailer rests on.
static func _lorry(objTool: SurfaceTool, vc3Size: Vector3) -> void:
	var fltW: float = vc3Size.x
	var fltEnd: float = vc3Size.z * 0.5
	_box(objTool, Vector3(0.0, 1.75, -fltEnd + 1.15), Vector3(fltW, 2.3, 2.2), Color.WHITE, Part.PAINT)
	_box(objTool, Vector3(0.0, 3.2, -fltEnd + 1.3), Vector3(fltW * 0.9, 0.75, 1.8), Color.WHITE, Part.PAINT)
	_box(objTool, Vector3(0.0, 2.25, -fltEnd + 0.04), Vector3(fltW * 0.9, 0.85, 0.08), COL_GLASS, Part.FIXED)
	_box(objTool, Vector3(0.0, 2.25, -fltEnd + 0.85), Vector3(fltW + 0.02, 0.75, 0.85), COL_GLASS, Part.FIXED)
	_box(objTool, Vector3(0.0, 1.15, -fltEnd + 0.03), Vector3(fltW * 0.6, 0.75, 0.08), COL_TRIM, Part.FIXED)
	_box(objTool, Vector3(0.0, 0.5, -fltEnd + 0.5), Vector3(fltW * 0.98, 0.45, 0.95), COL_TRIM, Part.FIXED)
	_box(objTool, Vector3(0.0, 0.82, 0.9), Vector3(1.0, 0.28, 4.1), COL_TRIM, Part.FIXED)
	_box(objTool, Vector3(0.0, 1.03, FLT_HITCH), Vector3(1.1, 0.14, 1.1), COL_TRIM, Part.FIXED)
	# A row of marker lamps along the top.
	for intK: int in range(5):
		_box(objTool, Vector3((float(intK) - 2.0) * 0.42, 3.62, -fltEnd + 0.5), Vector3(0.16, 0.07, 0.07), COL_BLIND, Part.BLIND)
	for fltSide: float in [-1.0, 1.0]:
		_box(objTool, Vector3(fltSide * (fltW * 0.5 - 0.35), 0.72, 0.1), Vector3(0.6, 0.5, 1.0), Color(0.4, 0.41, 0.43), Part.FIXED)
		_box(objTool, Vector3(fltSide * (fltW * 0.5 + 0.14), 2.3, -fltEnd + 0.12), Vector3(0.18, 0.65, 0.12), COL_TRIM, Part.FIXED)
		_wheel(objTool, fltSide * (fltW * 0.5 - 0.14), 0.5, -fltEnd + 1.25)
		for fltAt: float in [1.2, 2.3]:
			_wheel(objTool, fltSide * (fltW * 0.5 - 0.14), 0.5, fltAt)
	_lamps(objTool, fltW, fltEnd, 0.85, 0.8)


## Its trailer: a long box on three axles, marker lamps along its sides.
static func _trailer(objTool: SurfaceTool, vc3Size: Vector3) -> void:
	var fltW: float = vc3Size.x
	var fltEnd: float = vc3Size.z * 0.5
	_box(objTool, Vector3(0.0, 2.6, 0.0), Vector3(fltW, 2.8, vc3Size.z - 0.06), COL_CARGO, Part.FIXED)
	_box(objTool, Vector3(0.0, 2.75, 0.0), Vector3(fltW + 0.02, 0.8, vc3Size.z - 1.2), Color.WHITE, Part.PAINT)
	_box(objTool, Vector3(0.0, 1.12, 0.3), Vector3(1.0, 0.18, vc3Size.z - 1.2), COL_TRIM, Part.FIXED)
	# The doors at the back.
	for fltSide: float in [-1.0, 1.0]:
		_box(objTool, Vector3(fltSide * fltW * 0.24, 2.6, fltEnd - 0.02), Vector3(fltW * 0.45, 2.55, 0.05), COL_CARGO.darkened(0.25), Part.FIXED)
		_box(objTool, Vector3(fltSide * 0.12, 2.6, fltEnd + 0.01), Vector3(0.05, 2.4, 0.04), COL_TRIM, Part.FIXED)
		_box(objTool, Vector3(fltSide * 0.8, 0.62, -1.6), Vector3(0.14, 0.95, 0.14), COL_TRIM, Part.FIXED)
		for fltAt: float in [-1.15, 0.0, 1.15]:
			_wheel(objTool, fltSide * (fltW * 0.5 - 0.16), 0.5, FLT_TRAILER_WHEELS + fltAt)
		for intK: int in range(4):
			_box(objTool, Vector3(fltSide * (fltW * 0.5 + 0.01), 1.27, lerpf(-fltEnd + 0.6, fltEnd - 1.2, float(intK) / 3.0)), Vector3(0.04, 0.08, 0.16), COL_BLIND, Part.BLIND)
		var intPart: int = Part.LEFT if fltSide < 0.0 else Part.RIGHT
		_box(objTool, Vector3(fltSide * 0.85, 0.98, fltEnd), Vector3(0.42, 0.14, 0.06), COL_TAIL, Part.TAIL)
		_box(objTool, Vector3(fltSide * (fltW * 0.5 - 0.09), 0.98, fltEnd), Vector3(0.14, 0.14, 0.06), COL_AMBER, intPart)
	_box(objTool, Vector3(0.0, 0.72, fltEnd - 0.05), Vector3(fltW * 0.95, 0.12, 0.08), COL_TRIM, Part.FIXED)


## A car: a body up to fltWaist, and a glass cabin with a painted roof from fltFront to fltBack along
## it, its windscreen leaning back by fltLean.
static func _car(objTool: SurfaceTool, vc3Size: Vector3, fltWaist: float, fltFront: float, fltBack: float, fltLean: float) -> void:
	var fltW: float = vc3Size.x
	var fltEnd: float = vc3Size.z * 0.5
	_box(objTool, Vector3(0.0, (fltWaist + 0.24) * 0.5, 0.0), Vector3(fltW, fltWaist - 0.24, vc3Size.z - 0.1), Color.WHITE, Part.PAINT)
	_box(objTool, Vector3(0.0, 0.34, 0.0), Vector3(fltW * 0.96, 0.2, vc3Size.z), COL_TRIM, Part.FIXED)
	_box(objTool, Vector3(0.0, (fltWaist + vc3Size.y) * 0.5 - 0.03, (fltFront + fltBack) * 0.5), Vector3(fltW * 0.86, vc3Size.y - fltWaist - 0.06, fltBack - fltFront), COL_GLASS, Part.FIXED)
	_slope(objTool, fltW * 0.86, fltWaist, fltFront - fltLean - 0.25, vc3Size.y - 0.06, fltFront, COL_GLASS)
	_slope(objTool, fltW * 0.86, fltWaist, fltBack + fltLean * 0.7 + 0.1, vc3Size.y - 0.06, fltBack, COL_GLASS)
	_box(objTool, Vector3(0.0, vc3Size.y - 0.03, (fltFront + fltBack) * 0.5), Vector3(fltW * 0.86, 0.06, fltBack - fltFront), Color.WHITE, Part.PAINT)
	_wheels(objTool, fltW, 0.33, fltEnd - 0.85)
	_lamps(objTool, fltW, fltEnd, fltWaist - 0.2, fltWaist - 0.2)


static func _wheels(objTool: SurfaceTool, fltW: float, fltR: float, fltZ: float) -> void:
	for fltX: float in [-fltW * 0.5 + 0.1, fltW * 0.5 - 0.1]:
		for fltAt: float in [-fltZ, fltZ]:
			_wheel(objTool, fltX, fltR, fltAt)


## Two boxes make an eight-sided wheel, near enough.
static func _wheel(objTool: SurfaceTool, fltX: float, fltR: float, fltAt: float) -> void:
	_box(objTool, Vector3(fltX, fltR, fltAt), Vector3(0.24, fltR * 2.0, fltR * 1.1), COL_TYRE, Part.FIXED)
	_box(objTool, Vector3(fltX, fltR, fltAt), Vector3(0.24, fltR * 1.1, fltR * 2.0), COL_TYRE, Part.FIXED)


static func _lamps(objTool: SurfaceTool, fltW: float, fltEnd: float, fltFrontY: float, fltBackY: float) -> void:
	for fltSide: float in [-1.0, 1.0]:
		var intPart: int = Part.LEFT if fltSide < 0.0 else Part.RIGHT
		_box(objTool, Vector3(fltSide * fltW * 0.34, fltFrontY, -fltEnd), Vector3(0.36, 0.15, 0.06), COL_HEADLIGHT, Part.HEADLIGHT)
		_box(objTool, Vector3(fltSide * fltW * 0.34, fltBackY, fltEnd), Vector3(0.36, 0.13, 0.06), COL_TAIL, Part.TAIL)
		_box(objTool, Vector3(fltSide * (fltW * 0.5 - 0.04), fltFrontY, -fltEnd + 0.04), Vector3(0.11, 0.11, 0.1), COL_AMBER, intPart)
		_box(objTool, Vector3(fltSide * (fltW * 0.5 - 0.04), fltBackY, fltEnd - 0.04), Vector3(0.11, 0.11, 0.1), COL_AMBER, intPart)


static func _box(objTool: SurfaceTool, vc3At: Vector3, vc3Size: Vector3, colIn: Color, intPart: int) -> void:
	var vc3H: Vector3 = vc3Size * 0.5
	for vc3N: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var vc3U: Vector3 = Vector3(vc3N.y, vc3N.z, vc3N.x)
		var vc3V: Vector3 = vc3N.cross(vc3U)
		_quad(objTool, vc3At + (vc3N - vc3U - vc3V) * vc3H, vc3At + (vc3N - vc3U + vc3V) * vc3H,
			vc3At + (vc3N + vc3U + vc3V) * vc3H, vc3At + (vc3N + vc3U - vc3V) * vc3H, colIn, intPart)


## A leaning window right across a car, from (fltY0, fltZ0) up to (fltY1, fltZ1), with its two sides.
static func _slope(objTool: SurfaceTool, fltW: float, fltY0: float, fltZ0: float, fltY1: float, fltZ1: float, colIn: Color) -> void:
	var fltX: float = fltW * 0.5
	var fltTurn: float = 1.0 if fltZ0 < fltZ1 else -1.0
	_quad(objTool, Vector3(fltX * fltTurn, fltY0, fltZ0), Vector3(fltX * fltTurn, fltY1, fltZ1), Vector3(-fltX * fltTurn, fltY1, fltZ1), Vector3(-fltX * fltTurn, fltY0, fltZ0), colIn, Part.FIXED)
	for fltSide: float in [-1.0, 1.0]:
		var arrSide: Array[Vector3] = [Vector3(fltX * fltSide, fltY0, fltZ0), Vector3(fltX * fltSide, fltY0, fltZ1), Vector3(fltX * fltSide, fltY1, fltZ1)]
		if fltSide * fltTurn > 0.0:
			arrSide.reverse()
		for vc3P: Vector3 in arrSide:
			objTool.set_color(colIn)
			objTool.set_uv(Vector2(float(Part.FIXED), 0.0))
			objTool.add_vertex(vc3P)


static func _quad(objTool: SurfaceTool, vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3D: Vector3, colIn: Color, intPart: int) -> void:
	for vc3P: Vector3 in [vc3A, vc3B, vc3C, vc3A, vc3C, vc3D]:
		objTool.set_color(colIn)
		objTool.set_uv(Vector2(float(intPart), 0.0))
		objTool.add_vertex(vc3P)
