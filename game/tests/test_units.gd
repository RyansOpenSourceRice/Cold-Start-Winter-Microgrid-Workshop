extends RefCounted
## Unit tests for SI prefix formatting of player-facing quantities.

const Units := preload("res://core/units.gd")


func test_power_examples() -> String:
	var cases := {
		0.0: "0 W",
		12.0: "12 W",
		400.0: "400 W",
		999.0: "999 W",
		1000.0: "1 kW",
		1200.0: "1.2 kW",
		1500.0: "1.5 kW",
		3600.0: "3.6 kW",
		9000.0: "9 kW",
		12000.0: "12 kW",
		1000000.0: "1 MW",
	}
	for watts in cases:
		var got := Units.format_power(float(watts))
		if got != str(cases[watts]):
			return "format_power(%s) = '%s', expected '%s'" % [str(watts), got, str(cases[watts])]
	return ""


func test_rounding_never_prints_1000() -> String:
	for watts in [999.6, 999.99, 999999.0, 999999.9]:
		var got := Units.format_power(float(watts))
		if got.contains("1000"):
			return "format_power(%s) printed 1000: '%s'" % [str(watts), got]
		if got.ends_with(" W") and not got.contains(" "):
			return "unexpected formatting: '%s'" % got
		if got == "1000 W" or got == "1000 kW":
			return "format_power(%s) printed an unprefixed 1000: '%s'" % [str(watts), got]
	return ""


func test_small_and_fractional_values() -> String:
	if Units.format_si(0.5, "A") != "0.5 A":
		return "0.5 A formatted as '%s'" % Units.format_si(0.5, "A")
	if Units.format_si(12.5, "A") != "12.5 A":
		return "12.5 A formatted as '%s'" % Units.format_si(12.5, "A")
	if Units.format_si(240.0, "V") != "240 V":
		return "240 V formatted as '%s'" % Units.format_si(240.0, "V")
	if Units.format_si(-3600.0, "W") != "-3.6 kW":
		return "-3600 W formatted as '%s'" % Units.format_si(-3600.0, "W")
	return ""


func test_no_power_value_has_trailing_zero_decimals() -> String:
	for watts in [1000.0, 1500.0, 1200.0, 3600.0, 9000.0]:
		var got := Units.format_power(float(watts))
		if got.contains(".0 "):
			return "trailing zero decimals in '%s'" % got
	return ""
