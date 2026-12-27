extends Control
## One workshop level: HUD, board, instruction card, bottom bar, intro, pause and why panels.
## All rules live in WorkshopState; this screen handles presentation and input routing.

signal back_to_title
signal open_glossary
signal open_settings
signal level_finished(level_id: String, summary: Dictionary)

const Levels := preload("res://core/levels.gd")
const WorkshopState := preload("res://core/workshop_state.gd")
const BoardView := preload("res://scripts/board_view.gd")

const COL_NIGHT := Color("#0b1220")
const COL_PANEL := Color("#142033")
const COL_RAISED := Color("#1b2c45")
const COL_HAIRLINE := Color("#34557a")
const COL_ICE := Color("#9fc4e6")
const COL_SNOW := Color("#e7f0f9")
const COL_MUTED := Color("#8caed1")
const COL_LAMP := Color("#f7c948")
const COL_LAMP_TEXT := Color("#141a24")
const COL_ERR_SLATE := Color("#263243")
const COL_ERR_AMBER := Color("#e0a03a")

const CARD_POS := Vector2(16, 876)
const CARD_SIZE := Vector2(688, 164)

var level: Dictionary = {}
var state: RefCounted = null

var _board: Control
var _phase_label: Label
var _timer_label: Label
var _power_label: Label
var _melt_label: Label
var _melt_fill: ColorRect
var _card_content: Control
var _instruction_label: Label
var _target_label: Label
var _why_button: Button
var _breaker_row: HBoxContainer
var _continue_button: Button
var _why_panel: PanelContainer
var _why_title: Label
var _why_body: Label
var _intro_overlay: Control
var _intro_overline: Label
var _intro_heading: Label
var _intro_body: Label
var _intro_real: Label
var _intro_hint: Label
var _intro_button: Button
var _pause_overlay: Control
var _started: bool = false
var _paused: bool = false
var _animating: bool = false
var _armed: String = ""
var _why_term: String = ""
var _finished: bool = false
var _breaker_step_shown: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	set_process(true)


# ------------------------------------------------------------------ UI construction

func _panel_style(bg: Color, border: Color, width: int, radius: int, margin: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(float(margin))
	return sb


func _make_label(parent: Node, text: String, pos: Vector2, sz: Vector2, font_size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = sz
	l.add_theme_font_size_override("font_size", font_size)
	l.modulate = color
	l.horizontal_alignment = align as HorizontalAlignment
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _make_button(parent: Node, text: String, pos: Vector2, sz: Vector2, bg: Color, fg: Color, font_size: int = 24) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = sz
	b.custom_minimum_size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_focus_color", fg)
	var normal := _panel_style(bg, COL_HAIRLINE, 2, 12, 8)
	var hover := _panel_style(bg.lightened(0.14), COL_ICE, 3, 12, 8)
	var pressed := _panel_style(bg.darkened(0.12), COL_ICE, 3, 12, 8)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", hover)
	parent.add_child(b)
	return b


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.name = "WorkshopBackground"
	bg.color = COL_NIGHT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# HUD
	var hud := Panel.new()
	hud.name = "Hud"
	hud.position = Vector2(0, 0)
	hud.size = Vector2(720, 112)
	hud.add_theme_stylebox_override("panel", _panel_style(COL_PANEL, COL_HAIRLINE, 2, 0))
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	_phase_label = _make_label(hud, "PHASE", Vector2(18, 12), Vector2(490, 30), 20, COL_ICE)
	_timer_label = _make_label(hud, "00:00", Vector2(556, 10), Vector2(148, 32), 24, COL_SNOW, HORIZONTAL_ALIGNMENT_RIGHT)
	_power_label = _make_label(hud, "Power 0 W", Vector2(18, 58), Vector2(250, 34), 22, COL_SNOW)
	_melt_label = _make_label(hud, "Snow melt 0%", Vector2(280, 58), Vector2(230, 34), 20, COL_ICE)
	var track := ColorRect.new()
	track.color = COL_RAISED
	track.position = Vector2(512, 70)
	track.size = Vector2(190, 12)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(track)
	_melt_fill = ColorRect.new()
	_melt_fill.color = COL_ICE
	_melt_fill.position = Vector2(512, 70)
	_melt_fill.size = Vector2(0, 12)
	_melt_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_melt_fill)

	# Board
	_board = BoardView.new()
	_board.name = "Board"
	_board.position = Vector2(0, 112)
	_board.size = Vector2(720, 760)
	_board.set_reduced_motion(Settings.reduced_motion)
	_board.node_clicked.connect(_handle_node_clicked)
	_board.drag_dropped.connect(_handle_drag_dropped)
	_board.animation_finished.connect(_on_animation_finished)
	add_child(_board)

	# Instruction card
	var card := PanelContainer.new()
	card.name = "InstructionCard"
	card.position = CARD_POS
	card.size = CARD_SIZE
	card.add_theme_stylebox_override("panel", _panel_style(COL_PANEL, COL_HAIRLINE, 3, 20, 0))
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(card)
	_card_content = Control.new()
	_card_content.custom_minimum_size = CARD_SIZE
	_card_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(_card_content)
	_instruction_label = _make_label(_card_content, "Instruction", Vector2(14, 6), Vector2(568, 92), 20, COL_SNOW)
	_target_label = _make_label(_card_content, "Next:", Vector2(14, 100), Vector2(452, 58), 18, COL_ICE)
	_why_button = _make_button(_card_content, "Why?", Vector2(596, 10), Vector2(80, 80), COL_RAISED, COL_SNOW, 20)
	_why_button.pressed.connect(_toggle_why)
	_continue_button = _make_button(_card_content, "Continue", Vector2(484, 98), Vector2(190, 50), COL_LAMP, COL_LAMP_TEXT, 24)
	_continue_button.visible = false
	_continue_button.pressed.connect(_on_continue_pressed)
	_breaker_row = HBoxContainer.new()
	_breaker_row.position = Vector2(14, 102)
	_breaker_row.size = Vector2(452, 48)
	_breaker_row.add_theme_constant_override("separation", 10)
	_breaker_row.visible = false
	_breaker_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_content.add_child(_breaker_row)

	# Bottom bar
	var bar := Panel.new()
	bar.name = "BottomBar"
	bar.position = Vector2(16, 1052)
	bar.size = Vector2(688, 128)
	bar.add_theme_stylebox_override("panel", _panel_style(COL_PANEL, COL_HAIRLINE, 3, 20))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	var labels := ["Glossary", "Settings", "Restart", "Title"]
	for i in labels.size():
		var b := _make_button(bar, labels[i], Vector2(14 + float(i) * 167.0, 22), Vector2(157, 84), COL_RAISED, COL_SNOW, 22)
		match i:
			0: b.pressed.connect(func() -> void: open_glossary.emit())
			1: b.pressed.connect(func() -> void: open_settings.emit())
			2: b.pressed.connect(_restart)
			3: b.pressed.connect(func() -> void: back_to_title.emit())

	# Why panel
	_why_panel = PanelContainer.new()
	_why_panel.name = "WhyPanel"
	_why_panel.position = Vector2(24, 596)
	_why_panel.size = Vector2(672, 270)
	_why_panel.add_theme_stylebox_override("panel", _panel_style(COL_ERR_SLATE, COL_ICE, 3, 18, 18))
	_why_panel.visible = false
	add_child(_why_panel)
	var why_box := VBoxContainer.new()
	why_box.add_theme_constant_override("separation", 8)
	_why_panel.add_child(why_box)
	_why_title = Label.new()
	_why_title.add_theme_font_size_override("font_size", 24)
	_why_title.modulate = COL_LAMP
	_why_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why_box.add_child(_why_title)
	_why_body = Label.new()
	_why_body.add_theme_font_size_override("font_size", 20)
	_why_body.modulate = COL_SNOW
	_why_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why_box.add_child(_why_body)
	var why_close := Button.new()
	why_close.text = "Close"
	why_close.custom_minimum_size = Vector2(0, 52)
	why_close.focus_mode = Control.FOCUS_NONE
	why_close.add_theme_font_size_override("font_size", 22)
	why_close.add_theme_color_override("font_color", COL_SNOW)
	why_close.add_theme_stylebox_override("normal", _panel_style(COL_RAISED, COL_HAIRLINE, 2, 10, 6))
	why_close.add_theme_stylebox_override("hover", _panel_style(COL_RAISED.lightened(0.1), COL_ICE, 2, 10, 6))
	why_close.pressed.connect(func() -> void: _why_panel.visible = false)
	why_box.add_child(why_close)

	_build_intro_overlay()
	_build_pause_overlay()


func _build_intro_overlay() -> void:
	_intro_overlay = Control.new()
	_intro_overlay.name = "IntroOverlay"
	_intro_overlay.position = Vector2(0, 112)
	_intro_overlay.size = Vector2(720, 1068)
	add_child(_intro_overlay)
	var scrim := ColorRect.new()
	scrim.color = Color(COL_NIGHT, 0.82)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_intro_overlay.add_child(scrim)
	var card := PanelContainer.new()
	card.position = Vector2(48, 60)
	card.size = Vector2(624, 672)
	card.add_theme_stylebox_override("panel", _panel_style(COL_PANEL, COL_ICE, 3, 20, 0))
	_intro_overlay.add_child(card)
	var content := Control.new()
	content.custom_minimum_size = Vector2(624, 672)
	card.add_child(content)
	_intro_overline = _make_label(content, "PHASE", Vector2(28, 16), Vector2(568, 26), 18, COL_ICE)
	_intro_heading = _make_label(content, "Title", Vector2(28, 42), Vector2(568, 46), 32, COL_SNOW)
	_intro_body = _make_label(content, "", Vector2(28, 92), Vector2(568, 232), 21, COL_SNOW)
	var real_panel := Panel.new()
	real_panel.position = Vector2(20, 332)
	real_panel.size = Vector2(584, 174)
	real_panel.add_theme_stylebox_override("panel", _panel_style(COL_RAISED, COL_HAIRLINE, 2, 10, 0))
	real_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(real_panel)
	_make_label(content, "IN THE REAL WORLD", Vector2(38, 342), Vector2(548, 22), 15, COL_LAMP)
	_intro_real = _make_label(content, "", Vector2(38, 368), Vector2(548, 128), 18, COL_SNOW)
	_intro_hint = _make_label(content, "Every move has a one-sentence instruction; the blinking yellow\noutline shows what to touch next. Why? explains the term in play.", Vector2(28, 518), Vector2(568, 64), 16, COL_MUTED)
	_intro_button = _make_button(content, "Start wiring", Vector2(28, 590), Vector2(568, 62), COL_LAMP, COL_LAMP_TEXT, 25)
	_intro_button.pressed.connect(_start_from_intro)


func _build_pause_overlay() -> void:
	_pause_overlay = Control.new()
	_pause_overlay.name = "PauseOverlay"
	_pause_overlay.position = Vector2(0, 112)
	_pause_overlay.size = Vector2(720, 1068)
	_pause_overlay.visible = false
	add_child(_pause_overlay)
	var scrim := ColorRect.new()
	scrim.color = Color(COL_NIGHT, 0.85)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_overlay.add_child(scrim)
	var card := PanelContainer.new()
	card.position = Vector2(80, 300)
	card.size = Vector2(560, 440)
	card.add_theme_stylebox_override("panel", _panel_style(COL_PANEL, COL_ICE, 3, 20, 0))
	_pause_overlay.add_child(card)
	var content := Control.new()
	content.custom_minimum_size = Vector2(560, 440)
	card.add_child(content)
	_make_label(content, "Paused", Vector2(28, 22), Vector2(504, 46), 34, COL_SNOW, HORIZONTAL_ALIGNMENT_CENTER)
	var resume := _make_button(content, "Resume", Vector2(28, 86), Vector2(504, 74), COL_LAMP, COL_LAMP_TEXT, 26)
	resume.pressed.connect(func() -> void: _set_paused(false))
	var restart := _make_button(content, "Restart this lesson", Vector2(28, 176), Vector2(504, 74), COL_RAISED, COL_SNOW, 24)
	restart.pressed.connect(func() -> void:
		_set_paused(false)
		_restart())
	var quit := _make_button(content, "Back to title", Vector2(28, 266), Vector2(504, 74), COL_RAISED, COL_SNOW, 24)
	quit.pressed.connect(func() -> void:
		_set_paused(false)
		back_to_title.emit())
	_make_label(content, "The timer and snow melt pause while this panel is open.", Vector2(28, 360), Vector2(504, 56), 19, COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER)


# ------------------------------------------------------------------ level lifecycle

func start_level(p_level: Dictionary, autostart: bool = false) -> void:
	level = p_level
	state = WorkshopState.new(level)
	_started = false
	_paused = false
	_animating = false
	_armed = ""
	_finished = false
	_breaker_step_shown = false
	_clear_error_visuals()
	_why_panel.visible = false
	_pause_overlay.visible = false
	_continue_button.visible = false
	_board.set_state(state)
	_board.set_reduced_motion(Settings.reduced_motion)
	_board.input_enabled = true
	_board.set_highlighted([])
	_phase_label.text = str(level.get("phase_label", ""))
	_intro_overline.text = str(level.get("phase_label", ""))
	_intro_heading.text = str(level.get("title", ""))
	var intro := str(level.get("intro_text", ""))
	var sub := str(level.get("subtitle", ""))
	_intro_body.text = ("%s\n\n%s" % [sub, intro]).strip_edges()
	_intro_real.text = str(level.get("real_world", ""))
	if autostart:
		_intro_overlay.visible = false
		_started = true
		_refresh_step_ui()
	else:
		_intro_overlay.visible = true
		_instruction_label.text = "Read the goal, then tap Start wiring."
		_target_label.text = ""
		_clear_breaker_row()
	_update_hud()


func _start_from_intro() -> void:
	if _finished:
		return
	_intro_overlay.visible = false
	_started = true
	Sfx.play("ui_start")
	_refresh_step_ui()


func _restart() -> void:
	if level.is_empty():
		return
	start_level(level, true)


func _handle_drag(from_id: String, to_id: String) -> void:
	_handle_drag_dropped(from_id, to_id)


# ------------------------------------------------------------------ input handling

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if event.is_action_pressed("skip"):
			if _animating:
				_board.skip_animation()
				get_viewport().set_input_as_handled()
		elif event.is_action_pressed("cancel"):
			if _why_panel.visible:
				_why_panel.visible = false
			elif _started and not _finished and not _intro_overlay.visible:
				_set_paused(not _paused)
			get_viewport().set_input_as_handled()


func _set_paused(value: bool) -> void:
	if value and (not _started or _finished):
		return
	_paused = value
	_pause_overlay.visible = value
	_board.input_enabled = not value and not _animating


func _handle_node_clicked(node_id: String) -> void:
	if not _started or _paused or _animating or state == null:
		return
	if state.completed:
		return
	var step: Dictionary = state.current_step()
	if step.is_empty():
		return
	var action := str(step.get("action", ""))
	if action == "route":
		var source := str(step.get("source", ""))
		var target := str(step.get("target", ""))
		if _armed == "" and node_id == source:
			_armed = source
			_board.set_armed(source)
			Sfx.play("ui_pick")
			_update_target_label("Cable picked up. Now tap the blinking %s." % _node_display(target))
			return
		if _armed != "" and node_id == target:
			_armed = ""
			_board.set_armed("")
			var routed: Dictionary = state.route_to(node_id)
			_apply_result(routed)
			return
		if _armed != "" and node_id == source:
			_armed = ""
			_board.set_armed("")
			_refresh_step_ui()
			return
		if _armed == "" and node_id == target:
			var need: Dictionary = state.interact(node_id)
			_apply_result(need)
			return
		var explained: Dictionary = state.interact(node_id)
		_apply_result(explained)
		return
	if action == "connect":
		var cid := str(step.get("connector", ""))
		if node_id != cid:
			_apply_result(state.interact(node_id))
			return
		var count: int = state.arriving_conductors(cid).size()
		var result: Dictionary = state.interact(node_id)
		if result["ok"]:
			_start_seating_animation([cid], {cid: count})
		else:
			_apply_result(result)
		return
	if action == "connect_group":
		var group: Array = step.get("connectors", [])
		if not (node_id in group):
			_apply_result(state.interact(node_id))
			return
		var counts: Dictionary = {}
		for gid in group:
			counts[str(gid)] = state.arriving_conductors(str(gid)).size()
		var grouped: Dictionary = state.interact(node_id)
		if grouped["ok"]:
			_start_seating_animation(group, counts)
		else:
			_apply_result(grouped)
		return
	if action == "breaker":
		var hint: Dictionary = state.interact(node_id)
		if node_id == str(step.get("breaker", "")):
			_show_breaker_options(step)
			_show_error({"message": str(hint.get("message", "Choose a breaker rating.")), "term": "Breaker", "code": "choose_rating"})
		else:
			_apply_result(hint)
		return
	_apply_result(state.interact(node_id))


func _handle_drag_dropped(from_id: String, to_id: String) -> void:
	if not _started or _paused or _animating or state == null or state.completed:
		return
	var step: Dictionary = state.current_step()
	if step.is_empty():
		return
	if str(step.get("action", "")) != "route":
		_handle_node_clicked(to_id)
		return
	if from_id != str(step.get("source", "")):
		_show_error({"message": "Start the drag from the blinking cable end on the source component.", "term": ""})
		return
	_armed = ""
	_board.set_armed("")
	_apply_result(state.route_to(to_id))


func _on_breaker_choice(rating: float) -> void:
	if not _started or _paused or _animating or state == null:
		return
	var result: Dictionary = state.choose_breaker(rating)
	if result["ok"]:
		_clear_error_visuals()
		_refresh_step_ui()
		Sfx.play("ui_ok")
	else:
		_show_error(result)


# ------------------------------------------------------------------ animations

func _start_seating_animation(connector_ids: Array, counts: Dictionary) -> void:
	_animating = true
	_board.input_enabled = false
	_board.set_highlighted([])
	_clear_error_visuals()
	_instruction_label.text = "Opening the lever, seating every conductor one by one, closing the lever..."
	_target_label.text = "Tap Skip (Enter) to finish the animation instantly."
	_clear_breaker_row()
	_board.play_seat_animation(connector_ids, counts)


func _on_animation_finished() -> void:
	if not _animating:
		return
	_animating = false
	_board.input_enabled = not _paused
	_refresh_step_ui()


# ------------------------------------------------------------------ UI refresh

func _node_display(node_id: String) -> String:
	var n: Dictionary = state.node(node_id) if state != null else {}
	if n.is_empty():
		return "target"
	var text := str(n.get("label", node_id)).replace("\n", " ")
	if str(n.get("kind", "")) == "connector":
		return "lever connector (%s)" % text
	if str(n.get("subtype", "")) in ["breaker", "pcc", "isolator", "transfer", "switch"]:
		return text
	return text


func _refresh_step_ui() -> void:
	if state == null:
		return
	_armed = ""
	_board.set_armed("")
	_clear_breaker_row()
	_clear_error_visuals()
	if state.completed:
		_instruction_label.text = str(level.get("done_text", "All wired."))
		_board.set_highlighted([])
		_why_term = "Microgrid"
		_target_label.modulate = COL_ICE
		_continue_button.visible = state.all_thawed()
		_update_completion_target()
		return
	var step: Dictionary = state.current_step()
	_instruction_label.text = str(step.get("instruction", ""))
	_why_term = str(step.get("term", ""))
	var hl: Array = state.highlighted_nodes()
	_board.set_highlighted(hl)
	_target_label.modulate = COL_ICE
	if str(step.get("action", "")) == "breaker":
		_show_breaker_options(step)
		var names: Array = []
		for opt in step.get("options", []):
			names.append("%d A" % int(opt))
		_target_label.text = "Tap the breaker, then choose %s." % ", ".join(names)
	else:
		var label := "Next: "
		if hl.size() == 1:
			label += _node_display(str(hl[0]))
		elif hl.size() == 2 and str(step.get("action", "")) == "route":
			label += "drag the cable end from %s to %s" % [_node_display(str(hl[0])), _node_display(str(hl[1]))]
		elif hl.size() > 1:
			label += "any of the %d blinking lever connectors" % hl.size()
		else:
			label += "follow the instruction"
		_target_label.text = label


func _update_target_label(text: String) -> void:
	_target_label.modulate = COL_ICE
	_target_label.text = text


func _update_completion_target() -> void:
	if state == null or not state.completed:
		return
	var melt_percent := int(round((1.0 - state.snow_fraction()) * 100.0))
	if state.all_thawed():
		_target_label.text = "Snow 100% melted. Tap Continue."
		_continue_button.visible = true
	else:
		_target_label.text = "Snow melt %d%% - watch it melt, or wait for Continue." % melt_percent
		_continue_button.visible = false


func _show_error(result: Dictionary) -> void:
	_target_label.modulate = COL_SNOW
	var msg := str(result.get("message", "That did not work."))
	_target_label.text = "! " + msg
	_target_label.add_theme_color_override("font_color", COL_ERR_AMBER)
	if _breaker_row.visible:
		_breaker_row.visible = false
		_breaker_step_shown = false
	_target_label.visible = true
	Sfx.play("ui_error")
	# Keep the Why? panel pointing at the term involved in the error.
	var term := str(result.get("term", ""))
	if term != "":
		_why_term = term


func _clear_error_visuals() -> void:
	_target_label.add_theme_color_override("font_color", COL_ICE)
	_target_label.visible = true


func _apply_result(result: Dictionary) -> void:
	if result.get("ok", false):
		_clear_error_visuals()
		_refresh_step_ui()
		Sfx.play("ui_ok")
		_update_completion_target()
	else:
		_show_error(result)


func _clear_breaker_row() -> void:
	_breaker_step_shown = false
	_breaker_row.visible = false
	_target_label.visible = true
	for child in _breaker_row.get_children():
		child.queue_free()


func _show_breaker_options(step: Dictionary) -> void:
	if _breaker_step_shown:
		return
	_breaker_step_shown = true
	for child in _breaker_row.get_children():
		child.queue_free()
	for option in step.get("options", []):
		var rating := float(option)
		var b := Button.new()
		b.text = "%d A" % int(rating)
		b.custom_minimum_size = Vector2(140, 44)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 21)
		b.add_theme_color_override("font_color", COL_SNOW)
		b.add_theme_stylebox_override("normal", _panel_style(COL_RAISED, COL_HAIRLINE, 2, 10, 6))
		b.add_theme_stylebox_override("hover", _panel_style(COL_RAISED.lightened(0.14), COL_LAMP, 3, 10, 6))
		b.add_theme_stylebox_override("pressed", _panel_style(COL_RAISED.darkened(0.1), COL_ICE, 3, 10, 6))
		b.pressed.connect(func() -> void: _on_breaker_choice(rating))
		_breaker_row.add_child(b)
	_breaker_row.visible = true
	_target_label.visible = false


func _on_continue_pressed() -> void:
	if state == null or _finished:
		return
	_finished = true
	Sfx.play("ui_complete")
	level_finished.emit(str(level.get("id", "")), state.summary())


func _toggle_why() -> void:
	if _why_panel.visible:
		_why_panel.visible = false
		return
	var term := _why_term
	var entry: Dictionary = Glossary.get_entry(term)
	if entry.is_empty():
		entry = Glossary.get_entry("Lever connector")
		term = "Lever connector"
	_why_title.text = str(entry.get("term", term))
	_why_body.text = "%s\n\nWhy it matters: %s" % [str(entry.get("definition", "")), str(entry.get("why", ""))]
	_why_panel.visible = true
	Sfx.play("ui_open")


func _update_hud() -> void:
	if state == null:
		return
	_timer_label.text = "%02d:%02d" % [floori(state.elapsed_s / 60.0), int(state.elapsed_s) % 60]
	_power_label.text = "Power %d W" % int(state.power_w)
	var melt_fraction: float = 1.0 - state.snow_fraction()
	if state.snow_zones.is_empty():
		melt_fraction = 0.0
	_melt_label.text = "Snow melt %d%%" % int(round(melt_fraction * 100.0))
	_melt_fill.size.x = 190.0 * clampf(melt_fraction, 0.0, 1.0)


func _process(delta: float) -> void:
	if state == null:
		return
	if _started and not _paused:
		state.tick(delta)
	_update_hud()
	if _started and state.completed and not _animating:
		_update_completion_target()


# ------------------------------------------------------------------ test hooks

func debug_click(node_id: String) -> void:
	_handle_node_clicked(node_id)


func debug_drop(from_id: String, to_id: String) -> void:
	_handle_drag_dropped(from_id, to_id)


func debug_choose_breaker(rating: float) -> void:
	_on_breaker_choice(rating)


func debug_start() -> void:
	_start_from_intro()


func debug_skip_animation() -> void:
	if _animating:
		_board.skip_animation()


func debug_advance_time(seconds: float) -> void:
	if state == null or _paused:
		return
	state.tick(seconds)
	_update_hud()
	if state.completed:
		_update_completion_target()


func debug_continue_visible() -> bool:
	return _continue_button.visible


func debug_press_continue() -> void:
	_on_continue_pressed()


## Drive the current level through the same handlers a player's taps use.
## Intended for reduced-motion / headless E2E runs where seating animations finish instantly.
func debug_solve_level() -> Dictionary:
	if state == null:
		return {"ok": false, "message": "no level"}
	if not _started:
		_start_from_intro()
	var guard := 0
	while not state.completed and guard < 300:
		guard += 1
		var step: Dictionary = state.current_step()
		if step.is_empty():
			return {"ok": false, "message": "no current step"}
		var before: int = state.step_index
		match str(step.get("action", "")):
			"route":
				_handle_drag_dropped(str(step.get("source", "")), str(step.get("target", "")))
			"connect":
				_handle_node_clicked(str(step.get("connector", "")))
			"connect_group":
				var group: Array = step.get("connectors", [])
				if not group.is_empty():
					_handle_node_clicked(str(group[0]))
			"switch":
				_handle_node_clicked(str(step.get("switch", "")))
			"breaker":
				_handle_node_clicked(str(step.get("breaker", "")))
				for option in step.get("options", []):
					_on_breaker_choice(float(option))
					if state.step_index != before:
						break
			_:
				return {"ok": false, "message": "unknown action"}
		if state.step_index == before:
			return {"ok": false, "message": "step did not advance: %s" % str(step.get("instruction", ""))}
	if not state.completed:
		return {"ok": false, "message": "level did not complete"}
	return {"ok": true, "summary": state.summary()}


func apply_settings() -> void:
	if _board != null:
		_board.set_reduced_motion(Settings.reduced_motion)


func is_completed() -> bool:
	return state != null and state.completed
