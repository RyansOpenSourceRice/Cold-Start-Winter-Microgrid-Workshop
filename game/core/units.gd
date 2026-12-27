extends RefCounted
## SI formatting for player-facing quantities. Pure logic, no engine dependency.
## Keeps the mantissa in [1, 1000) so values never display as "1000 W" or "3600 W".


static func format_power(watts: float) -> String:
	return format_si(watts, "W")


static func format_si(value: float, unit: String, max_decimals: int = 2) -> String:
	if is_nan(value) or is_inf(value):
		return "-- %s" % unit
	if is_zero_approx(value):
		return "0 %s" % unit
	var exponent := 0
	var symbol := ""
	var magnitude := absf(value)
	if magnitude >= 1000000.0:
		exponent = 6
		symbol = "M"
	elif magnitude >= 1000.0:
		exponent = 3
		symbol = "k"
	var scaled := value / pow(10.0, float(exponent))
	var text := _trimmed(scaled, max_decimals)
	# Rounding (for example 999.999 W) must not leave a mantissa of 1000.
	if exponent < 6 and absf(float(text)) >= 1000.0:
		exponent += 3
		symbol = "M" if exponent == 6 else "k"
		scaled = value / pow(10.0, float(exponent))
		text = _trimmed(scaled, max_decimals)
	if text == "-0":
		text = "0"
	return "%s %s%s" % [text, symbol, unit]


static func _trimmed(value: float, max_decimals: int) -> String:
	var text := ("%." + str(max_decimals) + "f") % value
	while text.ends_with("0"):
		text = text.substr(0, text.length() - 1)
	if text.ends_with("."):
		text = text.substr(0, text.length() - 1)
	return text
