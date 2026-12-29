class_name KitCraft
extends RefCounted
## The bodies of the vehicle kit (VehicleKit) that are not cars: hoverbike, jetski, microlight, bicycle and motorbike.
## The same shapes as the game's placeholders (PlayerModels), with what can be swapped (seat, handlebars, pads, sail, engine...) left
## to KitParts. Facing -Z, metres. Origins as their controllers want them: the hoverbike's in its middle, the jetski's in
## its middle at the waterline, the others' on the ground.

const COL_METAL: Color = Color(0.5, 0.52, 0.56)
## The microlight's wing and the pod under it meet here.
const VC3_HANG: Vector3 = Vector3(0.0, 2.4, -0.1)

## Where the parts go on each: the spot, how much a part is stretched there if not 1, and its turn about x, degrees. Not for
## parts: where the rider sits, holds on and has the feet, the pizza box, and the real headlight.
const DIC_MOUNTS: Dictionary[String, Dictionary] = {
	"hoverbike": {
		"Nose": [Vector3(0.0, 0.12, -0.92)], "Seat": [Vector3(0.0, 0.2, 0.35)], "Bars": [Vector3(0.0, 0.5, -0.5)],
		"Pad_Front": [Vector3(0.0, -0.26, -0.75)], "Pad_Back": [Vector3(0.0, -0.26, 0.75)], "Lamp": [Vector3(0.0, 0.14, -1.19)],
		"Tail": [Vector3(0.0, 0.08, 1.06), Vector3(1.0, 0.5, 1.0)], "Engine": [Vector3(0.0, -0.2, 0.05), Vector3(0.9, 0.8, 0.8)],
		"Exhaust_R": [Vector3(0.28, 0.0, 0.75)], "Side_R": [Vector3(0.24, 0.06, 0.1), Vector3(0.5, 0.8, 0.9)],
		"Glow_R": [Vector3(0.215, -0.1, 0.0), Vector3(1.0, 1.0, 0.8)], "Mirror_R": [Vector3(0.36, 0.62, -0.5)], "Wing": [Vector3(0.0, 0.21, 0.98), Vector3(0.45, 0.7, 0.6)],
		"Indicator_Front_R": [Vector3(0.3, 0.12, -1.0)], "Indicator_Back_R": [Vector3(0.23, 0.12, 1.0)],
		"Delivery": [Vector3(0.0, 0.48, 0.92)], "Rider": [Vector3(0.0, 0.32, 0.3)], "Hands_R": [Vector3(0.3, 0.52, -0.46)], "Feet": [Vector3(0.0, -0.18, 0.0)],
		"Headlight": [Vector3(0.0, 0.14, -1.25)],
	},
	"jetski": {
		"Hood": [Vector3(0.0, 0.5, -0.62), Vector3.ONE, -20.0], "Seat": [Vector3(0.0, 0.33, 0.45), Vector3(1.05, 2.8, 1.39)], "Bars": [Vector3(0.0, 0.86, -0.38)],
		"Lamp": [Vector3(0.0, 0.47, -1.12), Vector3(1.0, 0.7, 1.0)], "Tail": [Vector3(0.0, 0.27, 1.34), Vector3(1.1, 0.5, 1.0)],
		"Glow_R": [Vector3(0.485, 0.17, 0.2)], "Side_R": [Vector3(0.45, 0.42, 0.5), Vector3(0.6, 0.8, 1.0)], "Exhaust_R": [Vector3(0.38, 0.4, 1.05)],
		"Engine": [Vector3(0.0, 0.33, 0.95), Vector3(0.9, 0.7, 0.7)], "Wing": [Vector3(0.0, 0.36, 1.25), Vector3(0.6, 1.0, 0.8)], "Mirror_R": [Vector3(0.36, 0.98, -0.4)],
		"Nose": [Vector3(0.0, 0.3, -1.3), Vector3(1.0, 0.6, 0.8)], "Delivery": [Vector3(0.0, 0.54, 1.18)], "Rider": [Vector3(0.0, 0.74, 0.35)],
		"Hands_R": [Vector3(0.31, 0.88, -0.36)], "Feet": [Vector3(0.0, 0.36, 0.0)], "Headlight": [Vector3(0.0, 0.5, -1.35)],
	},
	"microlight": {
		"Sail": [VC3_HANG], "Nose": [Vector3(0.0, 0.68, -1.3), Vector3(1.0, 1.2, 1.4), -20.0], "Engine": [Vector3(0.0, 0.86, 0.47), Vector3(0.7, 0.7, 0.6)],
		"Propeller": [Vector3(0.0, 1.05, 0.78)], "Lamp": [Vector3(0.0, 0.66, -1.69)], "Tail": [Vector3(0.0, 0.5, 0.79)],
		"Wheel_Front": [Vector3(0.0, 0.22, -1.55)], "Wheel_Back_R": [Vector3(0.92, 0.25, 0.45)], "Seat": [Vector3(0.0, 0.78, -0.1), Vector3(1.3, 0.8, 0.5)],
		"Side_R": [Vector3(0.36, 0.62, -0.4), Vector3(0.6, 0.8, 1.0)], "Glow_R": [Vector3(0.34, 0.5, -0.4), Vector3(1.0, 1.0, 0.7)], "Exhaust_R": [Vector3(0.3, 0.95, 0.6), Vector3(1.0, 1.0, 0.6)],
		"Delivery": [Vector3(0.0, 0.66, 0.55)], "Rider": [Vector3(0.0, 0.95, -0.1)], "Hands_R": [Vector3(0.3, 1.4, -1.05)], "Feet": [Vector3(0.0, 0.5, 0.0)],
		"Headlight": [Vector3(0.0, 0.7, -1.75)],
	},
	"bicycle": {
		"Wheel_Front": [Vector3(0.0, 0.34, -0.52)], "Wheel_Back": [Vector3(0.0, 0.34, 0.52)], "Seat": [Vector3(0.0, 0.9, 0.24)],
		"Bars": [Vector3(0.0, 1.02, -0.34), Vector3(0.8, 0.8, 0.8)], "Lamp": [Vector3(0.0, 0.92, -0.4), Vector3(0.3, 0.6, 1.0)], "Tail": [Vector3(0.0, 0.78, 0.25), Vector3(0.2, 0.4, 0.8)],
		"Engine": [Vector3(0.0, 0.3, 0.05), Vector3(0.35, 0.45, 0.35)], "Glow_R": [Vector3(0.04, 0.55, 0.0), Vector3(0.5, 0.5, 0.2)], "Mirror_R": [Vector3(0.28, 1.1, -0.34), Vector3(0.6, 0.6, 0.6)],
		"Delivery": [Vector3(0.0, 0.98, 0.62)], "Rider": [Vector3(0.0, 0.96, 0.2)], "Hands_R": [Vector3(0.26, 1.02, -0.32)], "Feet": [Vector3(0.0, 0.34, 0.0)],
		"Headlight": [Vector3(0.0, 0.92, -0.48)],
	},
	"motorbike": {
		"Wheel_Front": [Vector3(0.0, 0.33, -0.76)], "Wheel_Back": [Vector3(0.0, 0.33, 0.7)], "Engine": [Vector3(0.0, 0.3, -0.05), Vector3(0.62, 0.72, 0.7)],
		"Seat": [Vector3(0.0, 0.83, 0.36), Vector3(0.85, 0.8, 0.68)], "Bars": [Vector3(0.0, 1.05, -0.42)], "Nose": [Vector3(0.0, 0.9, -0.62), Vector3(0.75, 0.9, 0.6), 12.0],
		"Lamp": [Vector3(0.0, 0.9, -0.79)], "Tail": [Vector3(0.0, 0.85, 1.02), Vector3(0.6, 0.7, 1.0)], "Exhaust_R": [Vector3(0.21, 0.36, 0.5)],
		"Mirror_R": [Vector3(0.31, 1.13, -0.42)], "Indicator_Front_R": [Vector3(0.24, 0.9, -0.68), Vector3(0.8, 0.6, 0.8)], "Indicator_Back_R": [Vector3(0.19, 0.8, 0.98), Vector3(0.8, 0.6, 0.8)],
		"Side_R": [Vector3(0.18, 0.62, 0.3), Vector3(0.5, 0.8, 0.6)], "Glow_R": [Vector3(0.17, 0.26, -0.02), Vector3(1.0, 1.0, 0.35)], "Wing": [Vector3(0.0, 0.92, 0.95), Vector3(0.25, 0.6, 0.6)],
		"Delivery": [Vector3(0.0, 1.12, 0.8)], "Rider": [Vector3(0.0, 0.93, 0.28)], "Hands_R": [Vector3(0.27, 1.06, -0.38)], "Feet": [Vector3(0.0, 0.36, 0.0)],
		"Headlight": [Vector3(0.0, 0.9, -0.9)],
	},
}


static func mounts(strBody: String) -> Dictionary[String, Transform3D]:
	var dicOut: Dictionary[String, Transform3D] = {}
	for strMount: String in DIC_MOUNTS[strBody]:
		var arrMount: Array = DIC_MOUNTS[strBody][strMount]
		var basAt: Basis = Basis(Vector3.RIGHT, deg_to_rad(arrMount[2])) if arrMount.size() > 2 else Basis.IDENTITY
		dicOut[strMount] = Transform3D(basAt.scaled_local(arrMount[1]) if arrMount.size() > 1 else basAt, arrMount[0])
	return dicOut


## One of these bodies as a mesh without a material.
static func make(strBody: String) -> ArrayMesh:
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	objTool.set_smooth_group(-1) # Flat faces.
	match strBody:
		"hoverbike":
			_paint(objTool, Vector3.ZERO, Vector3(0.42, 0.42, 2.1))
			KitParts.bar(objTool, Vector3(0.0, 0.2, -0.62), Vector3(0.0, 0.5, -0.5), 0.07, COL_METAL)
		"jetski":
			KitParts.box(objTool, Vector3(0.0, 0.02, 0.2), Vector3(0.96, 0.34, 2.3), TrafficModels.COL_TRIM)
			_paint(objTool, Vector3(0.0, 0.26, 0.2), Vector3(0.86, 0.18, 2.24))
			# The bow: narrower and tipped up.
			for fltSide: float in [-1.0, 1.0]:
				_paint(objTool, Vector3(fltSide * 0.2, 0.2, -1.12), Vector3(0.42, 0.34, 0.95), Vector3(0.2, fltSide * 0.3, 0.0))
			KitParts.bar(objTool, Vector3(0.0, 0.6, -0.55), Vector3(0.0, 0.86, -0.38), 0.08, COL_METAL)
		"microlight":
			_microlight(objTool)
		"bicycle":
			for arrBar: Array in [[Vector3(0.0, 0.34, 0.52), Vector3(0.0, 0.82, 0.2)], [Vector3(0.0, 0.34, 0.52), Vector3(0.0, 0.32, 0.08)],
					[Vector3(0.0, 0.32, 0.08), Vector3(0.0, 0.88, 0.22)], [Vector3(0.0, 0.32, 0.08), Vector3(0.0, 0.8, -0.34)], [Vector3(0.0, 0.8, 0.2), Vector3(0.0, 0.84, -0.34)]]:
				KitParts.bar(objTool, arrBar[0], arrBar[1], 0.043, Color.WHITE, TrafficModels.Part.PAINT)
			KitParts.bar(objTool, Vector3(0.0, 0.34, -0.52), Vector3(0.0, 1.0, -0.32), 0.04, COL_METAL)
		"motorbike":
			for fltSide: float in [-1.0, 1.0]:
				# The fork, the swing arm and the frame.
				KitParts.bar(objTool, Vector3(fltSide * 0.11, 0.33, -0.76), Vector3(fltSide * 0.11, 1.03, -0.44), 0.05, COL_METAL)
				KitParts.bar(objTool, Vector3(fltSide * 0.12, 0.33, 0.7), Vector3(fltSide * 0.12, 0.42, 0.1), 0.06, TrafficModels.COL_TRIM)
				KitParts.bar(objTool, Vector3(fltSide * 0.12, 0.42, 0.1), Vector3(fltSide * 0.1, 0.84, -0.42), 0.05, TrafficModels.COL_TRIM)
				KitParts.bar(objTool, Vector3(fltSide * 0.12, 0.42, 0.1), Vector3(fltSide * 0.12, 0.8, 0.55), 0.05, TrafficModels.COL_TRIM)
			KitParts.box(objTool, Vector3(0.0, 1.0, -0.45), Vector3(0.28, 0.05, 0.1), COL_METAL)
			_paint(objTool, Vector3(0.0, 0.84, -0.14), Vector3(0.32, 0.26, 0.58), Vector3(0.1, 0.0, 0.0))
			_paint(objTool, Vector3(0.0, 0.8, 0.72), Vector3(0.24, 0.14, 0.62), Vector3(-0.14, 0.0, 0.0))
			_paint(objTool, Vector3(0.0, 0.69, -0.78), Vector3(0.18, 0.04, 0.46), Vector3(-0.1, 0.0, 0.0))
	objTool.generate_normals()
	return objTool.commit()


static func _paint(objTool: SurfaceTool, vc3At: Vector3, vc3Size: Vector3, vc3Turn: Vector3 = Vector3.ZERO) -> void:
	KitParts.turned_box(objTool, Transform3D(Basis.from_euler(vc3Turn), vc3At), Vector3.ZERO, vc3Size, Color.WHITE, TrafficModels.Part.PAINT)


## The pod that hangs under the wing.
static func _microlight(objTool: SurfaceTool) -> void:
	KitParts.bar(objTool, VC3_HANG + Vector3(0.0, 0.1, 0.0), Vector3(0.0, 0.85, 0.25), 0.09, COL_METAL)
	KitParts.bar(objTool, VC3_HANG, Vector3(0.0, 0.3, -1.5), 0.06, COL_METAL)
	# The A-frame, whose bar the pilot holds.
	var vc3Bar: Vector3 = VC3_HANG + Vector3(0.0, -1.0, -0.95)
	for fltSide: float in [-1.0, 1.0]:
		KitParts.bar(objTool, VC3_HANG + Vector3(0.0, 0.05, -0.1), vc3Bar + Vector3(fltSide * 0.65, 0.0, 0.0), 0.05, TrafficModels.COL_TRIM)
	KitParts.bar(objTool, vc3Bar - Vector3(0.65, 0.0, 0.0), vc3Bar + Vector3(0.65, 0.0, 0.0), 0.05, TrafficModels.COL_TRIM)
	_paint(objTool, Vector3(0.0, 0.62, -0.4), Vector3(0.66, 0.36, 1.5), Vector3(0.05, 0.0, 0.0))
	KitParts.turned_box(objTool, Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0.0, 1.15, 0.16)), Vector3.ZERO, Vector3(0.5, 0.65, 0.08), TrafficModels.COL_TRIM)
	var vc3Axle: Vector3 = Vector3(0.0, 0.25, 0.45)
	KitParts.bar(objTool, vc3Axle - Vector3(0.85, 0.0, 0.0), vc3Axle + Vector3(0.85, 0.0, 0.0), 0.05, COL_METAL)
	KitParts.bar(objTool, vc3Axle, vc3Axle + Vector3(0.0, 0.3, -0.15), 0.06, COL_METAL)
