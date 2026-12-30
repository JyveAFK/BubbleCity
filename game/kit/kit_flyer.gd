class_name KitFlyer
extends RefCounted
## The hulls of the vehicle kit (VehicleKit) for flying craft, after Jyve's pictures, and where parts go on each. Their fans, engines, arms and
## the rest are in KitFlyerParts. What goes together on which hull is in FlyerMaker, and whether a craft is safe in FlyerCheck.
##
## Facing -Z, metres, origin on the ground in the middle: a hull floats at the height its landing gear needs, which its mounts stretch to the
## ground. Everything is given for the right side: what is off the middle comes on the left too.
##
## hull: stations from front to back: [z, bottom, widest, top, half width at the bottom, at the widest, at the top, colour from here on].
## More lofts like it: lofts: [colour, x, stations]. rounds: [middle, profile] for round things along z, see lathe().
## boxes, bars, tubes: as in KitCyber. A colour is a letter, see colour().
## arms: where an arm leaves the hull, where its tip is, how large a fan or an engine may be there, and how thick the arm: this makes
## the mounts Arm and Tip, so whatever arm is on it ends where the thing on its tip is.
## mark: how far back the markings are. glow: from and to where a line of light runs along the side. size: how large lamps and gear are.
## mounts: [where, how many times the size, turn in degrees], added to those _usual_mounts() works out, or instead of them.

const COL_WHITE: Color = Color(0.95, 0.97, 1.0)
const COL_CARGO_B: Color = Color(0.16, 0.3, 0.42)
const COL_CARGO_C: Color = Color(0.42, 0.16, 0.11)

const DIC_SHAPES: Dictionary[String, Dictionary] = {
	# ---- Taxis: a small cabin with a lot of glass.
	"air_taxi": {
		"hull": [[-2.3, 1.1, 1.25, 1.4, 0.2, 0.4, 0.3, "t"], [-2.0, 1.0, 1.25, 1.46, 0.35, 0.6, 0.5, "p"], [-1.4, 0.92, 1.25, 1.55, 0.5, 0.85, 0.75, "p"], [0.6, 0.9, 1.3, 1.65, 0.6, 0.95, 0.85, "a"], [0.85, 0.94, 1.34, 1.7, 0.56, 0.9, 0.78, "p"], [1.5, 1.1, 1.55, 2.0, 0.42, 0.7, 0.5, "p"], [2.4, 1.55, 1.75, 2.0, 0.14, 0.24, 0.14]],
		"lofts": [["g", 0.0, [[-2.0, 1.36, 1.4, 1.46, 0.42, 0.45, 0.3], [-1.0, 1.5, 1.75, 2.28, 0.74, 0.79, 0.46, "t"], [-0.88, 1.5, 1.76, 2.32, 0.75, 0.8, 0.48, "g"], [0.3, 1.55, 1.85, 2.46, 0.8, 0.83, 0.52, "p"], [0.9, 1.6, 1.85, 2.4, 0.76, 0.78, 0.46, "p"], [1.7, 1.7, 1.9, 2.1, 0.45, 0.45, 0.25]]]],
		"arms": {"_Front": [Vector3(0.4, 2.3, -0.5), Vector3(2.35, 2.5, -1.4), 1.05, 1.0], "_Mid": [Vector3(0.4, 2.35, 0.05), Vector3(4.0, 2.55, 0.05), 1.0, 1.0], "_Back": [Vector3(0.4, 2.3, 0.6), Vector3(2.35, 2.5, 1.5), 1.05, 1.0]},
		"mark": 0.0, "glow": [-1.3, 0.6], "size": 0.8,
		"mounts": {"Rotor": [Vector3(0.0, 2.4, 0.3), Vector3(3.0, 1.0, 3.0)], "Rotor_Tail": [Vector3(0.2, 2.3, 2.6), 0.55], "Tailfin": [Vector3(0.0, 1.95, 1.9), 0.8], "Tailfin_Low_R": [Vector3(0.24, 1.85, 1.5), 0.8, Vector3(0.0, 0.0, -48.0)], "Sign": [Vector3(0.0, 2.42, 0.6)]},
	},
	# ---- Rocket bikes: an engine with a seat on it.
	"rocket_frame": {
		"rounds": [[Vector3(0.0, 1.05, 0.0), [[-1.75, 0.0, "m"], [-1.62, 0.12, "r"], [-1.64, 0.4, "r"], [-2.1, 0.47, "m"], [-2.15, 0.53, "p"], [-1.95, 0.61, "p"], [-1.5, 0.62, "a"], [-1.3, 0.62, "p"], [-0.5, 0.56, "t"], [-0.4, 0.5, "p"], [0.2, 0.44, "t"], [0.95, 0.36, "t"], [0.95, 0.0]]]],
		"lofts": [["p", 0.0, [[-1.5, 1.45, 1.55, 1.7, 0.2, 0.26, 0.14, "g"], [-1.0, 1.5, 1.68, 1.86, 0.26, 0.3, 0.16, "p"], [-0.3, 1.45, 1.6, 1.72, 0.22, 0.26, 0.14, "t"], [0.9, 1.3, 1.44, 1.52, 0.18, 0.2, 0.14, "a"], [1.0, 1.3, 1.52, 1.72, 0.18, 0.2, 0.12, "a"], [1.9, 1.68, 1.76, 1.82, 0.08, 0.1, 0.06]]],
			["t", 0.6, [[-1.0, 0.8, 0.95, 1.1, 0.1, 0.14, 0.1], [-0.7, 0.72, 0.95, 1.16, 0.14, 0.19, 0.12], [0.6, 0.76, 0.95, 1.1, 0.12, 0.16, 0.1], [0.9, 0.85, 0.95, 1.05, 0.06, 0.08, 0.06]]]],
		"bars": [["m", Vector3(0.42, 1.3, -0.3), Vector3(0.36, 1.35, 0.8), 0.08], ["t", Vector3(0.5, 0.75, 0.3), Vector3(0.3, 0.85, 1.4), 0.07]],
		"mark": -1.0, "size": 0.7,
		"mounts": {"Main": [Vector3(0.0, 1.05, 0.95), 0.9], "Lift_Front": [Vector3(0.0, 0.5, -1.15), 0.8], "Lift_Back": [Vector3(0.0, 0.64, 0.5), 0.8], "Seat": [Vector3(0.0, 1.5, 0.35), Vector3(0.9, 1.0, 0.9)], "Bars": [Vector3(0.0, 1.82, -0.35)], "Tailfin": [Vector3(0.0, 1.62, 1.4), 0.6], "Tailfin_Low_R": [Vector3(0.48, 1.05, 0.75), 0.55, Vector3(0.0, 0.0, -100.0)], "Tail": [Vector3(0.0, 1.76, 1.92), Vector3(0.5, 0.5, 1.0)],
			"Marking_R": [Vector3(0.625, 1.08, -1.0), 0.5], "Lamp_R": [Vector3(0.34, 1.62, -1.62), 0.6], "Antenna": [Vector3(0.1, 1.68, 1.2)], "Skid_R": [Vector3(0.42, 0.62, 0.0), Vector3(0.6, 0.62, 1.5)],
			"Hardpoint_R": [Vector3(0.62, 0.74, 0.0), 0.7], "Rider": [Vector3(0.0, 1.62, 0.25)], "Hands_R": [Vector3(0.27, 1.84, -0.33)], "Feet": [Vector3(0.0, 0.95, 0.4)], "Glow_R": [Vector3(0.76, 0.95, -0.05), Vector3(0.7, 0.7, 1.1)]},
	},
	"dart_frame": {
		"hull": [[-2.3, 0.72, 1.05, 1.4, 0.28, 0.34, 0.26, "a"], [-1.85, 0.68, 1.05, 1.5, 0.32, 0.4, 0.28, "p"], [-0.4, 0.78, 1.15, 1.72, 0.34, 0.42, 0.24, "p"], [0.3, 1.1, 1.35, 1.72, 0.24, 0.3, 0.2, "t"], [0.9, 1.3, 1.42, 1.52, 0.16, 0.2, 0.14]],
		"lofts": [["g", 0.0, [[-1.7, 1.5, 1.52, 1.55, 0.24, 0.25, 0.18], [-0.9, 1.6, 1.68, 1.78, 0.26, 0.27, 0.16], [-0.5, 1.68, 1.72, 1.78, 0.2, 0.2, 0.12]]], ["a", 0.0, [[0.75, 1.42, 1.55, 1.7, 0.16, 0.2, 0.14], [1.1, 1.5, 1.66, 1.9, 0.18, 0.22, 0.14], [2.4, 1.74, 1.8, 1.86, 0.06, 0.08, 0.05]]],
			["t", 0.0, [[-0.5, 0.62, 0.8, 1.1, 0.26, 0.36, 0.3], [0.6, 0.66, 0.9, 1.3, 0.24, 0.34, 0.24]]]],
		"tubes": [["m", Vector3(0.3, 1.24, 0.4), 0.09, 0.09, 0.6]], "bars": [["t", Vector3(0.3, 0.75, -0.3), Vector3(0.34, 1.0, 0.75), 0.09]],
		"boxes": [["r", Vector3(0.0, 1.05, -2.31), Vector3(0.44, 0.44, 0.04)]],
		"mark": -1.1, "size": 0.7,
		"mounts": {"Main": [Vector3(0.0, 0.98, 0.6), 0.95], "Lift_Front_R": [Vector3(0.16, 0.71, -1.5), 0.42], "Lift_Back_R": [Vector3(0.16, 0.66, 0.25), 0.42], "Seat": [Vector3(0.0, 1.62, 0.42), Vector3(0.8, 0.8, 0.7)], "Bars": [Vector3(0.0, 1.86, -0.25)], "Tailfin": [Vector3(0.0, 1.78, 1.8), 0.5], "Tailfin_Low_R": [Vector3(0.48, 1.0, 1.05), 0.55, Vector3(0.0, 0.0, -100.0)], "Tail": [Vector3(0.0, 1.8, 2.42), Vector3(0.4, 0.5, 1.0)], "Antenna": [Vector3(0.05, 1.85, 1.5)],
			"Lamp_R": [Vector3(0.25, 1.32, -2.33), 0.6], "Skid_R": [Vector3(0.3, 0.68, -0.2), Vector3(0.6, 0.68, 1.6)], "Hardpoint_R": [Vector3(0.36, 0.78, -0.9), 0.7], "Rider": [Vector3(0.0, 1.72, 0.3)], "Hands_R": [Vector3(0.27, 1.88, -0.23)], "Feet": [Vector3(0.0, 1.0, 0.4)]},
	},
	# ---- Personal craft: small, quick, all different.
	"sky_racer": {
		"hull": [[-2.8, 0.72, 1.1, 1.6, 0.55, 0.65, 0.5, "a"], [-2.2, 0.6, 1.1, 1.72, 0.64, 0.78, 0.6, "p"], [-0.9, 0.56, 1.12, 1.82, 0.68, 0.84, 0.62, "a"], [-0.55, 0.55, 1.15, 1.84, 0.7, 0.85, 0.62, "p"], [1.2, 0.65, 1.2, 1.8, 0.6, 0.75, 0.5, "p"], [2.2, 0.85, 1.25, 1.62, 0.36, 0.48, 0.32, "t"], [2.6, 0.95, 1.25, 1.5, 0.3, 0.4, 0.25]],
		"lofts": [["g", 0.0, [[-0.95, 1.76, 1.8, 1.84, 0.34, 0.36, 0.26], [-0.2, 1.8, 1.92, 2.16, 0.42, 0.44, 0.26], [0.6, 1.8, 1.94, 2.2, 0.42, 0.44, 0.26, "p"], [1.6, 1.7, 1.76, 1.82, 0.3, 0.3, 0.2]]]],
		"boxes": [["r", Vector3(0.0, 1.14, -2.81), Vector3(0.9, 0.62, 0.05)], ["t", Vector3(0.0, 1.14, -2.83), Vector3(0.92, 0.05, 0.05)], ["t", Vector3(0.7, 0.72, -0.4), Vector3(0.12, 0.16, 1.4)]],
		"mark": -1.6, "glow": [-2.1, -0.9], "size": 0.8,
		"mounts": {"Thrust_R": [Vector3(1.3, 1.25, 1.3), 1.25], "Main": [Vector3(0.0, 1.22, 2.5), 0.55], "Tailfin": [Vector3(0.0, 1.68, 1.9), 0.75], "Tailfin_Low_R": [Vector3(0.42, 1.6, 1.7), 0.7, Vector3(0.0, 0.0, -35.0)], "Lamp_R": [Vector3(0.5, 1.5, -2.82), 0.7]},
		"arms": {"": [Vector3(0.6, 1.2, 0.3), Vector3(2.1, 1.3, 0.8), 0.75, 0.9]},
	},
	"needle": {
		"hull": [[-4.0, 1.0, 1.15, 1.3, 0.12, 0.2, 0.12, "t"], [-3.6, 0.95, 1.18, 1.4, 0.2, 0.3, 0.2, "p"], [-1.8, 0.86, 1.22, 1.56, 0.36, 0.5, 0.36, "p"], [0.4, 0.8, 1.3, 1.8, 0.6, 0.85, 0.55, "p"], [1.6, 0.82, 1.32, 1.86, 0.62, 0.86, 0.56, "a"], [2.2, 0.88, 1.35, 1.82, 0.56, 0.78, 0.48, "p"], [3.3, 1.1, 1.4, 1.7, 0.35, 0.45, 0.3]],
		"lofts": [["g", 0.0, [[-1.5, 1.52, 1.56, 1.6, 0.3, 0.32, 0.22], [-0.7, 1.64, 1.85, 2.22, 0.5, 0.52, 0.28, "t"], [-0.62, 1.64, 1.87, 2.25, 0.5, 0.53, 0.3, "g"], [0.3, 1.72, 1.95, 2.32, 0.52, 0.53, 0.3, "p"], [1.6, 1.8, 1.86, 1.96, 0.4, 0.4, 0.24]]], ["a", 0.0, [[-3.65, 1.36, 1.4, 1.46, 0.1, 0.12, 0.1], [-1.6, 1.52, 1.56, 1.62, 0.12, 0.14, 0.12]]]],
		"mark": 0.9, "glow": [-3.4, -1.9], "size": 0.85,
		"mounts": {"Thrust_R": [Vector3(1.12, 1.8, 2.2), 0.95], "Main": [Vector3(0.0, 1.4, 3.2), 0.6], "Tailfin": [Vector3(0.0, 1.78, 2.5), 1.0], "Tailfin_Low_R": [Vector3(0.4, 1.72, 2.6), 0.95, Vector3(0.0, 0.0, -32.0)], "Lamp_R": [Vector3(0.2, 1.05, -3.9), 0.6]},
		"arms": {"": [Vector3(0.6, 1.15, 1.2), Vector3(2.3, 1.05, 1.9), 0.75, 1.0]},
	},
	"twin_tail": {
		"hull": [[-3.0, 0.9, 1.1, 1.3, 0.2, 0.32, 0.2, "t"], [-2.2, 0.75, 1.15, 1.6, 0.5, 0.72, 0.5, "p"], [-0.2, 0.7, 1.25, 1.95, 0.65, 0.92, 0.6, "p"], [1.2, 0.9, 1.4, 1.95, 0.5, 0.76, 0.5, "a"], [2.0, 1.2, 1.5, 1.75, 0.25, 0.4, 0.25]],
		"lofts": [["g", 0.0, [[-2.75, 1.32, 1.35, 1.38, 0.24, 0.26, 0.18], [-1.7, 1.55, 1.75, 2.1, 0.5, 0.54, 0.3], [-0.5, 1.8, 1.95, 2.28, 0.54, 0.55, 0.3, "p"], [0.8, 1.9, 1.98, 2.12, 0.42, 0.42, 0.26]]], ["p", 0.88, [[-0.1, 1.2, 1.42, 1.62, 0.1, 0.16, 0.1], [0.4, 1.12, 1.42, 1.7, 0.15, 0.22, 0.13], [3.0, 1.28, 1.5, 1.7, 0.1, 0.15, 0.1]]], ["a", 0.72, [[-1.9, 0.82, 1.0, 1.2, 0.1, 0.16, 0.1], [-1.5, 0.76, 1.0, 1.26, 0.16, 0.24, 0.16], [-0.3, 0.76, 1.0, 1.26, 0.16, 0.24, 0.16]]]],
		"mark": -1.0, "size": 0.85,
		"mounts": {"Thrust_R": [Vector3(0.88, 1.5, 3.4), 0.85], "Rotor": [Vector3(0.0, 2.18, 0.3), Vector3(2.5, 1.45, 2.5)], "Tailfin_R": [Vector3(0.88, 1.68, 1.65), 0.85, Vector3(0.0, 0.0, -8.0)], "Main": [Vector3(0.0, 1.46, 1.9), 0.6], "Tail_R": [Vector3(0.45, 1.5, 2.02), 0.7], "Marking_R": [Vector3(1.105, 1.42, 0.9), 0.45]},
		"arms": {"": [Vector3(0.95, 1.5, 0.2), Vector3(2.35, 1.6, 0.3), 0.95, 1.0]},
	},
	# ---- Larger craft, for goods and long trips.
	"sky_truck": {
		"hull": [[-6.2, 1.7, 2.1, 2.5, 1.1, 1.3, 1.1, "t"], [-5.9, 1.5, 2.2, 3.0, 1.2, 1.5, 1.2, "p"], [-4.0, 1.42, 2.3, 3.25, 1.3, 1.65, 1.25, "a"], [-3.6, 1.42, 2.3, 3.3, 1.3, 1.68, 1.26, "p"], [1.5, 1.4, 2.6, 3.9, 1.6, 2.15, 1.5, "p"], [3.6, 1.6, 2.75, 3.85, 1.45, 1.95, 1.25, "a"], [4.4, 1.75, 2.8, 3.75, 1.35, 1.8, 1.15, "t"], [6.0, 2.3, 2.9, 3.4, 0.8, 1.1, 0.7]],
		"lofts": [["g", 0.0, [[-4.6, 3.1, 3.14, 3.18, 0.95, 1.0, 0.8], [-3.7, 3.2, 3.55, 4.1, 1.02, 1.06, 0.7, "t"], [-3.55, 3.2, 3.55, 4.14, 1.02, 1.06, 0.7, "g"], [-2.6, 3.3, 3.6, 4.2, 1.05, 1.08, 0.72, "p"], [-1.0, 3.5, 3.7, 4.05, 1.0, 1.0, 0.7]]], ["t", 0.0, [[-0.4, 3.6, 3.8, 4.2, 0.7, 0.8, 0.5], [1.5, 3.8, 4.1, 4.5, 0.8, 0.9, 0.55], [3.6, 3.7, 3.9, 4.2, 0.6, 0.7, 0.4]]]],
		"boxes": [["r", Vector3(0.0, 2.3, -6.0), Vector3(1.9, 0.5, 0.45)], ["t", Vector3(0.0, 1.75, -6.15), Vector3(2.5, 0.35, 0.4)], ["t", Vector3(1.75, 2.0, -1.5), Vector3(0.3, 0.6, 2.2)], ["m", Vector3(0.45, 4.3, 0.6), Vector3(0.2, 0.3, 1.2)], ["t", Vector3(2.0, 2.0, 1.6), Vector3(0.3, 0.5, 1.6)]],
		"mark": -2.4, "glow": [-3.4, 1.2], "size": 1.6,
		"mounts": {"Thrust_R": [Vector3(3.2, 3.3, 2.8), 2.5], "Main": [Vector3(0.0, 2.85, 5.8), 1.4], "Tailfin": [Vector3(0.0, 3.75, 4.3), 1.7], "Tailfin_Low_R": [Vector3(0.9, 3.55, 4.7), 1.5, Vector3(0.0, 0.0, -40.0)], "Roof_Front": [Vector3(0.0, 4.14, -3.2), 1.4], "Roof": [Vector3(0.0, 4.35, 1.6), 1.3], "Lamp_R": [Vector3(0.95, 2.3, -6.24), 1.6]},
		"arms": {"": [Vector3(1.8, 3.1, 0.2), Vector3(5.2, 3.3, 0.4), 1.9, 1.7]},
	},
	"long_lifter": {
		"hull": [[-9.0, 1.8, 2.2, 2.6, 0.7, 0.95, 0.7, "g"], [-8.6, 1.55, 2.25, 2.95, 0.95, 1.3, 0.95, "t"], [-8.45, 1.5, 2.25, 3.05, 1.0, 1.36, 1.0, "g"], [-7.5, 1.3, 2.3, 3.45, 1.2, 1.7, 1.2, "a"], [-4.6, 1.24, 2.4, 3.6, 1.32, 1.82, 1.26, "p"], [-1.0, 1.2, 2.5, 3.75, 1.4, 1.9, 1.3, "p"], [3.0, 1.4, 2.7, 3.75, 1.3, 1.8, 1.2, "p"], [7.0, 2.4, 3.0, 3.6, 0.6, 1.0, 0.6, "a"], [9.0, 2.9, 3.2, 3.5, 0.3, 0.5, 0.3]],
		"lofts": [["t", 0.0, [[-3.0, 3.6, 3.75, 3.95, 0.6, 0.7, 0.5], [2.0, 3.7, 3.85, 4.05, 0.6, 0.7, 0.5]]], ["t", 1.5, [[-3.4, 1.5, 1.8, 2.1, 0.2, 0.4, 0.2], [1.5, 1.6, 1.9, 2.2, 0.2, 0.4, 0.2]]]],
		"boxes": [["t", Vector3(1.85, 2.5, -5.6), Vector3(0.12, 0.9, 0.7)], ["g", Vector3(1.72, 2.85, -4.9), Vector3(0.12, 0.35, 0.4)]],
		"mark": -6.2, "glow": [-4.4, -1.0], "size": 1.7,
		"mounts": {"Thrust_R": [Vector3(3.4, 3.5, 0.0), 2.0], "Main": [Vector3(0.0, 3.2, 8.7), 0.9], "Tailfin": [Vector3(0.0, 3.45, 7.2), 2.6], "Tailfin_Low_R": [Vector3(0.5, 3.3, 7.6), 2.0, Vector3(0.0, 0.0, -82.0)], "Hatch": [Vector3(0.0, 2.35, 5.6), Vector3(1.3, 1.1, 1.5), Vector3(-30.0, 0.0, 0.0)], "Hardpoint_R": [Vector3(5.6, 3.2, 0.5), 1.6]},
		"arms": {"": [Vector3(1.4, 3.4, -0.2), Vector3(8.8, 3.5, 0.9), 1.5, 2.4]},
	},
	"bubble_lifter": {
		"hull": [[-5.2, 1.3, 1.6, 1.9, 0.5, 0.8, 0.5, "p"], [-3.8, 1.1, 1.8, 2.4, 1.1, 1.6, 1.1, "p"], [-0.5, 1.0, 2.0, 3.1, 1.5, 2.1, 1.5, "a"], [0.6, 1.05, 2.05, 3.15, 1.47, 2.05, 1.45, "p"], [2.5, 1.2, 2.2, 3.2, 1.4, 1.9, 1.3, "a"], [3.0, 1.35, 2.25, 3.15, 1.25, 1.7, 1.15, "t"], [4.8, 1.9, 2.4, 2.8, 0.7, 1.0, 0.6]],
		"lofts": [["g", 0.0, [[-4.6, 1.95, 2.0, 2.06, 0.55, 0.6, 0.42], [-3.4, 2.2, 2.55, 3.1, 1.02, 1.12, 0.6, "t"], [-3.25, 2.24, 2.58, 3.16, 1.04, 1.14, 0.62, "g"], [-1.9, 2.6, 2.95, 3.6, 1.18, 1.22, 0.7, "t"], [-1.75, 2.62, 2.97, 3.62, 1.18, 1.22, 0.7, "p"], [-0.2, 2.9, 3.1, 3.45, 1.0, 1.0, 0.6]]], ["t", 0.0, [[0.0, 3.0, 3.2, 3.5, 0.7, 0.8, 0.5], [2.6, 3.1, 3.3, 3.55, 0.7, 0.8, 0.5], [3.4, 3.0, 3.1, 3.2, 0.4, 0.5, 0.3]]]],
		"mark": -2.8, "glow": [-3.6, -0.6], "size": 1.4,
		"mounts": {"Thrust_R": [Vector3(2.95, 2.75, 1.0), 2.1], "Main": [Vector3(0.0, 2.35, 4.6), 1.1], "Tailfin": [Vector3(0.0, 3.1, 3.3), 1.6], "Tailfin_Low_R": [Vector3(0.95, 2.95, 3.4), 1.6, Vector3(0.0, 0.0, -28.0)]},
		"arms": {"": [Vector3(1.5, 2.8, 0.7), Vector3(5.2, 3.0, 1.3), 1.6, 1.8]},
	},
	"fork_nose": {
		"hull": [[-3.5, 1.3, 1.9, 2.6, 0.9, 1.3, 0.9, "a"], [-1.6, 1.15, 2.0, 2.95, 1.2, 1.65, 1.1, "p"], [3.5, 1.3, 2.2, 3.2, 1.4, 1.9, 1.2, "a"], [4.4, 1.5, 2.3, 3.1, 1.2, 1.65, 1.05, "p"], [6.5, 2.0, 2.5, 2.9, 0.8, 1.1, 0.7]],
		"lofts": [["a", 0.75, [[-7.5, 1.6, 1.8, 2.0, 0.15, 0.25, 0.15, "t"], [-7.1, 1.5, 1.8, 2.12, 0.25, 0.38, 0.25, "a"], [-4.6, 1.42, 1.85, 2.35, 0.34, 0.48, 0.34, "p"], [-2.6, 1.3, 1.95, 2.6, 0.45, 0.6, 0.45]]],
			["g", 0.0, [[-2.6, 2.6, 2.66, 2.74, 0.6, 0.64, 0.45], [-1.5, 2.85, 3.05, 3.45, 0.78, 0.82, 0.46, "t"], [-1.38, 2.86, 3.07, 3.47, 0.78, 0.82, 0.46, "g"], [-0.4, 2.9, 3.12, 3.5, 0.78, 0.8, 0.46, "p"], [2.6, 3.05, 3.15, 3.3, 0.6, 0.6, 0.4]]]],
		"boxes": [["t", Vector3(0.0, 1.8, -4.6), Vector3(1.1, 0.4, 1.0)], ["m", Vector3(0.0, 1.85, -5.6), Vector3(1.0, 0.12, 0.2)]],
		"mark": 0.6, "glow": [-1.4, 3.3], "size": 1.4,
		"mounts": {"Thrust_R": [Vector3(2.85, 2.6, 3.3), 2.1], "Main": [Vector3(0.0, 2.45, 6.3), 1.2], "Tailfin": [Vector3(0.0, 3.1, 4.9), 2.0], "Tailfin_Low_R": [Vector3(1.0, 2.9, 5.0), 1.5, Vector3(0.0, 0.0, -45.0)], "Lamp_R": [Vector3(0.75, 1.8, -7.54), 1.1], "Nose": [Vector3(0.0, 1.8, -5.2), 1.2], "Chin": [Vector3(0.0, 1.45, -3.0), 1.3], "Marking_Nose_R": [Vector3(1.16, 1.85, -6.0), Vector3(1.0, 1.1, 1.4)]},
		"arms": {"": [Vector3(1.4, 2.1, 0.4), Vector3(4.6, 2.0, 1.4), 1.5, 1.8]},
	},
	# ---- Police and private security.
	"gunship": {
		"hull": [[-4.6, 1.4, 1.7, 2.0, 0.3, 0.5, 0.3, "t"], [-4.0, 1.2, 1.8, 2.3, 0.5, 0.78, 0.55, "p"], [-1.5, 1.1, 2.0, 2.9, 0.7, 1.08, 0.8, "a"], [-0.9, 1.12, 2.02, 3.0, 0.7, 1.1, 0.8, "p"], [1.5, 1.2, 2.1, 3.2, 0.7, 1.1, 0.8, "p"], [3.0, 1.7, 2.4, 3.1, 0.45, 0.68, 0.45, "p"], [5.4, 2.4, 2.75, 3.1, 0.22, 0.32, 0.22, "a"], [6.4, 2.6, 2.85, 3.1, 0.16, 0.24, 0.16]],
		"lofts": [["g", 0.0, [[-3.95, 2.18, 2.22, 2.28, 0.42, 0.45, 0.32], [-3.2, 2.35, 2.55, 2.92, 0.56, 0.59, 0.36, "t"], [-3.08, 2.36, 2.57, 2.95, 0.56, 0.59, 0.36, "g"], [-2.4, 2.5, 2.72, 3.0, 0.62, 0.64, 0.4, "t"], [-2.3, 2.55, 2.85, 3.3, 0.62, 0.64, 0.4, "g"], [-1.3, 2.75, 3.05, 3.55, 0.62, 0.63, 0.4, "p"], [0.0, 2.9, 3.05, 3.4, 0.55, 0.55, 0.36]]],
			["t", 0.0, [[-0.4, 3.0, 3.2, 3.5, 0.5, 0.55, 0.36], [0.2, 3.1, 3.3, 3.75, 0.55, 0.6, 0.4], [1.2, 3.1, 3.3, 3.7, 0.55, 0.6, 0.36], [2.4, 3.05, 3.15, 3.25, 0.3, 0.35, 0.2]]], ["t", 0.95, [[-2.4, 1.3, 1.5, 1.75, 0.12, 0.22, 0.14], [-1.9, 1.2, 1.5, 1.85, 0.2, 0.3, 0.2], [-0.4, 1.2, 1.5, 1.85, 0.2, 0.3, 0.2]]]],
		"mark": 0.4, "size": 1.2,
		"mounts": {"Rotor": [Vector3(0.0, 3.68, 0.6), Vector3(4.4, 1.5, 4.4)], "Rotor_Tail": [Vector3(0.32, 3.0, 6.05), 0.85], "Thrust_R": [Vector3(1.35, 3.1, 1.0), 1.3], "Tailfin": [Vector3(0.0, 3.0, 5.7), 0.9], "Tailfin_Low_R": [Vector3(0.3, 2.75, 4.2), 1.0, Vector3(0.0, 0.0, -86.0)],
			"Chin": [Vector3(0.0, 1.22, -3.5), 1.1], "Hardpoint_R": [Vector3(2.05, 1.88, 0.3), 1.1], "Roof": [Vector3(0.0, 3.52, -0.75), 0.9], "Search": [Vector3(0.0, 1.14, -1.7), 1.3], "Gear_Front_R": [Vector3(0.75, 1.25, -1.2), Vector3(1.2, 1.25, 1.2)], "Gear_Back_R": [Vector3(0.55, 1.4, 2.0), Vector3(1.2, 1.4, 1.2)], "Skid_R": [Vector3(0.55, 1.45, 0.6), Vector3(1.2, 1.45, 5.0)]},
		"arms": {"": [Vector3(0.9, 2.05, 0.2), Vector3(3.4, 1.95, 0.4), 1.0, 1.2]},
	},
	"air_apc": {
		"hull": [[-4.0, 1.3, 1.8, 2.2, 0.8, 1.1, 0.8, "t"], [-3.4, 1.0, 1.9, 2.8, 1.1, 1.5, 1.1, "p"], [-0.6, 0.95, 2.0, 3.3, 1.2, 1.7, 1.2, "a"], [0.0, 0.95, 2.0, 3.32, 1.2, 1.7, 1.2, "p"], [3.0, 1.1, 2.0, 3.2, 1.2, 1.6, 1.1, "a"], [3.4, 1.2, 2.02, 3.05, 1.1, 1.5, 1.05, "t"], [4.0, 1.6, 2.1, 2.7, 0.9, 1.2, 0.8]],
		"lofts": [["g", 0.0, [[-3.7, 2.45, 2.48, 2.52, 0.6, 0.62, 0.45], [-2.9, 2.75, 2.95, 3.3, 0.62, 0.64, 0.42, "t"], [-2.78, 2.78, 2.98, 3.34, 0.62, 0.64, 0.42, "g"], [-1.9, 2.95, 3.12, 3.6, 0.64, 0.65, 0.44, "p"], [0.2, 3.2, 3.35, 3.7, 0.6, 0.6, 0.42, "t"], [2.4, 3.15, 3.25, 3.45, 0.5, 0.5, 0.36]]], ["t", 1.45, [[-2.6, 1.1, 1.4, 1.8, 0.14, 0.24, 0.16], [2.4, 1.15, 1.4, 1.8, 0.14, 0.24, 0.16]]]],
		"boxes": [["t", Vector3(0.0, 1.35, -3.8), Vector3(1.9, 0.4, 0.5)], ["g", Vector3(1.6, 2.45, -1.6), Vector3(0.1, 0.16, 0.5)], ["g", Vector3(1.62, 2.45, 1.0), Vector3(0.1, 0.16, 0.5)]],
		"mark": -2.0, "size": 1.3,
		"mounts": {"Thrust_R": [Vector3(2.4, 2.95, 1.6), 1.7], "Main": [Vector3(0.0, 2.1, 3.9), 0.8], "Tailfin": [Vector3(0.0, 3.15, 2.9), 1.1], "Tailfin_Low_R": [Vector3(0.95, 2.95, 3.0), 1.1, Vector3(0.0, 0.0, -30.0)], "Chin": [Vector3(0.0, 1.02, -3.1), 1.2], "Hardpoint_R": [Vector3(2.3, 2.75, 0.1), 1.2], "Roof": [Vector3(0.0, 3.6, 0.5), 1.2], "Search": [Vector3(0.0, 0.97, -1.7), 1.2]},
		"arms": {"": [Vector3(1.1, 2.95, 0.1), Vector3(5.2, 3.25, 0.1), 2.2, 2.0], "_Front": [Vector3(1.1, 2.95, -1.5), Vector3(3.5, 3.2, -2.3), 1.5, 1.3], "_Back": [Vector3(1.1, 2.95, 1.7), Vector3(3.5, 3.2, 2.5), 1.5, 1.3]},
	},
	# ---- For those who can pay.
	"sky_ambulance": {
		"hull": [[-6.0, 1.5, 1.7, 1.9, 0.3, 0.5, 0.3, "a"], [-5.7, 1.42, 1.74, 2.08, 0.46, 0.66, 0.42, "g"], [-3.8, 1.12, 1.88, 2.78, 0.88, 1.2, 0.78, "a"], [-3.6, 1.1, 1.9, 2.82, 0.9, 1.25, 0.8, "p"], [0.5, 1.0, 2.0, 3.1, 1.0, 1.4, 0.95, "p"], [4.0, 1.2, 2.1, 3.0, 0.9, 1.3, 0.85, "a"], [4.25, 1.3, 2.12, 2.98, 0.86, 1.22, 0.8, "p"], [6.0, 1.7, 2.3, 2.8, 0.6, 0.85, 0.5]],
		"lofts": [["t", 0.0, [[-1.6, 2.95, 3.0, 3.06, 0.4, 0.45, 0.3], [0.2, 3.0, 3.1, 3.3, 0.5, 0.55, 0.36], [1.6, 3.0, 3.1, 3.25, 0.45, 0.5, 0.32], [3.0, 2.9, 3.0, 3.06, 0.3, 0.3, 0.2]]]],
		"mark": -2.4, "glow": [-3.4, 3.8], "size": 1.3,
		"mounts": {"Rotor": [Vector3(0.0, 3.2, 0.5), Vector3(4.7, 1.8, 4.7)], "Thrust_R": [Vector3(2.0, 2.65, -0.4), 1.55], "Main": [Vector3(0.0, 2.3, 5.8), 0.6], "Tailfin": [Vector3(0.0, 2.8, 5.0), 1.2], "Tailfin_Low_R": [Vector3(0.65, 2.6, 5.3), 1.1, Vector3(0.0, 0.0, -50.0)], "Hatch": [Vector3(0.0, 2.3, 6.03), Vector3(1.15, 1.05, 1.0)], "Tail_R": [Vector3(0.72, 1.98, 5.98), 0.9]},
		"arms": {"": [Vector3(0.95, 2.6, 0.4), Vector3(4.1, 2.9, 0.7), 1.6, 1.5]},
	},
	"sky_limo": {
		"hull": [[-4.8, 0.82, 0.98, 1.1, 0.36, 0.55, 0.36, "p"], [-3.95, 0.65, 1.0, 1.3, 0.6, 0.86, 0.6, "p"], [-1.75, 0.55, 1.0, 1.45, 0.7, 0.94, 0.7, "p"], [-1.35, 0.5, 1.0, 1.5, 0.9, 1.25, 0.95, "p"], [1.4, 0.5, 1.0, 1.5, 0.9, 1.25, 0.95, "p"], [1.8, 0.55, 1.0, 1.45, 0.7, 0.94, 0.7, "p"], [4.0, 0.7, 1.05, 1.35, 0.55, 0.8, 0.55, "p"], [4.8, 0.95, 1.1, 1.2, 0.32, 0.48, 0.3]],
		"lofts": [["g", 0.0, [[-2.7, 1.36, 1.38, 1.42, 0.5, 0.55, 0.42], [-1.4, 1.44, 1.6, 1.92, 0.74, 0.79, 0.5], [1.5, 1.45, 1.64, 1.96, 0.74, 0.79, 0.5], [3.0, 1.38, 1.4, 1.44, 0.5, 0.55, 0.42]]], ["m", 0.0, [[-4.0, 1.24, 1.31, 1.35, 0.06, 0.07, 0.05], [-2.6, 1.34, 1.4, 1.46, 0.06, 0.07, 0.05]]], ["p", 0.0, [[-0.9, 1.88, 1.93, 1.98, 0.42, 0.5, 0.42], [1.4, 1.9, 1.96, 2.01, 0.42, 0.5, 0.42]]]],
		"boxes": [["m", Vector3(0.0, 0.92, -4.82), Vector3(0.66, 0.14, 0.05)], ["m", Vector3(0.96, 0.62, 0.0), Vector3(0.1, 0.05, 2.7)]],
		"mark": 0.0, "glow": [-1.35, 1.4], "size": 0.8,
		"mounts": {"Tailfin_Low_R": [Vector3(0.35, 1.28, 4.1), 0.7, Vector3(0.0, 0.0, -24.0)], "Tailfin": [Vector3(0.0, 1.32, 4.0), 0.8], "Marking_R": [Vector3(0.07, 1.62, 4.3), 0.3], "Lamp_R": [Vector3(0.34, 1.04, -4.72), 0.8], "Main": [Vector3(0.0, 1.05, 4.7), 0.35], "Roof": [Vector3(0.0, 2.0, 0.4), 0.8]},
		"arms": {"_Front": [Vector3(0.6, 1.0, -2.75), Vector3(1.88, 1.05, -2.75), 0.87, 0.8], "_Back": [Vector3(0.6, 1.0, 2.8), Vector3(1.88, 1.05, 2.8), 0.87, 0.8]},
	},
	# ---- From the airports and skyports.
	"skimmer": {
		"hull": [[-4.9, 1.1, 1.4, 1.7, 0.6, 0.9, 0.6, "a"], [-4.2, 0.9, 1.5, 2.1, 1.0, 1.4, 1.0, "p"], [-2.8, 0.85, 1.55, 2.3, 1.1, 1.5, 1.2, "p"], [3.4, 0.85, 1.55, 2.3, 1.1, 1.5, 1.2, "a"], [4.4, 1.0, 1.6, 2.2, 0.9, 1.3, 0.95, "t"], [5.0, 1.3, 1.65, 2.0, 0.6, 0.9, 0.6]],
		"lofts": [["g", 0.0, [[-4.3, 2.0, 2.04, 2.1, 0.8, 0.86, 0.66], [-2.9, 2.2, 2.6, 3.0, 1.14, 1.14, 0.82, "p"], [-2.6, 2.2, 2.6, 3.04, 1.16, 1.16, 0.84, "l"], [-1.0, 2.2, 2.6, 3.04, 1.16, 1.16, 0.84, "p"], [-0.8, 2.2, 2.6, 3.04, 1.16, 1.16, 0.84, "l"], [0.8, 2.2, 2.6, 3.04, 1.16, 1.16, 0.84, "p"], [1.0, 2.2, 2.6, 3.04, 1.16, 1.16, 0.84, "l"], [2.6, 2.2, 2.6, 3.04, 1.16, 1.16, 0.84, "p"], [4.4, 2.1, 2.2, 2.3, 0.8, 0.8, 0.6]]],
			["p", 0.0, [[-2.8, 2.98, 3.06, 3.12, 0.84, 0.9, 0.7], [3.0, 2.98, 3.06, 3.12, 0.84, 0.9, 0.7]]]],
		"mark": -3.2, "glow": [-2.6, 3.2], "size": 1.0,
		"mounts": {"Thrust_R": [Vector3(2.05, 2.3, 3.2), 1.3], "Main": [Vector3(0.0, 1.65, 4.9), 0.6], "Tailfin": [Vector3(0.0, 2.25, 4.1), 1.2], "Tailfin_Low_R": [Vector3(0.85, 2.1, 4.3), 1.1, Vector3(0.0, 0.0, -35.0)], "Roof": [Vector3(0.0, 3.1, 0.0), 1.0]},
		"arms": {"_Front": [Vector3(1.0, 2.0, -2.6), Vector3(2.85, 2.1, -2.9), 1.15, 1.0], "_Back": [Vector3(1.0, 2.0, 1.6), Vector3(2.85, 2.1, 1.4), 1.15, 1.0]},
	},
	"airliner": {
		"rounds": [[Vector3(0.0, 4.4, 0.0), [[-17.0, 0.0, "p"], [-16.5, 0.75, "p"], [-15.6, 1.25, "g"], [-14.7, 1.62, "p"], [-13.0, 1.95, "p"], [-11.5, 2.0, "a"], [-11.0, 2.0, "p"], [9.0, 2.0, "a"], [9.8, 1.94, "p"], [14.0, 1.1, "p"], [16.8, 0.4, "t"], [17.0, 0.0]], 14]],
		"boxes": [["l", Vector3(1.97, 4.75, -4.0), Vector3(0.1, 0.34, 13.0)], ["l", Vector3(1.97, 4.75, 6.0), Vector3(0.1, 0.34, 5.6)], ["t", Vector3(1.98, 4.5, -11.9), Vector3(0.1, 1.5, 0.9)], ["t", Vector3(0.0, 2.55, 0.5), Vector3(2.6, 0.7, 7.0)]],
				"mounts": {"Thrust_R": [Vector3(5.6, 3.1, -1.4), 1.9], "Lift_Front_R": [Vector3(0.9, 2.6, -7.5), 2.0], "Lift_Back_R": [Vector3(0.9, 2.6, 7.0), 2.0], "Tailfin": [Vector3(0.0, 5.9, 13.6), 5.0], "Tailfin_Low_R": [Vector3(0.7, 4.7, 14.4), 3.4, Vector3(0.0, 0.0, -84.0)], "Main": [Vector3(0.0, 4.4, 16.5), 0.8],
			"Nose": [Vector3(0.0, 3.9, -16.8), 1.5], "Lamp_R": [Vector3(0.65, 3.7, -16.35), 1.4], "Tail_R": [Vector3(0.28, 4.4, 16.9), 1.2], "Roof": [Vector3(0.0, 6.38, 0.0), 1.6], "Belly": [Vector3(0.0, 2.25, 0.5), 2.0], "Chin": [Vector3(0.0, 2.5, -12.5), 2.0], "Search": [Vector3(0.0, 2.45, -10.0), 2.0], "Antenna": [Vector3(0.0, 6.35, -8.0), 1.6],
			"Marking_R": [Vector3(2.02, 4.3, -9.4), 1.8], "Glow_R": [Vector3(2.0, 4.1, 0.0), Vector3(1.5, 1.5, 17.0)], "Hardpoint_R": [Vector3(8.4, 3.7, 1.0), 2.0], "Gear_Front_R": [Vector3(0.7, 2.7, -11.0), Vector3(2.4, 2.7, 2.4)], "Gear_Back_R": [Vector3(1.7, 2.7, 2.6), Vector3(3.0, 2.7, 3.0)]},
		"arms": {"": [Vector3(1.4, 3.7, 0.0), Vector3(15.5, 4.7, 5.0), 1.3, 4.6]},
	},
	# A fat body with a ramp at the back, under a high wing: goods go in and out of it in the airports' hangars.
	"freighter": {
		"rounds": [[Vector3(0.0, 4.2, 0.0), [[-15.0, 0.0, "t"], [-14.8, 0.9, "p"], [-13.6, 1.9, "p"], [-11.6, 2.7, "p"], [-10.0, 2.95, "a"], [-9.3, 3.0, "p"], [6.0, 3.0, "a"], [6.8, 2.95, "p"], [8.0, 2.8, "p"]], 16]],
		"lofts": [["p", 0.0, [[7.0, 1.3, 4.2, 7.0, 2.0, 2.9, 1.6, "p"], [11.0, 2.9, 4.9, 7.0, 1.6, 2.2, 1.2, "p"], [16.5, 5.3, 6.1, 6.9, 0.5, 0.8, 0.5, "t"], [17.0, 5.6, 6.1, 6.6, 0.3, 0.5, 0.3]]],
			["g", 0.0, [[-14.2, 4.9, 5.0, 5.1, 1.0, 1.1, 0.9], [-13.0, 5.2, 5.8, 6.3, 1.6, 1.7, 1.1, "t"], [-12.8, 5.2, 5.9, 6.4, 1.7, 1.75, 1.1]]],
			["a", 2.7, [[-4.0, 1.5, 2.2, 2.9, 0.3, 0.7, 0.3, "a"], [-3.0, 1.2, 2.2, 3.1, 0.6, 0.9, 0.4, "a"], [4.5, 1.2, 2.2, 3.1, 0.6, 0.9, 0.4, "a"], [6.0, 1.5, 2.2, 2.9, 0.3, 0.7, 0.3]]]],
		"boxes": [["t", Vector3(0.0, 7.1, 0.2), Vector3(3.6, 0.5, 6.4)], ["t", Vector3(2.96, 4.0, -7.6), Vector3(0.1, 2.0, 1.1)], ["l", Vector3(2.98, 5.3, -7.6), Vector3(0.1, 0.16, 1.1)]],
		"size": 2.6,
		"mounts": {"Thrust_R": [Vector3(6.2, 5.3, -1.0), 1.8], "Main": [Vector3(0.0, 6.1, 16.5), 0.8], "Tailfin": [Vector3(0.0, 6.8, 13.6), 4.6], "Tailfin_Low_R": [Vector3(0.6, 6.3, 14.6), 3.6, Vector3(0.0, 0.0, -84.0)], "Lamp_R": [Vector3(0.7, 3.5, -14.7), 1.5], "Tail_R": [Vector3(0.25, 6.1, 17.0), 1.2],
			"Hatch": [Vector3(0.0, 2.5, 9.6), Vector3(1.6, 1.4, 1.8), Vector3(-42.0, 0.0, 0.0)], "Roof": [Vector3(0.0, 7.35, 0.0), 1.6], "Belly": [Vector3(0.0, 1.2, 0.0), 2.0], "Antenna": [Vector3(0.0, 7.1, -7.0), 1.6], "Marking_R": [Vector3(3.02, 4.4, -4.6), 2.2], "Hardpoint_R": [Vector3(9.5, 5.9, 0.6), 2.0],
			"Gear_Front_R": [Vector3(0.7, 1.9, -11.0), Vector3(1.9, 1.9, 1.9)], "Gear_Back_R": [Vector3(3.0, 1.5, 2.2), Vector3(2.0, 1.5, 2.0)]},
		"arms": {"": [Vector3(1.0, 7.1, 0.2), Vector3(16.5, 6.7, 1.4), 1.3, 4.8]},
	},
	# A deck with containers on it, engines along both sides, and the bridge at the back.
	"cargo_ship": {
		"hull": [[-36.0, 7.6, 9.0, 10.4, 5.0, 7.0, 5.0, "t"], [-34.0, 6.4, 9.0, 11.0, 6.5, 9.0, 8.0, "p"], [-30.0, 6.0, 9.0, 11.0, 7.5, 10.0, 9.4, "p"], [22.0, 6.0, 9.0, 11.0, 7.5, 10.0, 9.4, "a"], [24.0, 6.0, 9.0, 11.0, 7.5, 10.0, 9.4, "p"], [32.0, 7.0, 9.4, 12.0, 6.5, 9.0, 8.0, "t"], [36.0, 9.0, 10.5, 12.0, 4.5, 6.5, 5.5]],
		"lofts": [["p", 0.0, [[-33.0, 10.9, 11.6, 12.6, 6.6, 7.0, 6.0, "p"], [-29.5, 10.9, 11.8, 13.2, 7.4, 7.8, 7.0]]], ["t", 0.0, [[23.0, 11.0, 15.0, 18.6, 7.4, 7.8, 7.0, "p"], [25.0, 11.0, 15.0, 19.0, 7.8, 8.2, 7.4, "p"], [31.0, 11.5, 15.0, 18.4, 7.0, 7.4, 6.6]]],
			["g", 0.0, [[22.4, 18.8, 19.8, 20.6, 8.4, 9.0, 8.4, "g"], [24.6, 18.8, 19.8, 21.0, 8.4, 9.0, 8.2, "p"], [28.0, 18.6, 19.8, 20.8, 6.0, 6.4, 5.8]]]],
		"boxes": [["t", Vector3(9.3, 11.3, -4.0), Vector3(0.5, 0.8, 50.0)], ["l", Vector3(0.0, 13.6, 23.6), Vector3(12.0, 0.3, 0.3)], ["l", Vector3(0.0, 16.0, 23.4), Vector3(12.0, 0.3, 0.3)], ["t", Vector3(0.0, 5.8, -4.0), Vector3(9.0, 0.6, 54.0)], ["t", Vector3(5.0, 21.4, 26.5), Vector3(1.2, 1.8, 2.2)]],
		"mark": -26.0, "glow": [-29.0, 21.0], "size": 5.0,
		"mounts": {"Thrust_R": [Vector3(13.4, 10.4, 26.0), 9.0], "Main_R": [Vector3(3.4, 10.4, 35.0), 4.0], "Tailfin": [Vector3(0.0, 18.4, 30.0), 6.0], "Tailfin_Low_R": [Vector3(6.6, 17.6, 28.5), 7.0, Vector3(0.0, 0.0, -20.0)], "Lift_Front_R": [Vector3(5.6, 6.0, -26.0), 6.0], "Lift_Back_R": [Vector3(5.6, 6.0, 20.0), 6.0],
			"Cargo_1_R": [Vector3(4.95, 11.0, -21.5), Vector3(1.8, 1.25, 1.15)], "Cargo_2_R": [Vector3(4.95, 11.0, -5.5), Vector3(1.8, 1.25, 1.15)], "Cargo_3_R": [Vector3(4.95, 11.0, 11.0), Vector3(1.8, 1.25, 1.15)], "Roof": [Vector3(0.0, 20.8, 25.4), 4.0], "Roof_Front": [Vector3(0.0, 13.0, -31.5), 5.0], "Antenna": [Vector3(-3.0, 20.7, 26.5), 5.0],
			"Gear_Front_R": [Vector3(6.0, 6.2, -20.0), Vector3(6.0, 6.2, 6.0)], "Gear_Back_R": [Vector3(6.0, 6.2, 14.0), Vector3(6.0, 6.2, 6.0)]},
		"arms": {"_Front": [Vector3(8.5, 9.0, -24.0), Vector3(16.6, 9.6, -24.0), 5.6, 5.0], "_Mid": [Vector3(8.5, 9.0, -8.0), Vector3(16.6, 9.6, -8.0), 5.6, 5.0], "_Back": [Vector3(8.5, 9.0, 8.0), Vector3(16.6, 9.6, 8.0), 5.6, 5.0]},
	},
	# Gas keeps it up; the engines only push. It lands on its cabin's skids.
	"blimp": {
		"rounds": [[Vector3(0.0, 13.0, 0.0), [[-30.0, 0.0, "t"], [-29.6, 1.6, "t"], [-28.6, 3.0, "p"], [-25.0, 5.6, "p"], [-19.0, 7.8, "a"], [-17.5, 8.1, "p"], [-6.0, 8.8, "p"], [6.0, 8.5, "a"], [7.5, 8.35, "p"], [18.0, 6.0, "p"], [26.0, 2.9, "t"], [30.0, 0.8, "t"], [30.4, 0.0]], 16]],
		"lofts": [["p", 0.0, [[-9.0, 2.6, 3.4, 4.6, 0.9, 1.4, 1.2, "g"], [-7.6, 1.6, 3.2, 4.8, 1.4, 1.9, 1.7, "p"], [3.0, 1.6, 3.2, 4.8, 1.4, 1.9, 1.7, "t"], [6.0, 2.8, 3.6, 4.6, 0.8, 1.2, 1.0]]]],
		"boxes": [["l", Vector3(1.84, 3.6, -2.4), Vector3(0.12, 0.4, 8.6)], ["t", Vector3(0.0, 4.6, -1.5), Vector3(2.4, 0.7, 13.0)]],
		"bars": [["t", Vector3(8.0, 13.0, 9.0), Vector3(2.4, 13.0, 27.0), 0.2]],
				"mounts": {"Tailfin": [Vector3(0.0, 16.4, 22.5), 7.5], "Tailfin_Low_R": [Vector3(3.4, 13.0, 22.5), 7.5, Vector3(0.0, 0.0, -90.0)], "Main": [Vector3(0.0, 3.6, 5.9), 1.4], "Lamp_R": [Vector3(0.7, 3.2, -9.04), 1.6], "Tail_R": [Vector3(0.5, 13.0, 30.3), 2.0], "Nose": [Vector3(0.0, 13.0, -30.0), 2.0], "Roof": [Vector3(0.0, 21.6, -4.0), 2.5], "Antenna": [Vector3(0.0, 21.6, 2.0), 3.0],
			"Chin": [Vector3(0.0, 1.62, -6.6), 1.8], "Search": [Vector3(0.0, 1.62, -5.4), 1.8], "Belly": [Vector3(0.0, 1.6, -1.0), 1.5], "Marking_R": [Vector3(8.72, 13.0, -9.0), 5.0, Vector3(0.0, 4.0, 0.0)], "Glow_R": [Vector3(1.92, 3.2, -2.3), Vector3(2.0, 2.0, 10.0)], "Hardpoint_R": [Vector3(1.3, 1.75, 1.0), 1.5]},
		"arms": {"_Front": [Vector3(1.6, 4.3, -5.0), Vector3(6.6, 3.7, -5.0), 1.8, 1.8], "_Back": [Vector3(1.6, 4.3, 1.8), Vector3(6.6, 3.7, 1.8), 1.8, 1.8]},
	},
	# A spine with the cabin at its front, high over what hangs from it.
	"skycrane": {
		"hull": [[-7.0, 5.0, 5.5, 6.0, 0.7, 1.0, 0.7, "p"], [-6.0, 4.5, 5.6, 6.8, 1.1, 1.5, 1.1, "p"], [-3.4, 4.6, 5.8, 7.2, 1.1, 1.5, 1.1, "a"], [-3.0, 5.4, 6.0, 7.1, 0.9, 1.1, 0.9, "p"], [2.4, 5.6, 6.2, 7.2, 0.8, 1.0, 0.8, "t"], [5.0, 6.0, 6.4, 7.0, 0.5, 0.7, 0.5, "p"], [8.4, 6.6, 6.8, 7.1, 0.25, 0.36, 0.25]],
		"lofts": [["g", 0.0, [[-7.05, 5.2, 5.6, 6.0, 0.6, 0.94, 0.6], [-6.1, 5.1, 5.7, 6.85, 1.0, 1.52, 1.02, "t"], [-5.95, 5.1, 5.7, 6.9, 1.0, 1.53, 1.04, "g"], [-5.0, 5.3, 5.75, 7.0, 1.0, 1.54, 1.06]]], ["t", 0.0, [[-1.6, 7.0, 7.2, 7.5, 0.7, 0.8, 0.5], [0.0, 7.1, 7.4, 7.9, 0.8, 0.9, 0.5], [2.0, 7.0, 7.2, 7.4, 0.6, 0.6, 0.4]]]],
		"mark": -4.6, "size": 1.8,
		"mounts": {"Rotor": [Vector3(0.0, 7.75, 0.0), Vector3(7.4, 1.8, 7.4)], "Rotor_Tail": [Vector3(0.45, 7.1, 8.7), 1.2], "Thrust_R": [Vector3(1.75, 6.9, 0.2), 1.6], "Tailfin": [Vector3(0.0, 7.0, 8.4), 1.0], "Tailfin_Low_R": [Vector3(0.45, 6.75, 5.0), 1.6, Vector3(0.0, 0.0, -86.0)], "Belly": [Vector3(0.0, 5.55, 0.6), Vector3(1.0, 2.0, 1.0)], "Cargo": [Vector3(0.0, 3.55, 0.6)],
			"Gear_Front_R": [Vector3(1.1, 5.4, -4.4), Vector3(2.2, 5.4, 2.2)], "Gear_Back_R": [Vector3(2.6, 6.0, 4.8), Vector3(2.4, 6.0, 2.4)], "Search": [Vector3(0.0, 4.6, -4.4), 1.6], "Chin": [Vector3(0.0, 4.55, -5.4), 1.6], "Hardpoint_R": [Vector3(1.0, 5.55, 2.4), 1.4], "Roof": [Vector3(0.0, 7.18, -3.9), 1.4]},
		"bars": [["t", Vector3(0.6, 6.4, 4.8), Vector3(2.75, 6.0, 4.8), 0.3]],
		"arms": {"_Front": [Vector3(0.9, 6.7, -2.4), Vector3(4.9, 7.2, -3.0), 2.4, 1.8], "_Back": [Vector3(0.7, 6.7, 2.8), Vector3(4.9, 7.2, 3.4), 2.4, 1.8]},
	},
}


static func has(strBody: String) -> bool:
	return DIC_SHAPES.has(strBody)


# ---------------------------------------------------------------- mounts

static func mounts(strBody: String) -> Dictionary[String, Transform3D]:
	var dicShape: Dictionary = DIC_SHAPES[strBody]
	var dicOut: Dictionary[String, Transform3D] = {}
	if dicShape.has("hull"):
		dicOut = _usual_mounts(dicShape)
	for strArm: String in dicShape.get("arms", {}):
		var arrArm: Array = dicShape["arms"][strArm]
		var vc3Out: Vector3 = arrArm[1] - arrArm[0]
		var fltThick: float = arrArm[3]
		# Along the arm it is as long as from the hull to the tip; the wing's front edge stays square to the craft.
		dicOut["Arm%s_R" % strArm] = Transform3D(Basis(vc3Out, Vector3.UP * fltThick, Vector3.BACK * fltThick), arrArm[0])
		dicOut["Tip%s_R" % strArm] = Transform3D(Basis.from_scale(Vector3.ONE * float(arrArm[2])), arrArm[1])
	for strMount: String in dicShape["mounts"]:
		dicOut[strMount] = _spot(dicShape["mounts"][strMount])
	return dicOut


static func _spot(arrMount: Array) -> Transform3D:
	var vc3Size: Vector3 = Vector3.ONE
	if arrMount.size() > 1:
		vc3Size = arrMount[1] if arrMount[1] is Vector3 else Vector3.ONE * float(arrMount[1])
	var basTurn: Basis = Basis.from_euler((arrMount[2] as Vector3) * (PI / 180.0)) if arrMount.size() > 2 else Basis.IDENTITY
	return Transform3D(basTurn.scaled_local(vc3Size), arrMount[0])


## Where parts go on a hull like these: lamps on its ends, landing gear under it, markings flat on its side.
static func _usual_mounts(dicShape: Dictionary) -> Dictionary[String, Transform3D]:
	var arrHull: Array = dicShape["hull"]
	var fltSize: float = dicShape["size"]
	var arrNose: Array[float] = station(arrHull, arrHull[0][0])
	var arrEnd: Array[float] = station(arrHull, arrHull[-1][0])
	var fltLong: float = arrEnd[0] - arrNose[0]
	var fltMid: float = (arrEnd[0] + arrNose[0]) * 0.5
	var arrMid: Array[float] = station(arrHull, fltMid)
	var fltGear: float = fltLong * 0.24
	var arrFront: Array[float] = station(arrHull, fltMid - fltGear)
	var arrBack: Array[float] = station(arrHull, fltMid + fltGear)
	var arrChin: Array[float] = station(arrHull, arrNose[0] + fltLong * 0.14)
	var arrRear: Array[float] = station(arrHull, arrNose[0] + fltLong * 0.72)
	# A flat side to mark.
	var fltMark: float = dicShape["mark"]
	var arrMark: Array[float] = station(arrHull, fltMark)
	var arrPast: Array[float] = station(arrHull, fltMark + 0.1)
	var arrBefore: Array[float] = station(arrHull, fltMark - 0.1)
	var fltTall: float = Vector2(arrMark[5] - arrMark[6], arrMark[3] - arrMark[2]).length()
	var basMark: Basis = Basis(Vector3.UP, atan((arrPast[5] + arrPast[6] - arrBefore[5] - arrBefore[6]) / 0.4)) * Basis(Vector3.BACK, atan2(arrMark[5] - arrMark[6], arrMark[3] - arrMark[2]))
	var trnMark: Transform3D = Transform3D(basMark, Vector3((arrMark[5] + arrMark[6]) * 0.5, (arrMark[2] + arrMark[3]) * 0.5, fltMark))
	trnMark = trnMark.translated_local(Vector3(0.01 * fltSize, 0.0, 0.0)) * Transform3D(Basis.from_scale(Vector3(fltSize, fltTall * 0.78, fltTall * 0.78)), Vector3.ZERO)
	var vc3Size: Vector3 = Vector3.ONE * fltSize
	var dicOut: Dictionary[String, Transform3D] = {
		"Lamp_R": Transform3D(Basis.from_scale(vc3Size), Vector3(arrNose[5] * 0.55, arrNose[2], arrNose[0] - 0.03)), "Tail_R": Transform3D(Basis.from_scale(vc3Size), Vector3(arrEnd[5] * 0.55, arrEnd[2], arrEnd[0] + 0.02)),
		"Nose": Transform3D(Basis.from_scale(vc3Size), Vector3(0.0, arrNose[2], arrNose[0])), "Chin": Transform3D(Basis.from_scale(vc3Size), Vector3(0.0, arrChin[1] + 0.02, arrChin[0])),
		"Belly": Transform3D(Basis.from_scale(vc3Size), Vector3(0.0, arrMid[1] + 0.02, fltMid)), "Search": Transform3D(Basis.from_scale(vc3Size), Vector3(0.0, station(arrHull, arrNose[0] + fltLong * 0.27)[1] + 0.02, arrNose[0] + fltLong * 0.27)),
		"Roof": Transform3D(Basis.from_scale(vc3Size), Vector3(0.0, _top(dicShape, fltMid) - 0.02, fltMid)), "Antenna": Transform3D(Basis.from_scale(vc3Size), Vector3(arrRear[6] * 0.6, arrRear[3] - 0.02, arrRear[0])),
		"Marking_R": trnMark, "Hardpoint_R": Transform3D(Basis.from_scale(vc3Size), Vector3(arrMid[4] * 0.8, arrMid[1] + 0.02, fltMid)),
		"Gear_Front_R": Transform3D(Basis.from_scale(Vector3(fltSize, arrFront[1] + 0.05, fltSize)), Vector3(arrFront[4] * 0.75, arrFront[1] + 0.05, arrFront[0])),
		"Gear_Back_R": Transform3D(Basis.from_scale(Vector3(fltSize, arrBack[1] + 0.05, fltSize)), Vector3(arrBack[4] * 0.75, arrBack[1] + 0.05, arrBack[0])),
		"Skid_R": Transform3D(Basis.from_scale(Vector3(fltSize, arrMid[1] + 0.05, fltLong * 0.5)), Vector3(arrMid[4] * 0.8, arrMid[1] + 0.05, fltMid)),
		"Lift_Front_R": _lift(arrHull, arrFront[0] - fltSize * 0.6, fltSize), "Lift_Back_R": _lift(arrHull, arrBack[0] + fltSize * 0.6, fltSize),
		"Hatch": Transform3D(Basis.from_scale(vc3Size), Vector3(0.0, arrEnd[2], arrEnd[0] + 0.03)),
	}
	if dicShape.has("glow"):
		# From one spot along its widest line to another.
		var arrFrom: Array[float] = station(arrHull, dicShape["glow"][0])
		var arrTo: Array[float] = station(arrHull, dicShape["glow"][1])
		var vc3From: Vector3 = Vector3(arrFrom[5], arrFrom[2], arrFrom[0])
		var vc3To: Vector3 = Vector3(arrTo[5], arrTo[2], arrTo[0])
		dicOut["Glow_R"] = Transform3D(Basis(Vector3.RIGHT * fltSize, Vector3.UP * fltSize, vc3To - vc3From), (vc3From + vc3To) * 0.5)
	return dicOut


## Two jets side by side under the hull, as large as fit.
static func _lift(arrHull: Array, fltZ: float, fltSize: float) -> Transform3D:
	var arrAt: Array[float] = station(arrHull, fltZ)
	return Transform3D(Basis.from_scale(Vector3.ONE * minf(fltSize, arrAt[4] * 1.3)), Vector3(arrAt[4] * 0.5, arrAt[1], fltZ))


## The highest of the hull and the lofts in its middle at a z.
static func _top(dicShape: Dictionary, fltZ: float) -> float:
	var fltOut: float = station(dicShape["hull"], fltZ)[3]
	for arrLoft: Array in dicShape.get("lofts", []):
		var arrStations: Array = arrLoft[2]
		if is_zero_approx(arrLoft[1]) and fltZ > arrStations[0][0] and fltZ < arrStations[-1][0]:
			fltOut = maxf(fltOut, station(arrStations, fltZ)[3])
	return fltOut


## The cross-section at a z: [z, bottom, widest, top, and the three half widths].
static func station(arrStations: Array, fltZ: float) -> Array[float]:
	var intI: int = 0
	while intI < arrStations.size() - 2 and fltZ > arrStations[intI + 1][0]:
		intI += 1
	var fltF: float = clampf(inverse_lerp(arrStations[intI][0], arrStations[intI + 1][0], fltZ), 0.0, 1.0)
	var arrOut: Array[float] = [fltZ]
	for intK: int in range(1, 7):
		arrOut.append(lerpf(arrStations[intI][intK], arrStations[intI + 1][intK], fltF))
	return arrOut


# ---------------------------------------------------------------- the shapes

## Adds a hull to a mesh.
static func build(objTool: SurfaceTool, strBody: String) -> void:
	var dicShape: Dictionary = DIC_SHAPES[strBody]
	if dicShape.has("hull"):
		loft(objTool, dicShape["hull"], 0.0, "p")
	for arrLoft: Array in dicShape.get("lofts", []):
		for fltX: float in ([0.0] if is_zero_approx(arrLoft[1]) else [-float(arrLoft[1]), float(arrLoft[1])]):
			loft(objTool, arrLoft[2], fltX, arrLoft[0])
	for arrRound: Array in dicShape.get("rounds", []):
		lathe(objTool, Transform3D(Basis.IDENTITY, arrRound[0]), arrRound[1], arrRound[2] if arrRound.size() > 2 else 16)
	KitCyber.add_shapes(objTool, {"boxes": dicShape.get("boxes", []), "bars": dicShape.get("bars", []), "tubes": dicShape.get("tubes", [])})


## As KitCyber's (p the paint, a the second colour, t the dark trim, g glass, m bare metal, r black, l a light that is always on), and f fire,
## h a headlight, w white, b and c two container colours.
static func colour(strCode: String) -> Color:
	match strCode:
		"f":
			return KitParts.COL_FIRE
		"h":
			return TrafficModels.COL_HEADLIGHT
		"w":
			return COL_WHITE
		"b":
			return COL_CARGO_B
		"c":
			return COL_CARGO_C
	return KitCyber._colour(strCode)


static func part(strCode: String) -> int:
	return TrafficModels.Part.INSIDE if strCode == "f" else TrafficModels.Part.HEADLIGHT if strCode == "h" else KitCyber._part(strCode)


## A six-sided shape through stations, its middle at fltX, closed at both ends.
static func loft(objTool: SurfaceTool, arrStations: Array, fltX: float, strCode: String) -> void:
	var strNow: String = strCode
	for intI: int in range(arrStations.size()):
		var arrA: Array = arrStations[intI]
		if arrA.size() > 7:
			strNow = arrA[7]
		var arrRingA: Array[Vector3] = _ring(arrA, fltX)
		if intI == 0:
			face(objTool, arrRingA, Vector3.FORWARD, strNow)
		if intI == arrStations.size() - 1:
			face(objTool, arrRingA, Vector3.BACK, strNow)
			return
		var arrRingB: Array[Vector3] = _ring(arrStations[intI + 1], fltX)
		for intK: int in range(6):
			var intNext: int = (intK + 1) % 6
			# Round the ring, out is to its right.
			var vc3Way: Vector3 = arrRingA[intNext] - arrRingA[intK] + arrRingB[intNext] - arrRingB[intK]
			face(objTool, [arrRingA[intK], arrRingA[intNext], arrRingB[intNext], arrRingB[intK]], Vector3(vc3Way.y, -vc3Way.x, 0.0), strNow)


## Anticlockwise seen from behind, from the bottom left.
static func _ring(arrAt: Array, fltX: float) -> Array[Vector3]:
	return [Vector3(fltX - arrAt[4], arrAt[1], arrAt[0]), Vector3(fltX + arrAt[4], arrAt[1], arrAt[0]), Vector3(fltX + arrAt[5], arrAt[2], arrAt[0]),
		Vector3(fltX + arrAt[6], arrAt[3], arrAt[0]), Vector3(fltX - arrAt[6], arrAt[3], arrAt[0]), Vector3(fltX - arrAt[5], arrAt[2], arrAt[0])]


## Something round along the z axis of trnAt: arrProfile is [how far back, radius, colour from here on], from the middle of its front out, back along
## its side and in to the middle of its back. Running forward again makes the inside of a tube.
static func lathe(objTool: SurfaceTool, trnAt: Transform3D, arrProfile: Array, intSides: int) -> void:
	var strNow: String = "p"
	for intI: int in range(arrProfile.size() - 1):
		var arrA: Array = arrProfile[intI]
		var arrB: Array = arrProfile[intI + 1]
		if arrA.size() > 2:
			strNow = arrA[2]
		var vc2Out: Vector2 = Vector2(float(arrA[1]) - float(arrB[1]), float(arrB[0]) - float(arrA[0])) # Back, and away from the axis.
		for intK: int in range(intSides):
			var arrWays: Array[Vector3] = []
			for intEnd: int in [intK, intK + 1]:
				var fltTurn: float = TAU * (float(intEnd) + 0.5) / float(intSides)
				arrWays.append(Vector3(cos(fltTurn), sin(fltTurn), 0.0))
			var vc3Out: Vector3 = trnAt.basis * ((arrWays[0] + arrWays[1]).normalized() * vc2Out.y + Vector3.BACK * vc2Out.x)
			var vc3A: Vector3 = Vector3(0.0, 0.0, arrA[0])
			var vc3B: Vector3 = Vector3(0.0, 0.0, arrB[0])
			face(objTool, [trnAt * (vc3A + arrWays[0] * float(arrA[1])), trnAt * (vc3A + arrWays[1] * float(arrA[1])), trnAt * (vc3B + arrWays[1] * float(arrB[1])), trnAt * (vc3B + arrWays[0] * float(arrB[1]))], vc3Out, strNow)


## A flat shape made thick: arrOutline is seen from above (right, back), and it is from fltLow to fltHigh, all in trnAt.
static func prism(objTool: SurfaceTool, trnAt: Transform3D, arrOutline: Array[Vector2], fltLow: float, fltHigh: float, strCode: String) -> void:
	var vc2Middle: Vector2 = Vector2.ZERO
	for vc2Point: Vector2 in arrOutline:
		vc2Middle += vc2Point / float(arrOutline.size())
	for fltY: float in [fltLow, fltHigh]:
		var arrFlat: Array[Vector3] = []
		for vc2Point: Vector2 in arrOutline:
			arrFlat.append(trnAt * Vector3(vc2Point.x, fltY, vc2Point.y))
		face(objTool, arrFlat, trnAt.basis * Vector3(0.0, 1.0 if fltY == fltHigh else -1.0, 0.0), strCode)
	for intK: int in range(arrOutline.size()):
		var vc2A: Vector2 = arrOutline[intK]
		var vc2B: Vector2 = arrOutline[(intK + 1) % arrOutline.size()]
		var vc2Out: Vector2 = (vc2A + vc2B) * 0.5 - vc2Middle
		face(objTool, [trnAt * Vector3(vc2A.x, fltLow, vc2A.y), trnAt * Vector3(vc2B.x, fltLow, vc2B.y), trnAt * Vector3(vc2B.x, fltHigh, vc2B.y), trnAt * Vector3(vc2A.x, fltHigh, vc2A.y)],
			trnAt.basis * Vector3(vc2Out.x, 0.0, vc2Out.y), strCode)


## A flat face with any number of corners, seen from vc3Out.
static func face(objTool: SurfaceTool, arrPoints: Array[Vector3], vc3Out: Vector3, strCode: String) -> void:
	objTool.set_uv2(Vector2.ZERO)
	for intK: int in range(1, arrPoints.size() - 1):
		var arrThree: Array[Vector3] = [arrPoints[0], arrPoints[intK], arrPoints[intK + 1]]
		if (arrThree[1] - arrThree[0]).cross(arrThree[2] - arrThree[0]).length_squared() > 0.0000000001:
			KitBodies.flat(objTool, arrThree, vc3Out, colour(strCode), part(strCode))
