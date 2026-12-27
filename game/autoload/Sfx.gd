extends Node
## Audio autoload (Sfx). Loads original music/SFX, plays a calm crossfading
## playlist and one-shot interface cues. Respects Settings.sound_enabled.

const AudioCatalog := preload("res://core/audio_catalog.gd")
const MUSIC_BUS_VOLUME_DB := -14.0
const SFX_BUS_VOLUME_DB := -6.0
const VOICE_BUS_VOLUME_DB := -6.0
const MUSIC_CROSSFADE_S := 1.2
const MUSIC_FADE_IN_S := 0.8

var last_cue: String = ""
var _music_players: Array[AudioStreamPlayer] = []
var _sfx_players: Array[AudioStreamPlayer] = []
var _music_streams: Array[AudioStream] = []
var _sfx_streams: Dictionary = {}
var _active_music_index: int = 0
var _track_index: int = 0
var _music_started: bool = false
var _next_sfx_player: int = 0
var _cue_play_count: int = 0
var _played_cues: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	_create_players()
	_load_streams()
	_apply_sound_enabled(Settings.sound_enabled)


func _exit_tree() -> void:
	for player in _music_players:
		player.stop()
		player.stream = null
	for sfx in _sfx_players:
		sfx.stop()
		sfx.stream = null
	_music_streams.clear()
	_sfx_streams.clear()


func _ensure_bus(bus_name: String, volume_db: float) -> int:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		index = AudioServer.bus_count
		AudioServer.add_bus(index)
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")
	AudioServer.set_bus_volume_db(index, volume_db)
	return index


func _ensure_buses() -> void:
	_ensure_bus(AudioCatalog.MUSIC_BUS, MUSIC_BUS_VOLUME_DB)
	_ensure_bus(AudioCatalog.SFX_BUS, SFX_BUS_VOLUME_DB)
	_ensure_bus(AudioCatalog.VOICE_BUS, VOICE_BUS_VOLUME_DB)


func _create_players() -> void:
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.name = "MusicPlayer%d" % i
		player.bus = AudioCatalog.MUSIC_BUS
		player.volume_db = -40.0
		player.finished.connect(_on_music_finished.bind(player))
		add_child(player)
		_music_players.append(player)
	for i in 3:
		var sfx := AudioStreamPlayer.new()
		sfx.name = "SfxPlayer%d" % i
		sfx.bus = AudioCatalog.SFX_BUS
		add_child(sfx)
		_sfx_players.append(sfx)


func _load_streams() -> void:
	for track in AudioCatalog.MUSIC_TRACKS:
		var stream := _load_audio_stream(str(track.get("path", "")))
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = false
		_music_streams.append(stream)
	for cue_name in AudioCatalog.CUES:
		var spec: Dictionary = AudioCatalog.CUES[cue_name]
		_sfx_streams[str(cue_name)] = _load_audio_stream(str(spec.get("path", "")))


func _load_audio_stream(path: String) -> AudioStream:
	if path == "" or not ResourceLoader.exists(path):
		return null
	var loaded: Resource = load(path)
	if loaded is AudioStream:
		return loaded as AudioStream
	return null


func start_music() -> void:
	if _music_started:
		return
	_music_started = true
	if _music_streams.is_empty():
		return
	_play_track(0, MUSIC_FADE_IN_S)


func _play_track(playlist_index: int, fade_in: float) -> void:
	if _music_streams.is_empty():
		return
	var count := _music_streams.size()
	var next_playlist := posmod(playlist_index, count)
	var stream: AudioStream = _music_streams[next_playlist]
	var track: Dictionary = AudioCatalog.MUSIC_TRACKS[next_playlist]
	if stream == null:
		# Skip a missing stream instead of failing the game shell.
		_track_index = next_playlist
		return
	var old_player := _music_players[_active_music_index]
	var next_index := 1 - _active_music_index
	var next_player := _music_players[next_index]
	_track_index = next_playlist
	next_player.stream = stream
	next_player.volume_db = -40.0 if fade_in > 0.0 else float(track.get("volume_db", 0.0))
	next_player.play()
	if fade_in > 0.0:
		var tween := create_tween()
		tween.tween_property(next_player, "volume_db", float(track.get("volume_db", 0.0)), fade_in)
	if old_player.playing:
		if fade_in > 0.0:
			var out_tween := create_tween()
			out_tween.tween_property(old_player, "volume_db", -40.0, fade_in)
			out_tween.tween_callback(old_player.stop)
		else:
			old_player.stop()
	_active_music_index = next_index


func _process(_delta: float) -> void:
	if not _music_started or not Settings.sound_enabled or _music_players.is_empty():
		return
	var active_player := _music_players[_active_music_index]
	if not active_player.playing or active_player.stream_paused or active_player.stream == null:
		return
	var length := active_player.stream.get_length()
	if length <= 0.0:
		return
	var remaining := length - active_player.get_playback_position()
	if remaining <= MUSIC_CROSSFADE_S and remaining > 0.02:
		_play_track(_track_index + 1, MUSIC_CROSSFADE_S)


func _on_music_finished(player: AudioStreamPlayer) -> void:
	if not _music_started or player != _music_players[_active_music_index]:
		return
	if _music_streams.is_empty():
		return
	_play_track(_track_index + 1, MUSIC_CROSSFADE_S)


func _apply_sound_enabled(enabled: bool) -> void:
	for bus_name in [AudioCatalog.MUSIC_BUS, AudioCatalog.SFX_BUS, AudioCatalog.VOICE_BUS]:
		var index := AudioServer.get_bus_index(str(bus_name))
		if index != -1:
			AudioServer.set_bus_mute(index, not enabled)
	for player in _music_players:
		player.stream_paused = not enabled
	if not enabled:
		for sfx in _sfx_players:
			sfx.stop()


func set_sound_enabled(enabled: bool) -> void:
	_apply_sound_enabled(enabled)


func play(cue: String) -> void:
	last_cue = cue
	if not Settings.sound_enabled:
		return
	if not AudioCatalog.CUES.has(cue):
		return
	var stream: AudioStream = _sfx_streams.get(cue)
	if stream == null:
		return
	var spec: Dictionary = AudioCatalog.CUES[cue]
	var player := _sfx_players[_next_sfx_player % _sfx_players.size()]
	_next_sfx_player = (_next_sfx_player + 1) % _sfx_players.size()
	player.stream = stream
	player.volume_db = float(spec.get("volume_db", 0.0))
	player.play()
	_cue_play_count += 1
	if not _played_cues.has(cue):
		_played_cues.append(cue)


func voice(key: String) -> void:
	# Voice prompts remain deferred; music and SFX are handled here.
	if key == "":
		return


func debug_snapshot() -> Dictionary:
	var current_track := ""
	if _track_index >= 0 and _track_index < AudioCatalog.MUSIC_TRACKS.size():
		current_track = str(AudioCatalog.MUSIC_TRACKS[_track_index].get("id", ""))
	var music_bus := AudioServer.get_bus_index(AudioCatalog.MUSIC_BUS)
	var sfx_bus := AudioServer.get_bus_index(AudioCatalog.SFX_BUS)
	var active_player: AudioStreamPlayer = _music_players[_active_music_index] if not _music_players.is_empty() else null
	return {
		"sound_enabled": Settings.sound_enabled,
		"music_tracks": _music_streams.size(),
		"sfx_cues": AudioCatalog.CUES.size(),
		"music_track": current_track,
		"music_playing": active_player != null and active_player.playing and not active_player.stream_paused,
		"music_muted": music_bus != -1 and AudioServer.is_bus_mute(music_bus),
		"sfx_muted": sfx_bus != -1 and AudioServer.is_bus_mute(sfx_bus),
		"last_cue": last_cue,
		"cue_play_count": _cue_play_count,
		"played_cues": _played_cues.duplicate(),
	}
