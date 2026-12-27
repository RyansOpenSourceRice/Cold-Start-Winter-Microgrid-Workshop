extends RefCounted
## Unit tests for identity, title rules and glossary completeness.

const GameInfo := preload("res://core/game_info.gd")


func test_title_is_present() -> String:
	if GameInfo.TITLE != "Cold Start: Winter Microgrid Workshop":
		return "unexpected title: %s" % GameInfo.TITLE
	return ""


func test_version_is_semantic() -> String:
	var parts := GameInfo.VERSION.split(".")
	if parts.size() != 3:
		return "version is not semantic: %s" % GameInfo.VERSION
	for part in parts:
		if not part.is_valid_int() or int(part) < 0:
			return "version part is not a number: %s" % part
	return ""


func test_versions_match_across_project_metadata() -> String:
	var project_version := str(ProjectSettings.get_setting("application/config/version", ""))
	if project_version != GameInfo.VERSION:
		return "project.godot version %s does not match GameInfo.VERSION %s" % [project_version, GameInfo.VERSION]
	for path in ["res://core/data/electrical.json", "res://core/data/comms.json"]:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(str(path)))
		if not parsed is Dictionary:
			return "could not parse %s" % str(path)
		var table_version := str((parsed as Dictionary).get("version", ""))
		if table_version != GameInfo.VERSION:
			return "%s version %s does not match GameInfo.VERSION %s" % [str(path), table_version, GameInfo.VERSION]
	var citation_path := ProjectSettings.globalize_path("res://").path_join("../CITATION.cff").simplify_path()
	if FileAccess.file_exists(citation_path):
		var citation := FileAccess.get_file_as_string(citation_path)
		if not citation.contains("version: %s" % GameInfo.VERSION):
			return "CITATION.cff version does not match GameInfo.VERSION %s" % GameInfo.VERSION
	return ""


func test_about_legal_copy_is_accurate() -> String:
	var main_source := FileAccess.get_file_as_string("res://scripts/Main.gd")
	if main_source.strip_edges() == "":
		return "could not read Main.gd"
	if not main_source.contains("Version %s."):
		return "About & Legal should render GameInfo.VERSION"
	if not main_source.contains("no pre-made assets are used"):
		return "About & Legal should state that no pre-made assets are used"
	if not main_source.contains("music and sound effects"):
		return "About & Legal should disclose AI-generated music and sound effects"
	if main_source.contains("pre-made assets and AI use"):
		return "About & Legal still implies pre-made assets were used"
	if main_source.contains("are disclosed on the itch.io page") and main_source.contains("pre-made assets are disclosed"):
		return "About & Legal still says pre-made assets are disclosed"
	return ""


func test_title_avoids_product_trademarks() -> String:
	for banned in GameInfo.BANNED_TRADEMARKS:
		if GameInfo.TITLE.to_lower().contains(String(banned).to_lower()):
			return "title contains trademark %s" % banned
		if GameInfo.TAGLINE.to_lower().contains(String(banned).to_lower()):
			return "tagline contains trademark %s" % banned
	return ""


func test_glossary_has_entries() -> String:
	var glossary: Node = load("res://autoload/Glossary.gd").new()
	var n: int = glossary.count()
	glossary.free()
	if n < 20:
		return "glossary has too few entries: %d" % n
	return ""


func test_glossary_entries_are_complete() -> String:
	var glossary: Node = load("res://autoload/Glossary.gd").new()
	for entry in glossary.all_entries():
		for field in ["term", "definition", "why"]:
			if not entry.has(field) or String(entry[field]).strip_edges() == "":
				glossary.free()
				return "entry missing field %s" % field
	glossary.free()
	return ""


func test_glossary_lookup_is_case_insensitive() -> String:
	var glossary: Node = load("res://autoload/Glossary.gd").new()
	var ok: bool = glossary.has_term("lever connector") and not glossary.get_entry("LEVER CONNECTOR").is_empty()
	glossary.free()
	if not ok:
		return "case-insensitive lookup failed"
	return ""
