extends Control
## App shell: title screen, workshop host, results, settings, glossary and legal modals.
## Also hosts the headless E2E run (--e2e) that drives every level through the real UI handlers.

const GameInfo := preload("res://core/game_info.gd")
const Snowfield := preload("res://scripts/snowfield.gd")
const Levels := preload("res://core/levels.gd")
const Workshop := preload("res://scripts/workshop.gd")
const Units := preload("res://core/units.gd")

var _title_root: Control
var _title_label: Label
var _version_label: Label
var _start_button: Button
var _deep_button: Button
var _settings_button: Button
var _about_button: Button
var _workshop: Control
var _modal: PanelContainer
var _modal_body: VBoxContainer
var _main_index: int = 0
var _e2e_enabled: bool = false
var _last_e2e_json: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_title_screen()
	_build_modal()
	Sfx.start_music()
	_detect_e2e()
	if "--e2e" in OS.get_cmdline_user_args():
		_run_e2e_smoke.call_deferred()


func _detect_e2e() -> void:
	if not OS.has_feature("web"):
		return
	if not Engine.has_singleton("JavaScriptBridge"):
		return
	var bridge: Object = Engine.get_singleton("JavaScriptBridge")
	var query: Variant = bridge.call("eval", "window.location.search", true)
	_e2e_enabled = str(query).find("e2e=1") >= 0


func _process(_delta: float) -> void:
	if _e2e_enabled:
		_publish_e2e()


func _publish_e2e() -> void:
	var encoded := JSON.stringify(_e2e_snapshot())
	if encoded == _last_e2e_json:
		return
	_last_e2e_json = encoded
	var bridge: Object = Engine.get_singleton("JavaScriptBridge")
	var script := "window.__coldStartE2E = JSON.parse(%s);" % JSON.stringify(encoded)
	bridge.call("eval", script, true)


func _collect_buttons(root: Node, out: Array) -> void:
	if root is Button:
		var b := root as Button
		if b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion():
			var rect := b.get_global_rect()
			if rect.size.x > 1.0 and rect.size.y > 1.0:
				out.append({
					"name": str(b.name),
					"text": b.text,
					"x": rect.position.x,
					"y": rect.position.y,
					"w": rect.size.x,
					"h": rect.size.y,
				})
	for child in root.get_children():
		_collect_buttons(child, out)


func _e2e_snapshot() -> Dictionary:
	var snap := {
		"screen": "title",
		"title_visible": _title_root.visible,
		"workshop_visible": _workshop != null and _workshop.visible,
		"modal_visible": _modal.visible,
		"modal_heading": "",
		"modal_lines": [],
		"buttons": [],
		"level_id": "",
		"level_title": "",
		"step_index": 0,
		"step_count": 0,
		"step_action": "",
		"step_source": "",
		"step_target": "",
		"step_connector": "",
		"step_connectors": [],
		"step_switch": "",
		"step_breaker": "",
		"step_options": [],
		"animating": false,
		"instruction": "",
		"target_text": "",
		"done_text": "",
		"power_text": "",
		"melt_text": "",
		"completed": false,
		"all_thawed": false,
		"continue_visible": false,
		"board_input_enabled": false,
		"camera_settled": true,
		"camera": {},
		"board_targets": [],
		"houses": [],
		"last_error": {},
		"modal_open": false,
		"finished": false,
		"audio": Sfx.debug_snapshot(),
	}
	if _modal.visible:
		snap["screen"] = "modal"
		var heading: Node = _modal_body.get_node_or_null("ModalHeading")
		if heading is Label:
			snap["modal_heading"] = (heading as Label).text
		var lines: Array = []
		for child in _modal_body.get_children():
			if child is Label and not child.is_queued_for_deletion():
				lines.append((child as Label).text)
		snap["modal_lines"] = lines
		var modal_buttons: Array = []
		_collect_buttons(_modal, modal_buttons)
		snap["buttons"] = modal_buttons
	if _workshop != null and _workshop.visible:
		var ws: Dictionary = _workshop.debug_snapshot()
		for key in ws:
			snap[key] = ws[key]
		if _modal.visible:
			snap["screen"] = "modal"
			snap["modal_open"] = true
			var modal_buttons2: Array = []
			_collect_buttons(_modal, modal_buttons2)
			snap["buttons"] = modal_buttons2
		else:
			var ws_buttons: Array = _workshop.snapshot_buttons()
			snap["buttons"] = ws_buttons
	elif _title_root.visible and not _modal.visible:
		var title_buttons: Array = []
		_collect_buttons(_title_root, title_buttons)
		snap["buttons"] = title_buttons
	else:
		# Modal over the title screen (Deep Wiring, Settings, Glossary, About).
		var modal_buttons3: Array = []
		_collect_buttons(_modal, modal_buttons3)
		snap["buttons"] = modal_buttons3
	return snap


# ------------------------------------------------------------------ title

func _build_title_screen() -> void:
	_title_root = Control.new()
	_title_root.name = "TitleRoot"
	_title_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_title_root)

	var bg := ColorRect.new()
	bg.name = "Background"
	bg.color = Color(0.043, 0.071, 0.118)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_root.add_child(bg)

	var snowfield: Control = Snowfield.new()
	snowfield.name = "Snowfield"
	snowfield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_root.add_child(snowfield)

	var root := VBoxContainer.new()
	root.name = "TitleColumn"
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 48
	root.offset_right = -48
	root.offset_top = 56
	root.offset_bottom = -56
	_title_root.add_child(root)

	var spirit := Label.new()
	spirit.text = "WINTER MICROGRID WORKSHOP"
	spirit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spirit.modulate = Color(0.62, 0.78, 0.93)
	spirit.add_theme_font_size_override("font_size", 22)
	root.add_child(spirit)

	_title_label = Label.new()
	_title_label.name = "TitleLabel"
	_title_label.text = GameInfo.TITLE
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.modulate = Color(0.94, 0.97, 1.0)
	_title_label.add_theme_font_size_override("font_size", 56)
	root.add_child(_title_label)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 40)
	root.add_child(spacer)

	var tagline := Label.new()
	tagline.name = "TaglineLabel"
	tagline.text = GameInfo.TAGLINE
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tagline.modulate = Color(0.76, 0.86, 0.95)
	tagline.add_theme_font_size_override("font_size", 24)
	root.add_child(tagline)

	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(0, 48)
	root.add_child(spacer2)

	_start_button = _make_button("StartButton", "Start the Workshop", Color(0.97, 0.79, 0.28), Color(0.08, 0.1, 0.14))
	_start_button.pressed.connect(func() -> void: _start_main(0))
	root.add_child(_start_button)

	_deep_button = _make_button("DeepButton", "Deep Wiring", Color(0.16, 0.27, 0.42), Color(0.92, 0.96, 1.0))
	_deep_button.pressed.connect(_show_deep_menu)
	root.add_child(_deep_button)

	_settings_button = _make_button("SettingsButton", "Settings", Color(0.16, 0.27, 0.42), Color(0.92, 0.96, 1.0))
	_settings_button.pressed.connect(_show_settings)
	root.add_child(_settings_button)

	_about_button = _make_button("AboutButton", "About & Legal", Color(0.16, 0.27, 0.42), Color(0.92, 0.96, 1.0))
	_about_button.pressed.connect(_show_about)
	root.add_child(_about_button)

	var grow := Control.new()
	grow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(grow)

	_version_label = Label.new()
	_version_label.name = "VersionLabel"
	_version_label.text = "v%s  -  %s" % [GameInfo.VERSION, GameInfo.DISCLAIMER]
	_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_version_label.modulate = Color(0.55, 0.68, 0.82)
	_version_label.add_theme_font_size_override("font_size", 18)
	root.add_child(_version_label)


func _make_button(node_name: String, text: String, bg: Color, fg: Color) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = Vector2(0, 92)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 30)
	button.add_theme_color_override("font_color", fg)
	button.add_theme_color_override("font_hover_color", fg)
	button.add_theme_color_override("font_pressed_color", fg)
	button.add_theme_color_override("font_focus_color", fg)
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.set_corner_radius_all(18)
	normal.content_margin_left = 24
	normal.content_margin_right = 24
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = bg.lightened(0.14)
	hover.border_color = Color(0.97, 0.79, 0.28)
	hover.set_border_width_all(3)
	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = bg.darkened(0.12)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	return button


# ------------------------------------------------------------------ modal host

func _build_modal() -> void:
	_modal = PanelContainer.new()
	_modal.name = "Modal"
	_modal.visible = false
	_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal.offset_left = 40
	_modal.offset_right = -40
	_modal.offset_top = 170
	_modal.offset_bottom = -120
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.13, 0.21)
	style.border_color = Color(0.38, 0.56, 0.78)
	style.set_border_width_all(3)
	style.set_corner_radius_all(20)
	style.set_content_margin_all(24)
	_modal.add_theme_stylebox_override("panel", style)
	add_child(_modal)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_modal.add_child(scroll)

	_modal_body = VBoxContainer.new()
	_modal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_body.add_theme_constant_override("separation", 14)
	scroll.add_child(_modal_body)


func _set_modal_bounds(compact: bool = false, tall: bool = false) -> void:
	if tall:
		_modal.offset_top = 110
		_modal.offset_bottom = -100
	elif compact:
		_modal.offset_top = 250
		_modal.offset_bottom = -540
	else:
		_modal.offset_top = 170
		_modal.offset_bottom = -140


func _open_modal(heading: String) -> void:
	_set_modal_bounds()
	for child in _modal_body.get_children():
		_modal_body.remove_child(child)
		child.queue_free()
	var title := Label.new()
	title.name = "ModalHeading"
	title.text = heading
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.modulate = Color(0.97, 0.79, 0.28)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 34)
	_modal_body.add_child(title)
	_modal.visible = true
	if _workshop != null and _workshop.visible:
		_workshop.set_modal_open(true)


func _hide_modal() -> void:
	_modal.visible = false
	if _workshop != null and _workshop.visible:
		_workshop.set_modal_open(false)


func _add_modal_text(text: String, font_size: int = 22, color: Color = Color(0.88, 0.93, 0.98)) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.modulate = color
	label.add_theme_font_size_override("font_size", font_size)
	_modal_body.add_child(label)
	return label


func _add_modal_button(node_name: String, text: String, bg: Color, fg: Color, on_pressed: Callable) -> Button:
	var button := _make_button(node_name, text, bg, fg)
	button.custom_minimum_size = Vector2(0, 84)
	button.add_theme_font_size_override("font_size", 26)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(on_pressed)
	_modal_body.add_child(button)
	return button


func _add_close_button() -> void:
	_add_modal_button("CloseButton", "Close", Color(0.24, 0.4, 0.58), Color(0.95, 0.97, 1.0), _hide_modal)


# ------------------------------------------------------------------ workshop hosting

func _ensure_workshop() -> void:
	if _workshop != null:
		return
	_workshop = Workshop.new()
	_workshop.name = "Workshop"
	_workshop.position = Vector2.ZERO
	_workshop.size = Vector2(720, 1280)
	_workshop.back_to_title.connect(_on_workshop_back)
	_workshop.open_glossary.connect(_show_glossary)
	_workshop.open_settings.connect(_show_settings)
	_workshop.level_finished.connect(_on_level_finished)
	add_child(_workshop)
	# Keep the modal host above the workshop.
	move_child(_workshop, _modal.get_index())


func _launch_level(level: Dictionary, autostart: bool) -> void:
	_ensure_workshop()
	_modal.visible = false
	_workshop.set_modal_open(false)
	_title_root.visible = false
	_workshop.visible = true
	_workshop.apply_settings()
	_workshop.start_level(level, autostart)


func _start_main(index: int) -> void:
	var mains: Array = Levels.ids("main")
	_main_index = clampi(index, 0, mains.size() - 1)
	_launch_level(Levels.by_id(str(mains[_main_index])), false)


func _on_workshop_back() -> void:
	if _workshop != null:
		_workshop.visible = false
		_workshop.set_modal_open(false)
	_title_root.visible = true
	_modal.visible = false
	Sfx.play("ui_open")


func _show_deep_menu() -> void:
	if _workshop != null and _workshop.visible:
		_workshop.visible = false
		_title_root.visible = true
	Sfx.play("ui_open")
	_open_modal("Deep Wiring")
	_add_modal_text("Four optional deep dives with the same checks, more steps and a shorter lesson.", 21, Color(0.72, 0.82, 0.92))
	for id in Levels.ids("deep"):
		var lv_id := str(id)
		var lv_meta: Dictionary = Levels.meta(lv_id)
		_add_modal_button("Deep_%s" % lv_id, str(lv_meta.get("title", lv_id)), Color(0.11, 0.19, 0.3), Color(0.92, 0.96, 1.0), func() -> void: _launch_level(Levels.by_id(lv_id), false))
		_add_modal_text(str(lv_meta.get("subtitle", "")), 19, Color(0.72, 0.82, 0.92))
	_add_close_button()


func _show_results(level_id: String, summary: Dictionary) -> void:
	var level: Dictionary = Levels.by_id(level_id)
	var level_meta: Dictionary = Levels.meta(level_id)
	var main_ids: Array = Levels.ids("main")
	var is_main := str(level_meta.get("difficulty", "")) == "main"
	var is_last_main := is_main and _main_index >= main_ids.size() - 1
	var heading := "Microgrid online" if is_last_main else ("Lesson complete" if is_main else "Deep dive complete")
	_open_modal(heading)
	_modal.offset_top = 230
	_modal.offset_bottom = -470
	_add_modal_text(str(level_meta.get("title", "")) + " - " + str(level.get("done_text", "")), 21, Color(0.88, 0.93, 0.98))
	var melt_percent := int(round((1.0 - float(summary.get("snow_fraction", 1.0))) * 100.0))
	var seconds := int(float(summary.get("elapsed_s", 0.0)))
	_add_modal_text("Power %s   -   Snow melted %d%%   -   Time %02d:%02d" % [Units.format_power(float(summary.get("power_w", 0.0))), melt_percent, floori(float(seconds) / 60.0), seconds % 60], 24, Color(0.97, 0.79, 0.28))
	var telemetry := str(summary.get("telemetry_text", ""))
	if telemetry.strip_edges() != "":
		_add_modal_text("Data: " + telemetry, 20, Color(0.62, 0.88, 0.96))
	if is_main and not is_last_main:
		var next_meta: Dictionary = Levels.meta(str(main_ids[_main_index + 1]))
		_add_modal_button("NextButton", "Next: " + str(next_meta.get("title", "Next")), Color(0.97, 0.79, 0.28), Color(0.08, 0.1, 0.14), func() -> void: _start_main(_main_index + 1))
	elif is_main and is_last_main:
		_add_modal_button("AgainButton", "Play again", Color(0.97, 0.79, 0.28), Color(0.08, 0.1, 0.14), func() -> void: _start_main(0))
	else:
		_add_modal_button("DeepAgainButton", "More Deep Wiring", Color(0.97, 0.79, 0.28), Color(0.08, 0.1, 0.14), _show_deep_menu)
	_add_modal_button("TitleButton", "Back to title", Color(0.16, 0.27, 0.42), Color(0.92, 0.96, 1.0), _on_workshop_back)
	_modal.visible = true


func _on_level_finished(level_id: String, summary: Dictionary) -> void:
	Sfx.play("ui_complete")
	_show_results(level_id, summary)


# ------------------------------------------------------------------ settings, glossary, about

func _show_settings() -> void:
	Sfx.play("ui_open")
	_open_modal("Settings")
	_add_setting_toggle("reduced_motion", "Reduced motion",
		"Stops the yellow highlight from blinking and makes wire seating instant. Choose this if blinking or motion is uncomfortable.",
		Settings.reduced_motion, func(v: bool) -> void:
			Settings.reduced_motion = v
			if _workshop != null:
				_workshop.apply_settings())
	_add_setting_toggle("sound", "Sound",
		"Turns interface sound effects and background music on or off. Voice prompts are not included.",
		Settings.sound_enabled, func(v: bool) -> void:
			Settings.sound_enabled = v
			Sfx.set_sound_enabled(v))
	_add_setting_toggle("contrast", "High-contrast wire labels",
		"Adds text tags (PV+, PV-, L, N, PE) beside every wire run for easier reading.",
		Settings.high_contrast_wires, func(v: bool) -> void: Settings.high_contrast_wires = v)
	_add_setting_toggle("text_size", "Larger text (115%)",
		"Scales interface text up. Useful on small phones or when reading at arm's length.",
		Settings.text_scale_percent > 100, func(v: bool) -> void: Settings.text_scale_percent = 115 if v else 100)
	_add_close_button()


func _add_setting_toggle(node_name: String, title: String, explanation: String, value: bool, on_change: Callable) -> void:
	var box := CheckButton.new()
	box.name = node_name
	box.text = title
	box.button_pressed = value
	box.custom_minimum_size = Vector2(0, 64)
	box.add_theme_font_size_override("font_size", 24)
	box.toggled.connect(func(pressed: bool) -> void:
		on_change.call(pressed)
		Sfx.play("ui_toggle"))
	_modal_body.add_child(box)
	_add_modal_text(explanation, 19, Color(0.72, 0.82, 0.92))


func _show_glossary() -> void:
	Sfx.play("ui_open")
	_open_modal("Glossary")
	_set_modal_bounds(false, true)
	_add_modal_text("Every technical name in the workshop is listed here. Tap Why? during a lesson for the term in play.", 20, Color(0.72, 0.82, 0.92))
	var entries: Array = Glossary.all_entries()
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("term", "")) < str(b.get("term", "")))
	for entry in entries:
		var e: Dictionary = entry
		var term := Label.new()
		term.text = str(e.get("term", ""))
		term.modulate = Color(0.97, 0.79, 0.28)
		term.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		term.add_theme_font_size_override("font_size", 23)
		_modal_body.add_child(term)
		var body := Label.new()
		body.text = "%s\nWhy it matters: %s" % [str(e.get("definition", "")), str(e.get("why", ""))]
		body.modulate = Color(0.88, 0.93, 0.98)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_theme_font_size_override("font_size", 19)
		_modal_body.add_child(body)
	_add_close_button()


func _show_about() -> void:
	Sfx.play("ui_open")
	_open_modal("About & Legal")
	_add_modal_text("Cold Start: Winter Microgrid Workshop is a short, browser-first training game about wiring a solar microgrid with lever connectors, then melting snow with the power you deliver.")
	_add_modal_text("Version %s. Licensed Apache-2.0. AI-assisted creation: all gameplay assets are original to this project; no pre-made assets are used. AI-generated code, copy, vector art, music and sound effects are disclosed on the itch.io page." % GameInfo.VERSION)
	_add_modal_text("Training aid only. It is not a substitute for local electrical code or a licensed electrician.")
	_add_modal_text("Open-source components: Godot Engine 4.8 (MIT). See THIRD_PARTY_NOTICES.md for the full list and license texts.")
	_add_close_button()


# ------------------------------------------------------------------ headless E2E

func _run_e2e_smoke() -> void:
	var ok := true
	var message := "OK"
	var audio: Dictionary = Sfx.debug_snapshot()
	if _title_label.text != GameInfo.TITLE or Glossary.count() < 20 or AppState.version != GameInfo.VERSION or int(audio.get("music_tracks", 0)) != 3 or int(audio.get("sfx_cues", 0)) != 7:
		ok = false
		message = "title shell audio check failed"

	# Drive the title -> workshop -> results flow for Phase 1 through real handlers.
	if ok:
		var previous_motion := Settings.reduced_motion
		Settings.reduced_motion = true
		_start_main(0)
		await get_tree().process_frame
		_workshop.debug_start()
		await get_tree().process_frame
		_workshop.debug_drop("panel", "wall")
		await get_tree().process_frame
		_workshop.debug_click("conn_pos")
		await get_tree().process_frame
		_workshop.debug_click("conn_neg")
		await get_tree().process_frame
		if not _workshop.is_completed():
			ok = false
			message = "First Light did not complete through the UI handlers"
		else:
			_workshop.debug_advance_time(15.0)
			await get_tree().process_frame
			if not _workshop.debug_continue_visible():
				ok = false
				message = "Continue button not shown after snow thawed"
			else:
				_workshop.debug_press_continue()
				await get_tree().process_frame
				var heading: Node = _modal_body.get_node_or_null("ModalHeading")
				if heading == null or not _modal.visible:
					ok = false
					message = "results modal did not open"
		Settings.reduced_motion = previous_motion

	# Solve every level through the same UI handlers the player uses.
	if ok:
		var previous_motion2 := Settings.reduced_motion
		Settings.reduced_motion = true
		for level_id in Levels.ids():
			var lv: Dictionary = Levels.by_id(str(level_id))
			_launch_level(lv, true)
			await get_tree().process_frame
			var solved: Dictionary = _workshop.debug_solve_level()
			if not solved.get("ok", false):
				ok = false
				message = "level %s failed in UI E2E: %s" % [str(lv.get("id", "")), str(solved.get("message", ""))]
				break
			if str(lv.get("telemetry", "")) != "":
				var solved_state: RefCounted = _workshop.state
				if solved_state == null or not solved_state.data_links_complete():
					ok = false
					message = "level %s did not finish its data layer in UI E2E" % str(lv.get("id", ""))
					break
				if solved_state.telemetry_text() != str(lv.get("telemetry", "")):
					ok = false
					message = "level %s telemetry mismatch in UI E2E" % str(lv.get("id", ""))
					break
			_workshop.debug_advance_time(60.0)
			await get_tree().process_frame
			if not _workshop.debug_continue_visible():
				ok = false
				message = "level %s did not melt its snow in UI E2E" % str(lv.get("id", ""))
				break
			_workshop.debug_press_continue()
			await get_tree().process_frame
		Settings.reduced_motion = previous_motion2

	print("E2E_SMOKE_OK" if ok else "E2E_SMOKE_FAIL: " + message)
	get_tree().quit(0 if ok else 1)
