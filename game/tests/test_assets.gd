extends RefCounted
## Guards repository-owned generated hardware assets and their source generator.

const Data := preload("res://core/data.gd")

const REQUIRED := [
	"res://assets/hardware/lever_2_open.svg",
	"res://assets/hardware/lever_2_closed.svg",
	"res://assets/hardware/lever_5_open.svg",
	"res://assets/hardware/lever_5_closed.svg",
]
const BANNED := ["wago", "mc4", "solaredge", "enphase", "sma", "fronius", "tesla"]


func test_lever_sprites_exist_and_are_original() -> String:
	if not FileAccess.file_exists("res://../tools/art/generate_hardware_assets.py"):
		# Project-relative check below is the real one when present.
		var generator := ProjectSettings.globalize_path("res://").path_join("../tools/art/generate_hardware_assets.py").simplify_path()
		if not FileAccess.file_exists(generator):
			return "hardware asset generator is missing"
	for path in REQUIRED:
		if not FileAccess.file_exists(str(path)):
			return "missing hardware sprite %s" % str(path)
		var content := FileAccess.get_file_as_string(str(path))
		if content.length() < 400 or not content.contains("<svg"):
			return "hardware sprite %s is empty or not SVG" % str(path)
		var lower := content.to_lower()
		for banned in BANNED:
			if lower.contains(str(banned)):
				return "hardware sprite %s contains banned brand name %s" % [str(path), str(banned)]
	return ""


func test_comms_table_has_no_power_carrying_media() -> String:
	var data: RefCounted = Data.new()
	if not data.is_valid():
		return "data failed to load"
	for id in ["ethernet", "rs485", "can"]:
		var spec: Dictionary = data.media_spec(str(id))
		if spec.is_empty():
			return "missing media %s" % str(id)
		if bool(spec.get("carries_power", true)):
			return "media %s must declare carries_power false" % str(id)
		if str(spec.get("definition", "")).strip_edges() == "" or str(spec.get("why", "")).strip_edges() == "":
			return "media %s needs a glossary definition and why" % str(id)
	return ""
