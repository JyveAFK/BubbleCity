class_name CityInstances
extends RefCounted
## The repeated objects of one cell (M4 prep, per-cell MultiMesh): signal poles, highway
## lamps, containers, and later trees and bushes. A worker fills it while meshing (through
## CityMeshBuilder.instance(), which lifts each object onto the ground like a vertex);
## CityChunk then makes one MultiMeshInstance3D per kind from it, as a child of the chunk.
## So they move with the floating origin, hide and cache with their cell, and a kind's
## all-or-nothing culling only ever covers one 400 m cell.
##
## A buffer holds INT_FLOATS per instance, in the layout MultiMesh.buffer wants for
## TRANSFORM_3D with colours: the transform's three rows (x.x, y.x, z.x, origin.x, x.y, ...),
## then the colour (r, g, b, a). The colour multiplies the kind's vertex colours.
## The meshes for each kind are in CityInstanceKinds.

const INT_FLOATS: int = 16

## Kind name -> PackedFloat32Array (INT_FLOATS per instance), in the cell's local frame.
var dicBuffers: Dictionary[String, PackedFloat32Array] = {}


## One instance of strKind (a CityInstanceKinds name) at xfIn (local, already lifted) with
## the colour colIn (white leaves the kind's own colours).
func add(strKind: String, xfIn: Transform3D, colIn: Color = Color.WHITE) -> void:
	if not dicBuffers.has(strKind):
		dicBuffers[strKind] = PackedFloat32Array()
	var pckB: PackedFloat32Array = dicBuffers[strKind]
	var basB: Basis = xfIn.basis
	var vc3O: Vector3 = xfIn.origin
	pckB.append_array(PackedFloat32Array([
		basB.x.x, basB.y.x, basB.z.x, vc3O.x,
		basB.x.y, basB.y.y, basB.z.y, vc3O.y,
		basB.x.z, basB.y.z, basB.z.z, vc3O.z,
		colIn.r, colIn.g, colIn.b, colIn.a]))
	dicBuffers[strKind] = pckB


func is_empty() -> bool:
	return dicBuffers.is_empty()


## How many instances in all.
func count() -> int:
	var intTotal: int = 0
	for strKind: String in dicBuffers:
		@warning_ignore("integer_division")
		intTotal += dicBuffers[strKind].size() / INT_FLOATS
	return intTotal
