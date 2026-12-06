extends Node
## Global game state, scalable stage/level registry, and local save manager.

const SAVE_PATH := "user://savegame.json"
const SETTINGS_PATH := "user://settings.json"

## Scalable registry: add Levels 2..30 (including Stage Bosses) and Stage 2+ here.
const STAGES := {
	1: {
		"title": "Stage 1: The Luminous Wilds",
		"levels": {
			1: "res://scenes/levels/Level1.tscn",
		}
	}
}

var current_stage: int = 1
var current_level: int = 1
var last_checkpoint_id: int = 0
var last_checkpoint_pos: Vector3 = Vector3(0.0, 2.0, 0.0)
var resume_from_checkpoint: bool = false
var target_scene_path: String = "res://scenes/MainMenu.tscn"

var settings := {
	"sfx_volume": 0.85,
	"music_volume": 0.70,
	"touch_opacity": 0.85,
	"particles_enabled": true,
}


func _ready() -> void:
	load_settings()


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_checkpoint(checkpoint_id: int, pos: Vector3) -> void:
	if checkpoint_id <= last_checkpoint_id and has_save():
		# Still update position if re-triggered, or keep highest checkpoint
		pass
	last_checkpoint_id = maxi(last_checkpoint_id, checkpoint_id)
	last_checkpoint_pos = pos
	var data := {
		"stage": current_stage,
		"level": current_level,
		"checkpoint_id": last_checkpoint_id,
		"checkpoint_pos": [pos.x, pos.y, pos.z],
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		file.close()


func load_save() -> bool:
	if not has_save():
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return false
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	current_stage = int(parsed.get("stage", 1))
	current_level = int(parsed.get("level", 1))
	last_checkpoint_id = int(parsed.get("checkpoint_id", 0))
	var pos_arr: Array = parsed.get("checkpoint_pos", [0.0, 2.0, 0.0])
	if pos_arr.size() >= 3:
		last_checkpoint_pos = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
	return true


func start_new_game() -> void:
	current_stage = 1
	current_level = 1
	last_checkpoint_id = 0
	last_checkpoint_pos = Vector3(0.0, 2.0, 0.0)
	resume_from_checkpoint = false
	load_level(current_stage, current_level)


func continue_game() -> void:
	if load_save():
		resume_from_checkpoint = last_checkpoint_id > 0
		load_level(current_stage, current_level)
	else:
		start_new_game()


func load_level(stage: int, level: int) -> void:
	current_stage = stage
	current_level = level
	if STAGES.has(stage) and STAGES[stage]["levels"].has(level):
		go_to_scene_via_loading(STAGES[stage]["levels"][level])
	else:
		push_warning("Level %d-%d not registered yet; returning to MainMenu." % [stage, level])
		go_to_scene_via_loading("res://scenes/MainMenu.tscn")


func go_to_scene_via_loading(scene_path: String) -> void:
	target_scene_path = scene_path
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/Loading.tscn")


func save_settings() -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(settings))
		file.close()


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if not file:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in parsed.keys():
			settings[k] = parsed[k]
