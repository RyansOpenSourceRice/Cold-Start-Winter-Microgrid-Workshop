extends RefCounted
## Unit tests for the data/control layer added to the microgrid lessons.

const Data := preload("res://core/data.gd")
const DataLayer := preload("res://core/data_layer.gd")
const Levels := preload("res://core/levels.gd")
const WorkshopState := preload("res://core/workshop_state.gd")


func _advance_until_data_step(state: RefCounted) -> Dictionary:
	var guard := 0
	while not state.completed and guard < 80:
		guard += 1
		var step: Dictionary = state.current_step()
		var action := str(step.get("action", ""))
		if action == "route" and DataLayer.is_data_cable(state.find_cable(str(step.get("cable", "")))):
			return {"ok": true, "state": state}
		var result: Dictionary
		match action:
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
				result = {"ok": false, "message": "unknown action %s" % action}
		if not result.get("ok", false):
			return {"ok": false, "message": str(result.get("message", "")), "step_index": state.step_index}
	return {"ok": false, "message": "no data step reached"}


func _solve(level: Dictionary) -> Dictionary:
	var state: RefCounted = WorkshopState.new(level)
	var guard := 0
	while not state.completed and guard < 200:
		guard += 1
		var step: Dictionary = state.current_step()
		if step.is_empty():
			return {"ok": false, "message": "no current step"}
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
			return {"ok": false, "message": str(result.get("message", "")), "step_index": state.step_index}
	return {"ok": state.completed, "state": state, "message": ""}


func test_comms_media_table_has_three_low_voltage_media() -> String:
	var data: RefCounted = Data.new()
	if not data.is_valid():
		return "data failed to load: %s" % str(data.load_error)
	for id in ["ethernet", "rs485", "can"]:
		var spec: Dictionary = data.media_spec(id)
		if spec.is_empty():
			return "missing comms media %s" % id
		if bool(spec.get("carries_power", true)):
			return "comms media %s must not carry power" % id
		if str(spec.get("tag", "")) == "":
			return "comms media %s missing tag" % id
	return ""


func test_data_link_validation_rejects_power_and_wrong_media() -> String:
	var level := Levels.by_id("microgrid")
	var state: RefCounted = WorkshopState.new(level)
	var nodes: Dictionary = state.nodes
	var eth := {"id": "test_eth", "data_media": "ethernet"}
	var good := DataLayer.validate_link(eth, "controller", "inverter", state.routed, level.get("cables", []), nodes)
	if not good["ok"]:
		return "controller->inverter Ethernet should validate: %s" % str(good.get("message", ""))
	var on_lever := DataLayer.validate_link(eth, "controller", "conn_mg_l", state.routed, level.get("cables", []), nodes)
	if on_lever["ok"] or str(on_lever.get("code", "")) != "data_not_power":
		return "Ethernet on a lever connector must be rejected as data_not_power: %s" % str(on_lever)
	if str(on_lever.get("message", "")).strip_edges() == "":
		return "data/power rejection needs a plain-language message"
	var wrong_media := DataLayer.validate_link(eth, "controller", "pcc", state.routed, level.get("cables", []), nodes)
	if wrong_media["ok"] or str(wrong_media.get("code", "")) != "wrong_data_media":
		return "Ethernet into the RS-485 PCC port must be rejected as wrong_data_media: %s" % str(wrong_media)
	var no_port := DataLayer.validate_link(eth, "controller", "h2", state.routed, level.get("cables", []), nodes)
	if no_port["ok"] or str(no_port.get("code", "")) != "data_not_power":
		return "Ethernet into a power-only node must be rejected as data_not_power: %s" % str(no_port)
	var full := DataLayer.validate_link(eth, "controller", "inverter", {"data_ctrl_inv": true}, level.get("cables", []), nodes)
	if full["ok"] or str(full.get("code", "")) != "data_port_full":
		return "a used Ethernet port must be rejected as data_port_full: %s" % str(full)
	var can_cable := {"id": "test_can", "data_media": "can"}
	var can_ok := DataLayer.validate_link(can_cable, "inverter", "battery", state.routed, level.get("cables", []), nodes)
	if not can_ok["ok"]:
		return "inverter->battery CAN should validate: %s" % str(can_ok.get("message", ""))
	return ""


func test_data_steps_reject_wrong_target_and_advance_once() -> String:
	for level_id in ["microgrid", "deep_microgrid"]:
		var level := Levels.by_id(str(level_id))
		var state: RefCounted = WorkshopState.new(level)
		var reached := _advance_until_data_step(state)
		if not reached["ok"]:
			return "%s did not reach a data step: %s" % [str(level_id), str(reached.get("message", ""))]
		var before: int = state.step_index
		var wrong: Dictionary = state.route_to("conn_mg_l" if state.node("conn_mg_l").size() > 0 else "conn_tie_l")
		if wrong["ok"]:
			return "%s accepted a data cable on a lever connector" % str(level_id)
		if state.step_index != before:
			return "%s advanced after a rejected data route" % str(level_id)
		if str(state.last_error.get("message", "")).strip_edges() == "":
			return "%s rejected data route without a message" % str(level_id)
		var target := str(state.current_step().get("target", ""))
		var ok: Dictionary = state.route_to(target)
		if not ok["ok"]:
			return "%s correct data route failed: %s" % [str(level_id), str(ok.get("message", ""))]
		if state.step_index != before + 1:
			return "%s data route did not advance exactly one step" % str(level_id)
		if state.power_w != 0.0:
			return "%s data route supplied power before completion" % str(level_id)
	return ""


func test_microgrid_levels_require_full_data_layer() -> String:
	for level_id in ["microgrid", "deep_microgrid"]:
		var level := Levels.by_id(str(level_id))
		var data_cables := 0
		for raw in level.get("cables", []):
			var cable: Dictionary = raw
			if DataLayer.is_data_cable(cable):
				data_cables += 1
				if not (cable.get("conductors", []) as Array).is_empty():
					return "%s data cable %s must not carry power conductors" % [str(level_id), str(cable.get("id", ""))]
		if data_cables != 4:
			return "%s should define 4 data cables, got %d" % [str(level_id), data_cables]
		var result := _solve(level)
		if not result["ok"]:
			return "%s failed to solve: %s" % [str(level_id), str(result.get("message", ""))]
		var state: RefCounted = result["state"]
		var links: Array = state.data_links()
		if links.size() != 4 or not state.data_links_complete():
			return "%s should finish with 4 active data links, got %d" % [str(level_id), links.size()]
		var media: Dictionary = {}
		for raw_link in links:
			media[str((raw_link as Dictionary).get("media", ""))] = true
		for needed in ["ethernet", "rs485", "can"]:
			if not media.has(needed):
				return "%s data layer missing media %s" % [str(level_id), needed]
		var telemetry: String = state.telemetry_text()
		if telemetry.strip_edges() == "" or not telemetry.contains("kW") or not telemetry.contains("A"):
			return "%s telemetry should report power and current limit: '%s'" % [str(level_id), telemetry]
		if telemetry.contains("1500 W"):
			return "%s telemetry uses raw watts" % str(level_id)
		if str(state.summary().get("telemetry_text", "")) != telemetry:
			return "%s summary missing telemetry" % str(level_id)
		for node_id in ["controller", "inverter", "battery", "data_monitor"]:
			if state.node(node_id).is_empty():
				return "%s missing data-layer node %s" % [str(level_id), node_id]
		if int(state.node("controller").get("data_ports", {}).get("ethernet", 0)) < 2:
			return "%s controller needs 2 Ethernet ports" % str(level_id)
	return ""


func test_data_layer_nodes_are_inside_board_and_ports_valid() -> String:
	for level_id in ["microgrid", "deep_microgrid"]:
		var level := Levels.by_id(str(level_id))
		var board: Array = level.get("board_size", [])
		if board.size() < 2:
			return "%s must declare board_size for the data band" % str(level_id)
		var height := float(board[1])
		for raw in level.get("nodes", []):
			var node: Dictionary = raw
			var rect: Array = node.get("rect", [])
			if rect.size() >= 4 and float(rect[1]) + float(rect[3]) > height + 0.01:
				return "%s node %s is outside the board" % [str(level_id), str(node.get("id", ""))]
			if node.has("data_ports"):
				for media_id in (node.get("data_ports", {}) as Dictionary):
					if DataLayer.media_spec(str(media_id)).is_empty():
						return "%s node %s has unknown data media %s" % [str(level_id), str(node.get("id", "")), str(media_id)]
					if int((node.get("data_ports", {}) as Dictionary)[media_id]) <= 0:
						return "%s node %s has non-positive data port count" % [str(level_id), str(node.get("id", ""))]
	return ""


func test_deep_house_copy_says_complete_not_deep_house() -> String:
	for level in Levels.all_levels():
		var lv: Dictionary = level
		var text := JSON.stringify(lv).to_lower()
		if text.contains("deep house"):
			return "level %s still contains 'Deep House'" % str(lv.get("id", ""))
	var meta_text := JSON.stringify(Levels.META).to_lower()
	if meta_text.contains("deep house"):
		return "level metadata still contains 'Deep House'"
	var deep_house := Levels.by_id("deep_house")
	if str(deep_house.get("title", "")) != "Complete House Backup":
		return "deep_house title should be Complete House Backup, got '%s'" % str(deep_house.get("title", ""))
	if not str(deep_house.get("done_text", "").to_lower()).contains("house backup complete"):
		return "deep_house done_text should say House backup complete"
	var heater := Levels.by_id("deep_heater")
	if str(heater.get("phase_label", "")) != "DEEP WIRING - ONE AC LOAD":
		return "deep_heater phase label changed"
	var first_step: Dictionary = (heater.get("steps", []) as Array)[0]
	if str(first_step.get("action", "")) != "breaker" or first_step.get("options", []) != [15, 20, 30]:
		return "deep_heater breaker step should still offer 15, 20 and 30 A"
	return ""
