extends RefCounted
## Unit tests for the lever-connector electrical rules.

const Electrical := preload("res://core/electrical.gd")


func _pv_pos(current: float = 13.0) -> Electrical.Conductor:
	return Electrical.Conductor.new("pv+", "pv_pos", 10, 35.0, current, false)


func _pv_neg(current: float = 13.0) -> Electrical.Conductor:
	return Electrical.Conductor.new("pv-", "pv_neg", 10, 35.0, current, false)


func test_two_port_accepts_both_polarities_separately() -> String:
	var conn := Electrical.Connector.new("c2", "Lever connector (2-port)", 2, 32.0, 600.0)
	var r1 := Electrical.seat(conn, _pv_pos(), 0)
	var r2 := Electrical.seat(conn, _pv_pos(), 1)
	if not r1["ok"] or not r2["ok"]:
		return "expected both PV+ conductors to seat: %s / %s" % [r1["message"], r2["message"]]
	if conn.seated_count() != 2:
		return "expected 2 seated conductors, got %d" % conn.seated_count()
	return ""


func test_one_conductor_per_port() -> String:
	var conn := Electrical.Connector.new("c5", "Lever connector (5-port)", 5, 32.0, 600.0)
	Electrical.seat(conn, _pv_pos(), 0)
	var r := Electrical.seat(conn, _pv_pos(), 0)
	if r["ok"] or r["code"] != "port_occupied":
		return "expected port_occupied, got %s" % str(r)
	return ""


func test_five_port_holds_five_not_six() -> String:
	var conn := Electrical.Connector.new("c5", "Lever connector (5-port)", 5, 32.0, 600.0)
	for i in 5:
		var r := Electrical.seat(conn, _pv_pos(), i)
		if not r["ok"]:
			return "port %d should accept: %s" % [i, r["message"]]
	var extra := Electrical.seat(conn, _pv_pos(), 5)
	if extra["ok"] or extra["code"] != "bad_port":
		return "a 5-port connector must not accept a sixth port: %s" % str(extra)
	if conn.free_ports() != 0:
		return "expected 0 free ports, got %d" % conn.free_ports()
	return ""


func test_dc_polarity_never_shares_a_connector() -> String:
	var conn := Electrical.Connector.new("c2", "Lever connector (2-port)", 2, 32.0, 600.0)
	Electrical.seat(conn, _pv_pos(), 0)
	var r := Electrical.seat(conn, _pv_neg(), 1)
	if r["ok"] or r["code"] != "polarity_mismatch":
		return "expected polarity_mismatch, got %s" % str(r)
	return ""


func test_ac_and_dc_never_share_a_connector() -> String:
	var conn := Electrical.Connector.new("c5", "Lever connector (5-port)", 5, 32.0, 600.0)
	Electrical.seat(conn, _pv_pos(), 0)
	var line := Electrical.Conductor.new("l", "ac_line", 12, 25.0, 12.5, true)
	var r := Electrical.seat(conn, line, 1)
	if r["ok"] or r["code"] != "voltage_class_mismatch":
		return "expected voltage_class_mismatch, got %s" % str(r)
	return ""


func test_line_and_neutral_never_share_a_connector() -> String:
	var conn := Electrical.Connector.new("c5", "Lever connector (5-port)", 5, 32.0, 600.0)
	Electrical.seat(conn, Electrical.Conductor.new("l", "ac_line", 12, 25.0, 12.5, true), 0)
	var r := Electrical.seat(conn, Electrical.Conductor.new("n", "ac_neutral", 12, 25.0, 12.5, true), 1)
	if r["ok"] or r["code"] != "role_mismatch":
		return "expected role_mismatch, got %s" % str(r)
	return ""


func test_protective_earth_stays_on_its_own_splice() -> String:
	var conn := Electrical.Connector.new("c2", "Lever connector (2-port)", 2, 32.0, 600.0)
	Electrical.seat(conn, Electrical.Conductor.new("l", "ac_line", 12, 25.0, 12.5, true), 0)
	var r := Electrical.seat(conn, Electrical.Conductor.new("pe", "ac_pe", 12, 25.0, 0.0, false), 1)
	if r["ok"] or r["code"] != "role_mismatch":
		return "expected role_mismatch for line + PE, got %s" % str(r)
	return ""


func test_connector_current_rating_is_enforced() -> String:
	var conn := Electrical.Connector.new("c2", "Lever connector (2-port)", 2, 10.0, 600.0)
	var r := Electrical.seat(conn, Electrical.Conductor.new("a", "ac_line", 12, 25.0, 12.5, true), 0)
	if r["ok"] or r["code"] != "connector_overload":
		return "expected connector_overload (12.5 A through a 10 A connector), got %s" % str(r)
	return ""


func test_series_splice_is_not_penalised_for_chain_length() -> String:
	var conn := Electrical.Connector.new("c5", "Lever connector (5-port)", 5, 32.0, 600.0)
	for i in 5:
		if not Electrical.seat(conn, _pv_pos(13.0), i)["ok"]:
			return "five 13 A PV+ conductors in series through a 32 A connector should all seat"
	return ""


func test_connector_cannot_close_empty() -> String:
	var conn := Electrical.Connector.new("c2", "Lever connector (2-port)", 2, 32.0, 600.0)
	var r := Electrical.close(conn)
	if r["ok"] or r["code"] != "empty_connector":
		return "expected empty_connector, got %s" % str(r)
	if conn.is_closed:
		return "an empty connector must not become closed"
	return ""


func test_connector_opens_and_closes() -> String:
	var conn := Electrical.Connector.new("c2", "Lever connector (2-port)", 2, 32.0, 600.0)
	Electrical.seat(conn, _pv_pos(), 0)
	if not Electrical.close(conn)["ok"] or not conn.is_closed:
		return "expected connector to close"
	Electrical.open(conn)
	if conn.is_closed:
		return "expected connector to open"
	return ""


func test_twelve_awg_handles_heater_continuous_current() -> String:
	var wire := Electrical.Conductor.new("l", "ac_line", 12, 25.0, 12.5, true)
	var r := Electrical.validate_conductor_current(wire)
	if not r["ok"]:
		return "12 AWG at 25 A should carry 12.5 A continuous: %s" % r["message"]
	return ""


func test_fourteen_awg_rejected_for_heater() -> String:
	var wire := Electrical.Conductor.new("l", "ac_line", 14, 15.0, 12.5, true)
	var r := Electrical.validate_conductor_current(wire)
	if r["ok"] or r["code"] != "wire_undersized":
		return "14 AWG at 15 A must fail 12.5 A continuous (needs 15.625 A): %s" % str(r)
	return ""


func test_heater_math() -> String:
	var current := Electrical.ac_load_current(120.0, 1500.0)
	if absf(current - 12.5) > 0.0001:
		return "expected 12.5 A, got %.3f" % current
	if absf(Electrical.required_ampacity(current, true) - 15.625) > 0.0001:
		return "expected 15.625 A after 125%% rule"
	return ""


func test_twenty_amp_breaker_protects_twelve_awg_heater() -> String:
	var r := Electrical.validate_breaker(20.0, 25.0, 12.5, true)
	if not r["ok"]:
		return "20 A breaker on 12 AWG (25 A) for 12.5 A continuous should pass: %s" % r["message"]
	return ""


func test_breaker_too_small_for_heater() -> String:
	var r := Electrical.validate_breaker(15.0, 25.0, 12.5, true)
	if r["ok"] or r["code"] != "breaker_undersized":
		return "15 A breaker must fail 12.5 A continuous: %s" % str(r)
	return ""


func test_breaker_larger_than_wire_is_rejected() -> String:
	var r := Electrical.validate_breaker(30.0, 25.0, 12.5, true)
	if r["ok"] or r["code"] != "breaker_oversized":
		return "30 A breaker on 25 A wire must fail: %s" % str(r)
	return ""


func test_three_panels_in_series_add_voltage_not_current() -> String:
	var panel := {"id": "panel_400w", "voc_v": 37.0, "vmp_v": 31.0, "isc_a": 13.5, "imp_a": 13.0, "watts": 400}
	var result := Electrical.series_string([panel, panel, panel])
	if not result["ok"]:
		return "identical panels should form a string: %s" % result["message"]
	if absf(result["voltage_v"] - 93.0) > 0.0001:
		return "expected 93.0 V, got %.3f" % result["voltage_v"]
	if absf(result["current_a"] - 13.0) > 0.0001:
		return "expected 13.0 A, got %.3f" % result["current_a"]
	if absf(result["watts"] - 1200.0) > 0.0001:
		return "expected 1200 W, got %.3f" % result["watts"]
	return ""


func test_mismatched_panels_rejected_in_series() -> String:
	var a := {"id": "a", "vmp_v": 31.0, "voc_v": 37.0, "imp_a": 13.0, "watts": 400}
	var b := {"id": "b", "vmp_v": 31.0, "voc_v": 37.0, "imp_a": 10.0, "watts": 300}
	var result := Electrical.series_string([a, b])
	if result["ok"]:
		return "mismatched current panels must not form a string"
	return ""


func test_empty_string_rejected() -> String:
	if Electrical.series_string([])["ok"]:
		return "an empty string must be rejected"
	return ""


func test_accidental_islanding_is_a_fault() -> String:
	var r := Electrical.validate_islanding(false, true, true)
	if r["ok"] or r["code"] != "islanding":
		return "grid down with PCC closed and exporting must fault: %s" % str(r)
	return ""


func test_grid_tied_and_islanded_modes_are_safe() -> String:
	if not Electrical.validate_islanding(true, true, true)["ok"]:
		return "grid present, PCC closed, exporting should be valid"
	if not Electrical.validate_islanding(false, false, false)["ok"]:
		return "grid down, PCC open, not exporting (islanded) should be valid"
	return ""


func test_unknown_role_has_no_voltage_class() -> String:
	if Electrical.voltage_class_of("mystery") != -1:
		return "unknown roles must not map to a voltage class"
	return ""
