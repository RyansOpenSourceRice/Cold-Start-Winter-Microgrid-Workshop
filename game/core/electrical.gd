extends RefCounted
## Engine-free electrical rules for lever-connector wiring.
## Pure data and math: no nodes, no physics, deterministic.
## All numeric limits come from the caller (data tables in res://core/data/electrical.json).

enum VoltageClass { PV_DC, BATTERY_DC, AC }

const CONTINUOUS_FACTOR := 1.25
const EPSILON := 0.0001

const ROLE_CLASS := {
	"pv_pos": VoltageClass.PV_DC,
	"pv_neg": VoltageClass.PV_DC,
	"bat_pos": VoltageClass.BATTERY_DC,
	"bat_neg": VoltageClass.BATTERY_DC,
	"ac_line": VoltageClass.AC,
	"ac_neutral": VoltageClass.AC,
	"ac_pe": VoltageClass.AC,
}

const ROLE_LABELS := {
	"pv_pos": "PV+",
	"pv_neg": "PV-",
	"bat_pos": "BAT+",
	"bat_neg": "BAT-",
	"ac_line": "AC line (L)",
	"ac_neutral": "AC neutral (N)",
	"ac_pe": "protective earth (PE)",
}

const CLASS_LABELS := {
	VoltageClass.PV_DC: "PV DC",
	VoltageClass.BATTERY_DC: "battery DC",
	VoltageClass.AC: "AC",
}


class Conductor extends RefCounted:
	var id: String
	var role: String
	var gauge_awg: int
	var ampacity_a: float
	var current_a: float
	var continuous: bool

	func _init(
		p_id: String = "",
		p_role: String = "pv_pos",
		p_gauge_awg: int = 10,
		p_ampacity_a: float = 35.0,
		p_current_a: float = 0.0,
		p_continuous: bool = false
	) -> void:
		id = p_id
		role = p_role
		gauge_awg = p_gauge_awg
		ampacity_a = p_ampacity_a
		current_a = p_current_a
		continuous = p_continuous


class Connector extends RefCounted:
	var id: String
	var name: String
	var port_count: int
	var rating_a: float
	var rating_v: float
	var is_closed: bool
	var role: String
	var seats: Dictionary

	func _init(
		p_id: String = "",
		p_name: String = "",
		p_ports: int = 2,
		p_rating_a: float = 32.0,
		p_rating_v: float = 600.0
	) -> void:
		id = p_id
		name = p_name
		port_count = p_ports
		rating_a = p_rating_a
		rating_v = p_rating_v
		is_closed = false
		role = ""
		seats = {}

	func free_ports() -> int:
		return port_count - seats.size()

	func seated_count() -> int:
		return seats.size()

	func conductors() -> Array:
		return seats.values()

	func total_current() -> float:
		var total := 0.0
		for conductor in seats.values():
			total += (conductor as Conductor).current_a
		return total


static func _ok() -> Dictionary:
	return {"ok": true, "code": "", "message": "", "term": ""}


static func _fail(code: String, message: String, term: String) -> Dictionary:
	return {"ok": false, "code": code, "message": message, "term": term}


static func voltage_class_of(role: String) -> int:
	return ROLE_CLASS.get(role, -1)


static func can_seat(connector: Connector, conductor: Conductor, port_index: int) -> Dictionary:
	if port_index < 0 or port_index >= connector.port_count:
		return _fail("bad_port", "That port does not exist on a %d-port connector." % connector.port_count, "Port")
	if connector.seats.has(port_index):
		return _fail(
			"port_occupied",
			"Port %d already holds a conductor. Each port takes exactly one conductor." % (port_index + 1),
			"Port"
		)
	if connector.role != "" and connector.role != conductor.role:
		return _role_mismatch(connector.role, conductor.role)
	# Conductors in one splice carry the same circuit current (series path); parallel
	# sources are modelled by giving the combined conductor the summed current.
	if conductor.current_a > connector.rating_a + EPSILON:
		return _fail(
			"connector_overload",
			"This lever connector is rated for %.0f A, but %.1f A will flow through it. Use a connector rated for the current or split the circuit." % [connector.rating_a, conductor.current_a],
			"Lever connector"
		)
	return _ok()


static func _role_mismatch(existing_role: String, new_role: String) -> Dictionary:
	var existing_class := voltage_class_of(existing_role)
	var new_class := voltage_class_of(new_role)
	if existing_class != new_class:
		return _fail(
			"voltage_class_mismatch",
			"This connector already joins %s conductors. An %s conductor (a different voltage class) must never share it." % [
				CLASS_LABELS.get(existing_class, "unknown"),
				CLASS_LABELS.get(new_class, "unknown"),
			],
			"Lever connector"
		)
	if existing_class == VoltageClass.AC:
		return _fail(
			"role_mismatch",
			"A connector joins one circuit role only: %s and %s must stay on separate splices." % [
				ROLE_LABELS.get(existing_role, existing_role),
				ROLE_LABELS.get(new_role, new_role),
			],
			"Conductor"
		)
	return _fail(
		"polarity_mismatch",
		"Joining %s with %s in one connector would short the circuit. Positive and negative stay on separate splices." % [
			ROLE_LABELS.get(existing_role, existing_role),
			ROLE_LABELS.get(new_role, new_role),
		],
		"Polarity"
	)


static func seat(connector: Connector, conductor: Conductor, port_index: int) -> Dictionary:
	var result := can_seat(connector, conductor, port_index)
	if not result["ok"]:
		return result
	connector.seats[port_index] = conductor
	if connector.role == "":
		connector.role = conductor.role
	return _ok()


static func can_close(connector: Connector) -> Dictionary:
	if connector.seated_count() == 0:
		return _fail("empty_connector", "An empty connector cannot be closed: seat at least one conductor first.", "Lever connector")
	return _ok()


static func close(connector: Connector) -> Dictionary:
	var result := can_close(connector)
	if result["ok"]:
		connector.is_closed = true
	return result


static func open(connector: Connector) -> void:
	connector.is_closed = false


static func required_ampacity(current_a: float, continuous: bool) -> float:
	return current_a * CONTINUOUS_FACTOR if continuous else current_a


static func validate_conductor_current(conductor: Conductor) -> Dictionary:
	var needed := required_ampacity(conductor.current_a, conductor.continuous)
	if needed > conductor.ampacity_a + EPSILON:
		return _fail(
			"wire_undersized",
			"%d AWG wire carries up to %.0f A here, but this circuit needs %.1f A%s. Use a thicker wire." % [
				conductor.gauge_awg,
				conductor.ampacity_a,
				needed,
				" (continuous load: 125% rule)" if conductor.continuous else "",
			],
			"AWG"
		)
	return _ok()


static func validate_breaker(breaker_rating_a: float, conductor_ampacity_a: float, load_current_a: float, continuous: bool) -> Dictionary:
	var needed := required_ampacity(load_current_a, continuous)
	if breaker_rating_a + EPSILON < needed:
		return _fail(
			"breaker_undersized",
			"A %.0f A breaker is too small: this load needs at least %.1f A after the continuous-load margin." % [breaker_rating_a, needed],
			"Breaker"
		)
	if breaker_rating_a > conductor_ampacity_a + EPSILON:
		return _fail(
			"breaker_oversized",
			"A %.0f A breaker will not protect wire rated for %.0f A. The breaker must not exceed the wire's ampacity." % [breaker_rating_a, conductor_ampacity_a],
			"Breaker"
		)
	return _ok()


static func ac_load_current(voltage_v: float, watts: float) -> float:
	if voltage_v <= 0.0:
		return 0.0
	return watts / voltage_v


## Panels wired in series: voltages add, current is shared and must match.
static func series_string(panels: Array) -> Dictionary:
	if panels.is_empty():
		return {"ok": false, "message": "A string needs at least one solar panel.", "voltage_v": 0.0, "current_a": 0.0, "watts": 0.0}
	var first: Dictionary = panels[0]
	var vmp := 0.0
	var voc := 0.0
	var watts := 0.0
	var imp := float(first.get("imp_a", 0.0))
	for panel in panels:
		vmp += float(panel.get("vmp_v", 0.0))
		voc += float(panel.get("voc_v", 0.0))
		watts += float(panel.get("watts", 0.0))
		var panel_imp := float(panel.get("imp_a", 0.0))
		if absf(panel_imp - imp) > 0.0001:
			return {
				"ok": false,
				"message": "Panels in one series string must have the same current rating; mixing them loses power and can damage the weaker panel.",
				"voltage_v": vmp,
				"current_a": 0.0,
				"watts": 0.0,
			}
	return {"ok": true, "message": "", "voltage_v": vmp, "voc_v": voc, "current_a": imp, "watts": watts}


## A grid-tied microgrid must never energize the utility connection while the grid is down.
static func validate_islanding(grid_present: bool, pcc_closed: bool, exporting: bool) -> Dictionary:
	if not grid_present and pcc_closed and exporting:
		return _fail(
			"islanding",
			"The utility grid is down. Open the point of common coupling (or transfer to islanded mode) before the microgrid keeps exporting: accidental islanding endangers line workers.",
			"Islanding"
		)
	return _ok()
