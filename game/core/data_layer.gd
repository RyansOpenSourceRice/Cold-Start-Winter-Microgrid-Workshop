extends RefCounted
## Engine-free rules for the low-voltage data layer of a microgrid.
## Data cables carry measurements, capacity limits and commands only; they never
## carry AC or DC load current and never land on power terminals or lever connectors.

const MEDIA := {
	"ethernet": {
		"id": "ethernet",
		"name": "Ethernet (RJ45)",
		"short_name": "Ethernet",
		"tag": "ETH",
		"colour_hex": "#35b6c9",
		"term": "Ethernet (RJ45)",
	},
	"rs485": {
		"id": "rs485",
		"name": "RS-485 (Modbus RTU)",
		"short_name": "RS-485",
		"tag": "RS-485",
		"colour_hex": "#6b8cff",
		"term": "RS-485",
	},
	"can": {
		"id": "can",
		"name": "CAN bus",
		"short_name": "CAN",
		"tag": "CAN",
		"colour_hex": "#b07cff",
		"term": "CAN bus",
	},
}


static func _ok() -> Dictionary:
	return {"ok": true, "code": "", "message": "", "term": ""}


static func _fail(code: String, message: String, term: String) -> Dictionary:
	return {"ok": false, "code": code, "message": message, "term": term}


static func media_spec(id: String) -> Dictionary:
	return (MEDIA.get(id, {}) as Dictionary).duplicate(true)


static func is_data_cable(cable: Dictionary) -> bool:
	return str(cable.get("data_media", "")) != ""


static func port_tags(data_ports: Dictionary) -> Array:
	var out: Array = []
	for media_id in data_ports:
		var spec := media_spec(str(media_id))
		if spec.is_empty():
			continue
		out.append({
			"media": str(media_id),
			"tag": str(spec.get("tag", media_id)),
			"name": str(spec.get("name", media_id)),
			"colour_hex": str(spec.get("colour_hex", "#35b6c9")),
			"count": int(data_ports[media_id]),
		})
	return out


## Counts how many routed data links already occupy each node's ports.
static func used_ports(routed: Dictionary, cables: Array, nodes: Dictionary) -> Dictionary:
	var used: Dictionary = {}
	for raw in cables:
		var cable: Dictionary = raw
		if not is_data_cable(cable):
			continue
		if not bool(routed.get(str(cable.get("id", "")), false)):
			continue
		var media_id := str(cable.get("data_media", ""))
		for key in ["from", "to"]:
			var node_id := str(cable.get(key, ""))
			if not nodes.has(node_id):
				continue
			if not used.has(node_id):
				used[node_id] = {}
			used[node_id][media_id] = int(used[node_id].get(media_id, 0)) + 1
	return used


## Validates one data cable end to end. Returns the same dictionary shape as
## Electrical checks so WorkshopState can surface one consistent error path.
static func validate_link(cable: Dictionary, source_id: String, target_id: String, routed: Dictionary, all_cables: Array, nodes: Dictionary) -> Dictionary:
	var media_id := str(cable.get("data_media", ""))
	var spec := media_spec(media_id)
	if spec.is_empty():
		return _fail("unknown_data_media", "That data cable has no supported media type.", "Data link")
	var media_name := str(spec.get("name", media_id))
	var term := str(spec.get("term", media_name))
	var source_node: Dictionary = nodes.get(source_id, {})
	var target_node: Dictionary = nodes.get(target_id, {})
	if source_node.is_empty():
		return _fail("no_data_source", "The data cable has no source component.", term)
	if target_node.is_empty():
		return _fail("wrong_target", "That is not where this data cable goes. Follow the yellow highlight.", term)
	# A data cable never lands on a lever connector or a bare power terminal.
	if str(target_node.get("kind", "")) == "connector" or target_node.has("prewired"):
		return _fail(
			"data_not_power",
			"%s is a low-voltage data cable. It carries measurements and commands, not AC or DC power; plug it into a data jack, never into a lever connector or power terminal." % media_name,
			term
		)
	var source_ports: Dictionary = source_node.get("data_ports", {})
	var target_ports: Dictionary = target_node.get("data_ports", {})
	if not source_ports.has(media_id):
		return _fail(
			"source_data_media_mismatch",
			"%s needs a %s port on the source component. Use the matching data lead." % [media_name, media_name],
			term
		)
	if target_ports.is_empty():
		return _fail(
			"data_not_power",
			"%s cannot land on %s: that component has power terminals but no %s data port. Data stays on the separate low-voltage data layer." % [media_name, str(target_node.get("label", "that component")).replace("\n", " "), media_name],
			term
		)
	if not target_ports.has(media_id):
		var available: Array = []
		for other in port_tags(target_ports):
			available.append(str((other as Dictionary).get("name", "")))
		return _fail(
			"wrong_data_media",
			"%s needs a %s data port. %s offers %s." % [media_name, media_name, str(target_node.get("label", "the target")).replace("\n", " "), ", ".join(available)],
			term
		)
	var used := used_ports(routed, all_cables, nodes)
	var source_used := int((used.get(source_id, {}) as Dictionary).get(media_id, 0))
	var target_used := int((used.get(target_id, {}) as Dictionary).get(media_id, 0))
	if source_used >= int(source_ports.get(media_id, 0)):
		return _fail("data_port_full", "Every %s port on %s is already used. One cable per data jack." % [media_name, str(source_node.get("label", "the source")).replace("\n", " ")], term)
	if target_used >= int(target_ports.get(media_id, 0)):
		return _fail("data_port_full", "Every %s port on %s is already used. One cable per data jack." % [media_name, str(target_node.get("label", "the target")).replace("\n", " ")], term)
	return _ok()
