extends RefCounted
## Loads the electrical data tables (res://core/data/electrical.json) and indexes them by id.
## All numbers the game shows come from this file plus docs/RESEARCH.md.

const DEFAULT_PATH := "res://core/data/electrical.json"
const COMMS_PATH := "res://core/data/comms.json"

var version: String = ""
var load_error: String = ""
var panels: Dictionary = {}
var wires: Dictionary = {}
var connectors: Dictionary = {}
var breakers: Dictionary = {}
var loads: Dictionary = {}
var media: Dictionary = {}


func _init(path: String = DEFAULT_PATH) -> void:
	_load_file(path)
	_load_comms()


func _load_file(path: String) -> void:
	if not FileAccess.file_exists(path):
		load_error = "missing data file: %s" % path
		return
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		load_error = "invalid JSON in %s" % path
		return
	var raw: Dictionary = parsed
	version = str(raw.get("version", ""))
	panels = _index(raw.get("panels", []))
	wires = _index(raw.get("wires", []))
	connectors = _index(raw.get("connectors", []))
	breakers = _index(raw.get("breakers", []))
	loads = _index(raw.get("loads", []))


func _load_comms() -> void:
	if not FileAccess.file_exists(COMMS_PATH):
		load_error = "missing data file: %s" % COMMS_PATH
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(COMMS_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		load_error = "invalid JSON in %s" % COMMS_PATH
		return
	media = _index((parsed as Dictionary).get("media", []))


func _index(items: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(items) != TYPE_ARRAY:
		return out
	for item in items:
		if typeof(item) == TYPE_DICTIONARY and (item as Dictionary).has("id"):
			out[str((item as Dictionary)["id"])] = item
	return out


func is_valid() -> bool:
	return load_error == ""


func panel(id: String) -> Dictionary:
	return panels.get(id, {})


func wire(id: String) -> Dictionary:
	return wires.get(id, {})


func connector(id: String) -> Dictionary:
	return connectors.get(id, {})


func breaker(id: String) -> Dictionary:
	return breakers.get(id, {})


func load(id: String) -> Dictionary:
	return loads.get(id, {})


func media_spec(id: String) -> Dictionary:
	return media.get(id, {})
