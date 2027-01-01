extends SceneTree
## Stretches a WAV into a loop with JyveStretch, for make_sounds.py. Runs inside the JyveStretch project
## (its scripts are loaded by path, so this one also opens in BubbleCity, which has no copy of it):
## godot --headless --path ../JyveStretch -s <BubbleCity>/bubble_city/tools/sounds/stretch.gd -- in.wav out.wav seconds [setting=value ...]
##
## The settings are JSVoice's: fltStretch, fltPitchSemitones, intBlurBins, fltLowpassHz, fltWander...

const STR_ADDON: String = "res://addons/jyvestretch/"
const INT_WINDOW: int = 16384


func _init() -> void:
	quit(_run())


func _run() -> int:
	var arrArgs: PackedStringArray = OS.get_cmdline_user_args()
	if arrArgs.size() < 3 or not ResourceLoader.exists(STR_ADDON + "js_baker.gd"):
		push_error("[Stretch] Needs in.wav, out.wav and seconds, and --path at a copy of JyveStretch")
		return 1
	var dicWav: Dictionary = load(STR_ADDON + "js_wav_loader.gd").load_file(arrArgs[0])
	if not bool(dicWav["bolOk"]):
		push_error("[Stretch] %s" % dicWav["strError"])
		return 1
	var dicVoice: Dictionary = {}
	for strArg: String in arrArgs.slice(3):
		dicVoice[strArg.get_slice("=", 0)] = str_to_var(strArg.get_slice("=", 1))
	var objSource: RefCounted = load(STR_ADDON + "js_source.gd").from_wav(dicWav, "source")
	objSource.analyze(INT_WINDOW)
	var sndOut: AudioStreamWAV = load(STR_ADDON + "js_baker.gd").bake(objSource, dicVoice, float(arrArgs[2]), 2.0, "bake", Callable(), 1)
	return 0 if sndOut.save_to_wav(arrArgs[1]) == OK else 1
