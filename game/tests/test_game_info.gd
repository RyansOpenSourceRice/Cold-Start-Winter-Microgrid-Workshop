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
