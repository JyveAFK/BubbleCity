class_name StreetModels
extends RefCounted
## Placeholder models, made in code, for the things on the streets and walls (StreetKinds has their frame).
## One mesh a kind, shared by all of them (main thread), in the blockout's material: vertex colours, whose
## alpha is how much they glow. Each instance's own colour is multiplied in, so what is meant to come in
## many colours is white here.

const COL_STEEL: Color = Color(0.3, 0.31, 0.33, 0.0)
const COL_DARK: Color = Color(0.05, 0.05, 0.06, 0.0)
const COL_BLACK: Color = Color(0.015, 0.015, 0.02, 0.0)
const COL_BIN: Color = Color(0.07, 0.13, 0.1, 0.0)
const COL_WOOD: Color = Color(0.3, 0.2, 0.11, 0.0)
const COL_CARD: Color = Color(0.36, 0.25, 0.14, 0.0)
const COL_ORANGE: Color = Color(1.0, 0.22, 0.02, 0.15)
const COL_AMBER: Color = Color(1.0, 0.5, 0.05, 4.0)
const COL_GLASS: Color = Color(0.7, 0.9, 1.0, 1.6)
const COL_LAMP: Color = Color(1.0, 0.75, 0.45, 2.5)
const COL_PAPER: Color = Color(0.62, 0.58, 0.48, 0.03)
const COL_INK: Color = Color(0.03, 0.03, 0.035, 0.02)
const COL_CONCRETE: Color = Color(0.42, 0.42, 0.4, 0.0)
## Signs shine a little by themselves, for the headlights they would throw back.
const COL_SIGN_RED: Color = Color(0.72, 0.02, 0.03, 0.4)
const COL_SIGN_WHITE: Color = Color(0.85, 0.85, 0.83, 0.3)
const COL_SIGN_BLACK: Color = Color(0.015, 0.015, 0.015, 0.0)
const COL_SIGN_YELLOW: Color = Color(0.95, 0.62, 0.02, 0.35)
const COL_SIGN_ORANGE: Color = Color(1.0, 0.3, 0.02, 0.35)
const COL_POLE: Color = Color(0.25, 0.26, 0.27, 0.0)
## The graveyards': stone, iron, and the pale light of the Undead's lanterns.
const COL_GRAVE: Color = Color(0.47, 0.47, 0.45, 0.0)
const COL_CACTUS: Color = Color(0.12, 0.24, 0.1, 0.0)
const COL_SCRUB: Color = Color(0.34, 0.27, 0.13, 0.0)
const COL_ROCK: Color = Color(0.4, 0.26, 0.17, 0.0)
const COL_BONE: Color = Color(0.72, 0.68, 0.56, 0.02)
const COL_IRON: Color = Color(0.035, 0.035, 0.042, 0.0)
const COL_GHOST: Color = Color(0.66, 0.9, 0.78, 3.0)

## A sign's front, and the middle of its plate over the ground, metres.
const FLT_SIGN_Z: float = -0.06
const FLT_SIGN_UP: float = 2.45
## A storey of a fire escape, and a length of pipe, metres: they are stacked.
const FLT_STOREY: float = 3.5
const FLT_PIPE: float = 3.0

static var dicMeshes: Dictionary[String, Mesh] = {}
static var matSteam: ShaderMaterial = null
static var matMist: ShaderMaterial = null
## What makes mist of the steam (steam.gdshaderinc).
const DIC_MIST: Dictionary[String, Variant] = {"rise": 0.5, "seconds": 19.0, "wind": Vector2(1.1, 0.5), "thickness": 0.5, "glow": 0.25,
	"steam_color": Color(0.6, 0.68, 0.7), "spread": 7.0, "squash": 0.26, "foot": 1.7}


static func mesh_for(strKind: String) -> Mesh:
	# The cars have others for your texture sheet.
	var strKey: String = strKind + (" on the sheet" if _is_on_sheet(strKind) else "")
	if not dicMeshes.has(strKey):
		dicMeshes[strKey] = _mesh(strKind) if not is_steam(strKind) else _steam(6 if strKind == StreetKinds.STEAM else 3)
	return dicMeshes[strKey]


static func _is_on_sheet(strKind: String) -> bool:
	return SharedSheet.bolOn and StreetKinds.ARR_PARKED.has(strKind)


static func is_steam(strKind: String) -> bool:
	return strKind == StreetKinds.STEAM or strKind == StreetKinds.MIST


## The material a kind's placeholder is drawn with.
static func material_for(strKind: String) -> Material:
	if _is_on_sheet(strKind):
		return SheetVehicles.parked()
	if strKind == StreetKinds.STAIN:
		return MarkTiles.mark_material()
	if strKind == StreetKinds.PASTED:
		return MarkTiles.poster_material()
	if not is_steam(strKind):
		return CityChunk.matBlockout
	if strKind == StreetKinds.MIST:
		if matMist == null:
			# The steam's shader, so browsers have no other to prepare: slow, wide and low, and thin.
			matMist = ShaderMaterial.new()
			matMist.shader = load("res://bubble_city/world/street/steam.gdshader") as Shader
			for strValue: String in DIC_MIST:
				matMist.set_shader_parameter(strValue, DIC_MIST[strValue])
			WebLooks.simplify(matMist)
			if WebLooks.is_on():
				# There it has only the night's own light, no lamps and no glow.
				matMist.set_shader_parameter("steam_color", Color(1.6, 1.7, 1.75))
				matMist.set_shader_parameter("thickness", 0.8)
		return matMist
	if matSteam == null:
		matSteam = ShaderMaterial.new()
		matSteam.shader = load("res://bubble_city/world/street/steam.gdshader") as Shader
		WebLooks.simplify(matSteam)
	return matSteam


static func _mesh(strKind: String) -> ArrayMesh:
	if strKind == StreetKinds.STAIN:
		return MarkTiles.flat_mesh()
	if strKind == StreetKinds.PASTED:
		return MarkTiles.poster_mesh()
	if StreetKinds.ARR_PARKED.has(strKind):
		return _parked(strKind)
	var objB: CityMeshBuilder = CityMeshBuilder.new()
	if strKind.begins_with("sign_"):
		_sign(strKind, objB)
	elif strKind.begins_with("poster_"):
		_poster(strKind, objB)
	else:
		_make(strKind, objB)
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, objB.arrays())
	return mshOut


## A farm tractor facing -Z, its lamps on.
static func _tractor(objB: CityMeshBuilder) -> void:
	var colBody: Color = Color(0.1, 0.3, 0.14, 0.0)
	_box(objB, Vector3(0.0, 1.15, -0.95), Vector3(0.8, 0.75, 1.7), colBody)
	_box(objB, Vector3(0.0, 1.05, -1.82), Vector3(0.7, 0.55, 0.06), COL_DARK)
	_box(objB, Vector3(0.0, 0.7, -0.2), Vector3(0.6, 0.35, 3.0), COL_DARK)
	# The cab: posts, dim glass and a roof.
	_box(objB, Vector3(0.0, 1.75, 0.6), Vector3(1.15, 1.1, 1.2), Color(0.08, 0.1, 0.12, 0.0))
	for fltX: float in [-0.58, 0.58]:
		for fltZ: float in [0.02, 1.18]:
			_box(objB, Vector3(fltX, 1.75, fltZ), Vector3(0.08, 1.2, 0.08), colBody)
	_box(objB, Vector3(0.0, 2.4, 0.6), Vector3(1.4, 0.12, 1.45), colBody)
	_box(objB, Vector3(0.36, 1.85, -1.2), Vector3(0.08, 0.9, 0.08), COL_DARK)
	for fltSide: float in [-1.0, 1.0]:
		for arrWheel: Array in [[0.8, 0.75, 0.4, 0.75], [0.62, 0.42, 0.28, -1.35]]:
			var vc3In: Vector3 = Vector3(float(arrWheel[0]) * fltSide - float(arrWheel[2]) * 0.5, float(arrWheel[1]), float(arrWheel[3]))
			var vc3Out: Vector3 = vc3In + Vector3.RIGHT * float(arrWheel[2])
			objB.tube(vc3In, vc3Out, float(arrWheel[1]), float(arrWheel[1]), 12, COL_BLACK)
			objB.tube(vc3In - Vector3.RIGHT * 0.015, vc3Out + Vector3.RIGHT * 0.015, float(arrWheel[1]) * 0.5, float(arrWheel[1]) * 0.5, 8, COL_SIGN_YELLOW * Color(0.8, 0.8, 0.8, 0.1))
		_box(objB, Vector3(0.82 * fltSide, 1.56, 0.75), Vector3(0.5, 0.07, 1.2), colBody)
		_box(objB, Vector3(0.24 * fltSide, 1.25, -1.86), Vector3(0.18, 0.14, 0.03), COL_LAMP)
		_box(objB, Vector3(0.5 * fltSide, 2.5, 0.0), Vector3(0.2, 0.12, 0.08), COL_LAMP)


static func _box(objB: CityMeshBuilder, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	objB.box_xf(Transform3D(Basis(), vc3At), vc3Size, colIn)


static func _make(strKind: String, objB: CityMeshBuilder) -> void:
	match strKind:
		StreetKinds.BIN:
			objB.cone(Vector3.ZERO, 0.23, 0.29, 0.85, 8, COL_BIN, COL_BIN)
			objB.cone(Vector3(0.0, 0.85, 0.0), 0.31, 0.31, 0.06, 8, COL_STEEL, COL_BLACK)
			objB.cone(Vector3(0.0, 1.02, 0.0), 0.3, 0.12, 0.12, 8, COL_BIN, COL_BIN)
			for fltX: float in [-0.25, 0.25]:
				_box(objB, Vector3(fltX, 0.96, 0.0), Vector3(0.03, 0.16, 0.03), COL_STEEL)
		StreetKinds.DUMPSTER:
			_box(objB, Vector3(0.0, 0.62, 0.0), Vector3(1.84, 0.96, 1.0), Color.WHITE * Color(0.55, 0.55, 0.55, 0.0))
			_box(objB, Vector3(0.0, 1.08, 0.0), Vector3(1.92, 0.07, 1.08), Color(0.42, 0.42, 0.42, 0.0))
			for fltX: float in [-0.47, 0.47]:
				# The lids slope down to the front.
				objB.box_xf(Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(fltX, 1.22, 0.0)), Vector3(0.9, 0.05, 1.06), COL_DARK)
			for fltX: float in [-0.99, 0.99]:
				_box(objB, Vector3(fltX, 0.78, 0.0), Vector3(0.14, 0.16, 0.7), Color(0.35, 0.35, 0.35, 0.0))
			for fltX: float in [-0.6, 0.0, 0.6]:
				_box(objB, Vector3(fltX, 0.6, -0.52), Vector3(0.06, 0.9, 0.05), Color(0.4, 0.4, 0.4, 0.0))
			for fltX: float in [-0.75, 0.75]:
				for fltZ: float in [-0.35, 0.35]:
					_box(objB, Vector3(fltX, 0.07, fltZ), Vector3(0.08, 0.16, 0.16), COL_BLACK)
		StreetKinds.BAG:
			var colBag: Color = Color(0.05, 0.05, 0.06, 0.0)
			objB.cone(Vector3.ZERO, 0.24, 0.34, 0.2, 7, colBag, colBag)
			objB.cone(Vector3(0.02, 0.2, 0.0), 0.34, 0.1, 0.26, 7, colBag, colBag * 1.5)
			objB.cone(Vector3(0.03, 0.45, 0.01), 0.05, 0.11, 0.1, 5, colBag, colBag)
		StreetKinds.CRATE:
			_box(objB, Vector3(0.0, 0.26, 0.0), Vector3(0.6, 0.52, 0.48), COL_CARD)
			_box(objB, Vector3(0.0, 0.525, 0.0), Vector3(0.1, 0.012, 0.485), COL_CARD.lightened(0.25))
			_box(objB, Vector3(-0.14, 0.3, -0.243), Vector3(0.16, 0.12, 0.006), COL_PAPER)
		StreetKinds.PALLET:
			for intI: int in range(5):
				_box(objB, Vector3(0.0, 0.13, -0.44 + 0.22 * float(intI)), Vector3(1.2, 0.025, 0.14), COL_WOOD)
			for fltX: float in [-0.54, 0.0, 0.54]:
				_box(objB, Vector3(fltX, 0.06, 0.0), Vector3(0.1, 0.12, 1.0), COL_WOOD * 0.8)
		StreetKinds.BENCH:
			for intI: int in range(3):
				_box(objB, Vector3(0.0, 0.46, -0.2 + 0.17 * float(intI)), Vector3(1.8, 0.05, 0.14), COL_WOOD)
			for intI: int in range(2):
				objB.box_xf(Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0.0, 0.66 + 0.19 * float(intI), 0.27 + 0.04 * float(intI))),
					Vector3(1.8, 0.14, 0.04), COL_WOOD)
			for fltX: float in [-0.75, 0.75]:
				_box(objB, Vector3(fltX, 0.22, 0.0), Vector3(0.07, 0.44, 0.45), COL_DARK)
				objB.box_xf(Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(fltX, 0.68, 0.3)), Vector3(0.06, 0.48, 0.05), COL_DARK)
				_box(objB, Vector3(fltX, 0.64, -0.02), Vector3(0.07, 0.04, 0.46), COL_DARK)
		StreetKinds.HEADSTONE:
			# A slab with a rounded top on a foot, and lines cut into its front.
			_box(objB, Vector3(0.0, 0.08, 0.0), Vector3(0.82, 0.16, 0.34), COL_GRAVE * 0.75)
			_box(objB, Vector3(0.0, 0.5, 0.0), Vector3(0.64, 0.7, 0.14), COL_GRAVE)
			_box(objB, Vector3(0.0, 0.91, 0.0), Vector3(0.5, 0.12, 0.139), COL_GRAVE)
			_box(objB, Vector3(0.0, 1.0, 0.0), Vector3(0.28, 0.07, 0.138), COL_GRAVE)
			for intI: int in range(3):
				_box(objB, Vector3(0.0, 0.78 - 0.13 * float(intI), -0.071), Vector3(0.4 - 0.09 * float(intI), 0.035, 0.006), COL_GRAVE * 0.35)
		StreetKinds.HEADSTONE_CROSS:
			_box(objB, Vector3(0.0, 0.1, 0.0), Vector3(0.66, 0.2, 0.4), COL_GRAVE * 0.75)
			_box(objB, Vector3(0.0, 0.24, 0.0), Vector3(0.44, 0.1, 0.28), COL_GRAVE * 0.85)
			_box(objB, Vector3(0.0, 0.84, 0.0), Vector3(0.16, 1.16, 0.13), COL_GRAVE)
			_box(objB, Vector3(0.0, 1.04, 0.0), Vector3(0.66, 0.16, 0.128), COL_GRAVE)
		StreetKinds.GRAVE_SLAB:
			_box(objB, Vector3(0.0, 0.1, 0.0), Vector3(1.0, 0.2, 2.0), COL_GRAVE * 0.7)
			_box(objB, Vector3(0.0, 0.24, 0.0), Vector3(0.84, 0.1, 1.84), COL_GRAVE)
			_box(objB, Vector3(0.0, 0.294, 0.0), Vector3(0.1, 0.012, 1.3), COL_GRAVE * 0.45)
			_box(objB, Vector3(0.0, 0.295, 0.3), Vector3(0.5, 0.012, 0.1), COL_GRAVE * 0.45)
		StreetKinds.GRAVE_RAILING:
			# From the top of the wall (y 0) up: nine bars with points, between two rails.
			for fltY: float in [0.16, 1.3]:
				_box(objB, Vector3(0.0, fltY, 0.0), Vector3(2.5, 0.05, 0.05), COL_IRON)
			for intI: int in range(9):
				var fltX: float = -1.25 + 2.5 * (float(intI) + 0.5) / 9.0
				_box(objB, Vector3(fltX, 0.76, 0.0), Vector3(0.03, 1.52, 0.03), COL_IRON)
				objB.cone(Vector3(fltX, 1.52, 0.0), 0.045, 0.0, 0.16, 4, COL_IRON, COL_IRON)
		StreetKinds.FIELD_GATE:
			# 4 m of five bars, a brace across them.
			for intI: int in range(5):
				_box(objB, Vector3(0.0, 0.3 + 0.21 * float(intI), 0.0), Vector3(3.9, 0.09, 0.05), COL_WOOD)
			for fltX: float in [-1.92, 0.0, 1.92]:
				_box(objB, Vector3(fltX, 0.72, -0.04), Vector3(0.1, 1.0, 0.05), COL_WOOD * 0.85)
			for fltSide: float in [-1.0, 1.0]:
				objB.box_xf(Transform3D(Basis(Vector3.BACK, 0.41 * fltSide), Vector3(0.96 * fltSide, 0.72, -0.05)), Vector3(2.05, 0.08, 0.04), COL_WOOD * 0.85)
		StreetKinds.HAY_BALE:
			# A round one, lying on its side.
			objB.tube(Vector3(-0.62, 0.68, 0.0), Vector3(0.62, 0.68, 0.0), 0.7, 0.7, 12, Color(0.56, 0.43, 0.17, 0.02))
			for fltX: float in [-0.4, 0.0, 0.4]:
				objB.tube(Vector3(fltX - 0.02, 0.68, 0.0), Vector3(fltX + 0.02, 0.68, 0.0), 0.71, 0.71, 12, Color(0.32, 0.25, 0.1, 0.0), false)
		StreetKinds.SCARECROW:
			_box(objB, Vector3(0.0, 0.95, 0.0), Vector3(0.08, 1.9, 0.08), COL_WOOD)
			_box(objB, Vector3(0.0, 1.45, 0.0), Vector3(1.7, 0.07, 0.07), COL_WOOD)
			_box(objB, Vector3(0.0, 1.25, 0.0), Vector3(0.5, 0.72, 0.24), Color(0.36, 0.1, 0.08, 0.0))
			for fltX: float in [-0.5, 0.5]:
				_box(objB, Vector3(fltX, 1.4, 0.0), Vector3(0.6, 0.26, 0.18), Color(0.36, 0.1, 0.08, 0.0))
			_box(objB, Vector3(0.0, 1.8, 0.0), Vector3(0.28, 0.32, 0.28), Color(0.52, 0.42, 0.26, 0.0))
			objB.cone(Vector3(0.0, 1.93, 0.0), 0.4, 0.4, 0.04, 9, COL_DARK, COL_DARK)
			objB.cone(Vector3(0.0, 1.97, 0.0), 0.2, 0.13, 0.24, 8, COL_DARK, COL_DARK)
		StreetKinds.TROUGH:
			_box(objB, Vector3(0.0, 0.42, 0.0), Vector3(2.2, 0.6, 0.8), COL_STEEL)
			_box(objB, Vector3(0.0, 0.725, 0.0), Vector3(2.06, 0.02, 0.66), Color(0.04, 0.09, 0.12, 0.05))
			for fltX: float in [-0.85, 0.85]:
				_box(objB, Vector3(fltX, 0.06, 0.0), Vector3(0.12, 0.14, 0.7), COL_WOOD)
		StreetKinds.TRACTOR:
			_tractor(objB)
		StreetKinds.MAILBOX:
			_box(objB, Vector3(0.0, 0.5, 0.0), Vector3(0.09, 1.0, 0.09), COL_WOOD)
			_box(objB, Vector3(0.0, 1.12, 0.0), Vector3(0.24, 0.26, 0.5), COL_STEEL)
			_box(objB, Vector3(0.14, 1.26, 0.08), Vector3(0.02, 0.2, 0.1), COL_SIGN_RED)
		StreetKinds.CACTUS:
			# 4 m tall, an arm on each side.
			objB.cone(Vector3.ZERO, 0.24, 0.27, 3.5, 8, COL_CACTUS * 0.7, COL_CACTUS)
			objB.cone(Vector3(0.0, 3.5, 0.0), 0.27, 0.06, 0.3, 8, COL_CACTUS, COL_CACTUS)
			for arrArm: Array in [[1.0, 1.5, 1.3], [-1.0, 2.0, 0.9]]:
				var fltOut: float = 0.75 * float(arrArm[0])
				objB.tube(Vector3(0.0, arrArm[1], 0.0), Vector3(fltOut, float(arrArm[1]) + 0.12, 0.0), 0.16, 0.16, 7, COL_CACTUS * 0.8)
				objB.cone(Vector3(fltOut, arrArm[1], 0.0), 0.17, 0.17, arrArm[2], 7, COL_CACTUS * 0.8, COL_CACTUS)
				objB.cone(Vector3(fltOut, float(arrArm[1]) + float(arrArm[2]), 0.0), 0.17, 0.04, 0.2, 7, COL_CACTUS, COL_CACTUS)
		StreetKinds.CACTUS_SMALL:
			for arrBall: Array in [[0.0, 0.0, 0.34, 0.7], [0.42, 0.14, 0.24, 0.42], [-0.3, 0.3, 0.2, 0.34]]:
				var vc3Foot: Vector3 = Vector3(arrBall[0], 0.0, arrBall[1])
				objB.cone(vc3Foot, float(arrBall[2]) * 0.7, arrBall[2], float(arrBall[3]) * 0.5, 8, COL_CACTUS * 0.7, COL_CACTUS)
				objB.cone(vc3Foot + Vector3.UP * float(arrBall[3]) * 0.5, arrBall[2], float(arrBall[2]) * 0.3, float(arrBall[3]) * 0.5, 8, COL_CACTUS, COL_CACTUS)
				_box(objB, vc3Foot + Vector3.UP * (float(arrBall[3]) + 0.03), Vector3(0.1, 0.08, 0.1), Color(0.85, 0.2, 0.35, 0.05))
		StreetKinds.SCRUB:
			# Thin dry twigs, fanned out.
			for intI: int in range(11):
				var fltTurn: float = TAU * float(intI) / 11.0
				var fltLean: float = 0.35 + 0.3 * float(intI % 3)
				objB.tube(Vector3(0.0, 0.0, 0.0), Vector3(cos(fltTurn) * fltLean, 0.75 - 0.25 * fltLean, sin(fltTurn) * fltLean), 0.06, 0.015, 4,
					COL_SCRUB * (0.8 + 0.15 * float(intI % 3)), false)
		StreetKinds.ROCK:
			# Two lumps, rough and not quite round.
			objB.cone(Vector3(0.0, -0.3, 0.0), 1.05, 0.95, 0.85, 6, COL_ROCK * 0.8, COL_ROCK)
			objB.cone(Vector3(0.0, 0.55, 0.0), 0.95, 0.4, 0.75, 6, COL_ROCK, COL_ROCK * 1.1)
			objB.cone(Vector3(0.85, -0.2, 0.3), 0.6, 0.3, 0.8, 5, COL_ROCK * 0.75, COL_ROCK * 0.95)
		StreetKinds.BONES:
			# A rib cage half in the sand, and a skull.
			objB.tube(Vector3(0.0, 0.62, -0.9), Vector3(0.0, 0.5, 0.9), 0.06, 0.05, 6, COL_BONE)
			for intI: int in range(5):
				var fltZ: float = -0.7 + 0.35 * float(intI)
				for fltSide: float in [-1.0, 1.0]:
					objB.tube(Vector3(0.0, 0.58, fltZ), Vector3(0.42 * fltSide, 0.42, fltZ), 0.03, 0.03, 4, COL_BONE, false)
					objB.tube(Vector3(0.42 * fltSide, 0.42, fltZ), Vector3(0.36 * fltSide, -0.05, fltZ), 0.03, 0.02, 4, COL_BONE, false)
			_box(objB, Vector3(0.1, 0.16, -1.4), Vector3(0.3, 0.3, 0.5), COL_BONE)
			for fltSide: float in [-1.0, 1.0]:
				objB.tube(Vector3(0.1 + 0.12 * fltSide, 0.28, -1.25), Vector3(0.1 + 0.5 * fltSide, 0.5, -1.35), 0.05, 0.015, 5, COL_BONE, false)
		StreetKinds.TUMBLEWEED:
			# A loose ball of twigs.
			for intI: int in range(9):
				var fltTurn: float = TAU * float(intI) / 9.0
				var fltTilt: float = float(intI % 3) * 0.9
				var vc3Out: Vector3 = Vector3(cos(fltTurn) * cos(fltTilt), sin(fltTilt), sin(fltTurn) * cos(fltTilt)) * 0.42
				var vc3Side: Vector3 = vc3Out.cross(Vector3(0.3, 1.0, 0.2)).normalized() * 0.42
				objB.tube(Vector3(0.0, 0.42, 0.0) + vc3Out, Vector3(0.0, 0.42, 0.0) + vc3Side, 0.025, 0.02, 4, COL_SCRUB, false)
				objB.tube(Vector3(0.0, 0.42, 0.0) + vc3Side, Vector3(0.0, 0.42, 0.0) - vc3Out, 0.02, 0.025, 4, COL_SCRUB * 0.85, false)
		StreetKinds.GRAVE_LANTERN:
			objB.cone(Vector3.ZERO, 0.17, 0.09, 0.3, 6, COL_IRON, COL_IRON)
			_box(objB, Vector3(0.0, 1.2, 0.0), Vector3(0.08, 2.0, 0.08), COL_IRON)
			_box(objB, Vector3(0.0, 2.2, 0.0), Vector3(0.36, 0.05, 0.36), COL_IRON)
			_box(objB, Vector3(0.0, 2.41, 0.0), Vector3(0.22, 0.36, 0.22), COL_GHOST)
			for fltX: float in [-0.15, 0.15]:
				for fltZ: float in [-0.15, 0.15]:
					_box(objB, Vector3(fltX, 2.41, fltZ), Vector3(0.03, 0.4, 0.03), COL_IRON)
			objB.cone(Vector3(0.0, 2.6, 0.0), 0.28, 0.0, 0.26, 4, COL_IRON, COL_IRON)
		StreetKinds.HYDRANT:
			var colRed: Color = Color(0.5, 0.05, 0.03, 0.02)
			objB.cone(Vector3.ZERO, 0.17, 0.17, 0.06, 8, colRed, colRed)
			objB.cone(Vector3(0.0, 0.06, 0.0), 0.11, 0.11, 0.5, 8, colRed, colRed)
			objB.cone(Vector3(0.0, 0.56, 0.0), 0.15, 0.04, 0.17, 8, colRed, colRed)
			_box(objB, Vector3(0.0, 0.76, 0.0), Vector3(0.06, 0.07, 0.06), COL_STEEL)
			_box(objB, Vector3(0.0, 0.42, 0.0), Vector3(0.36, 0.11, 0.11), COL_STEEL)
			_box(objB, Vector3(0.0, 0.42, -0.13), Vector3(0.14, 0.14, 0.12), COL_STEEL)
		StreetKinds.BOLLARD:
			objB.cone(Vector3.ZERO, 0.085, 0.085, 0.9, 8, COL_DARK, COL_DARK)
			objB.cone(Vector3(0.0, 0.9, 0.0), 0.095, 0.03, 0.07, 8, COL_DARK, COL_DARK)
			objB.cone(Vector3(0.0, 0.7, 0.0), 0.09, 0.09, 0.08, 8, COL_SIGN_WHITE, COL_SIGN_WHITE)
		StreetKinds.NEWSPAPER:
			_box(objB, Vector3(0.0, 0.72, 0.0), Vector3(0.5, 0.72, 0.42), Color(0.6, 0.6, 0.6, 0.0))
			_box(objB, Vector3(0.0, 1.13, 0.05), Vector3(0.5, 0.12, 0.32), Color(0.5, 0.5, 0.5, 0.0))
			_box(objB, Vector3(0.0, 0.8, -0.215), Vector3(0.4, 0.42, 0.012), COL_BLACK)
			_box(objB, Vector3(0.0, 0.76, -0.224), Vector3(0.32, 0.28, 0.01), COL_PAPER)
			SignFace.text(objB, "NEWS", Vector2(0.0, 1.04), 0.075, -0.217, COL_SIGN_WHITE)
			for fltX: float in [-0.2, 0.2]:
				for fltZ: float in [-0.16, 0.16]:
					_box(objB, Vector3(fltX, 0.18, fltZ), Vector3(0.04, 0.36, 0.04), COL_DARK)
		StreetKinds.PHONE:
			_box(objB, Vector3(0.0, 0.05, 0.0), Vector3(0.98, 0.1, 0.98), COL_DARK)
			_box(objB, Vector3(0.0, 2.22, 0.0), Vector3(1.0, 0.2, 1.0), COL_DARK)
			for fltX: float in [-0.45, 0.45]:
				for fltZ: float in [-0.45, 0.45]:
					_box(objB, Vector3(fltX, 1.1, fltZ), Vector3(0.07, 2.1, 0.07), COL_DARK)
				_box(objB, Vector3(fltX, 1.35, 0.0), Vector3(0.015, 1.5, 0.83), Color(0.08, 0.14, 0.17, 0.35))
			_box(objB, Vector3(0.0, 1.1, 0.44), Vector3(0.86, 2.1, 0.04), COL_DARK)
			_box(objB, Vector3(0.0, 1.25, 0.34), Vector3(0.4, 0.62, 0.16), COL_STEEL)
			_box(objB, Vector3(0.0, 1.4, 0.255), Vector3(0.28, 0.2, 0.012), Color(0.2, 0.9, 1.0, 3.0))
			_box(objB, Vector3(-0.27, 1.25, 0.32), Vector3(0.07, 0.24, 0.08), COL_BLACK)
			_box(objB, Vector3(0.0, 2.1, 0.0), Vector3(0.7, 0.03, 0.7), COL_GLASS)
			for fltTurn: float in [0.0, PI * 0.5, PI, PI * 1.5]:
				var objSide: CityMeshBuilder = CityMeshBuilder.new()
				_box(objSide, Vector3(0.0, 2.22, -0.502), Vector3(0.84, 0.16, 0.006), Color(0.05, 0.4, 0.6, 1.2))
				SignFace.text(objSide, "PHONE", Vector2(0.0, 2.22), 0.1, -0.508, Color(1.0, 1.0, 1.0, 2.2))
				_add_turned(objB, objSide, Basis(Vector3.UP, fltTurn))
		StreetKinds.CABINET:
			_box(objB, Vector3(0.0, 0.05, 0.0), Vector3(1.14, 0.1, 0.48), COL_CONCRETE)
			_box(objB, Vector3(0.0, 0.65, 0.0), Vector3(1.08, 1.1, 0.42), Color(0.2, 0.23, 0.21, 0.0))
			_box(objB, Vector3(0.0, 1.22, 0.0), Vector3(1.14, 0.05, 0.48), Color(0.16, 0.18, 0.17, 0.0))
			_box(objB, Vector3(0.0, 0.65, -0.213), Vector3(0.015, 1.02, 0.008), COL_BLACK)
			for intI: int in range(4):
				_box(objB, Vector3(0.28, 0.95 - 0.06 * float(intI), -0.214), Vector3(0.34, 0.025, 0.008), COL_BLACK)
			_warning(objB, Vector2(-0.27, 0.85), 0.12, -0.216)
		StreetKinds.VENDING:
			_box(objB, Vector3(0.0, 0.97, 0.03), Vector3(1.0, 1.94, 0.74), Color(0.3, 0.3, 0.3, 0.0))
			_box(objB, Vector3(0.0, 1.81, -0.35), Vector3(0.94, 0.2, 0.03), Color(1.0, 1.0, 1.0, 2.2))
			_box(objB, Vector3(-0.12, 1.2, -0.35), Vector3(0.68, 0.95, 0.02), Color(0.75, 0.75, 0.75, 0.9))
			for intRow: int in range(4):
				_box(objB, Vector3(-0.12, 0.79 + 0.23 * float(intRow), -0.365), Vector3(0.68, 0.02, 0.02), COL_DARK)
				for intI: int in range(5):
					var colCan: Color = [Color(0.8, 0.08, 0.05, 0.8), Color(0.1, 0.5, 0.2, 0.8), Color(0.9, 0.6, 0.05, 0.8), Color(0.15, 0.25, 0.8, 0.8)][(intRow * 3 + intI) % 4]
					_box(objB, Vector3(-0.38 + 0.13 * float(intI), 0.87 + 0.23 * float(intRow), -0.375), Vector3(0.07, 0.13, 0.03), colCan)
			_box(objB, Vector3(0.36, 1.2, -0.35), Vector3(0.2, 0.95, 0.02), COL_DARK)
			_box(objB, Vector3(0.36, 1.45, -0.364), Vector3(0.13, 0.09, 0.012), Color(0.3, 1.0, 0.5, 2.5))
			_box(objB, Vector3(0.36, 1.2, -0.364), Vector3(0.12, 0.2, 0.012), COL_STEEL)
			_box(objB, Vector3(0.0, 0.42, -0.35), Vector3(0.66, 0.2, 0.02), COL_BLACK)
			SignFace.text(objB, "COLD DRINKS", Vector2(0.0, 1.81), 0.078, -0.369, COL_BLACK)
		StreetKinds.STALL:
			_stall(objB)
		StreetKinds.MANHOLE:
			objB.cone(Vector3(0.0, -0.02, 0.0), 0.4, 0.4, 0.03, 14, COL_DARK, Color(0.1, 0.1, 0.105, 0.0))
			objB.cone(Vector3(0.0, 0.0, 0.0), 0.33, 0.33, 0.014, 14, COL_BLACK, Color(0.16, 0.16, 0.165, 0.0))
			for intI: int in range(3):
				_box(objB, Vector3(0.0, 0.016, -0.16 + 0.16 * float(intI)), Vector3(0.44, 0.006, 0.05), COL_DARK)
		StreetKinds.VENT:
			_box(objB, Vector3(0.0, -0.01, 0.0), Vector3(0.9, 0.04, 0.6), COL_BLACK)
			for intI: int in range(8):
				_box(objB, Vector3(-0.39 + 0.111 * float(intI), 0.015, 0.0), Vector3(0.045, 0.02, 0.56), COL_STEEL)
			for fltZ: float in [-0.28, 0.28]:
				_box(objB, Vector3(0.0, 0.016, fltZ), Vector3(0.9, 0.022, 0.05), COL_STEEL)
		StreetKinds.WALL_VENT:
			_box(objB, Vector3(0.0, 0.0, -0.15), Vector3(0.7, 0.6, 0.3), COL_STEEL)
			objB.box_xf(Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0.0, 0.22, -0.42)), Vector3(0.74, 0.04, 0.4), COL_DARK)
			for intI: int in range(4):
				_box(objB, Vector3(0.0, -0.2 + 0.11 * float(intI), -0.305), Vector3(0.58, 0.05, 0.015), COL_BLACK)
		StreetKinds.CONE:
			_box(objB, Vector3(0.0, 0.02, 0.0), Vector3(0.38, 0.04, 0.38), COL_BLACK)
			objB.cone(Vector3(0.0, 0.04, 0.0), 0.15, 0.1, 0.25, 8, COL_ORANGE, COL_ORANGE)
			objB.cone(Vector3(0.0, 0.29, 0.0), 0.1, 0.072, 0.14, 8, COL_SIGN_WHITE, COL_SIGN_WHITE)
			objB.cone(Vector3(0.0, 0.43, 0.0), 0.072, 0.03, 0.22, 8, COL_ORANGE, COL_ORANGE)
		StreetKinds.BARRIER:
			for fltX: float in [-0.75, 0.75]:
				for fltLean: float in [-0.22, 0.22]:
					objB.box_xf(Transform3D(Basis(Vector3.RIGHT, fltLean), Vector3(fltX, 0.5, fltLean)), Vector3(0.06, 1.02, 0.05), COL_STEEL)
			for fltY: float in [0.55, 0.88]:
				for fltZ: float in [-1.0, 1.0]:
					for intI: int in range(8):
						_box(objB, Vector3(-0.7875 + 0.225 * float(intI), fltY, fltZ * (0.23 - fltY * 0.17)), Vector3(0.225, 0.2, 0.03),
							COL_ORANGE if intI % 2 == 0 else COL_SIGN_WHITE)
			_box(objB, Vector3(0.75, 1.1, 0.0), Vector3(0.18, 0.2, 0.08), COL_AMBER)
		StreetKinds.ROADWORK:
			# A hole dug in the pavement, with what came out of it beside.
			objB.box_xf(Transform3D(Basis(), Vector3(0.0, 0.012, 0.0)), Vector3(1.8, 0.03, 1.1), Color(0.035, 0.028, 0.02, 0.0))
			for fltZ: float in [-0.58, 0.58]:
				_box(objB, Vector3(0.0, 0.03, fltZ), Vector3(1.96, 0.07, 0.08), COL_CONCRETE)
			for fltX: float in [-0.94, 0.94]:
				_box(objB, Vector3(fltX, 0.03, 0.0), Vector3(0.08, 0.07, 1.2), COL_CONCRETE)
			objB.cone(Vector3(1.45, 0.0, 0.1), 0.55, 0.1, 0.42, 7, Color(0.12, 0.09, 0.06, 0.0), Color(0.15, 0.11, 0.07, 0.0))
			objB.tube(Vector3(-0.8, 0.1, 0.15), Vector3(0.85, 0.1, 0.05), 0.09, 0.09, 7, Color(0.4, 0.2, 0.06, 0.0))
		StreetKinds.POWER_BOX:
			_box(objB, Vector3(0.0, 0.0, -0.1), Vector3(0.5, 0.7, 0.2), Color(0.28, 0.3, 0.31, 0.0))
			_box(objB, Vector3(0.0, 0.37, -0.12), Vector3(0.56, 0.04, 0.26), COL_STEEL)
			_box(objB, Vector3(0.2, 0.0, -0.21), Vector3(0.03, 0.12, 0.03), COL_BLACK)
			for fltX: float in [-0.13, 0.13]:
				objB.tube(Vector3(fltX, -1.45, -0.05), Vector3(fltX, -0.35, -0.05), 0.03, 0.03, 5, COL_STEEL, false)
			objB.tube(Vector3(0.0, 0.35, -0.05), Vector3(0.0, 1.9, -0.05), 0.03, 0.03, 5, COL_STEEL, false)
			_warning(objB, Vector2(-0.04, 0.08), 0.11, -0.204)
			_box(objB, Vector3(0.14, 0.27, -0.204), Vector3(0.04, 0.04, 0.012), Color(1.0, 0.15, 0.05, 3.5))
		StreetKinds.PHONE_BOX:
			_box(objB, Vector3(0.0, 0.0, -0.06), Vector3(0.32, 0.42, 0.12), Color(0.42, 0.42, 0.38, 0.0))
			_box(objB, Vector3(0.0, 0.0, -0.122), Vector3(0.27, 0.36, 0.008), Color(0.35, 0.35, 0.32, 0.0))
			for intI: int in range(4):
				var fltX: float = -0.1 + 0.066 * float(intI)
				objB.tube(Vector3(fltX, -0.2, -0.05), Vector3(fltX * 2.2, -1.25, -0.03), 0.012, 0.012, 4, COL_BLACK, false)
			objB.tube(Vector3(0.05, 0.2, -0.05), Vector3(0.05, 1.7, -0.03), 0.014, 0.014, 4, COL_BLACK, false)
			_box(objB, Vector3(-0.1, 0.13, -0.13), Vector3(0.03, 0.03, 0.01), Color(0.2, 1.0, 0.3, 3.5))
		StreetKinds.AIR_CON:
			_box(objB, Vector3(0.0, 0.0, -0.3), Vector3(0.95, 0.65, 0.42), Color(0.45, 0.45, 0.43, 0.0))
			for fltX: float in [-0.35, 0.35]:
				_box(objB, Vector3(fltX, -0.36, -0.26), Vector3(0.05, 0.05, 0.52), COL_DARK)
			SignFace.shape(objB, SignFace.round_shape(Vector2(0.14, 0.0), 0.26, 12), -0.512, COL_BLACK)
			for intI: int in range(4):
				SignFace.stroke(objB, Vector2(0.14, 0.0), Vector2(0.14, 0.0) + Vector2.from_angle(0.4 + PI * 0.5 * float(intI)) * 0.2, 0.06, -0.516, COL_STEEL)
			objB.tube(Vector3(0.42, -0.3, -0.1), Vector3(0.42, -1.1, -0.03), 0.025, 0.025, 5, COL_DARK, false)
		StreetKinds.FIRE_ESCAPE:
			_fire_escape(objB)
		StreetKinds.PIPE:
			objB.tube(Vector3(0.0, 0.0, -0.12), Vector3(0.0, FLT_PIPE, -0.12), 0.07, 0.07, 7, Color(0.24, 0.23, 0.22, 0.0), false)
			objB.tube(Vector3(0.0, 0.1, -0.12), Vector3(0.0, 0.24, -0.12), 0.095, 0.095, 7, COL_DARK)
			_box(objB, Vector3(0.0, 1.6, -0.06), Vector3(0.24, 0.05, 0.12), COL_DARK)


## The plate that says electricity.
static func _warning(objB: CityMeshBuilder, vc2Mid: Vector2, fltR: float, fltZ: float) -> void:
	SignFace.shape(objB, SignFace.round_shape(vc2Mid, fltR, 3, PI * 0.5), fltZ, COL_SIGN_YELLOW)
	SignFace.line(objB, PackedVector2Array([vc2Mid + Vector2(0.02, fltR * 0.6), vc2Mid + Vector2(-0.02, fltR * 0.1),
		vc2Mid + Vector2(0.02, fltR * 0.1), vc2Mid + Vector2(-0.015, -fltR * 0.35)]), fltR * 0.12, fltZ - 0.003, COL_SIGN_BLACK)


## Another builder's triangles, turned.
static func _add_turned(objB: CityMeshBuilder, objFrom: CityMeshBuilder, basTurn: Basis) -> void:
	for intI: int in range(objFrom.pckVerts.size()):
		objB.pckVerts.append(basTurn * objFrom.pckVerts[intI])
		objB.pckNormals.append(basTurn * objFrom.pckNormals[intI])
	objB.pckColours.append_array(objFrom.pckColours)
	objB.pckUvs.append_array(objFrom.pckUvs)
	objB.pckUv2s.append_array(objFrom.pckUv2s)


## A cart with a counter, pots, a cloth roof with lanterns, and two stools.
static func _stall(objB: CityMeshBuilder) -> void:
	_box(objB, Vector3(0.0, 0.55, 0.0), Vector3(2.2, 0.8, 0.9), Color(0.26, 0.15, 0.08, 0.0))
	_box(objB, Vector3(0.0, 0.98, -0.05), Vector3(2.35, 0.06, 1.05), COL_STEEL)
	for fltX: float in [-1.12, 1.12]:
		_box(objB, Vector3(fltX, 0.25, 0.1), Vector3(0.06, 0.5, 0.5), COL_BLACK)
		_box(objB, Vector3(fltX, 1.65, 0.38), Vector3(0.05, 1.4, 0.05), COL_DARK)
		_box(objB, Vector3(fltX, 1.6, -0.42), Vector3(0.05, 1.3, 0.05), COL_DARK)
	for intI: int in range(8):
		var colStripe: Color = Color(0.5, 0.5, 0.5, 0.12) if intI % 2 == 0 else Color(0.12, 0.12, 0.12, 0.02)
		objB.box_xf(Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(-1.1375 + 0.325 * float(intI), 2.3, -0.1)), Vector3(0.325, 0.05, 1.5), colStripe)
	for intI: int in range(3):
		objB.cone(Vector3(-0.8 + 0.8 * float(intI), 1.72, -0.72), 0.06, 0.13, 0.13, 7, COL_LAMP, COL_LAMP)
		objB.cone(Vector3(-0.8 + 0.8 * float(intI), 1.85, -0.72), 0.13, 0.05, 0.13, 7, COL_LAMP, COL_LAMP)
	_box(objB, Vector3(0.0, 2.12, 0.1), Vector3(1.9, 0.05, 0.08), Color(1.0, 0.85, 0.6, 2.0))
	for fltX: float in [-0.7, -0.2]:
		objB.cone(Vector3(fltX, 1.01, 0.15), 0.19, 0.2, 0.26, 9, COL_STEEL, COL_BLACK)
	_box(objB, Vector3(0.55, 1.1, 0.2), Vector3(0.7, 0.18, 0.35), Color(1.0, 0.7, 0.35, 0.7))
	_box(objB, Vector3(0.0, 0.6, -0.456), Vector3(1.6, 0.42, 0.012), Color(0.35, 0.03, 0.02, 0.5))
	SignFace.text(objB, "NOODLES", Vector2(0.0, 0.6), 0.22, -0.466, Color(1.0, 0.8, 0.35, 2.4))
	for fltX: float in [-0.5, 0.5]:
		objB.cone(Vector3(fltX, 0.0, -0.95), 0.15, 0.04, 0.5, 6, COL_DARK, COL_DARK)
		objB.cone(Vector3(fltX, 0.5, -0.95), 0.17, 0.17, 0.05, 8, Color(0.4, 0.05, 0.04, 0.0), Color(0.4, 0.05, 0.04, 0.0))


## One storey: a landing with railings, and the steps up from it to the next one. There can be a thousand of these
## in view, so its bars have three sides and its slats and steps no thickness.
static func _fire_escape(objB: CityMeshBuilder) -> void:
	var colIron: Color = Color(0.08, 0.08, 0.085, 0.0)
	for intI: int in range(5):
		_plate(objB, Vector3(0.0, 0.0, -0.1 - 0.23 * float(intI)), Vector2(4.2, 0.14), colIron)
	for fltX: float in [-2.1, 0.0, 2.1]:
		_bar(objB, Vector3(fltX, -0.04, 0.0), Vector3(fltX, -0.04, -1.1), 0.035, colIron)
		_bar(objB, Vector3(fltX, -0.8, 0.0), Vector3(fltX, -0.06, -1.0), 0.025, colIron)
	for fltY: float in [0.5, 1.0]:
		_bar(objB, Vector3(-2.1, fltY, -1.08), Vector3(2.1, fltY, -1.08), 0.025, colIron)
		for fltX: float in [-2.1, 2.1]:
			_bar(objB, Vector3(fltX, fltY, 0.0), Vector3(fltX, fltY, -1.08), 0.025, colIron)
	for intI: int in range(7):
		_bar(objB, Vector3(-2.1 + 0.7 * float(intI), 0.0, -1.08), Vector3(-2.1 + 0.7 * float(intI), 1.0, -1.08), 0.02, colIron)
	# The steps.
	for fltZ: float in [-0.25, -0.85]:
		_bar(objB, Vector3(-1.5, 0.0, fltZ), Vector3(1.3, FLT_STOREY, fltZ), 0.04, colIron)
	for intI: int in range(1, 12):
		var fltT: float = float(intI) / 12.0
		_plate(objB, Vector3(lerpf(-1.5, 1.3, fltT), FLT_STOREY * fltT, -0.55), Vector2(0.22, 0.6), colIron)


static func _bar(objB: CityMeshBuilder, vc3A: Vector3, vc3B: Vector3, fltR: float, colIn: Color) -> void:
	objB.tube(vc3A, vc3B, fltR, fltR, 3, colIn, false)


## A level plate without thickness, seen from above and below.
static func _plate(objB: CityMeshBuilder, vc3Mid: Vector3, vc2Size: Vector2, colIn: Color) -> void:
	var vc3X: Vector3 = Vector3(vc2Size.x * 0.5, 0.0, 0.0)
	var vc3Z: Vector3 = Vector3(0.0, 0.0, vc2Size.y * 0.5)
	for vc3Out: Vector3 in [Vector3.UP, Vector3.DOWN]:
		objB.tri_out(vc3Mid - vc3X - vc3Z, vc3Mid + vc3X - vc3Z, vc3Mid + vc3X + vc3Z, vc3Out, colIn)
		objB.tri_out(vc3Mid - vc3X - vc3Z, vc3Mid + vc3X + vc3Z, vc3Mid - vc3X + vc3Z, vc3Out, colIn)


static func _poster(strKind: String, objB: CityMeshBuilder) -> void:
	var fltZ: float = -0.03
	match strKind:
		"poster_gig":
			SignFace.shape(objB, SignFace.rect(Vector2.ZERO, Vector2(0.8, 1.15)), fltZ, Color(0.45, 0.45, 0.45, 0.08))
			SignFace.shape(objB, SignFace.round_shape(Vector2(0.0, 0.12), 0.27, 9), fltZ - 0.003, COL_INK)
			SignFace.shape(objB, SignFace.round_shape(Vector2(0.0, 0.12), 0.13, 5, 0.3), fltZ - 0.006, Color(0.6, 0.55, 0.4, 0.15))
			SignFace.text(objB, "LIVE", Vector2(0.0, 0.46), 0.13, fltZ - 0.003, COL_INK)
			SignFace.text(objB, "TONIGHT", Vector2(0.0, -0.3), 0.1, fltZ - 0.003, COL_INK)
		"poster_noodles":
			SignFace.shape(objB, SignFace.rect(Vector2.ZERO, Vector2(0.75, 1.0)), fltZ, Color(0.5, 0.42, 0.25, 0.06))
			SignFace.shape(objB, PackedVector2Array([Vector2(-0.26, 0.05), Vector2(-0.15, -0.16), Vector2(0.15, -0.16), Vector2(0.26, 0.05)]),
				fltZ - 0.003, Color(0.5, 0.05, 0.03, 0.05))
			for intI: int in range(3):
				var fltX: float = -0.12 + 0.12 * float(intI)
				SignFace.line(objB, PackedVector2Array([Vector2(fltX, 0.09), Vector2(fltX + 0.03, 0.15), Vector2(fltX - 0.02, 0.21), Vector2(fltX + 0.02, 0.27)]),
					0.018, fltZ - 0.003, COL_INK)
			SignFace.text(objB, "NOODLES", Vector2(0.0, 0.39), 0.1, fltZ - 0.003, Color(0.5, 0.05, 0.03, 0.05))
			SignFace.text(objB, "ALL NIGHT", Vector2(0.0, -0.32), 0.075, fltZ - 0.003, COL_INK)
		_:
			SignFace.shape(objB, SignFace.rect(Vector2.ZERO, Vector2(0.6, 0.85)), fltZ, COL_PAPER)
			SignFace.text(objB, "WANTED", Vector2(0.0, 0.32), 0.085, fltZ - 0.003, COL_INK)
			SignFace.shape(objB, SignFace.rect(Vector2(0.0, 0.02), Vector2(0.4, 0.42)), fltZ - 0.003, Color(0.2, 0.19, 0.16, 0.0))
			SignFace.shape(objB, SignFace.round_shape(Vector2(0.0, 0.07), 0.1, 9), fltZ - 0.006, COL_PAPER)
			SignFace.shape(objB, PackedVector2Array([Vector2(-0.16, -0.19), Vector2(0.16, -0.19), Vector2(0.09, -0.05), Vector2(-0.09, -0.05)]), fltZ - 0.006, COL_PAPER)
			SignFace.text(objB, "REWARD", Vector2(0.0, -0.31), 0.07, fltZ - 0.003, COL_INK)


static func _sign(strKind: String, objB: CityMeshBuilder) -> void:
	var vc2Mid: Vector2 = Vector2(0.0, FLT_SIGN_UP)
	var fltZ: float = FLT_SIGN_Z
	var fltIn: float = fltZ - 0.009
	_box(objB, Vector3(0.0, 1.45, 0.0), Vector3(0.06, 2.9, 0.05), COL_POLE)
	match strKind:
		StreetKinds.SIGN_ALL_WAY:
			SignFace.plate(objB, SignFace.round_shape(vc2Mid, 0.41, 8, PI / 8.0), 0.03, COL_SIGN_RED, COL_SIGN_WHITE, fltZ)
			SignFace.text(objB, "STOP", vc2Mid, 0.17, fltIn, COL_SIGN_WHITE)
			SignFace.plate(objB, SignFace.rect(vc2Mid - Vector2(0.0, 0.5), Vector2(0.5, 0.16)), 0.012, COL_SIGN_RED, COL_SIGN_WHITE, fltZ)
			SignFace.text(objB, "ALL WAY", vc2Mid - Vector2(0.0, 0.5), 0.065, fltIn, COL_SIGN_WHITE)
		StreetKinds.SIGN_GIVE_WAY:
			SignFace.plate(objB, SignFace.round_shape(vc2Mid + Vector2(0.0, 0.06), 0.52, 3, -PI * 0.5), 0.1, COL_SIGN_WHITE, COL_SIGN_RED, fltZ)
		StreetKinds.SIGN_ROUNDABOUT:
			SignFace.plate(objB, SignFace.round_shape(vc2Mid, 0.5, 4), 0.03, COL_SIGN_YELLOW, COL_SIGN_BLACK, fltZ)
			for intI: int in range(3):
				var pckArc: PackedVector2Array = PackedVector2Array()
				for intK: int in range(5):
					# Round to the left over the top is clockwise: they go anticlockwise, keeping right.
					pckArc.append(vc2Mid + Vector2.from_angle(TAU * float(intI) / 3.0 + 0.36 * float(intK)) * 0.17)
				SignFace.arrow(objB, pckArc, 0.045, fltIn, COL_SIGN_BLACK)
		StreetKinds.SIGN_LEFT_ONLY, StreetKinds.SIGN_RIGHT_ONLY:
			var fltWay: float = -1.0 if strKind == StreetKinds.SIGN_LEFT_ONLY else 1.0
			SignFace.plate(objB, SignFace.rect(vc2Mid, Vector2(0.66, 0.8)), 0.02, COL_SIGN_WHITE, COL_SIGN_BLACK, fltZ)
			SignFace.arrow(objB, PackedVector2Array([vc2Mid + Vector2(-0.13 * fltWay, -0.1), vc2Mid + Vector2(-0.13 * fltWay, 0.16),
				vc2Mid + Vector2(0.06 * fltWay, 0.16)]), 0.075, fltIn, COL_SIGN_BLACK)
			SignFace.text(objB, "ONLY", vc2Mid - Vector2(0.0, 0.27), 0.13, fltIn, COL_SIGN_BLACK)
		StreetKinds.SIGN_LEFT_OR_RIGHT:
			SignFace.plate(objB, SignFace.rect(vc2Mid - Vector2(0.0, 0.2), Vector2(1.2, 0.5)), 0.02, COL_SIGN_YELLOW, COL_SIGN_BLACK, fltZ)
			for fltWay: float in [-1.0, 1.0]:
				SignFace.arrow(objB, PackedVector2Array([vc2Mid - Vector2(0.0, 0.2), vc2Mid + Vector2(0.32 * fltWay, -0.2)]), 0.085, fltIn, COL_SIGN_BLACK)
		StreetKinds.SIGN_NO_LEFT, StreetKinds.SIGN_NO_RIGHT:
			var fltWay: float = -1.0 if strKind == StreetKinds.SIGN_NO_LEFT else 1.0
			SignFace.plate(objB, SignFace.rect(vc2Mid, Vector2(0.72, 0.72)), 0.015, COL_SIGN_WHITE, COL_SIGN_BLACK, fltZ)
			SignFace.arrow(objB, PackedVector2Array([vc2Mid + Vector2(-0.1 * fltWay, -0.17), vc2Mid + Vector2(-0.1 * fltWay, 0.07),
				vc2Mid + Vector2(0.04 * fltWay, 0.07)]), 0.06, fltIn, COL_SIGN_BLACK)
			SignFace.ring(objB, vc2Mid, 0.28, 0.06, fltIn - 0.003, COL_SIGN_RED)
			SignFace.stroke(objB, vc2Mid + Vector2(-0.19, 0.19), vc2Mid + Vector2(0.19, -0.19), 0.055, fltIn - 0.005, COL_SIGN_RED)
		StreetKinds.SIGN_NO_ENTRY:
			SignFace.plate(objB, SignFace.rect(vc2Mid, Vector2(0.86, 0.86)), 0.0, COL_SIGN_WHITE, COL_SIGN_WHITE, fltZ)
			SignFace.shape(objB, SignFace.round_shape(vc2Mid, 0.4, 18), fltIn, COL_SIGN_RED)
			SignFace.shape(objB, SignFace.rect(vc2Mid, Vector2(0.62, 0.13)), fltIn - 0.004, COL_SIGN_WHITE)
			SignFace.text(objB, "DO NOT", vc2Mid + Vector2(0.0, 0.19), 0.09, fltIn - 0.004, COL_SIGN_WHITE)
			SignFace.text(objB, "ENTER", vc2Mid - Vector2(0.0, 0.19), 0.09, fltIn - 0.004, COL_SIGN_WHITE)
		StreetKinds.SIGN_ONE_WAY:
			# Read from the road's start: straight on.
			SignFace.plate(objB, SignFace.rect(vc2Mid, Vector2(0.55, 0.8)), 0.02, COL_SIGN_BLACK, COL_SIGN_WHITE, fltZ)
			SignFace.arrow(objB, PackedVector2Array([vc2Mid - Vector2(0.0, 0.12), vc2Mid + Vector2(0.0, 0.14)]), 0.1, fltIn, COL_SIGN_WHITE)
			SignFace.text(objB, "ONE WAY", vc2Mid - Vector2(0.0, 0.28), 0.075, fltIn, COL_SIGN_WHITE)
		StreetKinds.SIGN_DEAD_END:
			SignFace.plate(objB, SignFace.round_shape(vc2Mid, 0.5, 4), 0.03, COL_SIGN_YELLOW, COL_SIGN_BLACK, fltZ)
			SignFace.text(objB, "DEAD", vc2Mid + Vector2(0.0, 0.085), 0.12, fltIn, COL_SIGN_BLACK)
			SignFace.text(objB, "END", vc2Mid - Vector2(0.0, 0.095), 0.12, fltIn, COL_SIGN_BLACK)
		StreetKinds.SIGN_NO_PASSING:
			SignFace.plate(objB, PackedVector2Array([vc2Mid + Vector2(-0.45, 0.42), vc2Mid + Vector2(-0.45, -0.42), vc2Mid + Vector2(0.75, 0.0)]),
				0.025, COL_SIGN_YELLOW, COL_SIGN_BLACK, fltZ)
			SignFace.text(objB, "NO", vc2Mid + Vector2(-0.27, 0.16), 0.1, fltIn, COL_SIGN_BLACK)
			SignFace.text(objB, "PASSING", vc2Mid + Vector2(-0.08, 0.0), 0.1, fltIn, COL_SIGN_BLACK)
			SignFace.text(objB, "ZONE", vc2Mid + Vector2(-0.2, -0.16), 0.1, fltIn, COL_SIGN_BLACK)
		StreetKinds.SIGN_ROADWORKS:
			SignFace.plate(objB, SignFace.round_shape(vc2Mid, 0.5, 4), 0.03, COL_SIGN_ORANGE, COL_SIGN_BLACK, fltZ)
			SignFace.text(objB, "ROAD", vc2Mid + Vector2(0.0, 0.085), 0.12, fltIn, COL_SIGN_BLACK)
			SignFace.text(objB, "WORK", vc2Mid - Vector2(0.0, 0.095), 0.12, fltIn, COL_SIGN_BLACK)


## A parked car's shape with its lamps out and without the light they throw on the road. Painted parts are white, for the
## instance's colour.
static func _parked(strKind: String) -> ArrayMesh:
	if not TrafficFleet.objNow.has_parked():
		return ArrayMesh.new()
	var arrCar: Array = TrafficFleet.objNow.parked_shape(strKind).surface_get_arrays(0)
	var pckColours: PackedColorArray = arrCar[Mesh.ARRAY_COLOR]
	var pckUvs: PackedVector2Array = arrCar[Mesh.ARRAY_TEX_UV]
	for intI: int in range(pckColours.size()):
		var intPart: int = roundi(pckUvs[intI].x)
		var intLook: int = SheetVehicles.look_of(intPart, pckColours[intI])
		var colPart: Color = pckColours[intI].srgb_to_linear()
		if intPart == Shapes.Part.PAINT:
			colPart = Color.WHITE
		elif intPart == Shapes.Part.HEADLIGHT:
			colPart = Color(0.5, 0.5, 0.5)
		elif intPart != Shapes.Part.FIXED:
			colPart = colPart * 0.4
		colPart.a = 0.0
		pckColours[intI] = colPart
		pckUvs[intI] = Vector2(float(intLook), 0.0) if SharedSheet.bolOn else Vector2.ZERO
	var arrOut: Array = []
	arrOut.resize(Mesh.ARRAY_MAX)
	arrOut[Mesh.ARRAY_VERTEX] = arrCar[Mesh.ARRAY_VERTEX]
	arrOut[Mesh.ARRAY_NORMAL] = arrCar[Mesh.ARRAY_NORMAL]
	arrOut[Mesh.ARRAY_COLOR] = pckColours
	arrOut[Mesh.ARRAY_TEX_UV] = pckUvs
	arrOut[Mesh.ARRAY_INDEX] = arrCar[Mesh.ARRAY_INDEX]
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrOut)
	return mshOut


## A plume: a few puffs, which steam.gdshader turns to the camera and moves. UV is the place on a puff, UV2.x
## which puff it is, as a share.
static func _steam(intPuffs: int) -> ArrayMesh:
	var pckVerts: PackedVector3Array = PackedVector3Array()
	var pckUvs: PackedVector2Array = PackedVector2Array()
	var pckUv2s: PackedVector2Array = PackedVector2Array()
	for intPuff: int in range(intPuffs):
		for vc2Corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			pckVerts.append(Vector3(vc2Corner.x - 0.5, 0.5 - vc2Corner.y, 0.0))
			pckUvs.append(vc2Corner)
			pckUv2s.append(Vector2(float(intPuff) / float(intPuffs), 0.0))
	var arrOut: Array = []
	arrOut.resize(Mesh.ARRAY_MAX)
	arrOut[Mesh.ARRAY_VERTEX] = pckVerts
	arrOut[Mesh.ARRAY_TEX_UV] = pckUvs
	arrOut[Mesh.ARRAY_TEX_UV2] = pckUv2s
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrOut)
	return mshOut
