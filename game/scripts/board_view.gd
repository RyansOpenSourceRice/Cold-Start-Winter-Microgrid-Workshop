extends Control
## Workshop canvas: draws components, wires, lever connectors, snow and highlights,
## and turns mouse/touch input into node taps or cable drag-and-drop.
## All rules live in WorkshopState; this script only visualises and forwards input.

signal node_clicked(node_id: String)
signal drag_dropped(from_node: String, to_node: String)
signal animation_finished()

const Electrical := preload("res://core/electrical.gd")
const ViewFrame := preload("res://core/view_frame.gd")
const LEVER_2_OPEN := preload("res://assets/hardware/lever_2_open.svg")
const LEVER_2_CLOSED := preload("res://assets/hardware/lever_2_closed.svg")
const LEVER_5_OPEN := preload("res://assets/hardware/lever_5_open.svg")
const LEVER_5_CLOSED := preload("res://assets/hardware/lever_5_closed.svg")

const DATA_FALLBACK := {
	"ethernet": {"tag": "ETH", "name": "Ethernet (RJ45)", "colour_hex": "#35b6c9", "term": "Ethernet (RJ45)"},
	"rs485": {"tag": "RS-485", "name": "RS-485 (Modbus RTU)", "colour_hex": "#6b8cff", "term": "RS-485"},
	"can": {"tag": "CAN", "name": "CAN bus", "colour_hex": "#b07cff", "term": "CAN bus"},
}

const COL_NIGHT := Color("#0b1220")
const COL_BOARD := Color("#0d1829")
const COL_PANEL := Color("#142033")
const COL_RAISED := Color("#1b2c45")
const COL_HAIRLINE := Color("#34557a")
const COL_ICE := Color("#9fc4e6")
const COL_SNOW := Color("#e7f0f9")
const COL_MUTED := Color("#8caed1")
const COL_LAMP := Color("#f7c948")
const COL_LEVER := Color("#e8a13c")
const COL_CHARCOAL := Color("#2b3442")
const COL_ERR_AMBER := Color("#e0a03a")

const ROLE_HEX := {
	"pv_pos": "#c94a3a",
	"pv_neg": "#3a4250",
	"bat_pos": "#c94a3a",
	"bat_neg": "#3a4250",
	"ac_line": "#252b36",
	"ac_neutral": "#e8eef5",
	"ac_pe": "#2f9e52",
}

const PULSE_PERIOD := 2.0
const HIT_MIN_SCREEN_PX := 88.0
const CAMERA_TWEEN_SPEED := 9.0
const RECENTER_RECT := Rect2(588, 12, 118, 40)

var state: RefCounted = null
var highlighted: Array = []
var active_nodes: Array = []
var armed_source: String = ""
var reduced_motion: bool = false
var input_enabled: bool = true

var _style_cache: Dictionary = {}
var _pulse_time: float = 0.0
var _press_node: String = ""
var _press_pos: Vector2 = Vector2.ZERO
var _drag_pos: Vector2 = Vector2.ZERO
var _is_pressing: bool = false
var _anim: Dictionary = {}
var _since_completed: float = 0.0
var _was_completed: bool = false
var _content_bounds: Rect2 = Rect2(0, 0, 720, 760)
var _visible_board_rect: Rect2 = Rect2(0, 0, 720, 760)
var _cam_offset: Vector2 = Vector2.ZERO
var _cam_zoom: float = 1.0
var _cam_target_offset: Vector2 = Vector2.ZERO
var _cam_target_zoom: float = 1.0
var _cam_auto_offset: Vector2 = Vector2.ZERO
var _cam_auto_zoom: float = 1.0
var _camera_ready: bool = false
var _manual_view: bool = false
var _panning: bool = false
var _pan_moved: float = 0.0
var _pan_last: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	set_process(true)


func set_state(p_state: RefCounted) -> void:
	state = p_state
	_anim = {}
	_armed_reset()
	_since_completed = 0.0
	_was_completed = state != null and state.completed
	active_nodes = []
	highlighted = []
	_content_bounds = _compute_content_bounds()
	_manual_view = false
	_panning = false
	_camera_ready = false
	_update_camera(true)
	queue_redraw()


func set_highlighted(nodes: Array) -> void:
	highlighted = nodes.duplicate()
	active_nodes = nodes.duplicate()
	_manual_view = false
	_panning = false
	_update_camera(false)
	queue_redraw()


func set_active_nodes(nodes: Array) -> void:
	active_nodes = nodes.duplicate()
	queue_redraw()


func set_armed(node_id: String) -> void:
	armed_source = node_id
	queue_redraw()


func _armed_reset() -> void:
	armed_source = ""
	_is_pressing = false
	_press_node = ""
	_panning = false


func set_reduced_motion(value: bool) -> void:
	reduced_motion = value
	if reduced_motion:
		_cam_offset = _cam_target_offset
		_cam_zoom = _cam_target_zoom
		queue_redraw()


func _view_size() -> Vector2:
	var s := size
	if s.x <= 0.0 or s.y <= 0.0:
		return Vector2(720, 760)
	return s


func _compute_content_bounds() -> Rect2:
	var board := Vector2(720, 760)
	if state != null:
		var declared: Array = state.level.get("board_size", [])
		if declared.size() >= 2:
			board = Vector2(maxf(float(declared[0]), 1.0), maxf(float(declared[1]), 1.0))
	return Rect2(Vector2.ZERO, board)


func _target_bounds() -> Rect2:
	if state == null or active_nodes.is_empty():
		return Rect2()
	var rects: Array = []
	for id in active_nodes:
		var n: Dictionary = state.node(str(id))
		if not n.is_empty():
			rects.append(_node_rect(n))
	return ViewFrame.bounds_of_rects(rects, Rect2())


func _update_camera(instant: bool) -> void:
	var frame := ViewFrame.fit(_view_size(), _content_bounds, _target_bounds())
	_cam_auto_offset = frame["offset"]
	_cam_auto_zoom = float(frame["zoom"])
	_cam_target_offset = _cam_auto_offset
	_cam_target_zoom = _cam_auto_zoom
	if instant or reduced_motion or not _camera_ready:
		_cam_offset = _cam_target_offset
		_cam_zoom = _cam_target_zoom
		_camera_ready = true
	queue_redraw()


func recenter() -> void:
	_manual_view = false
	_panning = false
	_update_camera(false)


func is_camera_settled() -> bool:
	return _cam_offset.distance_to(_cam_target_offset) < 0.5 and absf(_cam_zoom - _cam_target_zoom) < 0.005


## Board-local camera state for the browser E2E feed.
func camera_info() -> Dictionary:
	return {
		"offset_x": _cam_offset.x,
		"offset_y": _cam_offset.y,
		"zoom": _cam_zoom,
		"auto_offset_x": _cam_auto_offset.x,
		"auto_offset_y": _cam_auto_offset.y,
		"auto_zoom": _cam_auto_zoom,
		"recenter_visible": _show_recenter(),
		"recenter_x": RECENTER_RECT.position.x,
		"recenter_y": RECENTER_RECT.position.y,
		"recenter_w": RECENTER_RECT.size.x,
		"recenter_h": RECENTER_RECT.size.y,
	}


func _show_recenter() -> bool:
	return _manual_view and (_cam_offset.distance_to(_cam_auto_offset) > 1.0 or absf(_cam_zoom - _cam_auto_zoom) > 0.01)


func _to_board(view_pos: Vector2) -> Vector2:
	return (view_pos - _cam_offset) / maxf(_cam_zoom, 0.001)


func _to_view(board_pos: Vector2) -> Vector2:
	return board_pos * _cam_zoom + _cam_offset


func _can_pan() -> bool:
	var view := _view_size()
	var scaled := _content_bounds.size * _cam_zoom
	return scaled.x > view.x + 0.5 or scaled.y > view.y + 0.5


func _screen_rect(board_rect: Rect2) -> Rect2:
	return Rect2(board_rect.position * _cam_zoom + _cam_offset, board_rect.size * _cam_zoom)


## Visible active targets in board-local view coordinates (for the browser E2E feed).
func snapshot_targets() -> Array:
	var out: Array = []
	if state == null:
		return out
	for id in active_nodes:
		var n: Dictionary = state.node(str(id))
		if n.is_empty():
			continue
		var r := _screen_rect(_node_rect(n))
		out.append({"id": str(id), "x": r.position.x, "y": r.position.y, "w": r.size.x, "h": r.size.y})
	return out


## House nodes with status and board-local view rects (for the browser E2E feed).
func snapshot_houses() -> Array:
	var out: Array = []
	if state == null:
		return out
	for id in state.nodes:
		var n: Dictionary = state.nodes[str(id)]
		if str(n.get("subtype", "")) != "house":
			continue
		var r := _screen_rect(_node_rect(n))
		out.append({
			"id": str(id),
			"label": str(n.get("label", "")),
			"status": str(state.house_status(str(id))),
			"x": r.position.x,
			"y": r.position.y,
			"w": r.size.x,
			"h": r.size.y,
		})
	return out


func is_animating() -> bool:
	return not _anim.is_empty()


## Animate the lever opening, conductors seating one by one, and the lever closing.
## The logical state is already updated; this is cosmetic and skippable.
func play_seat_animation(connector_ids: Array, arriving_counts: Dictionary) -> void:
	var queue: Array = []
	for cid in connector_ids:
		var id := str(cid)
		queue.append({"connector": id, "arriving": int(arriving_counts.get(id, 0))})
	if queue.is_empty() or reduced_motion:
		animation_finished.emit()
		return
	_anim = {"queue": queue, "index": 0, "t": 0.0, "duration": _step_duration(queue[0])}
	queue_redraw()


func _step_duration(entry: Dictionary) -> float:
	var arriving := int(entry.get("arriving", 1))
	return clampf(0.35 + 0.42 * float(arriving), 0.7, 2.6)


func skip_animation() -> void:
	if _anim.is_empty():
		return
	_anim = {}
	queue_redraw()
	animation_finished.emit()


func _process(delta: float) -> void:
	_pulse_time += delta
	if _camera_ready:
		if reduced_motion:
			_cam_offset = _cam_target_offset
			_cam_zoom = _cam_target_zoom
		else:
			var t := clampf(delta * CAMERA_TWEEN_SPEED, 0.0, 1.0)
			_cam_offset = _cam_offset.lerp(_cam_target_offset, t)
			_cam_zoom = lerpf(_cam_zoom, _cam_target_zoom, t)
	if state != null:
		if state.completed and not _was_completed:
			_was_completed = true
			_since_completed = 0.0
		if state.completed:
			_since_completed += delta
	if not _anim.is_empty():
		_anim["t"] = float(_anim["t"]) + delta
		var queue: Array = _anim["queue"]
		var index := int(_anim["index"])
		if float(_anim["t"]) >= float(_anim["duration"]):
			index += 1
			if index >= queue.size():
				_anim = {}
				queue_redraw()
				animation_finished.emit()
				return
			_anim["index"] = index
			_anim["t"] = 0.0
			_anim["duration"] = _step_duration(queue[index])
	queue_redraw()


# ------------------------------------------------------------------ geometry

func _node_rect(node: Dictionary) -> Rect2:
	var r: Array = node.get("rect", [0, 0, 100, 100])
	return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))


func _center(node: Dictionary) -> Vector2:
	return _node_rect(node).get_center()


func _hit_rect(node: Dictionary) -> Rect2:
	var r := _node_rect(node).grow(6.0)
	var min_size := HIT_MIN_SCREEN_PX / maxf(_cam_zoom, 0.001)
	if r.size.x < min_size:
		r = r.grow_individual((min_size - r.size.x) * 0.5, 0, (min_size - r.size.x) * 0.5, 0)
	if r.size.y < min_size:
		r = r.grow_individual(0, (min_size - r.size.y) * 0.5, 0, (min_size - r.size.y) * 0.5)
	return r


func _edge_point(rect: Rect2, toward: Vector2) -> Vector2:
	var c := rect.get_center()
	var d := toward - c
	if d.length() < 0.001:
		return c
	var half := rect.size * 0.5
	var tx := INF
	var ty := INF
	if absf(d.x) > 0.0001:
		tx = half.x / absf(d.x)
	if absf(d.y) > 0.0001:
		ty = half.y / absf(d.y)
	return c + d * minf(tx, ty)


func _node_at(point: Vector2) -> String:
	if state == null or active_nodes.is_empty():
		return ""
	var ids: Array = active_nodes.duplicate()
	ids.reverse()
	for raw_id in ids:
		var id := str(raw_id)
		var node: Dictionary = state.node(id)
		if node.is_empty():
			continue
		if _hit_rect(node).has_point(point):
			return id
	return ""


func _anchor_for(node_id: String, toward: Vector2) -> Vector2:
	if state == null:
		return Vector2.ZERO
	var node: Dictionary = state.node(node_id)
	if node.is_empty():
		return Vector2.ZERO
	return _edge_point(_node_rect(node), toward)


# ------------------------------------------------------------------ input

func _gui_input(event: InputEvent) -> void:
	if not input_enabled or state == null:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if mb.pressed:
				var factor := 1.1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1
				var new_zoom := clampf(_cam_zoom * factor, ViewFrame.DEFAULT_MIN_ZOOM, ViewFrame.DEFAULT_MAX_ZOOM)
				if absf(new_zoom - _cam_zoom) > 0.001:
					var before := _to_board(mb.position)
					_cam_zoom = new_zoom
					_cam_offset = ViewFrame.clamp_offset(_view_size(), _content_bounds, _cam_zoom, mb.position - before * _cam_zoom)
					_cam_target_offset = _cam_offset
					_cam_target_zoom = _cam_zoom
					_manual_view = true
					queue_redraw()
				accept_event()
			return
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			if _show_recenter() and RECENTER_RECT.has_point(mb.position):
				recenter()
				accept_event()
				return
			_press_pos = mb.position
			_drag_pos = mb.position
			_press_node = _node_at(_to_board(mb.position))
			_is_pressing = _press_node != ""
			_panning = false
			if _press_node == "" and _can_pan():
				_panning = true
				_pan_moved = 0.0
				_pan_last = mb.position
			accept_event()
		elif _panning:
			_panning = false
			_is_pressing = false
			if _pan_moved > 8.0:
				_manual_view = true
				_cam_target_offset = _cam_offset
				_cam_target_zoom = _cam_zoom
			accept_event()
		elif _is_pressing:
			_is_pressing = false
			_drag_pos = mb.position
			var release_node := _node_at(_to_board(mb.position))
			var moved := _press_pos.distance_to(mb.position)
			if release_node != "" and release_node == _press_node and moved < 28.0:
				node_clicked.emit(_press_node)
			elif release_node != "" and release_node != _press_node and moved >= 28.0:
				drag_dropped.emit(_press_node, release_node)
			_press_node = ""
			accept_event()
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _panning:
			var delta := motion.position - _pan_last
			_pan_last = motion.position
			_pan_moved += delta.length()
			_cam_offset = ViewFrame.clamp_offset(_view_size(), _content_bounds, _cam_zoom, _cam_offset + delta)
			_cam_target_offset = _cam_offset
			_cam_target_zoom = _cam_zoom
			queue_redraw()
			accept_event()
		elif _is_pressing:
			_drag_pos = motion.position
			accept_event()


func _in_animation_before(connector_id: String) -> bool:
	if _anim.is_empty():
		return false
	var queue: Array = _anim["queue"]
	var index := int(_anim["index"])
	for i in range(index + 1, queue.size()):
		if str((queue[i] as Dictionary).get("connector", "")) == connector_id:
			return true
	return false


# ------------------------------------------------------------------ drawing helpers

func _rrect(r: Rect2, color: Color, radius: int = 12, border: Color = Color(0, 0, 0, 0), border_w: int = 0, draw_center: bool = true) -> void:
	var key := "%s|%d|%s|%d|%s" % [color.to_html(), radius, border.to_html(), border_w, str(draw_center)]
	var sb: StyleBoxFlat = _style_cache.get(key)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = color
		sb.set_corner_radius_all(radius)
		sb.border_color = border
		sb.set_border_width_all(border_w)
		sb.draw_center = draw_center
		if draw_center:
			sb.anti_aliasing = true
		_style_cache[key] = sb
	draw_style_box(sb, r)


func _text_in(r: Rect2, text: String, font_size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_CENTER, max_lines: int = 4) -> void:
	var font := get_theme_default_font()
	draw_multiline_string(font, Vector2(r.position.x, r.position.y + float(font_size)), text, align, r.size.x, font_size, max_lines, color)


func _text_at(pos: Vector2, text: String, font_size: int, color: Color) -> void:
	var font := get_theme_default_font()
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _text_centered(r: Rect2, text: String, font_size: int, color: Color) -> void:
	var font := get_theme_default_font()
	var asc := font.get_ascent(font_size)
	var desc := font.get_descent(font_size)
	var baseline := r.position.y + (r.size.y + asc - desc) * 0.5
	draw_string(font, Vector2(r.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, font_size, color)


func _text_width(text: String, font_size: int) -> float:
	var font := get_theme_default_font()
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _wire_px(gauge: int) -> float:
	if gauge >= 14:
		return 4.0
	if gauge >= 12:
		return 5.0
	if gauge >= 10:
		return 6.0
	if gauge >= 8:
		return 8.0
	if gauge >= 6:
		return 10.0
	if gauge >= 4:
		return 12.0
	return 14.0


func _wire_line(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	var under := Color(0.78, 0.86, 0.94, 0.32) if color.get_luminance() < 0.45 else Color(0.02, 0.03, 0.05, 0.5)
	draw_line(a, b, under, width + 3.0, true)
	draw_line(a, b, color, width, true)


func _draw_bundle(a: Vector2, b: Vector2, conductors: Array, single: bool) -> void:
	if single and conductors.size() == 1:
		var c0: Dictionary = conductors[0]
		_wire_line(a, b, Color(str(c0.get("colour_hex", "#8899aa"))), _wire_px(int(c0.get("gauge_awg", 10))) + 1.0)
		return
	var width := 16.0
	draw_line(a, b, Color("#5b7391"), width + 5.0, true)
	draw_line(a, b, Color("#1a2433"), width, true)
	var d := b - a
	if d.length() < 1.0:
		return
	var dir := d.normalized()
	var normal := Vector2(-dir.y, dir.x)
	var n := maxi(conductors.size(), 1)
	for i in conductors.size():
		var c: Dictionary = conductors[i]
		var col := Color(str(c.get("colour_hex", "#8899aa")))
		var offset := (float(i) - float(n - 1) * 0.5) * 3.2
		var mid := a + d * 0.5 + normal * offset
		draw_line(mid - dir * 22.0, mid + dir * 22.0, col, 2.6, true)
		var mid2 := a + d * 0.22 + normal * offset
		draw_line(mid2 - dir * 10.0, mid2 + dir * 10.0, col, 2.2, true)


# ------------------------------------------------------------------ main draw

func _draw() -> void:
	var view := _view_size()
	draw_rect(Rect2(Vector2.ZERO, view), COL_BOARD)
	if state == null:
		return
	_visible_board_rect = Rect2(-_cam_offset / maxf(_cam_zoom, 0.001), view / maxf(_cam_zoom, 0.001)).grow(90.0)
	draw_set_transform(_cam_offset, 0.0, Vector2(_cam_zoom, _cam_zoom))
	_draw_snow()
	_draw_wires()
	_draw_static_hints()
	_draw_nodes()
	_draw_highlights()
	_draw_drag()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _show_recenter():
		_rrect(RECENTER_RECT, Color(COL_RAISED, 0.96), 10, Color(COL_LAMP, 0.9), 2)
		_text_centered(RECENTER_RECT, "Recenter", 16, COL_SNOW)


func _draw_snow() -> void:
	var zones: Array = state.snow_zones
	var level_zones: Array = state.level.get("snow_zones", [])
	for i in zones.size():
		var zone: Dictionary = zones[i]
		var lz: Dictionary = level_zones[i]
		var rect_arr: Array = lz.get("rect", [20, 660, 680, 80])
		var r := Rect2(float(rect_arr[0]), float(rect_arr[1]), float(rect_arr[2]), float(rect_arr[3]))
		if not _visible_board_rect.intersects(r.grow(20.0)):
			continue
		var cover := clampf(float(zone.get("cover", 0.0)), 0.0, 1.0)
		_rrect(r, Color("#1a2a3d"), 10, Color("#2c4462"), 2)
		if cover > 0.005:
			var h := maxf(r.size.y * cover, 6.0)
			var sr := Rect2(r.position.x + 2.0, r.position.y + r.size.y - h, r.size.x - 4.0, h)
			_rrect(sr, COL_SNOW, 8)
			if h >= 26.0:
				_text_in(Rect2(r.position.x, r.position.y + r.size.y - h + (h - 22.0) * 0.5, r.size.x, 24.0), "Snow %d%%" % int(round(cover * 100.0)), 20, COL_NIGHT)
		else:
			_text_in(Rect2(r.position.x, r.position.y + r.size.y - 28.0, r.size.x, 24.0), "Thawed", 20, COL_ICE)


func _draw_wires() -> void:
	var routed: Dictionary = state.routed
	for cable in state.level.get("cables", []):
		var cd: Dictionary = cable
		if not bool(routed.get(str(cd.get("id", "")), false)):
			continue
		var from_id := str(cd.get("from", ""))
		var to_id := str(cd.get("to", ""))
		var from_node: Dictionary = state.node(from_id)
		var to_node: Dictionary = state.node(to_id)
		if from_node.is_empty() or to_node.is_empty():
			continue
		var from_rect := _node_rect(from_node)
		var to_rect := _node_rect(to_node)
		if str(cd.get("data_media", "")) != "":
			var data_a := _edge_point(from_rect, to_rect.get_center())
			var data_b := _edge_point(to_rect, from_rect.get_center())
			var data_bounds := from_rect.merge(to_rect)
			if _visible_board_rect.intersects(data_bounds.grow(80.0)):
				_draw_data_cable(data_a, data_b, cd)
			continue
		var cable_bounds := from_rect.merge(to_rect)
		for conductor in cd.get("conductors", []):
			var fan_node: Dictionary = state.node(str((conductor as Dictionary).get("connector", "")))
			if not fan_node.is_empty():
				cable_bounds = cable_bounds.merge(_node_rect(fan_node))
		if not _visible_board_rect.intersects(cable_bounds.grow(80.0)):
			continue
		var a := _edge_point(from_rect, to_rect.get_center())
		var b := _edge_point(to_rect, from_rect.get_center())
		var conductors: Array = cd.get("conductors", [])
		_draw_bundle(a, b, conductors, bool(cd.get("single", false)))
		_draw_gauge_caption(a, b, conductors)

		# Fan each conductor from the cable's landing point to its own connector.
		for i in conductors.size():
			var c: Dictionary = conductors[i]
			var conn_id := str(c.get("connector", ""))
			if conn_id == "":
				continue
			var conn_node: Dictionary = state.node(conn_id)
			if conn_node.is_empty():
				continue
			var conn_rect := _node_rect(conn_node)
			var end := _edge_point(conn_rect, to_rect.get_center())
			# Start the fan on the landing node's boundary facing the connector so the
			# conductors visibly split there without crossing the middle of the board.
			var start := _edge_point(to_rect, end)
			var col := Color(str(c.get("colour_hex", "#8899aa")))
			var w := _wire_px(int(c.get("gauge_awg", 10)))
			_draw_fan_line(start, end, col, w, str(c.get("role", "")))


func _data_spec(cable: Dictionary) -> Dictionary:
	var media := str(cable.get("data_media", ""))
	var spec: Dictionary = DATA_FALLBACK.get(media, {})
	return {
		"tag": str(cable.get("data_tag", spec.get("tag", media))),
		"name": str(cable.get("data_media_name", spec.get("name", media))),
		"colour_hex": str(cable.get("colour_hex", spec.get("colour_hex", "#35b6c9"))),
	}


func _draw_data_cable(a: Vector2, b: Vector2, cable: Dictionary, alpha: float = 1.0, with_plugs: bool = true) -> void:
	var spec := _data_spec(cable)
	var col := Color(str(spec["colour_hex"]), alpha)
	var d := b - a
	if d.length() < 1.0:
		return
	var dir := d.normalized()
	draw_line(a, b, Color(0.03, 0.05, 0.09, 0.9 * alpha), 9.0, true)
	draw_line(a, b, Color(col, alpha), 4.6, true)
	draw_line(a + dir * 3.0, b - dir * 3.0, Color(0.9, 0.97, 1.0, 0.36 * alpha), 1.2, true)
	if with_plugs:
		_draw_data_plug(a, dir, col)
		_draw_data_plug(b, -dir, col)
		var text := str(spec["tag"])
		var font_size := 14
		var tag_w := maxf(36.0, _text_width(text, font_size) + 16.0)
		var mid := (a + b) * 0.5
		var normal := Vector2(-dir.y, dir.x)
		var center := mid + normal * 18.0
		if center.y < 26.0 or center.y > _content_bounds.size.y - 26.0 or center.x < 44.0 or center.x > 676.0:
			center = mid - normal * 18.0
		var tag_rect := Rect2(center.x - tag_w * 0.5, center.y - 11.0, tag_w, 22.0)
		_rrect(tag_rect, Color(0.04, 0.07, 0.11, 0.94 * alpha), 6, Color(col, alpha), 1)
		_text_centered(tag_rect, text, font_size, Color(COL_SNOW, alpha))


func _draw_data_plug(at: Vector2, dir: Vector2, col: Color) -> void:
	var normal := Vector2(-dir.y, dir.x)
	var c := at + dir * 8.0
	var p1 := c + dir * 7.0 + normal * 7.0
	var p2 := c + dir * 7.0 - normal * 7.0
	var p3 := c - dir * 5.0 - normal * 7.0
	var p4 := c - dir * 5.0 + normal * 7.0
	draw_colored_polygon(PackedVector2Array([p1, p2, p3, p4]), Color(0.10, 0.15, 0.22))
	draw_polyline(PackedVector2Array([p1, p2, p3, p4, p1]), Color(col, 0.95), 1.8, true)
	draw_line(c - dir * 1.5, c + dir * 3.0, Color(0.9, 0.96, 1.0, 0.6), 1.3, true)


func _draw_gauge_caption(a: Vector2, b: Vector2, conductors: Array) -> void:
	if conductors.size() == 0:
		return
	var gauge := int((conductors[0] as Dictionary).get("gauge_awg", 10))
	var text := "%d x %d AWG" % [conductors.size(), gauge]
	if conductors.size() == 1:
		text = "1 x %d AWG" % gauge
	var font_size := 14
	var tw := _text_width(text, font_size)
	var pill := Rect2(0, 0, tw + 16.0, 22.0)
	var mid := (a + b) * 0.5
	var d := b - a
	if d.length() < 1.0:
		return
	var normal := Vector2(-d.normalized().y, d.normalized().x)
	var center := mid + normal * 22.0
	if center.y < 26.0 or center.y > 734.0 or center.x < 50.0 or center.x > 670.0:
		center = mid - normal * 22.0
	pill.position = center - pill.size * 0.5
	_rrect(pill, Color(0.05, 0.08, 0.13, 0.88), 6, Color(COL_HAIRLINE, 0.9), 1)
	_text_centered(pill, text, font_size, COL_ICE)


func _draw_fan_line(a: Vector2, b: Vector2, color: Color, width: float, role: String) -> void:
	_wire_line(a, b, color, width)
	var tag := _role_tag(role)
	if tag == "" or a.distance_to(b) < 66.0:
		return
	var mid := (a + b) * 0.5
	var big: bool = Settings.high_contrast_wires
	var font_size := 17 if big else 14
	var tag_h := 25.0 if big else 20.0
	var tag_w := maxf(32.0, _text_width(tag, font_size) + 16.0)
	var tag_rect := Rect2(mid.x - tag_w * 0.5, mid.y - tag_h * 0.5, tag_w, tag_h)
	_rrect(tag_rect, Color(0.05, 0.08, 0.13, 0.95), 6, Color(COL_ICE, 1.0 if big else 0.78), 2 if big else 1)
	_text_centered(tag_rect, tag, font_size, COL_SNOW)


func _role_tag(role: String) -> String:
	match role:
		"pv_pos":
			return "PV+"
		"pv_neg":
			return "PV-"
		"bat_pos":
			return "BAT+"
		"bat_neg":
			return "BAT-"
		"ac_line":
			return "L"
		"ac_neutral":
			return "N"
		"ac_pe":
			return "PE"
	return ""


func _draw_static_hints() -> void:
	# Pre-wired pigtail stubs on connectors (the side already installed).
	for conn_id in state.connectors:
		var node: Dictionary = state.node(str(conn_id))
		if node.is_empty():
			continue
		var prewired: Array = node.get("prewired", [])
		if prewired.is_empty():
			continue
		var rect := _node_rect(node)
		if not _visible_board_rect.intersects(rect.grow(40.0)):
			continue
		var stubs := prewired.size()
		for i in stubs:
			var c: Dictionary = prewired[i]
			var col := Color(str(c.get("colour_hex", "#8899aa")))
			var x := rect.position.x + rect.size.x * (float(i) + 1.0) / float(stubs + 1.0)
			var top := Vector2(x, rect.position.y)
			var out := Vector2(x, rect.position.y - 22.0)
			_wire_line(top, out, col, 4.0)

	# Microgrid waiting houses and replica clusters.
	if str(state.level.get("id", "")) == "microgrid":
		var mg1: Dictionary = state.node("mg1_bus")
		if not mg1.is_empty():
			var mg_center := _center(mg1)
			for hid in ["h2", "h3"]:
				var hn: Dictionary = state.node(hid)
				if not hn.is_empty():
					var p := _edge_point(_node_rect(hn), mg_center)
					draw_dashed_line(p, mg_center, Color(0.62, 0.77, 0.9, 0.35), 3.0, 10.0)


func _draw_nodes() -> void:
	var ids: Array = state.nodes.keys()
	var focus_mode := not active_nodes.is_empty()
	for id in ids:
		var node_id := str(id)
		var node: Dictionary = state.nodes[node_id]
		if not _visible_board_rect.intersects(_node_rect(node).grow(60.0)):
			continue
		var alpha := 1.0
		if bool(node.get("replica", false)):
			if state.completed:
				alpha = 0.3 + 0.7 * clampf(_since_completed / 2.2, 0.0, 1.0)
			else:
				alpha = 0.26
		if focus_mode and not (node_id in active_nodes) and not bool(node.get("decor", false)):
			alpha *= 0.5
		_draw_node(node_id, node, alpha)


func _draw_node(id: String, node: Dictionary, alpha: float) -> void:
	var kind := str(node.get("kind", "component"))
	if kind == "panel":
		_draw_panel(node, alpha)
	elif kind == "connector":
		_draw_connector(id, node, alpha)
	else:
		_draw_component(id, node, alpha)
	if node.has("data_ports"):
		_draw_data_ports(id, node, alpha)


func _draw_data_ports(id: String, node: Dictionary, alpha: float) -> void:
	if state == null:
		return
	var ports: Dictionary = node.get("data_ports", {})
	if ports.is_empty():
		return
	var linked: Dictionary = {}
	for raw in state.data_links():
		var link: Dictionary = raw
		if str(link.get("from", "")) == id or str(link.get("to", "")) == id:
			linked[str(link.get("media", ""))] = true
	var r := _node_rect(node)
	var subtype := str(node.get("subtype", ""))
	var body_h := r.size.y
	if subtype in ["controller", "inverter", "battery"]:
		body_h -= _label_height(str(node.get("label", "")))
		body_h = maxf(body_h, 30.0)
	var pills: Array = []
	for media_id in ports:
		var media := str(media_id)
		var spec: Dictionary = DATA_FALLBACK.get(media, {})
		var count := int(ports[media_id])
		var label := str(spec.get("tag", media))
		if count > 1:
			label = "%s x%d" % [label, count]
		pills.append({"media": media, "label": label, "colour": Color(str(spec.get("colour_hex", "#35b6c9"))), "w": _text_width(label, 12) + 16.0})
	if pills.is_empty():
		return
	var total_w := 0.0
	for p in pills:
		total_w += float((p as Dictionary)["w"]) + 4.0
	total_w -= 4.0
	var x := r.end.x - total_w - 5.0
	var y := r.position.y + 5.0
	if subtype == "house":
		y = r.end.y - 42.0
	elif subtype in ["pcc", "transfer", "switch", "isolator"]:
		y = r.end.y - 23.0
	elif subtype in ["controller", "battery"]:
		y = r.position.y + body_h - 23.0
	for raw_p in pills:
		var p: Dictionary = raw_p
		var w := float(p["w"])
		var is_linked := linked.has(str(p["media"]))
		var col := p["colour"] as Color
		var pill := Rect2(x, y, w, 18.0)
		_rrect(pill, Color(0.04, 0.07, 0.11, 0.92 * alpha), 5, Color(col, (0.95 if is_linked else 0.55) * alpha), 1)
		_text_centered(pill, str(p["label"]), 12, Color(COL_SNOW if is_linked else COL_MUTED, alpha))
		if is_linked:
			draw_circle(Vector2(pill.position.x + 4.0, pill.get_center().y), 1.8, Color("#78d69a", alpha))
		x += w + 4.0


func _label_height(text: String) -> float:
	var lines := text.count("\n") + 1
	return 24.0 * float(lines) + 6.0


func _draw_panel(node: Dictionary, alpha: float) -> void:
	var r := _node_rect(node)
	var label_h := _label_height(str(node.get("label", "")))
	var body := Rect2(r.position, Vector2(r.size.x, maxf(r.size.y - label_h, 24.0)))
	# Brushed aluminium frame.
	_rrect(body, Color("#aebccd", alpha), 7, Color("#dbe5f0", alpha), 2)
	var glass := body.grow(-8.0)
	if glass.size.x < 12.0 or glass.size.y < 12.0:
		return
	_rrect(glass, Color("#0e2547", alpha), 3)
	# Half-cut cell matrix with busbars and white backsheet gaps.
	var cols := 6
	var rows := 3
	var gap := 2.0
	var cell_w := (glass.size.x - float(cols + 1) * gap) / float(cols)
	var cell_h := (glass.size.y - float(rows + 1) * gap) / float(rows)
	for row in rows:
		for col in cols:
			var cx := glass.position.x + gap + float(col) * (cell_w + gap)
			var cy := glass.position.y + gap + float(row) * (cell_h + gap)
			var cell_col := Color("#173965", alpha)
			if (row + col) % 2 == 0:
				cell_col = cell_col.lightened(0.04)
			draw_rect(Rect2(cx, cy, cell_w, cell_h), cell_col)
			draw_line(Vector2(cx + 1.0, cy + cell_h * 0.5), Vector2(cx + cell_w - 1.0, cy + cell_h * 0.5), Color(COL_ICE, 0.24 * alpha), 1.0)
	# Cool glass sheen.
	var sheen_a := glass.position + Vector2(glass.size.x * 0.14, 0.0)
	var sheen_b := glass.position + Vector2(glass.size.x * 0.46, glass.size.y)
	draw_line(sheen_a, sheen_b, Color(1, 1, 1, 0.07 * alpha), 12.0)
	# Frame corner screws.
	for corner in [
		Vector2(body.position.x + 5.0, body.position.y + 5.0),
		Vector2(body.end.x - 5.0, body.position.y + 5.0),
		Vector2(body.position.x + 5.0, body.end.y - 5.0),
		Vector2(body.end.x - 5.0, body.end.y - 5.0),
	]:
		draw_circle(corner, 1.8, Color("#4d6079", alpha))
	# Factory-fitted PV leads with inline PV cable couplers on the right edge.
	var lead_x := body.end.x - 1.0
	for lead in [[body.position.y + body.size.y * 0.38, "#c94a3a"], [body.position.y + body.size.y * 0.56, "#3a4250"]]:
		var ly := float(lead[0])
		var lcol := Color(str(lead[1]), alpha)
		draw_line(Vector2(lead_x, ly), Vector2(lead_x + 13.0, ly), lcol, 3.6, true)
		_rrect(Rect2(lead_x + 7.0, ly - 5.0, 13.0, 10.0), Color("#26303f", alpha), 3, lcol, 1)
		draw_line(Vector2(lead_x + 10.0, ly), Vector2(lead_x + 17.0, ly), Color(COL_ICE, 0.6 * alpha), 1.2)
	# Snow cap on the upper frame edge.
	var cover: float = state.snow_fraction()
	if cover > 0.01:
		var cap_h := maxf(body.size.y * 0.17 * cover, 5.0)
		_rrect(Rect2(body.position.x + 1.0, body.position.y + 1.0, body.size.x - 2.0, cap_h), Color(COL_SNOW, alpha), 7)
	_text_in(Rect2(r.position.x, r.position.y + body.size.y + 2.0, r.size.x, label_h), str(node.get("label", "")), 18, Color(COL_ICE, alpha))


func _visible_seats(conn_id: String) -> Array:
	var conn: Variant = state.connectors.get(conn_id, null)
	if conn == null:
		return []
	var seats: Array = (conn as Electrical.Connector).seats.keys()
	seats.sort()
	var roles: Array = []
	for port in seats:
		roles.append((conn as Electrical.Connector).seats[port])
	var prewired_count: int = (state.node(conn_id).get("prewired", []) as Array).size()
	if _anim.is_empty():
		return roles
	var queue: Array = _anim["queue"]
	var index := int(_anim["index"])
	for i in range(index + 1, queue.size()):
		if str((queue[i] as Dictionary).get("connector", "")) == conn_id:
			return roles.slice(0, mini(prewired_count, roles.size()))
	var current: Dictionary = queue[index]
	if str(current.get("connector", "")) != conn_id:
		return roles
	var arriving := int(current.get("arriving", 0))
	var duration := maxf(float(_anim.get("duration", 1.0)), 0.01)
	var progress := clampf(float(_anim.get("t", 0.0)) / duration, 0.0, 1.0)
	var visible_arriving := int(floor(progress * float(arriving) + 0.0001))
	return roles.slice(0, mini(prewired_count + visible_arriving, roles.size()))


func _connector_closed(conn_id: String) -> bool:
	if not _anim.is_empty():
		var queue: Array = _anim["queue"]
		var index := int(_anim["index"])
		for i in range(index + 1, queue.size()):
			if str((queue[i] as Dictionary).get("connector", "")) == conn_id:
				return false
		var current: Dictionary = queue[index]
		if str(current.get("connector", "")) == conn_id:
			var duration := maxf(float(_anim.get("duration", 1.0)), 0.01)
			return float(_anim.get("t", 0.0)) / duration >= 0.86
		if _in_animation_before(conn_id):
			return bool(state.connected.get(conn_id, false))
	var conn: Variant = state.connectors.get(conn_id, null)
	return conn != null and (conn as Electrical.Connector).is_closed


func _draw_connector(id: String, node: Dictionary, alpha: float) -> void:
	var rect := _node_rect(node)
	var ports := int(node.get("ports", 2))
	var label := str(node.get("label", "Lever connector"))
	# A small board-coloured pill keeps the label readable when a wire passes behind it.
	var label_rect := Rect2(rect.position.x - 12.0, rect.position.y - 28.0, rect.size.x + 24.0, 26.0)
	_rrect(label_rect, Color(COL_BOARD, 0.88 * alpha), 7)
	_text_in(Rect2(rect.position.x - 30.0, rect.position.y - 26.0, rect.size.x + 60.0, 24.0), label, 19, Color(COL_SNOW, alpha), HORIZONTAL_ALIGNMENT_CENTER, 1)

	# Generated hardware sprites: charcoal housings, translucent inspection cover,
	# copper contact cages and hinged amber levers (open/closed state per connector).
	var compact := rect.size.y < 80.0
	var closed := _connector_closed(id)
	var sprite: Texture2D = LEVER_2_CLOSED if closed else LEVER_2_OPEN
	if ports >= 5:
		sprite = LEVER_5_CLOSED if closed else LEVER_5_OPEN
	if sprite != null:
		draw_texture_rect(sprite, rect, false, Color(1, 1, 1, alpha))

	# Dynamic wire-entry mouths and seated conductor colours stay aligned with the
	# logical port coordinates even when the sprite is stretched to fit the rect.
	var visible_seats := _visible_seats(id)
	var port_y := rect.end.y - (12.0 if compact else 15.0)
	var mouth_w := clampf((rect.size.x - 16.0) / float(ports) * 0.62, 12.0, 30.0)
	var mouth_h := 9.0 if compact else 12.0
	for i in ports:
		var x := rect.position.x + rect.size.x * float(i + 1) / float(ports + 1)
		var mouth := Rect2(x - mouth_w * 0.5, port_y - mouth_h * 0.5, mouth_w, mouth_h)
		_rrect(mouth, Color("#0a1019", alpha), 4, Color("#4a5c74", alpha), 1)
		if i < visible_seats.size():
			var conductor: Variant = visible_seats[i]
			var role := (conductor as Electrical.Conductor).role if conductor is Electrical.Conductor else "pv_pos"
			var seat_col := Color(str(ROLE_HEX.get(role, "#8899aa")))
			if seat_col.get_luminance() < 0.25:
				seat_col = seat_col.lightened(0.3)
			_rrect(mouth.grow(-2.0), Color(seat_col, alpha), 2)
			draw_line(Vector2(mouth.position.x + 2.0, mouth.get_center().y), Vector2(mouth.end.x - 2.0, mouth.get_center().y), Color(COL_ICE, 0.55 * alpha), 1.2)
		else:
			draw_line(Vector2(mouth.position.x + 3.0, mouth.get_center().y), Vector2(mouth.end.x - 3.0, mouth.get_center().y), Color("#8fa1b8", 0.85 * alpha), 2.0)

	# Test slot at the top right and a backed printed caption for readability on the sprite.
	var test_x := rect.end.x - 19.0
	var test_y := rect.position.y + 8.0
	_rrect(Rect2(test_x, test_y, 10.0, 10.0), Color("#101823", alpha), 2, Color(COL_ICE, 0.8 * alpha), 2)
	draw_line(Vector2(test_x + 5.0, test_y + 2.0), Vector2(test_x + 5.0, test_y + 8.0), Color(COL_ICE, 0.55 * alpha), 1.2)
	var strip_mm := int(round(float(node.get("strip_length_mm", 13.0))))
	var rating_a := int(round(float(node.get("rating_a", 30.0))))
	var rating_v := int(round(float(node.get("rating_v", 600.0))))
	var caption := "%d-PORT %dA %dV" % [ports, rating_a, rating_v]
	if rect.size.x >= 185.0:
		caption = "%d-PORT %dA %dV STRIP %dmm" % [ports, rating_a, rating_v, strip_mm]
	var caption_size := 11 if (compact or rect.size.x < 185.0) else 12
	var cap_w := _text_width(caption, caption_size) + 10.0
	_rrect(Rect2(rect.position.x + 5.0, rect.position.y + 4.0, cap_w, 16.0), Color(0.03, 0.05, 0.09, 0.78 * alpha), 4)
	_text_at(Vector2(rect.position.x + 9.0, rect.position.y + 15.0), caption, caption_size, Color(COL_ICE, alpha))


func _draw_screw(center: Vector2, alpha: float, radius: float = 5.0) -> void:
	draw_circle(center, radius, Color("#7c8ea3", alpha))
	draw_circle(center, radius - 1.6, Color("#c4d0dd", alpha))
	draw_line(center + Vector2(-radius + 2.4, -radius * 0.25), center + Vector2(radius - 2.4, radius * 0.25), Color("#43546a", alpha), 1.6, true)


func _draw_house(id: String, node: Dictionary, r: Rect2, alpha: float) -> void:
	var status := str(state.house_status(id))
	if status == "":
		status = "powered" if state.completed else "off"
	var powered := status == "powered"
	var connected := status == "connected"
	var label := str(node.get("label", "House"))
	var cx := r.position.x + r.size.x * 0.5
	var badge_h := clampf(r.size.y * 0.19, 16.0, 21.0)
	var label_h := clampf(r.size.y * 0.18, 15.0, 20.0)
	var badge := Rect2(r.position.x + 4.0, r.position.y + 2.0, r.size.x - 8.0, badge_h)
	var badge_text := "POWER ON" if powered else ("CONNECTED" if connected else "NO POWER")
	var badge_font := 11 if r.size.x < 105.0 else 12
	var badge_bg := Color(COL_LAMP, alpha) if powered else (Color(COL_LEVER, alpha) if connected else Color("#263243", alpha))
	var badge_border := badge_bg if powered or connected else Color(COL_ICE, 0.45 * alpha)
	var badge_fg := Color(COL_NIGHT, alpha) if powered or connected else Color(COL_ICE, alpha)
	_rrect(badge, badge_bg, 7, badge_border, 1)
	if connected and r.size.x >= 96.0:
		draw_circle(Vector2(badge.position.x + 11.0, badge.get_center().y), 3.2, Color(COL_NIGHT, alpha))
	_text_centered(badge, badge_text, badge_font, badge_fg)

	var top := r.position.y + badge_h + 4.0
	var bottom := r.end.y - label_h - 2.0
	var wall_h := (bottom - top) * 0.46
	var eaves_y := bottom - wall_h
	var peak_y := top + 2.0
	var wall_w := r.size.x * 0.58
	var wall_rect := Rect2(cx - wall_w * 0.5, eaves_y, wall_w, wall_h)
	var roof_w := r.size.x * 0.82
	var roof_col := Color("#9a7437", alpha) if powered else Color("#4f6785", alpha)
	var wall_col := Color("#d9a941", alpha) if powered else Color("#334963", alpha)
	# Chimney behind the roof line.
	draw_rect(Rect2(cx + roof_w * 0.16, peak_y + (eaves_y - peak_y) * 0.16, roof_w * 0.11, (eaves_y - peak_y) * 0.46), Color("#4a5d75", alpha))
	# Warm halo behind the facade when power is live.
	if powered:
		draw_circle(Vector2(cx, eaves_y + wall_h * 0.56), wall_w * 0.62, Color(COL_LAMP, 0.16 * alpha))
		draw_circle(Vector2(cx, eaves_y + wall_h * 0.56), wall_w * 0.44, Color(COL_LAMP, 0.20 * alpha))
	_rrect(wall_rect, wall_col, 3, Color(COL_NIGHT, 0.35 * alpha), 1)
	if powered:
		_rrect(wall_rect.grow(-2.0), Color("#f0c45c", alpha), 2)
	var roof := PackedVector2Array([
		Vector2(cx - roof_w * 0.5, eaves_y + 1.0),
		Vector2(cx, peak_y),
		Vector2(cx + roof_w * 0.5, eaves_y + 1.0),
	])
	draw_colored_polygon(roof, roof_col)
	# Door with a lit transom and two bright mullioned windows.
	var door_w := wall_w * 0.20
	var door_h := wall_h * 0.62
	var door_rect := Rect2(cx - door_w * 0.5, bottom - door_h - 1.0, door_w, door_h)
	draw_rect(door_rect, Color("#2a2010", alpha) if powered else Color("#1a2637", alpha))
	if powered:
		draw_rect(Rect2(door_rect.position.x + 2.0, door_rect.position.y + 2.0, door_w - 4.0, door_h * 0.35), Color("#ffe9a3", alpha))
	var win_w := wall_w * 0.22
	var win_h := wall_h * 0.30
	var win_y := eaves_y + wall_h * 0.18
	for wx in [cx - wall_w * 0.36, cx + wall_w * 0.36 - win_w]:
		var wr := Rect2(wx, win_y, win_w, win_h)
		if powered:
			draw_circle(wr.get_center(), win_w * 1.25, Color(COL_LAMP, 0.24 * alpha))
			draw_circle(wr.get_center(), win_w * 0.8, Color("#fff0ad", 0.32 * alpha))
			_rrect(wr, Color(COL_LAMP, alpha), 2, Color("#fff4c6", alpha), 1)
			draw_line(Vector2(wr.get_center().x, wr.position.y + 1.0), Vector2(wr.get_center().x, wr.end.y - 1.0), Color("#b97c12", 0.8 * alpha), 1.2)
			draw_line(Vector2(wr.position.x + 1.0, wr.get_center().y), Vector2(wr.end.x - 1.0, wr.get_center().y), Color("#b97c12", 0.8 * alpha), 1.2)
		else:
			_rrect(wr, Color("#15243a", alpha), 2, Color(COL_ICE, 0.55 * alpha), 1)
			draw_line(Vector2(wr.get_center().x, wr.position.y + 2.0), Vector2(wr.get_center().x, wr.end.y - 2.0), Color(COL_ICE, 0.28 * alpha), 1.0)
	var cover: float = state.snow_fraction()
	if cover > 0.01:
		var snow_w := maxf(3.0, 6.0 * cover)
		draw_line(Vector2(cx - roof_w * 0.42, eaves_y - 1.0), Vector2(cx, peak_y + 1.0), Color(COL_SNOW, alpha), snow_w, true)
		draw_line(Vector2(cx, peak_y + 1.0), Vector2(cx + roof_w * 0.42, eaves_y - 1.0), Color(COL_SNOW, alpha), snow_w, true)
	var label_rect := Rect2(r.position.x + 8.0, r.end.y - label_h - 1.0, r.size.x - 16.0, label_h)
	_rrect(label_rect, Color(COL_BOARD, 0.82 * alpha), 6)
	_text_centered(label_rect, label, 14 if r.size.y < 96.0 else 15, Color(COL_SNOW, alpha))


func _draw_data_monitor(node: Dictionary, r: Rect2, alpha: float) -> void:
	var online: bool = state != null and state.data_links_complete()
	var border := Color("#35b6c9", alpha) if online else Color(COL_HAIRLINE, alpha)
	_rrect(r, Color("#0b1626", alpha), 14, border, 2)
	_text_at(Vector2(r.position.x + 14.0, r.position.y + 24.0), "DATA MONITOR", 15, Color(COL_ICE, alpha))
	var status := "DATA ONLINE" if online else "DATA OFFLINE"
	var status_w := _text_width(status, 13) + 26.0
	var status_rect := Rect2(r.end.x - status_w - 12.0, r.position.y + 8.0, status_w, 22.0)
	_rrect(status_rect, Color(0.08, 0.15, 0.22, alpha), 6, border, 1)
	draw_circle(Vector2(status_rect.position.x + 9.0, status_rect.get_center().y), 3.2, Color("#78d69a", alpha) if online else Color(COL_MUTED, alpha))
	_text_at(Vector2(status_rect.position.x + 16.0, status_rect.position.y + 16.0), status, 13, Color(COL_SNOW if online else COL_MUTED, alpha))
	if online:
		var text: String = state.telemetry_text()
		_text_in(Rect2(r.position.x + 14.0, r.position.y + 32.0, r.size.x - 28.0, 68.0), text, 18, Color(COL_SNOW, alpha), HORIZONTAL_ALIGNMENT_LEFT, 3)
	else:
		var n_links: int = state.data_links().size() if state != null else 0
		var total: int = state.data_cable_count() if state != null else 0
		_text_in(Rect2(r.position.x + 14.0, r.position.y + 38.0, r.size.x - 28.0, 58.0), "Route the Ethernet, RS-485 and CAN data cables to bring telemetry and capacity limits online.  %d / %d links" % [n_links, total], 17, Color(COL_MUTED, alpha), HORIZONTAL_ALIGNMENT_LEFT, 2)


func _draw_component(id: String, node: Dictionary, alpha: float) -> void:
	var r := _node_rect(node)
	var subtype := str(node.get("subtype", ""))
	var label := str(node.get("label", ""))
	if subtype == "monitor":
		_draw_data_monitor(node, r, alpha)
		return
	if subtype in ["breaker", "pcc", "isolator", "transfer", "switch"]:
		label = label.replace("\n(open)", "").replace("\nclosed", "").strip_edges()
	var label_h := _label_height(label)
	var draw_label_inside := subtype in ["house", "breaker", "pcc", "switch", "isolator", "transfer"]
	var body_h := r.size.y if draw_label_inside else maxf(r.size.y - label_h, 30.0)
	var body := Rect2(r.position, Vector2(r.size.x, body_h))
	var bg := Color(COL_PANEL, alpha)
	var border := Color(COL_HAIRLINE, alpha)
	# Real hardware has light grey moulded enclosures; keep a flat 2D treatment.
	if subtype in ["inverter", "battery", "heater", "microgrid", "breaker", "isolator", "pcc", "transfer", "switch", "wall"]:
		bg = Color("#b9c5d3", alpha)
		border = Color("#6f8196", alpha)
	if subtype == "lamp" and state.completed:
		bg = Color("#1c2a3f", alpha)
		border = Color(COL_LAMP, alpha)
	_rrect(body, bg, 14, border, 2)
	var c := body.get_center()
	var ink := Color("#14202f", alpha)
	var ink_muted := Color("#3d4f66", alpha)

	if subtype == "lamp":
		var lit: bool = state.completed
		var bulb_c := Vector2(c.x, body.position.y + body.size.y * 0.40)
		var rad := minf(body.size.x, body.size.y) * 0.25
		if lit:
			draw_circle(bulb_c, rad + 16.0, Color(COL_LAMP, 0.13 * alpha))
			draw_circle(bulb_c, rad + 8.0, Color(COL_LAMP, 0.24 * alpha))
		# Screw base and socket under the globe.
		var base_y := body.position.y + body.size.y - 22.0
		_rrect(Rect2(c.x - 17.0, base_y + 7.0, 34.0, 14.0), Color("#7f8fa3", alpha), 3)
		draw_line(Vector2(c.x - 13.0, base_y + 11.0), Vector2(c.x + 13.0, base_y + 11.0), Color("#34445a", alpha), 1.5)
		draw_line(Vector2(c.x - 13.0, base_y + 16.0), Vector2(c.x + 13.0, base_y + 16.0), Color("#34445a", alpha), 1.5)
		draw_rect(Rect2(c.x - 10.0, base_y, 20.0, 8.0), Color("#aebccd", alpha))
		if lit:
			draw_circle(bulb_c, rad, Color(COL_LAMP, alpha))
			draw_circle(bulb_c + Vector2(-rad * 0.3, -rad * 0.32), rad * 0.28, Color("#fff4c6", 0.9 * alpha))
			draw_polyline(PackedVector2Array([
				bulb_c + Vector2(-rad * 0.45, 0.0),
				bulb_c + Vector2(-rad * 0.2, -rad * 0.28),
				bulb_c + Vector2(0.0, 0.0),
				bulb_c + Vector2(rad * 0.2, -rad * 0.28),
				bulb_c + Vector2(rad * 0.45, 0.0),
			]), Color("#b97c12", alpha), 2.0, true)
			for ray in [0.0, PI * 0.5, PI, PI * 1.5]:
				var d := Vector2(cos(ray), sin(ray))
				draw_line(bulb_c + d * (rad + 12.0), bulb_c + d * (rad + 20.0), Color(COL_LAMP, 0.6 * alpha), 3.0, true)
		else:
			draw_circle(bulb_c, rad, Color("#2b3d55", alpha))
			draw_arc(bulb_c, rad, 0.0, TAU, 28, Color(COL_ICE, 0.65 * alpha), 2.5, true)
			draw_arc(bulb_c, rad * 0.7, -2.6, -1.6, 8, Color(COL_ICE, 0.35 * alpha), 2.0, true)
	elif subtype == "controller":
		# Microgrid controller: dark display, status LEDs and a small keypad row.
		var disp := Rect2(body.position.x + 12.0, body.position.y + 12.0, body.size.x - 24.0, body.size.y * 0.48)
		_rrect(disp, Color("#0f1c2e", alpha), 6, Color("#3c4f68", alpha), 2)
		var online_c: bool = state.data_links_complete() if state != null else false
		_text_centered(Rect2(disp.position.x, disp.position.y + 5.0, disp.size.x, 22.0), "DATA ONLINE" if online_c else "CTRL", 14 if online_c else 18, Color(COL_LAMP if online_c else COL_ICE, alpha))
		_text_centered(Rect2(disp.position.x, disp.position.y + 25.0, disp.size.x, 18.0), "Ethernet control" if not online_c else "Ethernet / CAN", 11, Color(COL_MUTED, alpha))
		for i in 3:
			draw_circle(Vector2(body.position.x + 18.0 + float(i) * 14.0, body.end.y - 13.0), 3.4, Color(COL_LAMP, alpha) if (online_c and i == 0) else Color("#6d8098", alpha))
	elif subtype == "inverter":
		# Heatsink fins along the top.
		for i in 9:
			var fx := body.position.x + 16.0 + float(i) * (body.size.x - 32.0) / 8.0
			draw_line(Vector2(fx, body.position.y + 8.0), Vector2(fx, body.position.y + 17.0), Color("#59697d", alpha), 3.2, true)
		# Status display with a sine-wave output symbol.
		var disp := Rect2(body.position.x + 14.0, body.position.y + 26.0, body.size.x * 0.50, body.size.y * 0.36)
		_rrect(disp, Color("#0f1c2e", alpha), 6, Color("#3c4f68", alpha), 2)
		var wave := PackedVector2Array()
		for i in 21:
			var tx := float(i) / 20.0
			wave.append(Vector2(disp.position.x + 8.0 + tx * (disp.size.x - 16.0), disp.get_center().y + sin(tx * TAU) * disp.size.y * 0.30))
		draw_polyline(wave, Color(COL_LAMP, alpha), 2.5, true)
		# Status LEDs.
		var led_x := disp.end.x + 14.0
		draw_circle(Vector2(led_x, disp.position.y + 10.0), 4.0, Color("#78d69a", alpha))
		draw_circle(Vector2(led_x, disp.position.y + 26.0), 4.0, Color(COL_LAMP, alpha) if state.completed else Color("#8a97a8", alpha))
		draw_circle(Vector2(led_x, disp.position.y + 42.0), 4.0, Color("#6d8098", alpha))
		# AC terminal strip along the bottom.
		var strip := Rect2(body.position.x + 12.0, body.end.y - 30.0, body.size.x - 24.0, 20.0)
		_rrect(strip, Color("#2a3a50", alpha), 5)
		for i in 3:
			var tcx := strip.position.x + strip.size.x * float(i + 1) / 4.0
			draw_circle(Vector2(tcx, strip.get_center().y), 5.5, Color("#8fa0b5", alpha))
			draw_line(Vector2(tcx - 3.0, strip.get_center().y), Vector2(tcx + 3.0, strip.get_center().y), Color("#31445c", alpha), 1.8)
	elif subtype == "battery":
		# Positive and negative terminal posts on the top face.
		var post_y := body.position.y + 12.0
		var pos_x := body.position.x + body.size.x * 0.25
		var neg_x := body.position.x + body.size.x * 0.75
		draw_circle(Vector2(pos_x, post_y), 7.0, Color("#c94a3a", alpha))
		draw_circle(Vector2(pos_x, post_y), 3.5, Color("#8f2f24", alpha))
		draw_circle(Vector2(neg_x, post_y), 7.0, Color("#3a4250", alpha))
		draw_circle(Vector2(neg_x, post_y), 3.5, Color("#1d232c", alpha))
		_text_centered(Rect2(pos_x + 8.0, post_y - 9.0, 16.0, 18.0), "+", 15, Color("#7a1f16", alpha))
		_text_centered(Rect2(neg_x + 8.0, post_y - 9.0, 16.0, 18.0), "-", 15, Color("#1d232c", alpha))
		# State-of-charge LED bars.
		var bars_x := body.position.x + 18.0
		var bars_w := body.size.x - 36.0
		var bars_y := body.position.y + body.size.y * 0.40
		var bars_h := body.size.y * 0.34
		for i in 4:
			var bx := bars_x + float(i) * bars_w / 4.0
			var filled := i < (4 if state.completed else 2)
			var bc := Color("#2f9e52", alpha) if filled else Color("#8191a5", alpha)
			_rrect(Rect2(bx + 2.0, bars_y, bars_w / 4.0 - 4.0, bars_h), bc, 3)
	elif subtype == "heater":
		# Convector heater: dark element window with fins and a heating coil.
		var win := Rect2(body.position.x + 14.0, body.position.y + 14.0, body.size.x - 28.0, body.size.y - 40.0)
		_rrect(win, Color("#12202f", alpha), 6)
		for i in 5:
			var fx2 := win.position.x + win.size.x * float(i + 1) / 6.0
			draw_line(Vector2(fx2, win.position.y + 6.0), Vector2(fx2, win.end.y - 6.0), Color("#4f637a", alpha), 3.0, true)
		var coil := PackedVector2Array()
		for i in 13:
			var tx2 := float(i) / 12.0
			coil.append(Vector2(win.position.x + 8.0 + tx2 * (win.size.x - 16.0), win.get_center().y + (7.0 if i % 2 == 0 else -7.0)))
		draw_polyline(coil, Color(COL_LEVER, alpha) if state.completed else Color("#96733f", alpha), 3.0, true)
		if state.completed:
			draw_arc(c, minf(body.size.x, body.size.y) * 0.42, 0.0, TAU, 24, Color(COL_ERR_AMBER, 0.35 * alpha), 3.0, true)
		# Thermostat dial.
		var dial := Vector2(body.end.x - 26.0, body.end.y - 4.0)
		draw_circle(dial, 5.0, Color("#59697d", alpha))
		draw_circle(dial, 2.4, Color("#d7e1ec", alpha))
	elif subtype == "house":
		_draw_house(id, node, r, alpha)
		return
	elif subtype == "microgrid":
		# Distribution cabinet with a copper busbar and three outgoing studs.
		var bar := Rect2(body.position.x + 14.0, body.position.y + body.size.y * 0.28, body.size.x - 28.0, 6.5)
		_rrect(bar, Color("#c88a3a", alpha), 3)
		for i in 3:
			var px := body.position.x + body.size.x * (0.25 + 0.25 * float(i))
			draw_line(Vector2(px, bar.end.y), Vector2(px, body.position.y + body.size.y * 0.72), Color("#4a5b72", alpha), 3.0, true)
			draw_circle(Vector2(px, body.end.y - 8.0), 4.8, Color("#6d8098", alpha))
			draw_circle(Vector2(px, body.end.y - 8.0), 2.2, Color("#0f1c2e", alpha))
	elif subtype == "breaker":
		# DIN-rail miniature circuit breaker: moulded light-grey body, printed
		# rating, top/bottom screw terminals and a toggle lever.
		var compact_b := body.size.y < 90.0
		var pad := 10.0 if compact_b else 16.0
		_rrect(body.grow(-2.0), Color(0, 0, 0, 0), 10, Color("#8395aa", alpha), 2, false)
		var rating := int(round(float(node.get("rating_a", 20.0))))
		var rating_size := 19 if compact_b else 26
		_text_at(Vector2(body.position.x + pad, body.position.y + pad + float(rating_size) - 2.0), "%d A" % rating, rating_size, ink)
		var lbl_size := 12 if compact_b else 16
		var lbl_y := body.position.y + pad + float(rating_size) + 2.0
		_text_in(Rect2(body.position.x + pad, lbl_y, body.size.x * 0.56, body.size.y - pad * 2.0), label, lbl_size, ink, HORIZONTAL_ALIGNMENT_LEFT, 3)
		# Toggle slot with a rocker that sits up for ON and down for OFF.
		var on: bool = bool(state.switches.get(id, false))
		var slot_w := 24.0 if compact_b else 30.0
		var slot_x := body.end.x - pad - slot_w + 4.0
		var slot_top := body.position.y + pad - 2.0
		var slot_h := body.size.y - pad * 2.0 + 4.0
		_rrect(Rect2(slot_x, slot_top, slot_w, slot_h), Color("#142031", alpha), 6)
		var knob_h := slot_h * 0.46
		var knob_y := slot_top + 2.0 if on else slot_top + slot_h - knob_h - 2.0
		var knob_col := Color(COL_LAMP, alpha) if on else Color("#8293a8", alpha)
		var knob_rect := Rect2(slot_x + 3.0, knob_y, slot_w - 6.0, knob_h)
		_rrect(knob_rect, knob_col, 4)
		draw_line(Vector2(knob_rect.position.x + 3.0, knob_y + 3.0), Vector2(knob_rect.end.x - 3.0, knob_y + 3.0), Color(1, 1, 1, 0.35 * alpha), 1.5)
		_text_centered(knob_rect, "ON" if on else "OFF", 10 if compact_b else 12, ink if on else Color("#14202f", alpha))
		# Terminal screws at the top and bottom of the module.
		_draw_screw(Vector2(body.position.x + body.size.x * 0.24, body.position.y + 4.0), alpha, 4.0)
		_draw_screw(Vector2(body.position.x + body.size.x * 0.24, body.end.y - 4.0), alpha, 4.0)
		return
	elif subtype == "isolator":
		# Rotary DC isolator: enclosure with a quarter-turn knob and I/O marks.
		var on_i: bool = bool(state.switches.get(id, false))
		var compact_i := body.size.y < 90.0
		var knob_c := Vector2(body.position.x + body.size.x * 0.24, c.y)
		var knob_r := minf(body.size.y * 0.28, 20.0)
		draw_circle(knob_c, knob_r + 4.0, Color("#8395aa", alpha))
		draw_circle(knob_c, knob_r, Color("#26364b", alpha))
		var dir := Vector2(cos(-PI * 0.25), sin(-PI * 0.25)) if on_i else Vector2(cos(-PI * 0.75), sin(-PI * 0.75))
		draw_line(knob_c, knob_c + dir * (knob_r - 3.0), Color(COL_LAMP, alpha), 4.0, true)
		var tx := body.position.x + body.size.x * 0.42
		var tw := body.size.x * 0.58 - 8.0
		_text_in(Rect2(tx, body.position.y + 6.0, tw, 24.0), label, 14 if compact_i else 18, ink, HORIZONTAL_ALIGNMENT_LEFT, 1)
		_text_in(Rect2(tx, body.end.y - 25.0, tw, 22.0), "CLOSED" if on_i else "OPEN", 13 if compact_i else 16, ink_muted, HORIZONTAL_ALIGNMENT_LEFT, 1)
		_draw_screw(Vector2(body.position.x + body.size.x * 0.16, body.position.y + 4.0), alpha, 4.0)
		_draw_screw(Vector2(body.position.x + body.size.x * 0.16, body.end.y - 4.0), alpha, 4.0)
		return
	elif subtype in ["pcc", "transfer", "switch"]:
		# Enclosed switch-disconnector: grey enclosure, printed label and state,
		# and a large amber handle that points up when ON (down for islanded mode).
		var on_s: bool = bool(state.switches.get(id, false))
		var compact_s := body.size.y < 100.0
		var state_text := "CLOSED" if on_s else "OPEN"
		if subtype == "transfer":
			state_text = "ISLANDED" if on_s else "GRID"
		elif subtype == "switch":
			state_text = "ON" if on_s else "OFF"
		var hazard := subtype == "pcc" and not bool(state.switches.get("grid_present", true)) and on_s
		_text_in(Rect2(body.position.x + 12.0, body.position.y + 8.0, body.size.x * 0.62, body.size.y * 0.55), label, 15 if compact_s else 17, ink, HORIZONTAL_ALIGNMENT_LEFT, 2)
		var state_x := body.position.x + 12.0
		if hazard:
			var hc := Vector2(body.position.x + 26.0, body.end.y - 16.0)
			draw_circle(hc, 12.0, Color(COL_ERR_AMBER, alpha))
			_text_centered(Rect2(hc.x - 10.0, hc.y - 10.0, 20.0, 20.0), "!", 17, Color(COL_NIGHT, alpha))
			state_x = body.position.x + 44.0
		_text_in(Rect2(state_x, body.end.y - 26.0, body.size.x * 0.62, 22.0), state_text, 14 if compact_s else 16, ink_muted, HORIZONTAL_ALIGNMENT_LEFT, 1)
		# Handle hub and bar.
		var hub := Vector2(body.end.x - 34.0, c.y + 2.0)
		draw_circle(hub, 15.0, Color("#8b9cb0", alpha))
		draw_circle(hub, 11.0, Color("#26364b", alpha))
		var handle_dir := Vector2(0, -1) if on_s else Vector2(0, 1)
		if subtype == "transfer":
			handle_dir = Vector2(0, 1) if on_s else Vector2(0, -1)
		var tip := hub + handle_dir * (20.0 if compact_s else 25.0)
		draw_line(hub, tip, Color("#6d4a1f", alpha), 9.0, true)
		draw_line(hub, tip, Color(COL_LEVER, alpha), 6.0, true)
		draw_circle(tip, 4.5, Color("#f9d893", alpha))
		return
	elif subtype == "wall":
		# Wall-mounted junction box: lid seam, corner screws and two cable glands.
		_rrect(Rect2(body.position.x + 10.0, body.position.y + 10.0, body.size.x - 20.0, body.size.y - 20.0), Color(0, 0, 0, 0), 8, Color("#8294a9", alpha), 2, false)
		for corner in [
			Vector2(body.position.x + 18.0, body.position.y + 18.0),
			Vector2(body.end.x - 18.0, body.position.y + 18.0),
			Vector2(body.position.x + 18.0, body.end.y - 18.0),
			Vector2(body.end.x - 18.0, body.end.y - 18.0),
		]:
			_draw_screw(corner, alpha)
		for gy in [body.position.y, body.end.y]:
			draw_circle(Vector2(c.x, gy), 11.0, Color("#3a4a60", alpha))
			draw_circle(Vector2(c.x, gy), 6.0, Color("#0f1c2e", alpha))
		_text_centered(Rect2(body.position.x, c.y - 12.0, body.size.x, 24.0), "JUNCTION", 13, ink_muted)

	if not draw_label_inside:
		_text_in(Rect2(r.position.x, r.position.y + body.size.y + 2.0, r.size.x, label_h), label, 18, Color(COL_ICE, alpha))


func _draw_highlights() -> void:
	if state == null:
		return
	var pulse := 1.0
	if not reduced_motion:
		pulse = 0.4 + 0.55 * (0.5 + 0.5 * sin(TAU * _pulse_time / PULSE_PERIOD))
	for id in highlighted:
		var node: Dictionary = state.node(str(id))
		if node.is_empty():
			continue
		var rect := _node_rect(node).grow(6.0)
		var is_armed := str(id) == armed_source
		_rrect(rect, Color(0, 0, 0, 0), 18, Color(COL_LAMP, (0.95 if reduced_motion else pulse) if not is_armed else 0.55), 5, false)
		if is_armed:
			_rrect(rect.grow(4.0), Color(0, 0, 0, 0), 20, Color(COL_ICE, 0.9), 3, false)
	if armed_source != "" and not highlighted.has(armed_source):
		var armed_node: Dictionary = state.node(armed_source)
		if not armed_node.is_empty():
			_rrect(_node_rect(armed_node).grow(6.0), Color(0, 0, 0, 0), 18, Color(COL_LAMP, 0.55), 5, false)


func _draw_drag() -> void:
	if state == null or not _is_pressing or _press_node == "":
		return
	if _press_pos.distance_to(_drag_pos) < 10.0:
		return
	var node: Dictionary = state.node(_press_node)
	if node.is_empty():
		return
	var drag_board := _to_board(_drag_pos)
	var start := _edge_point(_node_rect(node), drag_board)
	var conductors: Array = []
	var step: Dictionary = state.current_step()
	if str(step.get("action", "")) == "route":
		var cable: Dictionary = state.find_cable(str(step.get("cable", "")))
		if str(cable.get("data_media", "")) != "":
			_draw_data_cable(start, drag_board, cable, 0.9, false)
			return
		conductors = cable.get("conductors", [])
	if conductors.is_empty():
		conductors = [{"colour_hex": "#9fc4e6", "gauge_awg": 10}]
	_draw_bundle(start, drag_board, conductors, conductors.size() == 1)
	draw_circle(drag_board, 12.0, Color(COL_LAMP, 0.9))
