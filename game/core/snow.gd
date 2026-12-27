extends RefCounted
## Deterministic snow-melt model.
## A zone has `cover` in 0..1 and `heat_joules` needed to melt from full cover to bare ground.
## Heat delivered in a step is power_w * dt_s (joules). No randomness, no physics.

static func step(zone: Dictionary, power_w: float, dt_s: float) -> float:
	if power_w <= 0.0 or dt_s <= 0.0:
		return 0.0
	var cover := float(zone.get("cover", 0.0))
	if cover <= 0.0:
		return 0.0
	var needed := maxf(float(zone.get("heat_joules", 1.0)), 0.0001)
	var melted := clampf(power_w * dt_s / needed, 0.0, cover)
	zone["cover"] = maxf(cover - melted, 0.0)
	return melted


static func all_thawed(zones: Array) -> bool:
	if zones.is_empty():
		return false
	for zone in zones:
		if float((zone as Dictionary).get("cover", 1.0)) > 0.0:
			return false
	return true


static func total_cover_fraction(zones: Array) -> float:
	if zones.is_empty():
		return 0.0
	var total := 0.0
	for zone in zones:
		total += clampf(float((zone as Dictionary).get("cover", 0.0)), 0.0, 1.0)
	return total / float(zones.size())


static func seconds_to_thaw(zone: Dictionary, power_w: float) -> float:
	if power_w <= 0.0:
		return INF
	var cover := float(zone.get("cover", 0.0))
	if cover <= 0.0:
		return 0.0
	var needed := maxf(float(zone.get("heat_joules", 1.0)), 0.0001)
	return cover * needed / power_w
