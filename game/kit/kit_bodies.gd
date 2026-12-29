class_name KitBodies
extends RefCounted
## The bodies of the vehicle kit (VehicleKit), made in code: an eighties coupe, a lifted 4WD van, a low fastback,
## a boxy two-door, a wagon, a big van, a wedge of a race car, and a hearse. The futuristic ones are in KitCyber. Each also says where the other parts go: its mounts.
##
## A body is a hull and a cabin, each drawn as a row of cross-sections (stations) from the nose to the tail:
## [z, bottom, top, half its width at the bottom, half its width at the top], metres. Facing -Z, origin on the
## ground. In the mesh UV.y is where stripes go (1 the sides, 2 the top) and UV2 the spot there, for car_stripes.gdshaderinc.

const INT_ROUND: int = 10
const COL_WARM: Color = Color(1.0, 0.5, 0.14)

## What makes each. hull, cabin: the stations. pillars: from and to along the cabin where its sides are painted, not
## glass. roof: the same for its top. wheels: radius, how far out, the front ones' z, the back ones' z.
const DIC_SHAPES: Dictionary[String, Dictionary] = {
	"coupe": {
		"hull": [[-2.3, 0.3, 0.6, 0.8, 0.78], [-2.1, 0.24, 0.68, 0.88, 0.84], [-0.75, 0.24, 0.86, 0.9, 0.86], [1.5, 0.24, 0.92, 0.9, 0.86],
			[2.12, 0.28, 0.92, 0.89, 0.84], [2.3, 0.36, 0.84, 0.84, 0.8]],
		"cabin": [[-0.9, 0.86, 0.86, 0.82, 0.82], [-0.12, 0.87, 1.23, 0.84, 0.66], [0.8, 0.89, 1.26, 0.84, 0.66], [2.0, 0.92, 0.94, 0.8, 0.72]],
		"pillars": [[-0.16, -0.08], [0.6, 0.7], [1.4, 2.0]], "roof": [-0.12, 0.85],
		"wheels": [0.33, 0.8, -1.42, 1.36],
	},
	"lifted_van": {
		"hull": [[-2.45, 0.72, 1.2, 0.86, 0.84], [-2.3, 0.64, 1.36, 0.94, 0.92], [-2.05, 0.64, 1.5, 0.95, 0.93], [2.3, 0.64, 1.5, 0.95, 0.93],
			[2.45, 0.72, 1.5, 0.9, 0.9]],
		"cabin": [[-2.1, 1.48, 1.48, 0.92, 0.92], [-1.3, 1.5, 2.3, 0.93, 0.8], [2.2, 1.5, 2.34, 0.93, 0.82], [2.43, 1.5, 2.26, 0.9, 0.78]],
		"pillars": [[-1.34, -1.24], [-0.4, -0.26], [1.0, 1.08], [2.1, 2.43]], "roof": [-1.3, 2.43],
		"wheels": [0.42, 0.84, -1.42, 1.42],
	},
	"fastback": {
		"hull": [[-2.15, 0.34, 0.6, 0.76, 0.74], [-1.98, 0.24, 0.7, 0.85, 0.81], [-0.7, 0.22, 0.8, 0.875, 0.82], [0.9, 0.22, 0.84, 0.875, 0.83],
			[2.0, 0.28, 0.72, 0.84, 0.78], [2.15, 0.36, 0.64, 0.78, 0.74]],
		"cabin": [[-0.75, 0.8, 0.8, 0.78, 0.78], [0.0, 0.81, 1.14, 0.8, 0.6], [0.65, 0.83, 1.16, 0.8, 0.6], [1.98, 0.72, 0.74, 0.74, 0.62]],
		"pillars": [[-0.04, 0.04], [0.46, 0.53], [0.98, 1.98]], "roof": [0.0, 0.75],
		"wheels": [0.34, 0.77, -1.33, 1.3],
	},
	"two_door": {
		"hull": [[-2.4, 0.34, 0.84, 0.82, 0.8], [-2.3, 0.26, 0.9, 0.87, 0.85], [-0.75, 0.26, 0.95, 0.875, 0.85], [2.3, 0.26, 0.95, 0.875, 0.85],
			[2.4, 0.34, 0.88, 0.84, 0.82]],
		"cabin": [[-0.85, 0.95, 0.95, 0.82, 0.82], [-0.25, 0.95, 1.42, 0.83, 0.7], [1.1, 0.95, 1.43, 0.83, 0.7], [1.72, 0.95, 0.96, 0.8, 0.76]],
		"pillars": [[-0.29, -0.21], [0.42, 0.52], [1.2, 1.72]], "roof": [-0.25, 1.1],
		"wheels": [0.33, 0.77, -1.48, 1.32],
	},
	"wagon": {
		"hull": [[-2.3, 0.36, 0.76, 0.8, 0.78], [-2.15, 0.26, 0.83, 0.89, 0.86], [-0.7, 0.26, 0.9, 0.9, 0.86], [2.15, 0.26, 0.92, 0.9, 0.87],
			[2.3, 0.34, 0.88, 0.86, 0.84]],
		"cabin": [[-0.9, 0.9, 0.9, 0.84, 0.84], [-0.15, 0.9, 1.35, 0.85, 0.69], [1.7, 0.91, 1.39, 0.86, 0.72], [2.22, 0.92, 0.95, 0.85, 0.8]],
		"pillars": [[-0.19, -0.11], [0.42, 0.5], [1.05, 2.22]], "roof": [-0.15, 1.7],
		"wheels": [0.33, 0.8, -1.42, 1.34],
	},
	"cruiser_van": {
		"hull": [[-2.7, 0.5, 1.06, 0.92, 0.9], [-2.55, 0.4, 1.16, 1.0, 0.96], [-1.75, 0.4, 1.28, 1.025, 0.99], [2.55, 0.4, 1.3, 1.025, 1.0],
			[2.7, 0.5, 1.3, 0.98, 0.97]],
		"cabin": [[-1.9, 1.27, 1.27, 0.97, 0.97], [-1.15, 1.28, 2.1, 0.99, 0.87], [2.5, 1.3, 2.15, 1.0, 0.89], [2.68, 1.3, 2.05, 0.97, 0.85]],
		"pillars": [[-1.2, -1.1], [-0.3, -0.18], [0.62, 0.72], [1.3, 2.68]], "roof": [-1.15, 2.68],
		"wheels": [0.38, 0.91, -1.68, 1.6],
	},
	"wedge": {
		"hull": [[-2.25, 0.2, 0.32, 0.88, 0.84], [-2.1, 0.14, 0.42, 0.98, 0.92], [-1.8, 0.14, 0.64, 1.0, 0.92], [0.9, 0.14, 0.8, 1.0, 0.92],
			[2.1, 0.18, 0.82, 1.0, 0.94], [2.25, 0.3, 0.78, 0.95, 0.9]],
		"cabin": [[-0.85, 0.69, 0.69, 0.72, 0.72], [0.2, 0.74, 1.05, 0.76, 0.54], [0.8, 0.78, 1.07, 0.76, 0.54], [1.75, 0.8, 0.83, 0.7, 0.6]],
		"pillars": [[0.14, 0.24], [0.66, 1.75]], "roof": [0.2, 1.75],
		"wheels": [0.31, 0.88, -1.42, 1.42],
	},
	# Its back is higher than the front, and nearly all window.
	"hearse": {
		"hull": [[-2.95, 0.4, 0.84, 0.86, 0.84], [-2.8, 0.28, 0.93, 0.95, 0.92], [-1.0, 0.28, 1.0, 0.97, 0.93], [2.75, 0.28, 1.02, 0.97, 0.94],
			[2.95, 0.4, 0.98, 0.92, 0.9]],
		"cabin": [[-1.2, 1.0, 1.0, 0.9, 0.9], [-0.5, 1.0, 1.5, 0.91, 0.76], [0.5, 1.0, 1.54, 0.92, 0.77], [0.72, 1.0, 1.76, 0.92, 0.8],
			[2.68, 1.01, 1.8, 0.92, 0.82], [2.9, 1.01, 1.5, 0.9, 0.8]],
		"pillars": [[-0.54, -0.46], [0.42, 0.86], [1.7, 1.78], [2.6, 2.9]], "roof": [-0.5, 2.7],
		"wheels": [0.36, 0.86, -1.85, 1.75],
	},
}

## Where the other parts go on each, metres: the spot, and how much a part is stretched there if not 1. Those on both
## sides are given for the right one, "_R". The wheels' mounts come from "wheels" above.
const DIC_MOUNTS: Dictionary[String, Dictionary] = {
	"coupe": {
		"Hood": [Vector3(-0.36, 0.82, -1.15)], "Engine": [Vector3(0.0, 0.8, -1.35)], "Roof": [Vector3(0.0, 1.24, 0.15)],
		"Roof_Front": [Vector3(0.0, 1.23, 0.0)], "Rack": [Vector3(0.0, 1.25, 0.35), Vector3(0.85, 1.0, 0.33)],
		"Wing": [Vector3(0.0, 0.95, 1.45), Vector3(0.96, 1.15, 1.0)], "Side_R": [Vector3(0.86, 0.72, 0.75)],
		"Bumper_Front": [Vector3(0.0, 0.36, -2.28), Vector3(1.78, 1.0, 1.0)], "Bumper_Back": [Vector3(0.0, 0.36, 2.28), Vector3(1.78, 1.0, 1.0)],
		"Mirror_R": [Vector3(0.93, 0.98, -0.45)], "Lamp_R": [Vector3(0.6, 0.52, -2.31)], "Tail_R": [Vector3(0.57, 0.64, 2.31), Vector3(1.06, 1.0, 1.0)],
		"Indicator_Front_R": [Vector3(0.79, 0.52, -2.29)], "Indicator_Back_R": [Vector3(0.79, 0.64, 2.29)], "Sign": [Vector3(0.0, 1.26, 0.62)],
	},
	"lifted_van": {
		"Hood": [Vector3(0.0, 1.5, -2.0), Vector3(0.6, 0.6, 0.4)], "Engine": [Vector3(0.0, 1.5, -2.0), Vector3(0.7, 0.7, 0.5)],
		"Roof": [Vector3(0.0, 2.31, -0.4)], "Roof_Front": [Vector3(0.0, 2.3, -1.2)], "Rack": [Vector3(0.0, 2.32, 0.55)],
		"Wing": [Vector3(0.0, 2.32, 2.15), Vector3(1.0, 0.6, 1.0)], "Side_R": [Vector3(0.92, 1.3, 0.7)],
		"Bumper_Front": [Vector3(0.0, 0.74, -2.45), Vector3(1.84, 1.0, 1.0)], "Bumper_Back": [Vector3(0.0, 0.76, 2.45), Vector3(1.8, 0.67, 0.67)],
		"Mirror_R": [Vector3(1.04, 1.62, -1.5)], "Lamp_R": [Vector3(0.66, 1.02, -2.42)], "Tail_R": [Vector3(0.63, 1.12, 2.45)],
		"Indicator_Front_R": [Vector3(0.85, 1.02, -2.4)], "Indicator_Back_R": [Vector3(0.85, 1.12, 2.43)], "Sign": [Vector3(0.0, 2.34, -1.02)],
	},
	"fastback": {
		"Hood": [Vector3(0.0, 0.74, -1.2)], "Engine": [Vector3(0.0, 0.72, -1.3)], "Roof": [Vector3(0.0, 1.14, 0.2)],
		"Roof_Front": [Vector3(0.0, 1.13, 0.1)], "Rack": [Vector3(0.0, 1.15, 0.35), Vector3(0.78, 1.0, 0.27)],
		"Back_Window": [Vector3(0.0, 1.0, 1.31), Vector3.ONE, 17.5], "Wing": [Vector3(0.0, 0.72, 1.85), Vector3(0.96, 1.0, 1.0)], "Side_R": [Vector3(0.84, 0.66, 0.65)],
		"Bumper_Front": [Vector3(0.0, 0.34, -2.12), Vector3(1.66, 1.0, 1.0)], "Bumper_Back": [Vector3(0.0, 0.34, 2.12), Vector3(1.66, 1.0, 1.0)],
		"Mirror_R": [Vector3(0.9, 0.9, -0.35)], "Lamp_R": [Vector3(0.59, 0.52, -2.16)], "Tail_R": [Vector3(0.55, 0.54, 2.16), Vector3(1.18, 1.0, 1.0)],
		"Indicator_Front_R": [Vector3(0.77, 0.46, -2.1)], "Indicator_Back_R": [Vector3(0.77, 0.54, 2.12)], "Sign": [Vector3(0.0, 1.15, 0.35)],
	},
	"two_door": {
		"Hood": [Vector3(0.0, 0.92, -1.4)], "Engine": [Vector3(0.0, 0.9, -1.5)], "Roof": [Vector3(0.0, 1.42, 0.2)],
		"Roof_Front": [Vector3(0.0, 1.42, -0.12)], "Rack": [Vector3(0.0, 1.43, 0.42), Vector3(0.92, 1.0, 0.48)],
		"Wing": [Vector3(0.0, 0.95, 2.26), Vector3(1.07, 1.0, 1.0)], "Side_R": [Vector3(0.86, 0.72, 0.6)],
		"Bumper_Front": [Vector3(0.0, 0.44, -2.4), Vector3(1.78, 1.0, 1.0)], "Bumper_Back": [Vector3(0.0, 0.44, 2.4), Vector3(1.78, 1.0, 1.0)],
		"Mirror_R": [Vector3(0.92, 1.05, -0.45)], "Lamp_R": [Vector3(0.6, 0.68, -2.41)], "Tail_R": [Vector3(0.57, 0.68, 2.41), Vector3(0.88, 1.0, 1.0)],
		"Indicator_Front_R": [Vector3(0.79, 0.68, -2.39)], "Indicator_Back_R": [Vector3(0.79, 0.68, 2.39)], "Sign": [Vector3(0.0, 1.43, 0.4)],
	},
	"wagon": {
		"Hood": [Vector3(0.0, 0.86, -1.4)], "Engine": [Vector3(0.0, 0.84, -1.45)], "Roof": [Vector3(0.0, 1.36, 0.4)],
		"Roof_Front": [Vector3(0.0, 1.35, 0.0)], "Rack": [Vector3(0.0, 1.36, 0.85), Vector3(0.84, 0.55, 0.56)],
		"Porthole_R": [Vector3(0.0, 1.15, 1.55), Vector3(0.15, 0.15, 0.15)], "Wing": [Vector3(0.0, 1.38, 1.6), Vector3(0.96, 0.5, 1.0)], "Side_R": [Vector3(0.88, 0.7, 0.6)],
		"Bumper_Front": [Vector3(0.0, 0.42, -2.3), Vector3(1.76, 1.0, 1.0)], "Bumper_Back": [Vector3(0.0, 0.42, 2.3), Vector3(1.76, 1.0, 1.0)],
		"Mirror_R": [Vector3(0.94, 1.0, -0.45)], "Lamp_R": [Vector3(0.6, 0.63, -2.31)], "Tail_R": [Vector3(0.57, 0.7, 2.31), Vector3(0.82, 1.0, 1.0)],
		"Indicator_Front_R": [Vector3(0.79, 0.63, -2.29)], "Indicator_Back_R": [Vector3(0.79, 0.7, 2.29)], "Sign": [Vector3(0.0, 1.38, 0.1)],
	},
	"cruiser_van": {
		"Hood": [Vector3(0.0, 1.2, -2.2), Vector3(0.9, 0.9, 0.9)], "Engine": [Vector3(0.0, 1.18, -2.2), Vector3(0.9, 0.9, 0.8)], "Roof": [Vector3(0.0, 2.12, 0.2)],
		"Roof_Front": [Vector3(0.0, 2.1, -1.0)], "Rack": [Vector3(0.0, 2.12, 1.5), Vector3(1.0, 0.5, 0.67)],
		"Porthole_R": [Vector3(0.0, 1.74, 1.98), Vector3(0.21, 0.21, 0.21)], "Wing": [Vector3(0.0, 2.14, 2.4), Vector3(1.1, 0.6, 1.0)], "Side_R": [Vector3(1.0, 1.05, 0.2)],
		"Bumper_Front": [Vector3(0.0, 0.56, -2.7), Vector3(2.0, 1.0, 1.0)], "Bumper_Back": [Vector3(0.0, 0.56, 2.7), Vector3(2.0, 1.0, 1.0)],
		"Mirror_R": [Vector3(1.12, 1.45, -1.25)], "Lamp_R": [Vector3(0.7, 0.86, -2.71)], "Tail_R": [Vector3(0.67, 0.95, 2.71), Vector3(0.7, 1.0, 1.0)],
		"Indicator_Front_R": [Vector3(0.89, 0.86, -2.69)], "Indicator_Back_R": [Vector3(0.89, 0.95, 2.69)], "Sign": [Vector3(0.0, 2.13, -0.7)],
	},
	"wedge": {
		"Hood": [Vector3(0.0, 0.66, -1.4), Vector3(1.0, 0.8, 1.0)], "Engine": [Vector3(0.0, 0.84, 1.45), Vector3(1.0, 0.7, 0.9)], "Roof": [Vector3(0.0, 1.05, 0.5), Vector3(0.9, 0.8, 0.9)],
		"Roof_Front": [Vector3(0.0, 1.04, 0.3)], "Rack": [Vector3(0.0, 1.06, 0.5), Vector3(0.7, 0.8, 0.24)],
		"Wing": [Vector3(0.0, 0.82, 2.02), Vector3(1.27, 1.0, 1.0)], "Side_R": [Vector3(0.86, 0.86, 1.05)],
		"Bumper_Front": [Vector3(0.0, 0.13, -2.2), Vector3(1.86, 0.46, 2.1)], "Bumper_Back": [Vector3(0.0, 0.32, 2.23), Vector3(1.7, 1.7, 0.63)],
		"Mirror_R": [Vector3(0.88, 0.86, -0.3)], "Lamp_R": [Vector3(0.62, 0.32, -2.2)], "Tail_R": [Vector3(0.59, 0.62, 2.26), Vector3(1.18, 1.0, 1.0)],
		"Indicator_Front_R": [Vector3(0.81, 0.32, -2.18)], "Indicator_Back_R": [Vector3(0.81, 0.62, 2.24)], "Sign": [Vector3(0.0, 1.07, 0.5)],
	},
	"hearse": {
		"Hood": [Vector3(0.0, 0.95, -1.9)], "Engine": [Vector3(0.0, 0.93, -1.95)], "Roof": [Vector3(0.0, 1.53, 0.1)],
		"Roof_Front": [Vector3(0.0, 1.5, -0.35)], "Rack": [Vector3(0.0, 1.78, 1.7), Vector3(1.05, 0.6, 0.66)],
		"Wing": [Vector3(0.0, 1.8, 2.5), Vector3(1.0, 0.5, 1.0)], "Side_R": [Vector3(0.94, 0.75, 0.3)],
		"Bumper_Front": [Vector3(0.0, 0.46, -2.94), Vector3(1.9, 1.0, 1.0)], "Bumper_Back": [Vector3(0.0, 0.46, 2.94), Vector3(1.9, 1.0, 1.0)],
		"Mirror_R": [Vector3(1.0, 1.1, -0.75)], "Lamp_R": [Vector3(0.64, 0.7, -2.95)], "Tail_R": [Vector3(0.6, 0.78, 2.95)],
		"Indicator_Front_R": [Vector3(0.84, 0.7, -2.92)], "Indicator_Back_R": [Vector3(0.84, 0.78, 2.92)], "Sign": [Vector3(0.0, 1.54, 0.05)],
	},
}


## The mounts of one of these bodies, by name.
static func mounts(strBody: String) -> Dictionary[String, Transform3D]:
	var dicOut: Dictionary[String, Transform3D] = {}
	for strMount: String in DIC_MOUNTS[strBody]:
		var arrMount: Array = DIC_MOUNTS[strBody][strMount]
		var vc3At: Vector3 = arrMount[0]
		var basAt: Basis = Basis.IDENTITY
		if arrMount.size() > 2:
			basAt = Basis(Vector3.RIGHT, deg_to_rad(arrMount[2]))
		if strMount.begins_with("Porthole"):
			# Flat against the slope of the cabin's side.
			var arrCabin: Array = DIC_SHAPES[strBody]["cabin"]
			vc3At.x = edge(arrCabin, vc3At.z, vc3At.y)
			basAt = Basis(Vector3.BACK, atan2(edge(arrCabin, vc3At.z, vc3At.y - 0.1) - edge(arrCabin, vc3At.z, vc3At.y + 0.1), 0.2))
		if arrMount.size() > 1:
			basAt = basAt.scaled_local(arrMount[1])
		dicOut[strMount] = Transform3D(basAt, vc3At)
	var arrWheels: Array = DIC_SHAPES[strBody]["wheels"]
	dicOut["Wheel_Front_R"] = Transform3D(Basis.IDENTITY, Vector3(arrWheels[1], arrWheels[0], arrWheels[2]))
	dicOut["Wheel_Back_R"] = Transform3D(Basis.IDENTITY, Vector3(arrWheels[1], arrWheels[0], arrWheels[3]))
	return dicOut


## Adds a body to a mesh.
static func build(objTool: SurfaceTool, strBody: String) -> void:
	var dicShape: Dictionary = DIC_SHAPES[strBody]
	var arrHull: Array = dicShape["hull"]
	# Where the stripes measure from: the nose, the length, the sill and the bottom of the windows.
	var arrSpan: Array[float] = [arrHull[0][0], arrHull[-1][0] - arrHull[0][0], arrHull[2][1], arrHull[3][2]]
	_loft(objTool, arrHull, arrSpan, [], [], true)
	_loft(objTool, dicShape["cabin"], arrSpan, dicShape["pillars"], dicShape["roof"], false)
	var arrWheels: Array = dicShape["wheels"]
	for fltSide: float in [-1.0, 1.0]:
		for fltAt: float in [arrWheels[2], arrWheels[3]]:
			# A dark arch, and the wheel stands out of it.
			disc(objTool, Vector3(fltSide * (edge(arrHull, fltAt, 0.45) + 0.012), arrWheels[0], fltAt), arrWheels[0] * (1.1 if strBody == "wedge" else 1.2), fltSide, TrafficModels.COL_TRIM)
	match strBody:
		"lifted_van":
			# The frame between the wheels, and the steps.
			KitParts.box(objTool, Vector3(0.0, 0.52, 0.0), Vector3(1.0, 0.24, 4.2), TrafficModels.COL_TRIM)
			for fltSide: float in [-1.0, 1.0]:
				KitParts.box(objTool, Vector3(fltSide * 0.95, 0.98, -0.02), Vector3(0.03, 0.09, 1.9), TrafficModels.COL_TRIM)
		"fastback":
			KitParts.box(objTool, Vector3(0.0, 0.5, -2.13), Vector3(0.8, 0.18, 0.06), TrafficModels.COL_TRIM)
		"two_door":
			KitParts.box(objTool, Vector3(0.0, 0.68, -2.4), Vector3(0.84, 0.2, 0.05), TrafficModels.COL_TRIM)
		"wagon":
			KitParts.box(objTool, Vector3(0.0, 0.62, -2.3), Vector3(0.8, 0.16, 0.05), TrafficModels.COL_TRIM)
		"cruiser_van":
			KitParts.box(objTool, Vector3(0.0, 0.84, -2.7), Vector3(1.0, 0.26, 0.05), TrafficModels.COL_TRIM)
		"hearse":
			KitParts.box(objTool, Vector3(0.0, 0.7, -2.95), Vector3(0.86, 0.3, 0.05), KitParts.COL_RIM)
			# What keeps it warm glows along the foot of the back windows, over a rail.
			for fltSide: float in [-1.0, 1.0]:
				KitParts.box(objTool, Vector3(fltSide * 0.93, 1.07, 1.74), Vector3(0.03, 0.06, 1.7), COL_WARM, TrafficModels.Part.INSIDE)
				KitParts.box(objTool, Vector3(fltSide * 0.95, 1.0, 0.9), Vector3(0.04, 0.05, 3.7), KitParts.COL_RIM)


# ---------------------------------------------------------------- the shapes

## A shape through its stations. Its sides and top are glass between arrPillars and off arrRoof, and all paint
## with bolPaint, which also closes its ends.
static func _loft(objTool: SurfaceTool, arrStations: Array, arrSpan: Array[float], arrPillars: Array, arrRoof: Array, bolPaint: bool) -> void:
	var arrCuts: Array[float] = []
	for arrStation: Array in arrStations:
		arrCuts.append(arrStation[0])
	for arrPillar: Array in arrPillars:
		arrCuts.append_array([arrPillar[0], arrPillar[1]])
	arrCuts.append_array(arrRoof)
	arrCuts.sort()
	for intI: int in range(arrCuts.size() - 1):
		if arrCuts[intI + 1] - arrCuts[intI] < 0.001:
			continue
		var fltMid: float = (arrCuts[intI] + arrCuts[intI + 1]) * 0.5
		var bolSides: bool = bolPaint
		for arrPillar: Array in arrPillars:
			bolSides = bolSides or (fltMid > arrPillar[0] and fltMid < arrPillar[1])
		var bolTop: bool = bolPaint or (not arrRoof.is_empty() and fltMid > arrRoof[0] and fltMid < arrRoof[1])
		var arrA: Array[float] = _station(arrStations, arrCuts[intI])
		var arrB: Array[float] = _station(arrStations, arrCuts[intI + 1])
		for fltSide: float in [-1.0, 1.0]:
			_face(objTool, [Vector3(fltSide * arrA[3], arrA[1], arrA[0]), Vector3(fltSide * arrA[4], arrA[2], arrA[0]),
				Vector3(fltSide * arrB[4], arrB[2], arrB[0]), Vector3(fltSide * arrB[3], arrB[1], arrB[0])], Vector3(fltSide, 0.0, 0.0), arrSpan, 1 if bolSides else 0)
		_face(objTool, [Vector3(-arrA[4], arrA[2], arrA[0]), Vector3(arrA[4], arrA[2], arrA[0]), Vector3(arrB[4], arrB[2], arrB[0]),
			Vector3(-arrB[4], arrB[2], arrB[0])], Vector3.UP, arrSpan, 2 if bolTop else 0)
	for intEnd: int in [0, -1]:
		var arrE: Array = arrStations[intEnd]
		_face(objTool, [Vector3(-arrE[3], arrE[1], arrE[0]), Vector3(-arrE[4], arrE[2], arrE[0]), Vector3(arrE[4], arrE[2], arrE[0]),
			Vector3(arrE[3], arrE[1], arrE[0])], Vector3.FORWARD if intEnd == 0 else Vector3.BACK, arrSpan, 3 if bolPaint else 0)


## The cross-section at a z between two stations.
static func _station(arrStations: Array, fltZ: float) -> Array[float]:
	var intI: int = 0
	while intI < arrStations.size() - 2 and fltZ > arrStations[intI + 1][0]:
		intI += 1
	var fltF: float = clampf(inverse_lerp(arrStations[intI][0], arrStations[intI + 1][0], fltZ), 0.0, 1.0)
	var arrOut: Array[float] = [fltZ]
	for intK: int in range(1, 5):
		arrOut.append(lerpf(arrStations[intI][intK], arrStations[intI + 1][intK], fltF))
	return arrOut


## How far out a shape's side is at a z and a height, metres.
static func edge(arrStations: Array, fltZ: float, fltY: float) -> float:
	var arrAt: Array[float] = _station(arrStations, fltZ)
	return lerpf(arrAt[3], arrAt[4], clampf(inverse_lerp(arrAt[1], arrAt[2], fltY), 0.0, 1.0))


## A flat face seen from vc3Out. intPaint: 0 glass, 1 a painted side, 2 a painted top, 3 paint without stripes.
static func _face(objTool: SurfaceTool, arrPoints: Array[Vector3], vc3Out: Vector3, arrSpan: Array[float], intPaint: int) -> void:
	for arrThree: Array in [[0, 1, 2], [0, 2, 3]]:
		var vc3A: Vector3 = arrPoints[arrThree[0]]
		var vc3B: Vector3 = arrPoints[arrThree[1]]
		var vc3C: Vector3 = arrPoints[arrThree[2]]
		var vc3Turn: Vector3 = (vc3B - vc3A).cross(vc3C - vc3A)
		if vc3Turn.length() < 0.00001:
			continue
		var arrCorners: Array[Vector3] = [vc3A, vc3B, vc3C]
		if vc3Turn.dot(vc3Out) > 0.0:
			arrCorners.reverse()
		for vc3P: Vector3 in arrCorners:
			objTool.set_color(TrafficModels.COL_GLASS if intPaint == 0 else Color.WHITE)
			objTool.set_uv(Vector2(float(TrafficModels.Part.FIXED if intPaint == 0 else TrafficModels.Part.PAINT), float(intPaint % 3)))
			objTool.set_uv2(Vector2((vc3P.z - arrSpan[0]) / arrSpan[1], vc3P.x if intPaint == 2 else (vc3P.y - arrSpan[2]) / (arrSpan[3] - arrSpan[2])))
			objTool.add_vertex(vc3P)


## A flat round thing facing out to one side.
static func disc(objTool: SurfaceTool, vc3At: Vector3, fltR: float, fltSide: float, colIn: Color) -> void:
	var arrRound: Array[Vector3] = []
	for intK: int in range(INT_ROUND):
		var fltTurn: float = TAU * (float(intK) + 0.5) / float(INT_ROUND)
		arrRound.append(vc3At + Vector3(0.0, sin(fltTurn), cos(fltTurn)) * fltR)
	fan(objTool, arrRound, fltSide, colIn)


static func fan(objTool: SurfaceTool, arrRound: Array[Vector3], fltSide: float, colIn: Color) -> void:
	objTool.set_uv2(Vector2.ZERO)
	for intK: int in range(1, arrRound.size() - 1):
		flat(objTool, [arrRound[0], arrRound[intK], arrRound[intK + 1]], Vector3(fltSide, 0.0, 0.0), colIn)


static func flat(objTool: SurfaceTool, arrThree: Array[Vector3], vc3Out: Vector3, colIn: Color, intPart: int = TrafficModels.Part.FIXED) -> void:
	if (arrThree[1] - arrThree[0]).cross(arrThree[2] - arrThree[0]).dot(vc3Out) > 0.0:
		arrThree.reverse()
	for vc3P: Vector3 in arrThree:
		objTool.set_color(colIn)
		objTool.set_uv(Vector2(float(intPart), 0.0))
		objTool.add_vertex(vc3P)
