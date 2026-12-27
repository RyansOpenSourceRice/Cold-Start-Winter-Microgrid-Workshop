extends Node
## Session-wide state shared between screens (autoload: AppState).

const GameInfo := preload("res://core/game_info.gd")

var version: String = ""
var current_phase: String = ""
var session_started_ms: int = 0


func _enter_tree() -> void:
	version = GameInfo.VERSION
