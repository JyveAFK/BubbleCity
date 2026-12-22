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
## ModelOverride later: replace dicMeshes[kind] with the model's mesh for that id; every
## instance in every cell follows (CityChunk would rebuild loaded cells' nodes).

## A highway lamp on the parapet: pole up from the origin, head leaning out towards +x.
const HIGHWAY_LAMP: String = "highway_lamp"
## A 40 ft container, middle of its foot at the origin, lying along x, door end at +x.
const CONTAINER: String = "container"

## Kind -> [how far it is drawn (m), fade margin (m)], as the surfaces they came from had.
const RANGES: Dictionary[String, Vector2] = {
	"highway_lamp": Vector2(1400.0, 100.0),
	"container": Vector2(1800.0, 150.0),
}
## Kinds that use the buildings' material (the others use the blockout one).
const BUILDING: Array[String] = ["container"]

static var dicMeshes: Dictionary[String, ArrayMesh] = {}


## The shared mesh of a kind (made on first use; main thread).
static func mesh_for(strKind: String) -> ArrayMesh:
	if not dicMeshes.has(strKind):
		var objB: CityMeshBuilder = CityMeshBuilder.new()
		_make(strKind, objB)
		var mshOut: ArrayMesh = ArrayMesh.new()
		mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, objB.arrays())
		dicMeshes[strKind] = mshOut
	return dicMeshes[strKind]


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
