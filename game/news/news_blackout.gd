class_name NewsBlackout
extends Node
## A blackout from the news: takes the power from a district. Its windows, neon, signs and traffic lights go
## out with a stutter, and come back the same way. The buildings' and streets' shaders ask whether they are inside its
## outline (CityChunk.set_dark), so nothing is built again; the traffic takes a dead traffic light for an all-way
## stop (NewsRoads.is_dark). Vehicles, and all that is underground, keep their lights.

## On and off as the power goes, by seconds since: how much of it is gone.
const ARR_STUTTER: Array[Vector2] = [Vector2(0.0, 0.7), Vector2(0.12, 0.0), Vector2(0.5, 0.9), Vector2(0.62, 0.2), Vector2(1.1, 1.0)]
## Lights this far under the district's ground stay on, metres.
const FLT_UNDER: float = 3.0

var nodNews: CityNews
## The district that is dark, or was last.
var objEvent: NewsEvent = null
## Seconds since it began or ended.
var fltSince: float = 0.0
var bolOut: bool = false
var fltDark: float = 0.0


func setup(nodNewsIn: CityNews) -> void:
	nodNews = nodNewsIn
	nodNews.started.connect(_on_started)
	nodNews.ended.connect(_on_ended)
	nodNews.nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: _tell_place())
	CityChunk.set_dark(0.0)


func _on_started(objNew: NewsEvent) -> void:
	if not objNew.resKind.bolBlackout:
		return
	objEvent = objNew
	bolOut = true
	fltSince = 0.0
	_tell_place()


func _on_ended(objOld: NewsEvent) -> void:
	if objOld == objEvent and bolOut:
		bolOut = false
		fltSince = 0.0


func _process(fltDelta: float) -> void:
	if objEvent == null:
		return
	fltSince += fltDelta
	var fltGone: float = 0.0
	for vc2Step: Vector2 in ARR_STUTTER:
		if fltSince >= vc2Step.x:
			fltGone = vc2Step.y
	var fltNew: float = fltGone if bolOut else 1.0 - fltGone
	if fltNew != fltDark:
		fltDark = fltNew
		CityChunk.set_dark(fltDark)
	if not bolOut and fltSince > ARR_STUTTER[-1].x:
		objEvent = null


## Hands the shaders the district's edges, from the scene's own middle.
func _tell_place() -> void:
	if objEvent == null:
		return
	var vc2Base: Vector2 = Vector2(nodNews.nodOrigin.scene_x(objEvent.fltBaseX), nodNews.nodOrigin.scene_z(objEvent.fltBaseZ))
	var pckEdges: PackedVector3Array = PackedVector3Array()
	for vc3Edge: Vector3 in objEvent.pckEdges:
		pckEdges.append(Vector3(vc3Edge.x, vc3Edge.y, vc3Edge.z + Vector2(vc3Edge.x, vc3Edge.y).dot(vc2Base)))
	CityChunk.set_dark_place(pckEdges, CityGen.ground_height(objEvent.fltX, objEvent.fltZ) - FLT_UNDER)


func _exit_tree() -> void:
	CityChunk.set_dark(0.0)
