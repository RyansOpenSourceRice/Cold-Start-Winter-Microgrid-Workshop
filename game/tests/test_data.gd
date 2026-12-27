extends RefCounted
## Unit tests for the electrical data tables and their consistency with the rules.

const Data := preload("res://core/data.gd")
const Electrical := preload("res://core/electrical.gd")


func test_data_file_loads() -> String:
	var data: RefCounted = Data.new()
	if not data.is_valid():
		return "electrical data failed to load: %s" % str(data.load_error)
	if str(data.version) == "":
		return "data version missing"
	return ""


func test_required_tables_present() -> String:
	var data: RefCounted = Data.new()
	if not data.is_valid():
		return "data invalid"
	for table_name in ["panels", "wires", "connectors", "breakers", "loads"]:
		if (data.get(table_name) as Dictionary).is_empty():
			return "table %s is empty" % table_name
	return ""


func test_required_wire_roles_and_gauges() -> String:
	var data: RefCounted = Data.new()
	if not data.is_valid():
		return "data invalid"
	var pairs := [
		["pv_pos", 10], ["pv_neg", 10],
		["bat_pos", 8], ["bat_neg", 8],
		["ac_line", 12], ["ac_neutral", 12], ["ac_pe", 12],
		["ac_line", 14], ["ac_line", 8],
	]
	for pair in pairs:
		var found := false
		for w in data.wires.values():
			var wire: Dictionary = w
			if str(wire.get("role", "")) == str(pair[0]) and int(wire.get("gauge_awg", 0)) == int(pair[1]):
				found = true
				if float(wire.get("ampacity_a", 0.0)) <= 0.0:
					return "wire %s/%d has non-positive ampacity" % [str(pair[0]), int(pair[1])]
				if not wire.has("colour_hex"):
					return "wire %s/%d missing colour_hex" % [str(pair[0]), int(pair[1])]
		if not found:
			return "missing wire %s %d AWG" % [str(pair[0]), int(pair[1])]
	return ""


func test_connector_ratings_present() -> String:
	var data: RefCounted = Data.new()
	if not data.is_valid():
		return "data invalid"
	for ports in [2, 5]:
		var found: Dictionary = {}
		for c in data.connectors.values():
			if int((c as Dictionary).get("ports", 0)) == ports:
				found = c
		if found.is_empty():
			return "missing %d-port lever connector" % ports
		if float(found.get("rating_a", 0.0)) < 30.0:
			return "%d-port connector rating_a unexpectedly low" % ports
		if float(found.get("rating_v", 0.0)) < 600.0:
			return "%d-port connector rating_v unexpectedly low" % ports
		if float(found.get("strip_length_mm", 0.0)) <= 0.0:
			return "%d-port connector missing strip length" % ports
	return ""


func test_heater_load_matches_physics() -> String:
	var data: RefCounted = Data.new()
	if not data.is_valid():
		return "data invalid"
	var heater: Dictionary = data.load("heater_1500w")
	if not str(heater.get("name", "")).contains("1.5 kW"):
		return "heater display name should use kW: %s" % str(heater.get("name", ""))
	if str(heater.get("name", "")).contains("1500 W"):
		return "heater display name still contains 1500 W"
	if heater.is_empty():
		return "missing heater_1500w load"
	var expected := Electrical.ac_load_current(float(heater.get("voltage_v", 0.0)), float(heater.get("watts", 0.0)))
	if absf(expected - float(heater.get("current_a", 0.0))) > 0.01:
		return "heater current_a %.2f does not match watts/voltage %.2f" % [float(heater.get("current_a", 0.0)), expected]
	if not bool(heater.get("continuous", false)):
		return "heater must be marked continuous"
	var wire: Dictionary = {}
	for w in data.wires.values():
		if str((w as Dictionary).get("role", "")) == "ac_line" and int((w as Dictionary).get("gauge_awg", 0)) == 12:
			wire = w
	var check := Electrical.validate_breaker(20.0, float(wire.get("ampacity_a", 25.0)), float(heater.get("current_a", 12.5)), true)
	if not check["ok"]:
		return "20 A breaker / 12 AWG / 1500 W heater is inconsistent: %s" % check["message"]
	return ""


func test_ampacity_order_and_14_awg_cap() -> String:
	var data: RefCounted = Data.new()
	if not data.is_valid():
		return "data invalid"
	var by_key: Dictionary = {}
	for w in data.wires.values():
		var wire: Dictionary = w
		if str(wire.get("role", "")) == "ac_line":
			by_key[int(wire.get("gauge_awg", 0))] = float(wire.get("ampacity_a", 0.0))
	if not (by_key.get(8, 0.0) > by_key.get(12, 0.0) and by_key.get(12, 0.0) > by_key.get(14, 0.0)):
		return "ampacity should increase with conductor size"
	if by_key.get(14, 99.0) > 15.0:
		return "14 AWG entries must be capped at 15 A for branch circuits"
	return ""


func test_comms_table_lists_low_voltage_media_only() -> String:
	var data: RefCounted = Data.new()
	if not data.is_valid():
		return "data invalid"
	if data.media.size() != 3:
		return "expected 3 comms media, got %d" % data.media.size()
	for raw in data.media.values():
		var spec: Dictionary = raw
		if bool(spec.get("carries_power", true)):
			return "comms media %s must not carry power" % str(spec.get("id", ""))
	return ""


func test_breakers_include_twenty_amp_ac() -> String:
	var data: RefCounted = Data.new()
	if not data.is_valid():
		return "data invalid"
	for b in data.breakers.values():
		var breaker: Dictionary = b
		if str(breaker.get("voltage_class", "")) == "ac" and absf(float(breaker.get("rating_a", 0.0)) - 20.0) < 0.01:
			return ""
	return "missing 20 A AC breaker"
