class_name KitParts
extends RefCounted
## The parts of the vehicle kit (VehicleKit) besides the bodies (KitBodies), made in code: wheels, lamps, bumpers, scoops,
## wings, racks and more. Swap in your own with the Models dock (OwnModels, ids "kit/wheel_road" and so on).
##
## Every part is made for the RIGHT-hand side, facing -Z, at the size STR_PARTS says, with its origin where it is
## fixed on. The mount places, turns and stretches it; the left-hand one is its mirror image.

const COL_RIM: Color = Color(0.5, 0.52, 0.55)
const COL_GLOW: Color = Color(0.2, 0.85, 1.0)
## The second colour of the futuristic ones (KitCyber): a recipe can change it.
const COL_ACCENT: Color = Color(0.82, 0.36, 0.06)
const COL_FIRE: Color = Color(1.0, 0.45, 0.1)
## A wheel is made this size and stretched to what the recipe says: across, and how wide, metres.
const FLT_WHEEL_ACROSS: float = 1.0
const FLT_WHEEL_WIDE: float = 0.4

## What there is, for the lists in the inspector and the Models dock: the wheels, and what goes on a body's mounts.
const STR_WHEELS: String = "wheel_road,wheel_offroad,wheel_race,wheel_spoked,wheel_slick,wheel_tractor,wheel_disc"
const STR_PARTS: String = "bumper,bumper_chrome,bumper_heavy,engine_block,indicator,lamp_square,lamp_tail,lamp_twin,light_bar,mirror,porthole,rack_cargo,rack_rails,scoop_hood,scoop_side,slats,wing_lip,wing_posts,wing_race,cowl,exhaust,fairing,glow_strip,handlebars,hover_pad,propeller,saddle,sail,seat,antenna,beacons,bull_bar,cases,engine_bare,engine_jet,engine_turbine,fin,jerrycans,lamp_round,lamps_roof,roll_cage,spare_wheel,stacks,tank_big,tank_side,turret"


static func names() -> PackedStringArray:
	return (STR_WHEELS + "," + STR_PARTS).split(",")


## One part as a mesh without a material, or null if it isn't one of these.
static func make(strPart: String) -> ArrayMesh:
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	objTool.set_smooth_group(-1) # Flat faces.
	match strPart:
		"wheel_road":
			_wheel(objTool, 5, 0.62)
		"wheel_race":
			_wheel(objTool, 3, 0.74)
		"wheel_offroad":
			_wheel(objTool, 6, 0.5)
			# Lugs round the tread.
			for intK: int in range(KitBodies.INT_ROUND):
				var trnLug: Transform3D = Transform3D(Basis(Vector3.RIGHT, TAU * float(intK) / float(KitBodies.INT_ROUND)), Vector3.ZERO)
				turned_box(objTool, trnLug, Vector3(0.06 if intK % 2 == 0 else -0.06, 0.47, 0.0), Vector3(0.3, 0.06, 0.1), TrafficModels.COL_TYRE)
		"bumper":
			box(objTool, Vector3.ZERO, Vector3(1.0, 0.13, 0.16), TrafficModels.COL_TRIM)
		"bumper_chrome":
			box(objTool, Vector3.ZERO, Vector3(1.0, 0.13, 0.16), COL_RIM)
		"bumper_heavy":
			box(objTool, Vector3.ZERO, Vector3(1.0, 0.3, 0.24), TrafficModels.COL_TRIM)
		"mirror":
			box(objTool, Vector3.ZERO, Vector3(0.16, 0.11, 0.09), TrafficModels.COL_TRIM)
		"lamp_square":
			box(objTool, Vector3.ZERO, Vector3(0.28, 0.13, 0.06), TrafficModels.COL_HEADLIGHT, TrafficModels.Part.HEADLIGHT)
		"lamp_twin":
			for fltX: float in [-0.09, 0.09]:
				box(objTool, Vector3(fltX, 0.0, 0.0), Vector3(0.14, 0.14, 0.05), TrafficModels.COL_HEADLIGHT, TrafficModels.Part.HEADLIGHT)
		"lamp_tail":
			box(objTool, Vector3.ZERO, Vector3(0.34, 0.13, 0.05), TrafficModels.COL_TAIL, TrafficModels.Part.TAIL)
		"indicator":
			box(objTool, Vector3.ZERO, Vector3(0.09, 0.12, 0.08), TrafficModels.COL_AMBER, TrafficModels.Part.RIGHT)
		"light_bar":
			box(objTool, Vector3(0.0, 0.05, 0.0), Vector3(1.0, 0.05, 0.08), TrafficModels.COL_TRIM)
			for intK: int in range(4):
				var fltAt: float = -0.375 + float(intK) * 0.25
				box(objTool, Vector3(fltAt, 0.14, 0.02), Vector3(0.18, 0.16, 0.1), TrafficModels.COL_TRIM)
				box(objTool, Vector3(fltAt, 0.14, -0.04), Vector3(0.14, 0.12, 0.03), TrafficModels.COL_HEADLIGHT, TrafficModels.Part.HEADLIGHT)
		"scoop_hood":
			box(objTool, Vector3(0.0, 0.05, 0.0), Vector3(0.42, 0.13, 0.46), TrafficModels.COL_TRIM)
		"scoop_side":
			box(objTool, Vector3.ZERO, Vector3(0.2, 0.18, 0.7), TrafficModels.COL_TRIM)
		"porthole":
			KitBodies.disc(objTool, Vector3(0.1, 0.0, 0.0), 1.22, 1.0, COL_RIM)
			KitBodies.disc(objTool, Vector3(0.16, 0.0, 0.0), 1.0, 1.0, TrafficModels.COL_GLASS)
		"slats":
			for intK: int in range(4):
				box(objTool, Vector3(0.0, 0.025, -0.33 + float(intK) * 0.23), Vector3(1.05, 0.03, 0.12), TrafficModels.COL_TRIM)
		"rack_cargo":
			for fltX: float in [-0.66, 0.66]:
				box(objTool, Vector3(fltX, 0.21, 0.0), Vector3(0.06, 0.06, 2.7), TrafficModels.COL_TRIM)
				for fltZ: float in [-1.05, 1.05]:
					box(objTool, Vector3(fltX, 0.1, fltZ), Vector3(0.06, 0.2, 0.1), TrafficModels.COL_TRIM)
			for intK: int in range(6):
				box(objTool, Vector3(0.0, 0.23, -1.3 + float(intK) * 0.52), Vector3(1.36, 0.04, 0.08), TrafficModels.COL_TRIM)
		"rack_rails":
			for fltX: float in [-0.66, 0.66]:
				box(objTool, Vector3(fltX, 0.18, 0.0), Vector3(0.05, 0.08, 2.7), COL_RIM)
				for fltZ: float in [-1.2, 1.2]:
					box(objTool, Vector3(fltX, 0.08, fltZ), Vector3(0.05, 0.16, 0.1), COL_RIM)
		"wing_lip":
			box(objTool, Vector3(0.0, 0.045, 0.0), Vector3(1.5, 0.09, 0.22), Color.WHITE, TrafficModels.Part.PAINT)
		"wing_posts":
			box(objTool, Vector3(0.0, 0.3, 0.0), Vector3(1.5, 0.05, 0.3), TrafficModels.COL_TRIM)
			for fltX: float in [-0.66, 0.66]:
				box(objTool, Vector3(fltX, 0.14, 0.0), Vector3(0.05, 0.3, 0.2), TrafficModels.COL_TRIM)
		"wing_race":
			box(objTool, Vector3(0.0, 0.3, 0.0), Vector3(1.5, 0.05, 0.42), Color.WHITE, TrafficModels.Part.PAINT)
			for fltX: float in [-0.74, 0.74]:
				box(objTool, Vector3(fltX, 0.16, 0.0), Vector3(0.04, 0.34, 0.46), TrafficModels.COL_TRIM)
		"engine_block":
			box(objTool, Vector3(0.0, 0.14, 0.0), Vector3(0.44, 0.28, 0.72), TrafficModels.COL_TRIM)
			box(objTool, Vector3(0.0, 0.4, 0.0), Vector3(0.3, 0.12, 0.42), COL_RIM)
			box(objTool, Vector3(0.0, 0.5, -0.02), Vector3(0.36, 0.1, 0.3), TrafficModels.COL_TRIM)
			for fltX: float in [-0.25, 0.25]:
				box(objTool, Vector3(fltX, 0.27, 0.0), Vector3(0.16, 0.12, 0.64), COL_RIM)
				for intK: int in range(4):
					box(objTool, Vector3(fltX * 1.4, 0.14, -0.24 + float(intK) * 0.16), Vector3(0.1, 0.07, 0.07), COL_RIM)
		"wheel_spoked":
			_spoked_wheel(objTool)
		"cowl":
			box(objTool, Vector3.ZERO, Vector3(0.52, 0.34, 0.9), Color.WHITE, TrafficModels.Part.PAINT)
		"fairing":
			box(objTool, Vector3.ZERO, Vector3(0.52, 0.34, 0.5), Color.WHITE, TrafficModels.Part.PAINT)
		"exhaust":
			for fltTurn: float in [0.0, PI * 0.25]:
				turned_box(objTool, Transform3D(Basis(Vector3.BACK, fltTurn), Vector3.ZERO), Vector3.ZERO, Vector3(0.11, 0.11, 0.8), COL_RIM)
			box(objTool, Vector3(0.0, 0.0, 0.4), Vector3(0.08, 0.08, 0.02), TrafficModels.COL_TYRE)
		"glow_strip":
			box(objTool, Vector3.ZERO, Vector3(0.03, 0.05, 2.0), COL_GLOW, TrafficModels.Part.INSIDE)
		"handlebars":
			box(objTool, Vector3.ZERO, Vector3(0.4, 0.05, 0.05), COL_RIM)
			for fltX: float in [-0.27, 0.27]:
				box(objTool, Vector3(fltX, 0.0, 0.0), Vector3(0.15, 0.06, 0.06), TrafficModels.COL_TRIM)
		"hover_pad":
			box(objTool, Vector3.ZERO, Vector3(0.72, 0.12, 0.55), COL_RIM.darkened(0.4))
			box(objTool, Vector3(0.0, -0.07, 0.0), Vector3(0.6, 0.03, 0.44), COL_GLOW, TrafficModels.Part.INSIDE)
		"propeller":
			box(objTool, Vector3.ZERO, Vector3(1.7, 0.13, 0.04), TrafficModels.COL_TRIM)
			box(objTool, Vector3.ZERO, Vector3(0.16, 0.16, 0.1), COL_RIM)
		"saddle":
			box(objTool, Vector3(0.0, 0.03, 0.0), Vector3(0.16, 0.06, 0.26), TrafficModels.COL_TRIM)
		"seat":
			box(objTool, Vector3(0.0, 0.06, 0.0), Vector3(0.34, 0.12, 0.9), TrafficModels.COL_TRIM)
		"sail":
			_sail(objTool)
		"wheel_slick":
			# Wide and smooth, with a deep rim.
			_wheel(objTool, 8, 0.72)
		"wheel_tractor":
			_wheel(objTool, 5, 0.56)
			for intK: int in range(14):
				var bolOut: bool = intK % 2 == 0
				var basLug: Basis = Basis(Vector3.RIGHT, TAU * float(intK) / 14.0) * Basis(Vector3.UP, 0.5 if bolOut else -0.5)
				turned_box(objTool, Transform3D(basLug, Vector3.ZERO), Vector3(0.09 if bolOut else -0.09, 0.48, 0.0), Vector3(0.24, 0.07, 0.08), TrafficModels.COL_TYRE)
		"wheel_disc":
			# A plate over all of the rim, with bolts round it so it can be seen turning.
			_wheel(objTool, 6, 0.6)
			KitBodies.disc(objTool, Vector3(FLT_WHEEL_WIDE * 0.5 + 0.035, 0.0, 0.0), 0.26, 1.0, COL_RIM.darkened(0.25))
			for intK: int in range(4):
				var fltTurn: float = TAU * float(intK) / 4.0
				box(objTool, Vector3(FLT_WHEEL_WIDE * 0.5 + 0.04, sin(fltTurn) * 0.18, cos(fltTurn) * 0.18), Vector3(0.02, 0.06, 0.06), TrafficModels.COL_TRIM)
		"antenna":
			box(objTool, Vector3(0.0, 0.03, 0.0), Vector3(0.06, 0.06, 0.06), TrafficModels.COL_TRIM)
			box(objTool, Vector3(0.0, 0.5, 0.0), Vector3(0.018, 0.9, 0.018), TrafficModels.COL_TRIM)
		"beacons":
			# A police car's: blue on the left, red on the right.
			box(objTool, Vector3(0.0, 0.03, 0.0), Vector3(1.2, 0.06, 0.24), TrafficModels.COL_TRIM)
			box(objTool, Vector3(-0.32, 0.11, 0.0), Vector3(0.52, 0.11, 0.2), TrafficModels.COL_BLUE, TrafficModels.Part.BLUE)
			box(objTool, Vector3(0.32, 0.11, 0.0), Vector3(0.52, 0.11, 0.2), TrafficModels.COL_TAIL, TrafficModels.Part.RED)
		"bull_bar":
			for fltY: float in [0.0, 0.3]:
				bar(objTool, Vector3(-0.42, fltY, -0.12), Vector3(0.42, fltY, -0.12), 0.05, TrafficModels.COL_TRIM)
				for fltX: float in [-0.42, 0.42]:
					bar(objTool, Vector3(fltX, fltY, -0.12), Vector3(fltX * 1.2, fltY, 0.1), 0.05, TrafficModels.COL_TRIM)
			for fltX: float in [-0.42, 0.42]:
				bar(objTool, Vector3(fltX, 0.0, -0.12), Vector3(fltX, 0.3, -0.12), 0.05, TrafficModels.COL_TRIM)
				box(objTool, Vector3(fltX * 0.6, 0.15, -0.14), Vector3(0.13, 0.13, 0.06), TrafficModels.COL_HEADLIGHT, TrafficModels.Part.HEADLIGHT)
		"cases":
			box(objTool, Vector3(-0.2, 0.17, -0.25), Vector3(0.62, 0.34, 0.8), TrafficModels.COL_TRIM)
			box(objTool, Vector3(0.36, 0.13, -0.3), Vector3(0.38, 0.26, 0.55), COL_ACCENT.darkened(0.35))
			box(objTool, Vector3(0.05, 0.12, 0.45), Vector3(0.9, 0.24, 0.42), Color(0.27, 0.31, 0.26))
			for fltZ: float in [-0.5, 0.0]:
				box(objTool, Vector3(-0.2, 0.18, fltZ), Vector3(0.65, 0.36, 0.05), COL_RIM.darkened(0.5))
		"jerrycans":
			for intK: int in range(3):
				var fltX: float = -0.3 + float(intK) * 0.3
				var colCan: Color = Color(0.42, 0.42, 0.28) if intK == 0 else Color(0.5, 0.07, 0.05)
				box(objTool, Vector3(fltX, 0.21, 0.0), Vector3(0.2, 0.42, 0.34), colCan)
				box(objTool, Vector3(fltX, 0.45, 0.0), Vector3(0.05, 0.05, 0.22), colCan.darkened(0.3))
		"engine_bare":
			# Stood up behind the seats with nothing over it: a block, its heads, pipes on both sides and the intakes on top.
			box(objTool, Vector3(0.0, 0.2, 0.0), Vector3(0.4, 0.4, 0.7), COL_RIM.darkened(0.55))
			for fltX: float in [-0.24, 0.24]:
				turned_box(objTool, Transform3D(Basis(Vector3.BACK, -fltX * 1.6), Vector3(fltX, 0.42, 0.0)), Vector3.ZERO, Vector3(0.2, 0.16, 0.66), COL_RIM)
				for intK: int in range(3):
					bar(objTool, Vector3(fltX * 1.3, 0.36, -0.22 + float(intK) * 0.22), Vector3(fltX * 1.55, 0.08, 0.05 + float(intK) * 0.15), 0.07, COL_RIM.darkened(0.2))
				tube(objTool, Vector3(fltX * 1.55, 0.06, 0.4), 0.06, 0.08, 0.5, COL_RIM.darkened(0.2))
			box(objTool, Vector3(0.0, 0.54, 0.0), Vector3(0.26, 0.12, 0.56), TrafficModels.COL_TRIM)
			tube(objTool, Vector3(0.0, 0.3, 0.42), 0.16, 0.16, 0.12, COL_ACCENT)
		"engine_jet":
			# Intake in front, fire behind.
			tube(objTool, Vector3(0.0, 0.0, -0.32), 0.2, 0.24, 0.16, COL_RIM)
			tube(objTool, Vector3(0.0, 0.0, -0.4), 0.16, 0.16, 0.03, TrafficModels.COL_TYRE)
			tube(objTool, Vector3(0.0, 0.0, 0.0), 0.24, 0.24, 0.48, COL_ACCENT)
			tube(objTool, Vector3(0.0, 0.0, 0.38), 0.21, 0.15, 0.3, COL_RIM.darkened(0.35))
			tube(objTool, Vector3(0.0, 0.0, 0.535), 0.12, 0.12, 0.02, COL_FIRE, TrafficModels.Part.INSIDE)
		"engine_turbine":
			# Slung along one side: bare metal, ringed.
			tube(objTool, Vector3.ZERO, 0.24, 0.24, 1.0, COL_RIM)
			for intK: int in range(4):
				tube(objTool, Vector3(0.0, 0.0, -0.45 + float(intK) * 0.3), 0.27, 0.27, 0.08, COL_RIM.darkened(0.55))
			tube(objTool, Vector3(0.0, 0.0, 0.7), 0.2, 0.13, 0.4, COL_RIM.darkened(0.3))
			box(objTool, Vector3(0.0, -0.22, -0.1), Vector3(0.18, 0.12, 0.6), TrafficModels.COL_TRIM)
		"fin":
			for arrFin: Array in [[Vector3(0.0, 0.1, -0.35), Vector3(0.36, 0.2, 0.7)], [Vector3(0.0, 0.22, 0.1), Vector3(0.24, 0.22, 0.9)], [Vector3(0.0, 0.32, 0.5), Vector3(0.7, 0.06, 0.5)]]:
				box(objTool, arrFin[0], arrFin[1], COL_ACCENT)
			box(objTool, Vector3(0.13, 0.22, 0.05), Vector3(0.02, 0.1, 0.4), TrafficModels.COL_TRIM)
		"lamp_round":
			tube(objTool, Vector3(0.0, 0.0, 0.03), 0.13, 0.13, 0.08, TrafficModels.COL_TRIM)
			tube(objTool, Vector3(0.0, 0.0, -0.03), 0.105, 0.115, 0.05, TrafficModels.COL_HEADLIGHT, TrafficModels.Part.HEADLIGHT)
		"lamps_roof":
			box(objTool, Vector3(0.0, 0.05, 0.02), Vector3(1.0, 0.05, 0.06), TrafficModels.COL_TRIM)
			for intK: int in range(4):
				var vc3Lamp: Vector3 = Vector3(-0.36 + float(intK) * 0.24, 0.16, 0.0)
				tube(objTool, vc3Lamp + Vector3(0.0, 0.0, 0.05), 0.105, 0.08, 0.1, TrafficModels.COL_TRIM)
				tube(objTool, vc3Lamp - Vector3(0.0, 0.0, 0.01), 0.085, 0.09, 0.03, TrafficModels.COL_HEADLIGHT, TrafficModels.Part.HEADLIGHT)
		"roll_cage":
			for fltX: float in [-0.6, 0.6]:
				bar(objTool, Vector3(fltX, 0.0, 0.5), Vector3(fltX * 0.75, 0.8, 0.35), 0.05, TrafficModels.COL_TRIM)
				bar(objTool, Vector3(fltX * 0.75, 0.8, 0.35), Vector3(fltX * 0.75, 0.78, -0.2), 0.05, TrafficModels.COL_TRIM)
				bar(objTool, Vector3(fltX * 0.75, 0.78, -0.2), Vector3(fltX, 0.05, -1.0), 0.05, TrafficModels.COL_TRIM)
			for vc2At: Vector2 in [Vector2(0.8, 0.35), Vector2(0.78, -0.2)]:
				bar(objTool, Vector3(-0.45, vc2At.x, vc2At.y), Vector3(0.45, vc2At.x, vc2At.y), 0.05, TrafficModels.COL_TRIM)
		"spare_wheel":
			for arrTyre: Array in [[0.36, 0.2, TrafficModels.COL_TYRE], [0.2, 0.22, COL_RIM]]:
				tube(objTool, Vector3.ZERO, arrTyre[0], arrTyre[0], arrTyre[1], arrTyre[2])
		"stacks":
			tube(objTool, Vector3.ZERO, 0.09, 0.09, 0.7, COL_RIM)
			turned_box(objTool, Transform3D(Basis(Vector3.RIGHT, 0.8), Vector3(0.0, 0.08, 0.42)), Vector3.ZERO, Vector3(0.16, 0.16, 0.3), COL_RIM)
			turned_box(objTool, Transform3D(Basis(Vector3.RIGHT, 0.8), Vector3(0.0, 0.19, 0.53)), Vector3.ZERO, Vector3(0.12, 0.12, 0.02), TrafficModels.COL_TYRE)
		"tank_big":
			# What a tanker carries.
			tube(objTool, Vector3.ZERO, 0.86, 0.86, 3.0, COL_RIM)
			tube(objTool, Vector3(0.0, 0.0, -1.6), 0.6, 0.86, 0.2, COL_RIM.darkened(0.2))
			tube(objTool, Vector3(0.0, 0.0, 1.65), 0.86, 0.5, 0.3, COL_RIM.darkened(0.2))
			for fltZ: float in [-1.3, -0.35, 0.6, 1.4]:
				tube(objTool, Vector3(0.0, 0.0, fltZ), 0.9, 0.9, 0.12, TrafficModels.COL_TRIM)
			box(objTool, Vector3(0.0, 0.9, 0.1), Vector3(0.5, 0.1, 2.4), TrafficModels.COL_TRIM)
			for fltX: float in [-0.5, 0.5]:
				box(objTool, Vector3(fltX, -0.85, 0.0), Vector3(0.16, 0.5, 2.6), TrafficModels.COL_TRIM)
				tube(objTool, Vector3(fltX * 1.75, -0.35, 0.3), 0.07, 0.07, 2.6, COL_ACCENT)
		"tank_side":
			tube(objTool, Vector3.ZERO, 0.21, 0.21, 0.72, Color(0.36, 0.47, 0.6))
			for fltZ: float in [-1.0, 1.0]:
				tube(objTool, Vector3(0.0, 0.0, fltZ * 0.41), 0.21 if fltZ < 0.0 else 0.13, 0.21 if fltZ < 0.0 else 0.13, 0.02, COL_RIM)
				tube(objTool, Vector3(0.0, 0.0, fltZ * 0.2), 0.225, 0.225, 0.05, TrafficModels.COL_TRIM)
		"turret":
			box(objTool, Vector3(0.0, 0.08, 0.0), Vector3(0.6, 0.16, 0.6), TrafficModels.COL_TRIM)
			box(objTool, Vector3(0.0, 0.3, 0.1), Vector3(0.3, 0.3, 0.44), COL_RIM.darkened(0.6))
			box(objTool, Vector3(0.22, 0.34, 0.02), Vector3(0.12, 0.2, 0.3), COL_RIM.darkened(0.6))
			tube(objTool, Vector3(0.0, 0.32, -0.45), 0.035, 0.035, 0.7, TrafficModels.COL_TRIM)
			box(objTool, Vector3(0.22, 0.36, -0.14), Vector3(0.07, 0.07, 0.02), TrafficModels.COL_TAIL, TrafficModels.Part.BLIND)
		_:
			if not KitFlyerParts.build(objTool, strPart):
				return null
	objTool.generate_normals()
	return objTool.commit()


static func box(objTool: SurfaceTool, vc3At: Vector3, vc3Size: Vector3, colIn: Color, intPart: int = TrafficModels.Part.FIXED) -> void:
	objTool.set_uv2(Vector2.ZERO)
	TrafficModels._box(objTool, vc3At, vc3Size, colIn, intPart)


static func turned_box(objTool: SurfaceTool, trnAt: Transform3D, vc3At: Vector3, vc3Size: Vector3, colIn: Color, intPart: int = TrafficModels.Part.FIXED) -> void:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	var arrBox: Array = mshBox.get_mesh_arrays()
	objTool.set_uv(Vector2(float(intPart), 0.0))
	objTool.set_uv2(Vector2.ZERO)
	objTool.set_color(colIn)
	for intI: int in arrBox[Mesh.ARRAY_INDEX] as PackedInt32Array:
		objTool.add_vertex(trnAt * (vc3At + (arrBox[Mesh.ARRAY_VERTEX] as PackedVector3Array)[intI]))


## A square bar between two points.
static func bar(objTool: SurfaceTool, vc3A: Vector3, vc3B: Vector3, fltThick: float, colIn: Color, intPart: int = TrafficModels.Part.FIXED) -> void:
	var vc3Way: Vector3 = (vc3B - vc3A).normalized()
	var basAlong: Basis = Basis.looking_at(vc3Way, Vector3.RIGHT if absf(vc3Way.y) > 0.99 else Vector3.UP)
	turned_box(objTool, Transform3D(basAlong, (vc3A + vc3B) * 0.5), Vector3.ZERO, Vector3(fltThick, fltThick, vc3A.distance_to(vc3B)), colIn, intPart)


## A round thing along z, closed at both ends, from one radius in front to another behind.
static func tube(objTool: SurfaceTool, vc3At: Vector3, fltFront: float, fltBack: float, fltLong: float, colIn: Color, intPart: int = TrafficModels.Part.FIXED) -> void:
	var intSides: int = 8 if maxf(fltFront, fltBack) < 0.12 else 12
	objTool.set_uv2(Vector2.ZERO)
	for intK: int in range(intSides):
		var arrWay: Array[Vector3] = []
		for intEnd: int in [intK, intK + 1]:
			var fltTurn: float = TAU * (float(intEnd) + 0.5) / float(intSides)
			arrWay.append(Vector3(cos(fltTurn), sin(fltTurn), 0.0))
		var vc3A: Vector3 = vc3At + Vector3(0.0, 0.0, -fltLong * 0.5)
		var vc3B: Vector3 = vc3At + Vector3(0.0, 0.0, fltLong * 0.5)
		var vc3Out: Vector3 = arrWay[0] + arrWay[1]
		KitBodies.flat(objTool, [vc3A + arrWay[0] * fltFront, vc3A + arrWay[1] * fltFront, vc3B + arrWay[1] * fltBack], vc3Out, colIn, intPart)
		KitBodies.flat(objTool, [vc3A + arrWay[0] * fltFront, vc3B + arrWay[1] * fltBack, vc3B + arrWay[0] * fltBack], vc3Out, colIn, intPart)
		KitBodies.flat(objTool, [vc3A, vc3A + arrWay[0] * fltFront, vc3A + arrWay[1] * fltFront], Vector3.FORWARD, colIn, intPart)
		KitBodies.flat(objTool, [vc3B, vc3B + arrWay[0] * fltBack, vc3B + arrWay[1] * fltBack], Vector3.BACK, colIn, intPart)


## The microlight's wing, from PlayerModels: bands out to the tips on a keel and two leading edges, lit along the back.
static func _sail(objTool: SurfaceTool) -> void:
	const INT_BANDS: int = 6
	var vc3Nose: Vector3 = Vector3(0.0, 0.35, -2.6)
	var vc3Tail: Vector3 = Vector3(0.0, 0.25, 0.8)
	objTool.set_uv2(Vector2.ZERO)
	for fltSide: float in [-1.0, 1.0]:
		var vc3Tip: Vector3 = Vector3(5.25 * fltSide, 0.55, 1.0)
		for intI: int in range(INT_BANDS):
			var fltA: float = float(intI) / float(INT_BANDS)
			var fltB: float = float(intI + 1) / float(INT_BANDS)
			var arrCorners: Array[Vector3] = [vc3Nose.lerp(vc3Tip, fltA), vc3Nose.lerp(vc3Tip, fltB), vc3Tail.lerp(vc3Tip, fltB), vc3Tail.lerp(vc3Tip, fltA)]
			var bolPaint: bool = intI % 2 == 0
			# Seen from both sides.
			for intCorner: int in [0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2]:
				objTool.set_color(Color.WHITE if bolPaint else PlayerModels.COL_SAIL_BAND)
				objTool.set_uv(Vector2(float(TrafficModels.Part.PAINT if bolPaint else TrafficModels.Part.FIXED), 0.0))
				objTool.add_vertex(arrCorners[intCorner])
		bar(objTool, vc3Nose, vc3Tip, 0.08, COL_RIM)
		bar(objTool, Vector3(0.1 * fltSide, 0.26, 0.84), Vector3(5.2 * fltSide, 0.56, 1.03), 0.04, COL_GLOW, TrafficModels.Part.INSIDE)
	bar(objTool, vc3Nose, vc3Tail + Vector3(0.0, 0.0, 0.3), 0.08, COL_RIM)


## A thin tyre you can see through, with three spokes right across.
static func _spoked_wheel(objTool: SurfaceTool) -> void:
	const INT_SIDES: int = 16
	var fltR: float = FLT_WHEEL_ACROSS * 0.5
	var vc3Half: Vector3 = Vector3(FLT_WHEEL_WIDE * 0.5, 0.0, 0.0)
	objTool.set_uv2(Vector2.ZERO)
	for intK: int in range(INT_SIDES):
		var arrRim: Array[Vector3] = []
		for intEnd: int in [intK, intK + 1]:
			var fltTurn: float = TAU * float(intEnd) / float(INT_SIDES)
			arrRim.append(Vector3(0.0, sin(fltTurn), cos(fltTurn)))
		var vc3Out: Vector3 = arrRim[0] + arrRim[1]
		var vc3A: Vector3 = arrRim[0] * fltR
		var vc3B: Vector3 = arrRim[1] * fltR
		var vc3C: Vector3 = vc3A * 0.86
		var vc3D: Vector3 = vc3B * 0.86
		for arrFace: Array in [[vc3A - vc3Half, vc3B - vc3Half, vc3B + vc3Half, vc3A + vc3Half, vc3Out], [vc3C - vc3Half, vc3D - vc3Half, vc3D + vc3Half, vc3C + vc3Half, -vc3Out],
				[vc3A + vc3Half, vc3B + vc3Half, vc3D + vc3Half, vc3C + vc3Half, Vector3.RIGHT], [vc3A - vc3Half, vc3B - vc3Half, vc3D - vc3Half, vc3C - vc3Half, Vector3.LEFT]]:
			KitBodies.flat(objTool, [arrFace[0], arrFace[1], arrFace[2]], arrFace[4], TrafficModels.COL_TYRE)
			KitBodies.flat(objTool, [arrFace[0], arrFace[2], arrFace[3]], arrFace[4], TrafficModels.COL_TYRE)
	for intI: int in range(3):
		turned_box(objTool, Transform3D(Basis(Vector3.RIGHT, PI * float(intI) / 3.0), Vector3.ZERO), Vector3.ZERO, Vector3(0.2, 0.88, 0.03), COL_RIM)


## A tyre round the x axis with its rim on +X. The gaps between the spokes are dark, so it can be seen turning.
static func _wheel(objTool: SurfaceTool, intSpokes: int, fltRim: float) -> void:
	var fltR: float = FLT_WHEEL_ACROSS * 0.5
	var fltHalf: float = FLT_WHEEL_WIDE * 0.5
	KitBodies.disc(objTool, Vector3(fltHalf, 0.0, 0.0), fltR, 1.0, TrafficModels.COL_TYRE)
	KitBodies.disc(objTool, Vector3(-fltHalf, 0.0, 0.0), fltR, -1.0, TrafficModels.COL_TYRE)
	KitBodies.disc(objTool, Vector3(fltHalf + 0.012, 0.0, 0.0), fltR * fltRim, 1.0, COL_RIM)
	for intK: int in range(intSpokes):
		var arrGap: Array[Vector3] = []
		var fltMid: float = TAU * float(intK) / float(intSpokes)
		for vc2Corner: Vector2 in [Vector2(0.0, 0.2), Vector2(-0.3, 0.86), Vector2(0.3, 0.86)]:
			var fltTurn: float = fltMid + vc2Corner.x * TAU / float(intSpokes)
			arrGap.append(Vector3(fltHalf + 0.024, sin(fltTurn) * fltR * fltRim * vc2Corner.y, cos(fltTurn) * fltR * fltRim * vc2Corner.y))
		KitBodies.fan(objTool, arrGap, 1.0, TrafficModels.COL_TRIM)
	for intK: int in range(KitBodies.INT_ROUND):
		var arrEdge: Array[Vector3] = []
		for intEnd: int in [intK, intK + 1]:
			var fltTurn: float = TAU * (float(intEnd) + 0.5) / float(KitBodies.INT_ROUND)
			arrEdge.append(Vector3(0.0, sin(fltTurn), cos(fltTurn)) * fltR)
		var vc3In: Vector3 = Vector3(fltHalf, 0.0, 0.0)
		var vc3Out: Vector3 = arrEdge[0] + arrEdge[1]
		KitBodies.flat(objTool, [arrEdge[0] - vc3In, arrEdge[1] - vc3In, arrEdge[1] + vc3In], vc3Out, TrafficModels.COL_TYRE)
		KitBodies.flat(objTool, [arrEdge[0] - vc3In, arrEdge[1] + vc3In, arrEdge[0] + vc3In], vc3Out, TrafficModels.COL_TYRE)
