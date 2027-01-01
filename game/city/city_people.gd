@tool
class_name CityPeople
extends Resource
## One of the peoples who live in the city (Jyve, 2026-12-25): how much they like each kind of
## district, and what they fill the buildings' shared slots with (wall, metal, trim, light), so
## the same building reads as dwarven in brass or goblin in rust. CitySettings.arrPeoples holds
## one per Kind, in order. Where they live is CityCommunities; the building shader gets the slots
## from CityChunk.set_peoples(), as small tables, so every people shares the one material.
##
## Humans are the default: their slots are never used, and their buildings stay as they were.

enum Kind { HUMAN, DWARF, ELF, HIGH_ELF, GNOME, GOBLIN, TROLL, ORC, DARK_ELF, UNDEAD, DARK_ORDER, MINDFLAYER, OTHERWORLD }

## They keep to six groups, each with its own guards at the gates it holds.
enum Group { HUMAN, SHORTS, ELVES, GREENSKINS, UNDEAD, OTHERS }

const STR_GROUPS: Array[String] = ["Humans", "Shorts", "Elves", "Greenskins", "Undead", "Others"]
const ARR_GROUPS: Array[int] = [Group.HUMAN, Group.SHORTS, Group.ELVES, Group.ELVES, Group.SHORTS, Group.GREENSKINS,
	Group.GREENSKINS, Group.GREENSKINS, Group.ELVES, Group.UNDEAD, Group.UNDEAD, Group.OTHERS, Group.OTHERS]
const STR_NAMES: Array[String] = ["Humans", "Dwarves", "Elves", "High elves", "Gnomes", "Goblins", "Trolls", "Orcs", "Dark elves",
	"Undead", "Dark order", "Mindflayers", "Otherworlders"]
## The built-in colStruts, by Kind.
const ARR_STRUTS: Array[Color] = [Color(0.36, 0.36, 0.38), Color(0.62, 0.44, 0.17), Color(0.3, 0.42, 0.34), Color(0.4, 0.2, 0.1),
	Color(0.24, 0.12, 0.08), Color(0.3, 0.15, 0.08), Color(0.09, 0.055, 0.035), Color(0.5, 0.06, 0.04), Color(0.2, 0.15, 0.28),
	Color(0.2, 0.21, 0.2), Color(0.06, 0.055, 0.06), Color(0.16, 0.4, 0.38), Color(0.6, 0.62, 0.68)]
## The most the building shader's tables hold.
const INT_MAX: int = 16

@export var strName: String = "People"
## How likely a community in each kind of district is theirs, against the other peoples', by
## CityDistrictStyle.Style (core, Eixample, gothic, fringe, open, waterfront, industrial). A
## leaning, not a rule: keep a little everywhere, so anyone can turn up anywhere.
@export var pckHome: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0])
@export_group("Wall")
## Each building picks one, and mixes it over the colour its kind of building has anyway. Like
## every building colour in the city these show lighter than the swatch.
@export var arrWalls: Array[Color] = [Color(0.4, 0.4, 0.4)]
@export_range(0.0, 1.0) var fltWallMix: float = 0.75
@export_group("Metal")
## Trim on the walls, spires, antennas and roof kit.
@export var colMetal: Color = Color(0.5, 0.5, 0.52)
## The night has little to reflect: high values come out nearly black.
@export_range(0.0, 1.0) var fltMetallic: float = 0.15
@export_range(0.05, 1.0) var fltRoughness: float = 0.35
## Rust and grime, on the metal and (less) on the walls. 0: clean.
@export_range(0.0, 1.0) var fltRust: float = 0.0
@export_group("Struts")
## Tint of beams, braces and masts.
@export var colStruts: Color = Color(0.36, 0.36, 0.38)
@export_group("Tint and glow")
## How much their colours replace the textures' own: 0 the texture as it is, 1 only its light and
## dark, in their colour.
@export_range(0.0, 1.0) var fltTint: float = 0.8
## How strongly the glow textures of the stone, metal and strut materials shine on their
## buildings, in their light's colour. 0: not at all.
@export_range(0.0, 4.0) var fltGlowStone: float = 1.0
@export_range(0.0, 4.0) var fltGlowMetal: float = 1.0
@export_range(0.0, 4.0) var fltGlowStruts: float = 1.0
@export_group("Trim")
## A metal band round the building every this many storeys (0: only the one over the ground
## floor), and an upright every this many window columns (0: none).
@export var intBandStoreys: int = 4
@export var intUprightColumns: int = 0
## The bands are painted in checks.
@export var bolChecks: bool = false
@export_group("Light")
@export var colLight: Color = Color(1.0, 0.8, 0.5)
## Share of their lit windows, signs and lanterns in that colour; the rest are the usual mix.
@export_range(0.0, 1.0) var fltLightShare: float = 0.6
## How strong the lit line along the trim is (0: none).
@export_range(0.0, 4.0) var fltGlowLine: float = 1.2
## Lights that waver and fade: 0 steady, 1 now and then nearly out. Always slow, never a strobe.
@export_range(0.0, 1.0) var fltFlicker: float = 0.0


## The wall colour of one of their buildings: colType is what its kind of building has, and
## stays part of it (its alpha, how much it glows, is kept).
func wall_colour(colType: Color, intSeed: int) -> Color:
	if arrWalls.is_empty():
		return colType
	var colWall: Color = arrWalls[CitySettings.hash_ints([intSeed, 101]) % arrWalls.size()]
	var fltShade: float = lerpf(0.85, 1.12, CitySettings.rand01([intSeed, 102]))
	var colOut: Color = colType.lerp(Color(colWall.r * fltShade, colWall.g * fltShade, colWall.b * fltShade), fltWallMix)
	colOut.a = colType.a
	return colOut


## Their light as a vertex colour (linear, to match their windows): the alpha is how much it glows.
func light_colour(fltGlow: float) -> Color:
	var colOut: Color = colLight.srgb_to_linear()
	colOut.a = fltGlow
	return colOut


## The built-in values for a people, used when CitySettings.arrPeoples has none for it.
static func default_for(intKind: int) -> CityPeople:
	var resOut: CityPeople = CityPeople.new()
	resOut.strName = STR_NAMES[clampi(intKind, 0, STR_NAMES.size() - 1)]
	resOut.colStruts = ARR_STRUTS[clampi(intKind, 0, ARR_STRUTS.size() - 1)]
	match intKind:
		Kind.HUMAN:
			# Everywhere already: never picked for a community, slots unused.
			resOut.pckHome = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		Kind.DWARF:
			# Art deco: pale stone, brass uprights, amber.
			resOut.pckHome = PackedFloat32Array([4.0, 0.5, 0.3, 0.5, 0.3, 0.5, 1.5])
			resOut.arrWalls = [Color(0.56, 0.48, 0.36), Color(0.42, 0.36, 0.29), Color(0.2, 0.17, 0.15)]
			resOut.colMetal = Color(0.86, 0.62, 0.24)
			resOut.fltRoughness = 0.28
			resOut.intBandStoreys = 5
			resOut.intUprightColumns = 2
			resOut.colLight = Color(1.0, 0.62, 0.16)
		Kind.ELF:
			# Art nouveau: cream and sage walls, silver, soft green.
			resOut.pckHome = PackedFloat32Array([0.8, 3.0, 0.5, 0.5, 2.0, 0.5, 0.3])
			resOut.arrWalls = [Color(0.6, 0.62, 0.5), Color(0.36, 0.47, 0.36), Color(0.5, 0.56, 0.52)]
			resOut.colMetal = Color(0.8, 0.86, 0.85)
			resOut.fltRoughness = 0.22
			resOut.intBandStoreys = 3
			resOut.colLight = Color(0.3, 1.0, 0.45)
			resOut.fltGlowLine = 0.9
		Kind.HIGH_ELF:
			# Frank Lloyd Wright: ochre and red-brown, long level copper lines, pale aqua glass.
			resOut.pckHome = PackedFloat32Array([1.0, 0.8, 0.3, 0.5, 5.0, 0.5, 0.2])
			resOut.arrWalls = [Color(0.6, 0.44, 0.24), Color(0.5, 0.2, 0.13), Color(0.62, 0.54, 0.4)]
			resOut.colMetal = Color(0.72, 0.42, 0.26)
			resOut.intBandStoreys = 1
			resOut.colLight = Color(0.55, 1.0, 0.92)
			resOut.fltGlowLine = 0.8
		Kind.GNOME:
			# Steampunk Victorian: red brick, copper, gaslight.
			resOut.pckHome = PackedFloat32Array([0.4, 0.8, 0.4, 0.8, 0.3, 0.5, 3.0])
			resOut.arrWalls = [Color(0.36, 0.09, 0.05), Color(0.27, 0.07, 0.05), Color(0.3, 0.15, 0.08)]
			resOut.colMetal = Color(0.85, 0.44, 0.25)
			resOut.fltRoughness = 0.3
			resOut.fltRust = 0.15
			resOut.intBandStoreys = 2
			resOut.intUprightColumns = 4
			resOut.colLight = Color(1.0, 0.86, 0.4)
			resOut.fltGlowLine = 0.7
		Kind.GOBLIN:
			# Dieselpunk: soot, rust, an orange red (orcs are the pure red).
			resOut.pckHome = PackedFloat32Array([0.3, 0.3, 0.3, 1.0, 0.2, 1.0, 4.5])
			resOut.arrWalls = [Color(0.1, 0.08, 0.06), Color(0.2, 0.11, 0.06), Color(0.12, 0.13, 0.08)]
			resOut.fltWallMix = 0.9
			resOut.colMetal = Color(0.46, 0.24, 0.12)
			resOut.fltMetallic = 0.1
			resOut.fltRoughness = 0.75
			resOut.fltRust = 1.0
			resOut.intBandStoreys = 2
			resOut.intUprightColumns = 3
			resOut.colLight = Color(1.0, 0.33, 0.06)
		Kind.TROLL:
			# Stave churches: tarred timber, black iron, cold blue.
			resOut.pckHome = PackedFloat32Array([0.3, 0.3, 0.4, 0.8, 0.5, 4.5, 0.6])
			resOut.arrWalls = [Color(0.07, 0.04, 0.025), Color(0.11, 0.06, 0.03), Color(0.05, 0.045, 0.04)]
			resOut.fltWallMix = 0.9
			resOut.colMetal = Color(0.2, 0.21, 0.23)
			resOut.fltRoughness = 0.55
			resOut.fltRust = 0.2
			resOut.intBandStoreys = 1
			resOut.intUprightColumns = 1
			resOut.colLight = Color(0.25, 0.5, 1.0)
		Kind.ORC:
			# Brutalist concrete in odd colours: red goes faster, checks scare people away.
			resOut.pckHome = PackedFloat32Array([0.5, 0.3, 0.3, 3.5, 0.3, 1.0, 1.5])
			resOut.arrWalls = [Color(0.4, 0.39, 0.37), Color(0.55, 0.09, 0.06), Color(0.55, 0.42, 0.08), Color(0.12, 0.36, 0.36)]
			resOut.colMetal = Color(0.72, 0.64, 0.5)
			resOut.fltMetallic = 0.05
			resOut.fltRoughness = 0.5
			resOut.intBandStoreys = 4
			resOut.bolChecks = true
			resOut.colLight = Color(1.0, 0.04, 0.03)
		Kind.DARK_ELF:
			# Gothic: near black stone, violet steel, deep purple.
			resOut.pckHome = PackedFloat32Array([0.8, 0.5, 4.0, 0.4, 0.3, 0.3, 0.2])
			resOut.arrWalls = [Color(0.05, 0.035, 0.08), Color(0.08, 0.045, 0.11), Color(0.035, 0.035, 0.05)]
			resOut.fltWallMix = 0.9
			resOut.colMetal = Color(0.36, 0.3, 0.46)
			resOut.fltRoughness = 0.25
			resOut.intBandStoreys = 2
			resOut.intUprightColumns = 2
			resOut.colLight = Color(0.46, 0.08, 1.0)
			resOut.fltLightShare = 0.7
			resOut.fltGlowLine = 1.8
		Kind.UNDEAD:
			# Gothic gone to ruin: bone and ash, tarnished lead, grey light that wavers.
			resOut.pckHome = PackedFloat32Array([0.3, 0.3, 4.0, 0.5, 1.0, 0.5, 0.4])
			resOut.arrWalls = [Color(0.33, 0.33, 0.31), Color(0.24, 0.25, 0.25), Color(0.42, 0.4, 0.34)]
			resOut.colMetal = Color(0.3, 0.33, 0.32)
			resOut.fltMetallic = 0.1
			resOut.fltRoughness = 0.7
			resOut.fltRust = 0.6
			resOut.intBandStoreys = 3
			resOut.colLight = Color(0.7, 0.76, 0.78)
			resOut.fltLightShare = 0.9
			resOut.fltGlowLine = 0.5
			resOut.fltFlicker = 1.0
		Kind.DARK_ORDER:
			# Deco crossed with ancient Egypt: black stone, gold, a thin crimson.
			resOut.pckHome = PackedFloat32Array([2.5, 0.2, 0.5, 0.2, 0.2, 0.2, 0.2])
			resOut.arrWalls = [Color(0.02, 0.018, 0.02), Color(0.04, 0.03, 0.025)]
			resOut.fltWallMix = 0.9
			resOut.colMetal = Color(1.0, 0.74, 0.2)
			resOut.fltRoughness = 0.2
			resOut.intBandStoreys = 8
			resOut.intUprightColumns = 3
			resOut.colLight = Color(0.8, 0.0, 0.12)
			resOut.fltLightShare = 0.45
		Kind.MINDFLAYER:
			# Gaudi: bright tile, sea green metal, magenta.
			resOut.pckHome = PackedFloat32Array([0.4, 3.0, 0.4, 0.4, 0.4, 0.3, 0.2])
			resOut.arrWalls = [Color(0.2, 0.46, 0.5), Color(0.62, 0.5, 0.3), Color(0.5, 0.28, 0.44)]
			resOut.colMetal = Color(0.25, 0.62, 0.56)
			resOut.fltRoughness = 0.2
			resOut.intBandStoreys = 2
			resOut.colLight = Color(1.0, 0.16, 0.66)
		Kind.OTHERWORLD:
			# Deconstructivist: white and chrome, a sour yellow green that drifts.
			resOut.pckHome = PackedFloat32Array([0.3, 0.3, 0.3, 1.2, 0.3, 0.2, 0.2])
			resOut.arrWalls = [Color(0.66, 0.68, 0.7), Color(0.34, 0.36, 0.42)]
			resOut.colMetal = Color(0.88, 0.9, 0.95)
			resOut.fltMetallic = 0.1
			resOut.fltRoughness = 0.1
			resOut.intBandStoreys = 0
			resOut.intUprightColumns = 5
			resOut.colLight = Color(0.78, 1.0, 0.1)
			resOut.fltFlicker = 0.3
	return resOut


## The group of a people (Kind).
static func group_of(intPeople: int) -> int:
	return ARR_GROUPS[intPeople] if intPeople >= 0 and intPeople < ARR_GROUPS.size() else int(Group.HUMAN)
