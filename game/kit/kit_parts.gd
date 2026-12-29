class_name KitParts
extends RefCounted
## The parts of the vehicle kit (VehicleKit) besides the bodies (KitBodies), made in code: wheels, lamps, bumpers, scoops,
## wings, racks and more. Swap in your own with the Models dock (OwnModels, ids "kit/wheel_road" and so on).
##
## Every part is made for the RIGHT-hand side, facing -Z, at the size STR_PARTS says, with its origin where it is
## fixed on. The mount places, turns and stretches it; the left-hand one is its mirror image.

const COL_RIM: Color = Color(0.5, 0.52, 0.55)
## A wheel is made this size and stretched to what the recipe says: across, and how wide, metres.
const FLT_WHEEL_ACROSS: float = 1.0
const FLT_WHEEL_WIDE: float = 0.4

## What there is, for the lists in the inspector and the Models dock: the wheels, and what goes on a body's mounts.
const STR_WHEELS: String = "wheel_road,wheel_offroad,wheel_race"
const STR_PARTS: String = "bumper,bumper_chrome,bumper_heavy,engine_block,indicator,lamp_square,lamp_tail,lamp_twin,light_bar,mirror,porthole,rack_cargo,rack_rails,scoop_hood,scoop_side,slats,wing_lip,wing_posts,wing_race"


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
				_turned_box(objTool, trnLug, Vector3(0.06 if intK % 2 == 0 else -0.06, 0.47, 0.0), Vector3(0.3, 0.06, 0.1), TrafficModels.COL_TYRE)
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
		_:
			return null
	objTool.generate_normals()
	return objTool.commit()


static func box(objTool: SurfaceTool, vc3At: Vector3, vc3Size: Vector3, colIn: Color, intPart: int = TrafficModels.Part.FIXED) -> void:
	objTool.set_uv2(Vector2.ZERO)
	TrafficModels._box(objTool, vc3At, vc3Size, colIn, intPart)


static func _turned_box(objTool: SurfaceTool, trnAt: Transform3D, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	var arrBox: Array = mshBox.get_mesh_arrays()
	objTool.set_uv(Vector2.ZERO)
	objTool.set_uv2(Vector2.ZERO)
	objTool.set_color(colIn)
	for intI: int in arrBox[Mesh.ARRAY_INDEX] as PackedInt32Array:
		objTool.add_vertex(trnAt * (vc3At + (arrBox[Mesh.ARRAY_VERTEX] as PackedVector3Array)[intI]))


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
