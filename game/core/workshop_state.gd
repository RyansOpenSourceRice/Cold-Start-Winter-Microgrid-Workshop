extends RefCounted
## Deterministic state machine for one wiring workshop level.
## Pure logic: no nodes, no rendering. The board view and headless tests drive it.

const DataLayer := preload("res://core/data_layer.gd")
const Electrical := preload("res://core/electrical.gd")
const Snow := preload("res://core/snow.gd")

var level: Dictionary
var nodes: Dictionary = {}
var connectors: Dictionary = {}
var cables: Dictionary = {}
var routed: Dictionary = {}
var connected: Dictionary = {}
var switches: Dictionary = {}
var breaker_choice: float = 0.0
var step_index: int = 0
var completed: bool = false
var snow_zones: Array = []
var elapsed_s: float = 0.0
var power_w: float = 0.0
var melt_total: float = 0.0
var last_error: Dictionary = {}


func _init(p_level: Dictionary) -> void:
	level = p_level
	for raw_node in level.get("nodes", []):
		var node_dict: Dictionary = raw_node
		var node_id := str(node_dict["id"])
		nodes[node_id] = node_dict
		var kind := str(node_dict.get("kind", ""))
		if kind == "connector":
			connectors[node_id] = Electrical.Connector.new(
				node_id,
				str(node_dict.get("label", "Lever connector")),
				int(node_dict.get("ports", 2)),
				float(node_dict.get("rating_a", 32.0)),
				float(node_dict.get("rating_v", 600.0))
			)
		if kind in ["switch", "breaker", "pcc"]:
			switches[node_id] = false
	for cable in level.get("cables", []):
		var cable_dict: Dictionary = cable
		routed[str(cable_dict["id"])] = false
	var initial_switches: Dictionary = level.get("initial_switches", {})
	for key in initial_switches:
		if switches.has(str(key)):
			switches[str(key)] = bool(initial_switches[key])
	for zone in level.get("snow_zones", []):
		var zone_dict: Dictionary = zone
		snow_zones.append({
			"id": str(zone_dict.get("id", "")),
			"cover": clampf(float(zone_dict.get("cover", 1.0)), 0.0, 1.0),
			"heat_joules": maxf(float(zone_dict.get("heat_joules", 6000.0)), 0.001),
		})
	switches["grid_present"] = bool(level.get("grid_present", true))


func step_count() -> int:
	return (level.get("steps", []) as Array).size()


func current_step() -> Dictionary:
	var steps: Array = level.get("steps", [])
	if step_index >= 0 and step_index < steps.size():
		return steps[step_index]
	return {}


func current_instruction() -> String:
	if completed:
		return str(level.get("done_text", "All wired. The circuit is complete."))
	return str(current_step().get("instruction", ""))


## Node ids that should carry the yellow attention highlight right now.
func highlighted_nodes() -> Array:
	if completed:
		return []
	var step := current_step()
	match str(step.get("action", "")):
		"route":
			return [str(step.get("source", "")), str(step.get("target", ""))]
		"connect":
			return [str(step.get("connector", ""))]
		"connect_group":
			return step.get("connectors", [])
		"switch":
			return [str(step.get("switch", ""))]
		"breaker":
			return [str(step.get("breaker", ""))]
	return []


## Nodes the player may interact with right now. Everything else is inert.
func actionable_nodes() -> Array:
	return highlighted_nodes()


## Visual power state of a house node: "off", "connected" or "powered".
func house_status(node_id: String) -> String:
	var n := node(node_id)
	if str(n.get("subtype", "")) != "house":
		return ""
	if completed:
		return "powered"
	var breaker_id := str(n.get("house_breaker", ""))
	if breaker_id != "" and bool(switches.get(breaker_id, false)):
		return "connected"
	return "off"


func node(node_id: String) -> Dictionary:
	return nodes.get(node_id, {})


func _ok(step_done: bool = true) -> Dictionary:
	last_error = {}
	if step_done:
		_advance()
	return {"ok": true, "code": "", "message": "", "term": ""}


func _fail(code: String, message: String, term: String = "") -> Dictionary:
	last_error = {"ok": false, "code": code, "message": message, "term": term}
	return last_error


func _advance() -> void:
	step_index += 1
	if step_index >= step_count():
		completed = true
		power_w = float(level.get("power_w", 0.0))


func conductor_from(cable: Dictionary, index: int) -> Electrical.Conductor:
	var conductors: Array = cable.get("conductors", [])
	if index < 0 or index >= conductors.size():
		return Electrical.Conductor.new()
	var c: Dictionary = conductors[index]
	return Electrical.Conductor.new(
		str(c.get("id", "%s_%d" % [str(cable.get("id", "c")), index])),
		str(c.get("role", "pv_pos")),
		int(c.get("gauge_awg", 10)),
		float(c.get("ampacity_a", 35.0)),
		float(c.get("current_a", 0.0)),
		bool(c.get("continuous", false))
	)


func solved() -> bool:
	return completed


## Player routed the current step's cable from its source to a destination node.
func route_to(destination_id: String) -> Dictionary:
	var step := current_step()
	if step.is_empty():
		return _fail("already_done", "All steps are complete.")
	if str(step.get("action", "")) != "route":
		return _fail("wrong_action", "The next move is not routing a cable. Follow the yellow highlight.")
	var cable: Dictionary = find_cable(str(step.get("cable", "")))
	var cable_id := str(step.get("cable", ""))
	if DataLayer.is_data_cable(cable):
		var source_id := str(step.get("source", ""))
		if destination_id != str(step.get("target", "")):
			var wrong := DataLayer.validate_link(cable, source_id, destination_id, routed, level.get("cables", []), nodes)
			if not wrong["ok"]:
				last_error = wrong
				return wrong
			return _fail("wrong_target", "That is not where this data cable goes. Follow the yellow highlight and read the instruction.", str(DataLayer.media_spec(str(cable.get("data_media", ""))).get("term", "Data link")))
		var check := DataLayer.validate_link(cable, source_id, destination_id, routed, level.get("cables", []), nodes)
		if not check["ok"]:
			last_error = check
			return check
		routed[cable_id] = true
		return _ok()
	if destination_id != str(step.get("target", "")):
		if not cable.is_empty() and _can_explain_wrong_target(cable, destination_id):
			return last_error
		return _fail(
			"wrong_target",
			"That is not where this cable goes. Follow the yellow highlight and read the instruction.",
			"Lever connector"
		)
	routed[cable_id] = true
	return _ok()


func find_cable(cable_id: String) -> Dictionary:
	for cable in level.get("cables", []):
		if str((cable as Dictionary).get("id", "")) == cable_id:
			return cable
	return {}


func _can_explain_wrong_target(cable: Dictionary, destination_id: String) -> bool:
	# If the destination is a lever connector, try seating the cable's first conductor:
	# a real rule violation (mixed voltage class, polarity, overload) is worth explaining.
	if DataLayer.is_data_cable(cable):
		return false
	var target_conn: Variant = connectors.get(destination_id, null)
	if destination_id == "" or target_conn == null:
		return false
	var first := conductor_from(cable, 0)
	var port := (target_conn as Electrical.Connector).seated_count()
	if port >= (target_conn as Electrical.Connector).port_count:
		port = 0
	var result := Electrical.can_seat(target_conn as Electrical.Connector, first, port)
	if result["ok"]:
		return false
	last_error = result
	return true


## Tap a node for connect/switch/breaker steps (or explain a wrong tap).
func interact(node_id: String) -> Dictionary:
	if completed:
		return _fail("already_done", "All steps are complete.")
	var step := current_step()
	match str(step.get("action", "")):
		"route":
			if node_id == str(step.get("source", "")):
				return _fail("pick_up", "Press and hold the cable end, then drag it to the blinking target (or tap the source, then tap the target).")
			if node_id == str(step.get("target", "")):
				return _fail("need_cable", "Route the cable first: drag from the source end to here.", "Lever connector")
			var cable := find_cable(str(step.get("cable", "")))
			if _can_explain_wrong_target(cable, node_id):
				return last_error
			return _fail("wrong_target", "That is not part of this move. Follow the yellow highlight.")
		"connect":
			if node_id != str(step.get("connector", "")):
				return _fail("wrong_target", "That is not the connector for this move. Follow the yellow highlight.", "Lever connector")
			var single := seat_and_close(node_id, step)
			if not single["ok"]:
				return single
			return _ok()
		"connect_group":
			var group: Array = step.get("connectors", [])
			if not (node_id in group):
				return _fail("wrong_target", "That is not one of the connectors for this move. Follow the yellow highlight.", "Lever connector")
			for connector_id in group:
				var grouped := seat_and_close(str(connector_id), step)
				if not grouped["ok"]:
					return grouped
			return _ok()
		"switch":
			if node_id != str(step.get("switch", "")):
				return _fail("wrong_target", "That is not the switch for this move. Follow the yellow highlight.")
			return throw_switch(node_id, bool(step.get("on", true)), step)
		"breaker":
			if node_id != str(step.get("breaker", "")):
				return _fail("wrong_target", "That is not the breaker for this move. Follow the yellow highlight.", "Breaker")
			return _fail("choose_rating", "Choose a breaker rating: %s." % _rating_options_text(step), "Breaker")
	return _fail("unknown_action", "This step has no action.")


func _rating_options_text(step: Dictionary) -> String:
	var parts: Array[String] = []
	for option in step.get("options", []):
		parts.append("%d A" % int(option))
	return ", ".join(parts)


## Seat every conductor routed to this connector (one port each), then close the lever.
func seat_and_close(connector_id: String, _step: Dictionary = {}) -> Dictionary:
	var conn: Electrical.Connector = connectors.get(connector_id, null)
	if conn == null:
		return _fail("no_connector", "There is no lever connector there.", "Lever connector")
	if bool(connected.get(connector_id, false)):
		return _fail("already_connected", "This lever connector is already closed.")

	Electrical.open(conn)
	var coming: Array = _conductors_routed_to(connector_id)
	if coming.is_empty():
		return _fail("no_wire", "No wire is routed to this lever connector yet.", "Lever connector")
	var prewired: Array = _prewired_conductors(connector_id)
	if coming.size() + prewired.size() > conn.port_count:
		return _fail(
			"not_enough_ports",
			"%d conductors arrive at a %d-port lever connector. Split them across more connectors or use a larger connector." % [coming.size() + prewired.size(), conn.port_count],
			"Port"
		)

	# Seat one conductor at a time, lowest free port first, exactly like the animation.
	# Pre-wired (load-side) conductors already sit in the first ports; arriving ones follow.
	var port := 0
	for conductor in prewired + coming:
		while conn.seats.has(port):
			port += 1
		var result := Electrical.seat(conn, conductor as Electrical.Conductor, port)
		if not result["ok"]:
			last_error = result
			return result
		var wire_check := Electrical.validate_conductor_current(conductor as Electrical.Conductor)
		if not wire_check["ok"]:
			last_error = wire_check
			return wire_check
		port += 1

	var closed := Electrical.close(conn)
	if not closed["ok"]:
		return closed
	connected[connector_id] = true
	# Seating a connector does not advance the lesson by itself: interact() does.
	return {"ok": true, "code": "", "message": "", "term": ""}


func _prewired_conductors(connector_id: String) -> Array:
	var out: Array = []
	var node_dict := node(connector_id)
	for item in node_dict.get("prewired", []):
		var c: Dictionary = item
		out.append(Electrical.Conductor.new(
			"prewired_" + connector_id,
			str(c.get("role", "pv_pos")),
			int(c.get("gauge_awg", 10)),
			float(c.get("ampacity_a", 35.0)),
			float(c.get("current_a", 0.0)),
			bool(c.get("continuous", false))
		))
	return out


## Conductors that will arrive from routed cables (used by the seating animation).
func arriving_conductors(connector_id: String) -> Array:
	return _conductors_routed_to(connector_id)


func _conductors_routed_to(connector_id: String) -> Array:
	var out: Array = []
	for cable in level.get("cables", []):
		var cable_dict: Dictionary = cable
		var cable_id := str(cable_dict.get("id", ""))
		if not bool(routed.get(cable_id, false)):
			continue
		var conductors: Array = cable_dict.get("conductors", [])
		for i in conductors.size():
			var c: Dictionary = conductors[i]
			if str(c.get("connector", "")) == connector_id:
				out.append(conductor_from(cable_dict, i))
	return out


## Close or open a breaker, isolator or point of common coupling.
func throw_switch(switch_id: String, target_value: bool, step: Dictionary = {}) -> Dictionary:
	if not switches.has(switch_id):
		return _fail("no_switch", "There is no switch there.")
	var node_dict := node(switch_id)
	var role := str(node_dict.get("role", "switch"))
	var grid_present := bool(switches.get("grid_present", true))

	if role == "pcc":
		var check := Electrical.validate_islanding(grid_present, target_value, true)
		if not check["ok"] and target_value:
			last_error = check
			return check
	if role == "breaker":
		var rating := float(step.get("rating_a", node_dict.get("rating_a", 0.0)))
		if target_value:
			var wire_ampacity := float(step.get("wire_ampacity_a", 25.0))
			var load_current := float(step.get("load_current_a", 12.5))
			var continuous := bool(step.get("continuous", true))
			var check_b := Electrical.validate_breaker(rating, wire_ampacity, load_current, continuous)
			if not check_b["ok"]:
				last_error = check_b
				return check_b
	switches[switch_id] = target_value
	return _ok()


## Player picked a breaker rating (deep heater step).
func choose_breaker(rating_a: float) -> Dictionary:
	var step := current_step()
	if str(step.get("action", "")) != "breaker":
		return _fail("wrong_action", "No breaker choice is needed right now.")
	var options: Array = step.get("options", [])
	var offered := false
	for option in options:
		if absf(float(option) - rating_a) < 0.001:
			offered = true
	if not offered:
		return _fail("invalid_rating", "Choose one of the offered breaker ratings.", "Breaker")
	var wire_ampacity := float(step.get("wire_ampacity_a", 25.0))
	var load_current := float(step.get("load_current_a", 12.5))
	var continuous := bool(step.get("continuous", true))
	var check := Electrical.validate_breaker(rating_a, wire_ampacity, load_current, continuous)
	if not check["ok"]:
		last_error = check
		return check
	breaker_choice = rating_a
	return _ok()


## Advance the snow/timer clock. Only a completed circuit delivers power.
func tick(dt_s: float) -> float:
	if dt_s <= 0.0:
		return 0.0
	elapsed_s += dt_s
	if not completed or power_w <= 0.0 or snow_zones.is_empty():
		return 0.0
	var per_zone := power_w / float(snow_zones.size())
	var melted := 0.0
	for zone in snow_zones:
		melted += Snow.step(zone as Dictionary, per_zone, dt_s)
	melt_total += melted
	return melted


func snow_fraction() -> float:
	return Snow.total_cover_fraction(snow_zones)


func all_thawed() -> bool:
	return Snow.all_thawed(snow_zones)


func data_links() -> Array:
	var out: Array = []
	for raw in level.get("cables", []):
		var cable: Dictionary = raw
		if not DataLayer.is_data_cable(cable):
			continue
		var cable_id := str(cable.get("id", ""))
		if not bool(routed.get(cable_id, false)):
			continue
		var spec := DataLayer.media_spec(str(cable.get("data_media", "")))
		out.append({
			"id": cable_id,
			"media": str(cable.get("data_media", "")),
			"media_name": str(cable.get("data_media_name", spec.get("name", ""))),
			"tag": str(cable.get("data_tag", spec.get("tag", ""))),
			"from": str(cable.get("from", "")),
			"to": str(cable.get("to", "")),
			"label": str(cable.get("label", "")),
		})
	return out


func data_cable_count() -> int:
	var total := 0
	for raw in level.get("cables", []):
		if DataLayer.is_data_cable(raw as Dictionary):
			total += 1
	return total


func data_links_complete() -> bool:
	var total := data_cable_count()
	return total > 0 and data_links().size() == total


func telemetry_text() -> String:
	if not data_links_complete():
		return ""
	return str(level.get("telemetry", ""))


func summary() -> Dictionary:
	return {
		"level": str(level.get("id", "")),
		"completed": completed,
		"step_index": step_index,
		"step_count": step_count(),
		"power_w": power_w,
		"snow_fraction": snow_fraction(),
		"elapsed_s": elapsed_s,
		"data_links": data_links(),
		"telemetry_text": telemetry_text(),
	}
