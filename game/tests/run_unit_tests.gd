extends SceneTree
## Headless unit test runner for the engine-free (and lightly engine-touching) logic.
## Usage: godot --headless --path game --script res://tests/run_unit_tests.gd
## Each test function returns "" on success or a message on failure.

const SUITES := [
	"res://tests/test_game_info.gd",
	"res://tests/test_audio_assets.gd",
	"res://tests/test_assets.gd",
	"res://tests/test_data.gd",
	"res://tests/test_data_layer.gd",
	"res://tests/test_electrical.gd",
	"res://tests/test_snow.gd",
	"res://tests/test_workshop_state.gd",
	"res://tests/test_units.gd",
	"res://tests/test_view_frame.gd",
]


func _initialize() -> void:
	var passed := 0
	var failed := 0
	for path in SUITES:
		var script: Script = load(path)
		if script == null:
			failed += 1
			printerr("FAIL could not load suite ", path)
			continue
		var suite: Object = script.new()
		for method in suite.get_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			var result: Variant = suite.call(method_name)
			if result == "" or result == null:
				passed += 1
				print("PASS ", path.get_file(), "::", method_name)
			else:
				failed += 1
				printerr("FAIL ", path.get_file(), "::", method_name, " - ", str(result))
		if suite.has_method("cleanup"):
			suite.call("cleanup")
		if suite is RefCounted:
			pass
		else:
			suite.free()
	print("UNIT_TESTS passed=%d failed=%d" % [passed, failed])
	quit(1 if failed > 0 else 0)
