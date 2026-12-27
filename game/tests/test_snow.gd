extends RefCounted
## Unit tests for the deterministic snow-melt model.

const Snow := preload("res://core/snow.gd")


func _zone(cover: float = 1.0, heat: float = 10000.0) -> Dictionary:
	return {"id": "z", "cover": cover, "heat_joules": heat}


func test_zero_power_melts_nothing() -> String:
	var z := _zone()
	var melted := Snow.step(z, 0.0, 10.0)
	if melted != 0.0 or z["cover"] != 1.0:
		return "zero power must not melt snow"
	return ""


func test_melt_is_proportional_to_energy() -> String:
	var z := _zone(1.0, 10000.0)
	var melted := Snow.step(z, 1000.0, 1.0)
	if absf(melted - 0.1) > 0.0001:
		return "1000 W for 1 s against 10 kJ should melt 0.1, got %.4f" % melted
	if absf(z["cover"] - 0.9) > 0.0001:
		return "cover should be 0.9, got %.4f" % z["cover"]
	return ""


func test_cover_clamps_at_zero() -> String:
	var z := _zone(0.05, 1000.0)
	var melted := Snow.step(z, 1000.0, 1.0)
	if absf(melted - 0.05) > 0.0001:
		return "melted should clamp to remaining cover 0.05, got %.4f" % melted
	if z["cover"] != 0.0:
		return "cover should clamp to 0, got %.4f" % z["cover"]
	return ""


func test_deterministic_repeated_steps() -> String:
	var a := _zone(1.0, 5000.0)
	var b := _zone(1.0, 5000.0)
	for i in 50:
		Snow.step(a, 250.0, 0.25)
		Snow.step(b, 250.0, 0.25)
	if absf(a["cover"] - b["cover"]) > 0.0000001:
		return "identical steps must produce identical cover"
	return ""


func test_all_thawed() -> String:
	var zones := [_zone(0.0), _zone(0.0)]
	if not Snow.all_thawed(zones):
		return "zones at zero cover should be thawed"
	zones[1]["cover"] = 0.01
	if Snow.all_thawed(zones):
		return "a zone with cover must block the win"
	if Snow.all_thawed([]):
		return "an empty zone list is not a win"
	return ""


func test_total_cover_fraction() -> String:
	var zones := [_zone(1.0), _zone(0.0), _zone(0.5)]
	var fraction := Snow.total_cover_fraction(zones)
	if absf(fraction - 0.5) > 0.0001:
		return "expected 0.5 average cover, got %.4f" % fraction
	return ""


func test_seconds_to_thaw() -> String:
	var z := _zone(1.0, 10000.0)
	var seconds := Snow.seconds_to_thaw(z, 1000.0)
	if absf(seconds - 10.0) > 0.0001:
		return "expected 10 s, got %.4f" % seconds
	if Snow.seconds_to_thaw(z, 0.0) != INF:
		return "zero power should take infinite time"
	return ""
