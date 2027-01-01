class_name CityInstanceKinds
extends RefCounted
## What each kind of CityInstances object looks like and how far it is drawn. Used by
## CityChunk on the main thread: the meshes are made once and shared by every cell. Each
## kind's mesh is in the object's own frame (see the notes by each name); the instance
## transform puts it in the cell.
##
## Signals (traffic lights) stay baked into the "street" surface: measured, they needed five
## kinds a cell (pole, arm, head x3 lit lamps, as arm length and lit lamp vary) for about 200
## instances, which added more draw calls than the vertices saved. Kinds pay off when there are
## many identical copies of ONE mesh (containers, lamps, trees).
##
## To add a kind: a name constant, a mesh in _make(), a line in RANGES (and BUILDING if it
## wants the building material), then CityMeshBuilder.instance(NAME, ...) where it is meshed.
## To let yours take its place, add it to OWN_IDS, and a ModelSlot to bubble_city/world/street/street_slots.tscn.

## A highway lamp on the parapet: pole up from the origin, head leaning out towards +x.
const HIGHWAY_LAMP: String = "highway_lamp"
## A 40 ft container, middle of its foot at the origin, lying along x, door end at +x.
const CONTAINER: String = "container"

## A lit bus shelter (CityBusStops): middle of its foot at the origin, x along the kerb, -Z to the road.
const BUS_SHELTER: String = "bus_shelter"

## Placeholder trees and bushes (M4b, CityFlora): trunk at the origin, up.
const BROADLEAF: String = "tree_broadleaf"
const PINE: String = "tree_pine"
const BUSH: String = "bush"
## A dead tree in a graveyard (CityGraveyardMesh).
const BARE_TREE: String = "tree_bare"
const COL_BARK: Color = Color(0.085, 0.075, 0.07, 0.0)
const COL_TRUNK: Color = Color(0.2, 0.13, 0.09, 0.02)
const COL_LEAF: Color = Color(0.13, 0.33, 0.15, 0.06)
const COL_NEEDLE: Color = Color(0.08, 0.24, 0.17, 0.06)
const COL_SHRUB: Color = Color(0.17, 0.3, 0.12, 0.05)

## A bench: its middle on the ground at the origin, lying along x, whoever sits on it looking towards -z.
## The one kind here that StreetThings draws, with the rest of the street (StreetKinds has it too).
const BENCH: String = "bench"

## Kind -> [how far it is drawn (m), fade margin (m)], as the surfaces they came from had.
const RANGES: Dictionary[String, Vector2] = {
	"highway_lamp": Vector2(1400.0, 100.0),
	"container": Vector2(1800.0, 150.0),
	"tree_broadleaf": Vector2(1400.0, 150.0),
	"tree_pine": Vector2(1400.0, 150.0),
	"bush": Vector2(500.0, 60.0),
	"tree_bare": Vector2(700.0, 80.0),
	"bus_shelter": Vector2(450.0, 50.0),
	"bench": Vector2(170.0, 0.0),
}
## Kinds that use the buildings' material (the others use the blockout one).
const BUILDING: Array[String] = ["container"]
## Kinds you can swap for a model of your own, and their ids in the Models dock (OwnModels).
const OWN_IDS: Dictionary[String, String] = {"bus_shelter": "street/bus_shelter", "tree_bare": "street/tree_bare"}

static var dicMeshes: Dictionary[String, ArrayMesh] = {}
## The kinds drawn with your model, which keeps its own materials.
static var dicOwn: Dictionary[String, bool] = {}


## The shared mesh of a kind (made on first use; main thread).
static func mesh_for(strKind: String) -> ArrayMesh:
	if not dicMeshes.has(strKind) and OWN_IDS.has(strKind):
		var mshOwn: ArrayMesh = OwnMeshes.mesh(OWN_IDS[strKind])
		if mshOwn != null:
			dicMeshes[strKind] = mshOwn
			dicOwn[strKind] = true
	if not dicMeshes.has(strKind):
		dicMeshes[strKind] = placeholder(strKind)
	return dicMeshes[strKind]


## The mesh a kind has without a model of yours.
static func placeholder(strKind: String) -> ArrayMesh:
	var objB: CityMeshBuilder = CityMeshBuilder.new()
	if BUILDING.has(strKind):
		# All metal, so all of it in the one builder.
		objB.bolSurfaceUv = true
		objB.intPart = CityMeshBuilder.Part.METAL
	_make(strKind, objB)
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, objB.arrays_building(false) if BUILDING.has(strKind) else objB.arrays())
	return mshOut


static func _make(strKind: String, objB: CityMeshBuilder) -> void:
	match strKind:
		"highway_lamp":
			var fltH: float = CityHighwayMesh.FLT_LAMP_HEIGHT
			objB.box(Vector3(0.0, fltH * 0.5, 0.0), Vector3(0.12, 0.0, 0.0), Vector3(0.0, fltH * 0.5, 0.0), Vector3(0.0, 0.0, 0.12), CityHighwayMesh.COL_POLE)
			objB.box(Vector3(1.4, fltH, 0.0), Vector3(0.5, 0.0, 0.0), Vector3(0.0, 0.12, 0.0), Vector3(0.0, 0.0, 1.0), CityHighwayMesh.COL_LAMP)
		"container":
			var vc3S: Vector3 = CityPlaceholders.VC3_CONTAINER
			objB.box(Vector3(0.0, vc3S.y * 0.5, 0.0), Vector3(vc3S.x * 0.5, 0.0, 0.0), Vector3(0.0, vc3S.y * 0.5, 0.0), Vector3(0.0, 0.0, vc3S.z * 0.5), Color.WHITE)
			# The door end, a shade darker, so the boxes read as containers.
			objB.box(Vector3(vc3S.x * 0.5 + 0.02, vc3S.y * 0.5, 0.0), Vector3(0.025, 0.0, 0.0), Vector3(0.0, vc3S.y * 0.46, 0.0),
				Vector3(0.0, 0.0, vc3S.z * 0.46), Color(0.65, 0.65, 0.65, 1.0))
		"bus_shelter":
			CityBusStops.make_shelter(objB)
		"tree_broadleaf":
			objB.box(Vector3(0.0, 1.2, 0.0), Vector3(0.18, 0.0, 0.0), Vector3(0.0, 1.2, 0.0), Vector3(0.0, 0.0, 0.18), COL_TRUNK)
			objB.cone(Vector3(0.0, 2.0, 0.0), 1.3, 2.3, 1.4, 6, COL_LEAF.darkened(0.3), COL_LEAF)
			objB.cone(Vector3(0.0, 3.4, 0.0), 2.3, 0.0, 2.2, 6, COL_LEAF, COL_LEAF.lightened(0.15))
		"tree_bare":
			_bare_tree(objB)
		"tree_pine":
			objB.box(Vector3(0.0, 0.8, 0.0), Vector3(0.15, 0.0, 0.0), Vector3(0.0, 0.8, 0.0), Vector3(0.0, 0.0, 0.15), COL_TRUNK)
			objB.cone(Vector3(0.0, 1.4, 0.0), 1.8, 0.0, 3.2, 6, COL_NEEDLE.darkened(0.3), COL_NEEDLE)
			objB.cone(Vector3(0.0, 3.4, 0.0), 1.3, 0.0, 3.0, 6, COL_NEEDLE, COL_NEEDLE.lightened(0.15))
		"bush":
			objB.cone(Vector3(0.0, 0.0, 0.0), 0.7, 0.95, 0.5, 6, COL_SHRUB.darkened(0.3), COL_SHRUB)
			objB.cone(Vector3(0.0, 0.5, 0.0), 0.95, 0.0, 0.6, 6, COL_SHRUB, COL_SHRUB.lightened(0.15))


## A crooked trunk that forks twice, about 7 m high.
static func _bare_tree(objB: CityMeshBuilder) -> void:
	var rngTree: RandomNumberGenerator = RandomNumberGenerator.new()
	rngTree.seed = 13
	var arrTrunk: Array[Vector3] = [Vector3(0.0, -0.2, 0.0), Vector3(0.12, 1.3, 0.05), Vector3(-0.1, 2.5, 0.12), Vector3(0.15, 3.7, 0.0), Vector3(0.05, 5.0, -0.2)]
	for intI: int in range(arrTrunk.size() - 1):
		objB.tube(arrTrunk[intI], arrTrunk[intI + 1], 0.24 - 0.05 * float(intI), 0.19 - 0.05 * float(intI), 5, COL_BARK, false)
	for intI: int in range(7):
		var fltAngle: float = TAU * float(intI) * 0.382
		var fltFrom: float = 0.42 + 0.58 * float(intI) / 6.0
		var fltAt: float = fltFrom * float(arrTrunk.size() - 1)
		var intPiece: int = mini(floori(fltAt), arrTrunk.size() - 2)
		var vc3From: Vector3 = arrTrunk[intPiece].lerp(arrTrunk[intPiece + 1], fltAt - float(intPiece))
		var vc3Out: Vector3 = Vector3(cos(fltAngle), rngTree.randf_range(0.35, 0.8), sin(fltAngle)).normalized()
		var vc3Mid: Vector3 = vc3From + vc3Out * rngTree.randf_range(0.8, 1.3)
		var vc3End: Vector3 = vc3Mid + (vc3Out + Vector3(0.0, 0.7, 0.0)).normalized() * rngTree.randf_range(0.7, 1.2)
		objB.tube(vc3From, vc3Mid, 0.09, 0.06, 4, COL_BARK, false)
		objB.tube(vc3Mid, vc3End, 0.06, 0.015, 3, COL_BARK, false)
		for fltSide: float in [-1.0, 1.0]:
			var vc3Twig: Vector3 = (vc3Out.rotated(Vector3.UP, fltSide * rngTree.randf_range(0.6, 1.1)) + Vector3(0.0, rngTree.randf_range(-0.2, 0.5), 0.0)).normalized()
			objB.tube(vc3Mid, vc3Mid + vc3Twig * rngTree.randf_range(0.7, 1.3), 0.04, 0.01, 3, COL_BARK, false)
