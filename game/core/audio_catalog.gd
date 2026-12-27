extends RefCounted
## Engine-free catalog of original music and sound-effect assets.
## No engine classes are referenced so unit tests can inspect it headlessly.

const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"
const VOICE_BUS := "Voice"

const MUSIC_TRACKS := [
	{
		"id": "first_light_frost",
		"title": "First Light Frost",
		"path": "res://assets/audio/music/first_light_frost.ogg",
		"volume_db": 0.0,
	},
	{
		"id": "longest_night_workshop",
		"title": "Longest Night Workshop",
		"path": "res://assets/audio/music/longest_night_workshop.ogg",
		"volume_db": 0.0,
	},
	{
		"id": "returning_sun",
		"title": "Returning Sun",
		"path": "res://assets/audio/music/returning_sun.ogg",
		"volume_db": 0.0,
	},
]

const PLAYLIST := ["first_light_frost", "longest_night_workshop", "returning_sun"]

const CUES := {
	"ui_open": {
		"path": "res://assets/audio/sfx/ui_open.wav",
		"volume_db": 0.0,
		"description": "Soft airy panel/modal open whoosh.",
	},
	"ui_toggle": {
		"path": "res://assets/audio/sfx/ui_toggle.wav",
		"volume_db": -1.0,
		"description": "Gentle tactile settings-toggle detent click.",
	},
	"ui_start": {
		"path": "res://assets/audio/sfx/ui_start.wav",
		"volume_db": 0.0,
		"description": "Warm two-note start chime with a tiny relay click.",
	},
	"ui_pick": {
		"path": "res://assets/audio/sfx/ui_pick.wav",
		"volume_db": -1.0,
		"description": "Soft cable or tool pickup tick.",
	},
	"ui_ok": {
		"path": "res://assets/audio/sfx/ui_ok.wav",
		"volume_db": 0.0,
		"description": "Lever/latch click with a warm confirmation blip.",
	},
	"ui_error": {
		"path": "res://assets/audio/sfx/ui_error.wav",
		"volume_db": -3.0,
		"description": "Soft muted low double-thud, non-startling error nudge.",
	},
	"ui_complete": {
		"path": "res://assets/audio/sfx/ui_complete.wav",
		"volume_db": 0.0,
		"description": "Calm rising three-note chime with snow shimmer.",
	},
}
