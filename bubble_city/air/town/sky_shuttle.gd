class_name SkyShuttle
extends FerryBoat
## One of the shuttles between a skyport and the neighbourhood in the sky (SkyTown): a ferry that flies. It keeps the same timetable, carries whoever
## is on it the same way, and lets down the ramp at the end where it has docked. Its looks come from the SkyFleet.

var _arrCopies: Array[MultiMesh] = []
var _fltBlades: float = 0.0


## Each part is a single copy, as the cars' material wants one's custom data.
func _add_mesh(mshIn: Mesh, nodInto: Node3D) -> Node3D:
	var mmsOne: MultiMesh = CarLook.make_copies(mshIn, 1)
	mmsOne.set_instance_transform(0, Transform3D.IDENTITY)
	mmsOne.set_instance_custom_data(0, Color(0.0, 0.0, 1.0, 0.0))
	_arrCopies.append(mmsOne)
	var nodCopies: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodCopies.multimesh = mmsOne
	nodCopies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodInto.add_child(nodCopies)
	return nodCopies


func _place() -> Transform3D:
	var trnOut: Transform3D = super()
	trnOut.origin.y = objSpot.fltHigh
	return trnOut


func _process(fltDelta: float) -> void:
	super(fltDelta)
	_fltBlades = fposmod(_fltBlades + fltDelta * 2.3, 1.0)
	for mmsOne: MultiMesh in _arrCopies:
		mmsOne.set_instance_custom_data(0, Color(0.0, 0.0, 1.0, -_fltBlades))
