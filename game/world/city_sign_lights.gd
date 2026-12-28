class_name CitySignLights
extends Node3D
## The soft coloured glow that signs, lanterns and runes near the camera throw on the wet road: a
## few lamps with no shadows, handed to the brightest and nearest of them. Where the signs are comes with
## each cell (CityCellData.pckGlows, from CityGlows). They go off with their street's neon at dawn.
## How many there are follows GameSettings.intReflections.

## Lamps by GameSettings.Reflections.
const ARR_LAMPS: Array[int] = [0, 14, 36]
## Signs light the road up to this far from the camera, fading over the last part, metres.
const FLT_REACH: float = 75.0
const FLT_FADE: float = 25.0
## How far a lamp shines, metres, and how brightly for a sign of power 1.
const FLT_RANGE: float = 11.0
const FLT_ENERGY: float = 1.2
## Seconds between looks at which signs are near, and for a lamp to come on or go off.
const FLT_WAIT: float = 0.2
const FLT_EASE: float = 0.35

var nodCamera: Camera3D
var nodStreamer: CityStreamer
var arrLamps: Array[OmniLight3D] = []
## By lamp: its sign's key (empty: free) and its brightness when fully on.
var arrKeys: Array[String] = []
var arrPower: Array[float] = []
var fltWait: float = 0.0
## The light picture (QualitySettings) has fewer lamps.
var bolLight: bool = GameSettings.is_light()


func setup(nodNewCamera: Camera3D, nodNewStreamer: CityStreamer) -> void:
	nodCamera = nodNewCamera
	nodStreamer = nodNewStreamer


func _process(fltDelta: float) -> void:
	if nodCamera == null:
		return
	var intWant: int = ARR_LAMPS[clampi(GameSettings.intReflections, 0, ARR_LAMPS.size() - 1)]
	if bolLight:
		intWant = mini(intWant, GameSettings.light().intSignLamps)
	if arrLamps.size() != intWant:
		_make_lamps(intWant)
	if intWant == 0:
		return
	fltWait -= fltDelta
	if fltWait <= 0.0:
		fltWait = FLT_WAIT
		_choose()
	for intI: int in range(arrLamps.size()):
		var nodLamp: OmniLight3D = arrLamps[intI]
		nodLamp.light_energy = move_toward(nodLamp.light_energy, arrPower[intI], fltDelta * FLT_ENERGY * 2.0 / FLT_EASE)
		nodLamp.visible = nodLamp.light_energy > 0.001


func _make_lamps(intCount: int) -> void:
	for nodLamp: OmniLight3D in arrLamps:
		nodLamp.queue_free()
	arrLamps.clear()
	arrKeys.clear()
	arrPower.clear()
	for intI: int in range(intCount):
		var nodLamp: OmniLight3D = OmniLight3D.new()
		nodLamp.omni_range = FLT_RANGE
		# Even light: the lamp sits right by its wall, which would burn out white.
		nodLamp.omni_attenuation = 0.2
		# No highlights: in a puddle, nearly a mirror, they would outshine the sign itself, and the
		# mirrored street already has the sign in it.
		nodLamp.light_specular = 0.0
		nodLamp.light_energy = 0.0
		nodLamp.shadow_enabled = false
		nodLamp.visible = false
		# Not the drains or the subway (render layer 2, as for the Sun).
		nodLamp.light_cull_mask = 0xFFFFF & ~2
		add_child(nodLamp)
		arrLamps.append(nodLamp)
		arrKeys.append("")
		arrPower.append(0.0)


## Picks the signs to light and gives new ones the lamps that are free and dark.
func _choose() -> void:
	var vc3At: Vector3 = nodCamera.global_position
	# [how much it matters, key, place, colour, power]
	var arrFound: Array[Array] = []
	var fltCell: float = CityGen.cell_size()
	for vc2iCell: Vector2i in nodStreamer.dicChunks:
		var nodChunk: CityChunk = nodStreamer.dicChunks[vc2iCell]
		var vc3Local: Vector3 = vc3At - nodChunk.position
		# A district reaches a little past its square.
		if vc3Local.x < -fltCell or vc3Local.x > fltCell * 2.0 or vc3Local.z < -fltCell or vc3Local.z > fltCell * 2.0:
			continue
		var pckGlows: PackedFloat32Array = nodChunk.objData.pckGlows
		for intI: int in range(0, pckGlows.size(), CityGlows.INT_FLOATS):
			var fltDx: float = pckGlows[intI] - vc3Local.x
			var fltDz: float = pckGlows[intI + 2] - vc3Local.z
			if absf(fltDx) > FLT_REACH or absf(fltDz) > FLT_REACH:
				continue
			var vc3Glow: Vector3 = Vector3(pckGlows[intI], pckGlows[intI + 1], pckGlows[intI + 2])
			var fltFar: float = vc3Glow.distance_to(vc3Local)
			if fltFar >= FLT_REACH:
				continue
			var fltPower: float = pckGlows[intI + 6] * CityChunk.neon_of(int(pckGlows[intI + 7])) * CityChunk.power_at(nodChunk.position + vc3Glow) * smoothstep(FLT_REACH, FLT_REACH - FLT_FADE, fltFar)
			if fltPower < 0.01:
				continue
			arrFound.append([fltPower / (fltFar + 10.0), "%d,%d,%d" % [vc2iCell.x, vc2iCell.y, intI], nodChunk.position + vc3Glow,
				Color(pckGlows[intI + 3], pckGlows[intI + 4], pckGlows[intI + 5]), fltPower])
	arrFound.sort_custom(func(arrA: Array, arrB: Array) -> bool: return float(arrA[0]) > float(arrB[0]))
	var dicWanted: Dictionary[String, Array] = {}
	for intI: int in range(mini(arrFound.size(), arrLamps.size())):
		dicWanted[String(arrFound[intI][1])] = arrFound[intI]
	for intI: int in range(arrLamps.size()):
		if dicWanted.has(arrKeys[intI]):
			var arrSign: Array = dicWanted[arrKeys[intI]]
			arrPower[intI] = float(arrSign[4]) * FLT_ENERGY
			arrLamps[intI].position = arrSign[2] # The floating origin may have moved.
			dicWanted.erase(arrKeys[intI])
		else:
			arrPower[intI] = 0.0
			if arrLamps[intI].light_energy <= 0.001:
				arrKeys[intI] = ""
	var intLamp: int = 0
	for strKey: String in dicWanted:
		while intLamp < arrLamps.size() and arrKeys[intLamp] != "":
			intLamp += 1
		if intLamp >= arrLamps.size():
			return # Next time, once a lamp has gone dark.
		var arrSign: Array = dicWanted[strKey]
		arrKeys[intLamp] = strKey
		arrLamps[intLamp].position = arrSign[2]
		arrLamps[intLamp].light_color = (arrSign[3] as Color).linear_to_srgb()
		arrPower[intLamp] = float(arrSign[4]) * FLT_ENERGY
