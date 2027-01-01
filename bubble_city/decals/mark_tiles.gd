class_name MarkTiles
extends RefCounted
## The marks on streets and walls (decals): what is where on the two sheets beside this, and the meshes and materials they are
## drawn with. marks.png says where a mark darkens what is under it (white: the most), posters.png is in colour. Both are drawn by
## bubble_city/tools/decals/make_decals.py; put your own pictures in the same places to change them.
##
## They are flat pieces just over the surface, not Godot's Decal nodes: in a browser the first Decal near a
## thing makes another shader for it in play, and no more than 8 show on one mesh, which here is a whole district's road.
##
## A piece says which tile it is in its colour: colour() for a mark, poster_colour() for a poster.

enum Tile { TYRE, OLD_SKID, DRIPS, OIL, SMEAR, TAR, CRACKS, SEAM, SCORCH_A, SCORCH_B, GUM, SPILL }

const STR_MARKS: String = "res://bubble_city/decals/marks.png"
const STR_POSTERS: String = "res://bubble_city/decals/posters.png"
## Tiles on marks.png are counted in sixteenths (4 by 4), on posters.png in eighths (4 by 2).
const INT_MARKS: int = 16
const INT_POSTERS: int = 8
## A poster's size, and how far it is off the wall, metres.
const VC2_POSTER: Vector2 = Vector2(0.8, 1.2)
const FLT_OFF_WALL: float = 0.03

static var matMark: ShaderMaterial = null
static var matPoster: ShaderMaterial = null


## fltDark: 0 to 1.
static func colour(intTile: Tile, fltDark: float) -> Color:
	return Color(float(intTile) / float(INT_MARKS), fltDark, 0.0, 1.0)


## fltBright: 1 as new, less for an old one.
static func poster_colour(intPoster: int, fltBright: float) -> Color:
	return Color(float(intPoster) / float(INT_POSTERS), fltBright, 0.0, 1.0)


static func mark_material() -> ShaderMaterial:
	if matMark == null:
		matMark = _material("res://bubble_city/decals/mark.gdshader", STR_MARKS)
		# Before steam, spray and the like, which are see-through too.
		matMark.render_priority = -1
	return matMark


static func poster_material() -> ShaderMaterial:
	if matPoster == null:
		matPoster = _material("res://bubble_city/decals/poster.gdshader", STR_POSTERS)
	return matPoster


static func _material(strShader: String, strSheet: String) -> ShaderMaterial:
	var matOut: ShaderMaterial = ShaderMaterial.new()
	matOut.shader = load(strShader) as Shader
	matOut.set_shader_parameter("picture", load(strSheet) as Texture2D)
	WebLooks.simplify(matOut)
	return matOut


## Marks are gone from this far off, metres.
static func set_reach(fltFar: float) -> void:
	mark_material().set_shader_parameter("gone_at", fltFar)


## One metre square, lying flat; z is along the mark.
static func flat_mesh() -> ArrayMesh:
	return _piece(PackedVector3Array([Vector3(-0.5, 0.0, -0.5), Vector3(0.5, 0.0, -0.5), Vector3(0.5, 0.0, 0.5), Vector3(-0.5, 0.0, 0.5)]), Vector3.UP)


## A poster: its middle at the origin, facing -Z, as the other things on walls.
static func poster_mesh() -> ArrayMesh:
	var vc2H: Vector2 = VC2_POSTER * 0.5
	return _piece(PackedVector3Array([Vector3(vc2H.x, vc2H.y, -FLT_OFF_WALL), Vector3(-vc2H.x, vc2H.y, -FLT_OFF_WALL),
		Vector3(-vc2H.x, -vc2H.y, -FLT_OFF_WALL), Vector3(vc2H.x, -vc2H.y, -FLT_OFF_WALL)]), Vector3.FORWARD)


## Four corners, clockwise as seen from the front, from the picture's top left.
static func _piece(pckCorners: PackedVector3Array, vc3Normal: Vector3) -> ArrayMesh:
	return surface(pckCorners, PackedVector2Array([Vector2.ZERO, Vector2(1.0, 0.0), Vector2.ONE, Vector2(0.0, 1.0)]), vc3Normal,
		PackedInt32Array([0, 1, 2, 0, 2, 3]))


static func surface(pckVerts: PackedVector3Array, pckUvs: PackedVector2Array, vc3Normal: Vector3, pckIndices: PackedInt32Array) -> ArrayMesh:
	var pckNormals: PackedVector3Array = PackedVector3Array()
	pckNormals.resize(pckVerts.size())
	pckNormals.fill(vc3Normal)
	var pckColours: PackedColorArray = PackedColorArray()
	pckColours.resize(pckVerts.size())
	pckColours.fill(Color.WHITE)
	var arrArrays: Array = []
	arrArrays.resize(Mesh.ARRAY_MAX)
	arrArrays[Mesh.ARRAY_VERTEX] = pckVerts
	arrArrays[Mesh.ARRAY_NORMAL] = pckNormals
	arrArrays[Mesh.ARRAY_TEX_UV] = pckUvs
	arrArrays[Mesh.ARRAY_COLOR] = pckColours
	arrArrays[Mesh.ARRAY_INDEX] = pckIndices
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrArrays)
	return mshOut


## A MultiMesh of these, as both renderers need it.
static func copies(mshOne: Mesh, intCount: int) -> MultiMesh:
	var mmsOut: MultiMesh = MultiMesh.new()
	mmsOut.transform_format = MultiMesh.TRANSFORM_3D
	mmsOut.use_colors = true
	mmsOut.mesh = mshOne
	mmsOut.instance_count = intCount
	return mmsOut
