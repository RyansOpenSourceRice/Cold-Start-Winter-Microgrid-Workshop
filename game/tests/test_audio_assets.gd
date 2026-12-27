extends RefCounted
## Guards the original music/SFX catalog, files, cue coverage and manifest.

const AudioCatalog := preload("res://core/audio_catalog.gd")
const MAX_MUSIC_BYTES := 1024 * 1024
const TARGET_SFX_BYTES := 150 * 1024


func test_music_catalog_has_three_playlist_tracks() -> String:
	if AudioCatalog.MUSIC_TRACKS.size() != 3:
		return "expected 3 music tracks, got %d" % AudioCatalog.MUSIC_TRACKS.size()
	if AudioCatalog.PLAYLIST.size() != 3:
		return "playlist should contain 3 tracks"
	var seen: Array[String] = []
	for track in AudioCatalog.MUSIC_TRACKS:
		var id := str(track.get("id", ""))
		if id == "" or str(track.get("title", "")) == "" or not str(track.get("path", "")).ends_with(".ogg"):
			return "incomplete music track entry: %s" % str(track)
		seen.append(id)
	for id in AudioCatalog.PLAYLIST:
		if not seen.has(str(id)):
			return "playlist references unknown track %s" % str(id)
	return ""


func test_sfx_catalog_covers_all_game_cues() -> String:
	var required := ["ui_open", "ui_toggle", "ui_start", "ui_pick", "ui_ok", "ui_error", "ui_complete"]
	if AudioCatalog.CUES.size() != required.size():
		return "expected 7 SFX cues, got %d" % AudioCatalog.CUES.size()
	for cue in required:
		if not AudioCatalog.CUES.has(cue):
			return "missing SFX cue %s" % cue
	var regex := RegEx.new()
	regex.compile("Sfx\\.play\\(\"([^\"]+)\"\\)")
	for path in ["res://scripts/Main.gd", "res://scripts/workshop.gd"]:
		var source := FileAccess.get_file_as_string(path)
		if source.strip_edges() == "":
			return "could not read %s" % path
		for match_result in regex.search_all(source):
			var cue_name := match_result.get_string(1)
			if not AudioCatalog.CUES.has(cue_name):
				return "%s calls unmapped cue %s" % [path, cue_name]
	return ""


func test_audio_assets_exist_and_are_sized() -> String:
	for track in AudioCatalog.MUSIC_TRACKS:
		var path := str(track.get("path", ""))
		if not FileAccess.file_exists(path):
			return "missing music asset %s" % path
		var size := FileAccess.get_file_as_bytes(path).size()
		if size <= 0 or size > MAX_MUSIC_BYTES:
			return "music asset %s has bad size %d" % [path, size]
		var header := FileAccess.get_file_as_bytes(path).slice(0, 4)
		if header.get_string_from_ascii() != "OggS":
			return "music asset %s is not OGG" % path
	for cue_name in AudioCatalog.CUES:
		var spec: Dictionary = AudioCatalog.CUES[cue_name]
		var path := str(spec.get("path", ""))
		if not FileAccess.file_exists(path):
			return "missing SFX asset %s" % path
		var bytes := FileAccess.get_file_as_bytes(path)
		if bytes.size() <= 0 or bytes.size() > TARGET_SFX_BYTES:
			return "SFX asset %s has bad size %d" % [path, bytes.size()]
		if bytes.slice(0, 4).get_string_from_ascii() != "RIFF" or bytes.slice(8, 12).get_string_from_ascii() != "WAVE":
			return "SFX asset %s is not WAV" % path
	return ""


func test_audio_assets_load_in_godot() -> String:
	for track in AudioCatalog.MUSIC_TRACKS:
		var loaded: Resource = load(str(track.get("path", "")))
		if not loaded is AudioStreamOggVorbis:
			return "music %s did not load as AudioStreamOggVorbis" % str(track.get("id", ""))
		var stream := loaded as AudioStreamOggVorbis
		if stream.get_length() < 60.0:
			return "music %s is too short: %.1fs" % [str(track.get("id", "")), stream.get_length()]
	for cue_name in AudioCatalog.CUES:
		var spec: Dictionary = AudioCatalog.CUES[cue_name]
		var loaded: Resource = load(str(spec.get("path", "")))
		if not loaded is AudioStreamWAV:
			return "SFX %s did not load as AudioStreamWAV" % cue_name
		var stream := loaded as AudioStreamWAV
		if stream.get_length() <= 0.0 or stream.get_length() > 2.0:
			return "SFX %s has unexpected length %.2fs" % [cue_name, stream.get_length()]
	return ""


func test_audio_manifest_and_prompts_have_no_secrets() -> String:
	var manifest_path := ProjectSettings.globalize_path("res://").path_join("../tools/audio/audio_manifest.json").simplify_path()
	var prompts_path := ProjectSettings.globalize_path("res://").path_join("../tools/audio/prompts.json").simplify_path()
	if not FileAccess.file_exists(manifest_path):
		return "missing tools/audio/audio_manifest.json"
	if not FileAccess.file_exists(prompts_path):
		return "missing tools/audio/prompts.json"
	var manifest_text := FileAccess.get_file_as_string(manifest_path)
	var prompts_text := FileAccess.get_file_as_string(prompts_path)
	var secret_regex := RegEx.new()
	secret_regex.compile("rw_[A-Za-z0-9]{12,}|r8_[A-Za-z0-9]{12,}|Bearer [A-Za-z0-9._-]+|Authorization")
	if secret_regex.search(manifest_text) != null or secret_regex.search(prompts_text) != null:
		return "audio metadata contains a secret-like token"
	var manifest: Variant = JSON.parse_string(manifest_text)
	if not manifest is Dictionary:
		return "could not parse audio manifest"
	if (manifest as Dictionary).get("music", []).size() != 3 or (manifest as Dictionary).get("sfx", []).size() != 7:
		return "audio manifest should list 3 music tracks and 7 SFX"
	var prompts: Variant = JSON.parse_string(prompts_text)
	if not prompts is Dictionary:
		return "could not parse audio prompts"
	for track in (prompts as Dictionary).get("music", []):
		var prompt := str((track as Dictionary).get("prompt", "")).to_lower()
		if not prompt.contains("instrumental") or not prompt.contains("no lyrics") or not prompt.contains("no religious references"):
			return "music prompt %s misses instrumental/no-lyrics/no-religious constraints" % str((track as Dictionary).get("id", ""))
	for item in (prompts as Dictionary).get("sfx", []):
		var prompt := str((item as Dictionary).get("prompt", "")).to_lower()
		if not prompt.contains("no voice") or not prompt.contains("sound effect"):
			return "sfx prompt %s misses sound-effect/no-voice constraints" % str((item as Dictionary).get("id", ""))
	for entry in (manifest as Dictionary).get("music", []):
		var e: Dictionary = entry
		var asset_path := ProjectSettings.globalize_path("res://").path_join("..").path_join(str(e.get("file", ""))).simplify_path()
		if not FileAccess.file_exists(asset_path):
			return "manifest music file missing: %s" % str(e.get("file", ""))
		if FileAccess.get_file_as_bytes(asset_path).size() != int(e.get("bytes", -1)):
			return "manifest bytes mismatch for %s" % str(e.get("id", ""))
	for entry in (manifest as Dictionary).get("sfx", []):
		var e: Dictionary = entry
		var asset_path := ProjectSettings.globalize_path("res://").path_join("..").path_join(str(e.get("file", ""))).simplify_path()
		if not FileAccess.file_exists(asset_path):
			return "manifest SFX file missing: %s" % str(e.get("file", ""))
		if FileAccess.get_file_as_bytes(asset_path).size() != int(e.get("bytes", -1)):
			return "manifest bytes mismatch for %s" % str(e.get("id", ""))
	return ""
