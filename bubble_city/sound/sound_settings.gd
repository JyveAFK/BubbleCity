class_name SoundSettings
extends Resource
## The city's sounds and how loud each one is. The values in use are in bubble_city/sound/sound_settings.tres:
## open it in the inspector to change them, or to put your own sounds in place of the placeholders (Ogg,
## MP3 or WAV; the ones that go on and on are looped by the game, whatever their import says). Used by
## CitySound (backgrounds) and CitySoundSpots (close up). An empty slot is silent.

const STR_PATH: String = "res://bubble_city/sound/sound_settings.tres"

## How loud all of the city's sound is, dB: kept low, well behind the game (Jyve, 2026-12-27). 0 is
## as loud as the sounds were made, and every 6 dB less is half as strong.
@export_range(-60.0, 6.0, 0.5) var fltCityDb: float = -12.0

@export_group("Backgrounds")
## By name (CitySound.STR_BEDS): the loop, and how loud it is at its loudest, dB.
@export var dicBeds: Dictionary[String, AudioStream] = {}
@export var dicBedDb: Dictionary[String, float] = {}
## Seconds to go from one kind of area's sound to the next.
@export_range(0.1, 20.0, 0.1, "or_greater") var fltBlendSeconds: float = 2.5
## How far round the camera decides what is heard, metres.
@export_range(5.0, 300.0, 5.0) var fltListenRadius: float = 70.0
## Under a bridge or a deck: how much quieter the rain is, dB, and the pitch it is muffled above, Hz.
@export_range(-40.0, 0.0, 0.5) var fltCoverDb: float = -7.0
@export_range(200.0, 20000.0, 50.0) var fltCoverHz: float = 1400.0

@export_group("Close up")
## By name (CitySoundSpots.STR_LOOPS): the loop, how loud it is, dB, how far away it can be heard,
## metres, and how many of them play at once (the nearest).
@export var dicLoops: Dictionary[String, AudioStream] = {}
@export var dicLoopDb: Dictionary[String, float] = {}
@export var dicLoopReach: Dictionary[String, float] = {}
@export var dicLoopCount: Dictionary[String, int] = {}

@export_group("Shops")
## One of these at a time, from a shop's door nearby.
@export var arrShop: Array[AudioStream] = []
@export_range(-60.0, 12.0, 0.5) var fltShopDb: float = 0.0
@export_range(5.0, 200.0, 1.0) var fltShopReach: float = 38.0
## Seconds between them, at least and at most.
@export_range(0.5, 300.0, 0.5, "or_greater") var fltShopWaitMin: float = 4.0
@export_range(0.5, 300.0, 0.5, "or_greater") var fltShopWaitMax: float = 14.0

@export_group("Sirens")
@export var arrSirens: Array[AudioStream] = []
@export_range(-60.0, 12.0, 0.5) var fltSirenDb: float = -8.0
## Seconds between them, at least and at most.
@export_range(1.0, 1800.0, 1.0, "or_greater") var fltSirenWaitMin: float = 50.0
@export_range(1.0, 1800.0, 1.0, "or_greater") var fltSirenWaitMax: float = 170.0
## How far off they are, metres, and how fast they go by, m/s.
@export_range(50.0, 2000.0, 10.0) var fltSirenNear: float = 300.0
@export_range(50.0, 2000.0, 10.0) var fltSirenFar: float = 700.0
@export_range(0.0, 60.0, 1.0) var fltSirenSpeed: float = 18.0


static func load_shared() -> SoundSettings:
	var resOut: SoundSettings = load(STR_PATH) as SoundSettings
	return resOut if resOut != null else SoundSettings.new()


## Makes a sound go round and round, whatever kind of file it is and however it was imported.
static func loop(sndIn: AudioStream) -> AudioStream:
	if sndIn is AudioStreamOggVorbis:
		(sndIn as AudioStreamOggVorbis).loop = true
	elif sndIn is AudioStreamMP3:
		(sndIn as AudioStreamMP3).loop = true
	elif sndIn is AudioStreamWAV:
		var sndWav: AudioStreamWAV = sndIn as AudioStreamWAV
		if sndWav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			sndWav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			sndWav.loop_begin = 0
			sndWav.loop_end = roundi(sndWav.get_length() * float(sndWav.mix_rate))
	return sndIn
