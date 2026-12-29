class_name KitCyber
extends RefCounted
## The futuristic car, van and truck bodies of the vehicle kit (VehicleKit), after Jyve's 30 pictures: open suspension, huge wheels, engines
## you can see, up to eight wheels. The motorbikes and jet bikes are in KitCyberBikes, and their engines, tanks and cages in KitParts.
##
## Each is a hull and a cabin like those in KitBodies, with the wheels out in the open, and simple shapes added: lofts, boxes, bars and tubes.
## Everything is given for the right side: what is off the middle comes on the left too. Facing -Z, origin on the ground, metres.
##
## hull, cabin, pillars, roof: as in KitBodies.DIC_SHAPES. axles: [how far out, z, radius] from the front, two to four of them.
## frame: [from z, to z, half its width, how high]. lofts: [colour, x, stations]. boxes: [colour, middle, size, turn in degrees if any].
## bars: [colour, from, to, how thick]. tubes: [colour, middle, front radius, back radius, length]. mounts: where these differ from what
## _usual_mounts() works out. A colour is a letter, see _colour().

const DIC_SHAPES: Dictionary[String, Dictionary] = {
	"fat_sports": {
		"hull": [[-2.25, 0.3, 0.5, 0.74, 0.68], [-2.05, 0.2, 0.6, 0.8, 0.72], [-0.75, 0.2, 0.8, 0.8, 0.7], [0.55, 0.2, 0.9, 0.84, 0.72], [0.95, 0.5, 0.93, 0.76, 0.68], [2.2, 0.62, 0.86, 0.66, 0.6]],
		"cabin": [[-1.1, 0.75, 0.75, 0.64, 0.64], [-0.1, 0.84, 1.18, 0.68, 0.5], [0.55, 0.9, 1.2, 0.68, 0.5], [1.95, 0.87, 0.9, 0.54, 0.44]],
		"pillars": [[-0.14, -0.05], [0.4, 0.5], [1.15, 1.95]], "roof": [-0.1, 0.5],
		"axles": [[0.99, -1.38, 0.37], [1.02, 1.5, 0.42]], "frame": [-2.0, 2.1, 0.4, 0.34],
		# The humps its round lamps sit in, the bumper, and the stripe along the doors.
		"lofts": [["p", 0.55, [[-2.22, 0.45, 0.72, 0.2, 0.14], [-1.9, 0.5, 0.84, 0.21, 0.15], [-0.8, 0.6, 0.82, 0.18, 0.12]]]],
		"boxes": [["t", Vector3(0.0, 0.36, -2.24), Vector3(1.5, 0.2, 0.16)], ["a", Vector3(0.83, 0.55, -0.05), Vector3(0.03, 0.13, 1.1)]],
		"mounts": {"Lamp_R": [Vector3(0.55, 0.64, -2.24)], "Engine": [Vector3(0.0, 0.5, 1.2), Vector3(1.5, 1.0, 1.0)], "Indicator_Front_R": [Vector3(0.62, 0.38, -2.33), Vector3(2.0, 0.7, 0.5)]},
	},
	"long_buggy": {
		"hull": [[-2.15, 1.0, 1.15, 0.44, 0.36], [-1.2, 0.85, 1.4, 0.56, 0.44], [-0.5, 0.6, 1.5, 0.68, 0.54], [0.6, 0.48, 1.4, 0.7, 0.56], [1.5, 0.82, 1.18, 0.46, 0.36], [2.5, 0.9, 1.05, 0.3, 0.24]],
		"cabin": [[-0.85, 1.42, 1.42, 0.46, 0.46], [-0.3, 1.46, 1.76, 0.5, 0.38], [0.3, 1.42, 1.76, 0.5, 0.38], [1.4, 1.2, 1.23, 0.36, 0.28]],
		"pillars": [[0.5, 1.4]], "roof": [-0.3, 1.4],
		"axles": [[1.0, -2.0, 0.64], [1.0, 2.1, 0.64]], "frame": [-2.2, 2.4, 0.34, 0.62],
		"lofts": [["a", 0.0, [[-2.3, 1.02, 1.2, 0.48, 0.4], [-1.3, 1.08, 1.5, 0.62, 0.5], [-0.62, 1.25, 1.66, 0.64, 0.48]]]],
		"bars": [["t", Vector3(0.5, 1.2, -1.4), Vector3(0.7, 0.45, 0.1), 0.08], ["t", Vector3(0.7, 0.45, 0.1), Vector3(0.6, 0.45, 1.1), 0.08], ["t", Vector3(0.6, 0.45, -1.3), Vector3(0.7, 0.45, 0.1), 0.08]],
		"boxes": [["t", Vector3(0.6, 1.0, 1.0), Vector3(0.14, 0.24, 0.5), Vector3(-25.0, 0.0, 0.0)]],
		"mounts": {"Side_R": [Vector3(0.72, 0.72, -0.65)], "Engine": [Vector3(0.0, 0.98, 1.95), Vector3(0.9, 0.7, 0.8)], "Hood": [Vector3(0.0, 1.5, -1.2)]},
	},
	"hauler": {
		"hull": [[-4.2, 0.8, 1.6, 1.08, 1.04], [-4.0, 0.62, 1.8, 1.2, 1.14], [-2.9, 0.75, 1.9, 1.22, 1.16], [-1.6, 1.3, 1.92, 1.22, 1.16], [-0.3, 0.95, 1.9, 1.14, 1.08]],
		"cabin": [[-4.08, 1.72, 1.72, 1.04, 1.04], [-3.4, 1.86, 2.78, 1.14, 0.94], [-0.9, 1.9, 2.84, 1.14, 0.94], [-0.2, 1.9, 2.4, 1.08, 0.94]],
		"pillars": [[-3.46, -3.32], [-2.6, -0.2]], "roof": [-3.4, -0.2],
		"axles": [[1.08, -2.25, 0.74], [1.08, 1.75, 0.74], [1.08, 3.35, 0.74]], "frame": [-3.9, 4.1, 0.5, 0.95],
		"lofts": [["a", 0.0, [[-0.35, 0.8, 1.72, 1.1, 1.0], [0.5, 0.75, 1.8, 1.12, 0.9], [1.0, 1.1, 1.78, 0.74, 0.66], [4.15, 1.2, 1.62, 0.66, 0.58]]]],
		"boxes": [["t", Vector3(0.0, 1.2, -4.18), Vector3(1.7, 0.5, 0.1)], ["t", Vector3(0.0, 0.62, -4.3), Vector3(2.3, 0.28, 0.4)], ["t", Vector3(0.0, 1.98, 2.0), Vector3(0.8, 0.5, 1.1)],
			["t", Vector3(0.0, 2.2, 2.6), Vector3(0.5, 0.24, 1.0), Vector3(16.0, 0.0, 0.0)], ["t", Vector3(1.2, 2.2, -1.7), Vector3(0.04, 0.36, 0.6)], ["t", Vector3(0.5, 2.9, -2.4), Vector3(0.3, 0.12, 1.2)]],
		"tubes": [["m", Vector3(1.05, 1.1, -0.62), 0.16, 0.16, 0.7]],
		"mounts": {"Engine": [Vector3(0.0, 1.8, 0.4), Vector3(1.6, 1.4, 1.2)], "Bumper_Front": [Vector3(0.0, 0.7, -4.4), Vector3(2.2, 1.6, 1.4)]},
	},
	"armoured_truck": {
		"hull": [[-4.3, 0.7, 1.45, 1.02, 0.98], [-4.05, 0.55, 1.72, 1.18, 1.1], [-3.3, 0.75, 1.86, 1.24, 1.14], [-0.6, 1.2, 1.92, 1.24, 1.12], [0.9, 0.9, 1.9, 1.14, 1.04]],
		"cabin": [[-4.22, 1.55, 1.55, 0.96, 0.96], [-3.2, 1.86, 2.62, 1.12, 0.84], [0.4, 1.9, 2.8, 1.12, 0.86], [1.1, 1.9, 2.3, 1.04, 0.84]],
		"pillars": [[-2.5, 1.1]], "roof": [-3.2, 1.1],
		"axles": [[1.06, -2.85, 0.6], [1.06, -1.5, 0.6], [1.06, 2.35, 0.6], [1.06, 3.7, 0.6]], "frame": [-4.0, 4.3, 0.5, 0.8],
		"lofts": [["p", 0.0, [[0.7, 2.0, 2.5, 0.94, 0.8], [1.3, 1.85, 2.95, 1.14, 0.84], [3.5, 1.95, 2.9, 1.1, 0.82], [4.25, 2.15, 2.6, 0.86, 0.66]]],
			["a", 0.0, [[0.2, 0.75, 1.5, 1.2, 1.1], [1.1, 0.75, 1.75, 1.2, 1.06], [1.75, 1.2, 1.7, 0.9, 0.8]]]],
		"boxes": [["t", Vector3(0.0, 0.62, -4.35), Vector3(2.1, 0.34, 0.4)], ["t", Vector3(1.16, 2.3, -1.2), Vector3(0.04, 0.4, 0.7)], ["t", Vector3(1.0, 2.5, 1.4), Vector3(0.04, 0.3, 0.6)],
			["t", Vector3(0.0, 1.4, 3.0), Vector3(1.4, 0.14, 2.4)], ["t", Vector3(1.0, 1.35, 4.2), Vector3(0.5, 0.06, 0.6), Vector3(-30.0, 0.0, 0.0)]],
		"mounts": {"Roof": [Vector3(0.0, 2.95, 2.4)], "Exhaust_R": [Vector3(0.62, 2.9, 3.3), Vector3(1.6, 1.6, 1.2)]},
	},
	"crew_pickup": {
		"hull": [[-2.6, 0.6, 1.1, 0.84, 0.8], [-2.45, 0.5, 1.3, 0.9, 0.86], [-2.2, 0.5, 1.4, 0.92, 0.88], [0.78, 0.55, 1.42, 0.92, 0.88], [0.8, 0.8, 1.02, 0.9, 0.9], [2.55, 0.85, 1.02, 0.9, 0.9]],
		"cabin": [[-2.4, 1.36, 1.36, 0.86, 0.86], [-1.7, 1.4, 2.14, 0.88, 0.74], [0.6, 1.42, 2.2, 0.88, 0.76], [0.82, 1.42, 2.1, 0.86, 0.74]],
		"pillars": [[-1.76, -1.64], [-0.75, -0.55], [0.35, 0.82]], "roof": [-1.7, 0.82],
		"axles": [[0.92, -1.6, 0.47], [0.92, 1.7, 0.47]], "frame": [-2.3, 2.4, 0.5, 0.6],
		# The sides of the bed, the tailgate, its floor, the mudguards, and the red band by the back seats.
		"boxes": [["p", Vector3(0.88, 1.2, 1.68), Vector3(0.07, 0.42, 1.72)], ["p", Vector3(0.0, 1.2, 2.52), Vector3(1.8, 0.42, 0.07)], ["t", Vector3(0.0, 1.03, 1.66), Vector3(1.7, 0.03, 1.66)],
			["p", Vector3(0.95, 1.0, 1.7), Vector3(0.16, 0.08, 1.1)], ["p", Vector3(0.95, 1.0, -1.6), Vector3(0.12, 0.08, 1.05)], ["a", Vector3(0.79, 2.08, 0.0), Vector3(0.04, 0.12, 1.2)], ["t", Vector3(0.0, 0.95, -2.58), Vector3(0.9, 0.12, 0.06)]],
		"mounts": {"Rack": [Vector3(0.0, 2.18, -0.5), Vector3(0.9, 0.7, 0.8)], "Engine": [Vector3(0.0, 1.04, 1.2), Vector3(1.0, 0.8, 0.8)], "Cage": [Vector3(0.0, 1.05, 0.95), Vector3(1.1, 1.0, 0.3)]},
	},
	"offroad_coupe": {
		"hull": [[-2.25, 0.74, 0.92, 0.5, 0.42], [-1.95, 0.6, 1.02, 0.66, 0.56], [-0.75, 0.5, 1.12, 0.8, 0.68], [0.9, 0.5, 1.16, 0.82, 0.68], [1.6, 0.8, 1.2, 0.64, 0.52], [2.3, 0.88, 1.05, 0.48, 0.38]],
		"cabin": [[-0.85, 1.08, 1.08, 0.6, 0.6], [-0.1, 1.12, 1.52, 0.64, 0.46], [0.55, 1.16, 1.54, 0.64, 0.46], [1.75, 1.15, 1.18, 0.44, 0.34]],
		"pillars": [[-0.15, -0.04], [0.5, 0.62], [1.2, 1.75]], "roof": [-0.1, 0.7],
		"axles": [[1.0, -1.5, 0.57], [1.0, 1.5, 0.57]], "frame": [-2.0, 2.1, 0.4, 0.62],
		"lofts": [["p", 0.72, [[-2.15, 0.88, 0.98, 0.2, 0.12], [-1.5, 1.1, 1.24, 0.2, 0.13], [-0.8, 0.95, 1.08, 0.12, 0.07]]], ["p", 0.72, [[0.9, 1.0, 1.12, 0.1, 0.06], [1.5, 1.14, 1.28, 0.2, 0.13], [2.2, 0.98, 1.06, 0.14, 0.08]]],
			["t", 0.0, [[-0.7, 0.42, 0.6, 0.76, 0.84], [0.7, 0.42, 0.6, 0.76, 0.84]]]],
		"boxes": [["a", Vector3(0.755, 0.98, 0.1), Vector3(0.05, 0.12, 1.7)], ["t", Vector3(0.0, 0.84, -2.24), Vector3(0.7, 0.12, 0.1)]],
		"mounts": {"Lamp_R": [Vector3(0.62, 0.9, -2.2), Vector3(0.85, 0.85, 1.0)], "Side_R": [Vector3(0.62, 0.68, 0.95)]},
	},
	"small_truck": {
		"hull": [[-2.12, 0.74, 1.2, 0.74, 0.7], [-1.97, 0.64, 1.4, 0.8, 0.76], [-1.75, 0.64, 1.5, 0.82, 0.78], [0.0, 0.68, 1.5, 0.82, 0.78], [0.02, 1.0, 1.14, 0.8, 0.8], [2.1, 1.0, 1.14, 0.8, 0.8]],
		"cabin": [[-1.9, 1.46, 1.46, 0.76, 0.76], [-1.32, 1.5, 2.14, 0.78, 0.66], [-0.15, 1.5, 2.18, 0.78, 0.68], [0.04, 1.5, 2.1, 0.76, 0.66]],
		"pillars": [[-1.38, -1.26], [-0.42, 0.04]], "roof": [-1.32, 0.04],
		"axles": [[0.88, -1.32, 0.52], [0.88, 1.4, 0.52]], "frame": [-1.9, 2.0, 0.42, 0.72],
		"boxes": [["p", Vector3(0.79, 1.3, 1.06), Vector3(0.06, 0.34, 2.06)], ["p", Vector3(0.0, 1.3, 2.08), Vector3(1.62, 0.34, 0.06)], ["t", Vector3(0.0, 1.15, 1.05), Vector3(1.52, 0.03, 2.0)],
			["t", Vector3(0.86, 1.1, -1.32), Vector3(0.16, 0.08, 1.15)], ["t", Vector3(0.86, 1.0, 1.4), Vector3(0.16, 0.06, 1.1)], ["a", Vector3(0.0, 1.22, -2.24), Vector3(0.7, 0.4, 0.26)]],
		"mounts": {"Side_R": [Vector3(0.72, 0.82, 0.3), Vector3(0.7, 0.7, 0.5)], "Bed": [Vector3(0.0, 1.16, 1.0)], "Cage": [Vector3(0.0, 1.5, -0.45), Vector3(1.0, 0.72, 0.8)], "Engine": [Vector3(0.0, 1.16, 0.6), Vector3(1.0, 0.9, 0.9)],
			"Rack": [Vector3(0.0, 2.2, -0.65), Vector3(0.95, 0.7, 0.46)]},
	},
	"armoured_carrier": {
		"hull": [[-3.6, 1.25, 1.85, 0.9, 0.86], [-3.35, 1.05, 2.0, 1.04, 0.98], [-2.6, 1.05, 2.1, 1.1, 1.02], [1.8, 1.4, 2.12, 1.0, 0.94], [2.4, 1.6, 2.12, 0.94, 0.88]],
		"cabin": [[-3.55, 1.92, 1.92, 0.86, 0.86], [-2.95, 2.06, 2.76, 1.02, 0.8], [1.7, 2.1, 2.84, 1.0, 0.76], [2.4, 2.1, 2.6, 0.9, 0.72]],
		"pillars": [[-3.02, -2.88], [-2.3, 2.4]], "roof": [-2.95, 2.4],
		"axles": [[1.1, -2.1, 0.8], [1.1, 1.3, 0.8], [1.1, 2.98, 0.8]], "frame": [-3.3, 3.6, 0.46, 1.15],
		"lofts": [["p", 0.0, [[2.55, 1.75, 2.4, 0.86, 0.68], [3.6, 1.75, 2.3, 0.8, 0.62]]]],
		"boxes": [["t", Vector3(0.0, 1.0, -3.62), Vector3(1.8, 0.24, 0.3)], ["t", Vector3(0.0, 1.55, -3.62), Vector3(1.2, 0.4, 0.06)], ["t", Vector3(0.9, 1.35, -0.55), Vector3(0.3, 0.5, 0.9)], ["a", Vector3(1.02, 2.0, 0.6), Vector3(0.03, 0.12, 1.8)]],
		"bars": [["t", Vector3(0.7, 2.6, 2.3), Vector3(0.7, 2.5, 3.6), 0.07]],
		"mounts": {"Roof": [Vector3(0.0, 2.8, 0.6)], "Side_R": [Vector3(0.95, 1.4, 0.2), Vector3(0.7, 0.7, 0.6)]},
	},
	"six_wheel_van": {
		"hull": [[-2.8, 0.8, 1.35, 0.88, 0.85], [-2.65, 0.68, 1.5, 0.94, 0.9], [-2.4, 0.68, 1.6, 0.95, 0.92], [2.5, 0.68, 1.6, 0.95, 0.92], [2.7, 0.78, 1.6, 0.91, 0.9]],
		"cabin": [[-2.55, 1.56, 1.56, 0.9, 0.9], [-1.85, 1.6, 2.4, 0.92, 0.8], [2.5, 1.6, 2.44, 0.92, 0.82], [2.68, 1.6, 2.3, 0.88, 0.78]],
		"pillars": [[-1.91, -1.79], [-0.95, -0.75], [0.35, 0.47], [1.45, 2.68]], "roof": [-1.85, 2.68],
		"axles": [[0.92, -1.75, 0.5], [0.92, 0.7, 0.5], [0.92, 1.85, 0.5]], "frame": [-2.5, 2.5, 0.5, 0.66],
		"lofts": [["a", 0.0, [[-0.35, 1.0, 1.25, 0.955, 0.945], [0.3, 0.98, 1.61, 0.962, 0.93], [1.4, 0.98, 1.61, 0.962, 0.93], [2.0, 1.3, 1.61, 0.955, 0.93]]]],
		"boxes": [["t", Vector3(0.0, 1.2, -2.8), Vector3(1.1, 0.24, 0.06)], ["t", Vector3(0.95, 1.06, -1.75), Vector3(0.14, 0.07, 1.1)], ["t", Vector3(0.95, 1.06, 1.28), Vector3(0.14, 0.07, 2.2)]],
		"mounts": {"Rack": [Vector3(0.0, 2.42, 0.4), Vector3(1.05, 0.8, 1.3)]},
	},
	"rover_buggy": {
		"hull": [[-2.45, 0.72, 0.84, 0.52, 0.42], [-1.6, 0.62, 1.02, 0.66, 0.52], [-0.4, 0.52, 1.24, 0.78, 0.6], [0.6, 0.55, 1.36, 0.8, 0.62], [1.2, 0.95, 1.5, 0.7, 0.56], [2.3, 1.18, 1.56, 0.62, 0.52]],
		"cabin": [[-1.15, 1.12, 1.12, 0.52, 0.52], [0.0, 1.28, 1.64, 0.58, 0.42], [0.45, 1.33, 1.68, 0.58, 0.42], [1.2, 1.46, 1.5, 0.5, 0.4]],
		"pillars": [[0.75, 1.2]], "roof": [0.1, 1.2],
		"axles": [[1.0, -1.55, 0.58], [1.0, 1.7, 0.58]], "frame": [-2.1, 2.2, 0.36, 0.7],
		"lofts": [["t", 0.0, [[-2.5, 0.6, 0.74, 0.5, 0.56], [-1.9, 0.56, 0.7, 0.62, 0.66]]], ["a", 0.0, [[1.25, 1.5, 1.66, 0.4, 0.3], [2.1, 1.54, 1.72, 0.36, 0.26]]]],
		"boxes": [["a", Vector3(0.69, 1.2, 0.55), Vector3(0.06, 0.05, 1.5), Vector3(-7.0, 0.0, 0.0)], ["a", Vector3(0.74, 0.66, -0.75), Vector3(0.1, 0.12, 0.5)]],
		"mounts": {"Roof": [Vector3(0.0, 1.66, 0.4)], "Lamp_R": [Vector3(0.36, 0.8, -2.46), Vector3(1.0, 0.7, 1.0)]},
	},
	"giant_camper": {
		"hull": [[-2.75, 1.3, 1.68, 0.8, 0.74], [-2.55, 1.12, 1.9, 0.92, 0.86], [-2.25, 1.12, 2.0, 0.95, 0.9], [0.8, 1.15, 2.0, 0.95, 0.9], [1.3, 1.55, 2.0, 0.95, 0.9], [2.75, 1.65, 2.0, 0.93, 0.88]],
		"cabin": [[-2.55, 1.96, 1.96, 0.86, 0.86], [-2.05, 2.0, 2.7, 0.9, 0.76], [2.4, 2.0, 2.76, 0.9, 0.78], [2.7, 2.0, 2.5, 0.88, 0.76]],
		"pillars": [[-2.11, -1.99], [-1.35, 0.9], [2.1, 2.7]], "roof": [-2.05, 0.9],
		"axles": [[1.06, -1.75, 0.8], [1.06, 1.85, 0.8]], "frame": [-2.4, 2.5, 0.44, 1.05],
		"boxes": [["t", Vector3(0.0, 1.05, -2.7), Vector3(1.7, 0.2, 0.3)], ["t", Vector3(0.94, 1.1, -0.2), Vector3(0.1, 0.3, 0.9)], ["t", Vector3(0.0, 1.78, -2.7), Vector3(0.42, 0.42, 0.14)]],
		# The arms the back wheels hang on.
		"bars": [["a", Vector3(0.74, 1.35, 0.45), Vector3(0.74, 1.0, 1.05), 0.34], ["a", Vector3(0.74, 1.0, 1.0), Vector3(0.74, 0.8, 1.85), 0.24]],
		"mounts": {"Rack": [Vector3(0.0, 2.72, -0.5), Vector3(1.0, 0.7, 1.0)], "Lamp_R": [Vector3(0.6, 1.6, -2.72)]},
	},
	"tiny_car": {
		"hull": [[-1.6, 0.48, 0.72, 0.5, 0.42], [-1.42, 0.36, 0.86, 0.64, 0.54], [-0.75, 0.3, 0.98, 0.7, 0.6], [0.7, 0.3, 1.0, 0.7, 0.6], [1.15, 0.5, 0.96, 0.62, 0.52], [1.3, 0.6, 0.86, 0.52, 0.42]],
		"cabin": [[-0.85, 0.95, 0.95, 0.56, 0.56], [-0.35, 0.98, 1.42, 0.6, 0.46], [0.45, 1.0, 1.47, 0.6, 0.46], [1.15, 0.96, 1.02, 0.5, 0.4]],
		"pillars": [[-0.4, -0.29], [0.28, 0.4], [0.85, 1.15]], "roof": [-0.35, 0.7],
		"axles": [[0.84, -1.05, 0.38], [0.84, 1.2, 0.38]], "frame": [-1.4, 1.6, 0.34, 0.42],
		"lofts": [["p", 0.5, [[-1.62, 0.55, 0.74, 0.14, 0.09], [-1.35, 0.55, 0.88, 0.17, 0.11], [-0.7, 0.6, 0.96, 0.17, 0.1]]]],
		"boxes": [["t", Vector3(0.84, 0.82, -1.05), Vector3(0.26, 0.05, 0.7)], ["t", Vector3(0.84, 0.82, 1.2), Vector3(0.26, 0.05, 0.7)], ["t", Vector3(0.7, 0.3, 0.0), Vector3(0.12, 0.08, 1.3)]],
		"mounts": {"Engine": [Vector3(0.0, 1.0, 1.45), Vector3(0.8, 0.8, 0.7)], "Lamp_R": [Vector3(0.5, 0.65, -1.63), Vector3(0.8, 0.8, 1.0)], "Wing": [Vector3(0.0, 1.4, 1.05), Vector3(0.8, 1.0, 1.0)], "Rack": [Vector3(0.0, 1.46, 0.1), Vector3(0.7, 0.7, 0.36)]},
	},
	"interceptor": {
		"hull": [[-2.3, 0.24, 0.36, 0.5, 0.42], [-1.6, 0.2, 0.56, 0.58, 0.46], [-0.45, 0.18, 0.8, 0.76, 0.6], [0.8, 0.18, 0.92, 0.88, 0.68], [1.2, 0.45, 0.97, 0.72, 0.6], [2.35, 0.62, 0.9, 0.56, 0.46]],
		"cabin": [[-1.05, 0.68, 0.68, 0.5, 0.5], [0.0, 0.84, 1.16, 0.56, 0.42], [0.7, 0.9, 1.2, 0.58, 0.44], [1.9, 0.92, 0.96, 0.46, 0.36]],
		"pillars": [], "roof": [],
		"axles": [[0.98, -1.4, 0.4], [0.99, 1.6, 0.42]], "frame": [-2.0, 2.2, 0.4, 0.3],
		# The pods ahead of its front wheels, and those ahead of the back ones.
		"lofts": [["p", 0.92, [[-2.45, 0.16, 0.42, 0.26, 0.2], [-2.0, 0.14, 0.58, 0.28, 0.2], [-1.86, 0.2, 0.6, 0.24, 0.16]]], ["p", 0.94, [[-0.2, 0.18, 0.36, 0.1, 0.04], [0.6, 0.18, 0.72, 0.18, 0.1], [1.12, 0.22, 0.7, 0.16, 0.08]]],
			["p", 0.62, [[1.3, 0.92, 0.98, 0.14, 0.08], [2.4, 0.98, 1.16, 0.1, 0.04]]]],
		"boxes": [["t", Vector3(0.0, 0.2, -2.2), Vector3(1.9, 0.05, 0.4)], ["t", Vector3(0.82, 0.4, 0.1), Vector3(0.04, 0.2, 0.7)]],
		"mounts": {"Lamp_R": [Vector3(0.9, 0.34, -2.46), Vector3(1.1, 0.8, 1.0)], "Indicator_Front_R": [Vector3(1.12, 0.34, -2.42)], "Roof": [Vector3(0.0, 1.19, 0.35)]},
	},
	"open_buggy": {
		"hull": [[-2.25, 0.6, 0.86, 0.46, 0.38], [-1.4, 0.54, 1.02, 0.56, 0.46], [-0.6, 0.5, 1.08, 0.68, 0.56], [0.5, 0.5, 1.12, 0.7, 0.58], [0.55, 0.62, 1.44, 0.6, 0.46], [2.15, 1.05, 1.5, 0.46, 0.38]],
		"cabin": [], "pillars": [], "roof": [],
		"axles": [[1.0, -1.6, 0.6], [1.0, 1.65, 0.6]], "frame": [-2.0, 2.1, 0.36, 0.64],
		"lofts": [["p", 0.6, [[-0.8, 0.95, 1.12, 0.1, 0.07], [0.5, 1.1, 1.5, 0.12, 0.08], [2.1, 1.2, 1.52, 0.1, 0.06]]], ["a", 0.6, [[1.2, 1.18, 1.53, 0.125, 0.085], [1.5, 1.2, 1.535, 0.12, 0.08]]]],
		"boxes": [["t", Vector3(0.0, 1.1, -0.05), Vector3(1.06, 0.06, 1.05)], ["t", Vector3(0.27, 1.3, 0.32), Vector3(0.42, 0.62, 0.12), Vector3(12.0, 0.0, 0.0)], ["t", Vector3(0.0, 0.62, -2.25), Vector3(0.8, 0.12, 0.2)]],
		"mounts": {"Cage": [Vector3(0.0, 1.1, -0.05), Vector3(0.92, 0.9, 1.1)], "Roof": [Vector3(0.0, 1.83, 0.0)], "Engine": [Vector3(0.0, 0.62, 1.15), Vector3(1.5, 1.0, 1.0)], "Side_R": [Vector3(0.68, 0.68, 0.05)], "Wing": [Vector3(0.0, 1.52, 2.15), Vector3(0.9, 1.0, 1.2)],
			"Mirror_R": [Vector3(0.74, 1.2, -0.6)]},
	},
	"salt_racer": {
		"hull": [[-2.1, 0.72, 0.9, 0.46, 0.38], [-1.35, 0.62, 1.04, 0.54, 0.44], [-0.65, 0.48, 1.14, 0.74, 0.58], [1.2, 0.44, 1.24, 0.78, 0.6], [1.8, 0.84, 1.22, 0.56, 0.44], [2.5, 0.98, 1.12, 0.46, 0.36]],
		"cabin": [[-1.15, 1.07, 1.07, 0.46, 0.46], [-0.35, 1.16, 1.52, 0.56, 0.42], [0.6, 1.2, 1.55, 0.58, 0.43], [2.1, 1.18, 1.22, 0.44, 0.34]],
		"pillars": [[0.45, 2.1]], "roof": [-0.35, 2.1],
		"axles": [[0.96, -1.95, 0.52], [0.96, 1.95, 0.52]], "frame": [-2.1, 2.3, 0.34, 0.6],
		"lofts": [["a", 0.0, [[-0.7, 0.5, 0.95, 0.745, 0.65], [0.3, 0.46, 0.98, 0.785, 0.67], [0.6, 0.46, 0.7, 0.785, 0.74]]]],
		"mounts": {"Side_R": [Vector3(0.5, 0.78, -1.1), Vector3(0.7, 0.7, 0.7)]},
	},
	"armoured_coupe": {
		"hull": [[-2.25, 0.82, 1.04, 0.72, 0.62], [-1.95, 0.7, 1.12, 0.8, 0.68], [-0.7, 0.52, 1.2, 0.84, 0.7], [0.8, 0.5, 1.26, 0.86, 0.72], [1.4, 0.82, 1.28, 0.74, 0.62], [2.3, 0.94, 1.18, 0.62, 0.52]],
		"cabin": [[-1.0, 1.16, 1.16, 0.62, 0.62], [-0.05, 1.21, 1.62, 0.66, 0.48], [0.55, 1.25, 1.64, 0.66, 0.48], [1.8, 1.24, 1.28, 0.5, 0.4]],
		"pillars": [[-0.1, 0.02], [0.45, 0.6], [1.1, 1.8]], "roof": [-0.05, 1.8],
		"axles": [[1.0, -1.5, 0.56], [1.0, 1.55, 0.56]], "frame": [-2.0, 2.2, 0.4, 0.62],
		"lofts": [["p", 0.92, [[-2.2, 1.02, 1.1, 0.2, 0.14], [-1.5, 1.2, 1.34, 0.26, 0.18], [-0.75, 1.0, 1.16, 0.16, 0.1]]], ["p", 0.9, [[0.85, 1.1, 1.24, 0.12, 0.06], [1.5, 1.2, 1.36, 0.28, 0.18], [2.25, 1.02, 1.14, 0.2, 0.12]]],
			["a", 0.0, [[-2.35, 0.62, 0.66, 0.5, 0.5], [-2.3, 0.5, 0.78, 0.7, 0.62], [-1.85, 0.44, 0.52, 0.56, 0.56]]], ["a", 0.8, [[0.35, 0.5, 1.0, 0.1, 0.06], [0.95, 0.5, 1.22, 0.16, 0.08], [1.15, 0.9, 1.2, 0.14, 0.08]]]],
		"mounts": {"Lamp_R": [Vector3(0.5, 0.94, -2.28), Vector3(1.4, 0.6, 1.0)]},
	},
	"long_hood": {
		"hull": [[-2.45, 1.0, 1.28, 0.74, 0.7], [-2.25, 0.88, 1.38, 0.8, 0.75], [0.2, 0.76, 1.42, 0.82, 0.76], [1.28, 0.76, 1.42, 0.8, 0.74], [1.3, 1.02, 1.4, 0.56, 0.46], [2.4, 1.12, 1.34, 0.46, 0.38]],
		"cabin": [[-0.7, 1.4, 1.4, 0.7, 0.7], [-0.05, 1.41, 1.9, 0.72, 0.58], [0.9, 1.42, 1.94, 0.72, 0.58], [1.3, 1.42, 1.78, 0.68, 0.54]],
		"pillars": [[-0.11, 0.0], [0.72, 1.3]], "roof": [-0.05, 1.3],
		"axles": [[1.06, -1.75, 0.68], [1.06, 1.85, 0.68]], "frame": [-2.2, 2.4, 0.42, 0.86],
		"lofts": [["a", 0.0, [[0.92, 0.8, 1.43, 0.825, 0.765], [1.27, 0.8, 1.43, 0.825, 0.765]]], ["a", 0.0, [[0.92, 1.42, 1.955, 0.735, 0.595], [1.22, 1.42, 1.88, 0.72, 0.57]]], ["t", 0.8, [[1.35, 1.35, 1.42, 0.22, 0.14], [1.85, 1.46, 1.54, 0.3, 0.2], [2.45, 1.28, 1.34, 0.24, 0.16]]]],
		"boxes": [["t", Vector3(0.0, 1.15, -2.44), Vector3(1.4, 0.2, 0.06)], ["t", Vector3(0.79, 1.24, -1.05), Vector3(0.05, 0.24, 0.3)]],
		"mounts": {"Lamp_R": [Vector3(0.45, 1.16, -2.48)], "Engine": [Vector3(0.0, 1.36, 1.85), Vector3(0.9, 0.7, 0.9)]},
	},
	"stretched_van": {
		"hull": [[-2.9, 0.42, 0.84, 0.6, 0.5], [-2.65, 0.26, 1.08, 0.84, 0.72], [-2.2, 0.2, 1.15, 0.9, 0.8], [2.2, 0.2, 1.15, 0.9, 0.8], [2.45, 0.5, 1.15, 0.86, 0.76], [2.95, 0.62, 1.08, 0.72, 0.62]],
		"cabin": [[-2.65, 1.06, 1.06, 0.7, 0.7], [-1.75, 1.14, 1.76, 0.8, 0.62], [1.8, 1.14, 1.82, 0.8, 0.64], [2.8, 1.1, 1.2, 0.64, 0.52]],
		"pillars": [[-1.82, -1.68], [-1.0, -0.88], [-0.02, 0.1], [0.96, 1.08], [1.9, 2.8]], "roof": [-1.75, 2.8],
		"axles": [[0.93, -1.8, 0.4], [0.93, 1.85, 0.4]], "frame": [-2.5, 2.6, 0.5, 0.32],
		"lofts": [["a", 0.0, [[-2.93, 0.4, 0.86, 0.12, 0.2], [-2.66, 0.4, 1.095, 0.12, 0.24], [-2.3, 0.6, 1.16, 0.1, 0.2]]], ["t", 0.0, [[-1.2, 0.16, 0.36, 0.86, 0.93], [1.2, 0.16, 0.36, 0.86, 0.93]]], ["t", 0.0, [[-2.95, 0.2, 0.3, 0.7, 0.66], [-2.4, 0.16, 0.3, 0.92, 0.9]]]],
		"boxes": [["t", Vector3(0.5, 1.84, 0.4), Vector3(0.1, 0.05, 2.0)]],
		"mounts": {"Lamp_R": [Vector3(0.5, 0.72, -2.92)], "Engine": [Vector3(0.0, 0.34, 2.6), Vector3(1.4, 1.0, 0.8)]},
	},
	"raised_camper": {
		"hull": [[-2.3, 1.28, 1.68, 0.74, 0.66], [-2.12, 1.1, 1.9, 0.87, 0.8], [-1.9, 1.1, 1.98, 0.9, 0.84], [2.1, 1.1, 1.98, 0.9, 0.84], [2.28, 1.2, 1.94, 0.84, 0.8]],
		"cabin": [[-2.14, 1.94, 1.94, 0.8, 0.8], [-1.68, 1.98, 2.6, 0.84, 0.72], [2.0, 1.98, 2.64, 0.84, 0.73], [2.24, 1.98, 2.46, 0.8, 0.7]],
		"pillars": [[-1.74, -1.62], [-0.86, -0.74], [0.02, 0.14], [0.9, 1.02], [1.62, 2.24]], "roof": [-1.68, 2.24],
		"axles": [[0.96, -1.42, 0.66], [0.96, 1.45, 0.66]], "frame": [-2.0, 2.1, 0.42, 0.92],
		"boxes": [["t", Vector3(0.88, 1.3, -0.1), Vector3(0.08, 0.36, 0.4)], ["t", Vector3(0.88, 1.5, 1.7), Vector3(0.06, 0.3, 0.4)]],
		"mounts": {"Lamp_R": [Vector3(0.58, 1.52, -2.28)], "Rack": [Vector3(0.0, 2.62, 0.4), Vector3(0.95, 0.7, 1.1)]},
	},
	"engine_racer": {
		"hull": [[-2.25, 0.44, 0.82, 0.7, 0.6], [-2.05, 0.34, 0.94, 0.78, 0.68], [-0.55, 0.34, 1.12, 0.8, 0.66], [0.5, 0.36, 1.2, 0.82, 0.66], [0.95, 0.7, 1.16, 0.66, 0.56]],
		"cabin": [[-0.85, 1.07, 1.07, 0.58, 0.58], [-0.25, 1.14, 1.44, 0.62, 0.48], [0.5, 1.19, 1.48, 0.62, 0.48], [0.95, 1.16, 1.36, 0.56, 0.46]],
		"pillars": [[-0.3, -0.18], [0.12, 0.24], [0.62, 0.95]], "roof": [-0.25, 0.95],
		"axles": [[0.98, -1.4, 0.5], [0.98, 1.75, 0.52]], "frame": [-2.1, 2.2, 0.4, 0.55],
		"lofts": [["a", 0.0, [[-0.7, 0.32, 1.0, 0.81, 0.7], [0.5, 0.34, 1.21, 0.835, 0.67], [0.97, 0.68, 1.17, 0.68, 0.57]]]],
		"boxes": [["t", Vector3(0.0, 0.7, -2.24), Vector3(1.1, 0.26, 0.06)]],
		"mounts": {"Engine": [Vector3(0.0, 0.75, 1.6), Vector3(1.4, 1.3, 1.3)]},
	},
	"dragster": {
		"hull": [[-2.6, 0.6, 0.78, 0.4, 0.3], [-1.6, 0.56, 1.02, 0.5, 0.38], [-0.7, 0.66, 1.26, 0.55, 0.42], [0.4, 0.7, 1.44, 0.58, 0.44], [1.0, 0.85, 1.52, 0.55, 0.42], [2.2, 1.1, 1.5, 0.4, 0.3]],
		"cabin": [[-1.5, 1.05, 1.05, 0.34, 0.34], [-0.6, 1.28, 1.6, 0.42, 0.28], [0.1, 1.4, 1.72, 0.44, 0.3], [0.9, 1.5, 1.56, 0.38, 0.28]],
		"pillars": [[0.3, 0.9]], "roof": [0.1, 0.9],
		"axles": [[0.82, -1.75, 0.33], [0.98, 1.7, 0.64]], "frame": [-2.4, 2.2, 0.32, 0.45],
		"lofts": [["a", 0.0, [[0.35, 0.68, 1.45, 0.6, 0.45], [1.0, 0.84, 1.54, 0.57, 0.43], [2.25, 1.08, 1.53, 0.42, 0.31]]], ["a", 0.0, [[-2.65, 0.2, 0.28, 0.6, 0.55], [-2.0, 0.2, 0.42, 0.6, 0.42]]]],
		"mounts": {"Side_R": [Vector3(0.62, 0.46, -0.1)], "Fin": [Vector3(0.0, 1.5, 1.7)], "Engine": [Vector3(0.0, 0.6, 1.0), Vector3(1.2, 1.0, 1.0)]},
	},
	"desert_hauler": {
		"hull": [[-3.15, 1.1, 1.58, 0.78, 0.72], [-2.95, 0.92, 1.7, 0.86, 0.78], [-1.3, 0.82, 1.76, 0.84, 0.74], [0.5, 0.82, 1.76, 0.8, 0.68], [1.3, 1.05, 1.6, 0.54, 0.44], [3.05, 0.85, 1.08, 0.32, 0.26]],
		"cabin": [[-1.6, 1.74, 1.74, 0.7, 0.7], [-1.25, 1.76, 2.2, 0.74, 0.62], [0.1, 1.77, 2.26, 0.72, 0.58], [1.1, 1.66, 1.74, 0.54, 0.44]],
		"pillars": [[-1.3, -1.18], [-0.6, -0.45], [0.05, 1.1]], "roof": [-1.25, 1.1],
		"axles": [[1.12, -2.15, 0.78], [1.12, 2.55, 0.78]], "frame": [-3.0, 2.9, 0.36, 0.8],
		"lofts": [["a", 0.0, [[-1.62, 2.12, 2.2, 0.72, 0.7], [-1.2, 2.16, 2.25, 0.7, 0.64], [-0.9, 2.18, 2.25, 0.64, 0.6]]]],
		"boxes": [["t", Vector3(0.0, 1.35, -3.14), Vector3(0.9, 0.42, 0.06)], ["a", Vector3(0.755, 1.45, -0.1), Vector3(0.05, 0.4, 0.3)]],
		"mounts": {"Lamp_R": [Vector3(0.62, 1.4, -3.16), Vector3(1.0, 1.7, 1.0)], "Engine": [Vector3(0.0, 1.5, 1.35), Vector3(1.1, 0.9, 1.0)]},
	},
	"tanker": {
		"hull": [[-4.45, 1.0, 1.8, 0.92, 0.86], [-4.15, 0.8, 2.05, 1.14, 1.04], [-3.5, 0.85, 2.18, 1.2, 1.1], [-0.8, 1.45, 2.22, 1.22, 1.12], [0.3, 1.25, 2.22, 1.14, 1.04]],
		"cabin": [[-4.4, 1.8, 1.8, 0.84, 0.84], [-3.5, 2.14, 2.92, 1.06, 0.8], [-0.1, 2.2, 3.0, 1.06, 0.8], [0.3, 2.2, 2.8, 1.0, 0.78]],
		"pillars": [[-2.35, 0.3]], "roof": [-2.6, 0.3],
		"axles": [[1.1, -2.85, 0.72], [1.1, -1.25, 0.72], [1.1, 2.15, 0.72], [1.1, 3.7, 0.72]], "frame": [-4.2, 4.5, 0.5, 1.0],
		"lofts": [["a", 0.0, [[-0.35, 1.2, 2.24, 1.215, 1.1], [0.32, 1.2, 2.24, 1.15, 1.06], [0.85, 1.4, 1.9, 0.8, 0.7]]], ["a", 0.0, [[-0.35, 2.2, 3.01, 1.075, 0.815], [0.32, 2.2, 2.82, 1.02, 0.795]]]],
		"boxes": [["t", Vector3(0.0, 1.0, -4.45), Vector3(1.8, 0.36, 0.3)], ["t", Vector3(0.0, 1.55, -4.45), Vector3(1.1, 0.4, 0.08)]],
		"mounts": {"Tank": [Vector3(0.0, 2.2, 2.55)], "Lamp_R": [Vector3(0.86, 1.3, -4.42), Vector3(1.0, 1.0, 2.0)]},
	},
	# Its tracks are lofts and stay put; the wheels in them turn. The gun is only for show.
	"tank": {
		"hull": [[-3.05, 0.95, 1.15, 1.0, 0.94], [-2.75, 0.55, 1.35, 1.05, 1.0], [-1.7, 0.5, 1.62, 1.05, 1.0], [2.5, 0.5, 1.66, 1.05, 1.0], [3.0, 0.8, 1.5, 1.05, 1.0]],
		"cabin": [], "pillars": [], "roof": [],
		"axles": [[1.4, -1.75, 0.46], [1.4, -0.6, 0.46], [1.4, 0.6, 0.46], [1.4, 1.75, 0.46]], "frame": [-2.4, 2.4, 0.6, 0.6],
		"lofts": [
			# Each track: along the ground, up round both ends, and back along the top; then the guard over it.
			["r", 1.4, [[-2.55, 0.0, 0.1, 0.27, 0.27], [2.45, 0.0, 0.1, 0.27, 0.27]]], ["r", 1.4, [[-3.1, 0.52, 0.86, 0.27, 0.27], [-2.86, 0.18, 1.06, 0.27, 0.27], [-2.5, 0.0, 1.12, 0.27, 0.27], [-2.3, 0.0, 1.12, 0.27, 0.27]]],
			["r", 1.4, [[2.2, 0.0, 1.12, 0.27, 0.27], [2.4, 0.0, 1.12, 0.27, 0.27], [2.8, 0.18, 1.06, 0.27, 0.27], [3.05, 0.52, 0.86, 0.27, 0.27]]], ["r", 1.4, [[-2.4, 1.02, 1.12, 0.27, 0.27], [2.3, 1.02, 1.12, 0.27, 0.27]]],
			["p", 1.38, [[-3.15, 1.0, 1.08, 0.33, 0.33], [-2.6, 1.16, 1.28, 0.33, 0.32], [2.6, 1.16, 1.3, 0.33, 0.32], [3.1, 1.0, 1.08, 0.33, 0.33]]],
			# The turret, and the band round it.
			["p", 0.0, [[-1.45, 1.78, 2.05, 0.6, 0.5], [-1.05, 1.68, 2.3, 0.98, 0.72], [0.9, 1.68, 2.42, 1.1, 0.82], [1.75, 1.76, 2.3, 0.9, 0.7]]], ["a", 0.0, [[0.2, 1.66, 1.9, 1.085, 1.01], [0.6, 1.66, 1.9, 1.105, 1.03]]],
			["t", 0.0, [[-0.7, 1.55, 1.72, 0.9, 0.9], [1.3, 1.55, 1.72, 0.9, 0.9]]]],
		"boxes": [["t", Vector3(0.0, 2.0, -1.5), Vector3(0.62, 0.36, 0.3)], ["t", Vector3(0.45, 2.46, 0.35), Vector3(0.52, 0.12, 0.52)], ["g", Vector3(0.45, 2.44, 0.06), Vector3(0.36, 0.08, 0.06)],
			["t", Vector3(0.0, 1.68, 2.2), Vector3(1.3, 0.05, 0.9)], ["a", Vector3(1.38, 1.24, -2.72), Vector3(0.5, 0.05, 0.3), Vector3(14.0, 0.0, 0.0)], ["t", Vector3(1.38, 1.4, 0.9), Vector3(0.46, 0.24, 1.3)], ["t", Vector3(0.0, 2.1, 1.9), Vector3(1.3, 0.34, 0.3)]],
		"tubes": [["t", Vector3(0.0, 2.0, -2.35), 0.1, 0.13, 1.7], ["t", Vector3(0.0, 2.0, -3.2), 0.16, 0.16, 0.36]],
		"mounts": {"Lamp_R": [Vector3(0.66, 1.3, -2.9), Vector3(0.9, 0.9, 1.0)], "Tail_R": [Vector3(0.82, 1.2, 3.05)], "Roof": [Vector3(-0.4, 2.4, 0.5)], "Antenna": [Vector3(-0.55, 2.35, 1.3)], "Exhaust_R": [Vector3(0.7, 1.66, 2.75)],
			"Indicator_Front_R": [Vector3(1.38, 1.12, -3.16)], "Indicator_Back_R": [Vector3(1.38, 1.12, 3.12)]},
	},
}


## The mounts of one of these bodies, by name.
static func mounts(strBody: String) -> Dictionary[String, Transform3D]:
	var dicShape: Dictionary = DIC_SHAPES[strBody]
	var dicOut: Dictionary[String, Transform3D] = {}
	var dicPlaces: Dictionary = _usual_mounts(dicShape)
	dicPlaces.merge(dicShape["mounts"], true)
	for strMount: String in dicPlaces:
		var arrMount: Array = dicPlaces[strMount]
		var basAt: Basis = Basis(Vector3.RIGHT, deg_to_rad(arrMount[2])) if arrMount.size() > 2 else Basis.IDENTITY
		dicOut[strMount] = Transform3D(basAt.scaled_local(arrMount[1]) if arrMount.size() > 1 else basAt, arrMount[0])
	var arrAxles: Array = dicShape["axles"]
	for intI: int in range(arrAxles.size()):
		var strAxle: String = VehicleKit.STR_AXLES[-1] if intI == arrAxles.size() - 1 else VehicleKit.STR_AXLES[intI]
		dicOut[strAxle + "_R"] = Transform3D(Basis.IDENTITY, Vector3(arrAxles[intI][0], arrAxles[intI][2], arrAxles[intI][1]))
	return dicOut


## Where parts go on a hull and a cabin like these: on the nose, the tail, the bonnet, the roof and the sides.
static func _usual_mounts(dicShape: Dictionary) -> Dictionary:
	var arrHull: Array = dicShape["hull"]
	var arrCabin: Array = dicShape["cabin"]
	var arrNose: Array = arrHull[0]
	var arrEnd: Array = arrHull[-1]
	var fltNoseY: float = lerpf(arrNose[1], arrNose[2], 0.6)
	var fltEndY: float = lerpf(arrEnd[1], arrEnd[2], 0.6)
	var fltHood: float = lerpf(arrNose[0], arrCabin[0][0] if not arrCabin.is_empty() else 0.0, 0.5)
	var arrHood: Array[float] = KitBodies._station(arrHull, fltHood)
	var arrDeck: Array[float] = KitBodies._station(arrHull, arrEnd[0] - 0.25)
	var arrDoor: Array[float] = KitBodies._station(arrHull, 0.2)
	var dicOut: Dictionary = {
		"Lamp_R": [Vector3(arrNose[4] * 0.74, fltNoseY, arrNose[0] - 0.02)], "Tail_R": [Vector3(arrEnd[4] * 0.62, fltEndY, arrEnd[0] + 0.02), Vector3(minf(arrEnd[4] * 1.6, 1.2), 1.0, 1.0)],
		"Indicator_Front_R": [Vector3(arrNose[3] * 0.98, fltNoseY - 0.12, arrNose[0] + 0.04)], "Indicator_Back_R": [Vector3(arrEnd[3] * 1.02, fltEndY, arrEnd[0] - 0.02)],
		"Bumper_Front": [Vector3(0.0, float(arrNose[1]) + 0.05, arrNose[0] - 0.06), Vector3(arrNose[3] * 2.1, 1.0, 1.0)], "Bumper_Back": [Vector3(0.0, float(arrEnd[1]) + 0.05, arrEnd[0] + 0.03), Vector3(arrEnd[3] * 2.0, 1.0, 1.0)],
		"Nose": [Vector3(0.0, fltNoseY, arrNose[0])], "Hood": [Vector3(0.0, arrHood[2] - 0.02, fltHood)], "Engine": [Vector3(0.0, arrDeck[2] - 0.05, arrEnd[0] - 0.6)],
		"Wing": [Vector3(0.0, arrDeck[2] - 0.02, arrEnd[0] - 0.2), Vector3(arrDeck[4] * 1.35, 1.0, 1.0)], "Side_R": [Vector3(KitBodies.edge(arrHull, 0.2, 0.6), lerpf(arrDoor[1], arrDoor[2], 0.35), 0.2)],
		"Exhaust_R": [Vector3(arrEnd[3] * 0.6, float(arrEnd[1]) - 0.02, arrEnd[0] - 0.2)], "Glow_R": [Vector3(KitBodies.edge(arrHull, 0.0, 0.0) + 0.01, arrDoor[1] + 0.06, 0.0)],
	}
	if arrCabin.is_empty():
		return dicOut
	var fltMid: float = (float(arrCabin[1][0]) + float(arrCabin[2][0])) * 0.5
	var fltTop: float = KitBodies._station(arrCabin, fltMid)[2]
	var fltSpan: float = arrCabin[2][0] - arrCabin[1][0]
	dicOut.merge({
		"Roof": [Vector3(0.0, fltTop, fltMid)], "Roof_Front": [Vector3(0.0, arrCabin[1][2], arrCabin[1][0] + 0.1), Vector3(arrCabin[1][4] * 1.5, 1.0, 1.0)],
		"Rack": [Vector3(0.0, fltTop, fltMid), Vector3(arrCabin[1][4] * 1.4, 0.7, maxf(fltSpan / 2.7, 0.3))], "Sign": [Vector3(0.0, fltTop, fltMid)],
		"Mirror_R": [Vector3(float(arrCabin[1][3]) + 0.1, float(arrCabin[1][1]) + 0.12, float(arrCabin[1][0]) - 0.25)], "Antenna": [Vector3(arrCabin[2][4] * 0.75, arrCabin[2][2] - 0.02, arrCabin[2][0])],
	})
	return dicOut


## Adds a body to a mesh.
static func build(objTool: SurfaceTool, strBody: String) -> void:
	var dicShape: Dictionary = DIC_SHAPES[strBody]
	var arrHull: Array = dicShape["hull"]
	# Where the stripes measure from, as in KitBodies.
	var arrSpan: Array[float] = [arrHull[0][0], arrHull[-1][0] - arrHull[0][0], arrHull[2][1], arrHull[3][2]]
	KitBodies._loft(objTool, arrHull, arrSpan, [], [], true)
	_underside(objTool, arrHull, 0.0, "t")
	if not dicShape["cabin"].is_empty():
		KitBodies._loft(objTool, dicShape["cabin"], arrSpan, dicShape["pillars"], dicShape["roof"], false)
	var arrFrame: Array = dicShape["frame"]
	KitParts.box(objTool, Vector3(0.0, arrFrame[3], (arrFrame[0] + arrFrame[1]) * 0.5), Vector3(arrFrame[2] * 2.0, 0.14, arrFrame[1] - arrFrame[0]), TrafficModels.COL_TRIM)
	for arrAxle: Array in dicShape["axles"]:
		_suspension(objTool, arrAxle, arrFrame, KitBodies._station(arrHull, arrAxle[1])[2] - 0.12)
	add_shapes(objTool, dicShape)


## The arms and the springs that hold a pair of wheels, all under fltMost, the top of the body there.
static func _suspension(objTool: SurfaceTool, arrAxle: Array, arrFrame: Array, fltMost: float) -> void:
	for fltSide: float in [-1.0, 1.0]:
		var vc3Hub: Vector3 = Vector3(fltSide * (float(arrAxle[0]) - 0.12), arrAxle[2], arrAxle[1])
		var fltIn: float = fltSide * float(arrFrame[2]) * 0.8
		for fltAlong: float in [-0.24, 0.24]:
			KitParts.bar(objTool, Vector3(fltIn, arrFrame[3], float(arrAxle[1]) + fltAlong), vc3Hub, 0.07, TrafficModels.COL_TRIM)
		KitParts.bar(objTool, Vector3(fltIn, minf(float(arrFrame[3]) + 0.35, fltMost), arrAxle[1]), vc3Hub - Vector3(fltSide * 0.12, 0.0, 0.0), 0.1, KitParts.COL_ACCENT)


# ---------------------------------------------------------------- the simple shapes

## The lofts, boxes, bars and tubes of a shape; for KitCyberBikes too.
static func add_shapes(objTool: SurfaceTool, dicShape: Dictionary) -> void:
	for arrLoft: Array in dicShape.get("lofts", []):
		for fltSide: float in _sides(arrLoft[1]):
			_loft(objTool, arrLoft[2], fltSide * float(arrLoft[1]), arrLoft[0])
	for arrBox: Array in dicShape.get("boxes", []):
		var vc3At: Vector3 = arrBox[1]
		var vc3Turn: Vector3 = (arrBox[3] as Vector3) * (PI / 180.0) if arrBox.size() > 3 else Vector3.ZERO
		for fltSide: float in _sides(vc3At.x):
			var trnBox: Transform3D = Transform3D(Basis.from_euler(Vector3(vc3Turn.x, vc3Turn.y * fltSide, vc3Turn.z * fltSide)), Vector3(vc3At.x * fltSide, vc3At.y, vc3At.z))
			KitParts.turned_box(objTool, trnBox, Vector3.ZERO, arrBox[2], _colour(arrBox[0]), _part(arrBox[0]))
	for arrBar: Array in dicShape.get("bars", []):
		for fltSide: float in _sides(maxf(absf(arrBar[1].x), absf(arrBar[2].x))):
			var vc3Flip: Vector3 = Vector3(fltSide, 1.0, 1.0)
			KitParts.bar(objTool, arrBar[1] * vc3Flip, arrBar[2] * vc3Flip, arrBar[3], _colour(arrBar[0]), _part(arrBar[0]))
	for arrTube: Array in dicShape.get("tubes", []):
		for fltSide: float in _sides(arrTube[1].x):
			KitParts.tube(objTool, arrTube[1] * Vector3(fltSide, 1.0, 1.0), arrTube[2], arrTube[3], arrTube[4], _colour(arrTube[0]), _part(arrTube[0]))


static func _sides(fltX: float) -> Array[float]:
	return [1.0] if is_zero_approx(fltX) else [-1.0, 1.0]


## p the paint, a the second colour, t the dark trim, g glass, m bare metal, r rubber, l a light that is always on.
static func _colour(strCode: String) -> Color:
	match strCode:
		"p":
			return Color.WHITE
		"a":
			return KitParts.COL_ACCENT
		"g":
			return TrafficModels.COL_GLASS
		"m":
			return KitParts.COL_RIM
		"r":
			return TrafficModels.COL_TYRE
		"l":
			return KitParts.COL_GLOW
	return TrafficModels.COL_TRIM


static func _part(strCode: String) -> int:
	return TrafficModels.Part.PAINT if strCode == "p" else TrafficModels.Part.INSIDE if strCode == "l" else TrafficModels.Part.FIXED


## A shape through stations as in KitBodies, all in one colour, closed all round, its middle at fltX.
static func _loft(objTool: SurfaceTool, arrStations: Array, fltX: float, strCode: String) -> void:
	for intI: int in range(arrStations.size() - 1):
		var arrA: Array = arrStations[intI]
		var arrB: Array = arrStations[intI + 1]
		for fltSide: float in [-1.0, 1.0]:
			_quad(objTool, [Vector3(fltX + fltSide * arrA[3], arrA[1], arrA[0]), Vector3(fltX + fltSide * arrA[4], arrA[2], arrA[0]), Vector3(fltX + fltSide * arrB[4], arrB[2], arrB[0]),
				Vector3(fltX + fltSide * arrB[3], arrB[1], arrB[0])], Vector3(fltSide, 0.0, 0.0), strCode)
		_quad(objTool, [Vector3(fltX - arrA[4], arrA[2], arrA[0]), Vector3(fltX + arrA[4], arrA[2], arrA[0]), Vector3(fltX + arrB[4], arrB[2], arrB[0]), Vector3(fltX - arrB[4], arrB[2], arrB[0])], Vector3.UP, strCode)
	_underside(objTool, arrStations, fltX, strCode)
	for intEnd: int in [0, -1]:
		var arrE: Array = arrStations[intEnd]
		_quad(objTool, [Vector3(fltX - arrE[3], arrE[1], arrE[0]), Vector3(fltX - arrE[4], arrE[2], arrE[0]), Vector3(fltX + arrE[4], arrE[2], arrE[0]), Vector3(fltX + arrE[3], arrE[1], arrE[0])],
			Vector3.FORWARD if intEnd == 0 else Vector3.BACK, strCode)


static func _underside(objTool: SurfaceTool, arrStations: Array, fltX: float, strCode: String) -> void:
	for intI: int in range(arrStations.size() - 1):
		var arrA: Array = arrStations[intI]
		var arrB: Array = arrStations[intI + 1]
		_quad(objTool, [Vector3(fltX - arrA[3], arrA[1], arrA[0]), Vector3(fltX + arrA[3], arrA[1], arrA[0]), Vector3(fltX + arrB[3], arrB[1], arrB[0]), Vector3(fltX - arrB[3], arrB[1], arrB[0])], Vector3.DOWN, strCode)


static func _quad(objTool: SurfaceTool, arrPoints: Array[Vector3], vc3Out: Vector3, strCode: String) -> void:
	objTool.set_uv2(Vector2.ZERO)
	KitBodies.flat(objTool, [arrPoints[0], arrPoints[1], arrPoints[2]], vc3Out, _colour(strCode), _part(strCode))
	KitBodies.flat(objTool, [arrPoints[0], arrPoints[2], arrPoints[3]], vc3Out, _colour(strCode), _part(strCode))
