extends Node
## Sound cue stub (autoload: Sfx). Audio is wired after providers and models are chosen.

var last_cue: String = ""


func play(cue: String) -> void:
	last_cue = cue
	if not Settings.sound_enabled:
		return
	# Audio playback lands here once sound assets exist (Music/SFX/Voice buses).


func voice(key: String) -> void:
	# Voice prompts land here once a provider and model are chosen.
	if key == "":
		return
