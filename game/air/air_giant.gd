class_name AirGiant
extends RefCounted
## Something very big in the air (a blimp, a cargo ship) that the everyday craft have to go round: a box as large as it is, on an AirFlight.
## Whoever flies it puts it in AirTraffic.arrGiants and keeps fly() up to date.

## How large it is, width, height and length, metres, and where the middle of that is from its own origin.
var vc3Size: Vector3 = Vector3.ONE
var vc3Middle: Vector3 = Vector3.ZERO
## Its flight, when that began (AirTraffic.fltClock), and the one after it if that is known. Before and after them it stays where they start
## and end.
var objFlight: AirFlight = null
var fltStart: float = 0.0
var objNext: AirFlight = null


func fly(objOn: AirFlight, fltFrom: float, objThen: AirFlight = null) -> void:
	objFlight = objOn
	fltStart = fltFrom
	objNext = objThen


## A copy that stays as it is, for a worker thread.
func kept() -> AirGiant:
	var objOut: AirGiant = AirGiant.new()
	objOut.vc3Size = vc3Size
	objOut.vc3Middle = vc3Middle
	objOut.fly(objFlight, fltStart, objNext)
	return objOut


## Whether a flight that starts at a moment comes this near it, metres.
func is_hit_by(objOther: AirFlight, fltFrom: float, fltApart: float) -> bool:
	if objFlight == null:
		return false
	var vc3Half: Vector3 = vc3Size * 0.5 + Vector3.ONE * fltApart
	var fltReach: float = vc3Half.length()
	var intI: int = 0
	while intI < objOther.pckTrack.size():
		var fltTime: float = fltFrom + float(intI) * AirFlight.FLT_STEP - fltStart
		var objOn: AirFlight = objFlight
		if fltTime > objOn.seconds() and objNext != null:
			fltTime -= objOn.seconds()
			objOn = objNext
		fltTime = clampf(fltTime, 0.0, objOn.seconds())
		var vc3From: Vector3 = objOther.pckTrack[intI] - objOn.at(fltTime) + Vector3(objOther.fltBaseX - objOn.fltBaseX, 0.0, objOther.fltBaseZ - objOn.fltBaseZ)
		var fltFar: float = vc3From.length() - vc3Middle.length()
		if fltFar < fltReach:
			var vc3In: Vector3 = (Basis.from_euler(objOn.turn(fltTime)).inverse() * vc3From - vc3Middle).abs()
			if vc3In.x < vc3Half.x and vc3In.y < vc3Half.y and vc3In.z < vc3Half.z:
				return true
		# While it is far off, no need to look at every moment: nothing here does over 200 m a second.
		intI += maxi(1, floori((fltFar - fltReach) / (200.0 * AirFlight.FLT_STEP)))
	return false
