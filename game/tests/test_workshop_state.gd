extends RefCounted
## Unit tests for level content and the workshop state machine.
## Every level must be solvable through the same public actions the UI uses.

const Levels := preload("res://core/levels.gd")
const WorkshopState := preload("res://core/workshop_state.gd")
const Electrical := preload("res://core/electrical.gd")


func _solve(level: Dictionary) -> Dictionary:
	var state: RefCounted = WorkshopState.new(level)
	var guard := 0
	while not state.completed and guard < 200:
		guard += 1
		var step: Dictionary = state.current_step()
		if step.is_empty():
			return {"ok": false, "message": "no current step, yet level is not complete"}
		var result: Dictionary
		match str(step.get("action", "")):
			"route":
				result = state.route_to(str(step.get("target", "")))
			"connect":
				result = state.interact(str(step.get("connector", "")))
			"connect_group":
				var group: Array = step.get("connectors", [])
				result = state.interact(str(group[0])) if not group.is_empty() else {"ok": false, "message": "empty connector group"}
			"switch":
				result = state.interact(str(step.get("switch", "")))
			"breaker":
				result = {"ok": false, "message": "no breaker option accepted"}
				for option in step.get("options", []):
					var attempt: Dictionary = state.choose_breaker(float(option))
					if attempt["ok"]:
						result = attempt
						break
			_:
				result = {"ok": false, "message": "unknown action %s" % str(step.get("action", ""))}
		if not result.get("ok", false):
			return {
				"ok": false,
				"message": str(result.get("message", "")),
				"instruction": str(step.get("instruction", "")),
				"step_index": state.step_index,
			}
	return {"ok": state.completed, "state": state, "message": ""}


func test_all_levels_solve() -> String:
	for level in Levels.all_levels():
		var lv: Dictionary = level
		var result := _solve(lv)
		if not result["ok"]:
			return "level %s failed at step %d (%s): %s" % [str(lv["id"]), int(result.get("step_index", -1)), str(result.get("instruction", "")), str(result.get("message", ""))]
		var state: RefCounted = result["state"]
		if state.power_w <= 0.0:
			return "level %s has no power output after solving" % str(lv["id"])
		if state.snow_zones.is_empty():
			return "level %s has no snow zones" % str(lv["id"])
	return ""


func test_all_levels_thaw_snow_in_reasonable_time() -> String:
	for level in Levels.all_levels():
		var lv: Dictionary = level
		var result := _solve(lv)
		if not result["ok"]:
			return "level %s failed to solve: %s" % [str(lv["id"]), str(result["message"])]
		var state: RefCounted = result["state"]
		var seconds := 0.0
		while not state.all_thawed() and seconds < 90.0:
			state.tick(0.5)
			seconds += 0.5
		if not state.all_thawed():
			return "level %s did not thaw within 90 s (remaining %.2f)" % [str(lv["id"]), state.snow_fraction()]
	return ""


func test_all_levels_have_unique_ids_and_targets() -> String:
	var seen: Dictionary = {}
	for level in Levels.all_levels():
		var lv: Dictionary = level
		var id := str(lv.get("id", ""))
		if id == "" or seen.has(id):
			return "duplicate or empty level id: %s" % id
		seen[id] = true
		var node_ids: Dictionary = {}
		for node in lv.get("nodes", []):
			node_ids[str((node as Dictionary).get("id", ""))] = true
		var cable_ids: Dictionary = {}
		for cable in lv.get("cables", []):
			var cable_dict: Dictionary = cable
			cable_ids[str(cable_dict.get("id", ""))] = true
			for node_key in ["from", "to"]:
				if not node_ids.has(str(cable_dict.get(node_key, ""))):
					return "%s cable %s references missing node %s" % [id, str(cable_dict.get("id", "")), str(cable_dict.get(node_key, ""))]
			for conductor in cable_dict.get("conductors", []):
				var conn_id := str((conductor as Dictionary).get("connector", ""))
				if conn_id != "" and not node_ids.has(conn_id):
					return "%s cable %s references missing connector %s" % [id, str(cable_dict.get("id", "")), conn_id]
		var steps: Array = lv.get("steps", [])
		if steps.is_empty():
			return "%s has no steps" % id
		for step in steps:
			var s: Dictionary = step
			var action := str(s.get("action", ""))
			if action == "route":
				if not node_ids.has(str(s.get("source", ""))) or not node_ids.has(str(s.get("target", ""))):
					return "%s route step references missing node" % id
				if not cable_ids.has(str(s.get("cable", ""))):
					return "%s route step references missing cable" % id
			elif action == "connect":
				if not node_ids.has(str(s.get("connector", ""))):
					return "%s connect step references missing connector" % id
			elif action == "connect_group":
				for conn_id in s.get("connectors", []):
					if not node_ids.has(str(conn_id)):
						return "%s connect_group references missing connector %s" % [id, str(conn_id)]
			elif action == "switch" or action == "breaker":
				var switch_id := str(s.get("switch", s.get("breaker", "")))
				if not node_ids.has(switch_id):
					return "%s %s step references missing switch %s" % [id, action, switch_id]
			else:
				return "%s has unknown action %s" % [id, action]
			if str(s.get("instruction", "")).strip_edges() == "":
				return "%s has a step without an instruction" % id
	return ""


func test_level_text_avoids_product_trademarks() -> String:
	var text := JSON.stringify(Levels.all_levels()).to_lower()
	for banned in ["wago", "mc4", "solaredge", "enphase"]:
		if text.contains(String(banned)):
			return "level text contains banned trademark %s" % banned
	return ""


func test_first_light_is_three_quick_steps() -> String:
	var level := Levels.by_id("first_light")
	var state: RefCounted = WorkshopState.new(level)
	if state.step_count() != 3:
		return "first_light should be 3 steps, got %d" % state.step_count()
	if float(level.get("power_w", 0.0)) <= 0.0:
		return "first_light must output power"
	return ""


func test_wrong_route_destination_is_rejected() -> String:
	var state: RefCounted = WorkshopState.new(Levels.by_id("first_light"))
	var result: Dictionary = state.route_to("conn_pos")
	if result["ok"]:
		return "routing to a connector instead of the wall junction should fail"
	if str(result["message"]).strip_edges() == "":
		return "rejection needs a plain-language message"
	if state.step_index != 0:
		return "a failed route must not advance the step"
	return ""


func test_connect_before_routing_does_not_advance() -> String:
	var state: RefCounted = WorkshopState.new(Levels.by_id("first_light"))
	var result: Dictionary = state.interact("conn_pos")
	if result["ok"]:
		return "connecting before routing should fail"
	if state.step_index != 0 or state.completed:
		return "failed connect must not advance"
	return ""


func test_connector_seats_prewired_and_arriving_conductors() -> String:
	var state: RefCounted = WorkshopState.new(Levels.by_id("first_light"))
	state.route_to("wall")
	var result: Dictionary = state.interact("conn_pos")
	if not result["ok"]:
		return "conn_pos connect failed: %s" % result["message"]
	var conn: Variant = state.connectors["conn_pos"]
	if conn == null:
		return "no connector state"
	if conn.seated_count() != 2:
		return "PV+ splice should hold prewired lamp lead + panel lead (2), got %d" % conn.seated_count()
	if not conn.is_closed:
		return "lever should be closed after connecting"
	if state.step_index != 2:
		return "connect should advance one step"
	return ""


func test_every_connector_closes_with_only_one_role() -> String:
	for level in Levels.all_levels():
		var lv: Dictionary = level
		var result := _solve(lv)
		if not result["ok"]:
			return "level %s failed to solve" % str(lv["id"])
		var state: RefCounted = result["state"]
		for conn_id in state.connectors:
			var conn: Variant = state.connectors[conn_id]
			if conn.seated_count() == 0:
				continue
			if not conn.is_closed:
				return "%s: connector %s has conductors but is open after win" % [str(lv["id"]), str(conn_id)]
			var role := ""
			for conductor in conn.conductors():
				if role == "":
					role = (conductor as Electrical.Conductor).role
				elif (conductor as Electrical.Conductor).role != role:
					return "%s: connector %s mixes roles %s and %s" % [str(lv["id"]), str(conn_id), role, (conductor as Electrical.Conductor).role]
	return ""


func test_breaker_choice_explains_wrong_sizes() -> String:
	var state: RefCounted = WorkshopState.new(Levels.by_id("deep_heater"))
	var small: Dictionary = state.choose_breaker(15.0)
	if small["ok"] or small["code"] != "breaker_undersized":
		return "15 A breaker must be rejected as undersized: %s" % str(small)
	if state.step_index != 0:
		return "failed breaker choice must not advance"
	var big: Dictionary = state.choose_breaker(30.0)
	if big["ok"] or big["code"] != "breaker_oversized":
		return "30 A breaker must be rejected as oversized for 25 A wire: %s" % str(big)
	var right: Dictionary = state.choose_breaker(20.0)
	if not right["ok"]:
		return "20 A breaker should be accepted: %s" % right["message"]
	if state.step_index != 1:
		return "successful breaker choice should advance"
	return ""


func test_deep_microgrid_islanding_protection() -> String:
	var state: RefCounted = WorkshopState.new(Levels.by_id("deep_microgrid"))
	if bool(state.switches.get("pcc", false)) != true:
		return "deep_microgrid should start with the PCC closed"
	var fault: Dictionary = state.throw_switch("pcc", true)
	if fault["ok"] or fault["code"] != "islanding":
		return "keeping the PCC closed during a grid outage must be an islanding fault: %s" % str(fault)
	var result := _solve(Levels.by_id("deep_microgrid"))
	if not result["ok"]:
		return "deep_microgrid failed to solve: %s" % str(result["message"])
	var solved: RefCounted = result["state"]
	if bool(solved.switches.get("pcc", true)):
		return "PCC must be open at the end of the islanding lesson"
	if not bool(solved.switches.get("transfer", false)):
		return "transfer switch must be closed at the end of the islanding lesson"
	return ""


func test_power_is_zero_before_completion() -> String:
	var state: RefCounted = WorkshopState.new(Levels.by_id("first_light"))
	if state.tick(5.0) != 0.0:
		return "no snow should melt before the circuit is complete"
	if state.snow_fraction() != 1.0:
		return "snow cover should stay full before power flows"
	return ""


func test_levels_count_and_split() -> String:
	if Levels.all_levels().size() != 7:
		return "expected 7 levels, got %d" % Levels.all_levels().size()
	if Levels.main_levels().size() != 3:
		return "expected 3 main levels"
	if Levels.deep_levels().size() != 4:
		return "expected 4 deep levels"
	if Levels.by_id("does_not_exist").size() != 0:
		return "unknown level id should return an empty dictionary"
	return ""


func test_level_metadata_matches_levels() -> String:
	for id in Levels.ids():
		var lv: Dictionary = Levels.by_id(str(id))
		var meta: Dictionary = Levels.meta(str(id))
		for key in ["id", "title", "phase_label", "difficulty", "subtitle"]:
			if str(lv.get(key, "")) != str(meta.get(key, "")):
				return "%s metadata %s mismatch: '%s' vs '%s'" % [str(id), key, str(meta.get(key, "")), str(lv.get(key, ""))]
	if Levels.ids("main") != ["first_light", "house_backup", "microgrid"]:
		return "main ids changed without updating metadata"
	if Levels.ids("deep").size() != 4:
		return "expected 4 deep ids"
	return ""


func test_house_status_transitions() -> String:
	var deep := WorkshopState.new(Levels.by_id("deep_microgrid"))
	for hid in ["h1", "h2", "h3"]:
		if deep.house_status(hid) != "off":
			return "deep_microgrid %s should start off" % hid
	if deep.house_status("mg_bus") != "":
		return "non-house node should have empty status"
	var first: Dictionary = deep.interact("br_h1")
	if not first["ok"]:
		return "closing br_h1 failed: %s" % str(first.get("message", ""))
	if deep.house_status("h1") != "connected":
		return "h1 should be connected after br_h1 closes, got %s" % deep.house_status("h1")
	if deep.house_status("h2") != "off":
		return "h2 should still be off"
	var solved := _solve(Levels.by_id("deep_microgrid"))
	if not solved["ok"]:
		return "deep_microgrid did not solve"
	var deep_done: RefCounted = solved["state"]
	for hid in ["h1", "h2", "h3"]:
		if deep_done.house_status(hid) != "powered":
			return "deep_microgrid %s should be powered at completion" % hid
	var micro := WorkshopState.new(Levels.by_id("microgrid"))
	if micro.house_status("h1") != "off" or micro.house_status("h4") != "off":
		return "microgrid houses should start off"
	var micro_solved := _solve(Levels.by_id("microgrid"))
	var micro_done: RefCounted = micro_solved["state"]
	if not micro_solved["ok"]:
		return "microgrid did not solve"
	for hid in ["h1", "h2", "h3", "h4", "h9"]:
		if micro_done.house_status(hid) != "powered":
			return "microgrid %s should be powered at completion" % hid
	return ""


func test_actionable_nodes_follow_current_step() -> String:
	var state := WorkshopState.new(Levels.by_id("first_light"))
	if state.actionable_nodes() != ["panel", "wall"]:
		return "route step should activate source and target, got %s" % str(state.actionable_nodes())
	state.route_to("wall")
	if state.actionable_nodes() != ["conn_pos"]:
		return "connect step should activate only its connector, got %s" % str(state.actionable_nodes())
	var solved := _solve(Levels.by_id("first_light"))
	var done: RefCounted = solved["state"]
	if not done.actionable_nodes().is_empty():
		return "completed level should have no actionable nodes"
	return ""


func _si_leaks(value: Variant) -> String:
	if value is String:
		var text := str(value)
		for needle in ["1000 W", "1200 W", "1500 W", "3600 W", "9000 W"]:
			if text.contains(needle):
				return needle
		return ""
	if value is Array:
		for item in (value as Array):
			var found := _si_leaks(item)
			if found != "":
				return found
	elif value is Dictionary:
		for key in (value as Dictionary):
			var found := _si_leaks((value as Dictionary)[key])
			if found != "":
				return found
	return ""


func test_player_copy_uses_si_prefixes() -> String:
	for level in Levels.all_levels():
		var lv: Dictionary = level
		var leak := _si_leaks(lv)
		if leak != "":
			return "level %s copy still contains raw '%s'" % [str(lv.get("id", "")), leak]
	return ""


func test_house_nodes_are_large_and_inside_board() -> String:
	for level in Levels.all_levels():
		var lv: Dictionary = level
		var board_w := 720.0
		var board_h := 760.0
		var board: Array = lv.get("board_size", [])
		if board.size() >= 2:
			board_w = float(board[0])
			board_h = float(board[1])
		for raw_node in lv.get("nodes", []):
			var n: Dictionary = raw_node
			var rect: Array = n.get("rect", [])
			if rect.size() < 4:
				continue
			var x := float(rect[0])
			var y := float(rect[1])
			var w := float(rect[2])
			var h := float(rect[3])
			if x < 0.0 or y < 0.0 or x + w > board_w + 0.01 or y + h > board_h + 0.01:
				return "%s node %s is outside the board" % [str(lv.get("id", "")), str(n.get("id", ""))]
			if str(n.get("subtype", "")) == "house" and (w < 96.0 or h < 92.0):
				return "%s house %s is too small for a readable lit state (%s x %s)" % [str(lv.get("id", "")), str(n.get("id", "")), str(w), str(h)]
	return ""
