extends Node
## Plain-language glossary (autoload: Glossary).
## Every technical name shown in the game resolves here (tooltip + glossary drawer).

var _entries: Dictionary = {}


func _enter_tree() -> void:
	_load_entries()
	print("Glossary loaded: %d entries" % _entries.size())


func _load_entries() -> void:
	_entries = {
		"PV": _entry("PV (photovoltaics)",
			"Technology that turns sunlight directly into direct-current (DC) electricity.",
			"A solar panel is a PV generator; its output is DC, not household AC."),
		"Solar panel": _entry("Solar panel (PV module)",
			"A sealed panel of solar cells that produces DC electricity when lit.",
			"Panels add voltage when wired in series, which is how a house reaches inverter input voltage."),
		"Microgrid": _entry("Microgrid",
			"A small local grid of power sources, storage, loads and controls that can run on its own or with the utility grid.",
			"A microgrid must keep its own voltage and frequency stable when the utility grid is unavailable."),
		"Lever connector": _entry("Lever connector",
			"A reusable splicing connector with a lever per port. Open the lever, insert a stripped conductor, close the lever to clamp it.",
			"It joins wires without tools and can be reopened; each port takes one conductor and has a current rating."),
		"Port": _entry("Port",
			"One opening in a connector that accepts exactly one conductor.",
			"A 5-port connector can join up to five conductors; putting two wires in one port is not allowed."),
		"Conductor": _entry("Conductor",
			"The metal (usually copper) core of a wire that carries current.",
			"Conductor size and material decide how much current the wire can carry safely."),
		"AWG": _entry("AWG (American Wire Gauge)",
			"A wire-size scale where a smaller number means a thicker wire (for example 10 AWG is thicker than 14 AWG).",
			"Too thin a wire for the current overheats; the gauge must match the load and the breaker."),
		"Polarity": _entry("Polarity",
			"Which side is positive (+) and which is negative (-) in a DC circuit.",
			"Reversed DC polarity can damage electronics and is one of the most common wiring mistakes."),
		"Series": _entry("Series wiring",
			"Connecting components end to end so there is one path. Voltages add; current stays the same.",
			"Three panels in series give about three times one panel's voltage, which an inverter can use."),
		"Inverter": _entry("Inverter",
			"A device that converts DC electricity into alternating current (AC) for household loads.",
			"Household appliances run on AC, so PV and battery DC must pass through an inverter."),
		"Hybrid inverter": _entry("Hybrid inverter",
			"An inverter that manages solar panels, a battery and AC loads together, and can interact with the utility grid.",
			"It is the hub where DC solar, DC battery and AC load and grid circuits meet, so each stays on its own terminals."),
		"Battery": _entry("Battery (energy storage)",
			"Stores electrical energy in DC form for later use.",
			"A battery keeps critical loads running when the sun is low or the grid is down."),
		"Load": _entry("Load (electrical load)",
			"Any device that consumes electrical power, such as a heater or lights.",
			"Load current determines wire gauge, breaker size and connector rating."),
		"Heater": _entry("Electric heater (load)",
			"An electrical load that turns power into heat; it draws a steady, high current while on.",
			"Heaters are continuous loads, so wire and breaker must be sized for that current with margin."),
		"Breaker": _entry("Breaker (overcurrent protective device)",
			"An automatic switch that opens the circuit when current exceeds its rating.",
			"It protects the wire, not the appliance; the wire must be sized to the breaker."),
		"String": _entry("PV string",
			"Solar panels wired in series as one circuit.",
			"A string's voltage adds up per panel; a mismatch or wrong polarity affects the whole string."),
		"Grid": _entry("Utility grid",
			"The public power network that supplies or absorbs AC power.",
			"A grid-tied microgrid must disconnect or stop exporting when the utility is down so line workers stay safe."),
		"PCC": _entry("Point of common coupling (PCC)",
			"The point where the microgrid connects to the utility grid.",
			"It is the boundary where grid-tie rules, metering and disconnection apply."),
		"Islanding": _entry("Islanding",
			"Running a microgrid disconnected from the utility grid while continuing to serve local loads.",
			"Intentional islanding needs a transfer switch; accidental islanding is a safety hazard."),
		"Grounding": _entry("Grounding and bonding",
			"A deliberate low-resistance path to the earth and a bond between metal parts.",
			"It gives fault current a safe path and keeps exposed metal from becoming energized."),
		"PV cable coupler": _entry("PV cable coupler",
			"A keyed inline connector that joins two solar cables. A positive coupler only mates with a negative one.",
			"Panel leads and string links come fitted with couplers; never force a mismatched or damaged pair."),
		"DC isolator": _entry("DC isolator",
			"A switch that disconnects the PV string from the inverter on the DC side.",
			"Opening it de-energises the DC wiring before service or an emergency."),
		"Transfer switch": _entry("Transfer switch",
			"A switch that changes a building between the utility grid and its own islanded source.",
			"It keeps the grid and the local source from being connected at the same time."),
		"Continuous load": _entry("Continuous load",
			"A load expected to run for three hours or more, such as an electric heater.",
			"Continuous loads add a 125% margin when sizing wire and breaker, because they heat for long periods."),
		"Ampacity": _entry("Ampacity",
			"The maximum current a wire can carry continuously without overheating.",
			"Wire gauge sets ampacity, and the breaker rating must not exceed it."),
		"Junction box": _entry("Junction box",
			"An enclosure where cables are joined or split.",
			"It protects the connections and is where spliced conductors sit."),
		"Strip length": _entry("Strip length",
			"How much insulation to remove before inserting a wire into a connector clamp (13 mm for these lever connectors).",
			"Too short gives a poor contact; too long leaves copper exposed outside the port."),
		"Data link": _entry("Data link",
			"A separate low-voltage cable that carries measurements, status and commands between microgrid devices.",
			"Data links let a controller know power and capacity limits without putting digital signals or load current on the same conductors."),
		"Ethernet (RJ45)": _entry("Ethernet (RJ45)",
			"A low-voltage network cable with RJ45 plugs used to connect controllers, gateways, smart meters and inverters.",
			"Ethernet carries measurements and commands; it never replaces AC or DC power wiring. Power over Ethernet can run small IT devices, not household loads."),
		"RS-485": _entry("RS-485 (Modbus RTU)",
			"A low-voltage serial field bus commonly used for Modbus RTU links between inverters, controllers and smart meters.",
			"It reports power, voltage, frequency and setpoints as data; it does not carry load current."),
		"CAN bus": _entry("CAN bus",
			"A low-voltage field bus commonly used between a battery management system and an inverter.",
			"CAN reports battery state of charge, temperature and charge or discharge current limits so the inverter stays inside the battery's capacity."),
		"Telemetry": _entry("Telemetry",
			"Measurements and status a controller reads over data links, such as power, voltage, frequency, state of charge and current limits.",
			"The controller uses telemetry to decide when to charge, curtail a load, close a relay or island the microgrid."),
		"Microgrid controller": _entry("Microgrid controller",
			"The device that coordinates sources, storage, breakers and loads by reading telemetry and sending commands over data links.",
			"It does not carry the load current itself; it tells the power devices what to do."),
		"Smart meter": _entry("Smart meter",
			"A meter that reports grid import or export, voltage and frequency over a data link as well as measuring energy.",
			"At the PCC it tells the controller whether the grid is present and how much power is flowing."),
		"Battery management system (BMS)": _entry("Battery management system (BMS)",
			"Electronics that monitor each battery cell and publish state of charge, temperature and safe charge or discharge current limits.",
			"The inverter must obey the BMS limits sent over a data link such as CAN so the battery is not overcharged or overloaded."),
	}


func _entry(term: String, definition: String, why: String) -> Dictionary:
	return {"term": term, "definition": definition, "why": why}


func _ensure_loaded() -> void:
	if _entries.is_empty():
		_load_entries()


func has_term(term: String) -> bool:
	_ensure_loaded()
	for key in _entries:
		if String(key).to_lower() == term.to_lower():
			return true
	return false


func get_entry(term: String) -> Dictionary:
	_ensure_loaded()
	for key in _entries:
		if String(key).to_lower() == term.to_lower():
			return _entries[key]
	return {}


func all_entries() -> Array:
	_ensure_loaded()
	return _entries.values()


func count() -> int:
	_ensure_loaded()
	return _entries.size()
