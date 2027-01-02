class_name FerryHorn
extends RefCounted
## The ferry's horn: one long, low note, worked out here.

const INT_RATE: int = 22050
const FLT_LONG: float = 2.2

static var _sndHorn: AudioStreamWAV = null


static func stream() -> AudioStreamWAV:
	if _sndHorn != null:
		return _sndHorn
	var intCount: int = int(FLT_LONG * float(INT_RATE))
	var pckOut: PackedByteArray = PackedByteArray()
	pckOut.resize(intCount * 2)
	for intI: int in range(intCount):
		var fltT: float = float(intI) / float(INT_RATE)
		var fltWave: float = 0.0
		# Two notes a little apart, each with the overtones of a pipe.
		for fltNote: float in [98.0, 123.5]:
			for intOver: int in range(1, 6):
				fltWave += sin(TAU * fltNote * float(intOver) * fltT) / float(intOver * intOver) * (1.0 if intOver % 2 == 1 else 0.6)
		var fltLoud: float = smoothstep(0.0, 0.12, fltT) * (1.0 - smoothstep(FLT_LONG - 0.5, FLT_LONG, fltT))
		pckOut.encode_s16(intI * 2, int(clampf(fltWave * fltLoud * 0.33, -1.0, 1.0) * 32000.0))
	_sndHorn = AudioStreamWAV.new()
	_sndHorn.format = AudioStreamWAV.FORMAT_16_BITS
	_sndHorn.mix_rate = INT_RATE
	_sndHorn.data = pckOut
	return _sndHorn
