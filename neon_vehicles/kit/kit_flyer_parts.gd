class_name KitFlyerParts
extends RefCounted
## The parts of the vehicle kit (VehicleKit) that only flying craft use, after Jyve's pictures: fans, rotors, thrusters, arms and wings,
## tail fins, landing gear, lamps, cargo, markings, empty mounting points and weapons. Their hulls are in KitFlyer.
##
## As in KitParts: made for the RIGHT-hand side, facing -Z, with the origin where it is fixed on, and the mount places and stretches it.
## Sizes are the same within a kind, so any of a kind fits wherever another does: a fan is 1 m in radius, a thruster 0.5 m in radius and
## 2 m long, an arm 1 m long from the hull out to its tip, landing gear 1 m high, a tail fin 1 m high. Colours are letters, see Shapes.letter_colour().

const STR_PARTS: String = "fan_cowled,fan_open,fan_tucked,rotor_main,rotor_twin,rotor_tail,thruster_round,thruster_square,thruster_slim,rocket_engine,lift_jet,arm_strut,arm_beam,arm_wing,arm_wing_swept,tailfin_tall,tailfin_swept,tailfin_plate,gear_leg,gear_foot,gear_skid,lamp_row,searchlight,beacons_air,beacons_white,running_light,hatch,hardpoint,cargo_pod,cargo_stack,container,crane_sling,marking_bands,marking_teeth,marking_hexagon,marking_pulse,gun_chin,gun_pod,missile_rack"
## What only police and security craft may have (FlyerCheck).
const STR_WEAPONS: Array[String] = ["gun_", "missile", "turret"]


static func names() -> PackedStringArray:
	return STR_PARTS.split(",")


## Adds a part to a mesh. False if it isn't one of these.
static func build(objTool: SurfaceTool, strPart: String) -> bool:
	if not names().has(strPart):
		return false
	match strPart.get_slice("_", 0):
		"fan", "rotor":
			_blades(objTool, strPart)
		"thruster", "rocket", "lift":
			_thruster(objTool, strPart)
		"arm":
			_arm(objTool, strPart)
		"tailfin":
			_tailfin(objTool, strPart)
		"gear":
			_gear(objTool, strPart)
		"marking":
			_marking(objTool, strPart)
		"gun", "missile":
			_weapon(objTool, strPart)
		"cargo", "container", "crane":
			_cargo(objTool, strPart)
		_:
			_small(objTool, strPart)
	return true


static func _box(objTool: SurfaceTool, strCode: String, vc3At: Vector3, vc3Size: Vector3) -> void:
	KitParts.box(objTool, vc3At, vc3Size, Shapes.letter_colour(strCode), Shapes.letter_part(strCode))


static func _turned(objTool: SurfaceTool, strCode: String, basTurn: Basis, vc3At: Vector3, vc3Size: Vector3) -> void:
	KitParts.turned_box(objTool, Transform3D(basTurn, vc3At), Vector3.ZERO, vc3Size, Shapes.letter_colour(strCode), Shapes.letter_part(strCode))


static func _bar(objTool: SurfaceTool, strCode: String, vc3A: Vector3, vc3B: Vector3, fltThick: float) -> void:
	KitParts.bar(objTool, vc3A, vc3B, fltThick, Shapes.letter_colour(strCode), Shapes.letter_part(strCode))


## Something round along the z axis of trnAt.
static func _round(objTool: SurfaceTool, trnAt: Transform3D, arrProfile: Array, intSides: int = 16) -> void:
	KitFlyer.lathe(objTool, trnAt, arrProfile, intSides)


## Something round standing up: the front of its profile is its top.
static func _standing(vc3At: Vector3 = Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, PI * 0.5), vc3At)


## Blades round the y axis, each tilted a little. They turn in the air (TrafficModels.Part.SPIN).
static func _propeller(objTool: SurfaceTool, intBlades: int, fltFrom: float, fltTo: float, fltWide: float, fltY: float, strCode: String = "t") -> void:
	for intK: int in range(intBlades):
		var basTurn: Basis = Basis(Vector3.UP, TAU * (float(intK) + 0.25) / float(intBlades)) * Basis(Vector3.RIGHT, 0.22)
		var vc3Mid: Vector3 = basTurn * Vector3((fltFrom + fltTo) * 0.5, 0.0, 0.0) + Vector3(0.0, fltY, 0.0)
		KitParts.turned_box(objTool, Transform3D(basTurn, vc3Mid), Vector3.ZERO, Vector3(fltTo - fltFrom, 0.015, fltWide), Shapes.letter_colour(strCode), TrafficModels.Part.SPIN)


# ---------------------------------------------------------------- what keeps it up

static func _blades(objTool: SurfaceTool, strPart: String) -> void:
	match strPart:
		"fan_cowled":
			# A ring with lamps on its front, a hub on four stays, and the blades inside.
			_round(objTool, _standing(), [[0.2, 0.8, "t"], [-0.17, 0.82, "m"], [-0.22, 0.9, "p"], [-0.08, 1.0, "p"], [0.12, 0.99, "t"], [0.2, 0.9, "t"], [0.2, 0.8]], 20)
			_round(objTool, _standing(), [[-0.16, 0.0, "m"], [-0.12, 0.13, "t"], [0.16, 0.12, "t"], [0.24, 0.0]], 10)
			_propeller(objTool, 6, 0.1, 0.78, 0.17, 0.02)
			for intK: int in range(2):
				_turned(objTool, "t", Basis(Vector3.UP, PI * (0.25 + 0.5 * float(intK))), Vector3(0.0, -0.13, 0.0), Vector3(1.66, 0.04, 0.05))
			for fltX: float in [-0.32, -0.11, 0.11, 0.32]:
				_box(objTool, "h", Vector3(fltX, 0.0, -0.99 + absf(fltX) * 0.12), Vector3(0.11, 0.09, 0.06))
		"fan_open":
			# A motor pod with bare blades on top of it.
			_round(objTool, _standing(), [[-0.34, 0.0, "m"], [-0.26, 0.1, "t"], [-0.16, 0.12, "p"], [0.2, 0.15, "p"], [0.42, 0.08, "t"], [0.46, 0.0]], 10)
			_propeller(objTool, 5, 0.08, 1.0, 0.14, 0.22)
		"fan_tucked":
			# For a smooth hull: the ring is squared off and in the paint.
			_round(objTool, _standing(), [[0.14, 0.78, "t"], [-0.12, 0.78, "m"], [-0.15, 0.82, "p"], [-0.1, 1.0, "p"], [0.08, 1.0, "p"], [0.16, 0.86, "l"], [0.16, 0.82, "t"], [0.14, 0.78]], 8)
			_round(objTool, _standing(), [[-0.1, 0.0, "t"], [-0.08, 0.14, "t"], [0.12, 0.1, "t"], [0.12, 0.0]], 8)
			_propeller(objTool, 7, 0.1, 0.76, 0.16, 0.0)
		"rotor_main", "rotor_twin":
			_round(objTool, _standing(Vector3(0.0, 0.2, 0.0)), [[-0.2, 0.0, "m"], [-0.18, 0.045, "m"], [0.05, 0.05, "t"], [0.12, 0.1, "t"], [0.2, 0.11, "t"], [0.2, 0.0]], 10)
			_box(objTool, "m", Vector3(0.0, 0.33, 0.0), Vector3(0.16, 0.03, 0.16))
			_propeller(objTool, 5, 0.03, 1.0, 0.06, 0.34)
			if strPart == "rotor_twin":
				_box(objTool, "m", Vector3(0.0, 0.5, 0.0), Vector3(0.05, 0.3, 0.05))
				_propeller(objTool, 5, 0.03, 1.0, 0.06, 0.62)
		"rotor_tail":
			var basSide: Basis = Basis(Vector3.BACK, -PI * 0.5)
			_round(objTool, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO), [[-0.2, 0.0, "m"], [-0.18, 0.1, "m"], [0.1, 0.12, "t"], [0.1, 0.0]], 8)
			for intK: int in range(4):
				var basBlade: Basis = Basis(Vector3.RIGHT, TAU * (float(intK) + 0.5) / 4.0) * Basis(Vector3.UP, 0.25)
				KitParts.turned_box(objTool, Transform3D(basBlade * basSide, Basis(Vector3.RIGHT, TAU * (float(intK) + 0.5) / 4.0) * Vector3(0.1, 0.52, 0.0)), Vector3.ZERO, Vector3(0.94, 0.02, 0.17), Shapes.letter_colour("a" if intK % 2 == 0 else "t"), TrafficModels.Part.SPIN_SIDE)


static func _thruster(objTool: SurfaceTool, strPart: String) -> void:
	match strPart:
		"thruster_round":
			# A big intake in front with a fan in it, a painted barrel, ribs, and fire behind.
			_round(objTool, Transform3D.IDENTITY, [[-0.72, 0.0, "m"], [-0.6, 0.12, "r"], [-0.62, 0.38, "t"], [-0.95, 0.42, "m"], [-1.0, 0.46, "m"], [-0.86, 0.5, "p"], [-0.3, 0.5, "a"], [-0.12, 0.5, "p"], [0.2, 0.47, "t"],
				[0.24, 0.42, "m"], [0.42, 0.42, "t"], [0.46, 0.46, "t"], [0.62, 0.45, "m"], [1.0, 0.33, "m"], [0.98, 0.28, "r"], [0.72, 0.24, "f"], [0.72, 0.0]])
			for intK: int in range(8):
				var basTurn: Basis = Basis(Vector3.BACK, TAU * float(intK) / 8.0)
				_turned(objTool, "m", basTurn * Basis(Vector3.UP, 0.5), basTurn * Vector3(0.0, 0.25, -0.66), Vector3(0.09, 0.27, 0.015))
			_box(objTool, "t", Vector3(0.0, 0.5, -0.1), Vector3(0.16, 0.08, 0.7))
		"thruster_square":
			KitFlyer.loft(objTool, [[-1.0, -0.36, 0.0, 0.36, 0.42, 0.46, 0.42, "p"], [-0.2, -0.42, 0.0, 0.42, 0.44, 0.5, 0.44, "a"], [0.1, -0.42, 0.0, 0.42, 0.44, 0.5, 0.44, "t"], [0.6, -0.34, 0.0, 0.34, 0.38, 0.42, 0.38, "m"], [1.0, -0.22, 0.0, 0.22, 0.34, 0.36, 0.34]], 0.0, "p")
			_box(objTool, "r", Vector3(0.0, 0.0, -0.99), Vector3(0.74, 0.58, 0.04))
			for fltY: float in [-0.18, 0.0, 0.18]:
				_box(objTool, "m", Vector3(0.0, fltY, -1.01), Vector3(0.74, 0.03, 0.04))
			_box(objTool, "f", Vector3(0.0, 0.0, 0.99), Vector3(0.56, 0.32, 0.03))
		"thruster_slim":
			# For the tips of arms: it can stand up or lie down.
			_round(objTool, Transform3D.IDENTITY, [[-0.86, 0.0, "r"], [-0.86, 0.24, "r"], [-1.0, 0.28, "m"], [-0.9, 0.34, "p"], [-0.2, 0.38, "p"], [-0.1, 0.42, "t"], [0.1, 0.42, "a"], [0.2, 0.36, "p"], [0.6, 0.32, "m"], [1.0, 0.22, "m"], [0.98, 0.18, "r"], [0.8, 0.16, "f"], [0.8, 0.0]], 12)
			_box(objTool, "t", Vector3(0.0, 0.0, 0.0), Vector3(0.92, 0.16, 0.26))
		"rocket_engine":
			# Bare metal, fixed on by its front end.
			_round(objTool, Transform3D.IDENTITY, [[-0.05, 0.0, "t"], [-0.05, 0.38, "t"], [0.08, 0.44, "m"], [0.2, 0.44, "t"], [0.26, 0.4, "m"], [0.5, 0.42, "a"], [0.56, 0.42, "m"], [0.95, 0.4, "t"], [1.02, 0.36, "t"], [1.2, 0.34, "t"], [1.3, 0.24, "m"],
				[1.45, 0.3, "m"], [1.9, 0.42, "m"], [1.88, 0.38, "t"], [1.5, 0.24, "f"], [1.5, 0.0]])
			for intK: int in range(4):
				var fltTurn: float = TAU * (float(intK) + 0.5) / 4.0
				_bar(objTool, "t" if intK % 2 == 0 else "m", Vector3(cos(fltTurn) * 0.45, sin(fltTurn) * 0.45, 0.05), Vector3(cos(fltTurn) * 0.4, sin(fltTurn) * 0.4, 1.25), 0.09)
		"lift_jet":
			# Under the belly, blowing down.
			_round(objTool, _standing(), [[-0.06, 0.0, "t"], [-0.06, 0.36, "t"], [0.1, 0.36, "m"], [0.24, 0.3, "m"], [0.23, 0.26, "f"], [0.12, 0.2, "f"], [0.12, 0.0]], 12)


# ---------------------------------------------------------------- arms, wings and fins

static func _arm(objTool: SurfaceTool, strPart: String) -> void:
	match strPart:
		"arm_strut":
			_bar(objTool, "t", Vector3(-0.05, 0.0, -0.14), Vector3(1.0, 0.0, -0.05), 0.09)
			_bar(objTool, "t", Vector3(-0.05, 0.0, 0.14), Vector3(1.0, 0.0, 0.05), 0.09)
			_bar(objTool, "m", Vector3(0.0, -0.1, 0.0), Vector3(1.0, -0.02, 0.0), 0.06)
		"arm_beam":
			KitFlyer.prism(objTool, Transform3D.IDENTITY, [Vector2(-0.05, -0.24), Vector2(0.55, -0.2), Vector2(1.0, -0.13), Vector2(1.0, 0.13), Vector2(0.55, 0.2), Vector2(-0.05, 0.24)], -0.1, 0.1, "p")
			KitFlyer.prism(objTool, Transform3D.IDENTITY, [Vector2(0.5, -0.21), Vector2(0.62, -0.2), Vector2(0.62, 0.2), Vector2(0.5, 0.21)], -0.11, 0.11, "t")
		"arm_wing":
			KitFlyer.prism(objTool, Transform3D.IDENTITY, [Vector2(-0.05, -0.55), Vector2(0.4, -0.48), Vector2(1.0, -0.32), Vector2(1.0, 0.38), Vector2(-0.05, 0.6)], -0.07, 0.07, "p")
			KitFlyer.prism(objTool, Transform3D.IDENTITY, [Vector2(0.72, -0.41), Vector2(0.86, -0.38), Vector2(0.86, 0.43), Vector2(0.72, 0.46)], -0.08, 0.08, "a")
			KitFlyer.prism(objTool, Transform3D.IDENTITY, [Vector2(0.1, 0.55), Vector2(0.66, 0.44), Vector2(0.66, 0.52), Vector2(0.1, 0.64)], -0.05, 0.05, "t")
		"arm_wing_swept":
			KitFlyer.prism(objTool, Transform3D.IDENTITY, [Vector2(-0.05, -0.95), Vector2(0.5, -0.3), Vector2(1.0, -0.12), Vector2(1.0, 0.3), Vector2(0.5, 0.34), Vector2(-0.05, 0.62)], -0.06, 0.06, "p")
			KitFlyer.prism(objTool, Transform3D.IDENTITY, [Vector2(0.62, -0.27), Vector2(0.8, -0.2), Vector2(0.8, 0.33), Vector2(0.62, 0.35)], -0.07, 0.07, "a")


## Points are how far back and how high.
static func _fin(objTool: SurfaceTool, arrPoints: Array[Vector2], fltHalf: float, strCode: String) -> void:
	KitFlyer.prism(objTool, Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3.ZERO), arrPoints, -fltHalf, fltHalf, strCode)


static func _tailfin(objTool: SurfaceTool, strPart: String) -> void:
	match strPart:
		"tailfin_tall":
			_fin(objTool, [Vector2(-0.5, -0.05), Vector2(0.1, 0.9), Vector2(0.2, 1.0), Vector2(0.55, 1.0), Vector2(0.5, -0.05)], 0.045, "p")
			_fin(objTool, [Vector2(0.0, 0.72), Vector2(0.12, 0.9), Vector2(0.54, 0.9), Vector2(0.53, 0.72)], 0.055, "a")
			_fin(objTool, [Vector2(0.5, 0.05), Vector2(0.54, 0.66), Vector2(0.62, 0.66), Vector2(0.6, 0.05)], 0.03, "t")
		"tailfin_swept":
			_fin(objTool, [Vector2(-0.55, -0.05), Vector2(0.5, 0.95), Vector2(0.95, 1.0), Vector2(0.4, -0.05)], 0.04, "a")
			_fin(objTool, [Vector2(-0.55, -0.05), Vector2(-0.3, 0.2), Vector2(0.52, 0.2), Vector2(0.42, -0.05)], 0.06, "t")
		"tailfin_plate":
			# Low and long, for the smooth ones.
			_fin(objTool, [Vector2(-0.7, -0.05), Vector2(0.15, 0.6), Vector2(0.75, 0.64), Vector2(0.6, -0.05)], 0.05, "p")
			_fin(objTool, [Vector2(0.62, 0.05), Vector2(0.75, 0.6), Vector2(0.8, 0.6), Vector2(0.68, 0.05)], 0.03, "l")


# ---------------------------------------------------------------- what it stands on

## A metre high from where they are fixed on: the mount stretches them to the ground.
static func _gear(objTool: SurfaceTool, strPart: String) -> void:
	match strPart:
		"gear_leg":
			_bar(objTool, "m", Vector3(0.0, 0.05, 0.0), Vector3(0.0, -0.8, 0.0), 0.09)
			_bar(objTool, "t", Vector3(0.0, 0.0, 0.32), Vector3(0.0, -0.55, 0.0), 0.06)
			KitBodies.disc(objTool, Vector3(0.156, -0.8, 0.0), 0.11, 1.0, Shapes.letter_colour("m"))
			for fltX: float in [-0.1, 0.1]:
				_round(objTool, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(fltX, -0.8, 0.0)), [[-0.05, 0.0, "r"], [-0.05, 0.2, "r"], [0.05, 0.2, "r"], [0.05, 0.0]], 10)
		"gear_foot":
			_bar(objTool, "t", Vector3(-0.05, 0.05, 0.0), Vector3(0.1, -0.9, 0.0), 0.12)
			_bar(objTool, "m", Vector3(0.0, 0.0, 0.25), Vector3(0.1, -0.7, 0.0), 0.06)
			_box(objTool, "t", Vector3(0.1, -0.95, 0.0), Vector3(0.36, 0.1, 0.5))
			_box(objTool, "a", Vector3(0.1, -0.88, 0.0), Vector3(0.24, 0.05, 0.34))
		"gear_skid":
			# As long as a metre, too.
			for fltZ: float in [-0.26, 0.26]:
				_box(objTool, "t", Vector3(0.0, -0.45, fltZ), Vector3(0.08, 1.0, 0.03))
			_box(objTool, "t", Vector3(0.0, -0.95, 0.0), Vector3(0.11, 0.1, 0.92))
			_turned(objTool, "t", Basis(Vector3.RIGHT, 0.7), Vector3(0.0, -0.9, -0.48), Vector3(0.11, 0.1, 0.08))


# ---------------------------------------------------------------- lamps and other small things

static func _small(objTool: SurfaceTool, strPart: String) -> void:
	match strPart:
		"lamp_row":
			_box(objTool, "t", Vector3.ZERO, Vector3(0.8, 0.18, 0.08))
			for intK: int in range(4):
				_box(objTool, "h", Vector3(-0.285 + float(intK) * 0.19, 0.0, -0.04), Vector3(0.14, 0.12, 0.04))
		"searchlight":
			# Hung from a yoke, looking ahead and down.
			_box(objTool, "t", Vector3(0.0, -0.05, 0.0), Vector3(0.3, 0.1, 0.3))
			for fltX: float in [-0.27, 0.27]:
				_box(objTool, "t", Vector3(fltX, -0.25, 0.0), Vector3(0.05, 0.4, 0.12))
			_box(objTool, "t", Vector3(0.0, -0.1, 0.0), Vector3(0.58, 0.05, 0.12))
			_round(objTool, Transform3D(Basis(Vector3.RIGHT, -0.6), Vector3(0.0, -0.36, 0.0)), [[-0.27, 0.0, "h"], [-0.27, 0.2, "m"], [-0.3, 0.23, "t"], [-0.05, 0.22, "t"], [0.2, 0.12, "t"], [0.24, 0.0]], 12)
		"beacons_air":
			# Blue on the left, white in the middle, red on the right; each is also at its own height.
			_box(objTool, "t", Vector3(0.0, 0.03, 0.0), Vector3(1.1, 0.06, 0.26))
			for arrLamp: Array in [[-0.36, 0.12, TrafficModels.COL_BLUE, TrafficModels.Part.BLUE], [0.0, 0.18, KitFlyer.COL_WHITE, TrafficModels.Part.BLUE], [0.36, 0.12, TrafficModels.COL_TAIL, TrafficModels.Part.RED]]:
				KitParts.box(objTool, Vector3(arrLamp[0], 0.06 + float(arrLamp[1]) * 0.5, 0.0), Vector3(0.32, arrLamp[1], 0.2), arrLamp[2], arrLamp[3])
		"beacons_white":
			_box(objTool, "t", Vector3(0.0, 0.03, 0.0), Vector3(1.1, 0.06, 0.26))
			for fltX: float in [-0.28, 0.28]:
				KitParts.box(objTool, Vector3(fltX, 0.12, 0.0), Vector3(0.48, 0.12, 0.2), KitFlyer.COL_WHITE, TrafficModels.Part.BLUE if fltX < 0.0 else TrafficModels.Part.RED)
		"running_light":
			# A thin line of light, a metre long.
			_box(objTool, "t", Vector3.ZERO, Vector3(0.05, 0.07, 1.0))
			_box(objTool, "l", Vector3(0.02, 0.0, 0.0), Vector3(0.04, 0.04, 0.98))
		"hatch":
			# The back door, shut: a frame, two leaves and a warm light over it.
			_box(objTool, "t", Vector3(0.0, 0.0, 0.0), Vector3(1.0, 0.9, 0.08))
			for fltX: float in [-0.23, 0.23]:
				_box(objTool, "p", Vector3(fltX, -0.03, 0.04), Vector3(0.42, 0.74, 0.05))
			_box(objTool, "h", Vector3(0.0, 0.4, 0.05), Vector3(0.7, 0.05, 0.04))
		"hardpoint":
			# An empty mounting point: a pylon with a plate and its bolts, for later.
			KitFlyer.loft(objTool, [[-0.34, -0.1, -0.05, 0.04, 0.04, 0.05, 0.05, "t"], [-0.18, -0.2, -0.1, 0.04, 0.06, 0.07, 0.07, "t"], [0.24, -0.2, -0.1, 0.04, 0.06, 0.07, 0.07, "t"], [0.4, -0.1, -0.05, 0.04, 0.03, 0.04, 0.04]], 0.0, "t")
			_box(objTool, "m", Vector3(0.0, -0.22, 0.03), Vector3(0.2, 0.05, 0.42))
			for fltZ: float in [-0.12, 0.18]:
				_box(objTool, "t", Vector3(0.0, -0.26, fltZ), Vector3(0.08, 0.04, 0.05))


## Flat things on a hull's side: a metre by a metre, looking out to the right.
static func _marking(objTool: SurfaceTool, strPart: String) -> void:
	match strPart:
		"marking_bands":
			for arrBand: Array in [[-0.46, 0.3, "a"], [-0.02, 0.16, "a"], [0.26, 0.08, "t"]]:
				_fin(objTool, [Vector2(arrBand[0] + 0.2, -0.5), Vector2(arrBand[0], 0.5), Vector2(float(arrBand[0]) + float(arrBand[1]), 0.5), Vector2(float(arrBand[0]) + float(arrBand[1]) + 0.2, -0.5)], 0.02, arrBand[2])
		"marking_teeth":
			# A row of pointed teeth on a dark mouth.
			_fin(objTool, [Vector2(-0.5, -0.12), Vector2(-0.42, 0.2), Vector2(0.4, 0.34), Vector2(0.5, 0.26), Vector2(0.3, -0.18)], 0.015, "r")
			for intK: int in range(5):
				var fltZ: float = -0.42 + float(intK) * 0.165
				_fin(objTool, [Vector2(fltZ, 0.19 + float(intK) * 0.028), Vector2(fltZ + 0.15, 0.215 + float(intK) * 0.028), Vector2(fltZ + 0.06, 0.05 + float(intK) * 0.02)], 0.025, "w")
				_fin(objTool, [Vector2(fltZ + 0.02, -0.13), Vector2(fltZ + 0.15, -0.14), Vector2(fltZ + 0.1, 0.02 + float(intK) * 0.01)], 0.025, "w")
		"marking_hexagon":
			# A made-up company's sign: a hexagon with a smaller one, cut, inside.
			for arrRing: Array in [[0.5, 0.012, "l"], [0.4, 0.02, "t"], [0.24, 0.028, "l"]]:
				var arrPoints: Array[Vector2] = []
				for intK: int in range(6):
					arrPoints.append(Vector2(cos(TAU * float(intK) / 6.0), sin(TAU * float(intK) / 6.0)) * float(arrRing[0]))
				_fin(objTool, arrPoints, arrRing[1], arrRing[2])
			_fin(objTool, [Vector2(-0.2, -0.05), Vector2(-0.2, 0.05), Vector2(0.26, 0.05), Vector2(0.26, -0.05)], 0.034, "t")
		"marking_pulse":
			# A made-up ambulance company's: a heartbeat across a dark plate.
			_fin(objTool, [Vector2(-0.5, -0.24), Vector2(-0.42, 0.24), Vector2(0.5, 0.24), Vector2(0.42, -0.24)], 0.012, "t")
			var arrBeat: Array[Vector2] = [Vector2(-0.42, 0.0), Vector2(-0.16, 0.0), Vector2(-0.07, 0.17), Vector2(0.05, -0.17), Vector2(0.13, 0.0), Vector2(0.42, 0.0)]
			for intK: int in range(arrBeat.size() - 1):
				_bar(objTool, "l", Vector3(0.02, arrBeat[intK].y, arrBeat[intK].x), Vector3(0.02, arrBeat[intK + 1].y, arrBeat[intK + 1].x), 0.05)


# ---------------------------------------------------------------- cargo and weapons

static func _cargo(objTool: SurfaceTool, strPart: String) -> void:
	match strPart:
		"cargo_pod":
			KitFlyer.loft(objTool, [[-1.3, -0.5, -0.35, -0.2, 0.15, 0.25, 0.2, "a"], [-0.9, -0.78, -0.45, -0.08, 0.36, 0.48, 0.4, "t"], [0.8, -0.78, -0.45, -0.08, 0.36, 0.48, 0.4, "a"], [1.25, -0.55, -0.4, -0.15, 0.2, 0.3, 0.25]], 0.0, "t")
			_box(objTool, "t", Vector3(0.0, -0.05, 0.0), Vector3(0.24, 0.12, 1.0))
		"container":
			_container(objTool, Vector3(0.0, -1.3, 0.0), "b")
		"cargo_stack":
			# Eight containers: two across, two high, two along.
			for intK: int in range(8):
				var intX: int = intK % 2
				var intY: int = (intK >> 1) % 2
				var intZ: int = intK >> 2
				_container(objTool, Vector3(-1.22 + 2.44 * float(intX), 1.3 + 2.62 * float(intY), -3.05 + 6.1 * float(intZ)), ["b", "a", "c", "p", "p", "c", "a", "b"][intK])
		"crane_sling":
			# Four cables, a metre long, down to a frame the size of a container.
			for fltX: float in [-1.0, 1.0]:
				for fltZ: float in [-2.8, 2.8]:
					_bar(objTool, "t", Vector3(fltX * 0.2, 0.0, fltZ * 0.2), Vector3(fltX, -0.95, fltZ), 0.06)
				_box(objTool, "a", Vector3(fltX, -0.97, 0.0), Vector3(0.18, 0.06, 5.9))
			for fltZ: float in [-2.8, 0.0, 2.8]:
				_box(objTool, "a", Vector3(0.0, -0.97, fltZ), Vector3(2.1, 0.06, 0.2))


## 2.4 m wide, 2.6 m high and 6 m long, about its middle.
static func _container(objTool: SurfaceTool, vc3At: Vector3, strCode: String) -> void:
	_box(objTool, strCode, vc3At, Vector3(2.3, 2.5, 5.9))
	for fltZ: float in [-2.9, 2.9]:
		_box(objTool, "t", vc3At + Vector3(0.0, 0.0, fltZ), Vector3(2.4, 2.6, 0.14))
	for fltZ: float in [-1.45, 0.0, 1.45]:
		_box(objTool, strCode, vc3At + Vector3(0.0, 0.0, fltZ), Vector3(2.38, 2.3, 0.5))


## Only for show, and only on police and security craft. Fixed on by their tops.
static func _weapon(objTool: SurfaceTool, strPart: String) -> void:
	match strPart:
		"gun_chin":
			_round(objTool, _standing(), [[-0.05, 0.0, "t"], [-0.05, 0.26, "t"], [0.12, 0.26, "t"], [0.24, 0.16, "t"], [0.26, 0.0]], 10)
			_box(objTool, "t", Vector3(0.0, -0.2, -0.16), Vector3(0.22, 0.2, 0.5))
			for vc2At: Vector2 in [Vector2(-0.05, -0.2), Vector2(0.05, -0.2), Vector2(0.0, -0.12)]:
				_round(objTool, Transform3D(Basis.IDENTITY, Vector3(vc2At.x, vc2At.y, -0.75)), [[-0.45, 0.0, "r"], [-0.45, 0.035, "m"], [0.45, 0.035, "m"]], 6)
			_box(objTool, "m", Vector3(0.0, -0.17, -1.05), Vector3(0.17, 0.15, 0.05))
		"gun_pod":
			_box(objTool, "t", Vector3(0.0, -0.06, 0.0), Vector3(0.1, 0.16, 0.6))
			_round(objTool, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.32, 0.0)), [[-0.7, 0.0, "r"], [-0.7, 0.15, "t"], [-0.5, 0.2, "p"], [0.5, 0.2, "t"], [0.8, 0.08, "t"], [0.8, 0.0]], 10)
			for intK: int in range(4):
				var fltTurn: float = TAU * float(intK) / 4.0
				_round(objTool, Transform3D(Basis.IDENTITY, Vector3(cos(fltTurn) * 0.07, -0.32 + sin(fltTurn) * 0.07, -0.95)), [[-0.3, 0.0, "r"], [-0.3, 0.03, "m"], [0.3, 0.03, "m"]], 6)
		"missile_rack":
			_box(objTool, "t", Vector3(0.0, -0.06, 0.0), Vector3(0.1, 0.16, 0.6))
			_box(objTool, "p", Vector3(0.0, -0.36, 0.05), Vector3(0.62, 0.46, 1.1))
			_box(objTool, "t", Vector3(0.0, -0.36, -0.52), Vector3(0.56, 0.4, 0.04))
			for fltX: float in [-0.18, 0.0, 0.18]:
				for fltY: float in [-0.46, -0.26]:
					_round(objTool, Transform3D(Basis.IDENTITY, Vector3(fltX, fltY, -0.5)), [[-0.14, 0.0, "a"], [-0.05, 0.07, "w"], [0.05, 0.07, "w"]], 8)
