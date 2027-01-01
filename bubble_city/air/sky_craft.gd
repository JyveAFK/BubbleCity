class_name SkyCraft
extends RefCounted
## One design of flying craft, as the sky traffic needs to know it. The SkyFleet hands them out.

var strName: String = ""
## What kind of hull it has: "air_taxi".
var strHull: String = ""
## Its width with fans and blades, its height and its length, metres.
var vc3Size: Vector3 = Vector3.ONE
## The box round its hull alone, and how far over that the whole craft is lifted, metres.
var aabbHull: AABB = AABB()
var fltLift: float = 0.0
## Places on the hull by name ("Main" is its engine, "Rider", "Hands_R", "Feet"), not lifted.
var dicMounts: Dictionary[String, Transform3D] = {}
var bolBeacons: bool = false
## Where its searchlight shines from, or zero: it has none to search with.
var vc3Lamp: Vector3 = Vector3.ZERO


## The whole craft, facing -Z with its feet at the origin.
func mesh(_matCraft: Material) -> ArrayMesh:
	return ArrayMesh.new()


## The same in pieces, where each goes, and whether it is the hatch at the back: [ArrayMesh, Transform3D, bool].
func pieces(_matCraft: Material) -> Array[Array]:
	return []
