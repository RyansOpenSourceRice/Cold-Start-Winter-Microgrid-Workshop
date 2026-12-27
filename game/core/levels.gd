extends RefCounted
## Level and lesson content. Coordinates are in the 720 x 760 workshop board.
## Values are read from res://core/data/electrical.json with safe fallbacks so the
## level data stays consistent with docs/RESEARCH.md.

const Data := preload("res://core/data.gd")
const Units := preload("res://core/units.gd")

const BOARD_W := 720.0
const BOARD_H := 760.0

const ROLE_COLOURS := {
	"pv_pos": ["red", "#c94a3a"],
	"pv_neg": ["black", "#3a4250"],
	"bat_pos": ["red", "#c94a3a"],
	"bat_neg": ["black", "#3a4250"],
	"ac_line": ["black", "#252b36"],
	"ac_neutral": ["white", "#e8eef5"],
	"ac_pe": ["green", "#2f9e52"],
}

const DEFAULT_AMPACITY := {14: 15.0, 12: 25.0, 10: 35.0, 8: 50.0, 6: 65.0, 4: 85.0, 2: 115.0, 1: 130.0, 0: 150.0}


static func _data() -> RefCounted:
	var d: RefCounted = Data.new()
	return d


static func _panel(data: RefCounted) -> Dictionary:
	if data.is_valid() and not data.panels.is_empty():
		return data.panels.values()[0]
	return {"id": "panel_400w", "name": "400 W PV panel", "voc_v": 37.0, "vmp_v": 31.0, "isc_a": 13.5, "imp_a": 13.0, "watts": 400.0}


static func _imp(data: RefCounted) -> float:
	return float(_panel(data).get("imp_a", 13.0))


static func _vmp_string(data: RefCounted) -> float:
	return float(_panel(data).get("vmp_v", 31.0)) * 3.0


static func _connector_rating(data: RefCounted, ports: int) -> Dictionary:
	if data.is_valid():
		for c in data.connectors.values():
			if int((c as Dictionary).get("ports", 0)) == ports:
				return c
	return {"id": "lever_%d" % ports, "name": "Lever connector (%d-port)" % ports, "ports": ports, "rating_v": 600.0, "rating_a": 32.0, "strip_length_mm": 11.0}


static func _heater(data: RefCounted) -> Dictionary:
	if data.is_valid():
		var exact: Dictionary = data.load("heater_1500w")
		if not exact.is_empty():
			return exact
		for l in data.loads.values():
			if absf(float((l as Dictionary).get("watts", 0.0)) - 1500.0) < 0.01:
				return l
	return {"id": "heater_1500w", "name": "Electric heater 120 V 1.5 kW", "voltage_v": 120.0, "watts": 1500.0, "current_a": 12.5, "continuous": true}


static func _wire(data: RefCounted, role: String, gauge: int) -> Dictionary:
	var colour_info: Array = ROLE_COLOURS.get(role, ["black", "#3a4250"])
	if data.is_valid():
		for w in data.wires.values():
			var wire: Dictionary = w
			if str(wire.get("role", "")) == role and int(wire.get("gauge_awg", 0)) == gauge:
				return wire
		for w in data.wires.values():
			var wire: Dictionary = w
			if str(wire.get("role", "")) == role and not (role in ["pv_pos", "pv_neg", "bat_pos", "bat_neg"]) and str(wire.get("voltage_class", "")) == "ac":
				return wire
	return {
		"id": "%s_%dawg" % [role, gauge],
		"name": "%s %d AWG" % [String(colour_info[0]).capitalize(), gauge],
		"voltage_class": "ac" if role.begins_with("ac_") else "dc",
		"role": role,
		"gauge_awg": gauge,
		"colour": colour_info[0],
		"colour_hex": colour_info[1],
		"ampacity_a": float(DEFAULT_AMPACITY.get(gauge, 25.0)),
	}


static func _conductor(data: RefCounted, role: String, gauge: int, current: float, continuous: bool, connector_id: String = "") -> Dictionary:
	var w := _wire(data, role, gauge)
	var colour_info: Array = ROLE_COLOURS.get(role, ["black", "#3a4250"])
	return {
		"role": role,
		"gauge_awg": int(w.get("gauge_awg", gauge)),
		"ampacity_a": float(w.get("ampacity_a", DEFAULT_AMPACITY.get(gauge, 25.0))),
		"colour": str(w.get("colour", colour_info[0])),
		"colour_hex": str(w.get("colour_hex", colour_info[1])),
		"current_a": current,
		"continuous": continuous,
		"connector": connector_id,
	}


static func _panel_node(id: String, label: String, x: float, y: float, w: float = 140.0, h: float = 140.0) -> Dictionary:
	return {"id": id, "kind": "panel", "label": label, "rect": [x, y, w, h], "term": "Solar panel"}


static func _connector_node(data: RefCounted, id: String, label: String, x: float, y: float, w: float, h: float, ports: int, prewired: Array = []) -> Dictionary:
	var c := _connector_rating(data, ports)
	return {
		"id": id,
		"kind": "connector",
		"label": label,
		"rect": [x, y, w, h],
		"ports": ports,
		"rating_a": float(c.get("rating_a", 32.0)),
		"rating_v": float(c.get("rating_v", 600.0)),
		"strip_length_mm": float(c.get("strip_length_mm", 11.0)),
		"name": str(c.get("name", "Lever connector (%d-port)" % ports)),
		"prewired": prewired,
		"term": "Lever connector",
	}


static func _component_node(id: String, kind: String, subtype: String, label: String, x: float, y: float, w: float, h: float, term: String = "", extra: Dictionary = {}) -> Dictionary:
	var node := {"id": id, "kind": kind, "subtype": subtype, "label": label, "rect": [x, y, w, h], "term": term}
	for key in extra:
		node[key] = extra[key]
	return node


static func _zone(id: String, rect: Array, cover: float, heat_joules: float) -> Dictionary:
	return {"id": id, "rect": rect, "cover": cover, "heat_joules": heat_joules}


const DATA_MEDIA_FALLBACK := {
	"ethernet": {"name": "Ethernet (RJ45)", "short_name": "Ethernet", "tag": "ETH", "colour_hex": "#35b6c9", "term": "Ethernet (RJ45)"},
	"rs485": {"name": "RS-485 (Modbus RTU)", "short_name": "RS-485", "tag": "RS-485", "colour_hex": "#6b8cff", "term": "RS-485"},
	"can": {"name": "CAN bus", "short_name": "CAN", "tag": "CAN", "colour_hex": "#b07cff", "term": "CAN bus"},
}


static func _data_media(data: RefCounted, id: String) -> Dictionary:
	var spec: Dictionary = {}
	if data.is_valid():
		spec = data.media_spec(id)
	if spec.is_empty():
		spec = (DATA_MEDIA_FALLBACK.get(id, {}) as Dictionary).duplicate(true)
	return spec


static func _data_cable(data: RefCounted, id: String, label: String, media: String, from_id: String, to_id: String) -> Dictionary:
	var spec := _data_media(data, media)
	return {
		"id": id,
		"label": label,
		"from": from_id,
		"to": to_id,
		"kind": "data",
		"data_media": media,
		"data_media_name": str(spec.get("name", media)),
		"data_tag": str(spec.get("tag", media)),
		"colour_hex": str(spec.get("colour_hex", "#35b6c9")),
		"term": str(spec.get("term", "Data link")),
		"conductors": [],
	}


static func _data_layer_nodes() -> Array:
	return [
		_component_node("controller", "component", "controller", "Microgrid controller", 20, 700, 170, 110, "Microgrid controller", {"data_ports": {"ethernet": 2}}),
		_component_node("inverter", "component", "inverter", "Hybrid inverter", 230, 700, 190, 110, "Hybrid inverter", {"data_ports": {"ethernet": 1, "rs485": 1, "can": 1}}),
		_component_node("battery", "component", "battery", "Battery BMS", 460, 700, 170, 110, "Battery management system (BMS)", {"data_ports": {"can": 1}}),
		_component_node("data_monitor", "component", "monitor", "Data monitor", 20, 830, 680, 110, "Telemetry", {"decor": true}),
	]


const MAIN_IDS := ["first_light", "house_backup", "microgrid"]
const DEEP_IDS := ["deep_panel", "deep_heater", "deep_house", "deep_microgrid"]
const ALL_IDS := ["first_light", "house_backup", "microgrid", "deep_panel", "deep_heater", "deep_house", "deep_microgrid"]

## Lightweight metadata for menus and results, without building level dictionaries.
const META := {
	"first_light": {
		"id": "first_light",
		"title": "First Light",
		"phase_label": "PHASE 1 OF 3 - SOLAR TO WALL",
		"difficulty": "main",
		"subtitle": "Wire one solar panel to a DC lamp.",
	},
	"house_backup": {
		"id": "house_backup",
		"title": "House Backup",
		"phase_label": "PHASE 2 OF 3 - SOLAR + BATTERY + LOAD",
		"difficulty": "main",
		"subtitle": "String three panels, then add a battery and a heater.",
	},
	"microgrid": {
		"id": "microgrid",
		"title": "Microgrid",
		"phase_label": "PHASE 3 OF 3 - MICROGRID + GRID TIE",
		"difficulty": "main",
		"subtitle": "Wire power and data, then watch it replicate.",
	},
	"deep_panel": {
		"id": "deep_panel",
		"title": "Deep Solar Panel",
		"phase_label": "DEEP WIRING - ONE PANEL",
		"difficulty": "deep",
		"subtitle": "One panel, both leads, both splices, one isolator.",
	},
	"deep_heater": {
		"id": "deep_heater",
		"title": "Deep Heater Load",
		"phase_label": "DEEP WIRING - ONE AC LOAD",
		"difficulty": "deep",
		"subtitle": "Size the breaker, then wire line, neutral and earth.",
	},
	"deep_house": {
		"id": "deep_house",
		"title": "Complete House Backup",
		"phase_label": "DEEP WIRING - COMPLETE HOUSE BACKUP",
		"difficulty": "deep",
		"subtitle": "Complete single-line: string, inverter, battery, breaker, AC load.",
	},
	"deep_microgrid": {
		"id": "deep_microgrid",
		"title": "Deep Microgrid",
		"phase_label": "DEEP WIRING - ISLANDING",
		"difficulty": "deep",
		"subtitle": "A grid outage: keep three houses running safely.",
	},
}


static func ids(difficulty: String = "") -> Array:
	if difficulty == "main":
		return MAIN_IDS.duplicate()
	if difficulty == "deep":
		return DEEP_IDS.duplicate()
	return ALL_IDS.duplicate()


static func meta(id: String) -> Dictionary:
	return (META.get(id, {}) as Dictionary).duplicate(true)


## Builds only the requested level; no other level dictionary is constructed.
static func by_id(id: String) -> Dictionary:
	var data := _data()
	match id:
		"first_light":
			return first_light(data)
		"house_backup":
			return house_backup(data)
		"microgrid":
			return microgrid(data)
		"deep_panel":
			return deep_panel(data)
		"deep_heater":
			return deep_heater(data)
		"deep_house":
			return deep_house(data)
		"deep_microgrid":
			return deep_microgrid(data)
	return {}


static func all_levels() -> Array:
	var out: Array = []
	for id in ALL_IDS:
		out.append(by_id(str(id)))
	return out


static func main_levels() -> Array:
	var out: Array = []
	for id in MAIN_IDS:
		out.append(by_id(str(id)))
	return out


static func deep_levels() -> Array:
	var out: Array = []
	for id in DEEP_IDS:
		out.append(by_id(str(id)))
	return out


# ---------------------------------------------------------------- Phase 1

static func first_light(data: RefCounted) -> Dictionary:
	var imp := _imp(data)
	var pv_pos_pre := _conductor(data, "pv_pos", 10, imp, false)
	var pv_neg_pre := _conductor(data, "pv_neg", 10, imp, false)
	return {
		"id": "first_light",
		"title": "First Light",
		"phase_label": "PHASE 1 OF 3 - SOLAR TO WALL",
		"difficulty": "main",
		"subtitle": "Wire one solar panel to a DC lamp.",
		"intro_text": "A 400 W panel makes DC power. Route its two-conductor cable to the wall as one bundled cable, then close the PV+ and PV- splices. Keep + and - on separate lever connectors.",
		"real_world": "On a real roof the panel's red (+) and black (-) leads end in keyed PV cable couplers. Lever connectors take one conductor per port, stripped %d mm, rated %d A / %d V." % [int(float(_connector_rating(data, 2).get("strip_length_mm", 13.0))), int(float(_connector_rating(data, 2).get("rating_a", 30.0))), int(float(_connector_rating(data, 2).get("rating_v", 600.0)))],
		"done_text": "Both splices are closed, the DC lamp is lit and snow is melting. Next: add a battery and a heater load.",
		"power_w": float(_panel(data).get("watts", 400.0)),
		"grid_present": true,
		"nodes": [
			_panel_node("panel", "Solar panel\n400 W", 40, 70, 200, 230),
			_component_node("wall", "component", "wall", "Wall junction", 470, 80, 200, 150, "Microgrid"),
			_component_node("lamp", "component", "lamp", "DC lamp\n12 W", 485, 290, 170, 150, "Load"),
			_connector_node(data, "conn_pos", "PV+ splice", 250, 400, 220, 96, 2, [pv_pos_pre]),
			_connector_node(data, "conn_neg", "PV- splice", 250, 555, 220, 96, 2, [pv_neg_pre]),
		],
		"cables": [
			{
				"id": "pv_bundle",
				"label": "Two-conductor PV cable (10 AWG)",
				"from": "panel",
				"to": "wall",
				"conductors": [
					_conductor(data, "pv_pos", 10, imp, false, "conn_pos"),
					_conductor(data, "pv_neg", 10, imp, false, "conn_neg"),
				],
			},
		],
		"steps": [
			{
				"action": "route",
				"cable": "pv_bundle",
				"source": "panel",
				"target": "wall",
				"instruction": "Press the cable end on the solar panel, drag it to the wall junction and release. The two-conductor PV cable routes as one bundled cable.",
				"term": "Conductor",
			},
			{
				"action": "connect",
				"connector": "conn_pos",
				"instruction": "Tap the PV+ lever connector: its lever opens, the red PV+ conductor seats into a port, and the lever closes.",
				"term": "Polarity",
			},
			{
				"action": "connect",
				"connector": "conn_neg",
				"instruction": "Tap the PV- lever connector: seat the black PV- conductor in its own connector and close the lever.",
				"term": "Polarity",
			},
		],
		"snow_zones": [
			_zone("z_first", [20, 686, 680, 56], 1.0, 4000.0),
		],
	}


# ---------------------------------------------------------------- Phase 2

static func house_backup(data: RefCounted) -> Dictionary:
	var imp := _imp(data)
	var heater := _heater(data)
	var heater_current := float(heater.get("current_a", 12.5))
	var battery_current := 30.0
	return {
		"id": "house_backup",
		"title": "House Backup",
		"phase_label": "PHASE 2 OF 3 - SOLAR + BATTERY + LOAD",
		"difficulty": "main",
		"subtitle": "String three panels, then add a battery and a heater.",
		"intro_text": "Three panels in series add voltage: 3 x %d V = %d V at %.0f A. Wire the string to the hybrid inverter, add the battery, then feed the AC heater with line, neutral and protective earth." % [int(float(_panel(data).get("vmp_v", 31.0))), int(_vmp_string(data)), imp],
		"real_world": "Strings join with PV cable couplers, one polarity per connector. Mains cable has three cores: line (black), neutral (white) and protective earth (green).",
		"done_text": "The house is backed up: the 3-panel string feeds the inverter, the battery buffers the load and the heater draws %s. Snow is melting." % Units.format_power(float(heater.get("watts", 1500.0))),
		"power_w": float(_panel(data).get("watts", 400.0)) * 3.0,
		"grid_present": true,
		"nodes": [
			_panel_node("p1", "Panel 1\n400 W", 20, 20, 140, 140),
			_panel_node("p2", "Panel 2\n400 W", 175, 20, 140, 140),
			_panel_node("p3", "Panel 3\n400 W", 330, 20, 140, 140),
			_component_node("inverter", "component", "inverter", "Hybrid inverter", 540, 20, 165, 150, "Hybrid inverter"),
			_component_node("battery", "component", "battery", "Battery 51.2 V", 25, 285, 170, 105, "Battery"),
			_component_node("heater", "component", "heater", "Heater\n120 V 1.5 kW", 550, 430, 160, 140, "Heater"),
			_connector_node(data, "conn_dc_pos", "DC+ splice", 170, 185, 150, 68, 2, [_conductor(data, "pv_pos", 10, imp, false)]),
			_connector_node(data, "conn_dc_neg", "DC- splice", 345, 185, 150, 68, 2, [_conductor(data, "pv_neg", 10, imp, false)]),
			_connector_node(data, "conn_bat_pos", "BAT+ splice", 230, 290, 150, 68, 2, [_conductor(data, "bat_pos", 8, battery_current, false)]),
			_connector_node(data, "conn_bat_neg", "BAT- splice", 395, 290, 150, 68, 2, [_conductor(data, "bat_neg", 8, battery_current, false)]),
			_connector_node(data, "conn_ac_l", "L splice", 20, 455, 140, 68, 2, [_conductor(data, "ac_line", 12, heater_current, true)]),
			_connector_node(data, "conn_ac_n", "N splice", 175, 455, 140, 68, 2, [_conductor(data, "ac_neutral", 12, heater_current, true)]),
			_connector_node(data, "conn_ac_pe", "PE splice", 330, 455, 140, 68, 2, [_conductor(data, "ac_pe", 12, 0.0, false)]),
		],
		"cables": [
			{
				"id": "series_link_1",
				"label": "PV string link (PV+ to PV-)",
				"from": "p1",
				"to": "p2",
				"single": true,
				"conductors": [_conductor(data, "pv_pos", 10, imp, false)],
			},
			{
				"id": "series_link_2",
				"label": "PV string link (PV+ to PV-)",
				"from": "p2",
				"to": "p3",
				"single": true,
				"conductors": [_conductor(data, "pv_pos", 10, imp, false)],
			},
			{
				"id": "string_to_inverter",
				"label": "PV string cable (2 x 10 AWG)",
				"from": "p3",
				"to": "inverter",
				"conductors": [
					_conductor(data, "pv_pos", 10, imp, false, "conn_dc_pos"),
					_conductor(data, "pv_neg", 10, imp, false, "conn_dc_neg"),
				],
			},
			{
				"id": "battery_cable",
				"label": "Battery cable (2 x 8 AWG, ~30 A DC)",
				"from": "battery",
				"to": "inverter",
				"conductors": [
					_conductor(data, "bat_pos", 8, battery_current, false, "conn_bat_pos"),
					_conductor(data, "bat_neg", 8, battery_current, false, "conn_bat_neg"),
				],
			},
			{
				"id": "ac_load_cable",
				"label": "AC load cable (3 x 12 AWG: L, N, PE)",
				"from": "inverter",
				"to": "heater",
				"conductors": [
					_conductor(data, "ac_line", 12, heater_current, true, "conn_ac_l"),
					_conductor(data, "ac_neutral", 12, heater_current, true, "conn_ac_n"),
					_conductor(data, "ac_pe", 12, 0.0, false, "conn_ac_pe"),
				],
			},
		],
		"steps": [
			{
				"action": "route",
				"cable": "series_link_1",
				"source": "p1",
				"target": "p2",
				"instruction": "Drag the PV+ lead of Panel 1 to the PV- side of Panel 2 to start a series string. Voltages add; current stays the same.",
				"term": "Series",
			},
			{
				"action": "route",
				"cable": "series_link_2",
				"source": "p2",
				"target": "p3",
				"instruction": "Drag the PV+ lead of Panel 2 to the PV- side of Panel 3 to complete the three-panel string.",
				"term": "String",
			},
			{
				"action": "route",
				"cable": "string_to_inverter",
				"source": "p3",
				"target": "inverter",
				"instruction": "Drag the bundled two-conductor DC cable from the end of the string to the hybrid inverter.",
				"term": "Hybrid inverter",
			},
			{
				"action": "connect",
				"connector": "conn_dc_pos",
				"instruction": "Tap the DC+ lever connector: seat the red PV+ conductor and close the lever.",
				"term": "Polarity",
			},
			{
				"action": "connect",
				"connector": "conn_dc_neg",
				"instruction": "Tap the DC- lever connector: seat the black PV- conductor in its own connector and close the lever.",
				"term": "Polarity",
			},
			{
				"action": "route",
				"cable": "battery_cable",
				"source": "battery",
				"target": "inverter",
				"instruction": "Drag the bundled battery cable (red BAT+, black BAT-) from the battery to the hybrid inverter.",
				"term": "Battery",
			},
			{
				"action": "connect",
				"connector": "conn_bat_pos",
				"instruction": "Tap the BAT+ lever connector: seat the red battery conductor and close the lever.",
				"term": "Polarity",
			},
			{
				"action": "connect",
				"connector": "conn_bat_neg",
				"instruction": "Tap the BAT- lever connector: seat the black battery conductor in its own connector.",
				"term": "Polarity",
			},
			{
				"action": "route",
				"cable": "ac_load_cable",
				"source": "inverter",
				"target": "heater",
				"instruction": "Drag the three-conductor AC cable (line, neutral, protective earth) from the inverter AC output to the heater.",
				"term": "Conductor",
			},
			{
				"action": "connect",
				"connector": "conn_ac_l",
				"instruction": "Tap the L splice: seat the AC line conductor and close the lever.",
				"term": "Conductor",
			},
			{
				"action": "connect",
				"connector": "conn_ac_n",
				"instruction": "Tap the N splice: seat the AC neutral conductor on its own splice and close the lever.",
				"term": "Conductor",
			},
			{
				"action": "connect",
				"connector": "conn_ac_pe",
				"instruction": "Tap the PE splice: bond the protective earth conductor and close the lever.",
				"term": "Grounding",
			},
		],
		"snow_zones": [
			_zone("z_house", [20, 600, 680, 140], 1.0, 18000.0),
		],
	}


# ---------------------------------------------------------------- Phase 3

static func microgrid(data: RefCounted) -> Dictionary:
	var heater_current := float(_heater(data).get("current_a", 12.5))
	var feeder_current := 15.0
	var prew_l := _conductor(data, "ac_line", 12, heater_current, true)
	var prew_n := _conductor(data, "ac_neutral", 12, heater_current, true)
	var prew_pe := _conductor(data, "ac_pe", 12, 0.0, false)
	var tie_pre_l := _conductor(data, "ac_line", 12, feeder_current, true)
	var tie_pre_n := _conductor(data, "ac_neutral", 12, feeder_current, true)
	var tie_pre_pe := _conductor(data, "ac_pe", 12, 0.0, false)
	var nodes: Array = [
		_component_node("h1", "component", "house", "House 1", 20, 12, 112, 100, "Microgrid", {"data_ports": {"ethernet": 1}}),
		_component_node("h2", "component", "house", "House 2", 140, 12, 112, 100, "Microgrid"),
		_component_node("h3", "component", "house", "House 3", 260, 12, 112, 100, "Microgrid"),
		_component_node("mg1_bus", "component", "microgrid", "Microgrid 1", 388, 20, 125, 80, "Microgrid"),
		_component_node("pcc", "pcc", "pcc", "Grid tie (PCC)", 535, 14, 165, 92, "PCC", {"role": "pcc", "data_ports": {"rs485": 1}}),
		_connector_node(data, "conn_mg_l", "MG L (5-port)", 20, 148, 210, 64, 5, [prew_l, prew_l]),
		_connector_node(data, "conn_mg_n", "MG N (5-port)", 240, 148, 210, 64, 5, [prew_n, prew_n]),
		_connector_node(data, "conn_mg_pe", "MG PE (5-port)", 460, 148, 240, 64, 5, [prew_pe, prew_pe]),
		_connector_node(data, "conn_tie_l", "Tie L", 25, 244, 150, 58, 2, [tie_pre_l]),
		_connector_node(data, "conn_tie_n", "Tie N", 185, 244, 150, 58, 2, [tie_pre_n]),
		_connector_node(data, "conn_tie_pe", "Tie PE", 345, 244, 150, 58, 2, [tie_pre_pe]),
		_component_node("h4", "component", "house", "House 1", 24, 370, 96, 92, "Microgrid", {"replica": true}),
		_component_node("h5", "component", "house", "House 2", 130, 370, 96, 92, "Microgrid", {"replica": true}),
		_component_node("h6", "component", "house", "House 3", 236, 370, 96, 92, "Microgrid", {"replica": true}),
		_component_node("mg2_bus", "component", "microgrid", "Microgrid 2", 388, 376, 125, 76, "Microgrid", {"replica": true}),
		_component_node("pcc2", "pcc", "pcc", "Grid tie", 535, 370, 165, 84, "PCC", {"role": "pcc", "replica": true}),
		_component_node("h7", "component", "house", "House 1", 24, 536, 96, 92, "Microgrid", {"replica": true}),
		_component_node("h8", "component", "house", "House 2", 130, 536, 96, 92, "Microgrid", {"replica": true}),
		_component_node("h9", "component", "house", "House 3", 236, 536, 96, 92, "Microgrid", {"replica": true}),
		_component_node("mg3_bus", "component", "microgrid", "Microgrid 3", 388, 542, 125, 76, "Microgrid", {"replica": true}),
		_component_node("pcc3", "pcc", "pcc", "Grid tie", 535, 536, 165, 84, "PCC", {"role": "pcc", "replica": true}),
	]
	nodes.append_array(_data_layer_nodes())
	return {
		"id": "microgrid",
		"title": "Microgrid",
		"phase_label": "PHASE 3 OF 3 - MICROGRID + GRID TIE",
		"difficulty": "main",
		"subtitle": "Wire power and data, then watch it replicate.",
		"intro_text": "Three houses share one microgrid; three microgrids share the utility grid. Wire House 1 and the grid-tie backbone, then add the controller's data links. The pattern repeats across 27 panels.",
		"real_world": "A 3 x 12 AWG feeder lands one conductor per port on a 5-port lever connector (30 A / 600 V). At the PCC, power stays on the power wires while low-voltage Ethernet, RS-485 and CAN links carry measurements and commands.",
		"done_text": "Backbone and data layer complete: 27 panels across 3 microgrids report power and battery limits. Snow is melting.",
		"telemetry": "PV 3.6 kW · Load 3 x 1.5 kW · Grid export 3.6 kW · Battery 78% · 50 A charge limit · 60.0 Hz",
		"power_w": float(_panel(data).get("watts", 400.0)) * 9.0,
		"grid_present": true,
		"board_size": [720, 970],
		"nodes": nodes,
		"cables": [
			{
				"id": "house_feeder",
				"label": "House 1 feeder (3 x 12 AWG: L, N, PE)",
				"from": "h1",
				"to": "mg1_bus",
				"conductors": [
					_conductor(data, "ac_line", 12, heater_current, true, "conn_mg_l"),
					_conductor(data, "ac_neutral", 12, heater_current, true, "conn_mg_n"),
					_conductor(data, "ac_pe", 12, 0.0, false, "conn_mg_pe"),
				],
			},
			{
				"id": "tie_feeder",
				"label": "Microgrid 1 feeder to PCC (3 x 12 AWG, ~15 A at 240 V)",
				"from": "mg1_bus",
				"to": "pcc",
				"conductors": [
					_conductor(data, "ac_line", 12, feeder_current, true, "conn_tie_l"),
					_conductor(data, "ac_neutral", 12, feeder_current, true, "conn_tie_n"),
					_conductor(data, "ac_pe", 12, 0.0, false, "conn_tie_pe"),
				],
			},
			_data_cable(data, "data_ctrl_inv", "Ethernet data cable (controller to inverter)", "ethernet", "controller", "inverter"),
			_data_cable(data, "data_inv_bat", "CAN data cable (inverter to battery BMS)", "can", "inverter", "battery"),
			_data_cable(data, "data_inv_pcc", "RS-485 data cable (inverter to smart meter)", "rs485", "inverter", "pcc"),
			_data_cable(data, "data_ctrl_relay", "Ethernet data cable (controller to House 1 relay)", "ethernet", "controller", "h1"),
		],
		"steps": [
			{
				"action": "route",
				"cable": "house_feeder",
				"source": "h1",
				"target": "mg1_bus",
				"instruction": "Drag the three-conductor feeder cable from House 1 to the Microgrid 1 node.",
				"term": "Microgrid",
			},
			{
				"action": "connect",
				"connector": "conn_mg_l",
				"instruction": "Tap the line (L) 5-port lever connector: seat House 1's line conductor and close the lever. Houses 2 and 3 are already waiting in the other ports.",
				"term": "Port",
			},
			{
				"action": "connect",
				"connector": "conn_mg_n",
				"instruction": "Tap the neutral (N) 5-port lever connector and close its lever.",
				"term": "Port",
			},
			{
				"action": "connect",
				"connector": "conn_mg_pe",
				"instruction": "Tap the protective earth (PE) 5-port lever connector and close its lever.",
				"term": "Grounding",
			},
			{
				"action": "route",
				"cable": "tie_feeder",
				"source": "mg1_bus",
				"target": "pcc",
				"instruction": "Drag the bundled three-conductor feeder from Microgrid 1 to the grid-tie point of common coupling.",
				"term": "PCC",
			},
			{
				"action": "connect_group",
				"connectors": ["conn_tie_l", "conn_tie_n", "conn_tie_pe"],
				"instruction": "Tap any grid-tie splice: line, neutral and protective earth seat one by one and each lever closes.",
				"term": "Lever connector",
			},
			{
				"action": "route",
				"cable": "data_ctrl_inv",
				"source": "controller",
				"target": "inverter",
				"instruction": "Drag the Ethernet cable from the microgrid controller to the hybrid inverter. It carries status, setpoints and capacity limits, not power.",
				"term": "Ethernet (RJ45)",
			},
			{
				"action": "route",
				"cable": "data_inv_bat",
				"source": "inverter",
				"target": "battery",
				"instruction": "Drag the CAN cable from the inverter to the battery BMS: it reports state of charge and charge/discharge current limits.",
				"term": "CAN bus",
			},
			{
				"action": "route",
				"cable": "data_inv_pcc",
				"source": "inverter",
				"target": "pcc",
				"instruction": "Drag the RS-485 cable from the inverter to the smart meter at the PCC for grid power, voltage and frequency.",
				"term": "RS-485",
			},
			{
				"action": "route",
				"cable": "data_ctrl_relay",
				"source": "controller",
				"target": "h1",
				"instruction": "Drag the second Ethernet cable from the controller to House 1's smart load relay so it can connect or curtail the house.",
				"term": "Ethernet (RJ45)",
			},
			{
				"action": "switch",
				"switch": "pcc",
				"on": true,
				"instruction": "Tap the grid-tie point of common coupling to close it. Microgrid 1 is now tied to the utility grid.",
				"term": "Grid",
			},
		],
		"snow_zones": [
			_zone("z_mg1", [20, 316, 680, 40], 1.0, 15000.0),
			_zone("z_mg2", [20, 482, 680, 40], 1.0, 15000.0),
			_zone("z_mg3", [20, 646, 680, 40], 1.0, 15000.0),
		],
	}


# ---------------------------------------------------------------- Deep modes

static func deep_panel(data: RefCounted) -> Dictionary:
	var imp := _imp(data)
	return {
		"id": "deep_panel",
		"title": "Deep Solar Panel",
		"phase_label": "DEEP WIRING - ONE PANEL",
		"difficulty": "deep",
		"subtitle": "One panel, both leads, both splices, one isolator.",
		"intro_text": "A 400 W PV module has a positive (red) and a negative (black) lead. Wire both into their own 2-port lever connectors, then close the DC isolator. Check the strip length (%d mm) and keep polarity straight." % int(float(_connector_rating(data, 2).get("strip_length_mm", 11.0))),
		"real_world": "Panel leads come with factory PV cable couplers keyed + to -. A DC isolator is mounted near the inverter so the string can be de-energised before service.",
		"done_text": "One panel wired: 31 V at 13 A, polarity checked at both splices, DC isolator closed. Snow is melting.",
		"power_w": float(_panel(data).get("watts", 400.0)),
		"grid_present": true,
		"nodes": [
			_panel_node("panel", "Solar panel\n400 W", 40, 70, 200, 230),
			_component_node("jbox", "component", "wall", "PV junction", 470, 90, 200, 140, "PV"),
			_connector_node(data, "conn_pos", "PV+ splice", 240, 360, 220, 90, 2, [_conductor(data, "pv_pos", 10, imp, false)]),
			_connector_node(data, "conn_neg", "PV- splice", 240, 500, 220, 90, 2, [_conductor(data, "pv_neg", 10, imp, false)]),
			_component_node("isolator", "switch", "isolator", "DC isolator", 470, 470, 200, 78, "Breaker", {"role": "switch"}),
		],
		"cables": [
			{
				"id": "panel_leads",
				"label": "Two-conductor PV lead cable (10 AWG)",
				"from": "panel",
				"to": "jbox",
				"conductors": [
					_conductor(data, "pv_pos", 10, imp, false, "conn_pos"),
					_conductor(data, "pv_neg", 10, imp, false, "conn_neg"),
				],
			},
		],
		"steps": [
			{
				"action": "route",
				"cable": "panel_leads",
				"source": "panel",
				"target": "jbox",
				"instruction": "Drag the bundled two-conductor PV lead cable from the panel to the PV junction.",
				"term": "Conductor",
			},
			{
				"action": "connect",
				"connector": "conn_pos",
				"instruction": "Tap the PV+ lever connector: open the lever, seat the red PV+ conductor, close the lever.",
				"term": "Polarity",
			},
			{
				"action": "connect",
				"connector": "conn_neg",
				"instruction": "Tap the PV- lever connector: seat the black PV- conductor in its own connector and close the lever.",
				"term": "Polarity",
			},
			{
				"action": "switch",
				"switch": "isolator",
				"on": true,
				"instruction": "Tap the DC isolator to close it, so the string can deliver power to the inverter.",
				"term": "Breaker",
			},
		],
		"snow_zones": [
			_zone("z_deep_panel", [20, 640, 680, 100], 1.0, 5000.0),
		],
	}


static func deep_heater(data: RefCounted) -> Dictionary:
	var heater := _heater(data)
	var current := float(heater.get("current_a", 12.5))
	var watts := float(heater.get("watts", 1500.0))
	return {
		"id": "deep_heater",
		"title": "Deep Heater Load",
		"phase_label": "DEEP WIRING - ONE AC LOAD",
		"difficulty": "deep",
		"subtitle": "Size the breaker, then wire line, neutral and earth.",
		"intro_text": "A %d V, %s heater draws %.1f A continuously. The 125%% continuous-load rule needs %.1f A of capacity, so the wire is 12 AWG (25 A ampacity). Choose the breaker that is at least %.1f A but does not exceed 25 A." % [int(float(heater.get("voltage_v", 120.0))), Units.format_power(watts), current, current * 1.25, current * 1.25],
		"real_world": "Breakers protect the wire, not the load: 12 AWG copper is good for 25 A, so the 20 A breaker trips before the wire overheats. The protective earth bonds the heater's metal case.",
		"done_text": "Heater circuit complete: 12 AWG wire, 20 A breaker, protective earth bonded at both ends. %s of heat is melting the snow." % Units.format_power(watts),
		"power_w": watts,
		"grid_present": true,
		"nodes": [
			_component_node("ac_breaker", "breaker", "breaker", "AC breaker\n(open)", 30, 70, 220, 130, "Breaker", {"role": "breaker", "rating_a": 20.0}),
			_component_node("heater", "component", "heater", "Heater\n120 V 1.5 kW", 470, 70, 210, 150, "Heater"),
			_connector_node(data, "conn_l", "L splice", 40, 360, 170, 86, 2, [_conductor(data, "ac_line", 12, current, true)]),
			_connector_node(data, "conn_n", "N splice", 220, 360, 170, 86, 2, [_conductor(data, "ac_neutral", 12, current, true)]),
			_connector_node(data, "conn_pe", "PE splice", 400, 360, 170, 86, 2, [_conductor(data, "ac_pe", 12, 0.0, false)]),
		],
		"cables": [
			{
				"id": "heater_cable",
				"label": "AC heater cable (3 x 12 AWG: L, N, PE)",
				"from": "ac_breaker",
				"to": "heater",
				"conductors": [
					_conductor(data, "ac_line", 12, current, true, "conn_l"),
					_conductor(data, "ac_neutral", 12, current, true, "conn_n"),
					_conductor(data, "ac_pe", 12, 0.0, false, "conn_pe"),
				],
			},
		],
		"steps": [
			{
				"action": "breaker",
				"breaker": "ac_breaker",
				"options": [15, 20, 30],
				"wire_ampacity_a": 25.0,
				"load_current_a": current,
				"continuous": true,
				"instruction": "Choose 15 A, 20 A or 30 A: cover %.1f A after the 125%% margin, within 25 A wire." % (current * 1.25),
				"term": "Breaker",
			},
			{
				"action": "route",
				"cable": "heater_cable",
				"source": "ac_breaker",
				"target": "heater",
				"instruction": "Drag the three-conductor AC cable from the breaker to the heater.",
				"term": "Conductor",
			},
			{
				"action": "connect_group",
				"connectors": ["conn_l", "conn_n", "conn_pe"],
				"instruction": "Tap any AC splice: line, neutral and protective earth seat one by one into their own connectors and each lever closes.",
				"term": "Lever connector",
			},
			{
				"action": "switch",
				"switch": "ac_breaker",
				"on": true,
				"rating_a": 20.0,
				"wire_ampacity_a": 25.0,
				"load_current_a": current,
				"continuous": true,
				"instruction": "Tap the breaker to switch the heater circuit on.",
				"term": "Breaker",
			},
		],
		"snow_zones": [
			_zone("z_deep_heater", [20, 600, 680, 130], 1.0, 12000.0),
		],
	}


static func deep_house(data: RefCounted) -> Dictionary:
	var base := house_backup(data)
	var imp := _imp(data)
	var heater_current := float(_heater(data).get("current_a", 12.5))
	var battery_current := 30.0
	var nodes: Array = [
		_panel_node("p1", "Panel 1\n400 W", 20, 20, 140, 140),
		_panel_node("p2", "Panel 2\n400 W", 175, 20, 140, 140),
		_panel_node("p3", "Panel 3\n400 W", 330, 20, 140, 140),
		_component_node("inverter", "component", "inverter", "Hybrid inverter", 545, 20, 160, 140, "Hybrid inverter"),
		_component_node("isolator", "switch", "isolator", "DC isolator", 555, 180, 150, 64, "Breaker", {"role": "switch"}),
		_component_node("battery", "component", "battery", "Battery 51.2 V", 25, 285, 170, 100, "Battery"),
		_component_node("heater", "component", "heater", "Heater\n120 V 1.5 kW", 565, 420, 145, 140, "Heater"),
		_connector_node(data, "conn_dc_pos", "DC+ splice", 170, 185, 150, 66, 2, [_conductor(data, "pv_pos", 10, imp, false)]),
		_connector_node(data, "conn_dc_neg", "DC- splice", 340, 185, 150, 66, 2, [_conductor(data, "pv_neg", 10, imp, false)]),
		_connector_node(data, "conn_bat_pos", "BAT+ splice", 230, 290, 120, 64, 2, [_conductor(data, "bat_pos", 8, battery_current, false)]),
		_connector_node(data, "conn_bat_neg", "BAT- splice", 365, 290, 120, 64, 2, [_conductor(data, "bat_neg", 8, battery_current, false)]),
		_component_node("ac_breaker", "breaker", "breaker", "AC breaker", 20, 430, 120, 64, "Breaker", {"role": "breaker", "rating_a": 20.0}),
		_connector_node(data, "conn_ac_l", "L splice", 150, 430, 130, 64, 2, [_conductor(data, "ac_line", 12, heater_current, true)]),
		_connector_node(data, "conn_ac_n", "N splice", 290, 430, 130, 64, 2, [_conductor(data, "ac_neutral", 12, heater_current, true)]),
		_connector_node(data, "conn_ac_pe", "PE splice", 430, 430, 130, 64, 2, [_conductor(data, "ac_pe", 12, 0.0, false)]),
	]
	var cables: Array = (base["cables"] as Array).duplicate(true)
	var steps: Array = [
		(base["steps"] as Array)[0],
		(base["steps"] as Array)[1],
		(base["steps"] as Array)[2],
		(base["steps"] as Array)[3],
		(base["steps"] as Array)[4],
		{
			"action": "switch",
			"switch": "isolator",
			"on": true,
			"instruction": "Tap the DC isolator to close it, connecting the 3-panel string to the hybrid inverter.",
			"term": "Breaker",
		},
		(base["steps"] as Array)[5],
		(base["steps"] as Array)[6],
		(base["steps"] as Array)[7],
		{
			"action": "breaker",
			"breaker": "ac_breaker",
			"options": [15, 20, 30],
			"wire_ampacity_a": 25.0,
			"load_current_a": heater_current,
			"continuous": true,
			"instruction": "Choose 15, 20 or 30 A: cover %.1f A after 125%% margin, within 12 AWG's 25 A." % (heater_current * 1.25),
			"term": "Breaker",
		},
		(base["steps"] as Array)[8],
		{
			"action": "connect_group",
			"connectors": ["conn_ac_l", "conn_ac_n", "conn_ac_pe"],
			"instruction": "Tap any AC splice: line, neutral and protective earth seat one by one and each lever closes.",
			"term": "Lever connector",
		},
		{
			"action": "switch",
			"switch": "ac_breaker",
			"on": true,
			"rating_a": 20.0,
			"wire_ampacity_a": 25.0,
			"load_current_a": heater_current,
			"continuous": true,
			"instruction": "Tap the breaker to switch the heater circuit on.",
			"term": "Breaker",
		},
	]
	return {
		"id": "deep_house",
		"title": "Complete House Backup",
		"phase_label": "DEEP WIRING - COMPLETE HOUSE BACKUP",
		"difficulty": "deep",
		"subtitle": "Complete single-line: string, inverter, battery, breaker, AC load.",
		"intro_text": "Wire a complete house backup from end to end: three panels in series, the DC isolator, the hybrid inverter, the battery, a correctly sized AC breaker and the heater with line, neutral and protective earth.",
		"real_world": "A hybrid inverter has separate PV DC inputs, battery terminals and an AC output, each labelled. Real installs add a DC isolator, an AC breaker and a bonded earth on every circuit.",
		"done_text": "House backup complete: string, isolation, inverter, battery, breaker and grounded AC load all check out. Snow is melting.",
		"power_w": 1200.0,
		"grid_present": true,
		"nodes": nodes,
		"cables": cables,
		"steps": steps,
		"snow_zones": [
			_zone("z_deep_house", [20, 600, 680, 140], 1.0, 15000.0),
		],
	}


static func deep_microgrid(data: RefCounted) -> Dictionary:
	var feeder_current := 15.0
	var prew_l := _conductor(data, "ac_line", 12, feeder_current, true)
	var prew_n := _conductor(data, "ac_neutral", 12, feeder_current, true)
	var prew_pe := _conductor(data, "ac_pe", 12, 0.0, false)
	var nodes: Array = [
		_component_node("h1", "component", "house", "House 1", 20, 14, 112, 100, "Microgrid", {"house_breaker": "br_h1"}),
		_component_node("h2", "component", "house", "House 2", 140, 14, 112, 100, "Microgrid", {"house_breaker": "br_h2"}),
		_component_node("h3", "component", "house", "House 3", 260, 14, 112, 100, "Microgrid", {"house_breaker": "br_h3"}),
		_component_node("mg_bus", "component", "microgrid", "Microgrid", 500, 18, 190, 88, "Microgrid"),
		_component_node("br_h1", "breaker", "breaker", "House 1\nbreaker", 20, 138, 112, 64, "Breaker", {"role": "breaker", "rating_a": 20.0}),
		_component_node("br_h2", "breaker", "breaker", "House 2\nbreaker", 140, 138, 112, 64, "Breaker", {"role": "breaker", "rating_a": 20.0}),
		_component_node("br_h3", "breaker", "breaker", "House 3\nbreaker", 260, 138, 112, 64, "Breaker", {"role": "breaker", "rating_a": 20.0}),
		_component_node("pcc", "pcc", "pcc", "Grid tie (PCC)\nclosed", 500, 134, 190, 72, "PCC", {"role": "pcc", "data_ports": {"rs485": 1}}),
		_component_node("transfer", "switch", "transfer", "Transfer switch", 500, 232, 190, 66, "Islanding", {"role": "transfer", "data_ports": {"ethernet": 1}}),
		_connector_node(data, "conn_tie_l", "Tie L", 25, 340, 200, 64, 2, [prew_l]),
		_connector_node(data, "conn_tie_n", "Tie N", 250, 340, 200, 64, 2, [prew_n]),
		_connector_node(data, "conn_tie_pe", "Tie PE", 475, 340, 210, 64, 2, [prew_pe]),
	]
	nodes.append_array(_data_layer_nodes())
	return {
		"id": "deep_microgrid",
		"title": "Deep Microgrid",
		"phase_label": "DEEP WIRING - ISLANDING",
		"difficulty": "deep",
		"subtitle": "A grid outage: keep three houses running safely.",
		"intro_text": "The utility grid has just failed. Close each house breaker, route the feeder to the point of common coupling, add the controller's data links, open the PCC so nothing energizes the dead grid, and switch to islanded mode.",
		"real_world": "During an outage a transfer switch disconnects the grid at the PCC and feeds the building from its own source, preventing back-feed. Low-voltage data links carry power and battery limits and command the switch.",
		"done_text": "Islanded and stable: three houses stay powered and snow melts while the data layer reports 60.0 Hz and the battery limit.",
		"telemetry": "PV 3.6 kW · Load 3 x 1.5 kW · Grid 0 W (outage) · Battery 82% · 50 A charge limit · Islanded 60.0 Hz",
		"power_w": 3600.0,
		"grid_present": false,
		"initial_switches": {"pcc": true},
		"board_size": [720, 970],
		"nodes": nodes,
		"cables": [
			{
				"id": "tie_feeder",
				"label": "Microgrid feeder to PCC (3 x 12 AWG, ~15 A)",
				"from": "mg_bus",
				"to": "pcc",
				"conductors": [
					_conductor(data, "ac_line", 12, feeder_current, true, "conn_tie_l"),
					_conductor(data, "ac_neutral", 12, feeder_current, true, "conn_tie_n"),
					_conductor(data, "ac_pe", 12, 0.0, false, "conn_tie_pe"),
				],
			},
			_data_cable(data, "data_ctrl_inv", "Ethernet data cable (controller to inverter)", "ethernet", "controller", "inverter"),
			_data_cable(data, "data_inv_bat", "CAN data cable (inverter to battery BMS)", "can", "inverter", "battery"),
			_data_cable(data, "data_inv_pcc", "RS-485 data cable (inverter to smart meter)", "rs485", "inverter", "pcc"),
			_data_cable(data, "data_ctrl_transfer", "Ethernet data cable (controller to transfer switch)", "ethernet", "controller", "transfer"),
		],
		"steps": [
			{
				"action": "switch",
				"switch": "br_h1",
				"on": true,
				"rating_a": 20.0,
				"wire_ampacity_a": 25.0,
				"load_current_a": 12.5,
				"continuous": true,
				"instruction": "Tap the House 1 breaker to connect House 1 to the microgrid node.",
				"term": "Breaker",
			},
			{
				"action": "switch",
				"switch": "br_h2",
				"on": true,
				"rating_a": 20.0,
				"wire_ampacity_a": 25.0,
				"load_current_a": 12.5,
				"continuous": true,
				"instruction": "Tap the House 2 breaker to connect House 2 to the microgrid node.",
				"term": "Breaker",
			},
			{
				"action": "switch",
				"switch": "br_h3",
				"on": true,
				"rating_a": 20.0,
				"wire_ampacity_a": 25.0,
				"load_current_a": 12.5,
				"continuous": true,
				"instruction": "Tap the House 3 breaker to connect House 3 to the microgrid node.",
				"term": "Breaker",
			},
			{
				"action": "route",
				"cable": "tie_feeder",
				"source": "mg_bus",
				"target": "pcc",
				"instruction": "Drag the bundled three-conductor feeder from the microgrid node to the grid-tie point of common coupling.",
				"term": "PCC",
			},
			{
				"action": "connect_group",
				"connectors": ["conn_tie_l", "conn_tie_n", "conn_tie_pe"],
				"instruction": "Tap any tie splice: line, neutral and protective earth seat one by one and each lever closes.",
				"term": "Lever connector",
			},
			{
				"action": "route",
				"cable": "data_ctrl_inv",
				"source": "controller",
				"target": "inverter",
				"instruction": "Drag the Ethernet cable from the microgrid controller to the hybrid inverter. It carries status, setpoints and capacity limits, not power.",
				"term": "Ethernet (RJ45)",
			},
			{
				"action": "route",
				"cable": "data_inv_bat",
				"source": "inverter",
				"target": "battery",
				"instruction": "Drag the CAN cable from the inverter to the battery BMS: it reports state of charge and charge/discharge current limits.",
				"term": "CAN bus",
			},
			{
				"action": "route",
				"cable": "data_inv_pcc",
				"source": "inverter",
				"target": "pcc",
				"instruction": "Drag the RS-485 cable from the inverter to the smart meter at the PCC for grid power, voltage and frequency.",
				"term": "RS-485",
			},
			{
				"action": "route",
				"cable": "data_ctrl_transfer",
				"source": "controller",
				"target": "transfer",
				"instruction": "Drag the second Ethernet cable from the controller to the transfer switch so the controller can command islanded mode.",
				"term": "Ethernet (RJ45)",
			},
			{
				"action": "switch",
				"switch": "pcc",
				"on": false,
				"instruction": "The utility grid is dead. Tap the grid-tie point of common coupling to OPEN it. Never export into a dead grid: that is accidental islanding.",
				"term": "Islanding",
			},
			{
				"action": "switch",
				"switch": "transfer",
				"on": true,
				"instruction": "Tap the transfer switch to run the microgrid in islanded mode, powering the three houses from their own panels and batteries.",
				"term": "Islanding",
			},
		],
		"snow_zones": [
			_zone("z_deep_mg", [20, 470, 680, 210], 1.0, 30000.0),
		],
	}
